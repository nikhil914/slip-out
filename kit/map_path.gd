class_name MapPath
extends Container
## Lays its children out on a zig-zag path, one per row, and draws the dotted path behind them.

const LANES: Array[float] = [0.5, 0.78, 0.5, 0.22]

var row_height: float = 220.0
var dot_colour: Color = Color.WHITE


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		var kids: Array[Control] = _kids()
		for i: int in kids.size():
			var c: Control = kids[i]
			var s: Vector2 = c.get_combined_minimum_size()
			fit_child_in_rect(c, Rect2(_centre(i) - s * 0.5, s))
		queue_redraw()


func _get_minimum_size() -> Vector2:
	return Vector2(0, row_height * _kids().size())


func _centre(i: int) -> Vector2:
	return Vector2(size.x * LANES[i % LANES.size()], row_height * (i + 0.5))


func _kids() -> Array[Control]:
	var out: Array[Control] = []
	for n: Node in get_children():
		if n is Control and (n as Control).visible:
			out.append(n)
	return out


func _draw() -> void:
	var n: int = _kids().size()
	for i: int in n - 1:
		var a: Vector2 = _centre(i)
		var b: Vector2 = _centre(i + 1)
		var steps: int = int(a.distance_to(b) / Tokens.dp(9))
		for k: int in range(1, steps):
			var p: Vector2 = a.lerp(b, float(k) / steps)
			draw_circle(p, Tokens.dp(2.4), dot_colour)
