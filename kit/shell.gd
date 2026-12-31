class_name Shell
extends Control
## Main scene: home, level map, settings, help, credits, game host, sheets and back handling.
## main.gd plugs the game in through the hooks in the first block.

var _bg: ColorRect
var _root: MarginContainer
var _sheet: Sheet
var _screen: String = ""
var _level: int = 0
var _key: String = ""
var _game: Control
var _reset_armed: bool = false
var _away: int = 0
var _watch: QualityWatch
var _overlay: Label
var _overlay_t: float = 0.0
var _version_taps: int = 0
## Trophies, looks and the no-bump run when the board on screen started.
var _snap: Dictionary = {}


func level_count() -> int:
	return 0


func level_name(level: int) -> String:
	return Strings.LEVEL_NUMBER % (level + 1)


func is_hard(_index: int) -> bool:
	return false


## Game control for a board key (see Engage.finish) with saved actions replayed.
## It has signals finished(won: bool, stars: int, info: Dictionary) and acted(actions: Array[int]).
func make_game(_game_key: String, _actions: Array[int]) -> Control:
	return Control.new()


## Pieces left on a saved run, for the Continue card.
func run_left(_game_key: String, _actions: Array[int]) -> int:
	return 0


func world_colour(_world: int) -> Color:
	return Tokens.c("primary")


## Small drawing for help card i.
func help_picture(_i: int) -> Control:
	return Control.new()


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg = ColorRect.new()
	_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg)
	_root = MarginContainer.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	get_viewport().size_changed.connect(_fit_safe_area)
	Engage.level_count = level_count()
	_watch = QualityWatch.new(int(Save.get_value("graphics_auto", 0)), int(Save.get_value("simple_offer", 0)) != 0)
	Save.put("daily", SlipStreak.migrate(Save.get_value("daily", {})))
	_away = Engage.days_away()
	apply_settings()
	# A first launch goes straight to level 1; home and its extras come after the first win.
	if Save.total_stars() == 0 and Save.run().is_empty() and level_count() > 0:
		start_game(0)
	else:
		show_home()


func apply_settings() -> void:
	var mode: int = int(Save.get_value("theme", 0))
	if mode == 0:
		Tokens.dark = DisplayServer.is_dark_mode() if DisplayServer.is_dark_mode_supported() else true
	else:
		Tokens.dark = mode == 2
	Tokens.text_scale = Tokens.TEXT_SCALES[clampi(int(Save.get_value("text_size", 0)), 0, 2)]
	var rm: int = int(Save.get_value("reduce_motion", -1))
	Tokens.reduce_motion = DisplayServer.accessibility_should_reduce_animation() if rm < 0 else rm == 1
	theme = Ui.theme()
	Engage.apply_look()
	_bg.color = Tokens.c("bg")
	var pad: int = Tokens.space(4)
	for side: String in ["left", "right"]:
		_root.add_theme_constant_override("margin_" + side, pad)
	_fit_safe_area()
	Sfx.apply_settings()


## Keeps the screens clear of the display cutout and the gesture bar.
func _fit_safe_area() -> void:
	var inset: Vector2 = Ui.safe_insets()
	var pad: float = Tokens.space(4)
	_root.add_theme_constant_override("margin_top", int(maxf(pad, inset.x + Tokens.space(1))))
	_root.add_theme_constant_override("margin_bottom", int(maxf(pad, inset.y + Tokens.space(1))))


func _process(delta: float) -> void:
	if _overlay != null:
		_overlay_t -= delta
		if _overlay_t <= 0.0:
			_overlay_t = 0.5
			_overlay.text = "%d fps\n%d draw calls\n%d primitives" % [
				Engine.get_frames_per_second(),
				Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
				Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
			]
	if _screen != "game" or _game == null or not Quality.is_auto() or _sheet != null:
		return
	var view: SlipView = _game as SlipView
	if view == null or view.stage == null or not view.stage.is_3d():
		return
	match _watch.record(delta):
		"down":
			Save.set_value("graphics_auto", _watch.level)
			view.set_stage(SlipStage3D.new(view, _watch.level))
		"offer":
			_offer_simple_board()


## Asked once, only when Saver still runs slowly; never switches without the player.
func _offer_simple_board() -> void:
	var sheet: Sheet = _open_sheet()
	sheet.content.add_child(Ui.label(Strings.SIMPLE_OFFER, "title", "text"))
	sheet.content.add_child(Ui.label(Strings.SIMPLE_OFFER_SUB, "label", "text_muted"))
	var yes: Button = Ui.button(Strings.SIMPLE_YES, func() -> void:
		Save.set_value("simple_offer", 1)
		Save.set_value("graphics", Quality.SETTING_SIMPLE)
		_close_sheet()
		var view: SlipView = _game as SlipView
		if view != null:
			view.set_stage(SlipStage2D.new(view)))
	sheet.content.add_child(yes)
	sheet.content.add_child(Ui.button(Strings.SIMPLE_NO, func() -> void:
		Save.set_value("simple_offer", 2)
		_close_sheet(), true))
	yes.grab_focus.call_deferred(true)


## Debug builds only: fps, draw calls and primitives in the top corner.
func toggle_perf_overlay() -> void:
	if _overlay != null:
		_overlay.queue_free()
		_overlay = null
		return
	if not OS.is_debug_build():
		return
	_overlay = Ui.label("", "caption", "text", HORIZONTAL_ALIGNMENT_LEFT)
	_overlay.position = Vector2(Tokens.dp(8), Tokens.dp(8))
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_overlay)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		go_back()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_CLOSE_REQUEST:
		Save.flush()
	elif what == NOTIFICATION_APPLICATION_RESUMED and _root != null:
		_fit_safe_area()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		go_back()
		get_viewport().set_input_as_handled()


func go_back() -> void:
	if _sheet != null:
		var leave: bool = _sheet.has_meta("results")
		_close_sheet()
		if leave:
			_leave_game()
		return
	match _screen:
		"game":
			_leave_game()
		"levels", "settings":
			show_home()
		"credits":
			show_settings()
		_:
			_ask_quit()


# Home -----------------------------------------------------------------------

func show_home() -> void:
	_set_screen("home")
	var extras: bool = Engage.extras_open()
	# With all four cards the logo gives way, so the buttons below still fit a 16:9 screen.
	var full: bool = extras and Engage.endless_open()
	var scroll: PageScroll = PageScroll.new()
	var box: VBoxContainer = Ui.vbox(Tokens.space(2))
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var top: HBoxContainer = Ui.hbox()
	top.add_child(Ui.spacer())
	top.add_child(Icon.button("help", Strings.HELP, show_help))
	top.add_child(Icon.button("gear", Strings.SETTINGS, show_settings))
	box.add_child(top)
	if _away >= 2 and extras:
		box.add_child(Ui.label(Strings.WELCOME, "title", "primary"))
		_away = 0
	var logo: Control = help_picture(-1)
	logo.custom_minimum_size = Vector2(0, Tokens.dp(60 if full else (100 if extras else 130)))
	box.add_child(logo)
	box.add_child(Ui.label(Strings.APP, "headline" if full else "display", "text"))
	if not extras:
		box.add_child(Ui.label(Strings.TAGLINE, "body", "text_muted"))
	box.add_child(Ui.spacer(Tokens.dp(4)))
	var stars: PackedInt32Array = Save.star_list(level_count())
	var cont: Button = _continue_card(stars)
	box.add_child(cont)
	if extras:
		box.add_child(_daily_row())
		box.add_child(_goals_card())
		if full:
			box.add_child(_endless_card())
	# Wraps, so large text never makes the page wider than the screen.
	var row: HFlowContainer = HFlowContainer.new()
	row.add_theme_constant_override("h_separation", Tokens.space(2))
	row.add_theme_constant_override("v_separation", Tokens.space(2))
	var lv: Button = Ui.button(Strings.LEVELS, func() -> void: show_levels(), true)
	lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(lv)
	if extras:
		var looks: Button = Ui.button(Strings.LOOKS, show_looks, true)
		looks.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(looks)
		var tro: Button = Ui.button(Strings.TROPHIES_TITLE, show_trophies, true)
		tro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(tro)
	box.add_child(row)
	if not extras:
		box.add_child(Ui.label(Strings.STARS_TOTAL % [Save.total_stars(), level_count() * 3], "label", "text_muted"))
	scroll.add_child(box)
	_root.add_child(scroll)
	cont.grab_focus.call_deferred(true)


func _card(icon_kind: String, title: String, sub: String, primary: bool, on_press: Callable) -> Button:
	var b: Button = Button.new()
	if not primary:
		b.theme_type_variation = "SecondaryButton"
	b.custom_minimum_size = Vector2(0, Tokens.dp(76))
	b.accessibility_name = "%s, %s" % [title, sub]
	var fg: Color = Tokens.c("on_primary") if primary else Tokens.c("text")
	var row: HBoxContainer = Ui.hbox(Tokens.space(3))
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(Ui.spacer(0))
	var icon: Icon = Icon.make(icon_kind, fg, Tokens.dp(30))
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon)
	var col: VBoxContainer = Ui.vbox(0)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t: Label = Ui.label(title, "title", "text", HORIZONTAL_ALIGNMENT_LEFT)
	t.add_theme_color_override("font_color", fg)
	var s: Label = Ui.label(sub, "label", "text", HORIZONTAL_ALIGNMENT_LEFT)
	s.add_theme_color_override("font_color", Color(fg, 0.85))
	col.add_child(t)
	col.add_child(s)
	row.add_child(col)
	b.add_child(row)
	row.add_theme_constant_override("separation", Tokens.space(4))
	b.pressed.connect(func() -> void:
		Sfx.play("tap")
		on_press.call())
	return b


func _continue_card(stars: PackedInt32Array) -> Button:
	var run: Dictionary = Save.run()
	var key: String = str(run.get("key", ""))
	var actions: Array[int] = SlipRun.from_dict(run).actions
	if key.begins_with("L") and not actions.is_empty():
		var lvl: int = int(key.substr(1))
		if lvl >= 0 and lvl < level_count():
			var sub: String = Strings.CONTINUE_RUN % [lvl + 1, run_left(key, actions)]
			return _card("play", Strings.CONTINUE, sub, true, func() -> void: start_game(lvl, true))
	var cur: int = SlipProgress.current(stars)
	if cur < 0:
		return _card("map", Strings.LEVELS, Strings.ALL_CLEAR % level_count(), true, func() -> void: show_levels())
	var title: String = Strings.PLAY if Save.total_stars() == 0 else Strings.CONTINUE
	var sub2: String = Strings.CONTINUE_LEVEL % [cur + 1, Strings.WORLDS[SlipWorlds.of(cur) % Strings.WORLDS.size()]]
	return _card("play", title, sub2, true, func() -> void: start_game(cur))


## The daily card with the month calendar beside it.
func _daily_row() -> HBoxContainer:
	var row: HBoxContainer = Ui.hbox(Tokens.space(2))
	var card: Button = _daily_card()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(card)
	var cal: Button = Icon.button("calendar", Strings.CALENDAR, func() -> void: show_calendar(), false)
	cal.custom_minimum_size = Vector2(Tokens.dp(64), Tokens.dp(76))
	row.add_child(cal)
	return row


func _endless_card() -> Button:
	var d: Dictionary = Engage.endless()
	var k: Dictionary = SlipEndless.parse(str(d["key"]))
	var sub: String = Strings.ENDLESS_SUB
	if not k.is_empty():
		sub = Strings.ENDLESS_SUB_RUN % [int(k["board"]) + 1, _endless_hearts(d), int(d["best"])]
	elif int(d["best"]) > 0:
		sub = Strings.ENDLESS_SUB_BEST % int(d["best"])
	return _card("retry", Strings.ENDLESS, sub, false, start_endless)


## Hearts left on the endless board being played.
func _endless_hearts(d: Dictionary) -> int:
	var run: SlipRun = SlipRun.from_dict(d)
	var level: SlipLevel = SlipEndless.level_for(run.key)
	if run.actions.is_empty():
		return level.hearts
	return SlipRun.replay(SlipGenerator.generate(level, 40), run.actions).hearts


func _daily_card() -> Button:
	var today: String = SlipDaily.today_key()
	var d: Dictionary = Engage.daily()
	var streak: int = SlipStreak.live(d, today)
	var done: Dictionary = d.get("stars", {})
	var sub: String = Strings.DAILY_STREAK % [streak, int(d["freezes"])]
	if done.has(today):
		sub = Strings.DAILY_DONE_STREAK % [int(done[today]), streak]
	elif SlipStreak.pending_freezes(d, today) > 0:
		sub = Strings.FREEZE_WILL
	var run: Dictionary = Save.run()
	var resume: bool = str(run.get("key", "")) == "D" + today
	var title: String = Strings.WEEKEND if SlipDaily.is_weekend(today) else Strings.DAILY
	var b: Button = _card("flame", title, sub, false, func() -> void:
		if done.has(today):
			show_calendar()
		else:
			start_daily(resume))
	return b


func _goals_card() -> Button:
	var g: Dictionary = Engage.goals()
	var n: int = 0
	for id: Variant in g["ids"]:
		if SlipGoals.is_complete(g, str(id)):
			n += 1
	var sub: String = Strings.GOALS_DONE_SUB if n >= 3 else Strings.GOALS_SUB % n
	return _card("check", Strings.GOALS_TITLE, sub, false, show_goals)


func show_goals() -> void:
	var sheet: Sheet = _open_sheet()
	sheet.content.add_child(Ui.label(Strings.GOALS_TITLE, "headline", "text"))
	sheet.content.add_child(Ui.label(Strings.GOALS_HELP, "label", "text_muted"))
	var g: Dictionary = Engage.goals()
	var first: Control = null
	for i: int in (g["ids"] as Array).size():
		var id: String = str(g["ids"][i])
		var def: Dictionary = SlipGoals.goal(id)
		var row: HBoxContainer = Ui.hbox(Tokens.space(2))
		var done: bool = SlipGoals.is_complete(g, id)
		var icon: Icon = Icon.make("check" if done else "star", Tokens.c("success") if done else Tokens.c("outline"), Tokens.dp(24))
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(icon)
		var target: int = int(def["target"])
		var text: String = Strings.GOAL_ROW % [Strings.GOALS.get(id, id), mini(SlipGoals.value(g, id), target), target]
		var l: Label = Ui.label(text, "body", "text", HORIZONTAL_ALIGNMENT_LEFT)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(l)
		if SlipGoals.can_swap(g, i):
			var idx: int = i
			var sw: Button = Ui.button(Strings.SWAP, func() -> void:
				Engage.swap_goal(idx)
				show_goals(), true)
			sw.accessibility_name = "%s, %s" % [Strings.SWAP, Strings.GOALS.get(id, id)]
			row.add_child(sw)
			if first == null:
				first = sw
		row.accessibility_name = text
		sheet.content.add_child(row)
	if bool(g.get("swapped", false)):
		sheet.content.add_child(Ui.label(Strings.SWAP_USED, "caption", "text_muted"))
	var ok: Button = Ui.button(Strings.BACK, func() -> void:
		_close_sheet()
		show_home())
	sheet.content.add_child(ok)
	(first if first != null else ok).grab_focus.call_deferred(true)


## This month or the last one, one button per day.
func show_calendar(month: String = "") -> void:
	var today: String = SlipDaily.today_key()
	var now: String = SlipCalendar.month_of(today)
	var shown: String = month if month != "" else now
	var d: Dictionary = Engage.daily()
	var title: String = Strings.MONTH_TITLE % [Strings.MONTHS[int(shown.substr(5, 2)) - 1], int(shown.substr(0, 4))]
	var sheet: Sheet = _open_sheet()
	var head: HBoxContainer = Ui.hbox(Tokens.space(1))
	var back: Button = Icon.button("back", Strings.MONTH_BACK, func() -> void: show_calendar(SlipCalendar.previous_month(now)))
	var next: Button = Icon.button("next", Strings.MONTH_NEXT, func() -> void: show_calendar(now))
	# Kept in place but empty when there is no month that way, so the title stays centred.
	for pair: Array in [[back, shown == now], [next, shown != now]]:
		if not pair[1]:
			(pair[0] as Button).disabled = true
			(pair[0] as Button).focus_mode = Control.FOCUS_NONE
			(pair[0] as Button).modulate.a = 0.0
	head.add_child(back)
	var title_l: Label = Ui.label(title, "title", "text")
	title_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title_l)
	head.add_child(next)
	sheet.content.add_child(head)
	var count: String = Strings.CALENDAR_COUNT % [SlipCalendar.filled(d, shown), SlipCalendar.days_in(shown)]
	if SlipCalendar.is_complete(d, shown):
		count = Strings.CALENDAR_FULL % Strings.MONTHS[int(shown.substr(5, 2)) - 1]
	sheet.content.add_child(Ui.label(count, "title", "primary"))
	var grid: GridContainer = GridContainer.new()
	grid.columns = 7
	grid.add_theme_constant_override("h_separation", 0)
	grid.add_theme_constant_override("v_separation", int(Tokens.dp(2)))
	for name_: String in Strings.WEEKDAYS:
		var wl: Label = Ui.label(name_, "caption", "text_muted")
		wl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(wl)
	for blank: int in SlipDaily.weekday(shown + "-01"):
		grid.add_child(Ui.spacer(0))
	for n: int in range(1, SlipCalendar.days_in(shown) + 1):
		grid.add_child(_day_button(d, SlipCalendar.day_key(shown, n), n, today))
	sheet.content.add_child(grid)
	sheet.content.add_child(Ui.label(Strings.CALENDAR_HELP, "caption", "text_muted"))
	var ok: Button = Ui.button(Strings.BACK, _close_sheet)
	sheet.content.add_child(ok)
	ok.grab_focus.call_deferred(true)


func _day_button(d: Dictionary, day: String, n: int, today: String) -> CalendarDay:
	var b: CalendarDay = CalendarDay.new()
	b.day = n
	b.stars = SlipCalendar.stars_on(d, day)
	if b.stars > 0:
		b.kind = CalendarDay.Kind.CLEARED
	elif day == today:
		b.kind = CalendarDay.Kind.TODAY
	elif SlipDaily.day_number(day) < SlipDaily.day_number(today):
		b.kind = CalendarDay.Kind.MISSED
	b.accessibility_name = b.describe(day)
	b.pressed.connect(func() -> void:
		if b.kind == CalendarDay.Kind.AHEAD:
			Sfx.play("soft")
			return
		Sfx.play("tap")
		if b.kind == CalendarDay.Kind.TODAY:
			start_daily(str(Save.run().get("key", "")) == "D" + today)
		elif SlipCalendar.can_catch_up(d, day, today):
			start_catch_up(day)
		else:
			start_practice(day))
	return b


func show_looks() -> void:
	var sheet: Sheet = _open_sheet()
	sheet.content.add_child(Ui.label(Strings.LOOKS, "headline", "text"))
	sheet.content.add_child(Ui.label(Strings.LOOKS_HELP, "label", "text_muted"))
	var progress: Dictionary = Engage.looks_progress()
	var first: Button = null
	for kind: String in SlipLooks.KINDS:
		sheet.content.add_child(Ui.label(Strings.LOOK_KINDS[kind], "title", "text", HORIZONTAL_ALIGNMENT_LEFT))
		for it: Dictionary in SlipLooks.ITEMS:
			if it["kind"] != kind:
				continue
			var id: String = it["id"]
			var open: bool = SlipLooks.is_unlocked(id, progress)
			var used: bool = str(LookPalette.look.get(kind, "")) == id
			var b: Button = _row_button(Strings.LOOK_NAMES[id], Strings.LOOK_IN_USE if used else (Strings.LOOK_USE if open else ""))
			var swatch: LookSwatch = LookSwatch.make(id, not open)
			(b.get_meta("value") as Label).get_parent().add_child(swatch)
			(b.get_meta("value") as Label).get_parent().move_child(swatch, 0)
			var need: String = Engage.look_need(id)
			if not open:
				(b.get_meta("value") as Label).text = need
				(b.get_meta("value") as Label).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				(b.get_meta("value") as Label).custom_minimum_size.x = Tokens.dp(150)
				b.accessibility_name = Strings.LOOK_LOCKED % [Strings.LOOK_NAMES[id], need]
			else:
				b.accessibility_name = "%s, %s" % [Strings.LOOK_NAMES[id], Strings.LOOK_IN_USE if used else Strings.LOOK_USE]
			b.pressed.connect(func() -> void:
				if not open:
					Sfx.play("soft")
					return
				Sfx.play("tap")
				Engage.equip(id)
				show_looks())
			sheet.content.add_child(b)
			if first == null:
				first = b
	var ok: Button = Ui.button(Strings.BACK, _close_sheet)
	sheet.content.add_child(ok)
	first.grab_focus.call_deferred(true)


func show_trophies() -> void:
	var sheet: Sheet = _open_sheet()
	sheet.content.add_child(Ui.label(Strings.TROPHIES_TITLE, "headline", "text"))
	sheet.content.add_child(Ui.label(Strings.STATS_TITLE, "title", "text", HORIZONTAL_ALIGNMENT_LEFT))
	var st: Dictionary = Engage.stats()
	var d: Dictionary = Engage.daily()
	var vals: Dictionary = SlipAchievements.values(st, Engage.stars(), d, int(Engage.endless()["best"]))
	var fav: int = SlipStats.favourite(st)
	var nums: Array[String] = [
		str(int(d["days"])),
		str(SlipStreak.live(d, SlipDaily.today_key())),
		str(int(d["best"])),
		"%d/%d" % [int(vals["cleared"]), level_count()],
		"%d/%d" % [Save.total_stars(), level_count() * 3],
		str(int(vals["perfect"])),
		str(int(st["slid"])),
		str(int(st["clean"])),
		str(int(st["spins"])),
		str(int(st["best_flow"])),
		str(int(Engage.endless()["best"])),
		Strings.DIR_NAMES[fav] if fav >= 0 else Strings.STAT_NONE,
	]
	for i: int in Strings.STAT_ROWS.size():
		var row: HBoxContainer = Ui.hbox()
		var name_l: Label = Ui.label(Strings.STAT_ROWS[i], "body", "text_muted", HORIZONTAL_ALIGNMENT_LEFT)
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name_l)
		row.add_child(Ui.label(nums[i], "body", "text", HORIZONTAL_ALIGNMENT_RIGHT))
		row.accessibility_name = "%s, %s" % [Strings.STAT_ROWS[i], nums[i]]
		sheet.content.add_child(row)
	sheet.content.add_child(Ui.label(Strings.TROPHIES_TITLE, "title", "text", HORIZONTAL_ALIGNMENT_LEFT))
	for a: Dictionary in SlipAchievements.LIST:
		var t: Array = Strings.TROPHIES[a["id"]]
		var done: bool = SlipAchievements.is_done(a, vals)
		var target: int = int(a["target"])
		var row2: HBoxContainer = Ui.hbox(Tokens.space(2))
		var icon: Icon = Icon.make("star", Tokens.c("gold") if done else Tokens.c("outline"), Tokens.dp(24))
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row2.add_child(icon)
		var col: VBoxContainer = Ui.vbox(0)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_child(Ui.label(str(t[0]), "body", "text", HORIZONTAL_ALIGNMENT_LEFT))
		col.add_child(Ui.label(str(t[1]), "caption", "text_muted", HORIZONTAL_ALIGNMENT_LEFT))
		row2.add_child(col)
		var prog: String = Strings.TROPHY_DONE if done else Strings.TROPHY_ROW % [mini(int(vals.get(a["stat"], 0)), target), target]
		row2.add_child(Ui.label(prog, "label", "success" if done else "text_muted", HORIZONTAL_ALIGNMENT_RIGHT))
		row2.accessibility_name = "%s, %s, %s" % [t[0], t[1], prog]
		sheet.content.add_child(row2)
	var ok: Button = Ui.button(Strings.BACK, _close_sheet)
	sheet.content.add_child(ok)
	ok.grab_focus.call_deferred(true)


# Level map ------------------------------------------------------------------

func show_levels(focus_level: int = -1) -> void:
	_set_screen("levels")
	var stars: PackedInt32Array = Save.star_list(level_count())
	var box: VBoxContainer = Ui.vbox(Tokens.space(2))
	box.add_child(_top_bar(Strings.LEVELS, show_home, Strings.STARS_TOTAL % [Save.total_stars(), level_count() * 3]))
	var scroll: PageScroll = PageScroll.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var list: VBoxContainer = Ui.vbox(Tokens.space(3))
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var cur: int = SlipProgress.current(stars)
	var target: int = focus_level if focus_level >= 0 else maxi(cur, 0)
	var target_node: MapNode = null
	for w: int in SlipWorlds.count(level_count()):
		list.add_child(_world_header(w, stars))
		var path: MapPath = MapPath.new()
		path.row_height = Tokens.dp(100)
		path.dot_colour = Tokens.c("outline")
		path.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for i: int in range(SlipWorlds.first(w), SlipWorlds.last(w, level_count()) + 1):
			var node: MapNode = MapNode.new()
			node.number = i + 1
			node.stars = stars[i]
			node.hard = is_hard(i)
			if not SlipProgress.is_open(i, stars):
				node.kind = MapNode.Kind.LOCKED
			elif i == cur:
				node.kind = MapNode.Kind.CURRENT
			elif stars[i] >= 3:
				node.kind = MapNode.Kind.PERFECT
			elif stars[i] > 0:
				node.kind = MapNode.Kind.CLEARED
			node.accessibility_name = node.describe()
			var idx: int = i
			var locked: bool = node.kind == MapNode.Kind.LOCKED
			node.pressed.connect(func() -> void:
				if locked:
					Sfx.play("soft")
					Sfx.haptic("double")
					return
				Sfx.play("tap")
				start_game(idx))
			path.add_child(node)
			if i == target:
				target_node = node
		list.add_child(path)
	var pad: MarginContainer = Ui.margin(list, Tokens.space(1))
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(pad)
	box.add_child(scroll)
	_root.add_child(box)
	if target_node != null:
		var tn: MapNode = target_node
		var sc: PageScroll = scroll
		(func() -> void:
			await get_tree().process_frame
			if is_instance_valid(tn):
				sc.ensure_control_visible(tn)
				tn.grab_focus(true)).call_deferred()


func _world_header(w: int, stars: PackedInt32Array) -> PanelContainer:
	var p: PanelContainer = Ui.panel("surface")
	var row: HBoxContainer = Ui.hbox(Tokens.space(3))
	var swatch: Icon = Icon.make("", world_colour(w), Tokens.dp(36))
	var col: Color = world_colour(w)
	swatch.connect("draw", func() -> void:
		swatch.draw_circle(swatch.size * 0.5, swatch.size.x * 0.45, col)
		swatch.draw_arc(swatch.size * 0.5, swatch.size.x * 0.45, 0, TAU, 32, Tokens.c("outline"), 2.0, true))
	swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(swatch)
	var names: VBoxContainer = Ui.vbox(0)
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.add_child(Ui.label(Strings.WORLDS[w % Strings.WORLDS.size()], "title", "text", HORIZONTAL_ALIGNMENT_LEFT))
	names.add_child(Ui.label("%s %d-%d" % [Strings.LEVELS, SlipWorlds.first(w) + 1, SlipWorlds.last(w, level_count()) + 1], "caption", "text_muted", HORIZONTAL_ALIGNMENT_LEFT))
	row.add_child(names)
	row.add_child(Icon.make("star", Tokens.c("gold"), Tokens.dp(22)))
	var max_stars: int = (SlipWorlds.last(w, level_count()) - SlipWorlds.first(w) + 1) * 3
	row.add_child(Ui.label(Strings.WORLD_STARS % [SlipProgress.world_stars(w, stars), max_stars], "label", "text"))
	p.add_child(row)
	p.accessibility_name = "%s, %d of %d stars" % [Strings.WORLDS[w % Strings.WORLDS.size()], SlipProgress.world_stars(w, stars), max_stars]
	return p


# Settings -------------------------------------------------------------------

## Rebuilt when a choice changes the theme or text size; scroll_to and focus_key keep the place then.
func show_settings(scroll_to: int = 0, focus_key: String = "") -> void:
	_set_screen("settings")
	_reset_armed = false
	var box: VBoxContainer = Ui.vbox(Tokens.space(2))
	box.add_child(_top_bar(Strings.SETTINGS, show_home))
	var scroll: PageScroll = PageScroll.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var list: VBoxContainer = Ui.vbox(Tokens.space(2))
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var first: Button = _toggle(Strings.S_SOUND, "sound")
	list.add_child(first)
	list.add_child(_slider(Strings.S_EFFECTS, "sfx_volume"))
	list.add_child(_slider(Strings.S_MUSIC, "music_volume"))
	list.add_child(_toggle(Strings.S_HAPTICS, "haptics"))
	list.add_child(_choice(Strings.S_THEME, "theme", Strings.S_THEMES))
	list.add_child(_choice(Strings.S_TEXT, "text_size", Strings.S_TEXTS))
	list.add_child(_motion_toggle())
	list.add_child(_choice(Strings.S_GRAPHICS, "graphics", Strings.S_GRAPHICS_LEVELS))
	list.add_child(_choice(Strings.S_SHAKE, "shake", Strings.S_SHAKES))
	list.add_child(_toggle(Strings.S_AID, "aid", false))
	list.add_child(_toggle(Strings.S_TWICE, "tap_twice", false))
	list.add_child(_toggle(Strings.S_LEFT, "left_handed", false))
	var tips: Button = _row_button(Strings.S_TIPS, "")
	tips.pressed.connect(func() -> void:
		Save.reset_tips()
		Sfx.play("tap")
		(tips.get_meta("value") as Label).text = Strings.S_TIPS_DONE)
	list.add_child(tips)
	var reset: Button = _row_button(Strings.S_RESET, "")
	reset.pressed.connect(func() -> void:
		var v: Label = reset.get_meta("value")
		if not _reset_armed:
			_reset_armed = true
			Sfx.play("soft")
			v.text = Strings.S_RESET_SURE
			v.add_theme_color_override("font_color", Tokens.c("danger"))
			return
		_reset_armed = false
		Save.reset_progress()
		Sfx.play("tap")
		v.text = Strings.S_RESET_DONE)
	list.add_child(reset)
	var credits: Button = _row_button(Strings.CREDITS, "")
	credits.pressed.connect(func() -> void:
		Sfx.play("tap")
		show_credits())
	list.add_child(credits)
	var privacy: Button = _row_button(Strings.PRIVACY, "")
	privacy.pressed.connect(func() -> void:
		Sfx.play("tap")
		OS.shell_open(Strings.PRIVACY_URL))
	list.add_child(privacy)
	var version: String = str(ProjectSettings.get_setting("application/config/version", ""))
	var ver: Label = Ui.label(Strings.VERSION % version, "caption", "text_muted")
	if OS.is_debug_build():
		ver.mouse_filter = Control.MOUSE_FILTER_STOP
		ver.gui_input.connect(func(e: InputEvent) -> void:
			var mb: InputEventMouseButton = e as InputEventMouseButton
			if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				_version_taps += 1
				if _version_taps >= 5:
					_version_taps = 0
					toggle_perf_overlay())
	list.add_child(ver)
	scroll.add_child(list)
	box.add_child(scroll)
	_root.add_child(box)
	var focus: Button = first
	for row: Node in list.get_children():
		if focus_key != "" and str(row.get_meta("key", "")) == focus_key:
			focus = row as Button
	focus.grab_focus.call_deferred(true)
	if scroll_to > 0:
		await get_tree().process_frame
		if is_instance_valid(scroll):
			scroll.scroll_vertical = scroll_to


func _row_button(text: String, value: String) -> Button:
	var b: Button = Button.new()
	b.theme_type_variation = "SecondaryButton"
	b.custom_minimum_size = Vector2(0, Tokens.touch() + Tokens.dp(6))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.accessibility_name = text
	var row: HBoxContainer = Ui.hbox()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pad: int = Tokens.space(4)
	var name_l: Label = Ui.label(text, "body", "text", HORIZONTAL_ALIGNMENT_LEFT)
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var value_l: Label = Ui.label(value, "body", "text_muted", HORIZONTAL_ALIGNMENT_RIGHT)
	var m: MarginContainer = MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_theme_constant_override("margin_left", pad)
	m.add_theme_constant_override("margin_right", pad)
	row.add_child(name_l)
	row.add_child(value_l)
	m.add_child(row)
	b.add_child(m)
	b.set_meta("value", value_l)
	return b


func _toggle(text: String, key: String, fallback: bool = true) -> Button:
	var b: Button = _row_button(text, "")
	b.toggle_mode = true
	var v: Label = b.get_meta("value")
	var refresh: Callable = func() -> void:
		var on: bool = bool(Save.get_value(key, fallback))
		b.set_pressed_no_signal(on)
		v.text = Strings.S_ON if on else Strings.S_OFF
		v.add_theme_color_override("font_color", Tokens.c("primary") if on and Tokens.dark else (Tokens.c("success") if on else Tokens.c("text_muted")))
	refresh.call()
	b.toggled.connect(func(on: bool) -> void:
		Save.set_value(key, on)
		refresh.call()
		Sfx.apply_settings()
		Sfx.play("tap")
		if on:
			Sfx.haptic("tick"))
	return b


func _motion_toggle() -> Button:
	var b: Button = _row_button(Strings.S_MOTION, "")
	b.toggle_mode = true
	var v: Label = b.get_meta("value")
	var refresh: Callable = func() -> void:
		b.set_pressed_no_signal(Tokens.reduce_motion)
		v.text = Strings.S_ON if Tokens.reduce_motion else Strings.S_OFF
	refresh.call()
	b.toggled.connect(func(on: bool) -> void:
		Save.set_value("reduce_motion", 1 if on else 0)
		apply_settings()
		refresh.call()
		Sfx.play("tap"))
	return b


func _choice(text: String, key: String, options: Array[String]) -> Button:
	var b: Button = _row_button(text, options[clampi(int(Save.get_value(key, 0)), 0, options.size() - 1)])
	b.set_meta("key", key)
	b.pressed.connect(func() -> void:
		var next: int = (int(Save.get_value(key, 0)) + 1) % options.size()
		Save.set_value(key, next)
		Sfx.play("tap")
		apply_settings()
		if key in ["theme", "text_size"]:
			var page: PageScroll = b.get_parent().get_parent() as PageScroll
			show_settings(page.scroll_vertical, key)
		else:
			(b.get_meta("value") as Label).text = options[next])
	b.accessibility_description = ", ".join(options)
	return b


func _slider(text: String, key: String) -> VBoxContainer:
	var box: VBoxContainer = Ui.vbox(Tokens.space(1))
	var l: Label = Ui.label(text, "body", "text", HORIZONTAL_ALIGNMENT_LEFT)
	box.add_child(l)
	var s: PageSlider = PageSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = float(Save.get_value(key, 0.5))
	s.custom_minimum_size = Vector2(0, Tokens.touch())
	s.accessibility_name = text
	s.value_changed.connect(func(v: float) -> void:
		Save.put(key, v)
		Sfx.apply_settings())
	s.drag_ended.connect(func(_changed: bool) -> void:
		Save.flush()
		if key == "sfx_volume":
			Sfx.play("slide"))
	box.add_child(s)
	return box


func show_credits() -> void:
	_set_screen("credits")
	var box: VBoxContainer = Ui.vbox(Tokens.space(3))
	box.add_child(_top_bar(Strings.CREDITS, show_settings))
	for line: String in Strings.CREDIT_LINES:
		box.add_child(Ui.label(line, "body", "text", HORIZONTAL_ALIGNMENT_LEFT))
	var ofl: Label = Ui.label(FileAccess.get_file_as_string("res://kit/Fredoka-OFL.txt").strip_edges(), "caption", "text_muted", HORIZONTAL_ALIGNMENT_LEFT)
	var scroll: PageScroll = PageScroll.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ofl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(ofl)
	box.add_child(scroll)
	_root.add_child(box)


# Help -----------------------------------------------------------------------

func show_help() -> void:
	var sheet: Sheet = _open_sheet()
	sheet.content.add_child(Ui.label(Strings.HELP, "headline", "text"))
	for i: int in Strings.HELP_CARDS.size():
		var card: PanelContainer = Ui.panel("surface_alt")
		var row: HBoxContainer = Ui.hbox(Tokens.space(3))
		var pic: Control = help_picture(i)
		pic.custom_minimum_size = Vector2(Tokens.dp(84), Tokens.dp(84))
		row.add_child(pic)
		var col: VBoxContainer = Ui.vbox(Tokens.space(0))
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_child(Ui.label(Strings.HELP_CARDS[i][0], "title", "text", HORIZONTAL_ALIGNMENT_LEFT))
		col.add_child(Ui.label(Strings.HELP_CARDS[i][1], "label", "text_muted", HORIZONTAL_ALIGNMENT_LEFT))
		row.add_child(col)
		card.add_child(row)
		sheet.content.add_child(card)
	sheet.content.add_child(Ui.label(Strings.STARS_RULE, "label", "text", HORIZONTAL_ALIGNMENT_LEFT))
	sheet.content.add_child(Ui.label(Strings.HELP_CONTROLS, "caption", "text_muted", HORIZONTAL_ALIGNMENT_LEFT))
	sheet.content.add_child(Ui.label(Strings.HELP_ACCESS, "caption", "text_muted", HORIZONTAL_ALIGNMENT_LEFT))
	var ok: Button = Ui.button(Strings.BACK, _close_sheet)
	sheet.content.add_child(ok)
	ok.grab_focus.call_deferred(true)


# Game -----------------------------------------------------------------------

func start_game(level: int, resume: bool = false) -> void:
	_start("L%d" % level, resume)


func start_daily(resume: bool = false) -> void:
	_start("D" + SlipDaily.today_key(), resume)


## Plays a past or finished daily as practice: no streak, no daily result.
func start_practice(day: String) -> void:
	_start("P" + day, false)


## Plays a missed day of this month. It fills the calendar and leaves the streak alone.
func start_catch_up(day: String) -> void:
	_start("C" + day, str(Save.run().get("key", "")) == "C" + day)


## Goes on with the endless run, or begins one.
func start_endless() -> void:
	var d: Dictionary = Engage.endless()
	if str(d["key"]) == "":
		d = SlipEndless.begin(d, randi() % 1000000007)
		Save.set_value("endless", d)
	_start(str(d["key"]), true)


func _start(key: String, resume: bool) -> void:
	_set_screen("game")
	_key = key
	_snap = Engage.snapshot()
	var actions: Array[int] = []
	var run: Dictionary = Save.run()
	if key.begins_with("E"):
		run = Engage.endless()
	if resume and str(run.get("key", "")) == key and SlipRun.fits(run):
		actions = SlipRun.from_dict(run).actions
	var title: String = Strings.DAILY_TITLE % key.substr(1)
	if key.begins_with("P"):
		title = Strings.PRACTICE_TITLE % key.substr(1)
	elif key.begins_with("C"):
		title = Strings.CATCH_UP_TITLE % key.substr(1)
	elif key.begins_with("E"):
		title = Strings.ENDLESS_TITLE % (int(SlipEndless.parse(key).get("board", 0)) + 1)
	if key.begins_with("L"):
		_level = int(key.substr(1))
		Save.put("last_level", _level)
		title = Strings.LEVEL_TITLE % [Strings.WORLDS[SlipWorlds.of(_level) % Strings.WORLDS.size()], _level + 1]
		if is_hard(_level):
			title = Strings.HARD_TITLE % title
	var box: VBoxContainer = Ui.vbox(Tokens.space(1))
	box.add_child(_top_bar(title, _leave_game, "", true))
	_game = make_game(key, actions)
	_game.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_game.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_game.connect("finished", _on_finished)
	_game.connect("acted", _on_acted)
	if _game.has_signal("noted"):
		_game.connect("noted", Engage.note)
	box.add_child(_game)
	_root.add_child(box)
	if Engage.take_hint_offer(key) and _game.has_method("offer_hint"):
		_game.call_deferred("offer_hint")
	elif actions.is_empty() and Engage.extra_heart(key) and _game.has_method("say_note"):
		_game.call_deferred("say_note", Strings.TIP_EXTRA_HEART)


func _on_acted(actions: Array[int]) -> void:
	# Endless keeps its own place, so a level or daily in progress is not lost.
	if _key.begins_with("E"):
		var d: Dictionary = Engage.endless()
		d["actions"] = actions.duplicate()
		Save.set_value("endless", d)
		return
	var run: SlipRun = SlipRun.new(_key)
	run.actions = actions.duplicate()
	Save.set_run(run.to_dict())


func _leave_game() -> void:
	if _key.begins_with("L") and Save.total_stars() > 0:
		show_levels(_level)
	else:
		show_home()


func _on_finished(won: bool, stars: int, info: Dictionary) -> void:
	if _key.begins_with("E"):
		_on_endless_finished(won, stars, info)
		return
	Save.put("run", {})
	var daily: bool = _key.begins_with("D")
	var practice: bool = _key.begins_with("P")
	var before: PackedInt32Array = Save.star_list(level_count())
	var first_win: bool = won and not Engage.extras_open()
	var endless_was_open: bool = Engage.endless_open()
	var world_done: String = ""
	var share: String = ""
	var freeze_used: int = 0
	if won and practice:
		pass
	elif won and _key.begins_with("C"):
		Engage.finish_catch_up(_key.substr(1), stars)
	elif won and not daily:
		Save.set_stars(_level, stars)
		var after: PackedInt32Array = Save.star_list(level_count())
		var w: int = SlipWorlds.of(_level)
		if SlipProgress.world_cleared(w, after) and not SlipProgress.world_cleared(w, before):
			world_done = Strings.WORLD_DONE % Strings.WORLDS[w % Strings.WORLDS.size()]
	elif won:
		share = _finish_daily(stars, info)
		freeze_used = int(Engage.daily().get("used", 0))
	var extra: Dictionary = Engage.finish(_key, won, stars, info, _snap)
	Save.flush()
	Engage.apply_look()
	Sfx.play("win" if won else "lose")
	Sfx.haptic("success" if won else "error")
	if won:
		Sfx.duck(1.2)
	var sheet: Sheet = _open_sheet()
	sheet.dismissable = false
	sheet.set_meta("results", true)
	var head: String = (Strings.WIN_PERFECT if stars >= 3 else Strings.WIN) if won else Strings.LOSS
	sheet.content.add_child(Ui.label(head, "headline", "success" if won else "danger"))
	if won:
		var row: StarRow = Ui.stars(stars, Tokens.dp(52))
		row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		row.accessibility_name = "%d of 3 stars" % stars
		sheet.content.add_child(row)
		row.star_shown.connect(func(i: int) -> void:
			Sfx.play("star", Sfx.pitch_for(i * 2))
			Sfx.haptic("tick"))
		row.reveal.call_deferred(stars, 0.32 if not Tokens.reduce_motion else 0.15)
		sheet.tapped.connect(func() -> void: row.skip())
		sheet.content.add_child(Ui.label(_stats(info), "body", "text_muted"))
		_add_flow(sheet, extra)
		if world_done != "":
			sheet.content.add_child(Ui.label(world_done, "title", "primary"))
		if freeze_used > 0:
			sheet.content.add_child(Ui.label(Strings.FREEZE_KEPT if freeze_used == 1 else Strings.FREEZE_KEPT_N % freeze_used, "label", "text"))
		if first_win:
			for line: String in Strings.FIRST_WIN_NEXT:
				sheet.content.add_child(Ui.label(line, "label", "primary"))
		if not endless_was_open and Engage.endless_open():
			sheet.content.add_child(Ui.label(Strings.ENDLESS_OPEN, "label", "primary"))
	else:
		sheet.content.add_child(Ui.label(Strings.LOSS_CAUSE, "body", "text_muted"))
	for line2: String in _news(extra):
		sheet.content.add_child(Ui.label(line2, "label", "text"))
	var focus: Button = null
	var has_next: bool = won and _key.begins_with("L") and _level + 1 < level_count() and SlipProgress.is_open(_level + 1, Save.star_list(level_count()))
	if has_next:
		focus = Ui.button(Strings.NEXT, func() -> void:
			_close_sheet()
			start_game(_level + 1))
		sheet.content.add_child(focus)
	if not won:
		focus = Ui.button(Strings.RETRY, func() -> void:
			_close_sheet()
			_start(_key, false))
		sheet.content.add_child(focus)
	if share != "":
		var sb: Button = Ui.button(Strings.SHARE, func() -> void: pass, focus != null)
		sb.pressed.connect(func() -> void:
			DisplayServer.clipboard_set(share)
			sb.text = Strings.SHARED)
		sheet.content.add_child(sb)
		if focus == null:
			focus = sb
	var row2: HBoxContainer = Ui.hbox()
	if won:
		var again: Button = Ui.button(Strings.REPLAY, func() -> void:
			_close_sheet()
			_start(_key, false), true)
		again.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row2.add_child(again)
		if focus == null:
			focus = again
	var map: Button = Ui.button(Strings.MAP if _key.begins_with("L") else Strings.BACK, func() -> void:
		_close_sheet()
		_leave_game(), true)
	map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row2.add_child(map)
	sheet.content.add_child(row2)
	if has_next and stars > 0 and before[_level + 1] == 0 and not SlipProgress.is_open(_level + 1, before):
		get_tree().create_timer(1.3).timeout.connect(func() -> void: Sfx.play("unlock"))
	(focus if focus != null else map).grab_focus.call_deferred(true)


## The no-bump run that goes on from board to board.
func _add_flow(sheet: Sheet, extra: Dictionary) -> void:
	if int(extra["flow"]) <= 0:
		return
	var fresh: bool = bool(extra["new_flow"])
	var text: String = Strings.FLOW_NEW % int(extra["flow"]) if fresh else Strings.FLOW % [int(extra["flow"]), int(extra["best_flow"])]
	sheet.content.add_child(Ui.label(text, "label", "primary" if fresh else "text_muted"))


func _on_endless_finished(won: bool, stars: int, info: Dictionary) -> void:
	var d: Dictionary = Engage.endless()
	var done: int = SlipEndless.cleared(d) + (1 if won else 0)
	d = SlipEndless.won(d, int(info.get("hearts", 1))) if won else SlipEndless.lost(d)
	Save.put("endless", d)
	var extra: Dictionary = Engage.finish(_key, won, stars, info, _snap)
	Save.flush()
	Engage.apply_look()
	Sfx.play("win" if won else "lose")
	Sfx.haptic("success" if won else "error")
	if won:
		Sfx.duck(1.2)
	var sheet: Sheet = _open_sheet()
	sheet.dismissable = false
	sheet.set_meta("results", true)
	var head: String = Strings.ENDLESS_CLEAR % done if won else Strings.ENDLESS_OVER
	sheet.content.add_child(Ui.label(head, "headline", "success" if won else "danger"))
	if won:
		var hearts: int = int(SlipEndless.parse(str(d["key"]))["hearts"])
		sheet.content.add_child(Ui.label(Strings.ENDLESS_HEARTS % hearts, "title", "text"))
		if hearts > int(info.get("hearts", 1)):
			sheet.content.add_child(Ui.label(Strings.ENDLESS_HEART, "label", "success"))
		_add_flow(sheet, extra)
	else:
		sheet.content.add_child(Ui.label(Strings.ENDLESS_SCORE % done, "title", "text"))
	var best: int = int(d["best"])
	var fresh: bool = done > int(d["mark"])
	sheet.content.add_child(Ui.label((Strings.ENDLESS_NEW_BEST if fresh else Strings.ENDLESS_BEST) % best, "label", "primary" if fresh else "text_muted"))
	for line: String in _news(extra):
		sheet.content.add_child(Ui.label(line, "label", "text"))
	sheet.content.add_child(Ui.label(Strings.ENDLESS_RULE, "caption", "text_muted"))
	var go: Button = Ui.button(Strings.ENDLESS_NEXT if won else Strings.ENDLESS_AGAIN, func() -> void:
		_close_sheet()
		start_endless())
	sheet.content.add_child(go)
	sheet.content.add_child(Ui.button(Strings.ENDLESS_STOP if won else Strings.BACK, func() -> void:
		_close_sheet()
		_leave_game(), true))
	go.grab_focus.call_deferred(true)


func _finish_daily(stars: int, info: Dictionary) -> String:
	var today: String = _key.substr(1)
	var d: Dictionary = Engage.finish_daily(today, stars)
	var grid: String = ""
	for i: int in 3:
		grid += Strings.SHARE_STAR if i < stars else Strings.SHARE_EMPTY
	var bumps: int = int(info.get("bumps", 0))
	var b: String = Strings.STAT_NO_BUMPS if bumps == 0 else (Strings.STAT_BUMP if bumps == 1 else Strings.STAT_BUMPS % bumps)
	return Strings.SHARE_TEXT % [today, grid, b, int(d["streak"])]


## Lines for goals done, looks unlocked and trophies earned since the board began.
func _news(extra: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for id: Variant in extra.get("goals", []):
		out.append(Strings.GOAL_DONE % Strings.GOALS.get(str(id), str(id)))
	if bool(extra.get("goals_all", false)):
		out.append(Strings.GOALS_ALL)
	for id2: Variant in extra.get("looks", []):
		out.append(Strings.NEW_LOOK % Strings.LOOK_NAMES.get(str(id2), str(id2)))
	for id3: Variant in extra.get("trophies", []):
		out.append(Strings.NEW_TROPHY % (Strings.TROPHIES[str(id3)] as Array)[0])
	return out


func _stats(info: Dictionary) -> String:
	var bumps: int = int(info.get("bumps", 0))
	var hints: int = int(info.get("hints", 0))
	var a: String = Strings.STAT_NO_BUMPS if bumps == 0 else (Strings.STAT_BUMP if bumps == 1 else Strings.STAT_BUMPS % bumps)
	var b: String = Strings.STAT_NO_HINTS if hints == 0 else (Strings.STAT_HINT if hints == 1 else Strings.STAT_HINTS % hints)
	return "%s · %s" % [a, b]


func _ask_quit() -> void:
	var sheet: Sheet = _open_sheet()
	sheet.content.add_child(Ui.label(Strings.QUIT_TITLE, "headline", "text"))
	var stay: Button = Ui.button(Strings.QUIT_STAY, _close_sheet)
	sheet.content.add_child(stay)
	sheet.content.add_child(Ui.button(Strings.QUIT_GO, func() -> void:
		Save.flush()
		get_tree().quit(), true))
	stay.grab_focus.call_deferred(true)


func _open_sheet() -> Sheet:
	_close_sheet()
	var sheet: Sheet = Sheet.new()
	sheet.closed.connect(func() -> void:
		if _sheet == sheet:
			_sheet = null)
	add_child(sheet)
	_sheet = sheet
	sheet.open()
	return sheet


func _close_sheet() -> void:
	if _sheet != null:
		var s: Sheet = _sheet
		_sheet = null
		s.close()


func _set_screen(name: String) -> void:
	_close_sheet()
	_screen = name
	# Menus redraw little: 30 fps saves battery; the play screen runs at 60.
	Engine.max_fps = 60 if name == "game" else 30
	if _watch != null:
		_watch.reset()
	_game = null
	Ui.clear(_root)


func _top_bar(title: String, on_back: Callable, right_text: String = "", with_help: bool = false) -> HBoxContainer:
	var bar: HBoxContainer = Ui.hbox(Tokens.space(2))
	bar.add_child(Icon.button("back", Strings.BACK, on_back))
	var l: Label = Ui.label(title, "title", "text", HORIZONTAL_ALIGNMENT_LEFT)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(l)
	if right_text != "":
		bar.add_child(Icon.make("star", Tokens.c("gold"), Tokens.dp(22)))
		bar.add_child(Ui.label(right_text, "label", "text_muted"))
	if with_help:
		bar.add_child(Icon.button("help", Strings.HELP, show_help))
	return bar
