class_name SlipGenerator
extends RefCounted
## Builds solvable boards: each bar is placed only where its way out is already clear,
## so removing bars in reverse order of placement always works.

const SPIN_CHANCE: float = 0.25
const LONG_WAY_CHANCE: float = 0.75


static func generate(level: SlipLevel, attempts_per_cell: int) -> SlipBoard:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = level.seed
	var board: SlipBoard = SlipBoard.new(level.width, level.height)
	board.hearts = level.hearts
	board.hints = level.hints
	board.refunds = level.refunds
	var cells: int = level.width * level.height
	var target: int = int(cells * level.fill)
	var filled: int = 0
	var spins_left: int = level.spins
	for attempt: int in cells * attempts_per_cell:
		if filled >= target:
			break
		var head: Vector2i = Vector2i(rng.randi_range(0, level.width - 1), rng.randi_range(0, level.height - 1))
		if board.occupied(head):
			continue
		if spins_left > 0 and rng.randf() < SPIN_CHANCE:
			var bar: SlipBar = _try_spin(board, head, rng)
			if bar != null:
				board.add(bar)
				spins_left -= 1
				filled += 1
			continue
		var length: int = _pick_length(level.length_weights, rng)
		var bar: SlipBar = _pick_bar(board, head, length, rng)
		if bar != null:
			board.add(bar)
			filled += length
	return board


## Prefers the direction with the longest way out, so bars point across the board and interlock.
static func _pick_bar(board: SlipBoard, head: Vector2i, length: int, rng: RandomNumberGenerator) -> SlipBar:
	var best: SlipBar = null
	var best_len: int = -1
	var valid: Array[SlipBar] = []
	for d: int in 4:
		var bar: SlipBar = SlipBar.new(head, d, length)
		if not _fits(board, bar) or not board.is_free(bar):
			continue
		valid.append(bar)
		var n: int = board.exit_path(bar).size()
		if n > best_len or (n == best_len and rng.randf() < 0.5):
			best = bar
			best_len = n
	if valid.is_empty():
		return null
	if rng.randf() < LONG_WAY_CHANCE:
		return best
	return valid[rng.randi_range(0, valid.size() - 1)]


static func _try_spin(board: SlipBoard, head: Vector2i, rng: RandomNumberGenerator) -> SlipBar:
	var bar: SlipBar = SlipBar.new(head, 0, 1, true)
	var open: Array[int] = []
	var shut: Array[int] = []
	for d: int in 4:
		if board.is_free(bar, d):
			open.append(d)
		else:
			shut.append(d)
	if open.is_empty():
		return null
	bar.dir = shut[rng.randi_range(0, shut.size() - 1)] if not shut.is_empty() else open[0]
	return bar


static func _fits(board: SlipBoard, bar: SlipBar) -> bool:
	for c: Vector2i in bar.cells():
		if not board.inside(c) or board.occupied(c):
			return false
	return true


static func _pick_length(weights: PackedFloat32Array, rng: RandomNumberGenerator) -> int:
	var total: float = 0.0
	for x: float in weights:
		total += x
	var r: float = rng.randf() * total
	for i: int in weights.size():
		r -= weights[i]
		if r <= 0.0:
			return i + 1
	return 1
