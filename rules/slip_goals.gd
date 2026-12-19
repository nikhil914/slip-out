class_name SlipGoals
extends RefCounted
## Three small daily goals picked from the date, one free swap a day.
## Finishing all three gives one goal point toward looks. Unfinished goals simply
## end at midnight; nothing is lost. Each goal takes a few minutes of normal play.

const COUNT: int = 3
## id, stat it counts, target. "max" goals keep the best single run instead of a sum.
const POOL: Array[Dictionary] = [
	{"id": "levels3", "stat": "level", "target": 3},
	{"id": "clean1", "stat": "clean", "target": 1},
	{"id": "slide40", "stat": "slide", "target": 40},
	{"id": "perfect2", "stat": "perfect", "target": 2},
	{"id": "daily1", "stat": "daily", "target": 1},
	{"id": "nohint2", "stat": "nohint", "target": 2},
	{"id": "combo8", "stat": "combo", "target": 8, "max": true},
	{"id": "spin5", "stat": "spin", "target": 5, "needs_spins": true},
]


static func goal(id: String) -> Dictionary:
	for g: Dictionary in POOL:
		if g["id"] == id:
			return g
	return {}


static func seed_for(key: String) -> int:
	return absi(hash("slip-out-goals-" + key)) % 1000000007


static func _pool(allow_spins: bool) -> Array[String]:
	var out: Array[String] = []
	for g: Dictionary in POOL:
		if bool(g.get("needs_spins", false)) and not allow_spins:
			continue
		out.append(g["id"])
	return out


## Today's goals: the saved state if it is for today, else a fresh pick.
static func for_day(state: Dictionary, key: String, allow_spins: bool) -> Dictionary:
	if str(state.get("key", "")) == key and (state.get("ids", []) as Array).size() == COUNT:
		return state
	var pool: Array[String] = _pool(allow_spins)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_for(key)
	var ids: Array = []
	while ids.size() < COUNT and not pool.is_empty():
		var pick: String = pool[rng.randi_range(0, pool.size() - 1)]
		pool.erase(pick)
		ids.append(pick)
	return {"key": key, "ids": ids, "progress": {}, "swapped": false, "done": false, "spins": allow_spins}


static func value(state: Dictionary, id: String) -> int:
	return int((state.get("progress", {}) as Dictionary).get(id, 0))


static func is_complete(state: Dictionary, id: String) -> bool:
	var g: Dictionary = goal(id)
	return not g.is_empty() and value(state, id) >= int(g["target"])


static func all_complete(state: Dictionary) -> bool:
	var ids: Array = state.get("ids", [])
	if ids.is_empty():
		return false
	for id: Variant in ids:
		if not is_complete(state, str(id)):
			return false
	return true


static func can_swap(state: Dictionary, index: int) -> bool:
	var ids: Array = state.get("ids", [])
	return not bool(state.get("swapped", false)) and index >= 0 and index < ids.size() and not is_complete(state, str(ids[index]))


## Replaces one unfinished goal with another from the pool, once a day.
static func swap(state: Dictionary, index: int) -> Dictionary:
	if not can_swap(state, index):
		return state
	var out: Dictionary = state.duplicate(true)
	var ids: Array = out["ids"]
	var pool: Array[String] = _pool(bool(out.get("spins", false)))
	for id: Variant in ids:
		pool.erase(str(id))
	if pool.is_empty():
		return state
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_for(str(out["key"]) + "-swap")
	ids[index] = pool[rng.randi_range(0, pool.size() - 1)]
	out["swapped"] = true
	return out


## Adds play to today's goals. Returns {"state", "completed": ids finished now, "all": true once all three are done}.
static func record(state: Dictionary, stat: String, amount: int) -> Dictionary:
	var out: Dictionary = state.duplicate(true)
	var progress: Dictionary = out.get("progress", {})
	var completed: Array[String] = []
	for id: Variant in out.get("ids", []):
		var g: Dictionary = goal(str(id))
		if g.is_empty() or g["stat"] != stat:
			continue
		var was: bool = is_complete(out, str(id))
		var cur: int = int(progress.get(id, 0))
		progress[id] = maxi(cur, amount) if bool(g.get("max", false)) else cur + amount
		out["progress"] = progress
		if not was and is_complete(out, str(id)):
			completed.append(str(id))
	out["progress"] = progress
	var all: bool = false
	if not bool(out.get("done", false)) and all_complete(out):
		out["done"] = true
		all = true
	return {"state": out, "completed": completed, "all": all}
