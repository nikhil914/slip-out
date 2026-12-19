class_name Shell
extends Control
## Main scene: home, level map, settings, help, credits, game host, sheets and back handling.
## main.gd plugs the game in through the hooks in the first block.

const TOP_SAFE: int = 90

var _bg: ColorRect
var _root: MarginContainer
var _sheet: Sheet
var _screen: String = ""
var _level: int = 0
var _key: String = ""
var _game: Control
var _reset_armed: bool = false


func level_count() -> int:
	return 0


func level_name(level: int) -> String:
	return Strings.LEVEL_NUMBER % (level + 1)


## Game control for a level key ("L4" or "D2026-12-17") with saved actions replayed.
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
	apply_settings()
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
	_bg.color = Tokens.c("bg")
	var pad: int = Tokens.space(4)
	for side: String in ["left", "right", "bottom"]:
		_root.add_theme_constant_override("margin_" + side, pad)
	_root.add_theme_constant_override("margin_top", TOP_SAFE)
	Sfx.apply_settings()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		go_back()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_CLOSE_REQUEST:
		Save.flush()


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
	var box: VBoxContainer = Ui.vbox(Tokens.space(4))
	var top: HBoxContainer = Ui.hbox()
	top.add_child(Ui.spacer())
	top.add_child(Icon.button("help", Strings.HELP, show_help))
	top.add_child(Icon.button("gear", Strings.SETTINGS, show_settings))
	box.add_child(top)
	box.add_child(Ui.spacer())
	var logo: Control = help_picture(-1)
	logo.custom_minimum_size = Vector2(0, Tokens.dp(130))
	box.add_child(logo)
	box.add_child(Ui.label(Strings.APP, "display", "text"))
	box.add_child(Ui.label(Strings.TAGLINE, "body", "text_muted"))
	box.add_child(Ui.spacer())
	var stars: PackedInt32Array = Save.star_list(level_count())
	var cont: Button = _continue_card(stars)
	box.add_child(cont)
	box.add_child(_daily_card())
	box.add_child(Ui.button(Strings.LEVELS, func() -> void: show_levels(), true))
	box.add_child(Ui.label(Strings.STARS_TOTAL % [Save.total_stars(), level_count() * 3], "label", "text_muted"))
	box.add_child(Ui.spacer(Tokens.dp(8)))
	_root.add_child(box)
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
		return _card("map", Strings.LEVELS, Strings.ALL_CLEAR, true, func() -> void: show_levels())
	var title: String = Strings.PLAY if Save.total_stars() == 0 else Strings.CONTINUE
	var sub2: String = Strings.CONTINUE_LEVEL % [cur + 1, Strings.WORLDS[SlipWorlds.of(cur) % Strings.WORLDS.size()]]
	return _card("play", title, sub2, true, func() -> void: start_game(cur))


func _daily_card() -> Button:
	var today: String = SlipDaily.today_key()
	var d: Dictionary = Save.get_value("daily", {})
	var streak: int = SlipDaily.live_streak(str(d.get("last", "")), int(d.get("streak", 0)), today)
	var done: Dictionary = d.get("stars", {})
	var sub: String = Strings.DAILY_SUB % streak
	if done.has(today):
		sub = Strings.DAILY_DONE % [int(done[today]), streak]
	var run: Dictionary = Save.run()
	var resume: bool = str(run.get("key", "")) == "D" + today
	return _card("calendar", Strings.DAILY, sub, false, func() -> void: start_daily(resume))


# Level map ------------------------------------------------------------------

func show_levels(focus_level: int = -1) -> void:
	_set_screen("levels")
	var stars: PackedInt32Array = Save.star_list(level_count())
	var box: VBoxContainer = Ui.vbox(Tokens.space(2))
	box.add_child(_top_bar(Strings.LEVELS, show_home, Strings.STARS_TOTAL % [Save.total_stars(), level_count() * 3]))
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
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
		var sc: ScrollContainer = scroll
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

func show_settings() -> void:
	_set_screen("settings")
	_reset_armed = false
	var box: VBoxContainer = Ui.vbox(Tokens.space(2))
	box.add_child(_top_bar(Strings.SETTINGS, show_home))
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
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
	var version: String = str(ProjectSettings.get_setting("application/config/version", ""))
	list.add_child(Ui.label(Strings.VERSION % version, "caption", "text_muted"))
	scroll.add_child(list)
	box.add_child(scroll)
	_root.add_child(box)
	first.grab_focus.call_deferred(true)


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
	b.pressed.connect(func() -> void:
		Save.set_value(key, (int(Save.get_value(key, 0)) + 1) % options.size())
		Sfx.play("tap")
		apply_settings()
		show_settings())
	b.accessibility_description = ", ".join(options)
	return b


func _slider(text: String, key: String) -> VBoxContainer:
	var box: VBoxContainer = Ui.vbox(Tokens.space(1))
	var l: Label = Ui.label(text, "body", "text", HORIZONTAL_ALIGNMENT_LEFT)
	box.add_child(l)
	var s: HSlider = HSlider.new()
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
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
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


func _start(key: String, resume: bool) -> void:
	_set_screen("game")
	_key = key
	var actions: Array[int] = []
	var run: Dictionary = Save.run()
	if resume and str(run.get("key", "")) == key:
		actions = SlipRun.from_dict(run).actions
	var title: String = Strings.DAILY_TITLE % key.substr(1)
	if key.begins_with("L"):
		_level = int(key.substr(1))
		Save.put("last_level", _level)
		title = Strings.LEVEL_TITLE % [Strings.WORLDS[SlipWorlds.of(_level) % Strings.WORLDS.size()], _level + 1]
	var box: VBoxContainer = Ui.vbox(Tokens.space(1))
	box.add_child(_top_bar(title, _leave_game, "", true))
	_game = make_game(key, actions)
	_game.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_game.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_game.connect("finished", _on_finished)
	_game.connect("acted", _on_acted)
	box.add_child(_game)
	_root.add_child(box)


func _on_acted(actions: Array[int]) -> void:
	var run: SlipRun = SlipRun.new(_key)
	run.actions = actions.duplicate()
	Save.set_run(run.to_dict())


func _leave_game() -> void:
	if _key.begins_with("L"):
		show_levels(_level)
	else:
		show_home()


func _on_finished(won: bool, stars: int, info: Dictionary) -> void:
	Save.put("run", {})
	var daily: bool = _key.begins_with("D")
	var before: PackedInt32Array = Save.star_list(level_count())
	var world_done: String = ""
	var share: String = ""
	if won and not daily:
		Save.set_stars(_level, stars)
		var after: PackedInt32Array = Save.star_list(level_count())
		var w: int = SlipWorlds.of(_level)
		if SlipProgress.world_cleared(w, after) and not SlipProgress.world_cleared(w, before):
			world_done = Strings.WORLD_DONE % Strings.WORLDS[w % Strings.WORLDS.size()]
	elif won:
		share = _finish_daily(stars)
	Save.flush()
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
		if world_done != "":
			sheet.content.add_child(Ui.label(world_done, "title", "primary"))
	else:
		sheet.content.add_child(Ui.label(Strings.LOSS_CAUSE, "body", "text_muted"))
	var focus: Button = null
	var has_next: bool = won and not daily and _level + 1 < level_count() and SlipProgress.is_open(_level + 1, Save.star_list(level_count()))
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
	var map: Button = Ui.button(Strings.MAP if not daily else Strings.BACK, func() -> void:
		_close_sheet()
		_leave_game(), true)
	map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row2.add_child(map)
	sheet.content.add_child(row2)
	if has_next and stars > 0 and before[_level + 1] == 0 and not SlipProgress.is_open(_level + 1, before):
		get_tree().create_timer(1.3).timeout.connect(func() -> void: Sfx.play("unlock"))
	(focus if focus != null else map).grab_focus.call_deferred(true)


func _finish_daily(stars: int) -> String:
	var today: String = _key.substr(1)
	var d: Dictionary = Save.get_value("daily", {})
	var done: Dictionary = d.get("stars", {})
	var streak: int = SlipDaily.next_streak(str(d.get("last", "")), int(d.get("streak", 0)), today)
	done[today] = maxi(int(done.get(today, 0)), stars)
	d["stars"] = done
	d["last"] = today
	d["streak"] = streak
	d["best"] = maxi(int(d.get("best", 0)), streak)
	Save.put("daily", d)
	return Strings.SHARE_TEXT % [today, stars, streak]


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
