extends GutTest


func _stars(list: Array[int]) -> PackedInt32Array:
	return PackedInt32Array(list)


func test_only_first_level_open_at_start() -> void:
	var s: PackedInt32Array = _stars([0, 0, 0, 0, 0, 0])
	assert_true(SlipProgress.is_open(0, s))
	for i: int in range(1, 6):
		assert_false(SlipProgress.is_open(i, s), "level %d" % i)


func test_window_of_three_after_first_clear() -> void:
	var s: PackedInt32Array = _stars([3, 0, 0, 0, 0, 0])
	assert_true(SlipProgress.is_open(1, s))
	assert_true(SlipProgress.is_open(2, s))
	assert_true(SlipProgress.is_open(3, s))
	assert_false(SlipProgress.is_open(4, s))


func test_cleared_levels_stay_open() -> void:
	var s: PackedInt32Array = _stars([1, 0, 0, 0, 2, 0])
	assert_true(SlipProgress.is_open(4, s))
	assert_false(SlipProgress.is_open(5, s))


func test_out_of_range_is_closed() -> void:
	var s: PackedInt32Array = _stars([3, 3])
	assert_false(SlipProgress.is_open(-1, s))
	assert_false(SlipProgress.is_open(2, s))


func test_current_is_first_uncleared() -> void:
	assert_eq(SlipProgress.current(_stars([3, 2, 0, 1])), 2)
	assert_eq(SlipProgress.current(_stars([3, 3])), -1)


func test_world_stars_and_cleared() -> void:
	var list: Array[int] = []
	for i: int in 12:
		list.append(3 if i < 6 else (1 if i < 11 else 0))
	var s: PackedInt32Array = _stars(list)
	assert_eq(SlipProgress.world_stars(0, s), 18)
	assert_eq(SlipProgress.world_stars(1, s), 5)
	assert_true(SlipProgress.world_cleared(0, s))
	assert_false(SlipProgress.world_cleared(1, s))


func test_worlds_split_thirty_levels_into_five() -> void:
	assert_eq(SlipWorlds.count(30), 5)
	assert_eq(SlipWorlds.of(5), 0)
	assert_eq(SlipWorlds.of(6), 1)
	assert_eq(SlipWorlds.last(4, 30), 29)
	assert_eq(SlipWorlds.number_in_world(13), 2)
	assert_true(SlipWorlds.is_last_in_world(11, 30))
	assert_false(SlipWorlds.is_last_in_world(12, 30))
