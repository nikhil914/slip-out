extends GutTest

const TEXT_PAIRS: Array[Array] = [
	["text", "bg"], ["text", "surface"], ["text", "surface_alt"],
	["text_muted", "bg"], ["text_muted", "surface"],
	["on_primary", "primary"],
	["success", "bg"], ["success", "surface"], ["success", "surface_alt"],
	["warn", "bg"], ["warn", "surface"], ["warn", "surface_alt"],
	["gold_ink", "bg"], ["gold_ink", "surface"], ["gold_ink", "surface_alt"],
]
const SHAPE_PAIRS: Array[Array] = [["success", "surface"], ["danger", "surface"], ["primary", "bg"], ["danger", "bg"], ["gold", "bg"], ["gold", "surface"], ["gold", "surface_alt"]]


func after_each() -> void:
	Tokens.dark = true


func _check(dark: bool) -> void:
	Tokens.dark = dark
	for p: Array in TEXT_PAIRS:
		var r: float = Tokens.contrast(Tokens.c(p[0]), Tokens.c(p[1]))
		assert_gte(r, 4.5, "%s on %s (dark %s) is %.2f" % [p[0], p[1], dark, r])
	for p: Array in SHAPE_PAIRS:
		var r: float = Tokens.contrast(Tokens.c(p[0]), Tokens.c(p[1]))
		assert_gte(r, 3.0, "%s on %s (dark %s) is %.2f" % [p[0], p[1], dark, r])


func test_light_colours_meet_contrast() -> void:
	_check(false)


func test_dark_colours_meet_contrast() -> void:
	_check(true)


func test_reduce_motion_never_speeds_things_up() -> void:
	for seconds: float in [Tokens.FAST, Tokens.BASE, Tokens.SLOW]:
		Tokens.reduce_motion = false
		assert_eq(Tokens.t(seconds), seconds)
		Tokens.reduce_motion = true
		assert_gte(Tokens.t(seconds), seconds)
		assert_gte(Tokens.t(seconds), Tokens.BASE)
	Tokens.reduce_motion = false


func test_both_palettes_have_the_same_roles() -> void:
	assert_eq(Tokens.LIGHT.keys().size(), Tokens.DARK.keys().size())
	for k: String in Tokens.LIGHT:
		assert_true(Tokens.DARK.has(k), k)


func test_touch_target_is_48_dp() -> void:
	assert_eq(Tokens.touch(), 144)


func test_text_scale_grows_fonts() -> void:
	Tokens.text_scale = 1.3
	var big: int = Tokens.font("body")
	Tokens.text_scale = 1.0
	assert_gt(big, Tokens.font("body"))


func test_piece_ink_reads_on_every_piece() -> void:
	for d: int in 4:
		assert_gte(Tokens.contrast(BoardPalette.INK, BoardPalette.piece(d, false)), 4.5, "dir %d" % d)
	assert_gte(Tokens.contrast(BoardPalette.INK, BoardPalette.SPIN), 4.5)


## Pieces are told apart from the felt by their darker rim, as in PiecePainter.
func test_piece_rims_stand_out_from_the_felt() -> void:
	for dark: bool in [false, true]:
		Tokens.dark = dark
		for w: int in 5:
			for d: int in 4:
				var rim: Color = BoardPalette.piece(d, false).darkened(0.35)
				var r: float = maxf(Tokens.contrast(rim, BoardPalette.socket(w)), Tokens.contrast(BoardPalette.piece(d, false), BoardPalette.socket(w)))
				assert_gte(r, 1.8, "world %d dir %d dark %s: %.2f" % [w, d, dark, r])
