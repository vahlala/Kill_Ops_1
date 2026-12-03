class_name ScarabeeAdvance
extends ScarabeeState
## Marche vers le joueur. Au bout de attack_delay, choisit une attaque :
## loin -> salve de plasma ; près -> charge.

var _timer: float = 0.0


func enter() -> void:
	scarabee.play_animation("Walk")
	_timer = scarabee.attack_delay / scarabee.rage_factor()


func physics_update(delta: float) -> void:
	var player := scarabee.get_player()
	if player == null or player.is_dead:
		scarabee.move(0.0, delta)
		return
	scarabee.face_player()
	var distance := absf(player.global_position.x - scarabee.global_position.x)
	scarabee.move(scarabee.walk_speed * scarabee.rage_factor() if distance > 40.0 else 0.0, delta)
	_timer -= delta
	if _timer <= 0.0:
		Transitioned.emit(self, "Fire" if distance > 130.0 else "Charge")
