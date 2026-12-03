extends Node
## État global de la partie (autoload GameState) : vies, score, difficulté,
## niveau en cours et point de contrôle. Il survit aux rechargements de scène,
## contrairement au joueur.
##
## Déroulement : start_new_game() -> intro du niveau 1 -> niveau 1 -> arrivée
## -> intro du niveau 2 -> ... -> après le niveau 3, scène de fin gagnante.

signal lives_changed(lives: int)
signal score_changed(score: int)
signal game_over
signal level_completed
signal difficulty_changed(difficulty: Difficulty)

enum Difficulty { FACILE, NORMAL, DIFFICILE }

## Effet de chaque difficulté sur les vagues : nombre et vitesse des ennemis.
const DIFFICULTY_SETTINGS := {
	Difficulty.FACILE: {"name": "Facile", "count": 0.6, "speed": 0.8},
	Difficulty.NORMAL: {"name": "Normal", "count": 1.0, "speed": 1.0},
	Difficulty.DIFFICILE: {"name": "Difficile", "count": 1.5, "speed": 1.25},
}

const END_SCENE := "res://scenes/ui/fin_partie.tscn"
const INTRO_SCENE := "res://scenes/ui/intro_niveau.tscn"
## Les 3 niveaux, dans l'ordre, avec leur titre (affiché par l'intro et le HUD).
const LEVELS := [
	{"scene": "res://scenes/levels/niveau_1.tscn", "title": "Les ruines oubliées",
		"video": "res://assets/videos/intro_1.ogv"},
	{"scene": "res://scenes/levels/niveau_2.tscn", "title": "La rivière du canyon",
		"video": "res://assets/videos/intro_2.ogv"},
	{"scene": "res://scenes/levels/niveau_3.tscn", "title": "Le cœur du temple",
		"video": "res://assets/videos/intro_3.ogv"},
]
const NO_CHECKPOINT := Vector2(INF, INF)

@export var starting_lives: int = 3
@export var respawn_delay: float = 2.0   # le temps de voir l'animation de mort
@export var victory_delay: float = 2.5   # le temps de lire « MISSION ACCOMPLIE »
@export var bonus_per_life: int = 1000   # bonus de fin pour chaque vie restante

var lives: int = 0
var score: int = 0
var difficulty: Difficulty = Difficulty.NORMAL   # n'est PAS remise à zéro par reset()
var last_game_won: bool = false                  # lu par la scène de fin
var lives_bonus: int = 0
var current_level: int = 0                       # index dans LEVELS (0 = niveau 1)
var checkpoint: Vector2 = NO_CHECKPOINT          # dernière balise touchée dans ce niveau
var play_time: float = 0.0                       # temps de jeu de la partie (s), hors pause et menus
var _just_respawned: bool = false
var _level_done: bool = false                    # arrivée touchée : plus de mort possible


func _ready() -> void:
	reset()


## Nouvelle partie : vies et score remis à leur valeur de départ.
## Chronomètre de partie : avance seulement dans un niveau, pas en pause.
func _process(delta: float) -> void:
	var scene := get_tree().current_scene
	if scene and scene.is_in_group("Niveau") and not get_tree().paused:
		play_time += delta


func reset() -> void:
	play_time = 0.0
	lives = starting_lives
	score = 0
	lives_bonus = 0
	_level_done = false
	current_level = 0
	checkpoint = NO_CHECKPOINT
	lives_changed.emit(lives)
	score_changed.emit(score)


## Menu « Jouer » ou « Redémarrer » : nouvelle partie, en commençant par l'intro du niveau 1.
func start_new_game() -> void:
	reset()
	go_to_level(0)


## Passe par la vidéo d'intro du niveau, qui charge ensuite le niveau lui-même.
func go_to_level(index: int) -> void:
	current_level = index
	checkpoint = NO_CHECKPOINT
	_level_done = false
	get_tree().paused = false
	get_tree().change_scene_to_file(INTRO_SCENE)


func get_level_info() -> Dictionary:
	return LEVELS[current_level]


func is_last_level() -> bool:
	return current_level >= LEVELS.size() - 1


func has_checkpoint() -> bool:
	return checkpoint != NO_CHECKPOINT


func set_checkpoint(position: Vector2) -> void:
	checkpoint = position


func get_difficulty_settings() -> Dictionary:
	return DIFFICULTY_SETTINGS[difficulty]


func set_difficulty(value: Difficulty) -> void:
	difficulty = value
	difficulty_changed.emit(difficulty)


func add_score(points: int) -> void:
	score += points
	score_changed.emit(score)


## Branché sur le signal `died` du joueur.
func on_player_died() -> void:
	if _level_done:
		return
	lives -= 1
	lives_changed.emit(lives)
	# false : le délai s'arrête pendant la pause (sinon le niveau se rechargerait
	# en pleine pause et le jeu resterait figé).
	await get_tree().create_timer(respawn_delay, false).timeout
	if lives > 0:
		_just_respawned = true
		get_tree().reload_current_scene()
	else:
		game_over.emit()
		end_game(false)


## Appelé par l'arrivée du niveau (ou F10) : on laisse lire le message,
## puis niveau suivant, ou fin gagnante après le dernier niveau.
func complete_level() -> void:
	if _level_done:
		return
	_level_done = true
	level_completed.emit()
	await get_tree().create_timer(victory_delay, false).timeout
	if is_last_level():
		end_game(true)
	else:
		go_to_level(current_level + 1)


## Fin de partie : bonus de vies en cas de victoire, puis scène de fin.
func end_game(won: bool) -> void:
	last_game_won = won
	lives_bonus = lives * bonus_per_life if won else 0
	if lives_bonus > 0:
		add_score(lives_bonus)
	get_tree().paused = false
	get_tree().change_scene_to_file(END_SCENE)


## Vrai une seule fois juste après une réapparition (le joueur clignote alors).
func consume_respawn() -> bool:
	var respawned := _just_respawned
	_just_respawned = false
	return respawned
