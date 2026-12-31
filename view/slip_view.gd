class_name SlipView
extends Control
## The play screen: hearts, pieces left, the tray, Hint and Heal.
## Turns taps into SlipBoard.tap calls and animates what the board says happened.

signal finished(won: bool, stars: int, info: Dictionary)
signal acted(actions: Array[int])
## Play events for stats and daily goals: "slide" (direction), "combo" (run length), "bump", "spin".
signal noted(kind: String, value: int)

const HOLD: float = 0.28
const REACH: float = 0.25
const DRAG_CANCEL: float = 0.4
const TIP_TIME: float = 3.5
const KEY_PREVIEW: float = 1.5
const FLASH: float = 0.35
const SQUINT: float = 0.4
const HEART_ANIM: float = 0.4

var board: SlipBoard
var actions: Array[int] = []
var level_index: int = -1
var world: int = 0
## The piece that stopped the last move of a lost level; it stays outlined over the dim.
var lost_blocker: SlipBar = null

var _start_hints: int = 0
var _can_heal: bool = true
## With "Tap twice to slide" on, the first tap picks a piece and shows its path.
var _tap_twice: bool = false
var _picked: SlipBar = null
var _total: int = 1
var _time: float = 0.0
var _pop_t: float = 0.0
var _streak: int = 0
var _leaving: Array[Dictionary] = []
var _bumped: Dictionary = {}
var _shaken: Dictionary = {}
var _spun: Dictionary = {}
var _flash_cells: Array[Vector2i] = []
var _flash_t: float = -1.0
var _hint: SlipBar = null
var _press: SlipBar = null
var _press_t: float = 0.0
var _press_at: Vector2 = Vector2.ZERO
var _preview: SlipBar = null
var _preview_left: float = -1.0
var _preview_said: bool = false
var _heart_t: Array[float] = [-1.0, -1.0, -1.0, -1.0, -1.0, -1.0]
var _heart_gain: bool = false
var _row_t: float = -1.0
var _lost_t: float = -1.0
var _glow_box: StyleBoxFlat
var _glowing: bool = false
var _hint_offer: bool = false
var _end_t: float = -1.0
## Time until the last bump lands, or -1; the shake, haptic and heart wait for it.
var _contact_t: float = -1.0
var _contact_bar: SlipBar = null
var _contact_block: SlipBar = null
var _contact_heart: int = 0
var _tip_t: float = -1.0
var _clock: EffectsClock = EffectsClock.new()
var _heart_bits: ParticlePool = ParticlePool.new(16, 0.6, 5)
var _guide: bool = false

var _canvas: Control
## Draws the board; 2D or 3D. Rebuilt by set_stage() without touching the game state.
var stage: SlipStage
var _access: Control
var _hearts: Control
var _left: Label
var _pill: PanelContainer
var _tip: PanelContainer
var _tip_label: Label
var _live: Label
var _hint_btn: Button
var _heal_btn: Button
var _hint_count: Label
var _heal_count: Label
## Icon and label of the two buttons, recoloured when one is used up.
var _tool_parts: Dictionary = {}


## Builds the board for a level and replays saved actions on it.
func setup(level: SlipLevel, attempts: int, world_index: int, index: int, saved: Array[int]) -> void:
	board = SlipGenerator.generate(level, attempts)
	_start_hints = board.hints
	_can_heal = board.refunds > 0
	_total = maxi(board.bars.size(), 1)
	world = world_index
	level_index = index
	actions = saved.duplicate()
	SlipRun.replay(board, actions)
	if board.state != SlipBoard.State.PLAYING:
		board = SlipGenerator.generate(level, attempts)
		actions.clear()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tap_twice = bool(Save.get_value("tap_twice", false))
	_clock = EffectsClock.new(Tokens.reduce_motion, int(Save.get_value("shake", 2)))
	var box: VBoxContainer = Ui.vbox(Tokens.space(2))
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(box)
	box.add_child(_hud())
	var area: Control = Control.new()
	area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(area)
	# The board runs past the page margin to the screen edges, so it is as big as the phone allows.
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.offset_left = -Tokens.space(4)
	_canvas.offset_right = Tokens.space(4)
	_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	_canvas.clip_contents = false
	_canvas.gui_input.connect(_on_board_input)
	_canvas.resized.connect(_layout)
	area.add_child(_canvas)
	set_stage(_make_stage())
	_access = Control.new()
	_access.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_access.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.add_child(_access)
	_tip = Ui.panel("surface_alt")
	_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip_label = Ui.label("", "body", "text")
	_tip_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip.add_child(_tip_label)
	_tip.visible = false
	_canvas.add_child(_tip)
	box.add_child(_tools())
	_live = Label.new()
	_live.accessibility_live = DisplayServer.LIVE_POLITE
	_live.modulate = Color(1, 1, 1, 0)
	_live.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_live.position = Vector2(-4000, 0)
	add_child(_live)
	_refresh()
	if level_index == 0 and actions.is_empty():
		_guide = true
		_show_tip("tap", Strings.TIP_TAP_TWICE if _tap_twice else Strings.TIP_TAP)
	elif level_index == 1 and actions.is_empty():
		_show_tip("hold", Strings.TIP_HOLD)
	if Tokens.reduce_motion:
		_pop_t = BarMotion.pop_done_time()


func _hud() -> HBoxContainer:
	var row: HBoxContainer = Ui.hbox(Tokens.space(2))
	_hearts = Control.new()
	_hearts.custom_minimum_size = Vector2(Tokens.dp(34) * maxi(3, board.hearts), Tokens.dp(38))
	_hearts.focus_mode = Control.FOCUS_NONE
	_hearts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hearts.draw.connect(_draw_hearts)
	row.add_child(_hearts)
	var gap: Control = Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(gap)
	var pill: PanelContainer = PanelContainer.new()
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var pill_box: StyleBoxFlat = Ui.box(Tokens.c("surface"), Tokens.RADIUS_M, 14.0)
	pill_box.content_margin_top = Tokens.dp(3)
	pill_box.content_margin_bottom = Tokens.dp(10)
	pill.add_theme_stylebox_override("panel", pill_box)
	_left = Ui.label("", "label", "text")
	_left.autowrap_mode = TextServer.AUTOWRAP_OFF
	# As wide as the biggest count of this board, so the pill never jumps while pieces leave.
	var digits: int = str(_total).length()
	for digit: int in 10:
		var sample: String = Strings.LEFT_WIDEST % str(digit).repeat(digits)
		_left.custom_minimum_size.x = maxf(_left.custom_minimum_size.x, ceilf(_text_width(sample, "label")))
	pill.add_child(_left)
	pill.draw.connect(func() -> void:
		var pad: float = Tokens.dp(14)
		var track: Rect2 = Rect2(pad, pill.size.y - Tokens.dp(7), pill.size.x - pad * 2.0, Tokens.dp(3))
		pill.draw_rect(track, Tokens.c("outline"))
		var done: float = 1.0 - float(board.bars.size()) / _total
		pill.draw_rect(Rect2(track.position, Vector2(track.size.x * done, track.size.y)), Tokens.c("primary")))
	_pill = pill
	row.add_child(pill)
	return row


func _text_width(text: String, role: String) -> float:
	var font: Font = load("res://kit/Fredoka.ttf")
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, Tokens.font(role)).x


func _tools() -> HBoxContainer:
	var row: HBoxContainer = Ui.hbox(Tokens.space(3))
	var hint: Array = _tool("bulb", Strings.HINT, _on_hint)
	var heal: Array = _tool("heart_plus", Strings.HEAL, _on_heal)
	_hint_btn = hint[0]
	_hint_count = hint[1]
	_heal_btn = heal[0]
	_heal_count = heal[1]
	_glow_box = StyleBoxFlat.new()
	_glow_box.draw_center = false
	_glow_box.set_corner_radius_all(999)
	_glow_box.set_border_width_all(int(Tokens.dp(3)))
	_glow_box.set_expand_margin_all(Tokens.dp(3))
	_glow_box.anti_aliasing = true
	_heal_btn.draw.connect(_draw_heal_glow)
	_heal_btn.visible = _can_heal
	var left_handed: bool = bool(Save.get_value("left_handed", false))
	var gap: Control = Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if left_handed:
		row.add_child(_hint_btn)
		row.add_child(_heal_btn)
		row.add_child(gap)
	else:
		row.add_child(gap)
		row.add_child(_heal_btn)
		row.add_child(_hint_btn)
	return row


func _tool(kind: String, text: String, cb: Callable) -> Array:
	var b: Button = Button.new()
	b.theme_type_variation = "SecondaryButton"
	b.custom_minimum_size = Vector2(Tokens.dp(116), Tokens.touch() + Tokens.dp(8))
	var inner: HBoxContainer = Ui.hbox(Tokens.space(1))
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.alignment = BoxContainer.ALIGNMENT_CENTER
	inner.set_anchors_preset(Control.PRESET_FULL_RECT)
	var icon: Icon = Icon.make(kind, Tokens.c("text"), Tokens.dp(22))
	inner.add_child(icon)
	var l: Label = Ui.label(text, "label", "text")
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(l)
	var badge: Label = Ui.label("", "caption", "on_primary")
	badge.autowrap_mode = TextServer.AUTOWRAP_OFF
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.custom_minimum_size = Vector2(Tokens.dp(22), Tokens.dp(22))
	badge.add_theme_stylebox_override("normal", Ui.box(Tokens.c("primary"), Tokens.dp(11), 4.0))
	inner.add_child(badge)
	b.add_child(inner)
	inner.offset_bottom = -Tokens.dp(Ui.LIP)
	b.button_down.connect(func() -> void:
		if bool(b.get_meta("ready", false)):
			inner.offset_top = Tokens.dp(Ui.LIP - 1.0)
			inner.offset_bottom = -Tokens.dp(1))
	b.button_up.connect(func() -> void:
		inner.offset_top = 0.0
		inner.offset_bottom = -Tokens.dp(Ui.LIP))
	_tool_parts[b] = [icon, l, badge]
	b.pressed.connect(func() -> void:
		Sfx.play("tap")
		cb.call())
	return [b, badge]


## Raised with a filled badge while it can be used; flat, outlined and muted once it can't.
func _set_tool_ready(b: Button, ready: bool) -> void:
	if b.has_meta("ready") and bool(b.get_meta("ready")) == ready:
		return
	b.set_meta("ready", ready)
	Ui.raised(b, ready)
	var ink: Color = Tokens.c("text" if ready else "text_muted")
	var parts: Array = _tool_parts[b]
	(parts[0] as Icon).tint = ink
	(parts[1] as Label).add_theme_color_override("font_color", ink)
	var badge: Label = parts[2]
	badge.add_theme_color_override("font_color", Tokens.c("on_primary") if ready else ink)
	badge.add_theme_stylebox_override("normal", Ui.box(Tokens.c("primary" if ready else "surface_alt"), 11.0, 4.0))


## Puts a new board drawer in place. Timers, board and actions stay as they are.
func set_stage(next: SlipStage) -> void:
	if stage != null:
		_canvas.remove_child(stage)
		stage.queue_free()
	stage = next
	_canvas.add_child(stage)
	_canvas.move_child(stage, 0)
	_layout()


func _make_stage() -> SlipStage:
	var level: int = Quality.current()
	if level == Quality.Level.SIMPLE:
		return SlipStage2D.new(self)
	return SlipStage3D.new(self, level)


## The piece whose screen reader button has keyboard focus, or null.
func focused_bar() -> SlipBar:
	if not is_inside_tree() or _access == null:
		return null
	var f: Control = get_viewport().gui_get_focus_owner()
	if f != null and f.get_parent() == _access and f.has_meta("bar"):
		return f.get_meta("bar")
	return null


func _layout() -> void:
	if board == null or stage == null or _tip == null:
		return
	stage.layout()
	_place_tip()
	_rebuild_access()


func _process(delta: float) -> void:
	_time += delta
	## Board effects run on the effects clock so a hit stop can pause them.
	var fx: float = _clock.advance(delta)
	_pop_t += fx
	var reduce: bool = Tokens.reduce_motion
	for i: int in range(_leaving.size() - 1, -1, -1):
		_leaving[i]["t"] = float(_leaving[i]["t"]) + fx
		if float(_leaving[i]["t"]) >= BarMotion.slide_time(reduce, float(_leaving[i]["travel"])):
			_leaving.remove_at(i)
	_age(_bumped, fx, BarMotion.BUMP)
	_age(_shaken, fx, BarMotion.BLOCK_GLOW)
	_age(_spun, fx, BarMotion.SPIN)
	if _contact_t >= 0.0:
		_contact_t -= fx
		if _contact_t < 0.0:
			_land_bump()
	_heart_bits.step(delta)
	if _flash_t >= 0.0:
		_flash_t += fx
		if _flash_t > FLASH:
			_flash_t = -1.0
	for i: int in _heart_t.size():
		if _heart_t[i] >= 0.0:
			_heart_t[i] += delta
			if _heart_t[i] > HEART_ANIM:
				_heart_t[i] = -1.0
	if _row_t >= 0.0:
		_row_t += delta
		if _row_t > BarMotion.PULSE_DELAY + BarMotion.PULSE:
			_row_t = -1.0
	if _lost_t >= 0.0:
		_lost_t += fx
	_hearts.queue_redraw()
	if heal_glows() or _glowing:
		_glowing = heal_glows()
		_heal_btn.queue_redraw()
	if _hint_offer:
		_hint_btn.queue_redraw()
	if _press != null and _preview == null:
		_press_t += delta
		if _press_t >= HOLD:
			_start_preview(_press)
	if _preview_left >= 0.0:
		_preview_left -= delta
		if _preview_left < 0.0:
			_preview = null
	if _tip_t >= 0.0:
		_tip_t += delta
		if _tip_t > TIP_TIME and not _guide:
			_hide_tip()
	if stage is SlipStage3D:
		var sh: Vector3 = _clock.shake()
		(stage as SlipStage3D).shake = sh
	stage.tick(fx)
	if _end_t >= 0.0:
		_end_t -= fx
		if _end_t < 0.0:
			_finish()


func _age(d: Dictionary, delta: float, limit: float) -> void:
	for k: Variant in d.keys():
		var e: Dictionary = d[k]
		e["t"] = float(e["t"]) + delta
		if float(e["t"]) >= limit:
			d.erase(k)


# --- input -----------------------------------------------------------------

func _on_board_input(event: InputEvent) -> void:
	if board.state == SlipBoard.State.WON:
		var press: InputEventMouseButton = event as InputEventMouseButton
		if press != null and press.pressed and skip_win():
			_canvas.accept_event()
		return
	if board.state != SlipBoard.State.PLAYING:
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var mb: InputEventMouseButton = event
		if mb.pressed:
			var i: int = _piece_at(mb.position)
			_press = board.bars[i] if i >= 0 else null
			_press_t = 0.0
			_press_at = mb.position
			if _tap_twice:
				_preview = null
		else:
			if _press != null and _preview == null:
				var bar: SlipBar = _press
				_press = null
				_release(bar)
			else:
				_press = null
				_picked = null
				if _preview_left < 0.0:
					_preview = null
		_canvas.accept_event()
	elif event is InputEventMouseMotion and _press != null and _preview == null:
		if (event as InputEventMouseMotion).position.distance_to(_press_at) > stage.cell_px() * DRAG_CANCEL:
			_press = null


func _release(bar: SlipBar) -> void:
	var i: int = board.bars.find(bar)
	if i < 0:
		return
	if _tap_twice and bar != _picked:
		_picked = bar
		_start_preview(bar)
		return
	_picked = null
	_tap(i)
	# A round piece that turned stays picked, so each further tap turns it once.
	if _tap_twice and bar.spin and board.bars.has(bar):
		_picked = bar
		_preview = bar


func _piece_at(p: Vector2) -> int:
	return SlipDescribe.nearest(board, stage.to_cell(p), REACH)


func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.is_pressed() or (event as InputEventKey).echo:
		return
	var key: Key = (event as InputEventKey).keycode
	if board.state == SlipBoard.State.WON and key in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_ESCAPE] and skip_win():
		get_viewport().set_input_as_handled()
		return
	match key:
		KEY_H:
			_on_hint()
		KEY_E:
			_on_heal()
		KEY_P:
			var f: Control = get_viewport().gui_get_focus_owner()
			if f != null and f.get_parent() == _access and f.has_meta("bar"):
				_start_preview(f.get_meta("bar"))
				_preview_left = KEY_PREVIEW
		KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT:
			var owner: Control = get_viewport().gui_get_focus_owner()
			if (owner == null or owner.get_parent() != _access) and _access.get_child_count() > 0:
				(_access.get_child(0) as Control).grab_focus()
			else:
				return
		_:
			return
	get_viewport().set_input_as_handled()


func _start_preview(bar: SlipBar) -> void:
	_preview = bar
	_press = null
	_preview_left = -1.0
	Sfx.play("soft")
	Sfx.haptic("tick")
	Save.mark_tip("hold")
	if _tip_t >= 0.0 and _tip_label.text == Strings.TIP_HOLD:
		_hide_tip()
	var i: int = board.bars.find(bar)
	if i < 0:
		return
	var c: Vector2i = SlipDescribe.block_cell(board, i)
	_say(Strings.LIVE_PREVIEW_CLEAR if c.x < 0 else Strings.LIVE_PREVIEW_BLOCKED % [c.y + 1, c.x + 1])


# --- actions ---------------------------------------------------------------

func _tap(index: int) -> void:
	if _contact_t >= 0.0:
		_land_bump()
	var bar: SlipBar = board.bars[index]
	var path: Array[Vector2i] = board.exit_path(bar)
	var blocker: int = SlipDescribe.blocker(board, index)
	var block_at: Vector2i = SlipDescribe.block_cell(board, index)
	var blocker_bar: SlipBar = board.bars[blocker] if blocker >= 0 else null
	var travel: float = path.size() + bar.length + 0.6
	var shape: Dictionary = {"head": bar.head, "dir": bar.dir, "length": bar.length, "spin": bar.spin}
	var hearts_before: int = board.hearts
	var result: SlipBoard.Tap = board.tap(index)
	if result == SlipBoard.Tap.NONE:
		return
	actions.append(index)
	acted.emit(actions)
	_hint = null
	_preview = null
	if _guide:
		_guide = false
		_hide_tip()
	match result:
		SlipBoard.Tap.LEFT:
			shape["t"] = 0.0
			shape["travel"] = travel
			_leaving.append(shape)
			_streak += 1
			noted.emit("slide", bar.dir)
			noted.emit("combo", _streak)
			Sfx.note(_streak - 1)
			Sfx.haptic("tick")
			stage.on_left(bar, path)
			_say(Strings.LIVE_SLID % board.bars.size())
		SlipBoard.Tap.BUMP:
			_bumped[bar] = {"t": 0.0, "gap": path.find(block_at)}
			if blocker_bar != null:
				_shaken[blocker_bar] = {"t": 0.0 if Tokens.reduce_motion else -BarMotion.CONTACT, "dir": bar.dir}
			_flash_cells = path.slice(0, maxi(path.find(block_at) + 1, 1))
			_flash_t = 0.0
			_streak = 0
			noted.emit("bump", 0)
			_contact_bar = bar
			_contact_block = blocker_bar
			_contact_heart = hearts_before - 1
			_contact_t = BarMotion.CONTACT
			# Phones start a sound a little late, so it goes first and lands with the contact.
			Sfx.play("bump")
			if Tokens.reduce_motion:
				_land_bump()
			_say(Strings.LIVE_BUMP % [block_at.y + 1, block_at.x + 1, board.hearts])
			if board.state == SlipBoard.State.PLAYING and board.hearts == 1:
				_row_t = 0.0
			if board.state == SlipBoard.State.PLAYING:
				if board.refunds > 0 and not Save.tip_seen("heal"):
					_show_tip("heal", Strings.TIP_HEAL)
				else:
					_show_tip("bump", Strings.TIP_BUMP)
		SlipBoard.Tap.SPUN:
			_spun[bar] = {"t": 0.0}
			stage.on_spin(bar)
			noted.emit("spin", 0)
			Sfx.play("spin")
			Sfx.haptic("tick")
			_say(Strings.LIVE_SPIN % Strings.DIR_NAMES[bar.dir])
			_show_tip("spin", Strings.TIP_SPIN)
	if board.state == SlipBoard.State.WON:
		_clock.hit_stop(0.07)
		stage.on_win()
		_say(Strings.LIVE_WIN % board.stars())
		_end_t = BarMotion.slide_time(Tokens.reduce_motion, travel) + (0.35 if Tokens.reduce_motion else 0.75)
	elif board.state == SlipBoard.State.LOST:
		_say(Strings.LIVE_LOSS)
		lost_blocker = blocker_bar
		_lost_t = 0.0
		stage.on_loss()
		_end_t = 0.8
	_refresh()


## The beat of a bump: everything that says "blocked" happens together here.
func _land_bump() -> void:
	_contact_t = -1.0
	var level: int = Quality.current()
	stage.on_contact(_contact_bar, _contact_block)
	if Quality.bump_stop(level):
		_clock.hit_stop(0.05)
	if Quality.bump_dust(level):
		var d: Vector2i = SlipBar.DIRS[_contact_bar.dir]
		_clock.kick(Vector2(-d.x, d.y))
	_heart_t[clampi(_contact_heart, 0, _heart_t.size() - 1)] = 0.0
	_heart_gain = false
	_break_heart(_contact_heart)
	Sfx.haptic("thud")


func _on_hint() -> void:
	if board.state != SlipBoard.State.PLAYING:
		return
	if board.hints <= 0:
		_show_tip("", Strings.HINT_NONE)
		return
	var i: int = board.use_hint()
	if i < 0:
		return
	actions.append(SlipRun.HINT)
	acted.emit(actions)
	_hint_offer = false
	_hint = board.bars[i]
	Sfx.play("hint")
	Sfx.haptic("tick")
	_say(Strings.LIVE_HINT % SlipDescribe.describe(board, i))
	_show_tip("hint", Strings.TIP_HINT)
	_refresh()


func _on_heal() -> void:
	if board.state != SlipBoard.State.PLAYING:
		return
	if not board.use_refund():
		_show_tip("", Strings.HEAL_NONE if _can_heal else Strings.HEAL_ENDLESS)
		return
	actions.append(SlipRun.HEAL)
	acted.emit(actions)
	_heart_t[clampi(board.hearts - 1, 0, _heart_t.size() - 1)] = 0.0
	_heart_gain = true
	Sfx.play("heal")
	Sfx.haptic("success")
	_say(Strings.LIVE_HEAL % board.hearts)
	_refresh()


func _break_heart(i: int) -> void:
	if Tokens.reduce_motion or i < 0:
		return
	var c: Vector2 = Vector2(Tokens.dp(17) + i * Tokens.dp(34), _hearts.size.y * 0.5)
	_heart_bits.gravity = Vector2(0, Tokens.dp(260))
	_heart_bits.burst(c, 6, Tokens.c("danger"), Tokens.dp(70), Tokens.dp(2.5), 0.5, Vector2.UP, PI * 0.8)


## Jumps past the end of a won level so the results sheet comes up now.
func skip_win() -> bool:
	if board.state != SlipBoard.State.WON or _end_t <= 0.0:
		return false
	_end_t = 0.0
	_leaving.clear()
	return true


## True while one heart is left and a heal can bring one back.
func heal_glows() -> bool:
	return board.state == SlipBoard.State.PLAYING and board.hearts == 1 and board.refunds > 0 and board.bumps > 0


func _finish() -> void:
	var won: bool = board.state == SlipBoard.State.WON
	var taps: int = 0
	for a: int in actions:
		if a >= 0:
			taps += 1
	finished.emit(won, board.stars(), {"hearts": board.hearts, "bumps": board.bumps, "hints": _start_hints - board.hints, "taps": taps, "cells": board.w * board.h})


## A short line over the board, such as the extra heart after two losses.
func say_note(text: String) -> void:
	_show_tip("", text)


## After three losses on a level: a kind line pointing at the Hint button, once.
func offer_hint() -> void:
	if board.hints <= 0:
		return
	_hint_offer = true
	_show_tip("", Strings.TIP_STUCK)
	_hint_btn.draw.connect(_draw_hint_glow)


func _draw_hint_glow() -> void:
	if not _hint_offer or board.state != SlipBoard.State.PLAYING:
		return
	_glow_box.border_color = Color(Tokens.c("gold"), BarMotion.glow(_time, Tokens.reduce_motion))
	_hint_btn.draw_style_box(_glow_box, Rect2(Vector2.ZERO, _hint_btn.size))


# --- feedback --------------------------------------------------------------

func _refresh() -> void:
	_left.text = Strings.LEFT % board.bars.size()
	_pill.queue_redraw()
	_hearts.accessibility_name = Strings.HEARTS % [board.hearts, maxi(3, board.hearts)]
	_hint_count.text = str(board.hints)
	_heal_count.text = str(board.refunds)
	_hint_btn.accessibility_name = Strings.HINT_LABEL % board.hints
	_heal_btn.accessibility_name = Strings.HEAL_LABEL % board.refunds
	_set_tool_ready(_hint_btn, board.hints > 0)
	_set_tool_ready(_heal_btn, board.refunds > 0 and board.bumps > 0)
	_rebuild_access()


func _show_tip(id: String, text: String) -> void:
	if id != "":
		if Save.tip_seen(id):
			return
		Save.mark_tip(id)
	_tip_label.text = text
	_tip.visible = true
	_place_tip()
	_tip_t = 0.0
	_say(text)


## Floats over the board area and never moves the board: above the tray when there is room,
## else over its front rail.
func _place_tip() -> void:
	var w: float = maxf(_canvas.size.x - Tokens.dp(64), Tokens.dp(100))
	var inner: float = w - Tokens.dp(40)
	var font: Font = load("res://kit/Fredoka.ttf")
	var text_size: Vector2 = font.get_multiline_string_size(_tip_label.text, HORIZONTAL_ALIGNMENT_CENTER, inner, Tokens.font("body"))
	# Off for one line: a wrapping label keeps the height of its last, narrower width.
	_tip_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if _text_width(_tip_label.text, "body") > inner else TextServer.AUTOWRAP_OFF
	_tip_label.custom_minimum_size.x = inner
	_tip_label.size = Vector2(inner, ceilf(text_size.y))
	_tip.reset_size()
	var h: float = _tip.get_combined_minimum_size().y
	_tip.size = Vector2(w, h)
	var y: float = stage.frame_rect().position.y - h - Tokens.dp(4)
	if y < -Tokens.space(1):
		y = _canvas.size.y - h + Tokens.space(1)
	_tip.position = Vector2((_canvas.size.x - w) * 0.5, y)


func _hide_tip() -> void:
	_tip.visible = false
	_tip_t = -1.0


func _say(text: String) -> void:
	_live.text = text


# --- screen reader and keyboard layer --------------------------------------

func _rebuild_access() -> void:
	if _access == null:
		return
	var focused: Control = get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	var keep: Variant = focused.get_meta("bar") if focused != null and focused.get_parent() == _access else null
	var had: bool = keep != null or (focused != null and focused.get_parent() == _access)
	for c: Node in _access.get_children():
		_access.remove_child(c)
		c.queue_free()
	var nearest: Button = null
	for i: int in board.bars.size():
		var bar: SlipBar = board.bars[i]
		var b: Button = Button.new()
		b.flat = true
		b.focus_mode = Control.FOCUS_ALL
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.accessibility_name = SlipDescribe.describe(board, i)
		b.set_meta("bar", bar)
		var r: Rect2 = stage.piece_rect(bar)
		b.position = r.position
		b.size = r.size
		b.pressed.connect(func() -> void:
			var at: int = board.bars.find(bar)
			if at >= 0 and board.state == SlipBoard.State.PLAYING:
				_tap(at))
		_access.add_child(b)
		if keep != null and keep == bar:
			nearest = b
		elif nearest == null and had:
			nearest = b
	if had and nearest != null:
		nearest.grab_focus.call_deferred()


# --- drawing ---------------------------------------------------------------

func _draw_hearts() -> void:
	var r: float = Tokens.dp(11)
	var y: float = _hearts.size.y * 0.5
	var full: int = board.hearts + (1 if _contact_t >= 0.0 else 0)
	var shown: int = maxi(3, full)
	var pulse: float = BarMotion.row_pulse(_row_t, Tokens.reduce_motion) if _row_t >= 0.0 else 1.0
	for i: int in shown:
		var c: Vector2 = Vector2(Tokens.dp(17) + i * Tokens.dp(34), y)
		var s: float = 1.0
		var t: float = _heart_t[mini(i, _heart_t.size() - 1)]
		var col: Color = Tokens.c("danger")
		if t >= 0.0 and not Tokens.reduce_motion:
			var u: float = t / HEART_ANIM
			s = 1.0 + 0.35 * sin(u * PI) if _heart_gain else 1.0 + 0.2 * sin(u * PI)
			if not _heart_gain:
				c.x += sin(u * TAU * 3.0) * Tokens.dp(3) * (1.0 - u)
		if i >= full:
			col = Tokens.c("outline")
		Icon.heart(_hearts, c, r * s * pulse, col)
		if i >= full and t >= 0.0 and not _heart_gain:
			_hearts.draw_line(c + Vector2(-r * 0.1, -r * 0.6), c + Vector2(r * 0.15, r * 0.1), Tokens.c("surface"), Tokens.dp(2))
	for k: int in _heart_bits.capacity:
		if _heart_bits.is_alive(k):
			var pc: Color = _heart_bits.color[k]
			pc.a *= _heart_bits.fade(k)
			_hearts.draw_rect(Rect2(_heart_bits.pos[k] - Vector2.ONE * _heart_bits.radius[k], Vector2.ONE * _heart_bits.radius[k] * 2.0), pc)


func _draw_heal_glow() -> void:
	if not heal_glows():
		return
	_glow_box.border_color = Color(Tokens.c("gold"), BarMotion.glow(_time, Tokens.reduce_motion))
	_heal_btn.draw_style_box(_glow_box, Rect2(Vector2.ZERO, _heal_btn.size))


## Piece the pointing hand shows: the hint, or a free piece on the first level.
func pointer_target() -> SlipBar:
	var target: SlipBar = _hint
	if _guide and target == null:
		var f: int = board.free_bar()
		target = board.bars[f] if f >= 0 else null
	if target == null or not board.bars.has(target) or board.state != SlipBoard.State.PLAYING:
		return null
	return target
