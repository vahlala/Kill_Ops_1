extends Sprite2D


func _ready() -> void:
	material = material.duplicate()
	material.set_shader_parameter("phase", randf() * TAU)
	material.set_shader_parameter("speed", randf_range(0.9, 1.5))
