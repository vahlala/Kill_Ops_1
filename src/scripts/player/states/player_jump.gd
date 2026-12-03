class_name PlayerJump
extends PlayerState
## Phase montante du saut. Seul état qui appelle player.jump().
## Un deuxième appui sur Sauter en l'air déclenche le double saut.


func enter() -> void:
	if not player.consume_double_jump():         # entrée normale : saut depuis le sol
		player.jump()
		Audio.play_sfx("saut")
	player.play_animation("Jump")


func physics_update(delta: float) -> void:
	if player.wants_to_jump() and player.can_double_jump():
		player.double_jump()
		player.consume_double_jump()
	player.handle_jump_cut()
	move_with_input(delta)

	# Sommet atteint, ou tête contre un plafond.
	if player.velocity.y >= 0.0:
		Transitioned.emit(self, "Fall")
		return
