class_name Engage
extends RefCounted
## Daily play on top of the save: streak with freezes, month calendar, daily goals, looks,
## stats, trophies, the no-bump run, the endless run and the help after losses.
## Save keys (all with defaults, so 1.1 saves load unchanged): "daily" (extended),
## "goals", "goal_sets", "stats", "endless", "fails", "relief", "look", "last_open".

const SPIN_LEVEL: int = 12
const RELIEF_AFTER: int = 3
const EXTRA_HEART_AFTER: int = 2

static var level_count: int = 150
## Goals finished during play since the last results sheet.
static var session_goals: Array[String] = []
static var session_all: bool = false


static func today() -> String:
	return SlipDaily.today_key()


static func stars() -> PackedInt32Array:
	return Save.star_list(level_count)


static func daily() -> Dictionary:
	return SlipStreak.migrate(Save.get_value("daily", {}))


static func stats() -> Dictionary:
	return SlipStats.normalised(Save.get_value("stats", {}))


static func cleared_worlds(list: PackedInt32Array) -> Array:
	var out: Array = []
	for w: int in SlipWorlds.count(list.size()):
		if SlipProgress.world_cleared(w, list):
			out.append(w)
	return out


static func looks_progress() -> Dictionary:
	var list: PackedInt32Array = stars()
	var total: int = 0
	for v: int in list:
		total += v
	return {"stars": total, "worlds": cleared_worlds(list), "goal_sets": int(Save.get_value("goal_sets", 0)), "days": int(daily()["days"])}


static func apply_look() -> void:
	LookPalette.look = SlipLooks.equipped(Save.get_value("look", {}), looks_progress())


static func equip(id: String) -> void:
	var it: Dictionary = SlipLooks.item(id)
	if it.is_empty() or not SlipLooks.is_unlocked(id, looks_progress()):
		return
	var look: Dictionary = (Save.get_value("look", {}) as Dictionary).duplicate()
	look[it["kind"]] = id
	Save.set_value("look", look)
	apply_look()


## Extras (daily, goals, looks) open after the first win.
static func extras_open() -> bool:
	return Save.total_stars() > 0 or int(daily()["days"]) > 0


static func goals() -> Dictionary:
	var list: PackedInt32Array = stars()
	var spins: bool = list.size() > SPIN_LEVEL and list[SPIN_LEVEL] > 0
	var g: Dictionary = SlipGoals.for_day(Save.get_value("goals", {}), today(), spins)
	if g != Save.get_value("goals", {}):
		Save.put("goals", g)
	return g


static func swap_goal(index: int) -> void:
	Save.set_value("goals", SlipGoals.swap(goals(), index))


static func _goal(stat: String, amount: int) -> void:
	var r: Dictionary = SlipGoals.record(goals(), stat, amount)
	Save.put("goals", r["state"])
	for id: String in r["completed"]:
		session_goals.append(id)
	if bool(r["all"]):
		session_all = true
		Save.put("goal_sets", int(Save.get_value("goal_sets", 0)) + 1)


## Play events from the board, written with the next save.
static func note(kind: String, value: int) -> void:
	var s: Dictionary = stats()
	match kind:
		"slide":
			s = SlipStats.slide(s, value)
			_goal("slide", 1)
		"combo":
			s = SlipStats.combo(s, value)
			_goal("combo", value)
		"spin":
			s = SlipStats.add(s, "spins")
			_goal("spin", 1)
		"bump":
			s = SlipStats.add(s, "bumps")
	if kind == "slide" or kind == "bump":
		s = SlipStats.flow(s, kind == "bump")
	Save.put("stats", s)


## Values when a board starts, so the sheet can say what is new.
static func snapshot() -> Dictionary:
	return {"trophies": SlipAchievements.values(stats(), stars(), daily(), int(endless()["best"])), "looks": looks_progress(), "best_flow": int(stats()["best_flow"])}


## Records a finished board. key is "L4", "D2026-12-19", "C2026-12-18", "P2026-12-18" or "E123-4-3".
static func finish(key: String, won: bool, star_count: int, info: Dictionary, before: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	var bumps: int = int(info.get("bumps", 0))
	var hints: int = int(info.get("hints", 0))
	if key.begins_with("L"):
		var fails: Dictionary = (Save.get_value("fails", {}) as Dictionary).duplicate()
		fails[key] = 0 if won else int(fails.get(key, 0)) + 1
		Save.put("fails", fails)
	if won:
		Save.put("stats", SlipStats.win(stats(), bumps, hints, int(info.get("cells", 0))))
		if key.begins_with("L"):
			_goal("level", 1)
		if bumps == 0:
			_goal("clean", 1)
		if star_count >= 3 and not key.begins_with("E"):
			_goal("perfect", 1)
		if hints == 0:
			_goal("nohint", 1)
		if key.begins_with("D"):
			_goal("daily", 1)
	var st: Dictionary = stats()
	out["flow"] = int(st["flow"])
	out["best_flow"] = int(st["best_flow"])
	out["new_flow"] = int(st["best_flow"]) > int(before.get("best_flow", 0)) and int(before.get("best_flow", 0)) > 0
	out["goals"] = session_goals.duplicate()
	out["goals_all"] = session_all
	session_goals.clear()
	session_all = false
	var after: Dictionary = snapshot()
	out["trophies"] = SlipAchievements.newly_done(before.get("trophies", {}), after["trophies"])
	out["looks"] = SlipLooks.newly_unlocked(before.get("looks", {}), after["looks"])
	return out


## Records today's daily. Returns the daily state after, with "used" freezes.
static func finish_daily(day: String, star_count: int) -> Dictionary:
	var d: Dictionary = SlipStreak.record(daily(), day)
	var done: Dictionary = d.get("stars", {})
	done[day] = maxi(int(done.get(day, 0)), star_count)
	d["stars"] = _trim(done, day)
	d = SlipCalendar.note_month(d, SlipCalendar.month_of(day))
	Save.put("daily", d)
	return d


## Records a missed day of this month cleared later. The streak and day count do not change.
static func finish_catch_up(day: String, star_count: int) -> Dictionary:
	var d: Dictionary = SlipCalendar.catch_up(daily(), day, star_count)
	d["caught"] = _trim(d["caught"], today())
	d = SlipCalendar.note_month(d, SlipCalendar.month_of(day))
	Save.put("daily", d)
	return d


## Keeps 70 days of daily results, enough for this month and the last one.
static func _trim(done: Dictionary, day: String) -> Dictionary:
	var keep: Dictionary = {}
	var now: int = SlipDaily.day_number(day)
	for k: Variant in done:
		if now - SlipDaily.day_number(str(k)) < 70:
			keep[k] = done[k]
	return keep


## True once when a level has been lost three times in a row and has a hint.
static func take_hint_offer(key: String) -> bool:
	if not key.begins_with("L"):
		return false
	var fails: Dictionary = Save.get_value("fails", {})
	var relief: Dictionary = (Save.get_value("relief", {}) as Dictionary).duplicate()
	if int(fails.get(key, 0)) < RELIEF_AFTER or bool(relief.get(key, false)):
		return false
	relief[key] = true
	Save.put("relief", relief)
	return true


## Days since the app was last opened, then today is stored.
static func days_away() -> int:
	var last: String = str(Save.get_value("last_open", ""))
	var now: String = today()
	Save.put("last_open", now)
	if last == "":
		return 0
	return maxi(SlipDaily.day_number(now) - SlipDaily.day_number(last), 0)


## One heart more on a level lost twice in a row. Holds until the level is cleared.
static func extra_heart(key: String) -> bool:
	return key.begins_with("L") and int((Save.get_value("fails", {}) as Dictionary).get(key, 0)) >= EXTRA_HEART_AFTER


static func endless() -> Dictionary:
	return SlipEndless.normalised(Save.get_value("endless", {}))


## Endless opens after as many cleared levels as the first world has.
static func endless_open() -> bool:
	var n: int = 0
	for v: int in stars():
		n += 1 if v > 0 else 0
	return n >= SlipEndless.UNLOCK


static func look_need(id: String) -> String:
	var it: Dictionary = SlipLooks.item(id)
	var p: Dictionary = looks_progress()
	var v: int = int(it.get("value", 0))
	match str(it.get("need", "")):
		"stars":
			return Strings.LOOK_NEED_STARS % [v, mini(int(p["stars"]), v), v]
		"world":
			return Strings.LOOK_NEED_WORLD % Strings.WORLDS[v % Strings.WORLDS.size()]
		"goals":
			return Strings.LOOK_NEED_GOALS % [v, mini(int(p["goal_sets"]), v), v]
		"days":
			return Strings.LOOK_NEED_DAYS % [v, mini(int(p["days"]), v), v]
	return Strings.LOOK_FREE
