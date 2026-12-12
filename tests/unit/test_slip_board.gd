extends GutTest


func _board(w: int, h: int, bars: Array) -> SlipBoard:
	var b: SlipBoard = SlipBoard.new(w, h)
	for bar: SlipBar in bars:
		b.add(bar)
	return b


func test_bar_cells_trail_behind_head() -> void:
	var bar: SlipBar = SlipBar.new(Vector2i(3, 1), 1, 3)
	assert_eq(bar.cells(), [Vector2i(3, 1), Vector2i(2, 1), Vector2i(1, 1)] as Array[Vector2i])


func test_free_in_each_direction() -> void:
	for d: int in 4:
		var b: SlipBoard = _board(3, 3, [SlipBar.new(Vector2i(1, 1), d)])
		assert_true(b.is_free(b.bars[0]), "dir %d" % d)


func test_blocked_by_bar_ahead() -> void:
	var b: SlipBoard = _board(4, 1, [SlipBar.new(Vector2i(0, 0), 1), SlipBar.new(Vector2i(3, 0), 1)])
	assert_false(b.is_free(b.bars[0]))
	assert_true(b.is_free(b.bars[1]))


func test_bar_behind_does_not_block() -> void:
	var b: SlipBoard = _board(4, 1, [SlipBar.new(Vector2i(2, 0), 1, 2), SlipBar.new(Vector2i(0, 0), 3)])
	assert_true(b.is_free(b.bars[0]))
	assert_true(b.is_free(b.bars[1]))


func test_tap_free_bar_leaves_and_wins() -> void:
	var b: SlipBoard = _board(2, 2, [SlipBar.new(Vector2i(0, 0), 0)])
	assert_eq(b.tap(0), SlipBoard.Tap.LEFT)
	assert_eq(b.state, SlipBoard.State.WON)
	assert_eq(b.stars(), 3)


func test_bump_costs_heart_and_loses_at_zero() -> void:
	var b: SlipBoard = _board(3, 1, [SlipBar.new(Vector2i(0, 0), 1), SlipBar.new(Vector2i(2, 0), 3)])
	b.hearts = 2
	assert_eq(b.tap(0), SlipBoard.Tap.BUMP)
	assert_eq(b.hearts, 1)
	b.tap(0)
	assert_eq(b.state, SlipBoard.State.LOST)


func test_spin_rotates_instead_of_bumping() -> void:
	var b: SlipBoard = _board(3, 1, [SlipBar.new(Vector2i(1, 0), 1, 1, true), SlipBar.new(Vector2i(2, 0), 0)])
	assert_eq(b.tap(0), SlipBoard.Tap.SPUN)
	assert_eq(b.bars[0].dir, 2)
	assert_eq(b.hearts, 3)
	assert_eq(b.tap(0), SlipBoard.Tap.LEFT)


func test_hint_points_at_free_bar() -> void:
	var b: SlipBoard = _board(3, 1, [SlipBar.new(Vector2i(0, 0), 1), SlipBar.new(Vector2i(2, 0), 1)])
	b.hints = 1
	assert_eq(b.use_hint(), 1)
	assert_eq(b.hints, 0)
	assert_eq(b.use_hint(), -1)


func test_refund_needs_a_bump() -> void:
	var b: SlipBoard = _board(3, 1, [SlipBar.new(Vector2i(0, 0), 1), SlipBar.new(Vector2i(2, 0), 3)])
	b.refunds = 1
	assert_false(b.use_refund())
	b.tap(0)
	assert_true(b.use_refund())
	assert_eq(b.hearts, 3)
	assert_false(b.use_refund())
