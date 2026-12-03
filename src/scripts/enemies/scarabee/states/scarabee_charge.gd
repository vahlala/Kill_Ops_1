class_name ScarabeeCharge
extends ScarabeeState
## Charge en trois temps : préparation (réacteurs qui chauffent, il tremble),
## ruée en ligne droite, puis étourdi un instant s'il heurte un mur.

enum Step { WINDUP, RUSH, STUNNED }

const WINDUP_TIME := 0.6
const RUSH_TIME := 1.3
const STUN_TIME := 0.7

var _step: Step
var _timer: float


func enter() -> void:
	scarabee.face_player()
	scarabee.play_animation("Charge")
	_step = Step.WINDUP
	_timer = WINDUP_TIME / scarabee.rage_factor()


func exit() -> void:
	scarabee.sprite.position.x = 0.0


func physics_update(delta: float) -> void:
	_timer -= delta
	match _step:
		Step.WINDUP:
			scarabee.sprite.position.x = 1.0 if int(_timer * 30.0) % 2 == 0 else -1.0   # tremblement
			scarabee.move(0.0, delta)
			if _timer <= 0.0:
				scarabee.sprite.position.x = 0.0
				Audio.play_sfx("tir_lourd", 0.0)
				_step = Step.RUSH
				_timer = RUSH_TIME
		Step.RUSH:
			scarabee.move(scarabee.charge_speed * scarabee.rage_factor(), delta)
			if scarabee.is_on_wall():
				Audio.play_sfx("explosion", 0.2, -8.0)
				scarabee.play_animation("Idle")
				_step = Step.STUNNED
				_timer = STUN_TIME
			elif _timer <= 0.0:
				Transitioned.emit(self, "Advance")
		Step.STUNNED:
			scarabee.move(0.0, delta)
			if _timer <= 0.0:
				Transitioned.emit(self, "Advance")
