class_name ParticlePool
extends RefCounted
## Fixed pool of simple particles: position, velocity, colour, size and life.
## Never holds more than `capacity`; a new burst reuses the oldest particles.

var capacity: int = 40
var max_life: float = 1.2
var gravity: Vector2 = Vector2.ZERO
var pos: PackedVector2Array = []
var vel: PackedVector2Array = []
var color: PackedColorArray = []
var radius: PackedFloat32Array = []
var life: PackedFloat32Array = []
var age: PackedFloat32Array = []
var _next: int = 0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(max_count: int, life_cap: float, seed_value: int = 1) -> void:
	capacity = max_count
	max_life = life_cap
	_rng.seed = seed_value
	pos.resize(capacity)
	vel.resize(capacity)
	color.resize(capacity)
	radius.resize(capacity)
	life.resize(capacity)
	age.resize(capacity)
	life.fill(0.0)
	age.fill(0.0)


## Emits count particles from at, flying out at up to speed units per second.
## spread is the cone half-angle around direction; TAU / 2 means all around.
func burst(at: Vector2, count: int, tint: Color, speed: float, size: float, seconds: float, direction: Vector2 = Vector2.UP, spread: float = PI) -> void:
	for n: int in mini(count, capacity):
		var i: int = _next
		_next = (_next + 1) % capacity
		var angle: float = direction.angle() + _rng.randf_range(-spread, spread)
		pos[i] = at
		vel[i] = Vector2(cos(angle), sin(angle)) * speed * _rng.randf_range(0.4, 1.0)
		color[i] = tint
		radius[i] = size * _rng.randf_range(0.6, 1.0)
		life[i] = minf(seconds * _rng.randf_range(0.7, 1.0), max_life)
		age[i] = 0.0


func step(dt: float) -> void:
	for i: int in capacity:
		if age[i] >= life[i]:
			continue
		age[i] += dt
		vel[i] += gravity * dt
		vel[i] *= 1.0 - minf(dt * 2.0, 0.5)
		pos[i] += vel[i] * dt


func is_alive(i: int) -> bool:
	return age[i] < life[i]


func alive_count() -> int:
	var n: int = 0
	for i: int in capacity:
		if is_alive(i):
			n += 1
	return n


## 1 when a particle is new, 0 when it is gone.
func fade(i: int) -> float:
	return 0.0 if life[i] <= 0.0 else clampf(1.0 - age[i] / life[i], 0.0, 1.0)
