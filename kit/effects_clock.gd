class_name EffectsClock
extends RefCounted
## Time for board effects. Hit stop pauses effects for a moment without touching
## Engine.time_scale, so menus, sheets and tweens keep real time.
## Trauma shake: trauma 0..1, rises per event, decays each second; shake = trauma squared,
## from smooth sine noise, never random jumps. A kick is one soft push of the camera in a
## given direction. Reduce motion turns all of them off.

const DECAY: float = 0.9
const MAX_OFFSET: float = 0.06
const MAX_ROLL: float = deg_to_rad(1.5)
const MAX_STOP: float = 0.09
const KICK: float = 0.05
const KICK_TIME: float = 0.2
const SHAKE_SCALES: Array[float] = [0.0, 0.5, 1.0]

var reduce: bool = false
## 0 Off, 1 Low, 2 Full.
var shake_level: int = 2
var trauma: float = 0.0
var _stop_left: float = 0.0
var _kick: Vector2 = Vector2.ZERO
var _kick_t: float = KICK_TIME
var _t: float = 0.0


func _init(reduce_motion: bool = false, shake_setting: int = 2) -> void:
	reduce = reduce_motion
	shake_level = clampi(shake_setting, 0, 2)


## Pauses effects for up to MAX_STOP seconds.
func hit_stop(seconds: float) -> void:
	if reduce:
		return
	_stop_left = maxf(_stop_left, minf(seconds, MAX_STOP))


func add_trauma(amount: float) -> void:
	if reduce or shake_level == 0:
		return
	trauma = minf(trauma + amount, 1.0)


## Nudges the camera towards direction (camera x right, y up) and lets it settle.
func kick(direction: Vector2) -> void:
	if reduce or shake_level == 0:
		return
	_kick = direction.limit_length(1.0)
	_kick_t = 0.0


func is_stopped() -> bool:
	return _stop_left > 0.0


## Takes the real frame delta and returns the delta effects should use.
func advance(real_delta: float) -> float:
	_t += real_delta
	_kick_t = minf(_kick_t + real_delta, KICK_TIME)
	trauma = maxf(trauma - DECAY * real_delta, 0.0)
	if _stop_left > 0.0:
		_stop_left -= real_delta
		return 0.0
	return real_delta


## Camera offset in board units (x, y) and roll in radians (z).
func shake() -> Vector3:
	if reduce or shake_level == 0:
		return Vector3.ZERO
	var u: float = _kick_t / KICK_TIME
	var push: Vector2 = _kick * KICK * SHAKE_SCALES[shake_level] * sin(u * PI) * (1.0 - u)
	var amount: float = trauma * trauma * SHAKE_SCALES[shake_level]
	if amount <= 0.0:
		return Vector3(push.x, push.y, 0.0)
	var nx: float = sin(_t * 37.0) * 0.6 + sin(_t * 61.0 + 1.3) * 0.4
	var ny: float = sin(_t * 43.0 + 2.1) * 0.6 + sin(_t * 71.0 + 0.4) * 0.4
	var nr: float = sin(_t * 29.0 + 4.2) * 0.7 + sin(_t * 53.0) * 0.3
	return Vector3(nx * MAX_OFFSET, ny * MAX_OFFSET, nr * MAX_ROLL) * amount + Vector3(push.x, push.y, 0.0)
