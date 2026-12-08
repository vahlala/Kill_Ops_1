class_name Pickup
extends Area2D

enum Kind { SOIN, MUNITIONS, MITRAILLEUSE }

const ICONS := {
	Kind.SOIN: Rect2(177, 112, 14, 16),
	Kind.MUNITIONS: Rect2(17, 112, 14, 16),
	Kind.MITRAILLEUSE: Rect2(144, 80, 25, 16),
}

@export var kind: Kind = Kind.SOIN:
	set(value):
		kind = value
		if is_node_ready():
			_update_icon()
@export var amount: int = 50
@export var score: int = 100

var _time: float = 0.0
var _taken: bool = false

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	_update_icon()
	_time = randf() * TAU


func _process(delta: float) -> void:
	_time += delta
	sprite.position.y = roundf(sin(_time * 3.0) * 2.0)


func _update_icon() -> void:
	$Sprite2D.region_rect = ICONS[kind]


func _on_body_entered(body: Node2D) -> void:
	if _taken or not body is Player:
		return
	_taken = true
	Audio.play_sfx("ramassage", 0.0)
	_apply(body)
	GameState.add_score(score)
	set_deferred("monitoring", false)
	var tween := create_tween().set_parallel()
	tween.tween_property(sprite, "scale", Vector2(1.6, 1.6), 0.2)
	tween.tween_property(sprite, "modulate:a", 0.0, 0.2)
	tween.chain().tween_callback(queue_free)


func _apply(player: Player) -> void:
	match kind:
		Kind.SOIN:
			player.heal(amount)
		Kind.MUNITIONS:
			player.add_heavy_ammo(amount)
		Kind.MITRAILLEUSE:
			player.give_heavy_machine_gun(amount)
