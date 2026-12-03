class_name CracheurDead
extends CracheurState
## Mort : explose en tombant (animation de la planche + shader), puis disparaît.


func enter() -> void:
	cracheur.set_deferred("collision_layer", 0)
	cracheur.set_deferred("collision_mask", 0)
	cracheur.hitbox.set_deferred("monitoring", false)
	cracheur.velocity = Vector2(cracheur.velocity.x * 0.2, -20.0)
	cracheur.play_animation("Dead")
	Effets.explosion(cracheur.global_position, 38.0)
	var tween := cracheur.create_tween()
	tween.tween_interval(0.7)
	tween.tween_property(cracheur, "modulate:a", 0.0, 0.3)
	tween.tween_callback(cracheur.queue_free)


func physics_update(delta: float) -> void:
	cracheur.velocity.y += 300.0 * delta
	cracheur.position += cracheur.velocity * delta
