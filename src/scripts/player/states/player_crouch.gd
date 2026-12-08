class_name PlayerCrouch
extends PlayerState


func enter() -> void:
	player.set_crouching(true)
	player.play_animation("Crouch")


func exit() -> void:
	player.set_crouching(false)


func physics_update(delta: float) -> void:
	move_with_input(delta, player.crouch_speed_factor)

	if not player.is_on_floor():
		Transitioned.emit(self, "Fall")
		return
	if not player.wants_to_crouch() and player.can_stand_up():
		go_to_ground_state()
		return
