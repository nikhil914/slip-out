class_name Hero3D
extends SubViewportContainer
## Home screen logo: three wooden blocks sliding off a small tray in a loop.
## Its own small SubViewport, drawn only while visible; still with reduce motion.
## Tray, pieces and materials are the ones of the live board.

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
var _shades: Array[MeshInstance3D] = []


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
	env.ambient_light_energy = 0.5
	var we: WorldEnvironment = WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, -35.0, 0.0)
	sun.light_color = Color("#fff0d8")
	sun.light_energy = 0.95
	root.add_child(sun)
	var cam: Camera3D = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.size = 4.3
	var b: Basis = Basis(Vector3.RIGHT, deg_to_rad(-55.0))
	cam.transform = Transform3D(b, b.z * 30.0 + Vector3(0, 0.0, 0))
	cam.current = true
	root.add_child(cam)
	var wood: ShaderMaterial = SlipStage3D.shader_material(SlipStage3D.WOOD_SHADER)
	wood.set_shader_parameter("use_custom", false)
	var plain: StandardMaterial3D = StandardMaterial3D.new()
	plain.vertex_color_use_as_albedo = true
	plain.roughness = 0.9
	var felt_mat: StandardMaterial3D = plain.duplicate()
	felt_mat.albedo_color = LookPalette.felt(0)
	var dent_mat: StandardMaterial3D = plain.duplicate()
	dent_mat.albedo_color = LookPalette.socket(0)
	var shade: ShaderMaterial = SlipStage3D.shader_material(SlipStage3D.SHADOW_SHADER)
	var pad: float = SlipStage3D.FELT_PAD * 2.0
	_add(root, MeshKit.tray(W + pad, H + pad, SlipStage3D.RAIL, SlipStage3D.RAIL_TOP, -0.04 - SlipStage3D.BASE_H, 0), _tinted(wood, LookPalette.frame(), LookPalette.grain() * 1.4))
	_add(root, MeshKit.bed(W + pad, H + pad), felt_mat)
	for x: int in W:
		for z: int in H:
			_add(root, MeshKit.dent(0.78, 0.15, 0), dent_mat).position = Vector3(x + 0.5 - W * 0.5, 0.002, z + 0.5 - H * 0.5)
	for p: Array in PIECES:
		var dir: int = int(p[1])
		var length: int = int(p[2])
		var m: MeshInstance3D = _add(root, SlipStage3D._bar_mesh(length), _tinted(wood, LookPalette.body(dir, false), LookPalette.grain()))
		m.add_child(_part(SlipStage3D.face_mesh(length, dir), plain))
		_pieces.append(m)
		var foot: Vector2 = Vector2(length - SlipStage3D.GAP, 1.0 - SlipStage3D.GAP) * 0.5
		_shades.append(_add(root, MeshKit.soft_plate(foot, 0.16, SlipStage3D.SHADOW_SPREAD, 0), shade))
	_place()


static func _tinted(wood: ShaderMaterial, col: Color, grain: float) -> ShaderMaterial:
	var m: ShaderMaterial = wood.duplicate()
	m.set_shader_parameter("tint", col)
	m.set_shader_parameter("grain", grain)
	return m


static func _part(mesh: Mesh, mat: Material) -> MeshInstance3D:
	var m: MeshInstance3D = MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	return m


static func _add(root: Node3D, mesh: Mesh, mat: Material) -> MeshInstance3D:
	var m: MeshInstance3D = _part(mesh, mat)
	root.add_child(m)
	return m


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
		var at: Vector2 = c - Vector2(W, H) * 0.5
		_pieces[i].transform = Transform3D(basis, Vector3(at.x, 0.15 + drop, at.y))
		var on_felt: bool = absf(at.x) < W * 0.5 + 0.1 and absf(at.y) < H * 0.5 + 0.1
		_shades[i].visible = on_felt and sc > 0.05
		_shades[i].transform = Transform3D(basis, Vector3(at.x + 0.02, 0.006, at.y + 0.05))
