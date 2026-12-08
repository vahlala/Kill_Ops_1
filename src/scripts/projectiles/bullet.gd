class_name Bullet
extends Area2D

signal finished(bullet: Bullet)

@export var speed: float = 400.0
@export var damage: int = 1
@export var lifetime: float = 2.0

var _active: bool = false
var _age: float = 0.0

@onready var screen_notifier: VisibleOnScreenNotifier2D = $VisibleOnScreenNotifier2D


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	screen_notifier.screen_exited.connect(_on_screen_exited)


func _physics_process(delta: float) -> void:
	position += transform.x * speed * delta
	_age += delta
	if _age >= lifetime:
		finished.emit(self)


func fire(pos: Vector2, angle: float) -> void:
	global_position = pos
	rotation = angle
	_age = 0.0
	_active = true
	show()
	set_physics_process(true)
	set_deferred("monitoring", true)


func deactivate() -> void:
	_active = false
	hide()
	set_physics_process(false)
	set_deferred("monitoring", false)


func _on_body_entered(body: Node2D) -> void:
	if not _active:
		return
	if body.has_method("take_damage"):
		Audio.play_sfx("impact", 0.15, -4.0)
		Effets.impact(global_position)
		body.take_damage(damage)
	finished.emit(self)


func _on_screen_exited() -> void:
	if _active:
		finished.emit(self)
