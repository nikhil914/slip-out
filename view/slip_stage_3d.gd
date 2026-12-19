class_name SlipStage3D
extends SlipStage
## The wooden board: toy blocks on a felt tray inside a wooden frame, seen from a
## fixed orthographic camera. Rendered in its own SubViewport sized to the board area.
## Pieces are drawn with one MultiMesh per part, so the node count does not grow with the board.
## Taps and screen reader rects use the same maths as the camera (see project()).

const PITCH: float = deg_to_rad(60.0)
const PIECE_H: float = 0.3
const GAP: float = 0.14
const PUCK_R: float = 0.38
const PUCK_H: float = 0.24
const FELT_PAD: float = 0.1
const RAIL: float = 0.35
const RAIL_H: float = 0.28
const BASE_PAD: float = 0.45
const BASE_H: float = 0.22
const TAP_PLANE: float = 0.22
const YAW: Array[float] = [PI * 0.5, 0.0, -PI * 0.5, PI]
const MAX_PARTICLES: int = 64
const OUTLINE_KINDS: int = 4

var quality: int = Quality.Level.HIGH
## Camera shake from the effects clock: x, y in board units, z roll in radians.
var shake: Vector3 = Vector3.ZERO
var _cam_basis: Basis = Basis.IDENTITY

var _container: SubViewportContainer
var _vp: SubViewport
var _root: Node3D
var _board_root: Node3D
var _cam: Camera3D
var _sun: DirectionalLight3D
var _env: Environment
var _overlay: Control
var _built: Vector2i = Vector2i(-1, -1)
var _built_world: int = -1
var _sun_energy: float = 0.95
var _ambient: float = 0.5

var _size: float = 10.0
var _cx: float = 0.0
var _cy: float = 0.0
var _k: float = 1.0

var _mat_wood: ShaderMaterial
var _mat_frame: ShaderMaterial
var _mat_plain: StandardMaterial3D
var _mat_felt: StandardMaterial3D
var _mat_socket: StandardMaterial3D
var _mat_outline: StandardMaterial3D
var _mat_glow: StandardMaterial3D
var _mat_shadow: StandardMaterial3D

var _bodies: Array[MmBatch] = []
var _outlines: Array[MmBatch] = []
var _eyes: MmBatch
var _pupils: MmBatch
var _noses: MmBatch
var _chevrons: MmBatch
var _arrows: MmBatch
var _marks: Array[MmBatch] = []
var _shadows: MmBatch
var _tiles: MmBatch
var _sparks: MmBatch
var _dents: MmBatch
var _studs: MmBatch

var _p_pos: PackedVector3Array = PackedVector3Array()
var _p_vel: PackedVector3Array = PackedVector3Array()
var _p_life: PackedFloat32Array = PackedFloat32Array()
var _p_max: PackedFloat32Array = PackedFloat32Array()
var _p_size: PackedFloat32Array = PackedFloat32Array()
var _p_col: PackedColorArray = PackedColorArray()
var _p_gravity: PackedFloat32Array = PackedFloat32Array()
var _p_next: int = 0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _ripple_t: float = -1.0


func _init(owner_view: SlipView, level: int = Quality.Level.HIGH) -> void:
	super(owner_view)
	quality = level
	_rng.seed = 11


func is_3d() -> bool:
	return true


func _ready() -> void:
	_container = SubViewportContainer.new()
	_container.stretch = true
	_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_container.focus_mode = Control.FOCUS_NONE
	_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_container)
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.handle_input_locally = false
	_vp.gui_disable_input = true
	_vp.disable_3d = false
	_vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_vp.msaa_3d = Viewport.MSAA_2X if Quality.msaa(quality) else Viewport.MSAA_DISABLED
	# Compatibility in 4.6 scales the 3D buffer with bilinear filtering; UI is not affected.
	_vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	_vp.scaling_3d_scale = Quality.render_scale(quality)
	_vp.positional_shadow_atlas_size = 0
	_container.add_child(_vp)
	_root = Node3D.new()
	_vp.add_child(_root)
	_build_env()
	_build_materials()
	_build_batches()
	_overlay = Control.new()
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.draw.connect(_draw_overlay)
	add_child(_overlay)
	for i: int in MAX_PARTICLES:
		_p_pos.append(Vector3.ZERO)
		_p_vel.append(Vector3.ZERO)
		_p_life.append(-1.0)
		_p_max.append(1.0)
		_p_size.append(0.05)
		_p_col.append(Color.WHITE)
		_p_gravity.append(0.0)
	layout()


# --- scene -----------------------------------------------------------------

func _build_env() -> void:
	var we: WorldEnvironment = WorldEnvironment.new()
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Tokens.c("bg")
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color("#d9dde8")
	_ambient = 0.22 if not Tokens.dark else 0.26
	_env.ambient_light_energy = _ambient
	_env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	_env.glow_enabled = false
	we.environment = _env
	_root.add_child(we)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.keep_aspect = Camera3D.KEEP_WIDTH
	_cam.near = 0.05
	_cam.far = 120.0
	_cam.current = true
	_root.add_child(_cam)
	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-50.0, -35.0, 0.0)
	_sun.light_color = Color("#fff0d8")
	_sun_energy = 0.55 if not Tokens.dark else 0.58
	_sun.light_energy = _sun_energy
	_sun.shadow_enabled = Quality.shadows(quality)
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_sun.shadow_opacity = 0.7
	_sun.shadow_blur = 1.5
	_sun.shadow_bias = 0.03
	_root.add_child(_sun)
	_board_root = Node3D.new()
	_root.add_child(_board_root)


func _build_materials() -> void:
	var sh: Shader = Shader.new()
	sh.code = WOOD_SHADER
	_mat_wood = ShaderMaterial.new()
	_mat_wood.shader = sh
	_mat_wood.set_shader_parameter("use_custom", true)
	_mat_frame = ShaderMaterial.new()
	_mat_frame.shader = sh
	_mat_frame.set_shader_parameter("use_custom", false)
	_mat_plain = StandardMaterial3D.new()
	_mat_plain.vertex_color_use_as_albedo = true
	_mat_plain.roughness = 0.6
	_mat_plain.metallic_specular = 0.4
	_mat_plain.rim_enabled = true
	_mat_plain.rim = 0.15
	_mat_plain.rim_tint = 0.5
	_mat_felt = StandardMaterial3D.new()
	_mat_felt.roughness = 1.0
	_mat_felt.metallic_specular = 0.15
	_mat_socket = _mat_felt.duplicate()
	_mat_socket.vertex_color_use_as_albedo = true
	_mat_outline = StandardMaterial3D.new()
	_mat_outline.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_outline.vertex_color_use_as_albedo = true
	_mat_outline.cull_mode = BaseMaterial3D.CULL_FRONT
	_mat_glow = StandardMaterial3D.new()
	_mat_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_glow.vertex_color_use_as_albedo = true
	_mat_glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_glow.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_shadow = StandardMaterial3D.new()
	_mat_shadow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_shadow.vertex_color_use_as_albedo = true
	_mat_shadow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_shadow.albedo_texture = MeshKit.blob_texture()
	_mat_shadow.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED


func _build_batches() -> void:
	var cap: int = 160
	for length: int in [1, 2, 3]:
		_bodies.append(MmBatch.new(_bar_mesh(length), _mat_wood, cap, _root, "Bars%d" % length))
	_bodies.append(MmBatch.new(_puck_mesh(), _mat_wood, 40, _root, "Pucks"))
	for k: int in OUTLINE_KINDS:
		var m: Mesh = _puck_mesh() if k == 3 else _bar_mesh(k + 1)
		_outlines.append(MmBatch.new(m, _mat_outline, 12, _root, "Outline%d" % k))
	_eyes = MmBatch.new(MeshKit.ball(), _mat_plain, cap * 2, _root, "Eyes")
	_pupils = MmBatch.new(MeshKit.ball(), _mat_plain, cap * 2, _root, "Pupils")
	_noses = MmBatch.new(MeshKit.nose(), _mat_plain, cap, _root, "Noses")
	_chevrons = MmBatch.new(MeshKit.chevron(), _mat_plain, cap * 2, _root, "Chevrons")
	_arrows = MmBatch.new(MeshKit.turn_arrow(), _mat_plain, 40, _root, "Arrows")
	for d: int in 4:
		_marks.append(MmBatch.new(MeshKit.mark(d), _mat_plain, cap * 4, _root, "Marks%d" % d))
	_shadows = MmBatch.new(MeshKit.flat_quad(), _mat_shadow, cap, _root, "Shadows")
	_tiles = MmBatch.new(MeshKit.rounded_plate(0.62, 0.14, 0.01), _mat_glow, 40, _root, "PathTiles")
	_sparks = MmBatch.new(MeshKit.rounded_box(Vector3.ONE, 0.2, 1, 0.1), _mat_plain, MAX_PARTICLES, _root, "Sparks")
	_dents = MmBatch.new(MeshKit.rounded_plate(0.78, 0.12, 0.012), _mat_socket, 130, _board_root, "Dents")
	_studs = MmBatch.new(MeshKit.chamfer_cylinder(0.13, 0.06, 0.02, 16), _mat_plain, 4, _board_root, "Studs")


static func _bar_mesh(length: int) -> Mesh:
	return MeshKit.rounded_box(Vector3(length - GAP, PIECE_H, 1.0 - GAP), 0.1, 2, 0.3)


static func _puck_mesh() -> Mesh:
	return MeshKit.chamfer_cylinder(PUCK_R, PUCK_H, 0.06, 24, 0.3)


## Felt, frame and sockets for a board size. Rebuilt only when the size or world changes.
func _build_board(w: int, h: int, world: int) -> void:
	_built = Vector2i(w, h)
	_built_world = world
	for c: Node in _board_root.get_children():
		if c != _dents.node and c != _studs.node:
			_board_root.remove_child(c)
			c.queue_free()
	var felt: MeshInstance3D = MeshInstance3D.new()
	felt.name = "Felt"
	felt.mesh = MeshKit.rounded_box(Vector3(w + FELT_PAD * 2.0, 0.04, h + FELT_PAD * 2.0), 0.08, 1, 0.0)
	felt.position = Vector3(0, -0.02, 0)
	felt.material_override = _mat_felt
	_mat_felt.albedo_color = LookPalette.felt(world)
	_board_root.add_child(felt)
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bw: float = w + BASE_PAD * 2.0
	var bh: float = h + BASE_PAD * 2.0
	st.append_from(MeshKit.rounded_box(Vector3(bw, BASE_H, bh), 0.12, 2, 0.35), 0, Transform3D(Basis.IDENTITY, Vector3(0, -0.04 - BASE_H * 0.5, 0)))
	var rail_y: float = -0.04 + RAIL_H * 0.5
	var zr: float = h * 0.5 + FELT_PAD + RAIL * 0.5
	var xr: float = w * 0.5 + FELT_PAD + RAIL * 0.5
	st.append_from(MeshKit.rounded_box(Vector3(bw, RAIL_H, RAIL), 0.1, 2, 0.3), 0, Transform3D(Basis.IDENTITY, Vector3(0, rail_y, -zr)))
	st.append_from(MeshKit.rounded_box(Vector3(bw, RAIL_H, RAIL), 0.1, 2, 0.3), 0, Transform3D(Basis.IDENTITY, Vector3(0, rail_y, zr)))
	st.append_from(MeshKit.rounded_box(Vector3(RAIL, RAIL_H, h + FELT_PAD * 2.0), 0.1, 2, 0.3), 0, Transform3D(Basis.IDENTITY, Vector3(-xr, rail_y, 0)))
	st.append_from(MeshKit.rounded_box(Vector3(RAIL, RAIL_H, h + FELT_PAD * 2.0), 0.1, 2, 0.3), 0, Transform3D(Basis.IDENTITY, Vector3(xr, rail_y, 0)))
	var frame: MeshInstance3D = MeshInstance3D.new()
	frame.name = "Frame"
	frame.mesh = st.commit()
	frame.material_override = _mat_frame
	frame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if Quality.shadows(quality) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_board_root.add_child(frame)
	_mat_frame.set_shader_parameter("tint", LookPalette.frame())
	_mat_frame.set_shader_parameter("grain", LookPalette.grain() * 1.4)
	_dents.begin()
	var sock: Color = LookPalette.socket(world)
	for y: int in h:
		for x: int in w:
			_dents.add(Transform3D(Basis.IDENTITY, _cell_pos(Vector2(x + 0.5, y + 0.5)) + Vector3(0, -0.006, 0)), sock)
	_dents.commit()
	_studs.begin()
	if str(LookPalette.look.get("frame", "plain")) == "brass":
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				_studs.add(Transform3D(Basis.IDENTITY, Vector3(sx * xr, rail_y + RAIL_H * 0.5 + 0.02, sz * zr)), LookPalette.BRASS)
	_studs.commit()
	_sun.directional_shadow_max_distance = 40.0 + h


# --- layout and mapping ------------------------------------------------------

func layout() -> void:
	var board: SlipBoard = view.board
	if board == null or _board_root == null or _overlay == null:
		return
	if _built != Vector2i(board.w, board.h) or _built_world != view.world:
		_build_board(board.w, board.h, view.world)
	var vw: float = maxf(size.x, 1.0)
	var vh: float = maxf(size.y, 1.0)
	var hw: float = board.w * 0.5 + BASE_PAD
	var hd: float = board.h * 0.5 + BASE_PAD
	var smin: Vector2 = Vector2(INF, INF)
	var smax: Vector2 = Vector2(-INF, -INF)
	for x: float in [-hw, hw]:
		for z: float in [-hd, hd]:
			for y: float in [-0.04 - BASE_H, RAIL_H + 0.1]:
				var s: Vector2 = _screen_units(Vector3(x, y, z))
				smin = smin.min(s)
				smax = smax.max(s)
	var span: Vector2 = smax - smin
	var pad: float = 1.03
	_size = maxf(span.x, span.y * vw / vh) * pad
	_cx = (smin.x + smax.x) * 0.5
	_cy = (smin.y + smax.y) * 0.5
	_k = vw / _size
	_cam.size = _size
	var basis: Basis = Basis(Vector3.RIGHT, -PITCH)
	_cam_basis = basis
	_cam.transform = Transform3D(basis, Vector3(_cx, 0, 0) + basis.y * _cy + basis.z * 40.0)
	_overlay.queue_redraw()


## World point to camera-plane units (x right, y up), before centring.
static func _screen_units(p: Vector3) -> Vector2:
	return Vector2(p.x, p.y * cos(PITCH) - p.z * sin(PITCH))


## World point to stage px. Same maths as the orthographic camera.
func project(p: Vector3) -> Vector2:
	var s: Vector2 = _screen_units(p)
	return Vector2(size.x * 0.5 + (s.x - _cx) * _k, size.y * 0.5 - (s.y - _cy) * _k)


## Board position in cells (0..w, 0..h) to world, at height y.
func _cell_pos(c: Vector2, y: float = 0.0) -> Vector3:
	return Vector3(c.x - view.board.w * 0.5, y, c.y - view.board.h * 0.5)


func to_cell(p: Vector2) -> Vector2:
	if view.board == null or _k <= 0.0:
		return Vector2(-1, -1)
	var sx: float = (p.x - size.x * 0.5) / _k + _cx
	var sy: float = (size.y * 0.5 - p.y) / _k + _cy
	var z: float = (TAP_PLANE * cos(PITCH) - sy) / sin(PITCH)
	return Vector2(sx + view.board.w * 0.5, z + view.board.h * 0.5)


func _rect_of(lo: Vector2, hi: Vector2, y0: float, y1: float) -> Rect2:
	var r: Rect2 = Rect2(project(_cell_pos(lo, y0)), Vector2.ZERO)
	for x: float in [lo.x, hi.x]:
		for z: float in [lo.y, hi.y]:
			for y: float in [y0, y1]:
				r = r.expand(project(_cell_pos(Vector2(x, z), y)))
	return r


## Top face of a cell, at the height of a piece.
func cell_rect(c: Vector2i) -> Rect2:
	return _rect_of(Vector2(c), Vector2(c) + Vector2.ONE, PIECE_H, PIECE_H)


func piece_rect(bar: SlipBar) -> Rect2:
	var lo: Vector2 = Vector2(bar.head)
	var hi: Vector2 = Vector2(bar.head)
	for c: Vector2i in bar.cells():
		lo = lo.min(Vector2(c))
		hi = hi.max(Vector2(c))
	var inset: float = GAP * 0.5
	return _rect_of(lo + Vector2(inset, inset), hi + Vector2.ONE - Vector2(inset, inset), 0.0, PIECE_H)


func board_rect() -> Rect2:
	var b: SlipBoard = view.board
	return _rect_of(Vector2.ZERO, Vector2(b.w, b.h), 0.0, PIECE_H)


func cell_px() -> float:
	return _k


# --- effects ---------------------------------------------------------------

func is_busy() -> bool:
	return _ripple_t >= 0.0


func on_left(bar: SlipBar, path: Array[Vector2i]) -> void:
	var edge: Vector2i = path[path.size() - 1] if not path.is_empty() else bar.head
	var d: Vector2 = Vector2(SlipBar.DIRS[bar.dir])
	var at: Vector3 = _cell_pos(Vector2(edge) + Vector2(0.5, 0.5) + d * 0.6, 0.15)
	var n: int = 3 if Tokens.reduce_motion else 8
	_burst(at, n, LookPalette.body(bar.dir, bar.spin), Vector3(d.x, 0.6, d.y), 2.2, 0.05, 0.45, 2.0)


func on_bump(bar: SlipBar, _blocker: SlipBar) -> void:
	var d: Vector2 = Vector2(SlipBar.DIRS[bar.dir])
	var at: Vector3 = _cell_pos(Vector2(bar.head) + Vector2(0.5, 0.5) + d * 0.5, 0.2)
	_burst(at, 0 if Tokens.reduce_motion else 4, Tokens.c("danger"), Vector3(0, 1, 0), 1.2, 0.035, 0.3, 3.0)


func on_win() -> void:
	if Tokens.reduce_motion:
		return
	_ripple_t = 0.0
	var b: SlipBoard = view.board
	for k: int in 4:
		_burst(_cell_pos(Vector2(b.w, b.h) * 0.5, 0.4), 10, BoardPalette.PIECES[k].lightened(LookPalette.LIFT), Vector3.UP, 5.0, 0.07, 1.0, 6.0)
	# Sparkles along the frame.
	var hw: float = b.w * 0.5 + FELT_PAD + RAIL * 0.5
	var hd: float = b.h * 0.5 + FELT_PAD + RAIL * 0.5
	for i: int in 10:
		var t: float = float(i) / 10.0
		var p: Vector3 = Vector3(lerpf(-hw, hw, t), RAIL_H, -hd if i % 2 == 0 else hd)
		_burst(p, 1, Tokens.c("gold"), Vector3.UP, 1.0, 0.04, 0.8, 0.5)


func _burst(at: Vector3, count: int, col: Color, dir: Vector3, speed: float, sz: float, life: float, gravity: float) -> void:
	var n: int = int(round(count * Quality.particle_share(quality)))
	for i: int in n:
		var k: int = _p_next
		_p_next = (_p_next + 1) % MAX_PARTICLES
		var spread: Vector3 = Vector3(_rng.randf_range(-1, 1), _rng.randf_range(0, 1), _rng.randf_range(-1, 1)) * 0.7
		_p_pos[k] = at
		_p_vel[k] = (dir.normalized() + spread).normalized() * speed * _rng.randf_range(0.5, 1.0)
		_p_life[k] = 0.0
		_p_max[k] = minf(life * _rng.randf_range(0.7, 1.0), 0.9)
		_p_size[k] = sz * _rng.randf_range(0.7, 1.3)
		_p_col[k] = col
		_p_gravity[k] = gravity


func live_particles() -> int:
	var n: int = 0
	for i: int in MAX_PARTICLES:
		if _p_life[i] >= 0.0:
			n += 1
	return n


# --- per frame -------------------------------------------------------------

func tick(delta: float) -> void:
	if _vp == null:
		return
	if _ripple_t >= 0.0:
		_ripple_t += delta
		if _ripple_t > 0.8:
			_ripple_t = -1.0
	_cam.h_offset = shake.x
	_cam.v_offset = shake.y
	_cam.basis = _cam_basis * Basis(Vector3.BACK, shake.z)
	var dim: float = BarMotion.dim(view._lost_t, Tokens.reduce_motion)
	_sun.light_energy = _sun_energy * (1.0 - dim * 1.1)
	_env.ambient_light_energy = _ambient * (1.0 - dim * 0.9)
	_fill()
	_step_particles(delta)
	_overlay.queue_redraw()


func _fill() -> void:
	var v: SlipView = view
	var board: SlipBoard = v.board
	var reduce: bool = Tokens.reduce_motion
	var idle: bool = Quality.idle_motion(quality)
	var aid: bool = bool(Save.get_value("aid", false))
	for b: MmBatch in _bodies:
		b.begin()
	for b2: MmBatch in _outlines:
		b2.begin()
	for b3: MmBatch in _marks:
		b3.begin()
	_eyes.begin()
	_pupils.begin()
	_noses.begin()
	_chevrons.begin()
	_arrows.begin()
	_shadows.begin()
	_tiles.begin()
	var focus_bar: SlipBar = v.focused_bar()
	var ripple: float = 0.0
	if _ripple_t >= 0.0:
		ripple = sin(_ripple_t / 0.8 * PI) * 0.03
	for k: int in board.bars.size():
		var bar: SlipBar = board.bars[k]
		var d: Vector2 = Vector2(SlipBar.DIRS[bar.dir])
		var side: Vector2 = Vector2(-d.y, d.x)
		var off: Vector2 = Vector2.ZERO
		var along: float = 1.0
		var squint: bool = false
		if v._bumped.has(bar):
			var e: Dictionary = v._bumped[bar]
			var bt: float = float(e["t"])
			off += d * BarMotion.bump_offset(bt, int(e["gap"]), reduce)
			squint = true
			along *= _squash(bt / BarMotion.BUMP, reduce)
		var shaken: bool = false
		if v._shaken.has(bar):
			var e2: Dictionary = v._shaken[bar]
			var st2: float = float(e2["t"])
			off += side * BarMotion.shake(st2, reduce)
			shaken = st2 < SlipView.SQUINT
			squint = squint or shaken
			along *= _squash(st2 / BarMotion.BUMP, reduce)
		var spin_a: float = 0.0
		if v._spun.has(bar):
			spin_a = BarMotion.spin_angle(float((v._spun[bar] as Dictionary)["t"]), reduce)
		var sc: float = BarMotion.pop_scale(v._pop_t, BarMotion.pop_delay(bar.head), reduce)
		var lift: float = 0.0
		if bar == v._press:
			lift = 0.06
		if bar == v._preview:
			sc *= 1.04
			lift = 0.06
		var breathe: float = 1.0
		if idle:
			breathe = 1.0 + 0.025 * sin(v._time * 2.2 + bar.head.x * 0.9 + bar.head.y * 1.3)
		var blink: float = 0.0 if reduce else BarMotion.blink(v._time, bar.head.x * 7 + bar.head.y * 13 + k)
		var xf: Transform3D = _body_xf(bar.head, bar.dir, bar.length, bar.spin, off, sc * along, sc * breathe, sc / sqrt(maxf(along, 0.01)), lift + ripple, -spin_a)
		var col: Color = LookPalette.body(bar.dir, bar.spin)
		_add_piece(bar.dir, bar.length, bar.spin, xf, col, blink, squint, aid, sc)
		var outline: Color = Color(0, 0, 0, 0)
		if shaken:
			outline = Tokens.c("danger")
		elif bar == v._hint:
			outline = Color(Tokens.c("gold"), 1.0)
			if not reduce:
				outline = outline.lerp(Color.WHITE, 0.25 + 0.25 * sin(v._time * 5.0))
		elif bar == v._preview:
			outline = Tokens.c("text")
		elif v.lost_blocker == bar and v._lost_t >= 0.0:
			outline = Tokens.c("danger")
		elif focus_bar != null and focus_bar == bar:
			outline = Tokens.c("primary")
		elif v._guide and bar == v.pointer_target():
			outline = Color(Tokens.c("primary"), 1.0).lerp(Color.WHITE, 0.0 if reduce else 0.3 + 0.3 * sin(v._time * 4.0))
		if outline.a > 0.0:
			_add_outline(bar.length, bar.spin, xf, outline)
	if v._preview != null and board.bars.has(v._preview):
		_add_path(v._preview)
	if v._flash_t >= 0.0:
		var a: float = 0.55 * (1.0 - v._flash_t / SlipView.FLASH)
		for c: Vector2i in v._flash_cells:
			_tiles.add(Transform3D(Basis.IDENTITY, _cell_pos(Vector2(c) + Vector2(0.5, 0.5), 0.004)), Color(Tokens.c("danger"), a))
	for e3: Dictionary in v._leaving:
		_add_leaving(e3, reduce, aid)
	for b4: MmBatch in _bodies:
		b4.commit()
	for b5: MmBatch in _outlines:
		b5.commit()
	for b6: MmBatch in _marks:
		b6.commit()
	_eyes.commit()
	_pupils.commit()
	_noses.commit()
	_chevrons.commit()
	_arrows.commit()
	_shadows.commit()
	_tiles.commit()


## Squash along the motion axis at the moment of contact, volume kept by the caller.
static func _squash(u: float, reduce: bool) -> float:
	if reduce or u <= 0.2 or u >= 0.55:
		return 1.0
	return 1.0 - 0.12 * sin((u - 0.2) / 0.35 * PI)


## Transform of a piece body. Mesh x runs along the piece, head at +x.
func _body_xf(head: Vector2i, dir: int, length: int, spin: bool, off: Vector2, s_along: float, s_up: float, s_side: float, lift: float, extra_yaw: float, tilt: float = 0.0) -> Transform3D:
	var tail: Vector2 = Vector2(head) - Vector2(SlipBar.DIRS[dir]) * (length - 1)
	var c: Vector2 = (Vector2(head) + tail) * 0.5 + Vector2(0.5, 0.5) + off
	var h: float = PUCK_H if spin else PIECE_H
	var basis: Basis = Basis(Vector3.UP, YAW[dir] + extra_yaw)
	if tilt != 0.0:
		basis = basis * Basis(Vector3.BACK, -tilt)
	basis = basis * Basis.from_scale(Vector3(s_along, s_up, s_side))
	return Transform3D(basis, _cell_pos(c, lift + h * 0.5 * s_up))


func _add_piece(dir: int, length: int, spin: bool, xf: Transform3D, col: Color, blink: float, squint: bool, aid: bool, sc: float) -> void:
	if sc <= 0.001:
		return
	var kind: int = 3 if spin else length - 1
	_bodies[kind].add(xf, col, LookPalette.grain())
	var top: float = (PUCK_H if spin else PIECE_H) * 0.5
	var hx: float = 0.0 if spin else (length - 1) * 0.5
	var ink: Color = BoardPalette.INK
	for s: float in [-1.0, 1.0]:
		var e: Vector3 = Vector3(hx - 0.06, top, 0.15 * s)
		if squint:
			_pupils.add(xf * Transform3D(Basis.from_scale(Vector3(0.025, 0.018, 0.075)), e + Vector3(0, 0.01, 0)), ink)
			continue
		var open: float = 1.0 - 0.9 * blink
		_eyes.add(xf * Transform3D(Basis.from_scale(Vector3(0.105 * open, 0.035, 0.085)), e), BoardPalette.EYE)
		if blink < 0.6:
			_pupils.add(xf * Transform3D(Basis.from_scale(Vector3(0.05, 0.03, 0.05)), e + Vector3(0.035, 0.02, 0)), ink)
	_noses.add(xf * Transform3D(Basis.IDENTITY, Vector3(hx + 0.27, top - 0.005, 0)), ink)
	if spin:
		_arrows.add(xf * Transform3D(Basis.IDENTITY, Vector3(0, top - 0.005, 0)), Color(ink, 1.0).lerp(col, 0.35))
	else:
		for i: int in range(1, length):
			_chevrons.add(xf * Transform3D(Basis.IDENTITY, Vector3(hx - i, top - 0.005, 0)), ink.lerp(col, 0.3))
	if aid:
		var mark_col: Color = col.darkened(0.45)
		var ex: float = 0.2 if spin else (length - GAP) * 0.5 - 0.17
		var ez: float = 0.2 if spin else 0.26
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				_marks[dir].add(xf * Transform3D(Basis.IDENTITY, Vector3(ex * sx, top - 0.005, ez * sz)), mark_col)
	var foot: Vector3 = xf.origin
	var height: float = foot.y - (PUCK_H if spin else PIECE_H) * 0.5
	var fade: float = clampf(1.0 - height * 2.5, 0.2, 1.0)
	var span: float = 1.0 if spin else float(length)
	var sh: Basis = Basis(Vector3.UP, YAW[dir]) * Basis.from_scale(Vector3(span * 1.05, 1.0, 1.05) * sc * fade)
	_shadows.add(Transform3D(sh, Vector3(foot.x, 0.004, foot.z + 0.04)), Color(1, 1, 1, 0.85 * fade))


func _add_outline(length: int, spin: bool, xf: Transform3D, col: Color) -> void:
	var kind: int = 3 if spin else length - 1
	var grow: Basis = Basis.from_scale(Vector3(1.0 + 0.12 / maxf(length, 1), 1.14, 1.14))
	_outlines[kind].add(Transform3D(xf.basis * grow, xf.origin), col)


func _add_path(bar: SlipBar) -> void:
	var board: SlipBoard = view.board
	var i: int = board.bars.find(bar)
	var block: Vector2i = SlipDescribe.block_cell(board, i)
	var clear: bool = block.x < 0
	var ok: Color = Tokens.c("success")
	var bad: Color = Tokens.c("danger")
	var pulse: float = 0.0 if Tokens.reduce_motion else 0.12 * sin(view._time * 6.0)
	for c: Vector2i in board.exit_path(bar):
		var p: Vector3 = _cell_pos(Vector2(c) + Vector2(0.5, 0.5), 0.004)
		if c == block:
			var other: SlipBar = board.bars[board.bar_at(c)]
			var oxf: Transform3D = _body_xf(other.head, other.dir, other.length, other.spin, Vector2.ZERO, 1.0, 1.0, 1.0, 0.0, 0.0)
			_add_outline(other.length, other.spin, oxf, bad)
			_marks[3].add(Transform3D(Basis.from_scale(Vector3(3.5, 2.0, 3.5)), p + Vector3(0, PIECE_H + 0.02, 0)), bad)
			return
		_tiles.add(Transform3D(Basis.IDENTITY, p), Color(ok if clear else bad, 0.55 + pulse))
	var d: Vector2 = Vector2(SlipBar.DIRS[bar.dir])
	var path: Array[Vector2i] = board.exit_path(bar)
	var last: Vector2i = path[path.size() - 1] if not path.is_empty() else bar.head
	var tip: Vector3 = _cell_pos(Vector2(last) + Vector2(0.5, 0.5) + d * 0.75, 0.0)
	_noses.add(Transform3D(Basis(Vector3.UP, YAW[bar.dir]) * Basis.from_scale(Vector3(1.6, 0.6, 1.6)), tip), ok)


## A piece sliding out: slides along its path, tips over the frame and drops away.
func _add_leaving(e: Dictionary, reduce: bool, aid: bool) -> void:
	var t: float = float(e["t"])
	var dir: int = int(e["dir"])
	var length: int = int(e["length"])
	var spin: bool = bool(e["spin"])
	var head: Vector2i = e["head"]
	var travel: float = float(e["travel"]) + (0.0 if reduce else 1.4)
	var dist: float = BarMotion.slide_offset(t, travel, reduce)
	var d: Vector2 = Vector2(SlipBar.DIRS[dir])
	var board: SlipBoard = view.board
	var tail: Vector2 = Vector2(head) - d * (length - 1)
	var cpos: Vector2 = (Vector2(head) + tail) * 0.5 + Vector2(0.5, 0.5)
	var room: float = [cpos.y, board.w - cpos.x, board.h - cpos.y, cpos.x][dir]
	var half_len: float = 0.5 if spin else length * 0.5
	var front_over: float = dist + half_len - room - FELT_PAD
	var lift: float = 0.0 if reduce else (RAIL_H + 0.02) * clampf(front_over / 0.35, 0.0, 1.0)
	var over: float = maxf(dist - room - FELT_PAD - RAIL, 0.0)
	var drop: float = 0.0
	var tilt: float = 0.0
	if not reduce and over > 0.0:
		drop = -over * over * 2.2
		tilt = clampf(over * 1.6, 0.0, 1.4)
		if not bool(e.get("knock", false)):
			e["knock"] = true
			Sfx.play("knock")
	var fade: float = BarMotion.slide_alpha(t, reduce)
	var sc: float = fade if reduce else clampf(fade * 1.5, 0.0, 1.0)
	var st: float = BarMotion.slide_stretch(t, reduce)
	var xf: Transform3D = _body_xf(head, dir, length, spin, d * dist, st * sc, sc, sc / sqrt(maxf(st, 0.01)), lift + drop, 0.0, tilt)
	_add_piece(dir, length, spin, xf, LookPalette.body(dir, spin), 0.0, false, aid, sc)


func _step_particles(delta: float) -> void:
	_sparks.begin()
	for i: int in MAX_PARTICLES:
		if _p_life[i] < 0.0:
			continue
		_p_life[i] += delta
		if _p_life[i] >= _p_max[i]:
			_p_life[i] = -1.0
			continue
		var vel: Vector3 = _p_vel[i]
		vel.y -= _p_gravity[i] * delta
		_p_vel[i] = vel
		_p_pos[i] += vel * delta
		var u: float = _p_life[i] / _p_max[i]
		var s: float = _p_size[i] * (1.0 - u * u)
		var rot: Basis = Basis(Vector3(0.3, 1.0, 0.2).normalized(), _p_life[i] * 7.0 + i)
		_sparks.add(Transform3D(rot * Basis.from_scale(Vector3(s, s * 0.5, s)), _p_pos[i]), _p_col[i])
	_sparks.commit()


func _draw_overlay() -> void:
	var target: SlipBar = view.pointer_target()
	if target == null:
		return
	var tail: Vector2 = Vector2(target.head) - Vector2(SlipBar.DIRS[target.dir]) * (target.length - 1)
	var c: Vector2 = project(_cell_pos((Vector2(target.head) + tail) * 0.5 + Vector2(0.5, 0.5), PIECE_H))
	var bob: float = 0.0 if Tokens.reduce_motion else sin(view._time * 4.0) * _k * 0.08
	Icon.hand(_overlay, c + Vector2(_k * 0.3, _k * 0.45 + bob), _k * 0.6, Tokens.c("text"))


## Node and material counts for the budget tests.
func node_count() -> int:
	return _root.find_children("*", "MeshInstance3D", true, false).size() + _root.find_children("*", "MultiMeshInstance3D", true, false).size()


func material_count() -> int:
	var seen: Dictionary = {}
	for n: Node in _root.find_children("*", "GeometryInstance3D", true, false):
		var g: GeometryInstance3D = n
		if g.material_override != null:
			seen[g.material_override] = true
	return seen.size()


const WOOD_SHADER: String = """
shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;

uniform vec4 tint : source_color = vec4(1.0);
uniform float grain = 0.0;
uniform bool use_custom = true;
varying vec3 local_pos;
varying float grain_amount;

void vertex() {
	local_pos = VERTEX;
	grain_amount = use_custom ? INSTANCE_CUSTOM.x : grain;
}

void fragment() {
	float wave = local_pos.z + 0.05 * sin(local_pos.x * 2.3 + local_pos.z * 4.0);
	float g = sin(wave * 34.0 + sin(local_pos.x * 0.9) * 1.5) * 0.5 + 0.5;
	g = smoothstep(0.55, 1.0, g) * (0.6 + 0.4 * sin(local_pos.x * 5.0 + wave * 9.0));
	vec3 base = COLOR.rgb * tint.rgb;
	ALBEDO = base * (1.0 - grain_amount * g);
	ROUGHNESS = 0.68;
	SPECULAR = 0.3;
	RIM = 0.15;
	RIM_TINT = 0.5;
}
"""
