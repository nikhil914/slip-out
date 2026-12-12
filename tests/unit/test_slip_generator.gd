extends GutTest


func _solve(b: SlipBoard) -> bool:
	var guard: int = 0
	while not b.bars.is_empty() and guard < 10000:
		guard += 1
		var moved: bool = false
		for i: int in b.bars.size():
			if b.is_free(b.bars[i]):
				b.tap(i)
				moved = true
				break
		if moved:
			continue
		for i: int in b.bars.size():
			var bar: SlipBar = b.bars[i]
			if bar.spin:
				for d: int in 4:
					if b.is_free(bar, d):
						bar.dir = d
						moved = true
						break
			if moved:
				break
		if not moved:
			return false
	return b.bars.is_empty()


func test_generated_boards_are_solvable() -> void:
	var level: SlipLevel = SlipLevel.new()
	level.length_weights = PackedFloat32Array([1.0, 1.2, 0.6])
	level.spins = 2
	for s: int in 200:
		level.seed = s
		level.width = 5 + s % 6
		level.height = 6 + s % 7
		level.fill = 0.85
		var b: SlipBoard = SlipGenerator.generate(level, 40)
		assert_true(b.bars.size() > 0)
		assert_true(_solve(b), "seed %d" % s)


func test_same_seed_same_board() -> void:
	var level: SlipLevel = SlipLevel.new()
	level.seed = 99
	level.width = 7
	level.height = 8
	var a: SlipBoard = SlipGenerator.generate(level, 40)
	var b: SlipBoard = SlipGenerator.generate(level, 40)
	assert_eq(a.bars.size(), b.bars.size())
	for i: int in a.bars.size():
		assert_eq(a.bars[i].head, b.bars[i].head)
		assert_eq(a.bars[i].dir, b.bars[i].dir)


func test_bars_stay_inside_and_do_not_overlap() -> void:
	var level: SlipLevel = SlipLevel.new()
	level.length_weights = PackedFloat32Array([0.0, 0.0, 1.0])
	level.width = 6
	level.height = 6
	level.fill = 0.9
	var b: SlipBoard = SlipGenerator.generate(level, 40)
	var seen: Dictionary = {}
	for bar: SlipBar in b.bars:
		for c: Vector2i in bar.cells():
			assert_true(b.inside(c))
			assert_false(seen.has(c))
			seen[c] = true


func test_shipped_levels_fill_well() -> void:
	var set: SlipLevelSet = load("res://data/levels.tres")
	assert_eq(set.levels.size(), 30)
	for l: SlipLevel in set.levels:
		var b: SlipBoard = SlipGenerator.generate(l, set.attempts_per_cell)
		var cells: int = 0
		for bar: SlipBar in b.bars:
			cells += bar.length
		assert_gt(float(cells) / float(l.width * l.height), 0.45, "seed %d" % l.seed)
		assert_true(_solve(b))
