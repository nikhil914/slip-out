class_name Ui
extends RefCounted
## Theme and widget helpers shared by every screen. Colours and sizes come from Tokens.

## Depth of a raised button in dp.
const LIP: float = 4.0


static func theme(accent: Color = Color(0, 0, 0, 0)) -> Theme:
	var primary: Color = Tokens.c("primary") if accent.a == 0.0 else accent
	var t: Theme = Theme.new()
	t.default_font = load("res://kit/Fredoka.ttf")
	t.default_font_size = Tokens.font("body")
	t.set_color("font_color", "Label", Tokens.c("text"))
	_button_styles(t, "Button", primary, Tokens.c("on_primary"))
	t.set_type_variation("SecondaryButton", "Button")
	_button_styles(t, "SecondaryButton", Tokens.c("surface_alt"), Tokens.c("text"))
	t.set_type_variation("FlatButton", "Button")
	_button_styles(t, "FlatButton", Color(0, 0, 0, 0), Tokens.c("text"))
	t.set_font_size("font_size", "Button", Tokens.font("title"))
	t.set_stylebox("panel", "PanelContainer", box(Tokens.c("surface"), Tokens.RADIUS_M))
	var track: StyleBoxFlat = box(Tokens.c("surface_alt"), 999.0, 0.0)
	track.content_margin_top = Tokens.dp(3)
	track.content_margin_bottom = Tokens.dp(3)
	t.set_stylebox("slider", "HSlider", track)
	var fill: StyleBoxFlat = box(primary, 999.0, 0.0)
	fill.content_margin_top = Tokens.dp(3)
	fill.content_margin_bottom = Tokens.dp(3)
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill)
	var knob: ImageTexture = _knob(int(Tokens.dp(26)), primary)
	t.set_icon("grabber", "HSlider", knob)
	t.set_icon("grabber_highlight", "HSlider", knob)
	t.set_icon("grabber_disabled", "HSlider", knob)
	t.set_stylebox("focus", "HSlider", _focus_box())
	var sb: StyleBoxEmpty = StyleBoxEmpty.new()
	t.set_stylebox("panel", "ScrollContainer", sb)
	return t


static func _button_styles(t: Theme, type: String, bg: Color, fg: Color) -> void:
	for state: String in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
		var col: Color = bg
		if state == "pressed" or state == "hover_pressed":
			col = bg.darkened(0.15) if bg.a > 0.0 else Color(Tokens.c("text"), 0.08)
		elif state == "disabled":
			col = Tokens.c("surface_alt") if bg.a > 0.0 else bg
		t.set_stylebox(state, type, box(col, 999.0))
	t.set_stylebox("focus", type, _focus_box())
	for key: String in ["font_color", "font_pressed_color", "font_hover_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(key, type, fg)
	t.set_color("font_disabled_color", type, Tokens.c("text_muted"))


static func _focus_box() -> StyleBoxFlat:
	var f: StyleBoxFlat = StyleBoxFlat.new()
	f.draw_center = false
	f.border_color = Tokens.c("text")
	f.set_border_width_all(int(Tokens.dp(2)))
	f.set_corner_radius_all(999)
	f.expand_margin_left = Tokens.dp(3)
	f.expand_margin_right = Tokens.dp(3)
	f.expand_margin_top = Tokens.dp(3)
	f.expand_margin_bottom = Tokens.dp(3)
	return f


static func _knob(px: int, col: Color) -> ImageTexture:
	var img: Image = Image.create(px, px, false, Image.FORMAT_RGBA8)
	var r: float = px * 0.5
	for y: int in px:
		for x: int in px:
			var d: float = Vector2(x + 0.5 - r, y + 0.5 - r).length()
			var a: float = clampf(r - d, 0.0, 1.0)
			var inner: float = clampf(r * 0.62 - d, 0.0, 1.0)
			var c: Color = col.lerp(Color.WHITE, inner * 0.85)
			c.a = a
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


static func box(color: Color, radius: float = Tokens.RADIUS_M, pad: float = 16.0) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(int(Tokens.dp(radius)) if radius < 999.0 else 999)
	sb.content_margin_left = Tokens.dp(pad)
	sb.content_margin_right = Tokens.dp(pad)
	sb.content_margin_top = Tokens.dp(pad * 0.5)
	sb.content_margin_bottom = Tokens.dp(pad * 0.5)
	sb.anti_aliasing = true
	return sb


## Space the display cutout and the gesture bar take at the top (x) and bottom (y), in canvas px.
static func safe_insets() -> Vector2:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null or not OS.has_feature("mobile"):
		return Vector2.ZERO
	return insets_for(DisplayServer.window_get_size(), DisplayServer.get_display_safe_area(), tree.root.get_visible_rect().size.y)


## Screen px to canvas px. An empty or odd safe area counts as no inset; none takes over 12% of the height.
static func insets_for(window: Vector2i, safe: Rect2i, canvas_height: float) -> Vector2:
	if window.y <= 0 or safe.size.y <= 0:
		return Vector2.ZERO
	var scale: float = canvas_height / window.y
	var most: float = canvas_height * 0.12
	return Vector2(
		clampf(safe.position.y * scale, 0.0, most),
		clampf((window.y - safe.end.y) * scale, 0.0, most))


## Look of a Play button: a raised lip that sinks when pressed, or a flat outline once used up.
static func raised(b: Button, ready: bool) -> void:
	var face: Color = Tokens.c("surface_alt")
	for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
		var sb: StyleBoxFlat = box(face, 999.0)
		if not ready:
			sb.draw_center = false
			sb.border_color = Tokens.c("outline")
			sb.set_border_width_all(int(Tokens.dp(1.5)))
		else:
			var down: bool = state != "normal" and state != "hover"
			sb.border_color = face.darkened(0.25 if Tokens.dark else 0.2)
			sb.border_width_bottom = int(Tokens.dp(1 if down else LIP))
			sb.expand_margin_top = -Tokens.dp(LIP - 1.0) if down else 0.0
		b.add_theme_stylebox_override(state, sb)


static func button(text: String, on_press: Callable, secondary: bool = false) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, Tokens.touch() + Tokens.dp(8))
	if secondary:
		b.theme_type_variation = "SecondaryButton"
	b.pressed.connect(func() -> void:
		Sfx.play("tap")
		on_press.call())
	return b


static func label(text: String, role: String = "body", color_role: String = "text", align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# Short labels never wrap, so a row can't squeeze them into a column of letters.
	if text.length() > 28:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", Tokens.font(role))
	l.add_theme_color_override("font_color", Tokens.c(color_role))
	return l


static func panel(color_role: String = "surface") -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(Tokens.c(color_role), Tokens.RADIUS_M, 20.0))
	return p


static func vbox(gap: int = Tokens.space(3)) -> VBoxContainer:
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", gap)
	return v


static func hbox(gap: int = Tokens.space(3)) -> HBoxContainer:
	var h: HBoxContainer = HBoxContainer.new()
	h.add_theme_constant_override("separation", gap)
	return h


static func margin(child: Control, pad: int = Tokens.space(4)) -> MarginContainer:
	var m: MarginContainer = MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, pad)
	m.add_child(child)
	return m


static func spacer(h: float = -1.0) -> Control:
	var c: Control = Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if h >= 0.0:
		c.custom_minimum_size = Vector2(0, h)
	else:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return c


static func stars(n: int, size: float = 56.0, of: int = 3) -> StarRow:
	var row: StarRow = StarRow.new()
	row.filled = n
	row.total = of
	row.star_size = size
	row.custom_minimum_size = Vector2(size * of * 1.2, size)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return row


static func clear(node: Node) -> void:
	for c: Node in node.get_children():
		node.remove_child(c)
		c.queue_free()
