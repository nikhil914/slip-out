class_name LookPalette
extends RefCounted
## Colours of the 3D board for each look. Piece colours stay the direction colours
## from BoardPalette (lifted a little because shading darkens), with a light wood tint.

## id: [frame light, frame dark, tint, tint share, grain]
const WOODS: Dictionary = {
	"maple": [Color("#d9b27c"), Color("#8f6b44"), Color("#f3dcb0"), 0.08, 0.10],
	"walnut": [Color("#7a553a"), Color("#5a3e2b"), Color("#8a6243"), 0.06, 0.16],
	"cherry": [Color("#b0603f"), Color("#7e3f2a"), Color("#c47a5a"), 0.08, 0.13],
	"painted": [Color("#ebe5da"), Color("#3c4256"), Color("#ffffff"), 0.0, 0.0],
}
const FELT_CHARCOAL_LIGHT: Color = Color("#3a3f48")
const FELT_CHARCOAL_DARK: Color = Color("#24272e")
const BRASS: Color = Color("#d8a93e")
const LIFT: float = 0.05

static var look: Dictionary = {"wood": "maple", "felt": "world", "frame": "plain"}


static func _wood(id: String) -> Array:
	return WOODS.get(id, WOODS["maple"])


static func frame(wood_id: String = "") -> Color:
	var w: Array = _wood(wood_id if wood_id != "" else str(look["wood"]))
	return w[1] if Tokens.dark else w[0]


static func grain(wood_id: String = "") -> float:
	return float(_wood(wood_id if wood_id != "" else str(look["wood"]))[4])


## Fainter than on the frame, so the grain never competes with the arrows.
static func piece_grain() -> float:
	return grain() * 0.65


## Body colour of a piece in 3D for the given look.
static func body(dir: int, spin: bool, wood_id: String = "") -> Color:
	var w: Array = _wood(wood_id if wood_id != "" else str(look["wood"]))
	var base: Color = BoardPalette.piece(dir, spin).lightened(LIFT)
	return base.lerp(w[2], float(w[3]))


## Darker edge of a piece, used for marks and the painted rim shading.
static func edge(dir: int, spin: bool, wood_id: String = "") -> Color:
	return body(dir, spin, wood_id).darkened(0.45)


static func felt(world: int, felt_id: String = "") -> Color:
	var id: String = felt_id if felt_id != "" else str(look["felt"])
	if id == "charcoal":
		return FELT_CHARCOAL_DARK if Tokens.dark else FELT_CHARCOAL_LIGHT
	return BoardPalette.felt(world)


static func socket(world: int, felt_id: String = "") -> Color:
	var f: Color = felt(world, felt_id)
	return f.darkened(0.04) if f.get_luminance() > 0.3 else f.darkened(0.22)
