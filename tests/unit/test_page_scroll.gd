extends GutTest
## Touch on the settings page: drags scroll from anywhere, taps still press, sliders keep their value.

var _saved: Dictionary
var main: Shell


func before_each() -> void:
	_saved = Save.data.duplicate(true)
	Save.data = Save.defaults()
	Save.data["stars"] = {"0": 3}
	Save.data["text_size"] = 2
	main = load("res://main.tscn").instantiate()
	add_child_autofree(main)
	main.set_anchors_preset(Control.PRESET_TOP_LEFT)
	main.size = Vector2(1080, 1500)
	await wait_process_frames(2)
	main.show_settings()
	await wait_process_frames(4)


func after_each() -> void:
	Save.data = _saved


func _page() -> PageScroll:
	return main.find_children("*", "PageScroll", true, false)[0] as PageScroll


func _row(i: int) -> Control:
	return _page().get_child(0).get_child(i) as Control


func _button(at: Vector2, down: bool) -> void:
	var e: InputEventMouseButton = InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	e.position = at
	e.global_position = at
	get_viewport().push_input(e, true)


func _drag(from: Vector2, by: Vector2) -> void:
	_button(from, true)
	var last: Vector2 = from
	for i: int in 10:
		var e: InputEventMouseMotion = InputEventMouseMotion.new()
		e.position = from + by * (i + 1) / 10.0
		e.global_position = e.position
		e.relative = e.position - last
		e.button_mask = MOUSE_BUTTON_MASK_LEFT
		last = e.position
		get_viewport().push_input(e, true)
		await wait_process_frames(1)
	_button(last, false)
	await wait_process_frames(2)


func test_drag_on_a_row_scrolls_and_does_not_press_it() -> void:
	var on: bool = bool(Save.get_value("haptics", true))
	await _drag(_row(3).get_global_rect().get_center(), Vector2(0, -300))
	assert_gt(_page().scroll_vertical, 200)
	assert_eq(bool(Save.get_value("haptics", true)), on)


func test_a_slightly_shaky_tap_still_presses() -> void:
	var on: bool = bool(Save.get_value("haptics", true))
	await _drag(_row(3).get_global_rect().get_center(), Vector2(5, -12))
	assert_eq(_page().scroll_vertical, 0)
	assert_ne(bool(Save.get_value("haptics", true)), on)


func test_up_drag_on_a_slider_scrolls_and_keeps_the_value() -> void:
	var s: PageSlider = _row(1).find_children("*", "PageSlider", true, false)[0] as PageSlider
	var before: float = s.value
	var r: Rect2 = s.get_global_rect()
	await _drag(r.position + r.size * Vector2(0.9, 0.5), Vector2(10, -300))
	assert_gt(_page().scroll_vertical, 200)
	assert_eq(s.value, before)
	assert_true(s.editable)


func test_sideways_drag_on_a_slider_moves_only_the_knob() -> void:
	var s: PageSlider = _row(2).find_children("*", "PageSlider", true, false)[0] as PageSlider
	var r: Rect2 = s.get_global_rect()
	await _drag(r.position + r.size * Vector2(0.2, 0.5), Vector2(r.size.x * 0.6, -80))
	assert_almost_eq(s.value, 0.8, 0.06)
	assert_eq(_page().scroll_vertical, 0)


func test_changing_a_choice_keeps_the_place_on_the_page() -> void:
	_page().scroll_vertical = 300
	await wait_process_frames(2)
	(_row(4) as Button).pressed.emit()
	await wait_process_frames(4)
	assert_eq(_page().scroll_vertical, 300)
	(_row(7) as Button).pressed.emit()
	await wait_process_frames(4)
	assert_eq(_page().scroll_vertical, 300)
	assert_eq((_row(7).get_meta("value") as Label).text, Strings.S_GRAPHICS_LEVELS[1])
