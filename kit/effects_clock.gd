class_name EffectsClock
extends RefCounted
## Time for board effects. Hit stop pauses effects for a moment without touching
## Engine.time_scale, so menus, sheets and tweens keep real time.
## Trauma shake: trauma 0..1, rises per event, decays each second; shake = trauma squared,
## from smooth sine noise, never random jumps. Reduce motion turns both off.

const DECAY: float = 0.9
const MAX_OFFSET: float = 0.06
const MAX_ROLL: float = deg_to_rad(1.5)
const MAX_STOP: float = 0.09
const SHAKE_SCALES: Array[float] = [0.0, 0.5, 1.0]

var reduce: bool = false
## 0 Off, 1 Low, 2 Full.
var shake_level: int = 2
var trauma: float = 0.0
var _stop_left: float = 0.0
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


func is_stopped() -> bool:
	return _stop_left > 0.0


## Takes the real frame delta and returns the delta effects should use.
func advance(real_delta: float) -> float:
	_t += real_delta
	trauma = maxf(trauma - DECAY * real_delta, 0.0)
	if _stop_left > 0.0:
		_stop_left -= real_delta
		return 0.0
	return real_delta


## Camera offset in board units (x, y) and roll in radians (z).
func shake() -> Vector3:
	var amount: float = trauma * trauma * SHAKE_SCALES[shake_level]
	if reduce or amount <= 0.0:
		return Vector3.ZERO
	var nx: float = sin(_t * 37.0) * 0.6 + sin(_t * 61.0 + 1.3) * 0.4
	var ny: float = sin(_t * 43.0 + 2.1) * 0.6 + sin(_t * 71.0 + 0.4) * 0.4
	var nr: float = sin(_t * 29.0 + 4.2) * 0.7 + sin(_t * 53.0) * 0.3
	return Vector3(nx * MAX_OFFSET, ny * MAX_OFFSET, nr * MAX_ROLL) * amount
