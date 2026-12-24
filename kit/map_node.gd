class_name MapNode
extends Button
## One level on the map. State is told by shape and icon, not by colour alone.

enum Kind { LOCKED, OPEN, CURRENT, CLEARED, PERFECT }

var number: int = 1
var stars: int = 0
var hard: bool = false
var kind: Kind = Kind.OPEN
var _t: float = 0.0


func _init() -> void:
	flat = true
	theme_type_variation = "FlatButton"
	custom_minimum_size = Vector2(Tokens.dp(72), Tokens.dp(84))
	mouse_filter = Control.MOUSE_FILTER_PASS
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


func _ready() -> void:
	set_process(kind == Kind.CURRENT and not Tokens.reduce_motion)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func describe() -> String:
	var title: String = "Level %d" % number
	if hard:
		title += ", " + Strings.HARD.to_lower()
	match kind:
		Kind.LOCKED:
			return "%s, %s" % [title, Strings.LOCKED.to_lower()]
		Kind.CURRENT:
			return "%s, next to play" % title
		Kind.CLEARED, Kind.PERFECT:
			return "%s, %d of 3 stars" % [title, stars]
	return title


func _draw() -> void:
	var r: float = Tokens.dp(29)
	var c: Vector2 = Vector2(size.x * 0.5, r + Tokens.dp(2))
	var font: Font = get_theme_default_font()
	var fs: int = Tokens.font("title")
	if kind == Kind.CURRENT:
		var k: float = fmod(_t, 1.6) / 1.6
		var ring: float = r + Tokens.dp(4) + (Tokens.dp(8) * k if not Tokens.reduce_motion else 0.0)
		draw_arc(c, ring, 0, TAU, 48, Color(Tokens.c("primary"), 0.7 * (1.0 - k) if not Tokens.reduce_motion else 0.6), Tokens.dp(3), true)
	draw_circle(c + Vector2(0, Tokens.dp(3)), r, Color(0, 0, 0, 0.15))
	var fill: Color = Tokens.c("surface")
	var ink: Color = Tokens.c("text")
	match kind:
		Kind.LOCKED:
			fill = Tokens.c("surface_alt")
			ink = Tokens.c("text_muted")
		Kind.CURRENT:
			fill = Tokens.c("primary")
			ink = Tokens.c("on_primary")
	draw_circle(c, r, fill)
	var rim: Color = Tokens.c("gold") if kind == Kind.PERFECT else Tokens.c("outline")
	draw_arc(c, r, 0, TAU, 48, rim, Tokens.dp(3.5 if kind == Kind.PERFECT else 2), true)
	if kind == Kind.LOCKED:
		Icon.draw(self, "lock", Rect2(c - Vector2(r, r) * 0.7, Vector2(r, r) * 1.4), ink)
	else:
		var text: String = str(number)
		var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, c + Vector2(-w * 0.5, fs * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)
	if kind == Kind.CLEARED or kind == Kind.PERFECT:
		var s: float = Tokens.dp(12)
		for i: int in 3:
			var p: Vector2 = Vector2(size.x * 0.5 + (i - 1) * s * 1.15, c.y + r + s * 0.75)
			var pts: PackedVector2Array = StarRow.star_points(p, s * 0.55)
			draw_colored_polygon(pts, Tokens.c("gold") if i < stars else Tokens.c("surface_alt"))
			var ring2: PackedVector2Array = pts.duplicate()
			ring2.append(pts[0])
			draw_polyline(ring2, Tokens.c("gold_ink") if i < stars else Tokens.c("outline"), 2.0, true)
	if hard:
		_draw_tag(c + Vector2(0, -r), font)
	if has_focus(true):
		draw_arc(c, r + Tokens.dp(5), 0, TAU, 48, Tokens.c("text"), Tokens.dp(2), true)


## A small "Hard" tag over the top edge of the circle.
func _draw_tag(at: Vector2, font: Font) -> void:
	var fs: int = int(Tokens.dp(11))
	var w: float = font.get_string_size(Strings.HARD, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var box: Rect2 = Rect2(at + Vector2(-w * 0.5 - Tokens.dp(6), -Tokens.dp(2)), Vector2(w + Tokens.dp(12), Tokens.dp(16)))
	draw_style_box(Ui.box(Tokens.c("danger"), 8.0, 0.0), box)
	draw_string(font, Vector2(at.x - w * 0.5, box.get_center().y + fs * 0.35), Strings.HARD, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Tokens.c("surface"))
