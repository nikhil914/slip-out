class_name SlipScore
extends RefCounted
## How hard a board is to read: the average share of the remaining pieces that can slide out
## over careful random play. Lower is harder. Used to pick levels, not while playing.

## With fewer pieces than this the board is nearly done and no longer says much.
const MIN_PIECES: int = 5
## Boards at or below this share are marked Hard on the map.
const HARD_SHARE: float = 0.36


static func free_share(level: SlipLevel, attempts_per_cell: int, runs: int = 12) -> float:
	var source: SlipBoard = SlipGenerator.generate(level, attempts_per_cell)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = level.seed
	var total: float = 0.0
	var steps: int = 0
	for run: int in runs:
		var board: SlipBoard = _copy(source)
		while board.state == SlipBoard.State.PLAYING and board.bars.size() >= MIN_PIECES:
			var free: Array[int] = []
			var round_ones: Array[int] = []
			for i: int in board.bars.size():
				if board.is_free(board.bars[i]):
					free.append(i)
				elif board.bars[i].spin:
					round_ones.append(i)
			total += float(free.size()) / board.bars.size()
			steps += 1
			var pick: Array[int] = free if not free.is_empty() else round_ones
			if pick.is_empty():
				break
			board.tap(pick[rng.randi_range(0, pick.size() - 1)])
	return total / maxi(steps, 1)


static func _copy(source: SlipBoard) -> SlipBoard:
	var out: SlipBoard = SlipBoard.new(source.w, source.h)
	for bar: SlipBar in source.bars:
		out.bars.append(SlipBar.new(bar.head, bar.dir, bar.length, bar.spin))
	out._rebuild()
	return out
