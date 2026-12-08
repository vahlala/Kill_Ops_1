extends Node2D


func _ready() -> void:
	var seed := randf() * 100.0
	for node in [$Flamme, $Halo]:
		node.material = node.material.duplicate()
		node.material.set_shader_parameter("seed", seed)
