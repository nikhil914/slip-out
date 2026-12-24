extends Node
## Prints draw calls and primitives for three board states at one Graphics level.
## Run: tools/perf.sh (xvfb, OpenGL 3). Frame time under software GL means nothing; counts do.
## The player's save is put back afterwards.

const DRAW_BUDGET: int = 90
const PRIM_BUDGET: int = 60000

var main: Shell
var _backup: String = ""


func _ready() -> void:
	if FileAccess.file_exists(Save.PATH):
		_backup = FileAccess.get_file_as_string(Save.PATH)
	await _run()
	if _backup != "":
		var f: FileAccess = FileAccess.open(Save.PATH, FileAccess.WRITE)
		f.store_string(_backup)
		f.close()
	get_tree().quit()


func _fresh() -> void:
	if main != null:
		main.queue_free()
		await get_tree().process_frame
	Save.data = Save.defaults()
	Save.data["graphics"] = maxi(int(OS.get_environment("GRAPHICS")), 1)
	Save.data["reduce_motion"] = 0
	Save.data["stars"] = {"0": 3}
	main = load("res://main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	await _frames(5)


func _frames(n: int) -> void:
	for i: int in n:
		await get_tree().process_frame


func _measure(label: String, frames: int = 20) -> void:
	var draws: int = 0
	var prims: int = 0
	for i: int in frames:
		await get_tree().process_frame
		draws = maxi(draws, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
		prims = maxi(prims, int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
	var ok: String = "ok" if draws <= DRAW_BUDGET and prims <= PRIM_BUDGET else "OVER BUDGET"
	print("PERF %-22s draw calls %3d / %d   primitives %6d / %d   %s" % [label, draws, DRAW_BUDGET, prims, PRIM_BUDGET, ok])


func _view() -> SlipView:
	return main.find_children("*", "SlipView", true, false)[0] as SlipView


func _run() -> void:
	await _fresh()
	main.start_game(0)
	await _frames(60)
	await _measure("small board (5x6)")
	await _fresh()
	main.start_game(29)
	await _frames(60)
	await _measure("biggest board (10x12)")
	var v: SlipView = _view()
	for k: int in 4:
		var i: int = v.board.free_bar()
		if i >= 0:
			v.call("_tap", i)
	for i2: int in v.board.bars.size():
		if SlipDescribe.blocker(v.board, i2) >= 0 and not v.board.bars[i2].spin:
			v.call("_tap", i2)
			v.call("_start_preview", v.board.bars[SlipDescribe.blocker(v.board, i2)])
			break
	v.stage.on_win()
	var st: SlipStage3D = v.stage as SlipStage3D
	# Long enough for the slides, the bump and the burst over the cleared board.
	await _measure("busiest moment", 45)
	print("PERF nodes %d, materials %d, live particles %d" % [st.node_count(), st.material_count(), st.live_particles()])
