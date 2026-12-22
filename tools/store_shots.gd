extends "res://tools/screens_3d.gd"
## Phone screenshots for the Play listing, 1080x1920 without alpha, in docs/store/graphics/.
## Run: xvfb-run -s "-screen 0 1080x1920x24" godot --path . --rendering-driver opengl3 --resolution 1080x1920 res://tools/store_shots.tscn
## The player's save is put back afterwards.

const GRAPHICS: String = "res://docs/store/graphics/"
const LIGHT: int = 1
const DARK: int = 2


func _ready() -> void:
	if FileAccess.file_exists(Save.PATH):
		_backup = FileAccess.get_file_as_string(Save.PATH)
	await _shots()
	_restore()
	get_tree().quit()


func _shots() -> void:
	var g: Dictionary = {"graphics": 1, "last_level": 12}
	await _fresh(LIGHT, _with(g, {"stars": _stars(12)}))
	main.start_game(12)
	await _frames(50)
	var view: SlipView = _view()
	for k: int in 3:
		view.call("_tap", view.board.free_bar())
		await _frames(30)
	view.call("_tap", view.board.free_bar())
	await _save("screenshot-1-board", 2)
	await _fresh(LIGHT, _with(g, {"stars": _stars(8)}))
	main.start_game(8)
	await _frames(50)
	view = _view()
	view.call("_start_preview", view.board.bars[_blocked(view.board)])
	await _save("screenshot-2-check-the-path", 8)
	await _fresh(DARK, _with(g, {"stars": _stars(29)}))
	main.start_game(29)
	await _save("screenshot-3-big-board", 60)
	await _fresh(LIGHT, _with(g, {"stars": _stars(8)}))
	main.start_game(8)
	await _frames(30)
	main.call("_on_finished", true, 3, {"bumps": 0, "hints": 0, "taps": 25, "cells": 48})
	await _save("screenshot-4-perfect-clear", 90)
	await _fresh(LIGHT, _with(g, {"stars": _stars(20), "goal_sets": 5}))
	main.show_levels(18)
	await _save("screenshot-5-levels", 40)
	main.show_goals()
	await _save("screenshot-6-daily-goals", 40)
	await _fresh(DARK, _with(g, {"stars": _stars(20), "goal_sets": 5}))
	main.show_looks()
	await _save("screenshot-7-looks", 40)
	await _fresh(DARK, _with(g, {"stars": _stars(14)}))
	await _save("screenshot-8-home", 4)


func _save(name: String, wait: int) -> void:
	await _frames(wait)
	var img: Image = get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	img.save_png(GRAPHICS + name + ".png")
