class_name StarRow
extends Control
## Row of drawn stars, so no font needs star glyphs. reveal() pops them in one by one.

signal star_shown(index: int)

var filled: int = 0:
	set(v):
		filled = v
		_shown = v
		queue_redraw()
var total: int = 3
var star_size: float = 56.0
var _shown: int = 0
var _pop: Array[float] = [1.0, 1.0, 1.0]
var _round: int = 0


func reveal(n: int, step: float) -> void:
	filled = n
	_shown = 0
	_pop = [0.0, 0.0, 0.0]
	_round += 1
	for i: int in n:
		var timer: SceneTreeTimer = get_tree().create_timer(0.2 + step * i)
		timer.timeout.connect(_show_star.bind(i, _round))
	queue_redraw()


## Shows every star at once; the timers still pending from reveal() then do nothing.
func skip() -> bool:
	if _shown >= filled:
		return false
	_round += 1
	_shown = filled
	for i: int in _pop.size():
		_pop[i] = 1.0
	star_shown.emit(filled - 1)
	queue_redraw()
	return true


func is_revealing() -> bool:
	return _shown < filled


func _show_star(i: int, round_id: int) -> void:
	if round_id != _round:
		return
	_shown = i + 1
	star_shown.emit(i)
	if Tokens.reduce_motion:
		_pop[i] = 1.0
		queue_redraw()
		return
	var tw: Tween = create_tween()
	tw.tween_method(func(v: float) -> void:
		_pop[i] = v
		queue_redraw(), 0.0, 1.0, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _draw() -> void:
	var step: float = size.x / float(total)
	for i: int in total:
		var c: Vector2 = Vector2(step * (i + 0.5), size.y * 0.5)
		var on: bool = i < _shown
		var r: float = star_size * 0.5 * (_pop[i] if on and i < _pop.size() else 1.0)
		var col: Color = Tokens.c("gold") if on else Tokens.c("surface_alt")
		var pts: PackedVector2Array = star_points(c, r)
		draw_colored_polygon(pts, col)
		var ring: PackedVector2Array = pts.duplicate()
		ring.append(pts[0])
		draw_polyline(ring, Tokens.c("gold_ink") if on else Tokens.c("outline"), maxf(star_size * 0.05, 2.0), true)


static func star_points(center: Vector2, r: float) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	for k: int in 10:
		var rr: float = r if k % 2 == 0 else r * 0.45
		var a: float = -PI / 2.0 + k * PI / 5.0
		pts.append(center + Vector2(cos(a), sin(a)) * rr)
	return pts
