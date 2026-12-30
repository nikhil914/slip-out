class_name PageScroll
extends ScrollContainer
## Vertical page that scrolls from a drag started anywhere on it, rows and cards included.

## Finger travel in dp before a press turns into a scroll. Less than this is still a tap.
const SLOP: float = 8.0


func _init() -> void:
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll_deadzone = int(Tokens.dp(SLOP))


## Controls block the drag by default. Done on each press, since sheets fill up after they open.
func _input(event: InputEvent) -> void:
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb != null and mb.pressed:
		_let_through(self)


func _let_through(node: Node) -> void:
	for c: Node in node.get_children():
		var ctl: Control = c as Control
		if ctl != null and ctl.mouse_filter == Control.MOUSE_FILTER_STOP:
			ctl.mouse_filter = Control.MOUSE_FILTER_PASS
		_let_through(c)
