class_name Criquet
extends GenericCharacter

@export var contact_damage: int = 10
@export var contact_knockback: Vector2 = Vector2(80.0, -80.0)
@export var score_value: int = 50

var swarm: Essaim
var debug_forces: Dictionary = {}

@onready var hitbox: Area2D = $Hitbox


func _ready() -> void:
	super()
	velocity = Vector2.from_angle(randf() * TAU) * 30.0
	play_animation("Fly")


func _physics_process(delta: float) -> void:
	if is_dead:
		_fall(delta)
		return
	for body in hitbox.get_overlapping_bodies():
		if body is Player:
			var side := signf(body.global_position.x - global_position.x)
			body.take_damage(contact_damage, Vector2(contact_knockback.x * side, contact_knockback.y))


func flock(neighbors: Array[Criquet], target: Vector2, view: Rect2, floor_y: float, chasing: bool, delta: float) -> void:
	var sep := separation(neighbors) * swarm.weight_separation
	var ali := alignment(neighbors) * swarm.weight_alignment
	var coh := cohesion(neighbors) * swarm.weight_cohesion
	var see := seek(target) * swarm.weight_seek
	var fle := flee_bullets() * swarm.weight_flee
	debug_forces = {"separation": sep, "alignement": ali, "cohesion": coh, "poursuite": see, "fuite": fle}
	var acceleration := sep + ali + coh + see + fle
	if chasing:
		acceleration += stay_in_view(view) * swarm.weight_bounds
		acceleration += stay_above(floor_y) * swarm.weight_ground

	velocity = (velocity + acceleration * delta).limit_length(swarm.top_speed)
	global_position += velocity * delta
	if absf(velocity.x) > 5.0:
		sprite.flip_h = velocity.x < 0.0


func seek(target: Vector2) -> Vector2:
	return steer_toward(target - global_position)


func steer_toward(direction: Vector2) -> Vector2:
	if direction == Vector2.ZERO:
		return Vector2.ZERO
	var desired := direction.normalized() * swarm.top_speed
	return (desired - velocity).limit_length(swarm.top_steer)


func separation(neighbors: Array[Criquet]) -> Vector2:
	var sum := Vector2.ZERO
	var count := 0
	for other in neighbors:
		var d := global_position.distance_to(other.global_position)
		if d > 0.0 and d < swarm.radius_separation:
			sum += (global_position - other.global_position).normalized() / d
			count += 1
	if count == 0:
		return Vector2.ZERO
	return steer_toward(sum / count)


func alignment(neighbors: Array[Criquet]) -> Vector2:
	var sum := Vector2.ZERO
	var count := 0
	for other in neighbors:
		if global_position.distance_to(other.global_position) < swarm.radius_alignment:
			sum += other.velocity
			count += 1
	if count == 0:
		return Vector2.ZERO
	return steer_toward(sum / count)


func cohesion(neighbors: Array[Criquet]) -> Vector2:
	var sum := Vector2.ZERO
	var count := 0
	for other in neighbors:
		if global_position.distance_to(other.global_position) < swarm.radius_cohesion:
			sum += other.global_position
			count += 1
	if count == 0:
		return Vector2.ZERO
	return seek(sum / count)


func flee_bullets() -> Vector2:
	var sum := Vector2.ZERO
	for bullet in BulletPool.get_children():
		if not bullet.visible:
			continue
		var d := global_position.distance_to(bullet.global_position)
		if d > 0.0 and d < swarm.radius_flee:
			sum += (global_position - bullet.global_position).normalized() / d
	return steer_toward(sum)


func stay_in_view(view: Rect2) -> Vector2:
	if view.has_point(global_position):
		return Vector2.ZERO
	var inside := global_position.clamp(view.position, view.end)
	return steer_toward(inside - global_position)


func stay_above(floor_y: float) -> Vector2:
	if global_position.y <= floor_y:
		return Vector2.ZERO
	return steer_toward(Vector2.UP)


func take_damage(amount: int, knockback: Vector2 = Vector2.ZERO) -> void:
	if is_dead:
		return
	super(amount, knockback)
	if is_dead:
		Audio.play_sfx("mort_insecte", 0.15)
		Effets.explosion(global_position, 18.0)
		GameState.add_score(score_value)
		set_deferred("collision_layer", 0)
		hitbox.set_deferred("monitoring", false)
		velocity = Vector2(velocity.x * 0.3, -60.0)
		var tween := create_tween()
		tween.tween_interval(0.4)
		tween.tween_property(self, "modulate:a", 0.0, 0.3)
		tween.tween_callback(queue_free)


func _fall(delta: float) -> void:
	velocity.y += 600.0 * delta
	global_position += velocity * delta
	rotation += 10.0 * delta
