extends GutTest


func test_months() -> void:
	assert_eq(SlipCalendar.days_in("2026-12"), 31)
	assert_eq(SlipCalendar.days_in("2027-02"), 28)
	assert_eq(SlipCalendar.days_in("2028-02"), 29)
	assert_eq(SlipCalendar.next_month("2026-12"), "2027-01")
	assert_eq(SlipCalendar.previous_month("2027-01"), "2026-12")


func test_only_gaps_of_this_month_can_be_caught_up() -> void:
	var d: Dictionary = {"stars": {"2026-12-03": 2}}
	assert_true(SlipCalendar.can_catch_up(d, "2026-12-04", "2026-12-20"))
	assert_false(SlipCalendar.can_catch_up(d, "2026-12-03", "2026-12-20"))
	assert_false(SlipCalendar.can_catch_up(d, "2026-12-20", "2026-12-20"))
	assert_false(SlipCalendar.can_catch_up(d, "2026-12-21", "2026-12-20"))
	assert_false(SlipCalendar.can_catch_up(d, "2026-11-30", "2026-12-20"))


func test_caught_up_days_fill_the_month_but_are_not_days_played() -> void:
	var d: Dictionary = SlipStreak.migrate({})
	for n: int in range(1, 29):
		d = SlipCalendar.catch_up(d, SlipCalendar.day_key("2027-02", n), 3)
		d = SlipCalendar.note_month(d, "2027-02")
		assert_eq(SlipCalendar.is_complete(d, "2027-02"), n == 28)
	assert_eq(int(SlipStreak.migrate(d)["days"]), 0)
	var vals: Dictionary = SlipAchievements.values({}, PackedInt32Array(), d)
	assert_true(SlipAchievements.done_ids(vals).has("month1"))


func test_a_full_month_stays_after_old_days_are_dropped() -> void:
	var d: Dictionary = SlipStreak.migrate({"months": {"2026-10": true}})
	assert_true(SlipCalendar.is_complete(SlipStreak.record(d, "2026-12-24"), "2026-10"))
