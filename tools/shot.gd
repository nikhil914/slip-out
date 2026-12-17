extends Node
## Screenshot helper. Args after --: out.png level [x,y taps...] ; level -1 = title.

func _ready() -> void:
	var root: Window = get_tree().root
	var process_frame: Signal = get_tree().process_frame
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out: String = args[0]
	var level: int = int(args[1])
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child.call_deferred(main)
	for i: int in 10:
		await process_frame
	if level >= 0:
		main.call("start_game", level)
	for i: int in 10:
		await process_frame
	for k: int in range(2, args.size()):
		var a: String = args[k]
		if a.begins_with("wait"):
			for i: int in int(a.substr(4)):
				await process_frame
			continue
		var p: PackedStringArray = a.split(",")
		var pos: Vector2 = Vector2(float(p[0]), float(p[1]))
		var ev: InputEventMouseButton = InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = true
		ev.position = pos
		ev.global_position = pos
		root.push_input(ev)
		var up: InputEventMouseButton = ev.duplicate()
		up.pressed = false
		root.push_input(up)
		for i: int in 5:
			await process_frame
	for i: int in 5:
		await process_frame
	root.get_texture().get_image().save_png(out)
	get_tree().quit()
