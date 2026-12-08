extends Node

signal lives_changed(lives: int)
signal score_changed(score: int)
signal game_over
signal level_completed
signal difficulty_changed(difficulty: Difficulty)

enum Difficulty { FACILE, NORMAL, DIFFICILE }

const DIFFICULTY_SETTINGS := {
	Difficulty.FACILE: {"name": "Facile", "count": 0.6, "speed": 0.8},
	Difficulty.NORMAL: {"name": "Normal", "count": 1.0, "speed": 1.0},
	Difficulty.DIFFICILE: {"name": "Difficile", "count": 1.5, "speed": 1.25},
}

const END_SCENE := "res://scenes/ui/fin_partie.tscn"
const INTRO_SCENE := "res://scenes/ui/intro_niveau.tscn"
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
@export var respawn_delay: float = 2.0
@export var victory_delay: float = 2.5
@export var bonus_per_life: int = 1000

var lives: int = 0
var score: int = 0
var difficulty: Difficulty = Difficulty.NORMAL
var last_game_won: bool = false
var lives_bonus: int = 0
var current_level: int = 0
var checkpoint: Vector2 = NO_CHECKPOINT
var play_time: float = 0.0
var _just_respawned: bool = false
var _level_done: bool = false


func _ready() -> void:
	reset()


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


func start_new_game() -> void:
	reset()
	go_to_level(0)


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


func on_player_died() -> void:
	if _level_done:
		return
	lives -= 1
	lives_changed.emit(lives)
	await get_tree().create_timer(respawn_delay, false).timeout
	if lives > 0:
		_just_respawned = true
		get_tree().reload_current_scene()
	else:
		game_over.emit()
		end_game(false)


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


func end_game(won: bool) -> void:
	last_game_won = won
	lives_bonus = lives * bonus_per_life if won else 0
	if lives_bonus > 0:
		add_score(lives_bonus)
	get_tree().paused = false
	get_tree().change_scene_to_file(END_SCENE)


func consume_respawn() -> bool:
	var respawned := _just_respawned
	_just_respawned = false
	return respawned
