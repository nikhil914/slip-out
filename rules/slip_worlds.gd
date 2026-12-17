class_name SlipWorlds
extends RefCounted
## Groups the levels into worlds for the map and the board look. No effect on play.

const SIZE: int = 6


static func count(levels: int) -> int:
	return ceili(float(levels) / SIZE)


static func of(level: int) -> int:
	return level / SIZE


static func first(world: int) -> int:
	return world * SIZE


static func last(world: int, levels: int) -> int:
	return mini(first(world) + SIZE, levels) - 1


## Position of the level inside its world, from 1.
static func number_in_world(level: int) -> int:
	return level % SIZE + 1


static func is_last_in_world(level: int, levels: int) -> bool:
	return level == last(of(level), levels)
