class_name SlipBest
extends RefCounted
## Personal best per level: fewest taps, and whether a clear had no bumps.


## True when this clear beats the saved best.
static func is_better(old: Dictionary, taps: int, clean: bool) -> bool:
	if old.is_empty():
		return true
	if taps < int(old.get("taps", 1 << 30)):
		return true
	return clean and not bool(old.get("clean", false))


static func merged(old: Dictionary, taps: int, clean: bool) -> Dictionary:
	if old.is_empty():
		return {"taps": taps, "clean": clean}
	return {"taps": mini(int(old.get("taps", taps)), taps), "clean": clean or bool(old.get("clean", false))}
