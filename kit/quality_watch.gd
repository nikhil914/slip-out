class_name QualityWatch
extends RefCounted
## Watches frame times on the play screen while Graphics is Auto.
## Ignores the first seconds after a scene change. If the 90th percentile frame time
## stays over SLOW_MS for STEP_AFTER seconds, it steps down one level (never up in a
## session). On Saver, if frames still miss OFFER_MS for OFFER_AFTER seconds, it offers
## Simple board once; the player decides.

const WINDOW: int = 180
const WARMUP: float = 2.0
const CHECK_EVERY: int = 30
const SLOW_MS: float = 20.0
const STEP_AFTER: float = 3.0
const OFFER_MS: float = 33.0
const OFFER_AFTER: float = 5.0

var level: int = Quality.Level.HIGH
var offered: bool = false
var _samples: PackedFloat32Array = PackedFloat32Array()
var _next: int = 0
var _filled: int = 0
var _since: float = 0.0
var _frames: int = 0
var _since_check: float = 0.0
var _slow_for: float = 0.0


func _init(start_level: int = Quality.Level.HIGH, already_offered: bool = false) -> void:
	level = clampi(start_level, Quality.Level.HIGH, Quality.Level.SAVER)
	offered = already_offered
	_samples.resize(WINDOW)


## Call when the screen or the board changes.
func reset() -> void:
	_since = 0.0
	_filled = 0
	_next = 0
	_frames = 0
	_since_check = 0.0
	_slow_for = 0.0


## Feeds one frame. Returns "" , "down" (level dropped) or "offer" (ask about Simple board).
func record(delta: float) -> String:
	_since += delta
	if _since < WARMUP:
		return ""
	_samples[_next] = delta * 1000.0
	_next = (_next + 1) % WINDOW
	_filled = mini(_filled + 1, WINDOW)
	_frames += 1
	_since_check += delta
	if _frames % CHECK_EVERY != 0 or _filled < CHECK_EVERY:
		return ""
	var p90: float = percentile(0.9)
	var limit: float = SLOW_MS if level < Quality.Level.SAVER else OFFER_MS
	if p90 > limit:
		_slow_for += _since_check
	else:
		_slow_for = 0.0
	_since_check = 0.0
	if level < Quality.Level.SAVER and _slow_for >= STEP_AFTER:
		level += 1
		reset()
		return "down"
	if level == Quality.Level.SAVER and not offered and _slow_for >= OFFER_AFTER:
		offered = true
		return "offer"
	return ""


func percentile(p: float) -> float:
	if _filled == 0:
		return 0.0
	var arr: Array[float] = []
	for i: int in _filled:
		arr.append(_samples[i])
	arr.sort()
	return arr[clampi(int(ceil(p * _filled)) - 1, 0, _filled - 1)]
