class_name SlipStage3D
extends SlipStage
## The wooden board: toy blocks on a felt tray inside a wooden frame, seen from a
## fixed orthographic camera. Rendered in its own SubViewport sized to the board area.
## Pieces are drawn with one MultiMesh per part, so the node count does not grow with the board.
## Taps and screen reader rects use the same maths as the camera (see project()).

## Camera tilt. Tall phones look down more steeply, which makes the board taller on screen.
const PITCH_MIN: float = 60.0
const PITCH_MAX: float = 76.0
## Space between the tray and the screen edge.
const EDGE: float = 12.0
## Space above and below it, for the shadow under the tray.
const EDGE_V: float = 30.0
const PIECE_H: float = 0.3
const GAP: float = 0.14
const PUCK_R: float = 0.38
const PUCK_H: float = 0.24
## The face of a round piece sits back a little, so the arrowhead stays on its flat top.
const PUCK_FACE: float = -0.045
const FELT_PAD: float = 0.1
const RAIL: float = 0.35
const RAIL_H: float = 0.28
const RAIL_TOP: float = RAIL_H - 0.04
const SHADOW_SPREAD: float = 0.17
const BASE_PAD: float = 0.45
const BASE_H: float = 0.22
const TAP_PLANE: float = 0.22
const YAW: Array[float] = [PI * 0.5, 0.0, -PI * 0.5, PI]
const MAX_PARTICLES: int = 64
const OUTLINE: float = 0.055
## Colours the wood shader can light a top edge with; in this order.
enum Rim { BLOCK, HINT, PREVIEW, FOCUS }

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
var _fill_light: DirectionalLight3D
var _env: Environment
var _overlay: Control
var _built: Vector2i = Vector2i(-1, -1)
var _built_world: int = -1

var _pitch: float = deg_to_rad(PITCH_MIN)
var _size: float = 10.0
var _cx: float = 0.0
var _cy: float = 0.0
var _k: float = 1.0

var _mat_wood: ShaderMaterial
var _mat_frame: ShaderMaterial
var _mat_plain: StandardMaterial3D
var _mat_felt: StandardMaterial3D
var _mat_socket: StandardMaterial3D
var _mat_outline: ShaderMaterial
var _mat_glow: StandardMaterial3D
var _mat_shadow: ShaderMaterial

var _bars: MmBatch
var _pucks: MmBatch
var _bar_outlines: MmBatch
var _puck_outlines: MmBatch
var _eyes: MmBatch
var _pupils: MmBatch
var _noses: MmBatch
var _chevrons: MmBatch
var _arrows: MmBatch
var _marks: Array[MmBatch] = []
var _shadows: MmBatch
var _tiles: MmBatch
var _sparks: MmBatch
var _puffs: MmBatch
var _dents: MmBatch
## Batches refilled every frame.
var _live: Array[MmBatch] = []
var _studs: MmBatch

var _p_pos: PackedVector3Array = PackedVector3Array()
var _p_vel: PackedVector3Array = PackedVector3Array()
var _p_life: PackedFloat32Array = PackedFloat32Array()
var _p_max: PackedFloat32Array = PackedFloat32Array()
var _p_size: PackedFloat32Array = PackedFloat32Array()
var _p_col: PackedColorArray = PackedColorArray()
var _p_gravity: PackedFloat32Array = PackedFloat32Array()
## 1 for a soft puff of dust, 0 for a wooden chip.
var _p_soft: PackedByteArray = PackedByteArray()
var _p_next: int = 0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _ripple_t: float = -1.0
## Time until the cleared board celebrates, or -1.
var _win_wait: float = -1.0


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
	_vp.transparent_bg = true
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
		_p_soft.append(0)
	layout()


# --- scene -----------------------------------------------------------------

func _build_env() -> void:
	_env = environment(Quality.fill_light(quality))
	var we: WorldEnvironment = WorldEnvironment.new()
	we.environment = _env
	_root.add_child(we)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.keep_aspect = Camera3D.KEEP_WIDTH
	_cam.near = 0.05
	_cam.far = 120.0
	_cam.current = true
	_root.add_child(_cam)
	_sun = light(BoardPalette.SUN_TURN, BoardPalette.SUN, BoardPalette.sun_energy())
	_root.add_child(_sun)
	if Quality.fill_light(quality):
		_fill_light = light(BoardPalette.FILL_TURN, BoardPalette.FILL, BoardPalette.fill_energy())
		_root.add_child(_fill_light)
	_board_root = Node3D.new()
	_root.add_child(_board_root)


## Ambient light only; the page colour shows through behind the tray.
static func environment(with_fill: bool) -> Environment:
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = BoardPalette.ambient()
	env.ambient_light_energy = BoardPalette.ambient_energy(with_fill)
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	return env


static func light(turn: Vector3, col: Color, energy: float) -> DirectionalLight3D:
	var l: DirectionalLight3D = DirectionalLight3D.new()
	l.rotation_degrees = turn
	l.light_color = col
	l.light_energy = energy
	l.shadow_enabled = false
	return l


## Painted, matte parts coloured by their vertex and instance colours.
static func painted(roughness: float) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = roughness
	m.metallic_specular = 0.25
	return m


func _build_materials() -> void:
	_mat_wood = shader_material(WOOD_SHADER)
	_mat_wood.set_shader_parameter("use_custom", true)
	_mat_frame = _mat_wood.duplicate()
	_mat_wood.set_shader_parameter("rims", PackedColorArray([Color.WHITE, Color("#fff1b8"), Tokens.c("text"), Tokens.c("primary")]))
	_mat_frame.set_shader_parameter("use_custom", false)
	_mat_plain = painted(0.8)
	_mat_felt = painted(1.0)
	_mat_socket = _mat_felt.duplicate()
	_mat_outline = shader_material(OUTLINE_SHADER)
	_mat_glow = StandardMaterial3D.new()
	_mat_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_glow.vertex_color_use_as_albedo = true
	_mat_glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_glow.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_shadow = shader_material(SHADOW_SHADER)
	_mat_shadow.set_shader_parameter("round_radius", PUCK_R)
	_mat_shadow.set_shader_parameter("shade", BoardPalette.shade())


static func shader_material(code: String) -> ShaderMaterial:
	var sh: Shader = Shader.new()
	sh.code = code
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = sh
	return m


func _build_batches() -> void:
	var cap: int = 160
	var detail: int = clampi(quality, 0, 2)
	# One unit-long bar serves every length: the shaders pull its two halves apart.
	var bar_mesh: ArrayMesh = MeshKit.bar(_bar_box(1), detail)
	var puck_mesh: ArrayMesh = MeshKit.puck(PUCK_R, PUCK_H, detail)
	_bars = MmBatch.new(bar_mesh, _mat_wood, cap, _root, "Bars")
	_pucks = MmBatch.new(puck_mesh, _mat_wood, 40, _root, "Pucks")
	_bar_outlines = MmBatch.new(MeshKit.bar_band(_bar_box(1), detail), _mat_outline, 12, _root, "BarOutlines")
	_puck_outlines = MmBatch.new(MeshKit.puck_band(PUCK_R, detail), _mat_outline, 12, _root, "PuckOutlines")
	var dome: Mesh = MeshKit.dome(detail)
	_eyes = MmBatch.new(dome, _mat_plain, cap * (4 if detail > 0 else 2), _root, "Eyes")
	# Below High both use the same dome, so they share one draw call.
	_pupils = _eyes if detail > 0 else MmBatch.new(MeshKit.dome(1), _mat_plain, cap * 2, _root, "Pupils")
	_noses = MmBatch.new(MeshKit.nose(), _mat_plain, cap, _root, "Noses")
	_chevrons = MmBatch.new(MeshKit.chevron(), _mat_plain, cap * 2, _root, "Chevrons")
	_arrows = MmBatch.new(MeshKit.turn_arrow(), _mat_plain, 40, _root, "Arrows")
	for d: int in 4:
		_marks.append(MmBatch.new(MeshKit.mark(d), _mat_plain, cap * 4, _root, "Marks%d" % d))
	var foot: Vector2 = Vector2.ONE * (1.0 - GAP) * 0.5
	_shadows = MmBatch.new(MeshKit.soft_plate(foot, 0.16, SHADOW_SPREAD, detail), _mat_shadow, cap, _root, "Shadows")
	_tiles = MmBatch.new(MeshKit.rounded_plate(0.62, 0.14, 0.01), _mat_glow, 40, _root, "PathTiles")
	_sparks = MmBatch.new(MeshKit.rounded_box(Vector3.ONE, 0.2, 1, 0.1), _mat_plain, MAX_PARTICLES, _root, "Sparks")
	_puffs = MmBatch.new(MeshKit.puff(), _mat_glow, MAX_PARTICLES, _root, "Puffs")
	_dents = MmBatch.new(MeshKit.dent(0.78, 0.15, detail), _mat_socket, 130, _board_root, "Dents")
	_studs = MmBatch.new(MeshKit.chamfer_cylinder(0.11, 0.06, 0.02, 16), _mat_plain, 4, _board_root, "Studs")
	_live = [_bars, _pucks, _bar_outlines, _puck_outlines, _eyes, _noses, _chevrons, _arrows, _shadows, _tiles]
	_live.append_array(_marks)
	if _pupils != _eyes:
		_live.append(_pupils)


static func _bar_box(length: int) -> Vector3:
	return Vector3(length - GAP, PIECE_H, 1.0 - GAP)


static func _bar_mesh(length: int) -> Mesh:
	return MeshKit.bar(_bar_box(length), 0)


## Eyes, arrowhead and chevrons of a bar baked into one mesh, for the home logo.
static func face_mesh(length: int, dir: int) -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top: float = PIECE_H * 0.5
	var hx: float = (length - 1) * 0.5
	var ink: Color = BoardPalette.INK
	for s: float in [-1.0, 1.0]:
		MeshKit.append_tinted(st, MeshKit.dome(0), _eye_xf(hx, top, s, 1.0), BoardPalette.EYE)
		MeshKit.append_tinted(st, MeshKit.dome(1), _pupil_xf(hx, top, s), ink)
	MeshKit.append_tinted(st, MeshKit.nose(), _nose_xf(hx, top), ink)
	for i: int in range(1, length):
		MeshKit.append_tinted(st, MeshKit.chevron(), Transform3D(Basis.IDENTITY, Vector3(hx - i, top - 0.005, 0)), _chevron_colour(LookPalette.body(dir, false)))
	return st.commit()


static func _eye_xf(hx: float, top: float, side: float, open: float) -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3(0.105 * open, 0.04, 0.09)), Vector3(hx - 0.07, top - 0.002, 0.155 * side))


static func _pupil_xf(hx: float, top: float, side: float) -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3(0.054, 0.025, 0.05)), Vector3(hx - 0.035, top + 0.026, 0.155 * side))


static func _nose_xf(hx: float, top: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(hx + 0.265, top - 0.005, 0))


static func _chevron_colour(body: Color) -> Color:
	return BoardPalette.INK.lerp(body, 0.18)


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
	felt.mesh = MeshKit.bed(w + FELT_PAD * 2.0, h + FELT_PAD * 2.0)
	felt.material_override = _mat_felt
	_mat_felt.albedo_color = LookPalette.felt(world)
	_board_root.add_child(felt)
	var bed: Vector2 = Vector2(w, h) + Vector2.ONE * FELT_PAD * 2.0
	var frame: MeshInstance3D = MeshInstance3D.new()
	frame.name = "Frame"
	frame.mesh = MeshKit.tray(bed.x, bed.y, RAIL, RAIL_TOP, -0.04 - BASE_H, clampi(quality, 0, 2))
	frame.material_override = _mat_frame
	frame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_board_root.add_child(frame)
	# Soft shade on the table under the front of the tray.
	var under: MeshInstance3D = MeshInstance3D.new()
	under.name = "Ground"
	under.mesh = MeshKit.soft_plate(bed * 0.5 + Vector2(RAIL - 0.12, RAIL), 0.34, 0.22, 0)
	under.position = Vector3(0, -0.06 - BASE_H, 0.16)
	under.material_override = _mat_shadow
	_board_root.add_child(under)
	_mat_frame.set_shader_parameter("tint", LookPalette.frame())
	_mat_frame.set_shader_parameter("grain", LookPalette.grain() * 1.4)
	_dents.begin()
	var sock: Color = LookPalette.socket(world)
	for y: int in h:
		for x: int in w:
			_dents.add(Transform3D(Basis.IDENTITY, _cell_pos(Vector2(x + 0.5, y + 0.5)) + Vector3(0, 0.002, 0)), sock)
	_dents.commit()
	var xr: float = bed.x * 0.5 + RAIL * 0.5 - 0.02
	var zr: float = bed.y * 0.5 + RAIL * 0.5 - 0.02
	_studs.begin()
	if str(LookPalette.look.get("frame", "plain")) == "brass":
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				_studs.add(Transform3D(Basis.IDENTITY, Vector3(sx * xr, RAIL_TOP + 0.02, sz * zr)), LookPalette.BRASS)
	_studs.commit()


# --- layout and mapping ------------------------------------------------------

func layout() -> void:
	var board: SlipBoard = view.board
	if board == null or _board_root == null or _overlay == null:
		return
	if _built != Vector2i(board.w, board.h) or _built_world != view.world:
		_build_board(board.w, board.h, view.world)
	var vw: float = maxf(size.x, 1.0)
	var vh: float = maxf(size.y, 1.0)
	var room: Vector2 = Vector2(maxf(vw - EDGE * 2.0, 1.0), maxf(vh - EDGE_V * 2.0, 1.0))
	var units: Rect2 = Rect2()
	for deg: int in range(int(PITCH_MAX), int(PITCH_MIN) - 1, -1):
		_pitch = deg_to_rad(deg)
		units = _tray_units(board)
		if units.size.y * room.x <= units.size.x * room.y:
			break
	_cx = units.get_center().x
	_cy = units.get_center().y
	_k = minf(room.x / units.size.x, room.y / units.size.y)
	_size = vw / _k
	_cam.size = _size
	# Drawn a little past the board area, so the shadow under the tray is not cut off.
	_container.offset_top = -EDGE_V
	_container.offset_bottom = EDGE_V
	var basis: Basis = Basis(Vector3.RIGHT, -_pitch)
	_cam_basis = basis
	_cam.transform = Transform3D(basis, Vector3(_cx, 0, 0) + basis.y * _cy + basis.z * 40.0)
	_overlay.queue_redraw()


## The whole tray in camera-plane units.
func _tray_units(board: SlipBoard) -> Rect2:
	var hw: float = board.w * 0.5 + BASE_PAD
	var hd: float = board.h * 0.5 + BASE_PAD
	var r: Rect2 = Rect2(_screen_units(Vector3.ZERO), Vector2.ZERO)
	for x: float in [-hw, hw]:
		for z: float in [-hd, hd]:
			for y: float in [-0.04 - BASE_H, RAIL_H + 0.1]:
				r = r.expand(_screen_units(Vector3(x, y, z)))
	return r


## World point to camera-plane units (x right, y up), before centring.
func _screen_units(p: Vector3) -> Vector2:
	return Vector2(p.x, p.y * cos(_pitch) - p.z * sin(_pitch))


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
	var z: float = (TAP_PLANE * cos(_pitch) - sy) / sin(_pitch)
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


func frame_rect() -> Rect2:
	var b: SlipBoard = view.board
	var out: Vector2 = Vector2.ONE * BASE_PAD
	return _rect_of(-out, Vector2(b.w, b.h) + out, -0.04 - BASE_H, RAIL_TOP)


func cell_px() -> float:
	return _k


# --- effects ---------------------------------------------------------------

func is_busy() -> bool:
	return _ripple_t >= 0.0 or _win_wait >= 0.0


## Colour of dust off the frame and felt.
func _dust() -> Color:
	return LookPalette.frame().lerp(Color("#fff3dc"), 0.45)


## A breath of dust where the piece was standing.
func on_left(bar: SlipBar, _path: Array[Vector2i]) -> void:
	if Tokens.reduce_motion:
		return
	var d: Vector2 = Vector2(SlipBar.DIRS[bar.dir])
	var tail: Vector2 = Vector2(bar.head) + Vector2(0.5, 0.5) - d * (bar.length - 0.5)
	_burst(_cell_pos(tail, 0.06), 3, _dust(), Vector3(-d.x, 0.3, -d.y), 1.0, 0.11, 0.35, 0.0, true)


## The piece tips over the frame: dust from the rail and a few chips of its paint.
## run is how far it slid, so long runs land with more weight.
func _release(at: Vector3, dir: int, spin: bool, run: float) -> void:
	var d: Vector2 = Vector2(SlipBar.DIRS[dir])
	var weight: float = clampf(run / 6.0, 0.7, 1.4)
	var ahead: Vector3 = Vector3(d.x, 0.7, d.y)
	_burst(at, roundi(6.0 * weight), _dust(), ahead, 1.5 * weight, 0.13, 0.45, 0.4, true)
	_burst(at, roundi(5.0 * weight), LookPalette.body(dir, spin), ahead, 2.4 * weight, 0.09, 0.5, 4.0)


func on_contact(bar: SlipBar, _blocker: SlipBar) -> void:
	if Tokens.reduce_motion or not Quality.bump_dust(quality):
		return
	var d: Vector2 = Vector2(SlipBar.DIRS[bar.dir])
	var reach: float = BarMotion.lunge(view.board.exit_path(bar).find(SlipDescribe.block_cell(view.board, view.board.bars.find(bar))))
	var at: Vector3 = _cell_pos(Vector2(bar.head) + Vector2(0.5, 0.5) + d * (0.45 + reach), 0.24)
	_burst(at, 5, _dust(), Vector3(-d.x * 0.4, 1.0, -d.y * 0.4), 1.1, 0.12, 0.4, 0.0, true)


## The last piece leaves first, then the empty board celebrates.
func on_win() -> void:
	if Tokens.reduce_motion:
		return
	_win_wait = BarMotion.slide_time(false)


## Paint chips and dust all around the cleared board.
func _celebrate() -> void:
	_ripple_t = 0.0
	var b: SlipBoard = view.board
	var half: Vector2 = Vector2(b.w, b.h) * 0.5
	var k: int = 0
	for spot: Vector2 in [Vector2(-1, -1), Vector2(0, -1), Vector2(1, -1), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1), Vector2(-1, 1), Vector2(-1, 0)]:
		var at: Vector3 = Vector3(spot.x * half.x, 0.3, spot.y * half.y)
		var inward: Vector3 = Vector3(-spot.x * 0.5, 1.6, -spot.y * 0.5)
		_burst(at, 5, BoardPalette.PIECES[k % 4].lightened(LookPalette.LIFT), inward, 4.4, 0.15, 0.9, 5.5)
		_burst(at, 2, Color("#fff0c4"), inward, 1.2, 0.2, 0.7, 0.0, true)
		k += 1
	_burst(Vector3(0, 0.4, 0), 8, LookPalette.BRASS, Vector3.UP, 4.8, 0.13, 0.9, 5.5)


func _burst(at: Vector3, count: int, col: Color, dir: Vector3, speed: float, sz: float, life: float, gravity: float, soft: bool = false) -> void:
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
		_p_soft[k] = 1 if soft else 0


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
	if _win_wait >= 0.0:
		_win_wait -= delta
		if _win_wait < 0.0:
			_celebrate()
	if _ripple_t >= 0.0:
		_ripple_t += delta
		if _ripple_t > 0.8:
			_ripple_t = -1.0
	_cam.h_offset = shake.x
	_cam.v_offset = shake.y
	_cam.basis = _cam_basis * Basis(Vector3.BACK, shake.z)
	var dim: float = BarMotion.dim(view._lost_t, Tokens.reduce_motion)
	_sun.light_energy = BoardPalette.sun_energy() * (1.0 - dim * 1.1)
	if _fill_light != null:
		_fill_light.light_energy = BoardPalette.fill_energy() * (1.0 - dim)
	_env.ambient_light_energy = BoardPalette.ambient_energy(_fill_light != null) * (1.0 - dim * 0.9)
	_fill()
	_step_particles(delta)
	_overlay.queue_redraw()


func _fill() -> void:
	var v: SlipView = view
	var board: SlipBoard = v.board
	var reduce: bool = Tokens.reduce_motion
	var idle: bool = Quality.idle_motion(quality)
	var aid: bool = bool(Save.get_value("aid", false))
	for b: MmBatch in _live:
		b.begin()
	var focus_bar: SlipBar = v.focused_bar()
	var ripple: float = 0.0
	if _ripple_t >= 0.0:
		ripple = sin(_ripple_t / 0.8 * PI) * 0.03
	var stopper: SlipBar = null
	if v._preview != null and board.bars.has(v._preview):
		var s_at: int = SlipDescribe.blocker(board, board.bars.find(v._preview))
		stopper = board.bars[s_at] if s_at >= 0 else null
	for k: int in board.bars.size():
		var bar: SlipBar = board.bars[k]
		var d: Vector2 = Vector2(SlipBar.DIRS[bar.dir])
		var off: Vector2 = Vector2.ZERO
		var along: float = 1.0
		var squint: bool = false
		if v._bumped.has(bar):
			var e: Dictionary = v._bumped[bar]
			var bt: float = float(e["t"])
			off += d * BarMotion.bump_offset(bt, int(e["gap"]), reduce)
			squint = true
			along *= _squash(bt - BarMotion.CONTACT, reduce)
		var block_glow: float = 0.0
		if v._shaken.has(bar):
			var e2: Dictionary = v._shaken[bar]
			var st2: float = float(e2["t"])
			off += Vector2(SlipBar.DIRS[int(e2["dir"])]) * BarMotion.shake(st2, reduce)
			block_glow = BarMotion.block_glow(st2, reduce)
			squint = squint or (st2 >= 0.0 and st2 < SlipView.SQUINT)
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
		var outline: Color = Color(0, 0, 0, 0)
		var width: float = OUTLINE
		var rim: int = Rim.BLOCK
		var lit: float = 0.0
		if block_glow > 0.0:
			outline = Tokens.c("danger")
			width = OUTLINE * (0.4 + 0.9 * block_glow)
			lit = block_glow
		elif bar == stopper or (v.lost_blocker == bar and v._lost_t >= 0.0):
			outline = Tokens.c("danger")
			lit = 0.8
		elif bar == v._hint:
			outline = Tokens.c("gold")
			rim = Rim.HINT
			lit = 0.8 if reduce else 0.6 + 0.4 * sin(v._time * 5.0)
		elif bar == v._preview:
			outline = Tokens.c("text")
		elif focus_bar != null and focus_bar == bar:
			outline = Tokens.c("primary")
			rim = Rim.FOCUS
			lit = 0.6
		elif v._guide and bar == v.pointer_target():
			outline = Tokens.c("primary")
			lit = 0.4 if reduce else 0.4 + 0.3 * sin(v._time * 4.0)
		_add_piece(bar.dir, bar.length, bar.spin, xf, col, blink, squint, aid, sc, lit, rim)
		if outline.a > 0.0:
			_add_outline(bar.length, bar.spin, xf, outline, width)
	if v._preview != null and board.bars.has(v._preview):
		_add_path(v._preview)
	if v._flash_t >= 0.0:
		var a: float = 0.55 * (1.0 - v._flash_t / SlipView.FLASH)
		for c: Vector2i in v._flash_cells:
			_tiles.add(Transform3D(Basis.IDENTITY, _cell_pos(Vector2(c) + Vector2(0.5, 0.5), 0.004)), Color(Tokens.c("danger"), a))
	for e3: Dictionary in v._leaving:
		_add_leaving(e3, reduce, aid)
	for b2: MmBatch in _live:
		b2.commit()


## Squash along the motion axis just after contact, volume kept by the caller.
static func _squash(since: float, reduce: bool) -> float:
	if reduce or since <= 0.0 or since >= 0.12:
		return 1.0
	return 1.0 - 0.12 * sin(since / 0.12 * PI)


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


func _add_piece(dir: int, length: int, spin: bool, xf: Transform3D, col: Color, blink: float, squint: bool, aid: bool, sc: float, lit: float = 0.0, rim: int = Rim.BLOCK, ghost: float = 0.0) -> void:
	if sc <= 0.001:
		return
	var stretch: float = 0.0 if spin else (length - 1) * 0.5
	(_pucks if spin else _bars).add(xf, col, Color(LookPalette.piece_grain() * (1.0 - ghost), lit, stretch, rim))
	var top: float = (PUCK_H if spin else PIECE_H) * 0.5
	var hx: float = PUCK_FACE if spin else (length - 1) * 0.5
	var ink: Color = BoardPalette.INK
	var eye: Color = BoardPalette.EYE
	if ghost > 0.0:
		ink = ink.lerp(col, ghost)
		eye = eye.lerp(col, ghost)
	for s: float in [-1.0, 1.0]:
		if squint:
			_pupils.add(xf * Transform3D(Basis.from_scale(Vector3(0.025, 0.018, 0.08)), Vector3(hx - 0.06, top, 0.155 * s)), ink)
			continue
		_eyes.add(xf * _eye_xf(hx, top, s, 1.0 - 0.9 * blink), eye)
		if blink < 0.6:
			_pupils.add(xf * _pupil_xf(hx, top, s), ink)
	_noses.add(xf * _nose_xf(hx, top), ink)
	if spin:
		_arrows.add(xf * Transform3D(Basis.IDENTITY, Vector3(0, top - 0.005, 0)), Color(ink, 1.0).lerp(col, 0.35))
	else:
		for i: int in range(1, length):
			_chevrons.add(xf * Transform3D(Basis.IDENTITY, Vector3(hx - i, top - 0.005, 0)), ink.lerp(col, 0.18))
	if aid:
		var mark_col: Color = ink.lerp(col, 0.25)
		if spin:
			_marks[dir].add(xf * Transform3D(Basis.from_scale(Vector3(0.9, 1.0, 0.9)), Vector3(-0.15, top - 0.005, 0.0)), mark_col)
		else:
			for sx: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					_marks[dir].add(xf * Transform3D(Basis.IDENTITY, Vector3(((length - GAP) * 0.5 - 0.145) * sx, top - 0.005, 0.285 * sz)), mark_col)
	var foot: Vector3 = xf.origin
	var height: float = foot.y - (PUCK_H if spin else PIECE_H) * 0.5
	var fade: float = clampf(1.0 - height * 2.5, 0.2, 1.0)
	var sh: Basis = Basis(Vector3.UP, YAW[dir]) * Basis.from_scale(Vector3(sc, 1.0, sc))
	_shadows.add(Transform3D(sh, Vector3(foot.x + 0.02, 0.006, foot.z + 0.05)), Color(1, 1, 1, fade * (1.0 - ghost)), Color(0.0, 1.0 if spin else 0.0, stretch, 0.0))


func _add_outline(length: int, spin: bool, xf: Transform3D, col: Color, width: float = OUTLINE) -> void:
	var top: float = (PUCK_H if spin else PIECE_H) * 0.5
	(_puck_outlines if spin else _bar_outlines).add(xf.translated_local(Vector3(0, top - 0.04, 0)), col, Color(0.0, width, 0.0 if spin else (length - 1) * 0.5, 0.0))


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
	if reduce:
		var gone: float = 1.0 - BarMotion.slide_alpha(t, true)
		var still: Transform3D = _body_xf(head, dir, length, spin, Vector2.ZERO, 1.0, 1.0, 1.0, 0.0, 0.0)
		_add_piece(dir, length, spin, still, LookPalette.body(dir, spin).lerp(LookPalette.socket(view.world), gone), 0.0, false, aid, 1.0, 0.0, Rim.BLOCK, gone)
		return
	var run: float = float(e["travel"])
	var travel: float = run + 0.4
	var dist: float = BarMotion.slide_offset(t, travel, false)
	var d: Vector2 = Vector2(SlipBar.DIRS[dir])
	var board: SlipBoard = view.board
	var tail: Vector2 = Vector2(head) - d * (length - 1)
	var cpos: Vector2 = (Vector2(head) + tail) * 0.5 + Vector2(0.5, 0.5)
	var room: float = [cpos.y, board.w - cpos.x, board.h - cpos.y, cpos.x][dir]
	var half_len: float = 0.5 if spin else length * 0.5
	var front_over: float = dist + half_len - room - FELT_PAD
	var lift: float = (RAIL_H + 0.02) * clampf(front_over / 0.35, 0.0, 1.0)
	var over: float = maxf(dist - room - FELT_PAD - RAIL, 0.0)
	var drop: float = 0.0
	var tilt: float = 0.0
	if over > 0.0:
		drop = -over * over * 0.6
		tilt = clampf(over * 0.8, 0.0, 1.1)
		if not bool(e.get("knock", false)):
			e["knock"] = true
			Sfx.play("knock")
			_release(_cell_pos(cpos + d * (room + FELT_PAD + RAIL * 0.5), RAIL_TOP), dir, spin, run)
	var sc: float = clampf(BarMotion.slide_alpha(t, false, run) * 1.5, 0.0, 1.0)
	var st: float = BarMotion.slide_stretch(t, false)
	var xf: Transform3D = _body_xf(head, dir, length, spin, d * dist, st * sc, sc * BarMotion.punch(t, false), sc / sqrt(maxf(st, 0.01)), lift + drop, 0.0, tilt)
	_add_piece(dir, length, spin, xf, LookPalette.body(dir, spin), 0.0, false, aid, sc)


func _step_particles(delta: float) -> void:
	_sparks.begin()
	_puffs.begin()
	var facing: Basis = _cam_basis * Basis(Vector3.RIGHT, PI * 0.5)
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
		if _p_soft[i] == 1:
			_p_vel[i] = vel * (1.0 - minf(delta * 4.0, 0.5))
			var wide: float = _p_size[i] * (0.7 + 1.5 * u)
			_puffs.add(Transform3D(facing * Basis.from_scale(Vector3.ONE * wide), _p_pos[i]), Color(_p_col[i], 0.6 * (1.0 - u) * (1.0 - u)))
			continue
		var s: float = _p_size[i] * (1.0 - u * u)
		var rot: Basis = Basis(Vector3(0.3, 1.0, 0.2).normalized(), _p_life[i] * 7.0 + i)
		_sparks.add(Transform3D(rot * Basis.from_scale(Vector3(s, s * 0.5, s)), _p_pos[i]), _p_col[i])
	_sparks.commit()
	_puffs.commit()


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


## Custom data of a piece: x grain, y light on its top edge, z half the extra length of a bar,
## w the Rim colour of that light.
const WOOD_SHADER: String = """
shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;

uniform vec4 tint : source_color = vec4(1.0);
uniform float grain = 0.0;
uniform bool use_custom = true;
uniform vec3 rims[4] : source_color;
varying float grain_amount;
varying flat vec4 rim_light;

void vertex() {
	grain_amount = grain;
	rim_light = vec4(0.0);
	if (use_custom) {
		grain_amount = INSTANCE_CUSTOM.x;
		rim_light = vec4(rims[int(INSTANCE_CUSTOM.w + 0.5)], INSTANCE_CUSTOM.y);
		float pull = sign(VERTEX.x) * INSTANCE_CUSTOM.z;
		VERTEX.x += pull;
		UV.x += pull;
	}
}

void fragment() {
	float wave = UV.y + 0.05 * sin(UV.x * 2.3 + UV.y * 4.0);
	float g = sin(wave * 34.0 + sin(UV.x * 0.9) * 1.5) * 0.5 + 0.5;
	g = smoothstep(0.55, 1.0, g) * (0.6 + 0.4 * sin(UV.x * 5.0 + wave * 9.0));
	vec3 base = COLOR.rgb * tint.rgb;
	float lit = rim_light.a * max(COLOR.a, 0.2);
	ALBEDO = mix(base * (1.0 - grain_amount * g), rim_light.rgb, lit);
	ROUGHNESS = 0.86;
	SPECULAR = 0.25;
}
"""

## Ring around a piece just below its top. Custom data: y width in cells, z as above.
const OUTLINE_SHADER: String = """
shader_type spatial;
render_mode unshaded, cull_disabled;

void vertex() {
	VERTEX.x += sign(VERTEX.x) * INSTANCE_CUSTOM.z;
	VERTEX.xz += NORMAL.xz * INSTANCE_CUSTOM.y * UV.x;
}

void fragment() {
	ALBEDO = COLOR.rgb;
}
"""

## Soft contact shade. Custom data: y 1 for a round piece, z as above.
const SHADOW_SHADER: String = """
shader_type spatial;
render_mode unshaded, depth_draw_never;
uniform float round_radius = 0.38;
uniform vec4 shade : source_color = vec4(0.0, 0.0, 0.0, 0.5);

void vertex() {
	vec2 circle = normalize(VERTEX.xz) * (round_radius + UV.x);
	VERTEX.x += sign(VERTEX.x) * INSTANCE_CUSTOM.z;
	VERTEX.xz = mix(VERTEX.xz, circle, INSTANCE_CUSTOM.y);
}

void fragment() {
	ALBEDO = shade.rgb;
	ALPHA = shade.a * COLOR.a;
}
"""
