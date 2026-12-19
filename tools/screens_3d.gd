extends Node
## Before and after screenshots for the 1.2.0 pass, light and dark, in docs/screens/3d/.
## "before" uses Simple board, which draws exactly like 1.1.1.
## Run: xvfb-run godot --path . --rendering-driver opengl3 --resolution 540x960 res://tools/screens_3d.tscn
## The player's save is put back afterwards.

const OUT: String = "res://docs/screens/3d/"

var main: Shell
var _backup: String = ""


func _ready() -> void:
	if FileAccess.file_exists(Save.PATH):
		_backup = FileAccess.get_file_as_string(Save.PATH)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	for theme_mode: int in [1, 2]:
		var tone: String = "light" if theme_mode == 1 else "dark"
		for pass_name: String in ["before", "after"]:
			await _shoot_set(theme_mode, pass_name == "before", tone, pass_name)
	_restore()
	get_tree().quit()


func _shoot_set(theme_mode: int, simple: bool, tone: String, tag: String) -> void:
	var g: Dictionary = {"graphics": 4 if simple else 1}
	await _fresh(theme_mode, g)
	await _shot("%s-01-first-level-%s" % [tag, tone], 50)
	await _fresh(theme_mode, _with(g, {"stars": _stars(12)}))
	main.start_game(12)
	await _shot("%s-02-mid-level-%s" % [tag, tone], 50)
	await _fresh(theme_mode, _with(g, {"stars": _stars(29)}))
	main.start_game(29)
	await _shot("%s-03-biggest-board-%s" % [tag, tone], 50)
	await _fresh(theme_mode, _with(g, {"stars": _stars(8)}))
	main.start_game(8)
	await _frames(30)
	main.call("_on_finished", true, 3, {"bumps": 0, "hints": 0, "taps": 14, "cells": 48})
	await _shot("%s-04-results-%s" % [tag, tone], 70)
	await _fresh(theme_mode, _with(g, {"stars": _stars(5), "daily": {"last": "", "streak": 0}}))
	await _shot("%s-05-home-%s" % [tag, tone], 30)
	main.show_settings()
	await _shot("%s-06-settings-%s" % [tag, tone], 10)
	if simple:
		return
	await _fresh(theme_mode, _with(g, {"stars": _stars(20), "goal_sets": 5}))
	main.show_looks()
	await _shot("%s-07-looks-%s" % [tag, tone], 40)
	main.show_goals()
	await _shot("%s-08-goals-%s" % [tag, tone], 40)
	main.show_trophies()
	await _shot("%s-09-trophies-%s" % [tag, tone], 40)
	await _fresh(theme_mode, _with(g, {"stars": _stars(12)}))
	main.start_game(12)
	await _frames(50)
	var view: SlipView = _view()
	view.call("_start_preview", view.board.bars[_blocked(view.board)])
	await _shot("%s-10-hold-preview-%s" % [tag, tone], 6)
	await _fresh(theme_mode, _with(g, {"stars": _stars(12)}))
	main.start_game(12)
	await _frames(50)
	view = _view()
	for k: int in 3:
		view.call("_tap", view.board.free_bar())
	await _shot("%s-11-slide-out-%s" % [tag, tone], 9)


func _with(a: Dictionary, b: Dictionary) -> Dictionary:
	var out: Dictionary = a.duplicate()
	out.merge(b, true)
	return out


## A new main scene on a clean save with the given theme (1 light, 2 dark).
func _fresh(theme_mode: int, values: Dictionary) -> void:
	if main != null:
		main.queue_free()
		await get_tree().process_frame
	Save.data = Save.defaults()
	Save.data["theme"] = theme_mode
	Save.data["reduce_motion"] = 0
	for t: String in ["hold", "bump", "heal", "spin", "hint"]:
		Save.data["tips"][t] = true
	Save.data.merge(values, true)
	main = load("res://main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	await _frames(3)


func _stars(cleared: int) -> Dictionary:
	var d: Dictionary = {}
	for i: int in cleared:
		d[str(i)] = 3 if i % 3 != 1 else 2
	return d


func _view() -> SlipView:
	return main.find_children("*", "SlipView", true, false)[0] as SlipView


func _blocked(board: SlipBoard) -> int:
	for i: int in board.bars.size():
		if not board.bars[i].spin and not board.is_free(board.bars[i]) and board.bars[i].length > 1:
			return i
	return 0


func _frames(n: int) -> void:
	for i: int in n:
		await get_tree().process_frame


func _shot(name: String, wait: int = 20) -> void:
	await _frames(wait)
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + name + ".png"))


func _restore() -> void:
	if _backup != "":
		var f: FileAccess = FileAccess.open(Save.PATH, FileAccess.WRITE)
		f.store_string(_backup)
		f.close()
	elif FileAccess.file_exists(Save.PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Save.PATH))
