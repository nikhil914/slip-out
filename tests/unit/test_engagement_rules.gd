extends GutTest
## Streak freezes, daily goals, looks, stats, trophies and the no-bump run.


func _day(base: String, add: int) -> String:
	return SlipDaily.key_for(Time.get_date_dict_from_unix_time((SlipDaily.day_number(base) + add) * 86400))


func test_migration_keeps_the_current_streak() -> void:
	var old: Dictionary = {"last": "2026-12-18", "streak": 4, "best": 6, "stars": {"2026-12-17": 3, "2026-12-18": 2}}
	var m: Dictionary = SlipStreak.migrate(old)
	assert_eq(int(m["streak"]), 4)
	assert_eq(int(m["best"]), 6)
	assert_eq(int(m["freezes"]), SlipStreak.MAX_FREEZES)
	assert_eq(int(m["days"]), 2)
	assert_eq(SlipStreak.live(m, "2026-12-19"), 4)
	assert_eq(int(SlipStreak.record(m, "2026-12-19")["streak"]), 5)


func test_next_day_grows_and_same_day_counts_once() -> void:
	var d: Dictionary = SlipStreak.record({}, "2026-12-31")
	assert_eq(int(d["streak"]), 1)
	d = SlipStreak.record(d, "2027-01-01")
	assert_eq(int(d["streak"]), 2)
	d = SlipStreak.record(d, "2027-01-01")
	assert_eq(int(d["streak"]), 2)
	assert_eq(int(d["days"]), 2)


func test_a_missed_day_uses_a_freeze() -> void:
	var d: Dictionary = SlipStreak.record({}, "2026-12-10")
	d = SlipStreak.record(d, "2026-12-11")
	assert_eq(SlipStreak.live(d, "2026-12-13"), 2)
	assert_eq(SlipStreak.pending_freezes(d, "2026-12-13"), 1)
	d = SlipStreak.record(d, "2026-12-13")
	assert_eq(int(d["streak"]), 3)
	assert_eq(int(d["used"]), 1)
	assert_eq(int(d["freezes"]), 1)


func test_without_freezes_the_streak_restarts_but_history_stays() -> void:
	var d: Dictionary = SlipStreak.record({}, "2026-12-01")
	for k: int in range(1, 5):
		d = SlipStreak.record(d, _day("2026-12-01", k))
	assert_eq(int(d["streak"]), 5)
	assert_eq(SlipStreak.live(d, "2026-12-10"), 0)
	d = SlipStreak.record(d, "2026-12-10")
	assert_eq(int(d["streak"]), 1)
	assert_eq(int(d["best"]), 5)
	assert_eq(int(d["days"]), 6)
	assert_eq(int(d["freezes"]), 2)


func test_freezes_refill_after_seven_days_of_play() -> void:
	var d: Dictionary = SlipStreak.migrate({"freezes": 0})
	for k: int in 7:
		d = SlipStreak.record(d, _day("2026-11-01", k))
	assert_eq(int(d["freezes"]), 1)
	for k: int in range(7, 21):
		d = SlipStreak.record(d, _day("2026-11-01", k))
	assert_eq(int(d["freezes"]), SlipStreak.MAX_FREEZES)


func test_clock_moved_back_neither_grants_nor_punishes() -> void:
	var d: Dictionary = SlipStreak.record({}, "2026-12-18")
	d = SlipStreak.record(d, "2026-12-19")
	var back: Dictionary = SlipStreak.record(d, "2026-12-17")
	assert_eq(int(back["streak"]), 2)
	assert_eq(int(back["days"]), 2)
	assert_eq(str(back["last"]), "2026-12-19")
	assert_eq(SlipStreak.live(back, "2026-12-17"), 2)


func test_time_zone_change_across_midnight_counts_one_day() -> void:
	var d: Dictionary = SlipStreak.record({}, "2026-12-19")
	# A flight shows the same local date again, then the next one.
	d = SlipStreak.record(d, "2026-12-19")
	d = SlipStreak.record(d, "2026-12-20")
	assert_eq(int(d["streak"]), 2)
	assert_eq(int(d["days"]), 2)


func test_goals_are_three_fixed_per_date() -> void:
	var a: Dictionary = SlipGoals.for_day({}, "2026-12-19", true)
	var b: Dictionary = SlipGoals.for_day({}, "2026-12-19", true)
	assert_eq((a["ids"] as Array).size(), 3)
	assert_eq(a["ids"], b["ids"])
	assert_eq(SlipGoals.for_day(a, "2026-12-19", true), a)
	var unique: Dictionary = {}
	for id: Variant in a["ids"]:
		unique[id] = true
	assert_eq(unique.size(), 3)


func test_goals_without_spins_never_ask_for_spins() -> void:
	for k: int in 120:
		var g: Dictionary = SlipGoals.for_day({}, _day("2027-01-01", k), false)
		assert_false((g["ids"] as Array).has("spin5"))


func test_goal_progress_and_one_point_for_all_three() -> void:
	var g: Dictionary = SlipGoals.for_day({}, "2026-12-19", false)
	var points: int = 0
	for round: int in 3:
		for id: Variant in g["ids"]:
			var def: Dictionary = SlipGoals.goal(str(id))
			var r: Dictionary = SlipGoals.record(g, def["stat"], int(def["target"]))
			g = r["state"]
			if r["all"]:
				points += 1
	assert_true(SlipGoals.all_complete(g))
	assert_eq(points, 1)


func test_combo_goal_keeps_the_best_run() -> void:
	var g: Dictionary = {"key": "x", "ids": ["combo8", "slide40", "clean1"], "progress": {}}
	g = SlipGoals.record(g, "combo", 5)["state"]
	g = SlipGoals.record(g, "combo", 3)["state"]
	assert_eq(SlipGoals.value(g, "combo8"), 5)
	var r: Dictionary = SlipGoals.record(g, "combo", 8)
	assert_eq(r["completed"], ["combo8"] as Array[String])


func test_one_swap_a_day_and_never_a_done_goal() -> void:
	var g: Dictionary = SlipGoals.for_day({}, "2026-12-19", true)
	var first: String = str(g["ids"][0])
	var def: Dictionary = SlipGoals.goal(first)
	var done: Dictionary = SlipGoals.record(g, def["stat"], int(def["target"]))["state"]
	assert_false(SlipGoals.can_swap(done, 0))
	var s: Dictionary = SlipGoals.swap(g, 1)
	assert_ne(str(s["ids"][1]), str(g["ids"][1]))
	assert_eq((s["ids"] as Array).size(), 3)
	assert_false(SlipGoals.can_swap(s, 2))
	assert_eq(SlipGoals.swap(s, 2), s)


func test_looks_unlock_by_stated_conditions() -> void:
	var none: Dictionary = {"stars": 0, "worlds": [], "goal_sets": 0, "days": 0}
	assert_true(SlipLooks.is_unlocked("maple", none))
	assert_false(SlipLooks.is_unlocked("walnut", none))
	var some: Dictionary = {"stars": 30, "worlds": [0, 1, 2], "goal_sets": 5, "days": 7}
	for id: String in ["walnut", "cherry", "painted", "charcoal"]:
		assert_true(SlipLooks.is_unlocked(id, some), id)
	assert_false(SlipLooks.is_unlocked("brass", some))
	assert_eq(SlipLooks.newly_unlocked(none, some).size(), 4)
	var eq: Dictionary = SlipLooks.equipped({"wood": "walnut", "felt": "charcoal", "frame": "brass"}, some)
	assert_eq(eq, {"wood": "walnut", "felt": "charcoal", "frame": "plain"})
	assert_eq(SlipLooks.equipped({"wood": "junk"}, none)["wood"], "maple")


func test_every_look_has_a_reachable_condition() -> void:
	for it: Dictionary in SlipLooks.ITEMS:
		match str(it["need"]):
			"stars":
				assert_lte(int(it["value"]), 90)
			"world":
				assert_lt(int(it["value"]), 5)
			"goals", "days":
				assert_lte(int(it["value"]), 14)


func test_looks_keep_piece_colours_readable() -> void:
	var before: bool = Tokens.dark
	for dark: bool in [false, true]:
		Tokens.dark = dark
		for wood: String in LookPalette.WOODS:
			for felt: String in ["world", "charcoal"]:
				for world: int in 5:
					var f: Color = LookPalette.felt(world, felt)
					for dir: int in 4:
						for spin: bool in [false, true]:
							var body: Color = LookPalette.body(dir, spin, wood)
							var edge: Color = LookPalette.edge(dir, spin, wood)
							var against: float = maxf(Tokens.contrast(body, f), Tokens.contrast(edge, f))
							assert_gte(against, 3.0, "%s %s %d %d dark=%s" % [wood, felt, world, dir, dark])
							assert_gte(Tokens.contrast(BoardPalette.INK, body), 3.0, "ink on %s %d" % [wood, dir])
	Tokens.dark = before


func test_stats_count_and_pick_a_favourite() -> void:
	var s: Dictionary = SlipStats.fresh()
	assert_eq(SlipStats.favourite(s), -1)
	s = SlipStats.slide(s, 1)
	s = SlipStats.slide(s, 1)
	s = SlipStats.slide(s, 2)
	s = SlipStats.win(s, 0, 0, 120)
	s = SlipStats.combo(s, 4)
	s = SlipStats.combo(s, 2)
	assert_eq(int(s["slid"]), 3)
	assert_eq(SlipStats.favourite(s), 1)
	assert_eq(int(s["clean"]), 1)
	assert_eq(int(s["big_clean"]), 1)
	assert_eq(int(s["best_combo"]), 4)
	assert_eq(SlipStats.normalised({"slid": "7"})["slid"], 7)


func test_trophies_none_for_showing_up() -> void:
	assert_eq(SlipAchievements.LIST.size(), 22)
	var ids: Dictionary = {}
	for a: Dictionary in SlipAchievements.LIST:
		ids[a["id"]] = true
		assert_false(str(a["stat"]) in ["opens", "time", "logins"])
		assert_true(Strings.TROPHIES.has(a["id"]), a["id"])
	assert_eq(ids.size(), 22)
	var stars: PackedInt32Array = PackedInt32Array()
	stars.resize(30)
	stars.fill(3)
	var vals: Dictionary = SlipAchievements.values({"slid": 150, "clean": 5}, stars, {"days": 7, "best": 7})
	var done: Array[String] = SlipAchievements.done_ids(vals)
	for id: String in ["slide100", "levels10", "levels30", "perfect30", "clean5", "daily7", "streak7", "worlds"]:
		assert_true(done.has(id), id)
	assert_false(done.has("slide1000"))


func test_every_trophy_has_a_picture() -> void:
	for a: Dictionary in SlipAchievements.LIST:
		assert_true(ResourceLoader.exists(TrophyIcon.path_for(a["stat"])), a["id"])


func test_no_bump_run_goes_on_across_boards() -> void:
	var s: Dictionary = SlipStats.normalised({"best_combo": 9})
	assert_eq(int(s["best_flow"]), 9)
	for k: int in 12:
		s = SlipStats.flow(s, false)
	s = SlipStats.win(s, 0, 0, 30)
	s = SlipStats.flow(s, false)
	assert_eq(int(s["flow"]), 13)
	s = SlipStats.flow(s, true)
	assert_eq(int(s["flow"]), 0)
	assert_eq(int(s["best_flow"]), 13)
