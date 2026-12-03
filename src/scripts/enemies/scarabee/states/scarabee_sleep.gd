class_name ScarabeeSleep
extends ScarabeeState
## Avant le combat : immobile au fond de l'arène, jusqu'à ce que le joueur y entre.


func enter() -> void:
	scarabee.play_animation("Idle")


func physics_update(delta: float) -> void:
	scarabee.move(0.0, delta)
	var player := scarabee.get_player()
	if player and not player.is_dead and player.global_position.x > scarabee.arena.position.x + 64.0:
		scarabee.wake()
		Transitioned.emit(self, "Advance")
