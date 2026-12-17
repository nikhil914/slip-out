extends GutTest
## Boots the real main scene and walks the screens, so a broken screen fails the suite.

var main: Shell
var _saved: Dictionary


func before_each() -> void:
	_saved = Save.data.duplicate(true)
	Save.data = Save.defaults()
	main = load("res://main.tscn").instantiate()
	add_child_autofree(main)
	await wait_process_frames(2)


func after_each() -> void:
	Save.data = _saved


func _view() -> SlipView:
	var found: Array[Node] = main.find_children("*", "SlipView", true, false)
	return found[0] as SlipView if not found.is_empty() else null


func test_every_screen_opens() -> void:
	main.show_levels()
	await wait_process_frames(2)
	main.show_settings()
	await wait_process_frames(2)
	main.show_credits()
	await wait_process_frames(2)
	main.show_help()
	await wait_process_frames(2)
	main.show_home()
	await wait_process_frames(2)
	pass_test("screens opened")


func test_game_records_actions_and_resumes() -> void:
	main.start_game(0)
	await wait_process_frames(2)
	var view: SlipView = _view()
	assert_not_null(view)
	var before: int = view.board.bars.size()
	view.call("_tap", view.board.free_bar())
	assert_eq(view.board.bars.size(), before - 1)
	assert_eq(str(Save.run().get("key", "")), "L0")
	assert_eq(main.run_left("L0", SlipRun.from_dict(Save.run()).actions), before - 1)
	main.start_game(0, true)
	await wait_process_frames(2)
	assert_eq(_view().board.bars.size(), before - 1)


func test_every_piece_has_a_screen_reader_name() -> void:
	main.start_game(12)
	await wait_process_frames(3)
	var view: SlipView = _view()
	var access: Control = view.get("_access")
	assert_eq(access.get_child_count(), view.board.bars.size())
	for b: Node in access.get_children():
		assert_ne((b as Button).accessibility_name, "")


func test_winning_saves_stars_and_opens_next() -> void:
	main.start_game(0)
	await wait_process_frames(2)
	main.call("_on_finished", true, 3, {"bumps": 0, "hints": 0})
	await wait_process_frames(2)
	assert_eq(Save.stars(0), 3)
	assert_true(SlipProgress.is_open(1, Save.star_list(main.level_count())))
	assert_eq(Save.run(), {})


func test_daily_win_starts_a_streak() -> void:
	main.start_daily()
	await wait_process_frames(2)
	main.call("_on_finished", true, 2, {"bumps": 1, "hints": 0})
	var d: Dictionary = Save.get_value("daily", {})
	assert_eq(int(d.get("streak", 0)), 1)
	assert_eq(str(d.get("last", "")), SlipDaily.today_key())


func test_hint_and_heal_tips_explain_when_unusable() -> void:
	main.start_game(0)
	await wait_process_frames(2)
	var view: SlipView = _view()
	view.call("_on_heal")
	assert_eq((view.get("_tip_label") as Label).text, Strings.HEAL_NONE)
