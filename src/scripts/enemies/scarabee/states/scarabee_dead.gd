class_name ScarabeeDead
extends ScarabeeState
## Détruit : série d'explosions + animation d'explosion de la planche, puis disparaît.
## L'arène se rouvre ; le niveau écoute le signal `died` pour déverrouiller l'arrivée.


func enter() -> void:
	scarabee.set_deferred("collision_layer", 0)
	scarabee.hitbox.set_deferred("monitoring", false)
	scarabee.remove_arena_wall()
	scarabee.play_animation("Dead")
	Effets.grosse_explosion(scarabee.global_position, 30.0)
	var tween := scarabee.create_tween()
	tween.tween_interval(1.4)
	tween.tween_property(scarabee, "modulate:a", 0.0, 0.8)
	tween.tween_callback(scarabee.queue_free)


func physics_update(delta: float) -> void:
	scarabee.set_flash(false)
	scarabee.move(0.0, delta)
