class_name SlipLooks
extends RefCounted
## Board looks earned by play: wood for the pieces and frame, felt, and frame trim.
## Every look has a stated condition; nothing is random and nothing is bought.
## Looks change colour and finish only; piece colours per direction stay the same.

const KINDS: Array[String] = ["wood", "felt", "frame"]
## id, kind, need ("" free, "stars", "world", "goals", "days"), value.
const ITEMS: Array[Dictionary] = [
	{"id": "maple", "kind": "wood", "need": "", "value": 0},
	{"id": "walnut", "kind": "wood", "need": "stars", "value": 30},
	{"id": "cherry", "kind": "wood", "need": "world", "value": 2},
	{"id": "painted", "kind": "wood", "need": "goals", "value": 5},
	{"id": "world", "kind": "felt", "need": "", "value": 0},
	{"id": "charcoal", "kind": "felt", "need": "days", "value": 7},
	{"id": "plain", "kind": "frame", "need": "", "value": 0},
	{"id": "brass", "kind": "frame", "need": "stars", "value": 60},
]


static func item(id: String) -> Dictionary:
	for it: Dictionary in ITEMS:
		if it["id"] == id:
			return it
	return {}


static func default_for(kind: String) -> String:
	for it: Dictionary in ITEMS:
		if it["kind"] == kind and it["need"] == "":
			return it["id"]
	return ""


## progress: {"stars": int, "worlds": Array of cleared world indexes, "goal_sets": int, "days": int}.
static func is_unlocked(id: String, progress: Dictionary) -> bool:
	var it: Dictionary = item(id)
	if it.is_empty():
		return false
	var v: int = int(it["value"])
	match str(it["need"]):
		"":
			return true
		"stars":
			return int(progress.get("stars", 0)) >= v
		"world":
			return (progress.get("worlds", []) as Array).has(v)
		"goals":
			return int(progress.get("goal_sets", 0)) >= v
		"days":
			return int(progress.get("days", 0)) >= v
	return false


## How far along the condition is, 0..1.
static func progress_of(id: String, progress: Dictionary) -> float:
	var it: Dictionary = item(id)
	if it.is_empty():
		return 0.0
	var v: float = maxf(float(it["value"]), 1.0)
	match str(it["need"]):
		"":
			return 1.0
		"stars":
			return clampf(float(progress.get("stars", 0)) / v, 0.0, 1.0)
		"world":
			return 1.0 if is_unlocked(id, progress) else 0.0
		"goals":
			return clampf(float(progress.get("goal_sets", 0)) / v, 0.0, 1.0)
		"days":
			return clampf(float(progress.get("days", 0)) / v, 0.0, 1.0)
	return 0.0


## The look in use per kind: the saved choice if it is unlocked, else the free one.
static func equipped(saved: Dictionary, progress: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for kind: String in KINDS:
		var id: String = str(saved.get(kind, ""))
		var it: Dictionary = item(id)
		out[kind] = id if not it.is_empty() and it["kind"] == kind and is_unlocked(id, progress) else default_for(kind)
	return out


## Looks unlocked now that were not unlocked before.
static func newly_unlocked(before: Dictionary, after: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for it: Dictionary in ITEMS:
		var id: String = it["id"]
		if is_unlocked(id, after) and not is_unlocked(id, before):
			out.append(id)
	return out
