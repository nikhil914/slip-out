extends GutTest


func _bar(x: int, y: int, dir: int, length: int, spin: bool = false) -> SlipBar:
	return SlipBar.new(Vector2i(x, y), dir, length, spin)


func _board() -> SlipBoard:
	var board: SlipBoard = SlipBoard.new(4, 3)
	board.add(_bar(1, 1, 1, 2))
	board.add(_bar(3, 0, 0, 3))
	return board


func test_blocker_and_cell() -> void:
	var b: SlipBoard = _board()
	assert_eq(SlipDescribe.blocker(b, 0), 1)
	assert_eq(SlipDescribe.block_cell(b, 0), Vector2i(3, 1))
	assert_eq(SlipDescribe.blocker(b, 1), -1)
	assert_eq(SlipDescribe.block_cell(b, 1), Vector2i(-1, -1))


func test_describe_names_direction_place_and_path() -> void:
	var b: SlipBoard = _board()
	var text: String = SlipDescribe.describe(b, 0)
	assert_string_contains(text, "Right-pointing")
	assert_string_contains(text, "row 2, column 2")
	assert_string_contains(text, Strings.PATH_BLOCKED)
	assert_string_contains(SlipDescribe.describe(b, 1), Strings.PATH_CLEAR)


func test_nearest_takes_direct_hits_then_close_misses() -> void:
	var b: SlipBoard = _board()
	assert_eq(SlipDescribe.nearest(b, Vector2(0.5, 1.5), 0.25), 0)
	assert_eq(SlipDescribe.nearest(b, Vector2(1.5, 0.9), 0.25), 0)
	assert_eq(SlipDescribe.nearest(b, Vector2(1.5, 0.5), 0.25), -1)
	assert_eq(SlipDescribe.nearest(b, Vector2(0.2, 0.2), 0.25), -1)
