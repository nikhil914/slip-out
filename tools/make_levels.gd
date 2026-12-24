extends SceneTree
## Writes res://data/levels.tres. Run: godot --headless --path . -s res://tools/make_levels.gd
## The first 30 levels keep their 1.0 seeds, so saved stars stay valid. Every later world has
## the same rhythm: an easy start, a slow climb and a Hard board last. For each of those levels
## the script scores many seeds and keeps the one closest to the difficulty it wants.
## Takes about four minutes.

const CLASSIC: int = 30
const COUNT: int = 150
const ATTEMPTS: int = 40
const CANDIDATES: int = 24
const HARD_CANDIDATES: int = 64
## The best few candidates are scored again with more runs before one is kept.
const FINALISTS: int = 6
const LONG_RUNS: int = 40

## One row per place in a world: size at the start, size at the end, fill, free share, round pieces.
const RHYTHM: Array[Dictionary] = [
	{"from": Vector2i(7, 8), "to": Vector2i(8, 9), "fill": 0.72, "share": 0.52, "spins": 0},
	{"from": Vector2i(8, 9), "to": Vector2i(8, 11), "fill": 0.76, "share": 0.47, "spins": 0},
	{"from": Vector2i(8, 10), "to": Vector2i(9, 11), "fill": 0.76, "share": 0.44, "spins": 2},
	{"from": Vector2i(8, 11), "to": Vector2i(9, 12), "fill": 0.78, "share": 0.42, "spins": 0},
	{"from": Vector2i(9, 11), "to": Vector2i(10, 12), "fill": 0.78, "share": 0.41, "spins": 3},
	{"from": Vector2i(9, 12), "to": Vector2i(10, 12), "fill": 0.84, "share": 0.32, "spins": 0},
]
## Later worlds ask for a little less than the rhythm says.
const SHARE_DROP: float = 0.03


func _init() -> void:
	var set: SlipLevelSet = SlipLevelSet.new()
	for i: int in COUNT:
		var l: SlipLevel = _classic(i) if i < CLASSIC else _picked(i)
		var share: float = SlipScore.free_share(l, ATTEMPTS, LONG_RUNS)
		l.hard = share <= SlipScore.HARD_SHARE and (i < CLASSIC or SlipWorlds.is_last_in_world(i, COUNT))
		print("%3d %2dx%-2d free %.1f%%%s" % [i + 1, l.width, l.height, share * 100.0, " hard" if l.hard else ""])
		set.levels.append(l)
	print("saved %d levels, err %d" % [set.levels.size(), ResourceSaver.save(set, "res://data/levels.tres")])
	quit()


func _classic(i: int) -> SlipLevel:
	var l: SlipLevel = SlipLevel.new()
	l.width = mini(5 + i / 5, 10)
	l.height = mini(l.width + 1 + i / 8, 12)
	l.fill = minf(0.62 + 0.01 * i, 0.9)
	if i < 4:
		l.length_weights = PackedFloat32Array([1.0, 0.0, 0.0])
	elif i < 10:
		l.length_weights = PackedFloat32Array([1.0, 1.0, 0.0])
	else:
		l.length_weights = PackedFloat32Array([1.0, 1.2, 0.6])
	l.spins = (1 + i / 10) if i >= 12 and i % 3 == 0 else 0
	l.hints = 1 + i / 10
	l.refunds = 1
	l.seed = 7001 + i * 131
	return l


func _picked(i: int) -> SlipLevel:
	var row: Dictionary = RHYTHM[i % SlipWorlds.SIZE]
	var late: float = float(i - CLASSIC) / (COUNT - CLASSIC - 1)
	var size: Vector2 = Vector2(row["from"] as Vector2i).lerp(Vector2(row["to"] as Vector2i), late).round()
	var want: float = float(row["share"]) - SHARE_DROP * late
	var hard: bool = SlipWorlds.is_last_in_world(i, COUNT)
	var scored: Array[Dictionary] = []
	for k: int in HARD_CANDIDATES if hard else CANDIDATES:
		var l: SlipLevel = SlipLevel.new()
		l.width = int(size.x)
		l.height = int(size.y)
		l.fill = float(row["fill"])
		l.length_weights = PackedFloat32Array([1.0, 1.2, 0.6])
		l.spins = int(row["spins"])
		l.hints = 3
		l.refunds = 1
		l.seed = 100000 + i * 1000 + k
		scored.append({"level": l, "gap": absf(SlipScore.free_share(l, ATTEMPTS, 6) - want)})
	scored.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["gap"] < b["gap"])
	scored = scored.slice(0, FINALISTS)
	for s: Dictionary in scored:
		s["gap"] = absf(SlipScore.free_share(s["level"], ATTEMPTS, LONG_RUNS) - want)
	scored.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["gap"] < b["gap"])
	return scored[0]["level"]
