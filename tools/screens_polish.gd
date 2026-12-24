extends Node
## Screenshot matrix for the board: themes, looks, quality levels, patterns and play states.
## Run: tools/screens_polish.sh <out dir> [name ...]   (no names shoots everything)
## The player's save is put back afterwards.

const DEFAULT_LOOK: Dictionary = {"wood": "maple", "felt": "world", "frame": "plain"}

## name: level (-1 home, -2 help), state, look, save values
const SHOTS: Dictionary = {
	"sparse-light": {"level": 0, "save": {"theme": 1}},
	"sparse-dark": {"level": 0, "save": {"theme": 2}},
	"mid-light": {"level": 12, "save": {"theme": 1}},
	"mid-dark": {"level": 12, "save": {"theme": 2}},
	"dense-light": {"level": 29, "save": {"theme": 1}},
	"dense-dark": {"level": 29, "save": {"theme": 2}},
	"walnut-charcoal-light": {"level": 14, "save": {"theme": 1}, "look": {"wood": "walnut", "felt": "charcoal", "frame": "brass"}},
	"walnut-charcoal-dark": {"level": 14, "save": {"theme": 2}, "look": {"wood": "walnut", "felt": "charcoal", "frame": "brass"}},
	"painted-light": {"level": 14, "save": {"theme": 1}, "look": {"wood": "painted", "felt": "world", "frame": "brass"}},
	"painted-dark": {"level": 14, "save": {"theme": 2}, "look": {"wood": "painted", "felt": "world", "frame": "plain"}},
	"cherry-light": {"level": 20, "save": {"theme": 1}, "look": {"wood": "cherry", "felt": "world", "frame": "plain"}},
	"cherry-dark": {"level": 20, "save": {"theme": 2}, "look": {"wood": "cherry", "felt": "world", "frame": "plain"}},
	"aid-light": {"level": 12, "save": {"theme": 1, "aid": true}},
	"aid-dark": {"level": 12, "save": {"theme": 2, "aid": true}},
	"home-light": {"level": -1, "save": {"theme": 1}},
	"home-dark": {"level": -1, "save": {"theme": 2}},
	"help-dark": {"level": -2, "save": {"theme": 2}},
	"balanced-light": {"level": 12, "save": {"theme": 1, "graphics": 2}},
	"balanced-dark": {"level": 12, "save": {"theme": 2, "graphics": 2}},
	"saver-light": {"level": 12, "save": {"theme": 1, "graphics": 3}},
	"saver-dark": {"level": 12, "save": {"theme": 2, "graphics": 3}},
	"simple-dark": {"level": 12, "save": {"theme": 2, "graphics": 4}},
	"simple-bump": {"level": 12, "state": "bump", "save": {"theme": 1, "graphics": 4}},
	"bump-light": {"level": 12, "state": "bump", "save": {"theme": 1}},
	"bump-dark": {"level": 12, "state": "bump", "save": {"theme": 2}},
	"bump-saver": {"level": 12, "state": "bump", "save": {"theme": 2, "graphics": 3}},
	"bump-reduce": {"level": 12, "state": "bump", "save": {"theme": 1, "reduce_motion": 1}},
	"hint-light": {"level": 12, "state": "hint", "save": {"theme": 1}},
	"hint-dark": {"level": 12, "state": "hint", "save": {"theme": 2}},
	"preview-light": {"level": 12, "state": "preview", "save": {"theme": 1}},
	"slide-dark": {"level": 12, "state": "slide", "save": {"theme": 2}},
	"win-dark": {"level": 0, "state": "win", "save": {"theme": 2}},
	"loss-light": {"level": 12, "state": "loss", "save": {"theme": 1}},
	"left-dark": {"level": 12, "save": {"theme": 2, "left_handed": true}},
	"text-large-light": {"level": 12, "state": "bump_tip", "save": {"theme": 1, "text_size": 2}},
	"text-large-dense-dark": {"level": 29, "save": {"theme": 2, "text_size": 2}},
}

var main: Shell
var _backup: String = ""


func _ready() -> void:
	if FileAccess.file_exists(Save.PATH):
		_backup = FileAccess.get_file_as_string(Save.PATH)
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var names: Array = Array(args.slice(1)) if args.size() > 1 else SHOTS.keys()
	DirAccess.make_dir_recursive_absolute(args[0])
	for shot: String in names:
		await _shoot(shot, SHOTS[shot], args[0].path_join(shot + ".png"))
	LookPalette.look = DEFAULT_LOOK.duplicate()
	if _backup != "":
		var f: FileAccess = FileAccess.open(Save.PATH, FileAccess.WRITE)
		f.store_string(_backup)
		f.close()
	get_tree().quit()


func _shoot(shot: String, spec: Dictionary, path: String) -> void:
	if main != null:
		main.queue_free()
		await get_tree().process_frame
	var state: String = str(spec.get("state", ""))
	Save.data = Save.defaults()
	Save.data["graphics"] = 1
	Save.data["reduce_motion"] = 0
	Save.data["stars"] = {"0": 3, "1": 3, "2": 2}
	for t: String in ["hold", "bump", "heal", "spin", "hint"]:
		Save.data["tips"][t] = t != "bump" or state != "bump_tip"
	Save.data.merge(spec["save"], true)
	main = load("res://main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	await _frames(3)
	LookPalette.look = (spec.get("look", DEFAULT_LOOK) as Dictionary).duplicate()
	var level: int = int(spec["level"])
	if level == -2:
		main.show_help()
	elif level == -1:
		main.show_home()
	else:
		main.start_game(level)
	await _frames(50)
	if level >= 0:
		await _play(main.find_children("*", "SlipView", true, false)[0] as SlipView, state)
	get_viewport().get_texture().get_image().save_png(path)
	print("SHOT ", shot)


func _play(v: SlipView, state: String) -> void:
	match state:
		"bump", "bump_tip":
			v.call("_tap", _blocked(v.board))
			await _frames(13)
		"loss":
			for k: int in 3:
				v.call("_tap", _blocked(v.board))
			await _frames(35)
		"hint":
			v.call("_on_hint")
			await _frames(12)
		"preview":
			v.call("_start_preview", v.board.bars[_blocked(v.board)])
			await _frames(6)
		"slide":
			for k: int in 2:
				v.call("_tap", v.board.free_bar())
				await _frames(9)
			await _frames(6)
		"win":
			while v.board.state == SlipBoard.State.PLAYING:
				v.call("_tap", v.board.free_bar())
				await _frames(3)
			await _frames(28)


func _blocked(board: SlipBoard) -> int:
	for i: int in board.bars.size():
		if not board.bars[i].spin and not board.is_free(board.bars[i]) and board.bars[i].length > 1 and board.exit_path(board.bars[i]).size() > 2:
			return i
	return 0


## Only the last frames are drawn, so the wait for an animation costs nothing.
func _frames(n: int) -> void:
	RenderingServer.render_loop_enabled = false
	for i: int in n:
		if i == n - 2:
			RenderingServer.render_loop_enabled = true
		await get_tree().process_frame
