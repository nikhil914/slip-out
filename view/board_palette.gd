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
