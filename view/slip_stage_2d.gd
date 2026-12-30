class_name SlipStage2D
extends SlipStage
## The flat board from 1.1: tray, pieces, path preview, hint glow and particles drawn in _draw().
## Shown when Graphics is set to Simple board, and as the fallback for weak phones.

## Space between the tray and the screen edge.
const EDGE: float = 12.0

var _cell: float = 60.0
var _origin: Vector2 = Vector2.ZERO
var _particles: ParticlePool = ParticlePool.new(48, 1.2, 7)
var _dim_box: StyleBoxFlat


func layout() -> void:
	var board: SlipBoard = view.board
	if board == null:
		return
	var s: Vector2 = size
	_cell = floorf(minf((s.x - EDGE * 2.0) / (board.w + 0.5), (s.y - Tokens.dp(8)) / (board.h + 0.7)))
	_cell = maxf(_cell, 8.0)
	_origin = ((s - Vector2(board.w, board.h) * _cell) * 0.5).floor()


func to_cell(p: Vector2) -> Vector2:
	return (p - _origin) / _cell


func cell_rect(c: Vector2i) -> Rect2:
	return Rect2(_origin + Vector2(c) * _cell, Vector2(_cell, _cell))


func piece_rect(bar: SlipBar) -> Rect2:
	var ext: Vector2 = PiecePainter.extent(_cell, bar.dir, bar.length, bar.spin)
	var c: Vector2 = PiecePainter.centre(_origin, _cell, bar.head, bar.dir, bar.length)
	return Rect2(c - ext * 0.5, ext)


func board_rect() -> Rect2:
	return Rect2(_origin, Vector2(view.board.w, view.board.h) * _cell)


func frame_rect() -> Rect2:
	return board_rect().grow(_cell * 0.22)


func cell_px() -> float:
	return _cell


func tick(delta: float) -> void:
	_particles.step(delta)
	queue_redraw()


func on_left(bar: SlipBar, path: Array[Vector2i]) -> void:
	var edge: Vector2i = path[path.size() - 1] if not path.is_empty() else bar.head
	var d: Vector2 = Vector2(SlipBar.DIRS[bar.dir])
	var at: Vector2 = _origin + (Vector2(edge) + Vector2(0.5, 0.5) + d * 0.6) * _cell
	if Tokens.reduce_motion:
		return
	_particles.gravity = Vector2.ZERO
	_particles.burst(at, 9, Color(BoardPalette.piece(bar.dir, bar.spin), 0.8), _cell * 2.2, _cell * 0.09, 0.45, d, PI * 0.45)


func on_win() -> void:
	if Tokens.reduce_motion:
		return
	var board: SlipBoard = view.board
	_particles.gravity = Vector2(0, _cell * 6.0)
	var centre: Vector2 = _origin + Vector2(board.w, board.h) * _cell * 0.5
	for k: int in 4:
		_particles.burst(centre, 10, BoardPalette.PIECES[k], _cell * 7.0, _cell * 0.1, 1.1, Vector2.UP, PI * 0.6)


func _draw() -> void:
	var v: SlipView = view
	var board: SlipBoard = v.board
	if board == null:
		return
	var reduce: bool = Tokens.reduce_motion
	PiecePainter.tray(self, _origin, _cell, board.w, board.h, v.world)
	if v._flash_t >= 0.0:
		var a: float = 0.45 * (1.0 - v._flash_t / SlipView.FLASH)
		for c: Vector2i in v._flash_cells:
			draw_rect(Rect2(_origin + Vector2(c) * _cell, Vector2(_cell, _cell)).grow(-_cell * 0.1), Color(Tokens.c("danger"), a))
	var aid: bool = bool(Save.get_value("aid", false))
	for k: int in board.bars.size():
		var bar: SlipBar = board.bars[k]
		var o: Dictionary = {"aid": aid}
		var d: Vector2 = Vector2(SlipBar.DIRS[bar.dir])
		var off: Vector2 = Vector2.ZERO
		if v._bumped.has(bar):
			var e: Dictionary = v._bumped[bar]
			off += d * BarMotion.bump_offset(float(e["t"]), int(e["gap"]), reduce) * _cell
			o["squint"] = true
		if v._shaken.has(bar):
			var e2: Dictionary = v._shaken[bar]
			off += Vector2(SlipBar.DIRS[int(e2["dir"])]) * BarMotion.shake(float(e2["t"]), reduce) * _cell
			o["squint"] = float(e2["t"]) >= 0.0 and float(e2["t"]) < SlipView.SQUINT
		if v._spun.has(bar):
			o["angle"] = BarMotion.spin_angle(float((v._spun[bar] as Dictionary)["t"]), reduce)
		o["offset"] = off
		o["scale"] = BarMotion.pop_scale(v._pop_t, BarMotion.pop_delay(bar.head), reduce)
		o["pressed"] = bar == v._press
		if not reduce:
			o["blink"] = BarMotion.blink(v._time, bar.head.x * 7 + bar.head.y * 13 + k)
		if bar == v._preview:
			o["look"] = d
			o["scale"] = float(o["scale"]) * 1.06
		PiecePainter.piece(self, _origin, _cell, bar.head, bar.dir, bar.length, bar.spin, o)
		var glow_b: float = BarMotion.block_glow(float((v._shaken[bar] as Dictionary)["t"]), reduce) if v._shaken.has(bar) else 0.0
		if glow_b > 0.0:
			PiecePainter.outline(self, _origin, _cell, bar.head, bar.dir, bar.length, bar.spin, Color(Color.WHITE, glow_b), maxf(_cell * 0.13, 5.0), off)
			PiecePainter.outline(self, _origin, _cell, bar.head, bar.dir, bar.length, bar.spin, Color(Tokens.c("danger"), glow_b), maxf(_cell * 0.07, 3.0), off)
	if v._preview != null and board.bars.has(v._preview):
		var p: SlipBar = v._preview
		PiecePainter.outline(self, _origin, _cell, p.head, p.dir, p.length, p.spin, Tokens.c("text"), maxf(_cell * 0.06, 2.0))
		_draw_path(p)
	if v._hint != null and board.bars.has(v._hint):
		var hb: SlipBar = v._hint
		var glow: float = 0.6 + 0.4 * sin(v._time * 5.0) if not reduce else 1.0
		PiecePainter.outline(self, _origin, _cell, hb.head, hb.dir, hb.length, hb.spin, Color(Tokens.c("gold"), glow), maxf(_cell * 0.08, 3.0))
	for e3: Dictionary in v._leaving:
		var t: float = float(e3["t"])
		var dir: int = int(e3["dir"])
		var dv: Vector2 = Vector2(SlipBar.DIRS[dir])
		var o2: Dictionary = {
			"aid": aid,
			"offset": dv * BarMotion.slide_offset(t, float(e3["travel"]), reduce) * _cell,
			"stretch": BarMotion.slide_stretch(t, reduce),
			"alpha": BarMotion.slide_alpha(t, reduce, float(e3["travel"])),
		}
		PiecePainter.piece(self, _origin, _cell, e3["head"], dir, int(e3["length"]), bool(e3["spin"]), o2)
	for i: int in _particles.capacity:
		if _particles.is_alive(i):
			var pc: Color = _particles.color[i]
			pc.a *= _particles.fade(i)
			draw_circle(_particles.pos[i], _particles.radius[i], pc)
	_draw_loss(aid)
	_draw_pointer()


func _draw_loss(aid: bool) -> void:
	var v: SlipView = view
	var a: float = BarMotion.dim(v._lost_t, Tokens.reduce_motion)
	if a <= 0.0:
		return
	if _dim_box == null:
		_dim_box = StyleBoxFlat.new()
		_dim_box.anti_aliasing = true
	_dim_box.set_corner_radius_all(int(_cell * 0.36))
	_dim_box.bg_color = Color(Tokens.c("scrim"), a)
	draw_style_box(_dim_box, Rect2(_origin, Vector2(v.board.w, v.board.h) * _cell).grow(_cell * 0.22))
	if v.lost_blocker == null or not v.board.bars.has(v.lost_blocker):
		return
	var b: SlipBar = v.lost_blocker
	PiecePainter.piece(self, _origin, _cell, b.head, b.dir, b.length, b.spin, {"aid": aid, "squint": true})
	PiecePainter.outline(self, _origin, _cell, b.head, b.dir, b.length, b.spin, Tokens.c("danger"), maxf(_cell * 0.08, 3.0))


func _draw_path(bar: SlipBar) -> void:
	var board: SlipBoard = view.board
	var i: int = board.bars.find(bar)
	var block: Vector2i = SlipDescribe.block_cell(board, i)
	var ok: Color = Tokens.c("success")
	var bad: Color = Tokens.c("danger")
	for c: Vector2i in board.exit_path(bar):
		var centre: Vector2 = _origin + (Vector2(c) + Vector2(0.5, 0.5)) * _cell
		if c == block:
			var other: SlipBar = board.bars[board.bar_at(c)]
			PiecePainter.outline(self, _origin, _cell, other.head, other.dir, other.length, other.spin, bad, maxf(_cell * 0.06, 2.0))
			var s: float = _cell * 0.18
			draw_line(centre - Vector2(s, s), centre + Vector2(s, s), bad, maxf(_cell * 0.07, 3.0))
			draw_line(centre - Vector2(s, -s), centre + Vector2(s, -s), bad, maxf(_cell * 0.07, 3.0))
			return
		draw_circle(centre, _cell * 0.09, Color(ok if block.x < 0 else bad, 0.85))
	var d: Vector2 = Vector2(SlipBar.DIRS[bar.dir])
	var path: Array[Vector2i] = board.exit_path(bar)
	var last: Vector2i = path[path.size() - 1] if not path.is_empty() else bar.head
	var tip: Vector2 = _origin + (Vector2(last) + Vector2(0.5, 0.5) + d * 0.75) * _cell
	var side: Vector2 = Vector2(-d.y, d.x)
	draw_colored_polygon(PackedVector2Array([tip + d * _cell * 0.18, tip + side * _cell * 0.16, tip - side * _cell * 0.16]), ok)


func _draw_pointer() -> void:
	var target: SlipBar = view.pointer_target()
	if target == null:
		return
	var c: Vector2 = PiecePainter.centre(_origin, _cell, target.head, target.dir, target.length)
	var bob: float = 0.0 if Tokens.reduce_motion else sin(view._time * 4.0) * _cell * 0.08
	Icon.hand(self, c + Vector2(_cell * 0.3, _cell * 0.45 + bob), _cell * 0.6, Tokens.c("text"))
