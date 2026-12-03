class_name ScarabeeFire
extends ScarabeeState
## S'arrête, ouvre les pinces et crache une salve de plasma (deux en rage).

var _timer: float = 0.0
var _shots: int = 0


func enter() -> void:
	scarabee.face_player()
	scarabee.play_animation("Fire")
	_shots = 2 if scarabee.is_enraged() else 1
	_timer = 0.35


func physics_update(delta: float) -> void:
	scarabee.move(0.0, delta)
	_timer -= delta
	if _timer <= 0.0:
		if _shots > 0:
			scarabee.face_player()
			scarabee.fire_volley()
			_shots -= 1
			_timer = 0.6
		else:
			Transitioned.emit(self, "Advance")
