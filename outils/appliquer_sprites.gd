extends SceneTree
## Applique les planches d'insectes (outils/insectes/make_insects.py) aux scènes d'ennemis :
## texture, grille d'images, animations de l'AnimationPlayer et tailles des collisions.
## Lancer depuis src :  godot --headless -s ../outils/appliquer_sprites.gd

const SPEC := "res://../outils/insectes/insectes.json"

## décalage vertical du sprite, collisions (taille, position), bouche
const CONFIG := {
	"reine": {"scene": "res://scenes/enemies/reine.tscn", "offset": Vector2(0, -8),
		"body": [Vector2(60, 36), Vector2(0, 0)], "hit": [Vector2(64, 40), Vector2(0, 0)], "mouth": Vector2(34, 16)},
	"scarabee": {"scene": "res://scenes/enemies/scarabee.tscn", "offset": Vector2(0, -13),
		"body": [Vector2(60, 30), Vector2(0, 2)], "hit": [Vector2(64, 32), Vector2(0, 2)], "mouth": Vector2(36, -6)},
	"fourmi": {"scene": "res://scenes/enemies/fourmi.tscn", "offset": Vector2(0, -4)},
	"cracheur": {"scene": "res://scenes/enemies/cracheur.tscn", "offset": Vector2(0, -4),
		"body": [Vector2(24, 14), Vector2(0, 0)], "hit": [Vector2(26, 16), Vector2(0, 0)], "mouth": Vector2(14, 6)},
	"criquet": {"scene": "res://scenes/enemies/criquet.tscn", "offset": Vector2(0, -1)},
}


func _initialize() -> void:
	var path := ProjectSettings.globalize_path("res://").path_join("../outils/insectes/insectes.json")
	var specs: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	for enemy in CONFIG:
		_apply(enemy, specs[enemy], CONFIG[enemy])
	quit()


func _apply(enemy: String, spec: Dictionary, cfg: Dictionary) -> void:
	var packed: PackedScene = load(cfg.scene)
	var root := packed.instantiate(PackedScene.GEN_EDIT_STATE_MAIN)
	var sprite: Sprite2D = root.get_node("Sprite2D")
	sprite.texture = load("res://assets/sprites/enemies/%s.png" % enemy)
	sprite.hframes = int(spec.hframes)
	sprite.vframes = int(spec.vframes)
	sprite.frame = 0
	sprite.offset = cfg.offset

	var player: AnimationPlayer = root.get_node("AnimationPlayer")
	for lib_name in player.get_animation_library_list():
		player.remove_animation_library(lib_name)
	var lib := AnimationLibrary.new()
	for anim_name in spec.animations:
		var a: Dictionary = spec.animations[anim_name]
		var frames: Array = a.frames
		var step := 1.0 / float(a.fps)
		var anim := Animation.new()
		anim.length = step * frames.size()
		anim.loop_mode = Animation.LOOP_LINEAR if a.loop else Animation.LOOP_NONE
		var track := anim.add_track(Animation.TYPE_VALUE)
		anim.track_set_path(track, "Sprite2D:frame")
		anim.value_track_set_update_mode(track, Animation.UPDATE_DISCRETE)
		for i in frames.size():
			anim.track_insert_key(track, i * step, int(frames[i]))
		lib.add_animation(anim_name, anim)
	player.add_animation_library("", lib)

	if cfg.has("body"):
		_set_shape(root.get_node("CollisionShape2D"), cfg.body)
		_set_shape(root.get_node("Hitbox/CollisionShape2D"), cfg.hit)
	if cfg.has("mouth"):
		root.get_node("Mouth").position = cfg.mouth

	var out := PackedScene.new()
	out.pack(root)
	print(enemy, " -> ", error_string(ResourceSaver.save(out, cfg.scene)), "  animations : ", spec.animations.keys())
	root.free()


func _set_shape(node: CollisionShape2D, data: Array) -> void:
	var shape := (node.shape as RectangleShape2D).duplicate()
	shape.size = data[0]
	node.shape = shape
	node.position = data[1]
