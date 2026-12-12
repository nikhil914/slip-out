class_name SlipBoard
extends RefCounted
## Bars slide off the board the way they point when the path ahead is clear.

enum Tap { NONE, LEFT, BUMP, SPUN }
enum State { PLAYING, WON, LOST }

var w: int
var h: int
var bars: Array[SlipBar] = []
var hearts: int = 3
var hints: int = 0
var refunds: int = 0
var bumps: int = 0
var state: State = State.PLAYING
var _occ: Dictionary = {}


func _init(width: int, height: int) -> void:
	w = width
	h = height


func inside(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < w and c.y < h


func add(bar: SlipBar) -> void:
	bars.append(bar)
	_rebuild()


func bar_at(c: Vector2i) -> int:
	return int(_occ.get(c, -1))


func occupied(c: Vector2i) -> bool:
	return _occ.has(c)


func exit_path(bar: SlipBar, dir: int = -1) -> Array[Vector2i]:
	var d: Vector2i = SlipBar.DIRS[bar.dir if dir < 0 else dir]
	var out: Array[Vector2i] = []
	var c: Vector2i = bar.head + d
	while inside(c):
		out.append(c)
		c += d
	return out


func is_free(bar: SlipBar, dir: int = -1) -> bool:
	for c: Vector2i in exit_path(bar, dir):
		if _occ.has(c):
			return false
	return true


func tap(index: int) -> Tap:
	if state != State.PLAYING or index < 0 or index >= bars.size():
		return Tap.NONE
	var bar: SlipBar = bars[index]
	if is_free(bar):
		bars.remove_at(index)
		_rebuild()
		if bars.is_empty():
			state = State.WON
		return Tap.LEFT
	if bar.spin:
		bar.dir = (bar.dir + 1) % 4
		return Tap.SPUN
	hearts -= 1
	bumps += 1
	if hearts <= 0:
		state = State.LOST
	return Tap.BUMP


## Index of a bar that can leave now, preferring plain bars, or -1.
func free_bar() -> int:
	var spin_pick: int = -1
	for i: int in bars.size():
		if is_free(bars[i]):
			if not bars[i].spin:
				return i
			if spin_pick < 0:
				spin_pick = i
	return spin_pick


func use_hint() -> int:
	if hints <= 0 or state != State.PLAYING:
		return -1
	var i: int = free_bar()
	if i >= 0:
		hints -= 1
	return i


func use_refund() -> bool:
	if refunds <= 0 or bumps <= 0 or state != State.PLAYING:
		return false
	refunds -= 1
	bumps -= 1
	hearts += 1
	return true


func stars() -> int:
	return clampi(hearts, 1, 3) if state == State.WON else 0


func _rebuild() -> void:
	_occ.clear()
	for i: int in bars.size():
		for c: Vector2i in bars[i].cells():
			_occ[c] = i
