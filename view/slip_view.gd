class_name SlipView
extends Control
## Draws the bars and turns taps into SlipBoard.tap calls.

signal finished(won: bool, stars: int, text: String)

const DIR_COLOURS: Array[Color] = [Color("#4fc3f7"), Color("#ffb74d"), Color("#81c784"), Color("#f06292")]
const SPIN_COLOUR: Color = Color("#ba68c8")
const HUD_H: float = 110.0
const SLIDE_SPEED: float = 2600.0
const SLIDE_TIME: float = 0.45
const BUMP_TIME: float = 0.25
const HINT_TIME: float = 1.6
const END_DELAY: float = 0.5

var board: SlipBoard
var _cell: float = 60.0
var _origin: Vector2 = Vector2.ZERO
var _leaving: Array[Dictionary] = []
var _bump: Dictionary = {}
var _hint_bar: SlipBar = null
var _hint_t: float = 0.0
var _end_t: float = -1.0
var _hint_btn: Button
var _refund_btn: Button
var _bar: HBoxContainer


func setup(level: SlipLevel, set: SlipLevelSet) -> void:
	board = SlipGenerator.generate(level, set.attempts_per_cell)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	_bar = Ui.hbox()
	_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hint_btn = Ui.button("", _on_hint)
	_hint_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_refund_btn = Ui.button("", _on_refund)
	_refund_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bar.add_child(_hint_btn)
	_bar.add_child(_refund_btn)
	add_child(_bar)
	resized.connect(_layout)
	_layout()
	_refresh_buttons()


func _layout() -> void:
	var area: Rect2 = Rect2(0, HUD_H, size.x, size.y - HUD_H - Ui.BUTTON_H - Ui.GAP * 2)
	_cell = minf(area.size.x / board.w, area.size.y / board.h)
	var used: Vector2 = Vector2(board.w, board.h) * _cell
	_origin = area.position + (area.size - used) * 0.5
	queue_redraw()


func _refresh_buttons() -> void:
	_hint_btn.text = "Hint (%d)" % board.hints
	_hint_btn.disabled = board.hints <= 0
	_refund_btn.text = "Heal (%d)" % board.refunds
	_refund_btn.disabled = board.refunds <= 0 or board.bumps <= 0


func _on_hint() -> void:
	var i: int = board.use_hint()
	if i >= 0:
		_hint_bar = board.bars[i]
		_hint_t = HINT_TIME
	_refresh_buttons()


func _on_refund() -> void:
	if board.use_refund():
		Sfx.play("good")
	_refresh_buttons()


func _gui_input(event: InputEvent) -> void:
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	var cell: Vector2i = Vector2i(((mb.position - _origin) / _cell).floor())
	var i: int = board.bar_at(cell)
	if i < 0:
		return
	var bar: SlipBar = board.bars[i]
	match board.tap(i):
		SlipBoard.Tap.LEFT:
			_leaving.append({"bar": bar, "t": 0.0})
			if bar == _hint_bar:
				_hint_bar = null
			Sfx.play("good")
		SlipBoard.Tap.BUMP:
			_bump = {"bar": bar, "t": BUMP_TIME}
			Sfx.play("bad")
			Sfx.buzz(50)
		SlipBoard.Tap.SPUN:
			Sfx.play("tap")
	_refresh_buttons()
	if board.state != SlipBoard.State.PLAYING and _end_t < 0.0:
		_end_t = END_DELAY + (SLIDE_TIME if board.state == SlipBoard.State.WON else 0.0)
	queue_redraw()


func _process(delta: float) -> void:
	var busy: bool = false
	for l: Dictionary in _leaving:
		l["t"] = float(l["t"]) + delta
	_leaving = _leaving.filter(func(l: Dictionary) -> bool: return float(l["t"]) < SLIDE_TIME)
	busy = not _leaving.is_empty()
	if not _bump.is_empty():
		_bump["t"] = float(_bump["t"]) - delta
		if float(_bump["t"]) <= 0.0:
			_bump = {}
		busy = true
	if _hint_t > 0.0:
		_hint_t -= delta
		busy = true
	if _end_t >= 0.0:
		_end_t -= delta
		if _end_t < 0.0:
			_end_t = -10.0
			var won: bool = board.state == SlipBoard.State.WON
			finished.emit(won, board.stars(), "Hearts left: %d" % board.hearts if won else "No hearts left.")
	if busy:
		queue_redraw()


func _draw() -> void:
	var font: Font = get_theme_default_font()
	for k: int in 3:
		var c: Vector2 = Vector2(size.x * 0.5 + (k - 1) * 90.0, HUD_H * 0.45)
		_draw_heart(c, 34.0, Ui.BAD if k < board.hearts else Ui.PANEL_HI)
	var grid: Rect2 = Rect2(_origin, Vector2(board.w, board.h) * _cell)
	draw_style_box(Ui.box(Ui.PANEL, int(_cell * 0.3)), grid.grow(_cell * 0.2))
	for y: int in board.h:
		for x: int in board.w:
			draw_circle(_origin + (Vector2(x, y) + Vector2(0.5, 0.5)) * _cell, _cell * 0.06, Ui.PANEL_HI)
	for bar: SlipBar in board.bars:
		var off: Vector2 = Vector2.ZERO
		if not _bump.is_empty() and _bump["bar"] == bar:
			off = Vector2(bar.step()) * sin(float(_bump["t"]) / BUMP_TIME * PI) * _cell * 0.25
		_draw_bar(bar, off, 1.0)
	for l: Dictionary in _leaving:
		var bar: SlipBar = l["bar"]
		var t: float = float(l["t"])
		_draw_bar(bar, Vector2(bar.step()) * SLIDE_SPEED * t * t / SLIDE_TIME, 1.0 - t / SLIDE_TIME)
	if _hint_bar != null and _hint_t > 0.0:
		for c: Vector2i in _hint_bar.cells():
			var r: Rect2 = Rect2(_origin + Vector2(c) * _cell, Vector2(_cell, _cell))
			draw_rect(r.grow(-_cell * 0.02), Color(1, 1, 1, 0.35 + 0.35 * sin(_hint_t * 10.0)), false, 6.0)
	draw_string(font, Vector2(0, HUD_H * 0.45 + 12.0), "%d left" % board.bars.size(), HORIZONTAL_ALIGNMENT_RIGHT, size.x - Ui.GAP, Ui.FONT_SMALL, Ui.MUTED)


func _draw_bar(bar: SlipBar, off: Vector2, alpha: float) -> void:
	var col: Color = SPIN_COLOUR if bar.spin else DIR_COLOURS[bar.dir]
	col.a = alpha
	var cells: Array[Vector2i] = bar.cells()
	var r: Rect2 = Rect2(_origin + Vector2(cells[0]) * _cell, Vector2(_cell, _cell))
	for c: Vector2i in cells:
		r = r.merge(Rect2(_origin + Vector2(c) * _cell, Vector2(_cell, _cell)))
	r.position += off
	var sb: StyleBoxFlat = Ui.box(col, int(_cell * (0.5 if bar.spin else 0.22)))
	draw_style_box(sb, r.grow(-_cell * 0.08))
	var center: Vector2 = _origin + (Vector2(bar.head) + Vector2(0.5, 0.5)) * _cell + off
	var d: Vector2 = Vector2(bar.step())
	var side: Vector2 = Vector2(-d.y, d.x)
	var s: float = _cell * 0.26
	var ink: Color = Color(Ui.BG, alpha)
	draw_colored_polygon(PackedVector2Array([center + d * s, center - d * s * 0.6 + side * s * 0.9, center - d * s * 0.6 - side * s * 0.9]), ink)
	if bar.spin:
		draw_arc(center, _cell * 0.3, 0.0, PI * 1.5, 16, ink, _cell * 0.05)


func _draw_heart(c: Vector2, r: float, col: Color) -> void:
	draw_circle(c + Vector2(-r * 0.5, -r * 0.2), r * 0.55, col)
	draw_circle(c + Vector2(r * 0.5, -r * 0.2), r * 0.55, col)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 1.02, 0.0), c + Vector2(r * 1.02, 0.0), c + Vector2(0.0, r * 1.1)]), col)
