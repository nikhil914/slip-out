class_name SlipAchievements
extends RefCounted
## Local trophies, most in tiers, a few for skill. None for logging in or time spent.

const LIST: Array[Dictionary] = [
	{"id": "slide100", "stat": "slid", "target": 100},
	{"id": "slide1000", "stat": "slid", "target": 1000},
	{"id": "slide5000", "stat": "slid", "target": 5000},
	{"id": "levels10", "stat": "cleared", "target": 10},
	{"id": "levels30", "stat": "cleared", "target": 30},
	{"id": "perfect10", "stat": "perfect", "target": 10},
	{"id": "perfect30", "stat": "perfect", "target": 30},
	{"id": "clean5", "stat": "clean", "target": 5},
	{"id": "clean25", "stat": "clean", "target": 25},
	{"id": "spin50", "stat": "spins", "target": 50},
	{"id": "daily7", "stat": "days", "target": 7},
	{"id": "daily30", "stat": "days", "target": 30},
	{"id": "streak7", "stat": "best_streak", "target": 7},
	{"id": "worlds", "stat": "worlds", "target": 5},
	{"id": "big_clean", "stat": "big_clean", "target": 1},
	{"id": "levels75", "stat": "cleared", "target": 75},
	{"id": "levels150", "stat": "cleared", "target": 150},
	{"id": "flow200", "stat": "best_flow", "target": 200},
	{"id": "endless10", "stat": "endless", "target": 10},
	{"id": "endless25", "stat": "endless", "target": 25},
	{"id": "month1", "stat": "months", "target": 1},
	{"id": "month3", "stat": "months", "target": 3},
]


## Values the trophies read, from the stats, the star list, the daily record and the best endless run.
static func values(stats: Dictionary, stars: PackedInt32Array, daily: Dictionary, endless_best: int = 0) -> Dictionary:
	var s: Dictionary = SlipStats.normalised(stats)
	var cleared: int = 0
	var perfect: int = 0
	for v: int in stars:
		if v > 0:
			cleared += 1
		if v >= 3:
			perfect += 1
	var worlds: int = 0
	for w: int in SlipWorlds.count(stars.size()):
		if SlipProgress.world_cleared(w, stars):
			worlds += 1
	var dm: Dictionary = SlipStreak.migrate(daily)
	return {
		"slid": int(s["slid"]),
		"cleared": cleared,
		"perfect": perfect,
		"clean": int(s["clean"]),
		"spins": int(s["spins"]),
		"days": int(dm["days"]),
		"best_streak": int(dm["best"]),
		"worlds": worlds,
		"big_clean": int(s["big_clean"]),
		"best_flow": int(s["best_flow"]),
		"endless": endless_best,
		"months": (dm.get("months", {}) as Dictionary).size(),
	}


static func is_done(a: Dictionary, vals: Dictionary) -> bool:
	return int(vals.get(a["stat"], 0)) >= int(a["target"])


static func done_ids(vals: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for a: Dictionary in LIST:
		if is_done(a, vals):
			out.append(a["id"])
	return out


static func newly_done(before: Dictionary, after: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for a: Dictionary in LIST:
		if is_done(a, after) and not is_done(a, before):
			out.append(a["id"])
	return out
