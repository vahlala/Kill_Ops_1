extends Node

const BULLET_SCENE: PackedScene = preload("res://scenes/projectiles/bullet.tscn")

@export var pool_size: int = 30

var _available: Array[Bullet] = []


func _ready() -> void:
	for i in pool_size:
		var bullet: Bullet = BULLET_SCENE.instantiate()
		add_child(bullet)
		bullet.finished.connect(release)
		bullet.deactivate()
		_available.append(bullet)


func get_bullet() -> Bullet:
	if _available.is_empty():
		return null
	return _available.pop_back()


func release(bullet: Bullet) -> void:
	if bullet in _available:
		return
	bullet.deactivate()
	_available.append(bullet)


func get_available_count() -> int:
	return _available.size()
