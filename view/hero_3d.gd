class_name Hero3D
extends SubViewportContainer
## Home screen logo: three wooden blocks sliding off a small tray in a loop.
## Its own small SubViewport, drawn only while visible; still with reduce motion.

const LOOP: float = 3.6
const YAW: Array[float] = [PI * 0.5, 0.0, -PI * 0.5, PI]
## head cell, direction, length, start time in the loop
const PIECES: Array[Array] = [
	[Vector2i(3, 0), 1, 2, 0.4],
	[Vector2i(0, 2), 0, 2, 1.3],
	[Vector2i(2, 2), 2, 1, 2.2],
]
const W: int = 4
const H: int = 3

var _t: float = 0.0
var _vp: SubViewport
var _pieces: Array[MeshInstance3D] = []
var _mat: StandardMaterial3D


static func make(px: Vector2) -> Hero3D:
	var h: Hero3D = Hero3D.new()
	h.custom_minimum_size = px
	return h


func _ready() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.msaa_3d = Viewport.MSAA_2X if Quality.msaa(Quality.current()) else Viewport.MSAA_DISABLED
	_vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_vp.gui_disable_input = true
	add_child(_vp)
	var root: Node3D = Node3D.new()
	_vp.add_child(root)
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.24
	var we: WorldEnvironment = WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, -35.0, 0.0)
	sun.light_color = Color("#fff0d8")
	sun.light_energy = 0.56
	root.add_child(sun)
	var cam: Camera3D = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.size = 4.6
	var b: Basis = Basis(Vector3.RIGHT, deg_to_rad(-55.0))
	cam.transform = Transform3D(b, b.z * 30.0 + Vector3(0, 0.0, 0))
	cam.current = true
	root.add_child(cam)
	_mat = StandardMaterial3D.new()
	_mat.vertex_color_use_as_albedo = true
	_mat.roughness = 0.65
	_mat.rim_enabled = true
	_mat.rim = 0.25
	var frame_mat: StandardMaterial3D = _mat.duplicate()
	frame_mat.vertex_color_use_as_albedo = false
	frame_mat.albedo_color = LookPalette.frame()
	var felt_mat: StandardMaterial3D = frame_mat.duplicate()
	felt_mat.albedo_color = LookPalette.felt(0)
	var base: MeshInstance3D = MeshInstance3D.new()
	base.mesh = MeshKit.rounded_box(Vector3(W + 0.8, 0.25, H + 0.8), 0.14, 2, 0.35)
	base.position = Vector3(0, -0.15, 0)
	base.material_override = frame_mat
	root.add_child(base)
	var felt: MeshInstance3D = MeshInstance3D.new()
	felt.mesh = MeshKit.rounded_box(Vector3(W + 0.2, 0.06, H + 0.2), 0.08, 1, 0.0)
	felt.position = Vector3(0, -0.01, 0)
	felt.material_override = felt_mat
	root.add_child(felt)
	for p: Array in PIECES:
		var m: MeshInstance3D = MeshInstance3D.new()
		m.mesh = MeshKit.rounded_box(Vector3(int(p[2]) - 0.14, 0.3, 0.86), 0.1, 2, 0.3)
		var mat: StandardMaterial3D = _mat.duplicate()
		mat.albedo_color = LookPalette.body(int(p[1]), false)
		m.material_override = mat
		root.add_child(m)
		_pieces.append(m)
	_place()


func _process(delta: float) -> void:
	if not is_visible_in_tree() or Tokens.reduce_motion:
		return
	_t = fmod(_t + delta, LOOP)
	_place()


func _place() -> void:
	for i: int in PIECES.size():
		var p: Array = PIECES[i]
		var head: Vector2i = p[0]
		var dir: int = int(p[1])
		var length: int = int(p[2])
		var d: Vector2 = Vector2(SlipBar.DIRS[dir])
		var local: float = _t - float(p[3])
		var dist: float = 0.0
		var drop: float = 0.0
		var sc: float = 1.0
		if not Tokens.reduce_motion:
			if local > 0.0:
				dist = BarMotion.slide_offset(minf(local, BarMotion.slide_time(false)), 4.0, false)
				drop = -maxf(dist - 2.0, 0.0) * maxf(dist - 2.0, 0.0) * 1.5
				sc = clampf(1.0 - (local - 0.4) * 2.0, 0.0, 1.0)
			# pop back in at the end of the loop
			var back: float = LOOP - 0.6
			if _t > back:
				dist = 0.0
				drop = 0.0
				sc = BarMotion.pop_scale(_t - back, 0.0, false)
		var tail: Vector2 = Vector2(head) - d * (length - 1)
		var c: Vector2 = (Vector2(head) + tail) * 0.5 + Vector2(0.5, 0.5) + d * dist
		var basis: Basis = Basis(Vector3.UP, YAW[dir]) * Basis.from_scale(Vector3.ONE * maxf(sc, 0.001))
		_pieces[i].transform = Transform3D(basis, Vector3(c.x - W * 0.5, 0.15 + drop, c.y - H * 0.5))
