class_name SlipRun
extends RefCounted
## A level in progress as the list of actions taken, so it can be saved and
## rebuilt from the level seed after the app is closed.

const HINT: int = -1
const HEAL: int = -2
## Raised when a board recipe changes, so a run saved on the old board is not replayed on the new one.
const RECIPE: int = 2

var key: String = ""
var actions: Array[int] = []


func _init(run_key: String = "") -> void:
	key = run_key


func record_tap(index: int) -> void:
	actions.append(index)


func record_hint() -> void:
	actions.append(HINT)


func record_heal() -> void:
	actions.append(HEAL)


## Applies the actions to a fresh board. Stops early if an action no longer fits.
static func replay(board: SlipBoard, list: Array[int]) -> SlipBoard:
	for a: int in list:
		if board.state != SlipBoard.State.PLAYING:
			break
		if a == HINT:
			board.use_hint()
		elif a == HEAL:
			board.use_refund()
		elif a >= 0 and a < board.bars.size():
			board.tap(a)
	return board


func to_dict() -> Dictionary:
	return {"key": key, "actions": actions.duplicate(), "recipe": RECIPE}


## False for a weekend daily begun before 1.4, when its board was built smaller.
static func fits(d: Dictionary) -> bool:
	var run_key: String = str(d.get("key", ""))
	return int(d.get("recipe", 1)) >= 2 or not run_key.begins_with("D") or not SlipDaily.is_weekend(run_key.substr(1))


static func from_dict(d: Dictionary) -> SlipRun:
	var run: SlipRun = SlipRun.new(str(d.get("key", "")))
	var raw: Variant = d.get("actions", [])
	if raw is Array:
		for v: Variant in raw:
			if v is int or v is float:
				run.actions.append(int(v))
	return run
