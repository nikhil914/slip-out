class_name SlipEndless
extends RefCounted
## One run of boards that grow slowly. Hearts carry over from board to board, one comes back
## every few boards, and the run ends when they are gone. The score is boards cleared.
## A board is known by its key, "E<seed>-<board>-<hearts at the start>", so it can be rebuilt.
## State: {"key": board to play or "", "actions": taps on it, "best": most boards
## cleared, "mark": the best when this run began}.

const UNLOCK: int = 6
const MAX_HEARTS: int = 3
const HEART_EVERY: int = 3
## Every fifth board is smaller than the ones around it.
const REST_EVERY: int = 5
const BOARDS_PER_SIZE: int = 2
const SIZES: Array[Vector2i] = [
	Vector2i(5, 6), Vector2i(6, 7), Vector2i(6, 8), Vector2i(7, 8), Vector2i(7, 9), Vector2i(8, 9),
	Vector2i(8, 10), Vector2i(8, 11), Vector2i(9, 11), Vector2i(9, 12), Vector2i(10, 12),
]


static func key(run_seed: int, board: int, hearts: int) -> String:
	return "E%d-%d-%d" % [run_seed, board, hearts]


## {"seed", "board" from 0, "hearts"}, or empty when the key is not an endless one.
static func parse(text: String) -> Dictionary:
	var p: PackedStringArray = text.trim_prefix("E").split("-")
	if not text.begins_with("E") or p.size() != 3:
		return {}
	for part: String in p:
		if not part.is_valid_int():
			return {}
	return {"seed": int(p[0]), "board": maxi(int(p[1]), 0), "hearts": clampi(int(p[2]), 1, MAX_HEARTS)}


static func is_rest(board: int) -> bool:
	return board % REST_EVERY == REST_EVERY - 1


static func level_for(text: String) -> SlipLevel:
	var k: Dictionary = parse(text)
	var board: int = int(k.get("board", 0))
	var step: int = mini(board / BOARDS_PER_SIZE, SIZES.size() - 1)
	if is_rest(board):
		step = maxi(step - 2, 0)
	var l: SlipLevel = SlipLevel.new()
	l.width = SIZES[step].x
	l.height = SIZES[step].y
	l.fill = minf(0.68 + 0.01 * board, 0.84)
	l.length_weights = PackedFloat32Array([1.0, 1.2, 0.6]) if board >= 2 else PackedFloat32Array([1.0, 1.0, 0.0])
	l.spins = 0 if board < 4 else board % 4
	l.hearts = int(k.get("hearts", MAX_HEARTS))
	l.hints = 1
	l.refunds = 0
	l.seed = absi(hash("endless-%d-%d" % [int(k.get("seed", 0)), board])) % 1000000007
	return l


static func normalised(d: Dictionary) -> Dictionary:
	var out: Dictionary = {"key": str(d.get("key", "")), "actions": [], "best": maxi(int(d.get("best", 0)), 0), "mark": maxi(int(d.get("mark", 0)), 0)}
	if parse(out["key"]).is_empty():
		out["key"] = ""
	elif d.get("actions", []) is Array:
		out["actions"] = (d["actions"] as Array).duplicate() if d.has("actions") else []
	return out


static func begin(d: Dictionary, run_seed: int) -> Dictionary:
	var out: Dictionary = normalised(d)
	out["key"] = key(run_seed, 0, MAX_HEARTS)
	out["mark"] = out["best"]
	out["actions"] = []
	return out


## Boards cleared so far in the run being played.
static func cleared(d: Dictionary) -> int:
	return int(parse(str(d.get("key", ""))).get("board", 0))


## After a cleared board: the next one, with the hearts left and maybe one back.
static func won(d: Dictionary, hearts_left: int) -> Dictionary:
	var out: Dictionary = normalised(d)
	var k: Dictionary = parse(out["key"])
	if k.is_empty():
		return out
	var done: int = int(k["board"]) + 1
	var hearts: int = hearts_left + (1 if gives_heart(done) else 0)
	out["key"] = key(int(k["seed"]), done, clampi(hearts, 1, MAX_HEARTS))
	out["actions"] = []
	out["best"] = maxi(int(out["best"]), done)
	return out


static func gives_heart(boards_cleared: int) -> bool:
	return boards_cleared > 0 and boards_cleared % HEART_EVERY == 0


## After the last heart: the run is over and only the best stays.
static func lost(d: Dictionary) -> Dictionary:
	var out: Dictionary = normalised(d)
	out["key"] = ""
	out["actions"] = []
	return out
