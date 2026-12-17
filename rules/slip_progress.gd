class_name SlipProgress
extends RefCounted
## Which levels are open. Level 1 first; after that the first WINDOW uncleared
## levels are open, so a player stuck on one level can still move on.

const WINDOW: int = 3


static func is_open(level: int, stars: PackedInt32Array, window: int = WINDOW) -> bool:
	if level < 0 or level >= stars.size():
		return false
	if level == 0 or stars[level] > 0:
		return true
	if stars[0] == 0:
		return false
	var before: int = 0
	for i: int in level:
		if stars[i] == 0:
			before += 1
	return before < window


## First uncleared level, or -1 when every level is cleared.
static func current(stars: PackedInt32Array) -> int:
	for i: int in stars.size():
		if stars[i] == 0:
			return i
	return -1


static func world_stars(world: int, stars: PackedInt32Array) -> int:
	var total: int = 0
	for i: int in range(SlipWorlds.first(world), SlipWorlds.last(world, stars.size()) + 1):
		total += stars[i]
	return total


static func world_cleared(world: int, stars: PackedInt32Array) -> bool:
	for i: int in range(SlipWorlds.first(world), SlipWorlds.last(world, stars.size()) + 1):
		if stars[i] == 0:
			return false
	return true
