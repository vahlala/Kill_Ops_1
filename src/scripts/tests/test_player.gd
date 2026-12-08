extends Node2D

@onready var player: Player = $Player
@onready var info: Label = $Interface/Info


func _ready() -> void:
	player.set_camera_limits(Rect2i(0, -200, 1600, 584))

	player.health_changed.connect(_on_info_changed.unbind(2))
	player.state_machine.state_changed.connect(_on_info_changed.unbind(2))
	GameState.lives_changed.connect(_on_info_changed.unbind(1))
	_on_info_changed()


func _on_info_changed() -> void:
	info.text = "PV %d / %d   Vies %d   %s" % [
			player.hp, player.max_hp, GameState.lives, player.state_machine.get_current_state_name()]


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.keycode:
		KEY_H:
			player.take_damage(10)
		KEY_K:
			player.take_damage(player.max_hp)
		KEY_R:
			get_tree().reload_current_scene()
