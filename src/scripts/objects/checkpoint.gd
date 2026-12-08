class_name Checkpoint
extends Area2D

var _active: bool = false

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	_active = GameState.has_checkpoint() and GameState.checkpoint.distance_to(global_position) < 1.0
	_update_look()


func _update_look() -> void:
	sprite.frame = 1 if _active else 0
	$Halo.material.set_shader_parameter("color", Color(0.3, 1.0, 0.4) if _active else Color(1.0, 0.2, 0.15))


func _on_body_entered(body: Node2D) -> void:
	if _active or not body is Player:
		return
	_active = true
	_update_look()
	Effets.impact(global_position + Vector2(0, -20), Color(0.4, 1.0, 0.5))
	Audio.play_sfx("ramassage", 0.0)
	GameState.set_checkpoint(global_position)
