class_name BarMotion
extends RefCounted
## Motion curves for the pieces, as pure maths so they can be tested.
## Distances are in cells, times in seconds.

const ANTICIPATE: float = 0.045
const SLIDE: float = 0.34
const SLIDE_REDUCED: float = 0.24
## Cells a slide of the base length covers; longer runs take a little longer.
const SLIDE_CELLS: float = 5.0
const PUNCH: float = 0.07
const PULL_BACK: float = 0.08
const BUMP: float = 0.34
## When a lunging piece meets what stops it.
const CONTACT: float = 0.07
const BUMP_MIN: float = 0.12
const BUMP_MAX: float = 0.35
const SHAKE: float = 0.22
const SHAKE_AMP: float = 0.06
const BLOCK_GLOW: float = 0.9
const SPIN: float = 0.2
const POP: float = 0.22
const POP_STEP: float = 0.015
const POP_MAX_DELAY: float = 0.4
const BLINK: float = 0.12
const PULSE_DELAY: float = 0.4
const PULSE: float = 0.5
const PULSE_AMP: float = 0.25
const GLOW_PERIOD: float = 1.2
const DIM: float = 0.35
const DIM_MAX: float = 0.5


static func slide_time(reduce: bool, travel: float = SLIDE_CELLS) -> float:
	return SLIDE_REDUCED if reduce else ANTICIPATE + _run_time(travel)


static func _run_time(travel: float) -> float:
	return SLIDE * clampf(1.0 + (travel - SLIDE_CELLS) * 0.035, 0.9, 1.3)


## Offset along the piece's direction while it slides out: a short pull back, then off quickly
## and easing out. With reduce motion the piece stays put and fades.
static func slide_offset(t: float, travel: float, reduce: bool) -> float:
	if reduce:
		return 0.0
	if t < ANTICIPATE:
		return -PULL_BACK * sin(t / ANTICIPATE * PI * 0.5)
	var v: float = clampf((t - ANTICIPATE) / _run_time(travel), 0.0, 1.0)
	return -PULL_BACK + (travel + PULL_BACK) * (1.0 - pow(1.0 - v, 1.7))


## Extra height of a tapped piece for the length of the pull back.
static func punch(t: float, reduce: bool) -> float:
	if reduce or t <= 0.0 or t >= ANTICIPATE * 2.0:
		return 1.0
	return 1.0 + PUNCH * sin(t / (ANTICIPATE * 2.0) * PI)


## Scale along the direction of travel: squash on anticipate, stretch while sliding.
static func slide_stretch(t: float, reduce: bool) -> float:
	if reduce:
		return 1.0
	if t < ANTICIPATE:
		return 1.0 - 0.1 * sin(t / ANTICIPATE * PI * 0.5)
	return 1.0 + 0.08 * sin(clampf((t - ANTICIPATE) / SLIDE, 0.0, 1.0) * PI)


static func slide_alpha(t: float, reduce: bool, travel: float = SLIDE_CELLS) -> float:
	var total: float = slide_time(reduce, travel)
	return clampf((total - t) / (total * (1.0 if reduce else 0.3)), 0.0, 1.0)


## How far a bumped piece lunges, given the free cells in front of it.
static func lunge(gap: int) -> float:
	return clampf(float(gap), BUMP_MIN, BUMP_MAX)


## Offset of a bumped piece: speeds up until contact, then a damped spring back to rest.
static func bump_offset(t: float, gap: int, reduce: bool) -> float:
	if reduce or t <= 0.0 or t >= BUMP:
		return 0.0
	var reach: float = lunge(gap)
	if t < CONTACT:
		return reach * pow(t / CONTACT, 1.4)
	var v: float = (t - CONTACT) / (BUMP - CONTACT)
	return reach * exp(-5.0 * v) * cos(v * PI * 2.5) * (1.0 - v)


## Jolt of the piece that blocked, along the direction it was hit from.
static func shake(t: float, reduce: bool) -> float:
	if reduce or t <= 0.0 or t >= SHAKE:
		return 0.0
	var u: float = t / SHAKE
	return SHAKE_AMP * sin(u * TAU * 3.0) * (1.0 - u)


## Strength of the light on the piece that blocked, 0 to 1: two beats, then gone.
## With reduce motion it holds still and fades.
static func block_glow(t: float, reduce: bool) -> float:
	if t < 0.0 or t >= BLOCK_GLOW:
		return 0.0
	var u: float = t / BLOCK_GLOW
	var fade: float = clampf((1.0 - u) * 3.0, 0.0, 1.0)
	return fade if reduce else fade * (0.7 + 0.3 * cos(u * TAU * 2.0))


## Rotation of a round piece after it turns, from -quarter turn back to 0, with overshoot.
## With reduce motion it faces its new way at once.
static func spin_angle(t: float, reduce: bool) -> float:
	if reduce:
		return 0.0
	var u: float = clampf(t / SPIN, 0.0, 1.0)
	var c1: float = 1.70158
	var c3: float = c1 + 1.0
	var e: float = 1.0 + c3 * pow(u - 1.0, 3.0) + c1 * pow(u - 1.0, 2.0)
	return -PI * 0.5 * (1.0 - e)


static func pop_delay(cell: Vector2i) -> float:
	return minf((cell.x + cell.y) * POP_STEP, POP_MAX_DELAY)


## Scale of a piece popping in at level start.
static func pop_scale(t: float, delay: float, reduce: bool) -> float:
	if reduce:
		return 1.0
	var u: float = clampf((t - delay) / POP, 0.0, 1.0)
	if u <= 0.0:
		return 0.0
	var c1: float = 1.70158
	var c3: float = c1 + 1.0
	return 1.0 + c3 * pow(u - 1.0, 3.0) + c1 * pow(u - 1.0, 2.0)


static func pop_done_time() -> float:
	return POP_MAX_DELAY + POP


## Eyelid closure 0..1 for a piece; each piece blinks on its own period.
static func blink(time: float, phase: int) -> float:
	var period: float = 2.5 + fmod(phase * 1.37, 3.5)
	var local: float = fmod(time + phase * 0.77, period)
	if local >= BLINK:
		return 0.0
	return 1.0 - absf(local / BLINK * 2.0 - 1.0)


## Scale of the hearts row pulsing once when one heart is left. Waits for the lost heart's crack.
static func row_pulse(t: float, reduce: bool) -> float:
	if reduce or t < PULSE_DELAY:
		return 1.0
	var u: float = (t - PULSE_DELAY) / PULSE
	if u >= 1.0:
		return 1.0
	return 1.0 + PULSE_AMP * sin(u * PI)


## Alpha of the glow around Heal; steady with reduce motion.
static func glow(time: float, reduce: bool) -> float:
	if reduce:
		return 1.0
	return 0.55 + 0.45 * (0.5 + 0.5 * sin(time * TAU / GLOW_PERIOD))


## How much the board darkens after a loss, 0 to DIM_MAX.
static func dim(t: float, reduce: bool) -> float:
	if t < 0.0:
		return 0.0
	if reduce:
		return DIM_MAX
	return DIM_MAX * clampf(t / DIM, 0.0, 1.0)
