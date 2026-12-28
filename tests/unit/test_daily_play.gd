extends GutTest
## Daily play wired into the app: first launch, home, results, streak freezes,
## practice trays, goals, looks, trophies, personal bests, the hint offer and old saves.

const FIXTURE: String = "user://test_save_1_1.json"

var main: Shell
var _saved: Dictionary


func before_each() -> void:
	_saved = Save.data.duplicate(true)
	Save.data = Save.defaults()


func after_each() -> void:
	Save.data = _saved
	Engage.session_goals.clear()
	Engage.session_all = false


func _boot() -> void:
	main = load("res://main.tscn").instantiate()
	add_child_autofree(main)
	await wait_process_frames(2)


func _view() -> SlipView:
	var found: Array[Node] = main.find_children("*", "SlipView", true, false)
	return found[0] as SlipView if not found.is_empty() else null


func _sheet_text() -> String:
	var sheets: Array[Node] = main.find_children("*", "Sheet", true, false)
	var out: String = ""
	for l: Node in (sheets[0] as Node).find_children("*", "Label", true, false):
		out += (l as Label).text + "\n"
	return out


func test_first_launch_opens_level_one() -> void:
	await _boot()
	var v: SlipView = _view()
	assert_not_null(v)
	assert_eq(v.level_index, 0)


func test_returning_player_sees_home_with_extras() -> void:
	Save.data["stars"] = {"0": 3}
	await _boot()
	assert_null(_view())
	var labels: String = ""
	for b: Node in main.find_children("*", "Button", true, false):
		labels += str((b as Button).accessibility_name) + "|" + (b as Button).text + "\n"
	assert_string_contains(labels, Strings.GOALS_TITLE)
	assert_string_contains(labels, Strings.WEEKEND if SlipDaily.is_weekend(SlipDaily.today_key()) else Strings.DAILY)
	assert_string_contains(labels, Strings.LOOKS)


func test_first_win_says_what_is_next() -> void:
	await _boot()
	main.call("_on_finished", true, 2, {"bumps": 1, "hints": 0, "taps": 9, "cells": 30})
	await wait_process_frames(2)
	var text: String = _sheet_text()
	assert_string_contains(text, Strings.FIRST_WIN_NEXT[0])


func test_results_open_with_a_matching_picture() -> void:
	assert_eq(ResultPicture.kind_for(true, 3, false), "perfect")
	assert_eq(ResultPicture.kind_for(true, 2, false), "clear")
	assert_eq(ResultPicture.kind_for(true, 3, true), "daily")
	assert_eq(ResultPicture.kind_for(false, 0, true), "loss")
	await _boot()
	main.call("_on_finished", false, 0, {"bumps": 3, "hints": 0, "taps": 9, "cells": 30})
	await wait_process_frames(2)
	var found: Array[Node] = main.find_children("*", "ResultPicture", true, false)
	assert_eq(found.size(), 1)
	assert_not_null((found[0] as ResultPicture).texture)


func test_new_no_bump_run_is_called_out() -> void:
	Save.data["stars"] = {"0": 2}
	Save.data["stats"] = {"flow": 10, "best_flow": 10}
	await _boot()
	main.start_game(0)
	await wait_process_frames(2)
	var v: SlipView = _view()
	v.call("_tap", v.board.free_bar())
	main.call("_on_finished", true, 3, {"bumps": 0, "hints": 0, "cells": 30})
	await wait_process_frames(2)
	assert_string_contains(_sheet_text(), Strings.FLOW_NEW % 11)


func test_trophy_earned_while_playing_is_told() -> void:
	Save.data["stars"] = {"0": 2}
	Save.data["stats"] = {"slid": 99}
	await _boot()
	main.start_game(0)
	await wait_process_frames(2)
	var v: SlipView = _view()
	v.call("_tap", v.board.free_bar())
	main.call("_on_finished", true, 3, {"bumps": 0, "hints": 0, "cells": 30})
	await wait_process_frames(2)
	assert_string_contains(_sheet_text(), Strings.NEW_TROPHY % (Strings.TROPHIES["slide100"] as Array)[0])


func test_daily_after_a_missed_day_uses_a_freeze() -> void:
	var today: String = SlipDaily.today_key()
	var two_ago: String = SlipDaily.key_for(Time.get_date_dict_from_unix_time((SlipDaily.day_number(today) - 2) * 86400))
	Save.data["stars"] = {"0": 3}
	Save.data["daily"] = {"last": two_ago, "streak": 5, "best": 5, "stars": {two_ago: 3}}
	await _boot()
	main.start_daily()
	await wait_process_frames(2)
	main.call("_on_finished", true, 3, {"bumps": 0, "hints": 0})
	await wait_process_frames(2)
	var d: Dictionary = Save.get_value("daily", {})
	assert_eq(int(d["streak"]), 6)
	assert_eq(int(d["freezes"]), 1)
	assert_string_contains(_sheet_text(), Strings.FREEZE_KEPT)


func test_practice_trays_leave_the_streak_alone() -> void:
	Save.data["stars"] = {"0": 3}
	await _boot()
	var day: String = "2026-11-03"
	main.start_practice(day)
	await wait_process_frames(2)
	assert_not_null(_view())
	main.call("_on_finished", true, 3, {"bumps": 0, "hints": 0})
	assert_eq(int(SlipStreak.migrate(Save.get_value("daily", {}))["days"]), 0)


func test_daily_share_has_no_spoilers_or_links() -> void:
	Save.data["stars"] = {"0": 3}
	await _boot()
	main.start_daily()
	await wait_process_frames(2)
	var text: String = main.call("_finish_daily", 2, {"bumps": 1})
	assert_string_contains(text, "★★☆")
	assert_false(text.contains("http"))


func test_play_events_feed_stats_and_goals() -> void:
	Save.data["stars"] = {"0": 3}
	Save.data["goals"] = {"key": SlipDaily.today_key(), "ids": ["slide40", "combo8", "clean1"], "progress": {}, "swapped": false, "done": false}
	await _boot()
	main.start_game(1)
	await wait_process_frames(2)
	var v: SlipView = _view()
	v.call("_tap", v.board.free_bar())
	v.call("_tap", v.board.free_bar())
	assert_eq(int(Engage.stats()["slid"]), 2)
	assert_eq(SlipGoals.value(Engage.goals(), "slide40"), 2)
	assert_eq(SlipGoals.value(Engage.goals(), "combo8"), 2)


func test_goal_swap_from_the_sheet() -> void:
	Save.data["stars"] = {"0": 3}
	await _boot()
	var before: Array = (Engage.goals()["ids"] as Array).duplicate()
	main.show_goals()
	await wait_process_frames(2)
	Engage.swap_goal(0)
	var after: Dictionary = Engage.goals()
	assert_ne(str(after["ids"][0]), str(before[0]))
	assert_false(SlipGoals.can_swap(after, 1))


func test_looks_and_trophies_sheets_open_and_equip() -> void:
	Save.data["stars"] = {}
	for i: int in 12:
		Save.data["stars"][str(i)] = 3
	await _boot()
	main.show_looks()
	await wait_process_frames(2)
	Engage.equip("walnut")
	assert_eq(LookPalette.look["wood"], "walnut")
	Engage.equip("brass")
	assert_eq(LookPalette.look["frame"], "plain")
	main.show_trophies()
	await wait_process_frames(2)
	assert_string_contains(_sheet_text(), (Strings.TROPHIES["levels10"] as Array)[0])
	Save.data["look"] = {}
	Engage.apply_look()


func test_three_losses_offer_the_hint_once() -> void:
	Save.data["stars"] = {"0": 3}
	await _boot()
	for k: int in 3:
		main.start_game(1)
		await wait_process_frames(1)
		main.call("_on_finished", false, 0, {"bumps": 3, "hints": 0})
	main.start_game(1)
	await wait_process_frames(3)
	assert_eq((_view().get("_tip_label") as Label).text, Strings.TIP_STUCK)
	main.start_game(1)
	await wait_process_frames(3)
	assert_ne((_view().get("_tip_label") as Label).text, Strings.TIP_STUCK)


func test_two_losses_give_one_heart_more_until_the_clear() -> void:
	Save.data["stars"] = {"0": 3}
	await _boot()
	for k: int in 2:
		main.start_game(1)
		await wait_process_frames(1)
		assert_eq(_view().board.hearts, 3)
		main.call("_on_finished", false, 0, {"bumps": 3, "hints": 0})
	main.start_game(1)
	await wait_process_frames(3)
	assert_eq(_view().board.hearts, 4)
	assert_eq((_view().get("_tip_label") as Label).text, Strings.TIP_EXTRA_HEART)
	main.call("_on_finished", true, 3, {"bumps": 0, "hints": 0})
	main.start_game(1)
	await wait_process_frames(1)
	assert_eq(_view().board.hearts, 3)


func test_calendar_opens_and_a_caught_up_day_leaves_the_streak() -> void:
	Save.data["stars"] = {"0": 3}
	await _boot()
	main.show_calendar()
	await wait_process_frames(2)
	var today: String = SlipDaily.today_key()
	var month: String = SlipCalendar.month_of(today)
	assert_eq(main.find_children("*", "CalendarDay", true, false).size(), SlipCalendar.days_in(month))
	main.show_calendar(SlipCalendar.previous_month(month))
	await wait_process_frames(2)
	assert_eq(main.find_children("*", "CalendarDay", true, false).size(), SlipCalendar.days_in(SlipCalendar.previous_month(month)))
	var day: String = SlipCalendar.day_key(month, 1)
	main.start_catch_up(day)
	await wait_process_frames(2)
	main.call("_on_finished", true, 2, {"bumps": 1, "hints": 0})
	var d: Dictionary = Engage.daily()
	assert_eq(SlipCalendar.stars_on(d, day), 2)
	assert_eq(int(d["days"]), 0)
	assert_eq(int(d["streak"]), 0)


func test_endless_goes_on_and_keeps_the_level_in_progress() -> void:
	for i: int in 5:
		Save.data["stars"][str(i)] = 3
	Save.data["run"] = {"key": "L5", "actions": [0]}
	await _boot()
	assert_false(Engage.endless_open())
	Save.data["stars"]["5"] = 1
	assert_true(Engage.endless_open())
	main.start_endless()
	await wait_process_frames(2)
	var first: String = str(Engage.endless()["key"])
	var v: SlipView = _view()
	assert_false((v.get("_heal_btn") as Button).visible)
	v.call("_tap", v.board.free_bar())
	var left: int = v.board.bars.size()
	assert_eq(str(Save.run()["key"]), "L5")
	main.show_home()
	await wait_process_frames(2)
	main.start_endless()
	await wait_process_frames(2)
	assert_eq(str(Engage.endless()["key"]), first)
	assert_eq(_view().board.bars.size(), left)
	main.call("_on_finished", true, 2, {"bumps": 1, "hints": 0, "hearts": 2})
	await wait_process_frames(2)
	assert_string_contains(_sheet_text(), Strings.ENDLESS_CLEAR % 1)
	main.start_endless()
	await wait_process_frames(2)
	assert_eq(_view().board.hearts, 2)
	main.call("_on_finished", false, 0, {"bumps": 2, "hints": 0, "hearts": 0})
	await wait_process_frames(2)
	assert_string_contains(_sheet_text(), Strings.ENDLESS_SCORE % 1)
	assert_string_contains(_sheet_text(), Strings.ENDLESS_NEW_BEST % 1)
	assert_eq(str(Engage.endless()["key"]), "")
	assert_eq(str(Save.run()["key"]), "L5")


func _click(view: SlipView, bar: SlipBar) -> void:
	for down: bool in [true, false]:
		var e: InputEventMouseButton = InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = view.stage.piece_rect(bar).get_center()
		view.call("_on_board_input", e)


func test_tap_twice_picks_first_and_slides_second() -> void:
	Save.data["stars"] = {"0": 3}
	Save.data["tap_twice"] = true
	Save.data["graphics"] = Quality.SETTING_SIMPLE
	await _boot()
	main.start_game(0)
	await wait_process_frames(3)
	var v: SlipView = _view()
	var total: int = v.board.bars.size()
	var bar: SlipBar = v.board.bars[v.board.free_bar()]
	_click(v, bar)
	assert_eq(v.board.bars.size(), total)
	assert_eq(v.get("_preview"), bar)
	var blocked: SlipBar = null
	for b: SlipBar in v.board.bars:
		if not v.board.is_free(b):
			blocked = b
	_click(v, blocked)
	assert_eq(v.board.hearts, 3)
	_click(v, bar)
	assert_eq(v.board.bars.size(), total)
	_click(v, bar)
	assert_eq(v.board.bars.size(), total - 1)


func test_weekend_run_from_before_1_4_starts_over() -> void:
	assert_false(SlipRun.fits({"key": "D2026-12-26", "actions": [0]}))
	assert_true(SlipRun.fits({"key": "D2026-12-25", "actions": [0]}))
	assert_true(SlipRun.fits({"key": "L4", "actions": [0]}))
	assert_true(SlipRun.fits(SlipRun.new("D2026-12-26").to_dict()))


func test_a_1_1_save_loads_with_nothing_lost() -> void:
	var old: Dictionary = {
		"version": 1, "stars": {"0": 3, "1": 2, "7": 1}, "tips": {"tap": true}, "run": {"key": "L2", "actions": [0, 1]},
		"last_level": 7, "daily": {"last": "2026-12-18", "streak": 3, "best": 4, "stars": {"2026-12-18": 2}},
		"sound": false, "haptics": true, "sfx_volume": 0.4, "music_volume": 0.2, "theme": 2, "text_size": 1,
		"reduce_motion": 1, "aid": true, "left_handed": true,
	}
	var f: FileAccess = FileAccess.open(FIXTURE, FileAccess.WRITE)
	f.store_string(JSON.stringify(old))
	f.close()
	Save.load_data(FIXTURE)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FIXTURE))
	assert_eq(Save.total_stars(), 6)
	assert_eq(str(Save.run()["key"]), "L2")
	assert_false(Save.sound_on())
	assert_eq(int(Save.get_value("graphics", -1)), 0)
	assert_eq(int(Save.get_value("shake", -1)), 2)
	var d: Dictionary = SlipStreak.migrate(Save.get_value("daily", {}))
	assert_eq(int(d["streak"]), 3)
	assert_eq(int(d["best"]), 4)
	assert_eq(int(d["days"]), 1)
	assert_eq(SlipStats.normalised(Save.get_value("stats", {}))["slid"], 0)
	assert_eq(SlipLooks.equipped(Save.get_value("look", {}), Engage.looks_progress())["wood"], "maple")
