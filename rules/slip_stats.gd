class_name SlipStats
extends RefCounted
## Local play counters for the stats sheet, trophies and looks. Nothing leaves the phone.

const KEYS: Array[String] = ["slid", "bumps", "spins", "wins", "clean", "nohint", "best_combo", "big_clean", "flow", "best_flow"]


static func fresh() -> Dictionary:
	var d: Dictionary = {"dirs": [0, 0, 0, 0]}
	for k: String in KEYS:
		d[k] = 0
	return d


static func normalised(d: Dictionary) -> Dictionary:
	var out: Dictionary = fresh()
	for k: String in KEYS:
		out[k] = int(d.get(k, 0))
	# Before 1.4 only the best run inside one board was kept.
	out["best_flow"] = maxi(int(out["best_flow"]), int(out["best_combo"]))
	var dirs: Variant = d.get("dirs", [])
	if dirs is Array and (dirs as Array).size() == 4:
		out["dirs"] = [int(dirs[0]), int(dirs[1]), int(dirs[2]), int(dirs[3])]
	return out


static func add(d: Dictionary, key: String, amount: int = 1) -> Dictionary:
	var out: Dictionary = normalised(d)
	out[key] = int(out[key]) + amount
	return out


static func slide(d: Dictionary, dir: int) -> Dictionary:
	var out: Dictionary = add(d, "slid")
	var dirs: Array = out["dirs"]
	dirs[clampi(dir, 0, 3)] = int(dirs[clampi(dir, 0, 3)]) + 1
	return out


static func combo(d: Dictionary, run: int) -> Dictionary:
	var out: Dictionary = normalised(d)
	out["best_combo"] = maxi(int(out["best_combo"]), run)
	return out


## The no-bump run goes on from board to board until a bump ends it.
static func flow(d: Dictionary, bumped: bool) -> Dictionary:
	var out: Dictionary = normalised(d)
	out["flow"] = 0 if bumped else int(out["flow"]) + 1
	out["best_flow"] = maxi(int(out["best_flow"]), int(out["flow"]))
	return out


## A cleared board: bumps and hints used, and how many cells the board had.
static func win(d: Dictionary, bumps: int, hints: int, cells: int) -> Dictionary:
	var out: Dictionary = add(d, "wins")
	if bumps == 0:
		out["clean"] = int(out["clean"]) + 1
		if cells >= 120:
			out["big_clean"] = int(out["big_clean"]) + 1
	if hints == 0:
		out["nohint"] = int(out["nohint"]) + 1
	return out


## Direction slid most often, or -1 before any slide.
static func favourite(d: Dictionary) -> int:
	var dirs: Array = normalised(d)["dirs"]
	var best: int = -1
	var most: int = 0
	for i: int in 4:
		if int(dirs[i]) > most:
			most = int(dirs[i])
			best = i
	return best
