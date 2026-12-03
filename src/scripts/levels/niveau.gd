extends Node2D
## Script commun des niveaux.
## - place le joueur au marqueur « Depart » ;
## - limite la caméra à la zone peinte du TileMapLayer « Sol » ;
## - B (action goto_end) : téléporte à l'entrée de l'arène du boss
##   (ou juste avant l'arrivée si le boss est déjà vaincu). Pas F9 : dans
##   l'éditeur, F9 suspend le jeu intégré à l'onglet « Jeu » (le jeu semble figé) ;
## - F10 ou N (action win_level) : gagne le niveau tout de suite (niveau suivant) ;
## - point de contrôle : après une mort, le joueur repart de la dernière balise
##   et les vagues déjà dépassées ne réapparaissent pas ;
## - barre de vie du boss (groupe « Boss ») ; sa mort déverrouille l'arrivée ;
## - affiche « NIVEAU TERMINÉ » / « MISSION ACCOMPLIE » quand l'arrivée est touchée.

@onready var player: Player = $Player
@onready var sol: TileMapLayer = $Sol
@onready var depart: Marker2D = $Depart
@onready var arrivee: Arrivee = $Arrivee
@onready var message: Label = $Interface/Message
@onready var boss_bar: Control = get_node_or_null("Interface/BarreBoss")


func _ready() -> void:
	add_to_group("Niveau")                   # pour le chronomètre de partie (GameState)
	Audio.play_music("jeu")
	player.global_position = depart.global_position
	if GameState.has_checkpoint():
		player.global_position = GameState.checkpoint + Vector2(0, -16)
		_skip_cleared_waves(GameState.checkpoint.x)

	var cell := sol.tile_set.tile_size
	var used := sol.get_used_rect()
	var area := Rect2i(used.position * cell, used.size * cell)
	area = area.grow_side(SIDE_TOP, 160)      # du ciel au-dessus des plus hauts murs
	area = area.grow_side(SIDE_BOTTOM, -16)   # cache la rangée d'herbe sous le sol
	player.set_camera_limits(area)

	GameState.level_completed.connect(_on_level_completed)
	message.hide()

	if boss_bar:
		boss_bar.hide()
	for boss in get_tree().get_nodes_in_group("Boss"):
		boss.fight_started.connect(_on_boss_fight_started.bind(boss))
		boss.health_changed.connect(_on_boss_health_changed)
		boss.died.connect(_on_boss_died)


## Après une mort : les vagues et ennemis laissés derrière la balise ne reviennent pas.
func _skip_cleared_waves(checkpoint_x: float) -> void:
	for spawner in find_children("*", "Spawner", true, false):
		if spawner.global_position.x < checkpoint_x + 120.0:
			spawner.queue_free()


func _on_level_completed() -> void:
	message.text = "MISSION ACCOMPLIE !" if GameState.is_last_level() else "NIVEAU TERMINÉ !"
	message.show()


func _on_boss_fight_started(boss: GenericCharacter) -> void:
	Audio.play_music("boss")
	# Point de contrôle automatique à l'entrée de l'arène : si on meurt contre
	# le boss, on recommence le combat, pas tout le niveau.
	if "arena" in boss:
		var entry := Vector2(boss.arena.position.x + 40.0, boss.arena.end.y - 64.0)
		if not GameState.has_checkpoint() or GameState.checkpoint.x < entry.x:
			GameState.set_checkpoint(entry)
	if boss_bar:
		if "boss_name" in boss:
			boss_bar.get_node("Nom").text = boss.boss_name
		var gauge: ProgressBar = boss_bar.get_node("Jauge")
		gauge.max_value = boss.max_hp
		gauge.value = boss.hp
		boss_bar.show()


func _on_boss_health_changed(hp: int, _max_hp: int) -> void:
	if boss_bar:
		boss_bar.get_node("Jauge").value = hp


func _on_boss_died() -> void:
	Audio.stop_music()                       # silence dramatique après l'explosion
	if boss_bar:
		boss_bar.hide()
	arrivee.unlock()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("win_level"):
		GameState.complete_level()
	elif event.is_action_pressed("goto_end"):
		var boss := get_tree().get_first_node_in_group("Boss")
		if boss and not boss.is_dead and "arena" in boss:
			# Entrée de l'arène : le boss se réveille, le combat se joue normalement.
			player.global_position = Vector2(boss.arena.position.x + 90.0, boss.arena.end.y - 100.0)
		else:
			arrivee.unlock()
			player.global_position = arrivee.global_position + Vector2(-48, -16)
		player.velocity = Vector2.ZERO
