class_name LookSwatch
extends Control
## Small picture of a look for the Looks sheet. Locked looks show as a grey silhouette.

var look_id: String = ""
var locked: bool = false


static func make(id: String, is_locked: bool) -> LookSwatch:
	var s: LookSwatch = LookSwatch.new()
	s.look_id = id
	s.locked = is_locked
	s.custom_minimum_size = Vector2(Tokens.dp(52), Tokens.dp(40))
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return s


func _draw() -> void:
	var it: Dictionary = SlipLooks.item(look_id)
	var r: Rect2 = Rect2(Vector2.ZERO, size).grow(-Tokens.dp(2))
	var grey: Color = Tokens.c("outline")
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.set_corner_radius_all(int(Tokens.dp(8)))
	sb.anti_aliasing = true
	match str(it.get("kind", "")):
		"wood":
			sb.bg_color = grey if locked else LookPalette.frame(look_id)
			draw_style_box(sb, r)
			var bar: StyleBoxFlat = sb.duplicate()
			bar.bg_color = grey.darkened(0.2) if locked else LookPalette.body(1, false, look_id)
			draw_style_box(bar, Rect2(r.position + Vector2(r.size.x * 0.15, r.size.y * 0.3), Vector2(r.size.x * 0.7, r.size.y * 0.4)))
		"felt":
			sb.bg_color = grey if locked else LookPalette.felt(0, look_id)
			draw_style_box(sb, r)
		_:
			sb.bg_color = grey if locked else LookPalette.frame()
			draw_style_box(sb, r)
			var inner: StyleBoxFlat = sb.duplicate()
			inner.bg_color = Tokens.c("surface_alt")
			draw_style_box(inner, r.grow(-Tokens.dp(6)))
			if look_id == "brass":
				for c: Vector2 in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
					var p: Vector2 = c + (r.get_center() - c).normalized() * Tokens.dp(5)
					draw_circle(p, Tokens.dp(4), grey.darkened(0.2) if locked else LookPalette.BRASS)
	if locked:
		Icon.draw(self, "lock", Rect2(r.get_center() - Vector2.ONE * Tokens.dp(10), Vector2.ONE * Tokens.dp(20)), Tokens.c("text_muted"))
