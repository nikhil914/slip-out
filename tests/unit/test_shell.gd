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


func _blocked(view: SlipView) -> int:
	for i: int in view.board.bars.size():
		if not view.board.bars[i].spin and SlipDescribe.blocker(view.board, i) >= 0:
			return i
	return -1


func test_one_heart_left_pulses_and_heal_glows() -> void:
	main.start_game(12)
	await wait_process_frames(2)
	var view: SlipView = _view()
	var i: int = _blocked(view)
	assert_gte(i, 0, "level 13 has a blocked piece")
	view.board.refunds = 1
	view.call("_tap", i)
	assert_false(view.heal_glows())
	assert_lt(float(view.get("_row_t")), 0.0)
	view.call("_tap", i)
	assert_eq(view.board.hearts, 1)
	assert_eq(float(view.get("_row_t")), 0.0)
	assert_true(view.heal_glows())
	view.call("_on_heal")
	assert_false(view.heal_glows())


func test_loss_dims_board_and_keeps_blocker() -> void:
	main.start_game(12)
	await wait_process_frames(2)
	var view: SlipView = _view()
	var i: int = _blocked(view)
	var blocker: SlipBar = view.board.bars[SlipDescribe.blocker(view.board, i)]
	for k: int in 3:
		view.call("_tap", i)
	assert_eq(view.board.state, SlipBoard.State.LOST)
	assert_eq(view.lost_blocker, blocker)
	assert_false(view.heal_glows())
	await wait_process_frames(3)
	assert_gt(BarMotion.dim(float(view.get("_lost_t")), false), 0.0)


func test_tap_skips_to_the_win_sheet() -> void:
	main.start_game(0)
	await wait_process_frames(2)
	var view: SlipView = _view()
	while view.board.state == SlipBoard.State.PLAYING:
		view.call("_tap", view.board.free_bar())
	assert_eq(view.board.state, SlipBoard.State.WON)
	assert_true(view.skip_win())
	assert_false(view.skip_win())
	await wait_process_frames(3)
	var sheets: Array[Node] = main.find_children("*", "Sheet", true, false)
	assert_eq(sheets.size(), 1)
	assert_true((sheets[0] as Sheet).has_meta("results"))


func test_tap_shows_all_stars_at_once() -> void:
	var row: StarRow = StarRow.new()
	add_child_autofree(row)
	watch_signals(row)
	row.reveal(3, 0.3)
	assert_true(row.is_revealing())
	assert_true(row.skip())
	assert_false(row.is_revealing())
	assert_false(row.skip())
	await wait_seconds(1.3)
	assert_signal_emit_count(row, "star_shown", 1)


func test_safe_area_scales_to_the_canvas() -> void:
	assert_eq(Ui.insets_for(Vector2i(1080, 2400), Rect2i(0, 0, 1080, 2400), 2400.0), Vector2.ZERO)
	assert_eq(Ui.insets_for(Vector2i(1080, 2400), Rect2i(0, 100, 1080, 2240), 2400.0), Vector2(100, 60))
	var half: Vector2 = Ui.insets_for(Vector2i(540, 1200), Rect2i(0, 50, 540, 1120), 2400.0)
	assert_almost_eq(half.x, 100.0, 0.01)
	assert_almost_eq(half.y, 60.0, 0.01)


func test_safe_area_ignores_odd_values() -> void:
	assert_eq(Ui.insets_for(Vector2i.ZERO, Rect2i(0, 0, 100, 100), 1920.0), Vector2.ZERO)
	assert_eq(Ui.insets_for(Vector2i(1080, 1920), Rect2i(), 1920.0), Vector2.ZERO)
	var wild: Vector2 = Ui.insets_for(Vector2i(1080, 1920), Rect2i(0, 1500, 1080, 100), 1920.0)
	assert_lte(wild.x, 1920.0 * 0.12 + 0.01)
	assert_lte(wild.y, 1920.0 * 0.12 + 0.01)
	assert_eq(Ui.safe_insets(), Vector2.ZERO)


func test_board_gets_most_of_the_screen() -> void:
	main.size = Vector2(1080, 1920)
	main.start_game(12)
	await wait_process_frames(3)
	var canvas: Control = _view().get("_canvas")
	assert_between(canvas.size.y / main.size.y, 0.65, 0.73)


func test_tips_and_counts_leave_the_board_where_it_is() -> void:
	main.start_game(12)
	await wait_process_frames(3)
	var view: SlipView = _view()
	var canvas: Control = view.get("_canvas")
	var pill: Control = view.get("_pill")
	var rect: Rect2 = canvas.get_global_rect()
	var width: float = pill.size.x
	view.call("_show_tip", "", Strings.TIP_STUCK)
	(view.get("_left") as Label).text = Strings.LEFT % 1
	await wait_process_frames(3)
	assert_eq(canvas.get_global_rect(), rect)
	assert_eq(pill.size.x, width)
	var tip: Control = view.get("_tip")
	assert_lte(tip.size.x, canvas.size.x)
	assert_lt(tip.size.y, Tokens.dp(110))


func test_used_up_buttons_look_flat_but_still_answer() -> void:
	main.start_game(12)
	await wait_process_frames(2)
	var view: SlipView = _view()
	var hint: Button = view.get("_hint_btn")
	assert_true(bool(hint.get_meta("ready")))
	view.board.hints = 0
	view.call("_refresh")
	assert_false(bool(hint.get_meta("ready")))
	assert_false(hint.disabled)
	view.call("_on_hint")
	assert_eq((view.get("_tip_label") as Label).text, Strings.HINT_NONE)
