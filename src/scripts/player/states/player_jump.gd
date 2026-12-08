class_name PlayerJump
extends PlayerState


func enter() -> void:
	if not player.consume_double_jump():
		player.jump()
		Audio.play_sfx("saut")
	player.play_animation("Jump")


func physics_update(delta: float) -> void:
	if player.wants_to_jump() and player.can_double_jump():
		player.double_jump()
		player.consume_double_jump()
	player.handle_jump_cut()
	move_with_input(delta)

	if player.velocity.y >= 0.0:
		Transitioned.emit(self, "Fall")
		return
