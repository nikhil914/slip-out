class_name SlipCalendar
extends RefCounted
## The month view of the daily trays. A missed day can be caught up until its month ends.
## A caught-up day fills the calendar but is not a day played: the streak, the day count and
## the looks they unlock stay as they are. A full month earns its trophy.
## Lives in the "daily" dictionary: "stars" (played on the day), "caught" and "months".


static func month_of(day: String) -> String:
	return day.substr(0, 7)


static func day_key(month: String, day: int) -> String:
	return "%s-%02d" % [month, day]


static func days_in(month: String) -> int:
	return SlipDaily.day_number(next_month(month) + "-01") - SlipDaily.day_number(month + "-01")


static func next_month(month: String) -> String:
	var y: int = int(month.substr(0, 4))
	var m: int = int(month.substr(5, 2))
	return "%04d-%02d" % ([y + 1, 1] if m == 12 else [y, m + 1])


static func previous_month(month: String) -> String:
	var y: int = int(month.substr(0, 4))
	var m: int = int(month.substr(5, 2))
	return "%04d-%02d" % ([y - 1, 12] if m == 1 else [y, m - 1])


## Best stars for a day, however it was cleared, or 0.
static func stars_on(daily: Dictionary, day: String) -> int:
	return maxi(int((daily.get("stars", {}) as Dictionary).get(day, 0)), int((daily.get("caught", {}) as Dictionary).get(day, 0)))


static func filled(daily: Dictionary, month: String) -> int:
	var n: int = 0
	for d: int in range(1, days_in(month) + 1):
		if stars_on(daily, day_key(month, d)) > 0:
			n += 1
	return n


## True when clearing this past day now would fill a gap in the current month.
static func can_catch_up(daily: Dictionary, day: String, today: String) -> bool:
	return month_of(day) == month_of(today) and SlipDaily.day_number(day) < SlipDaily.day_number(today) and stars_on(daily, day) == 0


static func catch_up(daily: Dictionary, day: String, stars: int) -> Dictionary:
	var out: Dictionary = daily.duplicate(true)
	var caught: Dictionary = out.get("caught", {})
	caught[day] = maxi(int(caught.get(day, 0)), stars)
	out["caught"] = caught
	return out


## Notes the month as complete once every day in it is cleared.
static func note_month(daily: Dictionary, month: String) -> Dictionary:
	if filled(daily, month) < days_in(month):
		return daily
	var out: Dictionary = daily.duplicate(true)
	var months: Dictionary = out.get("months", {})
	months[month] = true
	out["months"] = months
	return out


static func is_complete(daily: Dictionary, month: String) -> bool:
	return (daily.get("months", {}) as Dictionary).has(month)
