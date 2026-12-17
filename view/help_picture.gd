class_name HelpPicture
extends Control
## Small animated pictures for the help cards. Card -1 is the home logo.

var card: int = 0
var world: int = 0
var _t: float = 0.0


static func make(index: int, px: Vector2) -> HelpPicture:
	var p: HelpPicture = HelpPicture.new()
	p.card = index
	p.custom_minimum_size = px
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


func _process(delta: float) -> void:
	if Tokens.reduce_motion:
		return
	_t = fmod(_t + delta, 3.0)
	queue_redraw()


func _draw() -> void:
	var cols: int = 4
	var rows: int = 2 if card != -1 else 3
	var cell: float = floorf(minf(size.x / (cols + 0.8), size.y / (rows + 0.8)))
	var origin: Vector2 = ((size - Vector2(cols, rows) * cell) * 0.5).floor()
	PiecePainter.tray(self, origin, cell, cols, rows, world)
	var u: float = 1.0 if Tokens.reduce_motion else clampf((_t - 0.6) / 1.2, 0.0, 1.0)
	match card:
		-1:
			PiecePainter.piece(self, origin, cell, Vector2i(3, 0), 1, 3, false, {"offset": Vector2(cell * 0.15 * sin(_t * TAU / 3.0), 0)})
			PiecePainter.piece(self, origin, cell, Vector2i(0, 1), 0, 2, false)
			PiecePainter.piece(self, origin, cell, Vector2i(1, 2), 3, 1, true)
			PiecePainter.piece(self, origin, cell, Vector2i(3, 2), 2, 2, false, {"blink": BarMotion.blink(_t, 3)})
		0:
			var off: float = BarMotion.slide_offset(u * BarMotion.slide_time(false), 4.0, false)
			PiecePainter.piece(self, origin, cell, Vector2i(2, 0), 1, 2, false, {"offset": Vector2(off * cell, 0), "alpha": 1.0 - u})
			PiecePainter.piece(self, origin, cell, Vector2i(0, 1), 0, 1, false)
		1:
			PiecePainter.piece(self, origin, cell, Vector2i(1, 1), 1, 2, false, {"offset": Vector2(BarMotion.bump_offset(u * BarMotion.BUMP, 1, false) * cell, 0), "squint": u > 0.0 and u < 1.0})
			PiecePainter.piece(self, origin, cell, Vector2i(3, 1), 0, 2, false, {"offset": Vector2(BarMotion.shake(u * BarMotion.BUMP, false) * cell, 0)})
			Icon.heart(self, origin + Vector2(cols * cell - cell * 0.3, -cell * 0.05), cell * 0.18, Tokens.c("danger"))
		2:
			var dir: int = 0 if u < 0.5 else 1
			PiecePainter.piece(self, origin, cell, Vector2i(1, 1), dir, 1, true, {"angle": BarMotion.spin_angle(maxf(u - 0.5, 0.0) * 0.4, false) if dir == 1 else 0.0})
			PiecePainter.piece(self, origin, cell, Vector2i(1, 0), 3, 1, false)
