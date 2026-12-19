class_name SlipStreak
extends RefCounted
## Forgiving daily streak. A day counts once the daily tray is cleared.
## Up to two freezes are held; a missed day uses one by itself. One freeze comes back
## after every 7 days played. Without a freeze the streak starts again, but the best
## streak and total days played stay. A clock moved back never adds or removes days.
## State lives in the save's "daily" dictionary next to the per-date stars.

const MAX_FREEZES: int = 2
const REFILL_DAYS: int = 7


## Fills new keys on a 1.1 daily dictionary without touching the current streak.
static func migrate(d: Dictionary) -> Dictionary:
	var out: Dictionary = d.duplicate(true)
	var stars: Dictionary = out.get("stars", {})
	out["stars"] = stars
	out["last"] = str(out.get("last", ""))
	out["streak"] = int(out.get("streak", 0))
	out["best"] = maxi(int(out.get("best", 0)), int(out["streak"]))
	out["freezes"] = clampi(int(out.get("freezes", MAX_FREEZES)), 0, MAX_FREEZES)
	out["days"] = maxi(int(out.get("days", 0)), stars.size())
	out["refill"] = int(out.get("refill", 0))
	out["used"] = int(out.get("used", 0))
	return out


static func _gap(from_key: String, to_key: String) -> int:
	return SlipDaily.day_number(to_key) - SlipDaily.day_number(from_key)


## Records a cleared daily on today. "used" says how many freezes this clear spent.
static func record(d: Dictionary, today: String) -> Dictionary:
	var out: Dictionary = migrate(d)
	var last: String = out["last"]
	out["used"] = 0
	if last == today:
		return out
	if last != "" and _gap(last, today) < 0:
		# Clock moved back: keep everything as it is.
		return out
	if last == "":
		out["streak"] = 1
	else:
		var missed: int = _gap(last, today) - 1
		if missed <= 0:
			out["streak"] = int(out["streak"]) + 1
		elif int(out["freezes"]) >= missed:
			out["freezes"] = int(out["freezes"]) - missed
			out["used"] = missed
			out["streak"] = int(out["streak"]) + 1
		else:
			out["streak"] = 1
	out["last"] = today
	out["days"] = int(out["days"]) + 1
	out["refill"] = int(out["refill"]) + 1
	if int(out["refill"]) >= REFILL_DAYS:
		out["refill"] = 0
		out["freezes"] = mini(int(out["freezes"]) + 1, MAX_FREEZES)
	out["best"] = maxi(int(out["best"]), int(out["streak"]))
	return out


## Streak to show today. Missed days that freezes can cover keep it.
static func live(d: Dictionary, today: String) -> int:
	var m: Dictionary = migrate(d)
	var last: String = m["last"]
	if last == "":
		return 0
	var missed: int = _gap(last, today) - 1
	if missed <= 0:
		return int(m["streak"])
	return int(m["streak"]) if int(m["freezes"]) >= missed else 0


## Freezes today's clear would use, so the home screen can say so kindly.
static func pending_freezes(d: Dictionary, today: String) -> int:
	var m: Dictionary = migrate(d)
	if str(m["last"]) == "":
		return 0
	var missed: int = _gap(str(m["last"]), today) - 1
	return missed if missed > 0 and int(m["freezes"]) >= missed else 0
