class_name PlayerFall
extends PlayerState


func enter() -> void:
	player.play_animation("Fall")


func physics_update(delta: float) -> void:
	move_with_input(delta)

	if player.is_on_floor():
		go_to_ground_state()
		return
	if player.wants_to_jump() and player.can_jump():
		Transitioned.emit(self, "Jump")
		return
	if player.wants_to_jump() and player.can_double_jump():
		player.double_jump()
		Transitioned.emit(self, "Jump")
		return
