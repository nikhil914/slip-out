class_name PiecePainter
extends RefCounted
## Draws the tray and the pieces. Shared by the board, the help cards and the home logo.
## Positions are canvas px; origin is the top-left of the grid, cell the cell size.

const STEPS: Array[Vector2] = [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]


static func tray(ci: CanvasItem, origin: Vector2, cell: float, w: int, h: int, world: int) -> void:
	var grid: Rect2 = Rect2(origin, Vector2(w, h) * cell)
	var outer: Rect2 = grid.grow(cell * 0.22)
	ci.draw_style_box(_rounded(Color(0, 0, 0, 0.18), cell * 0.36), Rect2(outer.position + Vector2(0, cell * 0.08), outer.size))
	ci.draw_style_box(_rounded(BoardPalette.rim(world), cell * 0.36), outer)
	var felt: Rect2 = grid.grow(cell * 0.1)
	ci.draw_style_box(_rounded(BoardPalette.felt(world), cell * 0.26), felt)
	_motif(ci, grid, cell, w, h, world)
	var sock: StyleBoxFlat = _rounded(BoardPalette.socket(world), cell * 0.16)
	for y: int in h:
		for x: int in w:
			ci.draw_style_box(sock, Rect2(origin + Vector2(x, y) * cell, Vector2(cell, cell)).grow(-cell * 0.12))


static func _motif(ci: CanvasItem, grid: Rect2, cell: float, w: int, h: int, world: int) -> void:
	var col: Color = BoardPalette.motif_colour(world)
	var lw: float = maxf(cell * 0.025, 1.5)
	match BoardPalette.motif(world):
		"dots":
			for y: int in h + 1:
				for x: int in w + 1:
					ci.draw_circle(grid.position + Vector2(x, y) * cell, cell * 0.045, col)
		"stitch":
			var r: Rect2 = grid.grow(cell * 0.02)
			var pts: Array[Vector2] = [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position]
			for k: int in 4:
				var a: Vector2 = pts[k]
				var b: Vector2 = pts[k + 1]
				var n: int = int(a.distance_to(b) / (cell * 0.25))
				for i: int in range(0, n, 2):
					ci.draw_line(a.lerp(b, float(i) / n), a.lerp(b, float(i + 1) / n), col, lw)
		"stripes":
			for x: int in w + 1:
				var px: float = grid.position.x + x * cell
				ci.draw_line(Vector2(px, grid.position.y), Vector2(px, grid.end.y), col, lw)
		"diagonal":
			for y: int in h + 1:
				for x: int in w + 1:
					var p: Vector2 = grid.position + Vector2(x, y) * cell
					ci.draw_line(p + Vector2(-0.07, 0.07) * cell, p + Vector2(0.07, -0.07) * cell, col, lw)
		"stars":
			for y: int in h + 1:
				for x: int in w + 1:
					if (x * 7 + y * 3) % 4 != 0:
						continue
					var p2: Vector2 = grid.position + Vector2(x, y) * cell
					var s: float = cell * 0.07
					ci.draw_colored_polygon(PackedVector2Array([p2 + Vector2(0, -s), p2 + Vector2(s * 0.3, -s * 0.3), p2 + Vector2(s, 0), p2 + Vector2(s * 0.3, s * 0.3), p2 + Vector2(0, s), p2 + Vector2(-s * 0.3, s * 0.3), p2 + Vector2(-s, 0), p2 + Vector2(-s * 0.3, -s * 0.3)]), col)


## Centre of a piece in px.
static func centre(origin: Vector2, cell: float, head: Vector2i, dir: int, length: int) -> Vector2:
	var tail: Vector2 = Vector2(head) - STEPS[dir] * (length - 1)
	return origin + ((Vector2(head) + tail) * 0.5 + Vector2(0.5, 0.5)) * cell


## Size of a piece in px before effects.
static func extent(cell: float, dir: int, length: int, spin: bool) -> Vector2:
	if spin:
		return Vector2(cell, cell)
	return Vector2(cell * length, cell) if dir == 1 or dir == 3 else Vector2(cell, cell * length)


## o: offset (Vector2 px), stretch, scale, angle, alpha, blink, squint, look (Vector2), aid, pressed.
static func piece(ci: CanvasItem, origin: Vector2, cell: float, head: Vector2i, dir: int, length: int, spin: bool, o: Dictionary = {}) -> void:
	var alpha: float = float(o.get("alpha", 1.0))
	if alpha <= 0.0:
		return
	var d: Vector2 = STEPS[dir]
	var horizontal: bool = dir == 1 or dir == 3
	var stretch: float = float(o.get("stretch", 1.0))
	var sc: float = float(o.get("scale", 1.0)) * (0.95 if bool(o.get("pressed", false)) else 1.0)
	if sc <= 0.0:
		return
	var along: float = stretch * sc
	var across: float = sc / sqrt(maxf(stretch, 0.01))
	var scale_v: Vector2 = Vector2(along, across) if horizontal else Vector2(across, along)
	var at: Vector2 = centre(origin, cell, head, dir, length) + o.get("offset", Vector2.ZERO)
	ci.draw_set_transform(at, float(o.get("angle", 0.0)), scale_v)
	var base: Color = BoardPalette.piece(dir, spin)
	base.a = alpha
	var ink: Color = Color(BoardPalette.INK, alpha)
	var ext: Vector2 = extent(cell, dir, length, spin)
	var body: Rect2 = Rect2(-ext * 0.5, ext).grow(-cell * 0.07)
	var head_local: Vector2 = (Vector2(head) + Vector2(0.5, 0.5)) * cell + origin - centre(origin, cell, head, dir, length)
	if spin:
		head_local = Vector2.ZERO
		ci.draw_circle(Vector2(0, cell * 0.05), cell * 0.38, Color(0, 0, 0, 0.2 * alpha))
		ci.draw_circle(Vector2.ZERO, cell * 0.38, base)
		ci.draw_arc(Vector2.ZERO, cell * 0.38, 0, TAU, 40, Color(base.darkened(0.35), alpha), cell * 0.035, true)
		ci.draw_arc(Vector2(-cell * 0.08, -cell * 0.1), cell * 0.18, PI * 1.1, PI * 1.6, 10, Color(1, 1, 1, 0.35 * alpha), cell * 0.04, true)
		var a0: float = d.angle() + PI * 0.35
		var a1: float = a0 + PI * 1.3
		ci.draw_arc(Vector2.ZERO, cell * 0.465, a0, a1, 24, Color(ink, 0.55 * alpha), cell * 0.035, true)
		var tip: Vector2 = Vector2.from_angle(a1) * cell * 0.465
		var tan: Vector2 = Vector2.from_angle(a1 + PI * 0.5)
		ci.draw_colored_polygon(PackedVector2Array([tip + tan * cell * 0.08, tip + Vector2.from_angle(a1) * cell * 0.06, tip - Vector2.from_angle(a1) * cell * 0.06]), Color(ink, 0.55 * alpha))
	else:
		ci.draw_style_box(_rounded(Color(0, 0, 0, 0.2 * alpha), cell * 0.26), Rect2(body.position + Vector2(0, cell * 0.05), body.size))
		var sb: StyleBoxFlat = _rounded(base, cell * 0.26)
		sb.border_color = Color(base.darkened(0.35), alpha)
		sb.set_border_width_all(maxi(int(cell * 0.035), 1))
		ci.draw_style_box(sb, body)
		var shine: Rect2 = Rect2(body.position + Vector2(cell * 0.12, cell * 0.08), Vector2(body.size.x - cell * 0.24, cell * 0.12))
		ci.draw_style_box(_rounded(Color(1, 1, 1, 0.28 * alpha), cell * 0.06), shine)
		if length > 1:
			var side: Vector2 = Vector2(-d.y, d.x)
			var grain: Color = Color(base.darkened(0.22), 0.6 * alpha)
			for k: float in [-0.24, 0.24]:
				var tail_end: Vector2 = head_local - d * (length - 1) * cell - d * cell * 0.22 + side * k * cell
				var head_end: Vector2 = head_local - d * cell * 0.45 + side * k * cell
				ci.draw_line(tail_end, head_end, grain, maxf(cell * 0.02, 1.0))
			for i: int in range(1, length):
				var c: Vector2 = head_local - d * i * cell
				ci.draw_polyline(PackedVector2Array([c - d * cell * 0.1 + side * cell * 0.16, c + d * cell * 0.08, c - d * cell * 0.1 - side * cell * 0.16]), Color(ink, 0.5 * alpha), maxf(cell * 0.06, 2.0), true)
		if bool(o.get("aid", false)):
			_aid(ci, body, cell, dir, Color(ink, 0.35 * alpha))
	_face(ci, head_local, d, cell, alpha, o)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


static func _face(ci: CanvasItem, h: Vector2, d: Vector2, cell: float, alpha: float, o: Dictionary) -> void:
	var side: Vector2 = Vector2(-d.y, d.x)
	var ink: Color = Color(BoardPalette.INK, alpha)
	var nose_tip: Vector2 = h + d * cell * 0.38
	ci.draw_colored_polygon(PackedVector2Array([nose_tip, h + d * cell * 0.22 + side * cell * 0.11, h + d * cell * 0.22 - side * cell * 0.11]), ink)
	var look: Vector2 = o.get("look", d)
	var blink: float = float(o.get("blink", 0.0))
	var squint: bool = bool(o.get("squint", false))
	for k: float in [-1.0, 1.0]:
		var e: Vector2 = h - d * cell * 0.06 + side * cell * 0.15 * k
		if squint:
			ci.draw_polyline(PackedVector2Array([e - side * cell * 0.07 - d * cell * 0.04, e + d * cell * 0.03, e + side * cell * 0.07 - d * cell * 0.04]), ink, maxf(cell * 0.04, 1.5), true)
			continue
		var rx: float = cell * 0.085
		var ry: float = cell * 0.105 * (1.0 - 0.9 * blink)
		ci.draw_colored_polygon(_ellipse(e, rx, ry, 14), Color(BoardPalette.EYE, alpha))
		if blink < 0.6:
			ci.draw_circle(e + look.normalized() * cell * 0.035, cell * 0.048, ink)


static func _aid(ci: CanvasItem, body: Rect2, cell: float, dir: int, col: Color) -> void:
	var inset: Rect2 = body.grow(-cell * 0.16)
	var corners: Array[Vector2] = [inset.position, Vector2(inset.end.x, inset.position.y), inset.end, Vector2(inset.position.x, inset.end.y)]
	var s: float = cell * 0.05
	var lw: float = maxf(cell * 0.025, 1.0)
	for p: Vector2 in corners:
		match dir:
			0:
				ci.draw_line(p - Vector2(s, 0), p + Vector2(s, 0), col, lw)
			1:
				ci.draw_circle(p, s * 0.7, col)
			2:
				ci.draw_arc(p, s * 0.8, 0, TAU, 10, col, lw)
			3:
				ci.draw_line(p - Vector2(s, s), p + Vector2(s, s), col, lw)
				ci.draw_line(p - Vector2(s, -s), p + Vector2(s, -s), col, lw)


static func _ellipse(c: Vector2, rx: float, ry: float, n: int) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in n:
		var a: float = TAU * i / n
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


## Outline around a piece, drawn in board space with the same offset.
static func outline(ci: CanvasItem, origin: Vector2, cell: float, head: Vector2i, dir: int, length: int, spin: bool, col: Color, width: float, offset: Vector2 = Vector2.ZERO) -> void:
	var at: Vector2 = centre(origin, cell, head, dir, length) + offset
	if spin:
		ci.draw_arc(at, cell * 0.47, 0, TAU, 40, col, width, true)
		return
	var ext: Vector2 = extent(cell, dir, length, spin)
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.draw_center = false
	sb.border_color = col
	sb.set_border_width_all(int(width))
	sb.set_corner_radius_all(int(cell * 0.3))
	sb.anti_aliasing = true
	ci.draw_style_box(sb, Rect2(at - ext * 0.5, ext).grow(-cell * 0.02))


static func _rounded(col: Color, radius: float) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(int(radius))
	sb.anti_aliasing = true
	return sb
