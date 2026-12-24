extends GutTest


func test_key_round_trip_and_bad_keys() -> void:
	assert_eq(SlipEndless.parse(SlipEndless.key(77, 4, 2)), {"seed": 77, "board": 4, "hearts": 2})
	for bad: String in ["", "L4", "E", "E1-2", "E1-x-3"]:
		assert_true(SlipEndless.parse(bad).is_empty(), bad)
	assert_eq(SlipEndless.normalised({"key": "E1-x-3", "actions": [1], "best": 4})["key"], "")
	assert_eq(int(SlipEndless.normalised({"key": "junk", "best": 4})["best"]), 4)


func test_boards_grow_and_rest() -> void:
	var small: SlipLevel = SlipEndless.level_for(SlipEndless.key(1, 0, 3))
	var rest: SlipLevel = SlipEndless.level_for(SlipEndless.key(1, 14, 3))
	var before: SlipLevel = SlipEndless.level_for(SlipEndless.key(1, 13, 3))
	var late: SlipLevel = SlipEndless.level_for(SlipEndless.key(1, 60, 1))
	assert_eq(Vector2i(small.width, small.height), Vector2i(5, 6))
	assert_lt(rest.width * rest.height, before.width * before.height)
	assert_eq(Vector2i(late.width, late.height), Vector2i(10, 12))
	assert_eq(late.hearts, 1)
	assert_ne(small.seed, SlipEndless.level_for(SlipEndless.key(2, 0, 3)).seed)


func test_careful_play_clears_a_long_run() -> void:
	for board: int in 40:
		var b: SlipBoard = SlipGenerator.generate(SlipEndless.level_for(SlipEndless.key(5, board, 3)), 40)
		assert_gt(b.bars.size(), 5)
		var guard: int = 0
		while b.state == SlipBoard.State.PLAYING and guard < 2000:
			guard += 1
			var i: int = b.free_bar()
			if i < 0:
				for k: int in b.bars.size():
					if b.bars[k].spin:
						i = k
						for d: int in 4:
							if b.is_free(b.bars[k], d):
								break
						if [0, 1, 2, 3].any(func(d: int) -> bool: return b.is_free(b.bars[k], d)):
							break
			b.tap(i)
		assert_eq(b.state, SlipBoard.State.WON, "board %d" % board)


func test_hearts_carry_over_and_one_comes_back() -> void:
	var d: Dictionary = SlipEndless.begin({"best": 1}, 9)
	d = SlipEndless.won(d, 2)
	assert_eq(int(SlipEndless.parse(d["key"])["hearts"]), 2)
	d = SlipEndless.won(d, 1)
	assert_eq(int(SlipEndless.parse(d["key"])["hearts"]), 1)
	d = SlipEndless.won(d, 1)
	assert_eq(int(SlipEndless.parse(d["key"])["hearts"]), 2)
	assert_eq(SlipEndless.cleared(d), 3)
	d = SlipEndless.lost(d)
	assert_eq(d["key"], "")
	assert_eq(int(d["best"]), 3)
	assert_eq(int(d["mark"]), 1)


func test_hearts_never_pass_three() -> void:
	var d: Dictionary = SlipEndless.begin({}, 9)
	for k: int in 3:
		d = SlipEndless.won(d, 3)
	assert_eq(int(SlipEndless.parse(d["key"])["hearts"]), 3)
