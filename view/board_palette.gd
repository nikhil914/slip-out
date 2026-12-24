class_name BoardPalette
extends RefCounted
## Board colours: felt per world, piece colours per direction, ink. Light and dark.

const FELT_LIGHT: Array[Color] = [Color("#cfe2c3"), Color("#c3d9ec"), Color("#ead8b6"), Color("#dfcbe5"), Color("#c8cce6")]
const FELT_DARK: Array[Color] = [Color("#2b4233"), Color("#22384f"), Color("#463826"), Color("#3a2946"), Color("#1c2340")]
## Up, right, down, left.
const PIECES: Array[Color] = [Color("#4fb6ee"), Color("#f6a93b"), Color("#5cc27c"), Color("#ef6f9c")]
const SPIN: Color = Color("#a57be6")
const INK: Color = Color("#2a2230")
const EYE: Color = Color("#ffffff")
const MOTIFS: Array[String] = ["dots", "stitch", "stripes", "diagonal", "stars"]


## Lights of the 3D board. The sun comes over the back left edge, so tops are bright, front
## walls fall into the cool fill and contact shades lie towards the player.
## On a flat top they add up to a little over 1 in light mode and 1 in dark mode, which
## evens out the painted shades, so pieces keep their palette colours.
const SUN_TURN: Vector3 = Vector3(-55.0, 214.0, 0.0)
const FILL_TURN: Vector3 = Vector3(-35.0, 28.0, 0.0)
const SUN: Color = Color("#fff4e2")
const FILL: Color = Color("#c9dcff")
const AMBIENT_LIGHT: Color = Color("#eef1fa")
const AMBIENT_DARK: Color = Color("#dfe6fb")


static func sun_energy() -> float:
	return 0.72 if not Tokens.dark else 0.68


static func fill_energy() -> float:
	return 0.2 if not Tokens.dark else 0.18


static func ambient() -> Color:
	return AMBIENT_DARK if Tokens.dark else AMBIENT_LIGHT


## Without the fill light (Saver) the ambient light makes up for it.
static func ambient_energy(with_fill: bool) -> float:
	var base: float = 0.44 if not Tokens.dark else 0.4
	return base if with_fill else base + 0.1


## Contact shade: warm brown on light felt, near black on dark felt.
static func shade() -> Color:
	return Color(0.02, 0.03, 0.06, 0.62) if Tokens.dark else Color(0.2, 0.13, 0.08, 0.5)


static func felt(world: int) -> Color:
	var list: Array[Color] = FELT_DARK if Tokens.dark else FELT_LIGHT
	return list[posmod(world, list.size())]


static func rim(world: int) -> Color:
	return felt(world).darkened(0.18) if not Tokens.dark else felt(world).lightened(0.12)


static func socket(world: int) -> Color:
	return felt(world).darkened(0.07) if not Tokens.dark else felt(world).darkened(0.25)


static func motif_colour(world: int) -> Color:
	var f: Color = felt(world)
	return Color(f.darkened(0.12) if not Tokens.dark else f.lightened(0.12), 0.7)


static func piece(dir: int, spin: bool) -> Color:
	return SPIN if spin else PIECES[dir]


static func motif(world: int) -> String:
	return MOTIFS[posmod(world, MOTIFS.size())]
