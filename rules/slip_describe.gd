class_name SlipDescribe
extends RefCounted
## Read-only questions about a board for the view, hints and screen readers.


## Index of the first piece in the path of piece i, or -1 when the path is clear.
static func blocker(board: SlipBoard, i: int) -> int:
	for c: Vector2i in board.exit_path(board.bars[i]):
		if board.occupied(c):
			return board.bar_at(c)
	return -1


## Cell where the path of piece i is blocked, or (-1, -1).
static func block_cell(board: SlipBoard, i: int) -> Vector2i:
	for c: Vector2i in board.exit_path(board.bars[i]):
		if board.occupied(c):
			return c
	return Vector2i(-1, -1)


static func describe(board: SlipBoard, i: int) -> String:
	var bar: SlipBar = board.bars[i]
	var path: String = Strings.PATH_CLEAR if board.is_free(bar) else Strings.PATH_BLOCKED
	if bar.spin:
		return Strings.SPIN_PIECE % [Strings.DIR_NAMES[bar.dir], bar.head.y + 1, bar.head.x + 1, path]
	return Strings.PIECE % [Strings.DIR_PIECES[bar.dir], bar.length, bar.head.y + 1, bar.head.x + 1, path]


## Piece nearest to a point in cell units, if the point is within reach cells
## of one of its cells, or -1.
static func nearest(board: SlipBoard, at: Vector2, reach: float) -> int:
	var direct: int = board.bar_at(Vector2i(at.floor()))
	if direct >= 0:
		return direct
	var best: int = -1
	var best_d: float = reach
	for i: int in board.bars.size():
		for c: Vector2i in board.bars[i].cells():
			var near: Vector2 = Vector2(clampf(at.x, c.x, c.x + 1.0), clampf(at.y, c.y, c.y + 1.0))
			var d: float = near.distance_to(at)
			if d <= best_d:
				best_d = d
				best = i
	return best
