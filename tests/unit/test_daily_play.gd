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
	assert_string_contains(labels, Strings.DAILY)
	assert_string_contains(labels, Strings.LOOKS)


func test_first_win_says_what_is_next() -> void:
	await _boot()
	main.call("_on_finished", true, 2, {"bumps": 1, "hints": 0, "taps": 9, "cells": 30})
	await wait_process_frames(2)
	var text: String = _sheet_text()
	assert_string_contains(text, Strings.FIRST_WIN_NEXT[0])
	assert_string_contains(text, Strings.BEST % 9)


func test_new_best_is_called_out() -> void:
	Save.data["stars"] = {"0": 2}
	Save.data["best"] = {"L0": {"taps": 12, "clean": false}}
	await _boot()
	main.start_game(0)
	await wait_process_frames(2)
	main.call("_on_finished", true, 3, {"bumps": 0, "hints": 0, "taps": 10, "cells": 30})
	await wait_process_frames(2)
	assert_string_contains(_sheet_text(), Strings.NEW_BEST % 10)
	assert_eq(int((Save.get_value("best", {})["L0"] as Dictionary)["taps"]), 10)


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
	var day: String = Engage.past_days()[0]
	main.start_practice(day)
	await wait_process_frames(2)
	assert_not_null(_view())
	main.call("_on_finished", true, 3, {"bumps": 0, "hints": 0})
	assert_eq(int(SlipStreak.migrate(Save.get_value("daily", {}))["days"]), 0)
	assert_eq(Engage.past_days().size(), 7)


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
