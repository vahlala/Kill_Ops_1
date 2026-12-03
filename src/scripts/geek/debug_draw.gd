extends Node2D
## Mode debug visuel (F11), ajouté par l'autoload Geek à la scène en cours.
## Dessine par-dessus le jeu, dans les coordonnées du monde :
##   - les formes de collision, colorées selon la couche (joueur, ennemis, balles...) ;
##   - les RayCast2D (vert : rien touché, rouge : touche quelque chose) ;
##   - la vitesse de chaque CharacterBody2D (flèche blanche) ;
##   - les 5 forces de chaque boid de l'essaim (séparation, alignement, cohésion,
##     poursuite, fuite des balles) ;
##   - la force de braquage du cracheur et la vitesse désirée de la Reine.

const RESCAN := 0.4            # la liste des objets est refaite 2-3 fois par seconde
const COLORS := {
	2: Color(0.3, 1.0, 0.4),     # couche 2 : joueur
	4: Color(1.0, 0.3, 0.3),     # couche 3 : ennemis
	8: Color(1.0, 0.95, 0.3),    # couche 4 : balles du joueur
	16: Color(1.0, 0.55, 0.15),  # couche 5 : balles ennemies
	32: Color(0.3, 0.9, 1.0),    # couche 6 : objets
}
const AREA_COLOR := Color(1.0, 0.45, 0.85)
const FORCE_COLORS := {
	"separation": Color(1, 0.3, 0.3), "alignement": Color(0.35, 0.6, 1),
	"cohesion": Color(0.3, 1, 0.4), "poursuite": Color(1, 1, 0.3), "fuite": Color(1, 0.4, 1),
}

var _objects: Array[CollisionObject2D] = []
var _rays: Array[RayCast2D] = []
var _bodies: Array[CharacterBody2D] = []
var _timer: float = 0.0


func _ready() -> void:
	z_index = 4000
	z_as_relative = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rescan()


func _process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		_timer = RESCAN
		_rescan()
	queue_redraw()


func _rescan() -> void:
	var scene := get_parent()
	_objects.clear()
	_rays.clear()
	_bodies.clear()
	for node in scene.find_children("*", "CollisionObject2D", true, false):
		_objects.append(node)
		if node is CharacterBody2D:
			_bodies.append(node)
	for bullet in BulletPool.get_children():
		if bullet is CollisionObject2D:
			_objects.append(bullet)
	for node in scene.find_children("*", "RayCast2D", true, false):
		_rays.append(node)


func _draw() -> void:
	for obj in _objects:
		if not is_instance_valid(obj) or not obj.is_visible_in_tree():
			continue
		var color := _color_for(obj)
		for child in obj.get_children():
			if child is CollisionShape2D and child.shape and not child.disabled:
				_draw_shape(child, color)

	for ray in _rays:
		if not is_instance_valid(ray) or not ray.enabled or not ray.is_visible_in_tree():
			continue
		var from := ray.global_position
		var to := ray.global_transform * ray.target_position
		var hit := ray.is_colliding()
		draw_line(from, ray.get_collision_point() if hit else to, Color(1, 0.2, 0.2) if hit else Color(0.4, 1, 0.5, 0.7), 1.0)

	for body in _bodies:
		if not is_instance_valid(body) or not body.is_visible_in_tree():
			continue
		var p := body.global_position
		_arrow(p, p + body.velocity * 0.25, Color.WHITE)
		if "debug_forces" in body:                     # boid : les 5 forces
			for key in body.debug_forces:
				_arrow(p, p + body.debug_forces[key] * 0.08, FORCE_COLORS.get(key, Color.GRAY))
		if "debug_force" in body:                      # cracheur : force de braquage
			_arrow(p, p + body.debug_force * 0.15, Color(1, 0.3, 1))
		if "debug_desired" in body:                    # Reine : vitesse désirée (arrive)
			_arrow(p, p + body.debug_desired * 0.4, Color(0.3, 1, 1))


func _color_for(obj: CollisionObject2D) -> Color:
	for bit in COLORS:
		if obj.collision_layer & bit:
			return COLORS[bit]
	return AREA_COLOR                                    # zones de détection (hitbox, pickups...)


func _draw_shape(node: CollisionShape2D, color: Color) -> void:
	draw_set_transform_matrix(node.global_transform)
	var fill := Color(color, 0.18)
	var shape := node.shape
	if shape is RectangleShape2D:
		var r := Rect2(-shape.size / 2.0, shape.size)
		draw_rect(r, fill)
		draw_rect(r, color, false, 1.0)
	elif shape is CircleShape2D:
		draw_circle(Vector2.ZERO, shape.radius, fill)
		draw_arc(Vector2.ZERO, shape.radius, 0.0, TAU, 20, color, 1.0)
	elif shape is CapsuleShape2D:
		var r := Rect2(Vector2(-shape.radius, -shape.height / 2.0), Vector2(shape.radius * 2.0, shape.height))
		draw_rect(r, fill)
		draw_rect(r, color, false, 1.0)
	elif shape is SegmentShape2D:
		draw_line(shape.a, shape.b, color, 1.0)
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _arrow(from: Vector2, to: Vector2, color: Color) -> void:
	var v := to - from
	if v.length() < 2.0:
		return
	draw_line(from, to, color, 1.0)
	var head := v.normalized() * 4.0
	draw_line(to, to - head.rotated(0.5), color, 1.0)
	draw_line(to, to - head.rotated(-0.5), color, 1.0)
