extends GutTest


func _solve(b: SlipBoard) -> bool:
	var guard: int = 0
	while not b.bars.is_empty() and guard < 10000:
		guard += 1
		var i: int = b.free_bar()
		if i >= 0:
			b.tap(i)
			continue
		var turned: bool = false
		for bar: SlipBar in b.bars:
			if bar.spin:
				for d: int in 4:
					if b.is_free(bar, d):
						bar.dir = d
						turned = true
						break
			if turned:
				break
		if not turned:
			return false
	return b.bars.is_empty()


func test_same_date_same_board() -> void:
	var a: SlipBoard = SlipGenerator.generate(SlipDaily.level_for("2026-12-17"), 40)
	var b: SlipBoard = SlipGenerator.generate(SlipDaily.level_for("2026-12-17"), 40)
	assert_eq(a.bars.size(), b.bars.size())
	for i: int in a.bars.size():
		assert_eq(a.bars[i].head, b.bars[i].head)
	assert_ne(SlipDaily.seed_for("2026-12-17"), SlipDaily.seed_for("2026-12-18"))


func test_a_year_of_dailies_is_solvable() -> void:
	var day: int = SlipDaily.day_number("2027-01-01")
	for k: int in 365:
		var d: Dictionary = Time.get_date_dict_from_unix_time((day + k) * 86400)
		var key: String = SlipDaily.key_for(d)
		var b: SlipBoard = SlipGenerator.generate(SlipDaily.level_for(key), 40)
		assert_gt(b.bars.size(), 0, key)
		assert_true(_solve(b), key)


func test_day_number_counts_days() -> void:
	assert_eq(SlipDaily.day_number("2026-12-18") - SlipDaily.day_number("2026-12-17"), 1)
	assert_eq(SlipDaily.day_number("2027-01-01") - SlipDaily.day_number("2026-12-31"), 1)
	assert_eq(SlipDaily.day_number("junk"), -1)


func test_streak_grows_on_next_day_and_resets_after_gap() -> void:
	assert_eq(SlipDaily.next_streak("", 0, "2026-12-17"), 1)
	assert_eq(SlipDaily.next_streak("2026-12-16", 4, "2026-12-17"), 5)
	assert_eq(SlipDaily.next_streak("2026-12-17", 5, "2026-12-17"), 5)
	assert_eq(SlipDaily.next_streak("2026-12-14", 9, "2026-12-17"), 1)


func test_live_streak_shows_zero_after_a_missed_day() -> void:
	assert_eq(SlipDaily.live_streak("2026-12-16", 3, "2026-12-17"), 3)
	assert_eq(SlipDaily.live_streak("2026-12-15", 3, "2026-12-17"), 0)
	assert_eq(SlipDaily.live_streak("", 0, "2026-12-17"), 0)


func test_weekends_get_a_bigger_tray() -> void:
	assert_eq(SlipDaily.weekday("2026-12-21"), 0)
	assert_eq(SlipDaily.weekday("2026-12-27"), 6)
	assert_false(SlipDaily.is_weekend("2026-12-25"))
	assert_true(SlipDaily.is_weekend("2026-12-26"))
	for day: String in ["2026-12-26", "2026-12-27", "2027-01-02"]:
		var l: SlipLevel = SlipDaily.level_for(day)
		assert_gte(l.width * l.height, 99, day)
	assert_lte(SlipDaily.level_for("2026-12-25").width, 8)
