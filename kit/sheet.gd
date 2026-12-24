class_name Sheet
extends Control
## Bottom sheet over a dimmed screen. Slides up; fades with reduce motion.

signal closed
## Any press on the screen while the sheet is open. Buttons still get the press too.
signal tapped

var content: VBoxContainer
var _panel: PanelContainer
var _scroll: ScrollContainer
var dismissable: bool = true


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var scrim: ColorRect = ColorRect.new()
	scrim.color = Tokens.c("scrim")
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.gui_input.connect(func(e: InputEvent) -> void:
		var mb: InputEventMouseButton = e as InputEventMouseButton
		if dismissable and mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			close())
	add_child(scrim)
	_panel = PanelContainer.new()
	var sb: StyleBoxFlat = Ui.box(Tokens.c("surface"), Tokens.RADIUS_L, 24.0)
	sb.corner_radius_bottom_left = 0
	sb.corner_radius_bottom_right = 0
	sb.content_margin_bottom = maxf(Tokens.dp(28), Ui.safe_insets().y + Tokens.dp(12))
	sb.content_margin_top = Tokens.dp(20)
	_panel.add_theme_stylebox_override("panel", sb)
	_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(_panel)
	content = Ui.vbox(Tokens.space(3))
	var grip: ColorRect = ColorRect.new()
	grip.color = Tokens.c("outline")
	grip.custom_minimum_size = Vector2(Tokens.dp(40), Tokens.dp(4))
	grip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(grip)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.add_child(content)
	_panel.add_child(_scroll)
	content.minimum_size_changed.connect(_fit)


## Tall content scrolls inside the sheet instead of running off the top.
func _fit() -> void:
	var room: float = (size.y if size.y > 0.0 else get_viewport_rect().size.y) * 0.85
	_scroll.custom_minimum_size.y = minf(content.get_combined_minimum_size().y, room)


func _input(event: InputEvent) -> void:
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		tapped.emit()


func open() -> void:
	Sfx.play("sheet")
	_fit.call_deferred()
	if Tokens.reduce_motion:
		modulate.a = 0.0
		create_tween().tween_property(self, "modulate:a", 1.0, Tokens.t(Tokens.FAST))
		return
	_panel.modulate.a = 1.0
	await get_tree().process_frame
	_fit()
	await get_tree().process_frame
	var end_y: float = _panel.position.y
	_panel.position.y = size.y
	create_tween().tween_property(_panel, "position:y", end_y, Tokens.BASE).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func close() -> void:
	closed.emit()
	queue_free()
