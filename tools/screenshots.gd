extends Node
## Saves the store and review screenshots to docs/screens/.
## Run: xvfb-run godot --path apps/slip_out --resolution 540x960 res://tools/screenshots.tscn
## The player's save is put back afterwards.

const OUT: String = "res://docs/screens/"

var main: Shell
var _backup: String = ""


func _ready() -> void:
	if FileAccess.file_exists(Save.PATH):
		_backup = FileAccess.get_file_as_string(Save.PATH)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	await _run()
	_restore()
	get_tree().quit()


func _run() -> void:
	await _fresh(2, {})
	await _shot("01-home")
	main.show_levels(7)
	await _shot("02-levels")
	main.start_game(0)
	await _shot("03-first-level", 40)
	await _fresh(2, {"stars": _stars(12)})
	main.start_game(12)
	await _frames(40)
	var view: SlipView = _view()
	view.call("_start_preview", view.board.bars[_blocked(view.board, false)])
	await _shot("04-hold-preview", 4)
	await _fresh(2, {"stars": _stars(12)})
	main.start_game(12)
	await _frames(40)
	view = _view()
	view.call("_tap", _blocked(view.board, false))
	await _shot("05-bump", 6)
	view.call("_on_hint")
	await _shot("06-hint", 20)
	await _fresh(2, {"stars": _stars(8)})
	main.start_game(8)
	await _frames(30)
	main.call("_on_finished", true, 3, {"bumps": 0, "hints": 0})
	await _shot("07-win", 70)
	await _fresh(2, {"stars": _stars(8)})
	main.start_game(8)
	await _frames(30)
	main.call("_on_finished", false, 0, {"bumps": 3, "hints": 1})
	await _shot("08-loss", 40)
	await _fresh(2, {})
	main.show_settings()
	await _shot("09-settings")
	main.show_help()
	await _shot("10-help", 40)
	await _fresh(1, {"stars": _stars(20)})
	await _shot("11-home-light")
	main.start_game(20)
	await _shot("12-game-light", 40)
	await _fresh(2, {"stars": _stars(5), "daily": {"last": "", "streak": 0}})
	main.start_daily()
	await _shot("13-daily", 40)
	await _fresh(2, {"aid": true, "stars": _stars(25)})
	main.start_game(25)
	await _shot("14-patterns", 40)
	await _fresh(2, {"stars": _stars(12)})
	main.start_game(12)
	await _frames(40)
	view = _view()
	view.board.refunds = 1
	var stuck: int = _blocked(view.board, false)
	view.call("_tap", stuck)
	view.call("_tap", stuck)
	await _shot("15-last-heart", 38)
	view.call("_tap", stuck)
	await _shot("16-loss-dim", 26)


## A new main scene on a clean save with the given theme (1 light, 2 dark).
func _fresh(theme_mode: int, values: Dictionary) -> void:
	if main != null:
		main.queue_free()
		await get_tree().process_frame
	Save.data = Save.defaults()
	Save.data["theme"] = theme_mode
	Save.data["reduce_motion"] = 0
	for t: String in ["tap", "hold", "bump", "heal", "spin", "hint"]:
		Save.data["tips"][t] = true
	Save.data["tips"].erase("tap")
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


func _blocked(board: SlipBoard, spin: bool) -> int:
	for i: int in board.bars.size():
		if board.bars[i].spin == spin and not board.is_free(board.bars[i]) and board.bars[i].length > 1:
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
