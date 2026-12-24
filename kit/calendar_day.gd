class_name CalendarDay
extends Button
## One day of the month calendar. Cleared days are filled and show their stars;
## a missed day is an empty ring, today is solid and days ahead are plain numbers.

enum Kind { AHEAD, MISSED, TODAY, CLEARED }

var day: int = 1
var stars: int = 0
var kind: Kind = Kind.AHEAD


func _init() -> void:
	flat = true
	theme_type_variation = "FlatButton"
	custom_minimum_size = Vector2(Tokens.dp(42), Tokens.dp(50))
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_PASS
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


func describe(date: String) -> String:
	match kind:
		Kind.CLEARED:
			return Strings.DAY_CLEARED % [date, stars]
		Kind.TODAY:
			return Strings.DAY_TODAY % date
		Kind.MISSED:
			return Strings.DAY_MISSED % date
	return Strings.DAY_AHEAD % date


func _draw() -> void:
	var r: float = Tokens.dp(17)
	var c: Vector2 = Vector2(size.x * 0.5, r + Tokens.dp(3))
	var ink: Color = Tokens.c("text")
	match kind:
		Kind.CLEARED:
			draw_circle(c, r, Tokens.c("surface_alt"))
			draw_arc(c, r, 0, TAU, 40, Tokens.c("gold") if stars >= 3 else Tokens.c("success"), Tokens.dp(2.5), true)
			for i: int in 3:
				var at: Vector2 = Vector2(c.x + (i - 1) * Tokens.dp(9), c.y + r + Tokens.dp(6))
				draw_colored_polygon(StarRow.star_points(at, Tokens.dp(4)), Tokens.c("gold") if i < stars else Tokens.c("outline"))
		Kind.TODAY:
			draw_circle(c, r, Tokens.c("primary"))
			ink = Tokens.c("on_primary")
		Kind.MISSED:
			draw_arc(c, r, 0, TAU, 40, Tokens.c("outline"), Tokens.dp(1.5), true)
		Kind.AHEAD:
			ink = Tokens.c("text_muted")
	var font: Font = get_theme_default_font()
	var fs: int = int(Tokens.dp(14))
	var w: float = font.get_string_size(str(day), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(font, c + Vector2(-w * 0.5, fs * 0.35), str(day), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)
	if has_focus(true):
		draw_arc(c, r + Tokens.dp(3), 0, TAU, 40, Tokens.c("text"), Tokens.dp(2), true)
