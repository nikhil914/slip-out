extends GutTest

var levels: SlipLevelSet = load("res://data/levels.tres")


func _board(i: int) -> SlipBoard:
	return SlipGenerator.generate(levels.levels[i], levels.attempts_per_cell)


func _same(a: SlipBoard, b: SlipBoard) -> void:
	assert_eq(a.bars.size(), b.bars.size())
	assert_eq(a.hearts, b.hearts)
	assert_eq(a.hints, b.hints)
	assert_eq(a.refunds, b.refunds)
	assert_eq(a.bumps, b.bumps)
	assert_eq(a.state, b.state)
	for k: int in a.bars.size():
		assert_eq(a.bars[k].head, b.bars[k].head)
		assert_eq(a.bars[k].dir, b.bars[k].dir)


func test_replay_rebuilds_the_same_board() -> void:
	for lvl: int in [0, 12, 21]:
		var live: SlipBoard = _board(lvl)
		var run: SlipRun = SlipRun.new("L%d" % lvl)
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = lvl
		for step: int in 25:
			if live.state != SlipBoard.State.PLAYING:
				break
			if step == 3:
				live.use_hint()
				run.record_hint()
			elif step == 6 and live.use_refund():
				run.record_heal()
			else:
				var i: int = rng.randi_range(0, live.bars.size() - 1)
				live.tap(i)
				run.record_tap(i)
		_same(SlipRun.replay(_board(lvl), run.actions), live)


func test_round_trip_through_json() -> void:
	var run: SlipRun = SlipRun.new("D2026-12-17")
	run.record_tap(4)
	run.record_hint()
	run.record_heal()
	var back: SlipRun = SlipRun.from_dict(JSON.parse_string(JSON.stringify(run.to_dict())))
	assert_eq(back.key, "D2026-12-17")
	assert_eq(back.actions, [4, SlipRun.HINT, SlipRun.HEAL] as Array[int])


func test_bad_saved_data_is_ignored() -> void:
	var run: SlipRun = SlipRun.from_dict({"key": 5, "actions": ["x", 2.0, null]})
	assert_eq(run.key, "5")
	assert_eq(run.actions, [2] as Array[int])
	var b: SlipBoard = SlipRun.replay(_board(0), [999, -7] as Array[int])
	assert_eq(b.bars.size(), _board(0).bars.size())
