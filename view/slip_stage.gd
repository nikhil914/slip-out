class_name SlipStage
extends Control
## What the play screen needs from any board drawer. The view owns the board,
## input and the animation timers; a stage only draws them and maps points to cells.
## SlipStage2D is the flat board (Simple board), SlipStage3D the wooden one.

var view: SlipView


func _init(owner_view: SlipView) -> void:
	view = owner_view
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	set_anchors_preset(Control.PRESET_FULL_RECT)


## True for the 3D stage.
func is_3d() -> bool:
	return false


## Fits the board into the stage's own size.
func layout() -> void:
	pass


## Point in stage px to board position in cells (x right, y down, 0..w and 0..h on the board).
func to_cell(_p: Vector2) -> Vector2:
	return Vector2(-1, -1)


## Screen rect of one cell in stage px.
func cell_rect(_c: Vector2i) -> Rect2:
	return Rect2()


## Screen rect around a piece in stage px.
func piece_rect(_bar: SlipBar) -> Rect2:
	return Rect2()


## Screen rect around the whole grid in stage px.
func board_rect() -> Rect2:
	return Rect2()


## Screen rect around the whole tray with its frame, in stage px.
func frame_rect() -> Rect2:
	return board_rect()


## Rough size of one cell on screen, for drag tolerance.
func cell_px() -> float:
	return 60.0


## True while the stage plays an effect of its own (the view's timers cover the rest).
func is_busy() -> bool:
	return false


## Advances effects; called by the view every frame with the effects delta.
func tick(_delta: float) -> void:
	pass


func on_left(_bar: SlipBar, _path: Array[Vector2i]) -> void:
	pass


## The lunging piece meets the one that blocks it, a moment after on_bump.
func on_contact(_bar: SlipBar, _blocker: SlipBar) -> void:
	pass


func on_spin(_bar: SlipBar) -> void:
	pass


func on_win() -> void:
	pass


func on_loss() -> void:
	pass
