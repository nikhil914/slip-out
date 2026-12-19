class_name SlipView
extends Control
## The play screen: hearts, pieces left, the tray, Hint and Heal.
## Turns taps into SlipBoard.tap calls and animates what the board says happened.

signal finished(won: bool, stars: int, info: Dictionary)
signal acted(actions: Array[int])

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
var _total: int = 1
var _time: float = 0.0
var _pop_t: float = 0.0
var _cell: float = 60.0
var _origin: Vector2 = Vector2.ZERO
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
var _dim_box: StyleBoxFlat
var _end_t: float = -1.0
var _tip_t: float = -1.0
var _guide: bool = false
var _particles: ParticlePool = ParticlePool.new(48, 1.2, 7)

var _canvas: Control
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


## Builds the board for a level and replays saved actions on it.
func setup(level: SlipLevel, attempts: int, world_index: int, index: int, saved: Array[int]) -> void:
	board = SlipGenerator.generate(level, attempts)
	_start_hints = board.hints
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
	var box: VBoxContainer = Ui.vbox(Tokens.space(2))
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(box)
	box.add_child(_hud())
	_canvas = Control.new()
	_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	_canvas.clip_contents = false
	_canvas.draw.connect(_draw_board)
	_canvas.gui_input.connect(_on_board_input)
	_canvas.resized.connect(_layout)
	box.add_child(_canvas)
	_access = Control.new()
	_access.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_access.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.add_child(_access)
	_tip = Ui.panel("surface_alt")
	_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip_label = Ui.label("", "body", "text")
	_tip_label.autowrap_mode = TextServer.AUTOWRAP_OFF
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
		_show_tip("tap", Strings.TIP_TAP)
	elif level_index == 1 and actions.is_empty():
		_show_tip("hold", Strings.TIP_HOLD)
	if Tokens.reduce_motion:
		_pop_t = BarMotion.pop_done_time()


func _hud() -> HBoxContainer:
	var row: HBoxContainer = Ui.hbox(Tokens.space(2))
	_hearts = Control.new()
	_hearts.custom_minimum_size = Vector2(Tokens.dp(34) * 3, Tokens.touch())
	_hearts.focus_mode = Control.FOCUS_NONE
	_hearts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hearts.draw.connect(_draw_hearts)
	row.add_child(_hearts)
	var gap: Control = Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(gap)
	var pill: PanelContainer = PanelContainer.new()
	pill.add_theme_stylebox_override("panel", Ui.box(Tokens.c("surface"), Tokens.RADIUS_L, 12.0))
	_left = Ui.label("", "label", "text")
	_left.autowrap_mode = TextServer.AUTOWRAP_OFF
	pill.add_child(_left)
	pill.draw.connect(func() -> void:
		var pad: float = Tokens.dp(12)
		var track: Rect2 = Rect2(pad, pill.size.y - Tokens.dp(7), pill.size.x - pad * 2.0, Tokens.dp(3))
		pill.draw_rect(track, Tokens.c("outline"))
		var done: float = 1.0 - float(board.bars.size()) / _total
		pill.draw_rect(Rect2(track.position, Vector2(track.size.x * done, track.size.y)), Tokens.c("primary")))
	_pill = pill
	row.add_child(pill)
	return row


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
	inner.add_child(Icon.make(kind, Tokens.c("text"), Tokens.dp(22)))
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
	b.pressed.connect(func() -> void:
		Sfx.play("tap")
		cb.call())
	return [b, badge]


func _layout() -> void:
	if board == null:
		return
	var s: Vector2 = _canvas.size
	_cell = floorf(minf(s.x / (board.w + 0.7), (s.y - Tokens.dp(8)) / (board.h + 0.7)))
	_cell = maxf(_cell, 8.0)
	_origin = ((s - Vector2(board.w, board.h) * _cell) * 0.5).floor()
	_place_tip()
	_rebuild_access()


func _process(delta: float) -> void:
	_time += delta
	_pop_t += delta
	var reduce: bool = Tokens.reduce_motion
	for i: int in range(_leaving.size() - 1, -1, -1):
		_leaving[i]["t"] = float(_leaving[i]["t"]) + delta
		if float(_leaving[i]["t"]) >= BarMotion.slide_time(reduce):
			_leaving.remove_at(i)
	_age(_bumped, delta, BarMotion.BUMP)
	_age(_shaken, delta, maxf(BarMotion.SHAKE, SQUINT))
	_age(_spun, delta, BarMotion.SPIN)
	if _flash_t >= 0.0:
		_flash_t += delta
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
		_lost_t += delta
	_hearts.queue_redraw()
	if heal_glows() or _glowing:
		_glowing = heal_glows()
		_heal_btn.queue_redraw()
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
	_particles.step(delta)
	if _end_t >= 0.0:
		_end_t -= delta
		if _end_t < 0.0:
			_finish()
	_canvas.queue_redraw()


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
		else:
			if _press != null and _preview == null:
				var i2: int = board.bars.find(_press)
				_press = null
				if i2 >= 0:
					_tap(i2)
			else:
				_press = null
				if _preview_left < 0.0:
					_preview = null
		_canvas.accept_event()
	elif event is InputEventMouseMotion and _press != null and _preview == null:
		if (event as InputEventMouseMotion).position.distance_to(_press_at) > _cell * DRAG_CANCEL:
			_press = null


func _piece_at(p: Vector2) -> int:
	return SlipDescribe.nearest(board, (p - _origin) / _cell, REACH)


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
			Sfx.note(_streak - 1)
			Sfx.haptic("tick")
			_puff(bar, path)
			_say(Strings.LIVE_SLID % board.bars.size())
		SlipBoard.Tap.BUMP:
			_bumped[bar] = {"t": 0.0, "gap": path.find(block_at)}
			if blocker_bar != null:
				_shaken[blocker_bar] = {"t": 0.0}
			_flash_cells = path.slice(0, maxi(path.find(block_at) + 1, 1))
			_flash_t = 0.0
			_streak = 0
			_heart_t[clampi(hearts_before - 1, 0, _heart_t.size() - 1)] = 0.0
			_heart_gain = false
			Sfx.play("bump")
			Sfx.haptic("thud")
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
			Sfx.play("spin")
			Sfx.haptic("tick")
			_say(Strings.LIVE_SPIN % Strings.DIR_NAMES[bar.dir])
			_show_tip("spin", Strings.TIP_SPIN)
	if board.state == SlipBoard.State.WON:
		_confetti()
		_say(Strings.LIVE_WIN % board.stars())
		_end_t = BarMotion.slide_time(Tokens.reduce_motion) + 0.5
	elif board.state == SlipBoard.State.LOST:
		_say(Strings.LIVE_LOSS)
		lost_blocker = blocker_bar
		_lost_t = 0.0
		_end_t = 0.8
	_refresh()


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
		_show_tip("", Strings.HEAL_NONE)
		return
	actions.append(SlipRun.HEAL)
	acted.emit(actions)
	_heart_t[clampi(board.hearts - 1, 0, _heart_t.size() - 1)] = 0.0
	_heart_gain = true
	Sfx.play("heal")
	Sfx.haptic("success")
	_say(Strings.LIVE_HEAL % board.hearts)
	_refresh()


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
	finished.emit(won, board.stars(), {"bumps": board.bumps, "hints": _start_hints - board.hints})


# --- feedback --------------------------------------------------------------

func _refresh() -> void:
	_left.text = Strings.LEFT % board.bars.size()
	_pill.queue_redraw()
	_hearts.accessibility_name = Strings.HEARTS % board.hearts
	_hint_count.text = str(board.hints)
	_heal_count.text = str(board.refunds)
	_hint_btn.accessibility_name = Strings.HINT_LABEL % board.hints
	_heal_btn.accessibility_name = Strings.HEAL_LABEL % board.refunds
	_hint_btn.modulate.a = 1.0 if board.hints > 0 else 0.55
	_heal_btn.modulate.a = 1.0 if board.refunds > 0 and board.bumps > 0 else 0.55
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


## Above the tray when there is room, so the tip covers no piece; else over its bottom edge.
func _place_tip() -> void:
	var w: float = maxf(_canvas.size.x - Tokens.dp(32), Tokens.dp(100))
	_tip.size = Vector2(w, 0)
	_tip.reset_size()
	_tip.size.x = w
	var h: float = _tip.size.y
	var y: float = _origin.y - h - Tokens.dp(6)
	if y < 0.0:
		y = _canvas.size.y - h - Tokens.dp(4)
	_tip.position = Vector2((_canvas.size.x - _tip.size.x) * 0.5, y)


func _hide_tip() -> void:
	_tip.visible = false
	_tip_t = -1.0


func _say(text: String) -> void:
	_live.text = text


func _puff(bar: SlipBar, path: Array[Vector2i]) -> void:
	var edge: Vector2i = path[path.size() - 1] if not path.is_empty() else bar.head
	var d: Vector2 = Vector2(SlipBar.DIRS[bar.dir])
	var at: Vector2 = _origin + (Vector2(edge) + Vector2(0.5, 0.5) + d * 0.6) * _cell
	var n: int = 4 if Tokens.reduce_motion else 9
	_particles.gravity = Vector2.ZERO
	_particles.burst(at, n, Color(BoardPalette.piece(bar.dir, bar.spin), 0.8), _cell * 2.2, _cell * 0.09, 0.45, d, PI * 0.45)


func _confetti() -> void:
	if Tokens.reduce_motion:
		return
	_particles.gravity = Vector2(0, _cell * 6.0)
	var centre: Vector2 = _origin + Vector2(board.w, board.h) * _cell * 0.5
	for k: int in 4:
		_particles.burst(centre, 10, BoardPalette.PIECES[k], _cell * 7.0, _cell * 0.1, 1.1, Vector2.UP, PI * 0.6)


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
		var ext: Vector2 = PiecePainter.extent(_cell, bar.dir, bar.length, bar.spin)
		var c: Vector2 = PiecePainter.centre(_origin, _cell, bar.head, bar.dir, bar.length)
		b.position = c - ext * 0.5
		b.size = ext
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
	var full: int = board.hearts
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


func _draw_heal_glow() -> void:
	if not heal_glows():
		return
	_glow_box.border_color = Color(Tokens.c("gold"), BarMotion.glow(_time, Tokens.reduce_motion))
	_heal_btn.draw_style_box(_glow_box, Rect2(Vector2.ZERO, _heal_btn.size))


func _draw_board() -> void:
	var ci: Control = _canvas
	var reduce: bool = Tokens.reduce_motion
	PiecePainter.tray(ci, _origin, _cell, board.w, board.h, world)
	if _flash_t >= 0.0:
		var a: float = 0.45 * (1.0 - _flash_t / FLASH)
		for c: Vector2i in _flash_cells:
			ci.draw_rect(Rect2(_origin + Vector2(c) * _cell, Vector2(_cell, _cell)).grow(-_cell * 0.1), Color(Tokens.c("danger"), a))
	var aid: bool = bool(Save.get_value("aid", false))
	for k: int in board.bars.size():
		var bar: SlipBar = board.bars[k]
		var o: Dictionary = {"aid": aid}
		var d: Vector2 = Vector2(SlipBar.DIRS[bar.dir])
		var off: Vector2 = Vector2.ZERO
		if _bumped.has(bar):
			var e: Dictionary = _bumped[bar]
			off += d * BarMotion.bump_offset(float(e["t"]), int(e["gap"]), reduce) * _cell
			o["squint"] = true
		if _shaken.has(bar):
			var e2: Dictionary = _shaken[bar]
			off += Vector2(-d.y, d.x) * BarMotion.shake(float(e2["t"]), reduce) * _cell
			o["squint"] = float(e2["t"]) < SQUINT
		if _spun.has(bar):
			o["angle"] = BarMotion.spin_angle(float((_spun[bar] as Dictionary)["t"]), reduce)
		o["offset"] = off
		o["scale"] = BarMotion.pop_scale(_pop_t, BarMotion.pop_delay(bar.head), reduce)
		o["pressed"] = bar == _press
		if not reduce:
			o["blink"] = BarMotion.blink(_time, bar.head.x * 7 + bar.head.y * 13 + k)
		if bar == _preview:
			o["look"] = d
			o["scale"] = float(o["scale"]) * 1.06
		PiecePainter.piece(ci, _origin, _cell, bar.head, bar.dir, bar.length, bar.spin, o)
		if _shaken.has(bar) and float((_shaken[bar] as Dictionary)["t"]) < SQUINT:
			PiecePainter.outline(ci, _origin, _cell, bar.head, bar.dir, bar.length, bar.spin, Tokens.c("danger"), maxf(_cell * 0.06, 2.0), off)
	if _preview != null and board.bars.has(_preview):
		PiecePainter.outline(ci, _origin, _cell, _preview.head, _preview.dir, _preview.length, _preview.spin, Tokens.c("text"), maxf(_cell * 0.06, 2.0))
		_draw_path(ci, _preview)
	if _hint != null and board.bars.has(_hint):
		var glow: float = 0.6 + 0.4 * sin(_time * 5.0) if not reduce else 1.0
		PiecePainter.outline(ci, _origin, _cell, _hint.head, _hint.dir, _hint.length, _hint.spin, Color(Tokens.c("gold"), glow), maxf(_cell * 0.08, 3.0))
	for e3: Dictionary in _leaving:
		var t: float = float(e3["t"])
		var dir: int = int(e3["dir"])
		var dv: Vector2 = Vector2(SlipBar.DIRS[dir])
		var o2: Dictionary = {
			"aid": aid,
			"offset": dv * BarMotion.slide_offset(t, float(e3["travel"]), reduce) * _cell,
			"stretch": BarMotion.slide_stretch(t, reduce),
			"alpha": BarMotion.slide_alpha(t, reduce),
		}
		PiecePainter.piece(ci, _origin, _cell, e3["head"], dir, int(e3["length"]), bool(e3["spin"]), o2)
	for i: int in _particles.capacity:
		if _particles.is_alive(i):
			var pc: Color = _particles.color[i]
			pc.a *= _particles.fade(i)
			ci.draw_circle(_particles.pos[i], _particles.radius[i], pc)
	_draw_loss(ci, aid)
	_draw_pointer(ci)


func _draw_loss(ci: CanvasItem, aid: bool) -> void:
	var a: float = BarMotion.dim(_lost_t, Tokens.reduce_motion)
	if a <= 0.0:
		return
	if _dim_box == null:
		_dim_box = StyleBoxFlat.new()
		_dim_box.anti_aliasing = true
	_dim_box.set_corner_radius_all(int(_cell * 0.36))
	_dim_box.bg_color = Color(Tokens.c("scrim"), a)
	ci.draw_style_box(_dim_box, Rect2(_origin, Vector2(board.w, board.h) * _cell).grow(_cell * 0.22))
	if lost_blocker == null or not board.bars.has(lost_blocker):
		return
	var b: SlipBar = lost_blocker
	PiecePainter.piece(ci, _origin, _cell, b.head, b.dir, b.length, b.spin, {"aid": aid, "squint": true})
	PiecePainter.outline(ci, _origin, _cell, b.head, b.dir, b.length, b.spin, Tokens.c("danger"), maxf(_cell * 0.08, 3.0))


func _draw_path(ci: CanvasItem, bar: SlipBar) -> void:
	var i: int = board.bars.find(bar)
	var block: Vector2i = SlipDescribe.block_cell(board, i)
	var ok: Color = Tokens.c("success")
	var bad: Color = Tokens.c("danger")
	for c: Vector2i in board.exit_path(bar):
		var centre: Vector2 = _origin + (Vector2(c) + Vector2(0.5, 0.5)) * _cell
		if c == block:
			var other: SlipBar = board.bars[board.bar_at(c)]
			PiecePainter.outline(ci, _origin, _cell, other.head, other.dir, other.length, other.spin, bad, maxf(_cell * 0.06, 2.0))
			var s: float = _cell * 0.18
			ci.draw_line(centre - Vector2(s, s), centre + Vector2(s, s), bad, maxf(_cell * 0.07, 3.0))
			ci.draw_line(centre - Vector2(s, -s), centre + Vector2(s, -s), bad, maxf(_cell * 0.07, 3.0))
			return
		ci.draw_circle(centre, _cell * 0.09, Color(ok if block.x < 0 else bad, 0.85))
	var d: Vector2 = Vector2(SlipBar.DIRS[bar.dir])
	var path: Array[Vector2i] = board.exit_path(bar)
	var last: Vector2i = path[path.size() - 1] if not path.is_empty() else bar.head
	var tip: Vector2 = _origin + (Vector2(last) + Vector2(0.5, 0.5) + d * 0.75) * _cell
	var side: Vector2 = Vector2(-d.y, d.x)
	ci.draw_colored_polygon(PackedVector2Array([tip + d * _cell * 0.18, tip + side * _cell * 0.16, tip - side * _cell * 0.16]), ok)


func _draw_pointer(ci: CanvasItem) -> void:
	var target: SlipBar = _hint
	if _guide and target == null:
		var f: int = board.free_bar()
		target = board.bars[f] if f >= 0 else null
	if target == null or not board.bars.has(target) or board.state != SlipBoard.State.PLAYING:
		return
	var c: Vector2 = PiecePainter.centre(_origin, _cell, target.head, target.dir, target.length)
	var bob: float = 0.0 if Tokens.reduce_motion else sin(_time * 4.0) * _cell * 0.08
	Icon.hand(ci, c + Vector2(_cell * 0.3, _cell * 0.45 + bob), _cell * 0.6, Tokens.c("text"))
