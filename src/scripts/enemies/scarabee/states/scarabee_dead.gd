class_name ScarabeeDead
extends ScarabeeState
## Détruit : clignote en lâchant des étincelles, s'enfonce puis disparaît.
## L'arène se rouvre ; le niveau écoute le signal `died` pour déverrouiller l'arrivée.


func enter() -> void:
	scarabee.set_deferred("collision_layer", 0)
	scarabee.hitbox.set_deferred("monitoring", false)
	scarabee.remove_arena_wall()
	scarabee.play_animation("Idle")
	var tween := scarabee.create_tween()
	tween.tween_interval(1.4)
	tween.tween_property(scarabee, "modulate:a", 0.0, 0.8)
	tween.tween_callback(scarabee.queue_free)


func physics_update(delta: float) -> void:
	scarabee.set_flash(int(scarabee.time * 12.0) % 2 == 0)
	scarabee.sprite.position = Vector2(randf_range(-1.5, 1.5), scarabee.sprite.position.y + 6.0 * delta)
