extends Node

const IMPACT := preload("res://assets/shaders/fx/etincelles.gdshader")
const EXPLOSION := preload("res://assets/shaders/fx/explosion.gdshader")
const SHOCKWAVE := preload("res://assets/shaders/fx/onde_choc.gdshader")
const RING := preload("res://assets/shaders/fx/anneau.gdshader")


func impact(at: Vector2, color: Color = Color(1.0, 0.8, 0.35)) -> void:
	var fx := _spawn(IMPACT, at, Vector2(22, 22), 0.22)
	if fx:
		fx.material.set_shader_parameter("color", color)


func explosion(at: Vector2, size: float = 32.0, with_shockwave: bool = false) -> void:
	_spawn(EXPLOSION, at, Vector2(size, size), 0.55 + size / 200.0)
	if with_shockwave:
		_spawn(SHOCKWAVE, at, Vector2(size, size) * 3.0, 0.5)


func double_saut(at: Vector2) -> void:
	_spawn(RING, at, Vector2(36, 18), 0.3)


func grosse_explosion(at: Vector2, spread: float = 30.0) -> void:
	for i in 6:
		var offset := Vector2(randf_range(-spread, spread), randf_range(-spread * 0.6, spread * 0.6))
		explosion(at + offset, randf_range(24.0, 40.0))
		await get_tree().create_timer(0.16, false).timeout
	explosion(at, spread * 2.6, true)


func _spawn(shader: Shader, at: Vector2, size: Vector2, duration: float) -> ColorRect:
	var scene := get_tree().current_scene
	if scene == null:
		return null
	var fx := ColorRect.new()
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx.size = size
	fx.position = at - size / 2.0
	fx.z_index = 20
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("seed", randf() * 100.0)
	fx.material = mat
	scene.add_child(fx)
	var tween := fx.create_tween()
	tween.tween_method(func(p: float) -> void: mat.set_shader_parameter("progress", p), 0.0, 1.0, duration)
	tween.tween_callback(fx.queue_free)
	return fx
