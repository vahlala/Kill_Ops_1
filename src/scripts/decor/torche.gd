extends Node2D
## Torche du temple : support en pixel art + flamme, halo et braises en shaders.
## Chaque torche reçoit une graine différente pour ne pas vaciller en même temps.


func _ready() -> void:
	var seed := randf() * 100.0
	for node in [$Flamme, $Halo]:
		node.material = node.material.duplicate()
		node.material.set_shader_parameter("seed", seed)
