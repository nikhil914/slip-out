class_name Icon
extends Control
## Small icons drawn in code, so no font needs symbol glyphs.

var kind: String = ""
## Drawn size when the icon fills a bigger control, such as a button; 0 fills it.
var glyph: float = 0.0
var tint: Color = Color.WHITE:
	set(v):
		tint = v
		queue_redraw()


static func make(icon_kind: String, col: Color, px: float) -> Icon:
	var i: Icon = Icon.new()
	i.kind = icon_kind
	i.tint = col
	i.custom_minimum_size = Vector2(px, px)
	i.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return i


## Round icon button, 48 dp or more, with a screen reader name.
static func button(icon_kind: String, name: String, on_press: Callable, flat: bool = true) -> Button:
	var b: Button = Button.new()
	b.theme_type_variation = "FlatButton" if flat else "SecondaryButton"
	b.custom_minimum_size = Vector2(Tokens.touch(), Tokens.touch())
	b.accessibility_name = name
	b.tooltip_text = name
	var icon: Icon = make(icon_kind, Tokens.c("text"), Tokens.dp(26))
	icon.glyph = Tokens.dp(26)
	icon.custom_minimum_size = Vector2.ZERO
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b.add_child(icon)
	b.pressed.connect(func() -> void:
		Sfx.play("tap")
		on_press.call())
	return b


func _draw() -> void:
	var r: Rect2 = Rect2(Vector2.ZERO, size)
	if glyph > 0.0:
		r = Rect2((size - Vector2(glyph, glyph)) * 0.5, Vector2(glyph, glyph))
	draw(self, kind, r, tint)


static func draw(ci: CanvasItem, what: String, r: Rect2, col: Color) -> void:
	var c: Vector2 = r.get_center()
	var s: float = minf(r.size.x, r.size.y)
	var w: float = maxf(s * 0.11, 2.0)
	match what:
		"back":
			ci.draw_polyline(PackedVector2Array([c + Vector2(s * 0.15, -s * 0.32), c + Vector2(-s * 0.18, 0), c + Vector2(s * 0.15, s * 0.32)]), col, w, true)
		"next":
			ci.draw_polyline(PackedVector2Array([c + Vector2(-s * 0.15, -s * 0.32), c + Vector2(s * 0.18, 0), c + Vector2(-s * 0.15, s * 0.32)]), col, w, true)
		"help":
			ci.draw_arc(c, s * 0.44, 0, TAU, 32, col, w * 0.8, true)
			ci.draw_arc(c + Vector2(0, -s * 0.1), s * 0.14, PI * 1.05, PI * 2.35, 12, col, w * 0.8, true)
			ci.draw_line(c + Vector2(0, s * 0.03), c + Vector2(0, s * 0.12), col, w * 0.8, true)
			ci.draw_circle(c + Vector2(0, s * 0.25), w * 0.55, col)
		"gear":
			for k: int in 8:
				var a: float = k * TAU / 8.0
				ci.draw_line(c + Vector2.from_angle(a) * s * 0.28, c + Vector2.from_angle(a) * s * 0.46, col, w * 1.3, true)
			ci.draw_arc(c, s * 0.28, 0, TAU, 24, col, w, true)
			ci.draw_arc(c, s * 0.1, 0, TAU, 16, col, w * 0.8, true)
		"bulb":
			ci.draw_circle(c + Vector2(0, -s * 0.1), s * 0.27, col)
			ci.draw_rect(Rect2(c + Vector2(-s * 0.13, s * 0.12), Vector2(s * 0.26, s * 0.12)), col)
			ci.draw_line(c + Vector2(-s * 0.1, s * 0.33), c + Vector2(s * 0.1, s * 0.33), col, w, true)
		"heart":
			heart(ci, c + Vector2(0, -s * 0.04), s * 0.36, col)
		"heart_plus":
			heart(ci, c + Vector2(-s * 0.06, -s * 0.04), s * 0.32, col)
			var p: Vector2 = c + Vector2(s * 0.3, s * 0.26)
			ci.draw_circle(p, s * 0.17, col)
			ci.draw_line(p - Vector2(s * 0.09, 0), p + Vector2(s * 0.09, 0), Color(0, 0, 0, 0.75), w * 0.7)
			ci.draw_line(p - Vector2(0, s * 0.09), p + Vector2(0, s * 0.09), Color(0, 0, 0, 0.75), w * 0.7)
		"lock":
			ci.draw_arc(c + Vector2(0, -s * 0.08), s * 0.17, PI, TAU, 16, col, w, true)
			ci.draw_line(c + Vector2(-s * 0.17, -s * 0.08), c + Vector2(-s * 0.17, s * 0.02), col, w)
			ci.draw_line(c + Vector2(s * 0.17, -s * 0.08), c + Vector2(s * 0.17, s * 0.02), col, w)
			var body: StyleBoxFlat = StyleBoxFlat.new()
			body.bg_color = col
			body.set_corner_radius_all(int(s * 0.06))
			ci.draw_style_box(body, Rect2(c + Vector2(-s * 0.26, -s * 0.0), Vector2(s * 0.52, s * 0.36)))
		"star":
			ci.draw_colored_polygon(StarRow.star_points(c, s * 0.46), col)
		"play":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.2, -s * 0.3), c + Vector2(s * 0.3, 0), c + Vector2(-s * 0.2, s * 0.3)]), col)
		"retry":
			ci.draw_arc(c, s * 0.3, -PI * 0.35, PI * 1.35, 24, col, w, true)
			var tip: Vector2 = c + Vector2.from_angle(-PI * 0.35) * s * 0.3
			ci.draw_colored_polygon(PackedVector2Array([tip + Vector2(-s * 0.02, -s * 0.16), tip + Vector2(s * 0.14, s * 0.06), tip + Vector2(-s * 0.16, s * 0.06)]), col)
		"map":
			ci.draw_polyline(PackedVector2Array([c + Vector2(-s * 0.36, s * 0.3), c + Vector2(-s * 0.1, -s * 0.05), c + Vector2(s * 0.12, s * 0.12), c + Vector2(s * 0.36, -s * 0.3)]), col, w, true)
			ci.draw_circle(c + Vector2(s * 0.36, -s * 0.3), w * 0.9, col)
		"calendar":
			var frame: StyleBoxFlat = StyleBoxFlat.new()
			frame.draw_center = false
			frame.border_color = col
			frame.set_border_width_all(int(w * 0.8))
			frame.set_corner_radius_all(int(s * 0.08))
			ci.draw_style_box(frame, Rect2(c - Vector2(s * 0.38, s * 0.32), Vector2(s * 0.76, s * 0.7)))
			ci.draw_rect(Rect2(c - Vector2(s * 0.38, s * 0.32), Vector2(s * 0.76, s * 0.18)), col)
			ci.draw_circle(c + Vector2(s * 0.12, s * 0.16), s * 0.08, col)
		"flame":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s * 0.42), c + Vector2(s * 0.24, -s * 0.05), c + Vector2(s * 0.27, s * 0.18), c + Vector2(s * 0.14, s * 0.38), c + Vector2(-s * 0.14, s * 0.38), c + Vector2(-s * 0.27, s * 0.18), c + Vector2(-s * 0.2, -s * 0.08)]), col)
		"share":
			for p2: Vector2 in [Vector2(-0.24, 0), Vector2(0.22, -0.24), Vector2(0.22, 0.24)]:
				ci.draw_circle(c + p2 * s, s * 0.1, col)
			ci.draw_line(c + Vector2(-0.24, 0) * s, c + Vector2(0.22, -0.24) * s, col, w * 0.7, true)
			ci.draw_line(c + Vector2(-0.24, 0) * s, c + Vector2(0.22, 0.24) * s, col, w * 0.7, true)
		"check":
			ci.draw_polyline(PackedVector2Array([c + Vector2(-s * 0.28, 0), c + Vector2(-s * 0.06, s * 0.22), c + Vector2(s * 0.3, -s * 0.22)]), col, w, true)
		"hand":
			hand(ci, c, s, col)


static func heart(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	ci.draw_circle(c + Vector2(-r * 0.5, -r * 0.2), r * 0.55, col)
	ci.draw_circle(c + Vector2(r * 0.5, -r * 0.2), r * 0.55, col)
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 1.02, 0.0), c + Vector2(r * 1.02, 0.0), c + Vector2(0.0, r * 1.1)]), col)


## Pointing hand, finger tip at c + (0, -0.45 s).
static func hand(ci: CanvasItem, c: Vector2, s: float, col: Color) -> void:
	var ink: Color = Color(0.16, 0.13, 0.12, col.a)
	var finger: Rect2 = Rect2(c + Vector2(-s * 0.09, -s * 0.46), Vector2(s * 0.18, s * 0.5))
	var palm: Rect2 = Rect2(c + Vector2(-s * 0.2, -s * 0.02), Vector2(s * 0.46, s * 0.42))
	for rr: Rect2 in [finger, palm]:
		var sb: StyleBoxFlat = StyleBoxFlat.new()
		sb.bg_color = col
		sb.border_color = ink
		sb.set_border_width_all(maxi(int(s * 0.035), 2))
		sb.set_corner_radius_all(int(s * 0.09))
		sb.anti_aliasing = true
		ci.draw_style_box(sb, rr)
	ci.draw_rect(Rect2(finger.position + Vector2(s * 0.035, s * 0.3), Vector2(finger.size.x - s * 0.07, s * 0.2)), col)
