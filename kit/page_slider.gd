class_name PageSlider
extends HSlider
## Slider for a scrolling page: a sideways drag moves the knob, an up or down drag scrolls
## the page and leaves the value as it was.

var _from: Vector2 = Vector2.ZERO
var _before: float = 0.0
var _down: bool = false


func _gui_input(event: InputEvent) -> void:
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb != null and mb.button_index == MOUSE_BUTTON_LEFT:
		_down = mb.pressed
		_from = mb.position
		if mb.pressed:
			_before = value
		else:
			editable = true
		mouse_filter = Control.MOUSE_FILTER_PASS
		return
	var move: InputEventMouseMotion = event as InputEventMouseMotion
	if move != null and _down and editable:
		var d: Vector2 = (move.position - _from).abs()
		if d.x > Tokens.dp(PageScroll.SLOP) * 0.5 and d.x > d.y:
			# Keeps the rest of this drag away from the page.
			mouse_filter = Control.MOUSE_FILTER_STOP


func _notification(what: int) -> void:
	if what == NOTIFICATION_SCROLL_BEGIN and _down:
		value = _before
		editable = false
	elif what == NOTIFICATION_SCROLL_END:
		_down = false
		editable = true
