class_name Quality
extends RefCounted
## Graphics levels. Settings stores "graphics": 0 Auto, 1 High, 2 Balanced, 3 Saver, 4 Simple board.
## Auto keeps the level it settled on in "graphics_auto" (0 High, 1 Balanced, 2 Saver).

enum Level { HIGH, BALANCED, SAVER, SIMPLE }

const SETTING_AUTO: int = 0
const SETTING_SIMPLE: int = 4
const RENDER_SCALE: Array[float] = [1.0, 0.85, 0.7]
const PARTICLES: Array[float] = [1.0, 0.5, 0.25]


static func level_for(setting: int, auto_level: int) -> int:
	if setting <= SETTING_AUTO or setting > SETTING_SIMPLE:
		return clampi(auto_level, Level.HIGH, Level.SAVER)
	return setting - 1


static func current() -> int:
	return level_for(int(Save.get_value("graphics", 0)), int(Save.get_value("graphics_auto", 0)))


static func is_auto() -> bool:
	return int(Save.get_value("graphics", 0)) == SETTING_AUTO


## The cool second light; Saver folds it into the ambient light.
static func fill_light(level: int) -> bool:
	return level <= Level.BALANCED


static func msaa(level: int) -> bool:
	return level <= Level.BALANCED


static func render_scale(level: int) -> float:
	return RENDER_SCALE[clampi(level, 0, RENDER_SCALE.size() - 1)]


static func particle_share(level: int) -> float:
	return PARTICLES[clampi(level, 0, PARTICLES.size() - 1)]


## Short freeze when a piece bumps.
static func bump_stop(level: int) -> bool:
	return level <= Level.BALANCED


## Dust and a camera nudge when a piece bumps.
static func bump_dust(level: int) -> bool:
	return level == Level.HIGH


static func idle_motion(level: int) -> bool:
	return level <= Level.BALANCED and not Tokens.reduce_motion
