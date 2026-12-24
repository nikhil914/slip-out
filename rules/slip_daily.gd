class_name SlipDaily
extends RefCounted
## One board per local date from the level generator, and the daily streak.

const SIZES: Array[Vector2i] = [Vector2i(6, 7), Vector2i(6, 8), Vector2i(7, 8), Vector2i(7, 9), Vector2i(8, 9), Vector2i(8, 10)]
const WEEKEND_SIZES: Array[Vector2i] = [Vector2i(9, 11), Vector2i(9, 12), Vector2i(10, 12)]


static func key_for(date: Dictionary) -> String:
	return "%04d-%02d-%02d" % [int(date["year"]), int(date["month"]), int(date["day"])]


static func today_key() -> String:
	return key_for(Time.get_date_dict_from_system())


static func seed_for(key: String) -> int:
	return int(key.replace("-", ""))


static func level_for(key: String) -> SlipLevel:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_for(key)
	var l: SlipLevel = SlipLevel.new()
	var weekend: bool = is_weekend(key)
	var sizes: Array[Vector2i] = WEEKEND_SIZES if weekend else SIZES
	var size: Vector2i = sizes[rng.randi_range(0, sizes.size() - 1)]
	l.width = size.x
	l.height = size.y
	l.fill = 0.74 + 0.02 * rng.randi_range(0, 4)
	l.length_weights = PackedFloat32Array([1.0, 1.2, 0.6])
	l.spins = rng.randi_range(2, 4) if weekend else rng.randi_range(0, 2)
	l.hearts = 3
	l.hints = 3 if weekend else 2
	l.refunds = 1
	l.seed = seed_for(key)
	return l


## Saturdays and Sundays get a bigger tray.
static func is_weekend(key: String) -> bool:
	return weekday(key) >= 5


## 0 for Monday to 6 for Sunday. Day 0, 1970-01-01, was a Thursday.
static func weekday(key: String) -> int:
	return posmod(day_number(key) + 3, 7)


## Days since 1970 for a "yyyy-mm-dd" key, or -1 if it does not parse.
static func day_number(key: String) -> int:
	var p: PackedStringArray = key.split("-")
	if p.size() != 3:
		return -1
	var unix: int = Time.get_unix_time_from_datetime_dict({"year": int(p[0]), "month": int(p[1]), "day": int(p[2]), "hour": 12})
	return int(floor(unix / 86400.0))


## Streak after clearing the daily on today_key.
static func next_streak(last_key: String, streak: int, today: String) -> int:
	if last_key == today:
		return streak
	if last_key != "" and day_number(today) - day_number(last_key) == 1:
		return streak + 1
	return 1


## Streak to show today: kept while the last clear was today or yesterday.
static func live_streak(last_key: String, streak: int, today: String) -> int:
	if last_key == "":
		return 0
	var gap: int = day_number(today) - day_number(last_key)
	return streak if gap == 0 or gap == 1 else 0
