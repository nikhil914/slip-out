extends Node
## Builds the launcher icon layers in icon/ and the Play graphics in docs/store/graphics/
## from the pictures in art/ and the meshes and colours of the 3D board.
## Run: xvfb-run godot --path . --rendering-driver opengl3 res://tools/store_art.tscn

const GRAPHICS: String = "res://docs/store/graphics/"
const PITCH: float = 62.0
const SCALE: int = 4
const RIGHT: int = 1
const FELT_WORLD: int = 0
## Board units across the icon layers. The block comes out about 49 dp wide; the guide asks for 48 to 66.
const ICON_SPAN: float = 1.9
const ICON_BLOCK: String = "res://art/icon-block.png"

var _wood: Shader
var _plain: StandardMaterial3D


func _ready() -> void:
	Tokens.dark = false
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(GRAPHICS))
	_wood = Shader.new()
	_wood.code = SlipStage3D.WOOD_SHADER
	_plain = StandardMaterial3D.new()
	_plain.vertex_color_use_as_albedo = true
	_plain.roughness = 0.6
	await _icon()
	await _feature()
	get_tree().quit()


# Icon -----------------------------------------------------------------------

func _icon() -> void:
	var back: Image = await _render(Vector2i(432, 432), ICON_SPAN, false, func(root: Node3D) -> void: _felt_grid(root))
	back.save_png("res://icon/background.png")
	# The launcher may crop everything outside the middle 264 px, so the block stays inside it.
	var front: Image = await _render(Vector2i(432, 432), ICON_SPAN, true, func(root: Node3D) -> void: _icon_shadow(root))
	_add_block(front, ICON_SPAN)
	front.save_png("res://icon/foreground.png")
	_monochrome().save_png("res://icon/monochrome.png")
	# Launchers show about the middle 288 px of the layers; the flat icons use the same crop.
	var span: float = ICON_SPAN * 288.0 / 432.0
	var full: Image = await _render(Vector2i(512, 512), span, false, func(root: Node3D) -> void:
		_felt_grid(root)
		_icon_shadow(root))
	_add_block(full, span)
	full.save_png(GRAPHICS + "icon-512.png")
	var small: Image = full.duplicate()
	small.resize(192, 192, Image.INTERPOLATE_LANCZOS)
	_round_corners(small, 36.0)
	small.save_png("res://icon/icon_192.png")


func _icon_shadow(root: Node3D) -> void:
	var shadow: StandardMaterial3D = StandardMaterial3D.new()
	shadow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shadow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shadow.albedo_texture = MeshKit.blob_texture()
	var quad: MeshInstance3D = _mesh(root, MeshKit.flat_quad(), shadow, Transform3D(Basis.from_scale(Vector3(1.3, 1.0, 1.3)), Vector3(0.03, 0.02, 0.12)))
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Puts the block picture in the middle of an icon layer that is span board units wide.
func _add_block(layer: Image, span: float) -> void:
	var block: Image = Image.load_from_file(ProjectSettings.globalize_path(ICON_BLOCK))
	block.convert(Image.FORMAT_RGBA8)
	var w: int = roundi(layer.get_width() / span * (1.0 - SlipStage3D.GAP))
	block.resize(w, roundi(float(w) * block.get_height() / block.get_width()), Image.INTERPOLATE_LANCZOS)
	layer.blend_rect(block, Rect2i(Vector2i.ZERO, block.get_size()), (layer.get_size() - block.get_size()) / 2)


## One-colour layer for themed icons: the block with its eyes and arrow cut out.
## Only the alpha counts, the launcher picks the colour.
func _monochrome() -> Image:
	var img: Image = Image.create_empty(432, 432, false, Image.FORMAT_RGBA8)
	var px: float = 432.0 / ICON_SPAN
	var half: float = (1.0 - SlipStage3D.GAP) * 0.5
	var nose: PackedVector2Array = PackedVector2Array([Vector2(0.37, 0.0), Vector2(0.18, 0.13), Vector2(0.18, -0.13)])
	for y: int in 432:
		for x: int in 432:
			var hits: int = 0
			for k: int in 16:
				var at: Vector2 = Vector2(x + (k % 4 + 0.5) / 4.0, y + (floorf(k / 4.0) + 0.5) / 4.0)
				var p: Vector2 = (at - Vector2(216, 216)) / px
				if _in_block(p, half) and not _in_eye(p) and not Geometry2D.is_point_in_polygon(p, nose):
					hits += 1
			img.set_pixel(x, y, Color(1, 1, 1, hits / 16.0))
	return img


func _in_block(p: Vector2, half: float) -> bool:
	var radius: float = 0.12
	var inner: Vector2 = Vector2.ONE * (half - radius)
	return p.distance_to(p.clamp(-inner, inner)) <= radius


## The white of an eye. The pupil stays filled.
func _in_eye(p: Vector2) -> bool:
	var e: Vector2 = Vector2(p.x + 0.08, absf(p.y) - 0.16)
	return (e / Vector2(0.125, 0.1)).length() <= 1.0 and (e - Vector2(0.04, 0.0)).length() > 0.06


func _felt_grid(root: Node3D) -> void:
	var felt: MeshInstance3D = _mesh(root, MeshKit.flat_quad(), _flat(Color("#1f9d74")), Transform3D(Basis.from_scale(Vector3(14, 1, 14)), Vector3.ZERO))
	felt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for x: int in range(-4, 4):
		for z: int in range(-3, 4):
			_mesh(root, _socket(0.8), _flat(Color("#178562")), Transform3D(Basis.IDENTITY, Vector3(x, 0.0, z)))


func _round_corners(img: Image, radius: float) -> void:
	var s: Vector2 = Vector2(img.get_size())
	for y: int in img.get_height():
		for x: int in img.get_width():
			var p: Vector2 = Vector2(x + 0.5, y + 0.5)
			var q: Vector2 = p.clamp(Vector2(radius, radius), s - Vector2(radius, radius))
			var c: Color = img.get_pixel(x, y)
			c.a = clampf(radius - p.distance_to(q) + 0.5, 0.0, 1.0)
			img.set_pixel(x, y, c)


# Feature graphic ------------------------------------------------------------

func _feature() -> void:
	var size: Vector2i = Vector2i(1024, 500)
	var tray: Image = await _render(size, 11.2, true, func(root: Node3D) -> void: _tray(root))
	var vp: SubViewport = SubViewport.new()
	vp.size = size
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var bg: ColorRect = ColorRect.new()
	bg.color = Tokens.c("bg")
	bg.size = Vector2(size)
	vp.add_child(bg)
	var pic: TextureRect = TextureRect.new()
	pic.texture = ImageTexture.create_from_image(tray)
	vp.add_child(pic)
	var font: Font = load("res://kit/Fredoka.ttf")
	_text(vp, font, "Slip Out", 100, Tokens.c("text"), Vector2(60, 138), 900)
	_text(vp, font, "Clear the tray,\none piece at a time.", 34, Tokens.c("text_muted"), Vector2(65, 268), 500)
	await _frames(3)
	var img: Image = vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	img.save_png(GRAPHICS + "feature-graphic.png")
	vp.queue_free()


func _text(parent: Node, font: Font, text: String, px: int, col: Color, at: Vector2, weight: int) -> void:
	var f: FontVariation = FontVariation.new()
	f.base_font = font
	f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
	var l: Label = Label.new()
	l.text = text
	l.position = at
	l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", col)
	parent.add_child(l)


## A 5 by 4 tray on the right with one piece sliding out over the frame.
func _tray(root: Node3D) -> void:
	var at: Vector2 = Vector2(2.35, 0.0)
	var size: Vector2 = Vector2(5, 4)
	var rail: float = SlipStage3D.RAIL
	var h: float = SlipStage3D.RAIL_H
	var frame: ShaderMaterial = _wood_mat(LookPalette.frame())
	var outer: Vector2 = size + Vector2.ONE * (rail * 2.0 + 0.2)
	_mesh(root, MeshKit.rounded_box(Vector3(outer.x, 0.22, outer.y), 0.1, 2, 0.3), frame, Transform3D(Basis.IDENTITY, Vector3(at.x, -0.13, at.y)))
	_mesh(root, MeshKit.rounded_box(Vector3(size.x + 0.2, 0.06, size.y + 0.2), 0.02, 1, 0.0), _flat(LookPalette.felt(FELT_WORLD)), Transform3D(Basis.IDENTITY, Vector3(at.x, -0.022, at.y)))
	for s: float in [-1.0, 1.0]:
		_mesh(root, MeshKit.rounded_box(Vector3(outer.x, h, rail), 0.08, 2, 0.3), frame, Transform3D(Basis.IDENTITY, Vector3(at.x, h * 0.5, at.y + s * (outer.y - rail) * 0.5)))
		_mesh(root, MeshKit.rounded_box(Vector3(rail, h, outer.y - rail * 2.0), 0.08, 2, 0.3), frame, Transform3D(Basis.IDENTITY, Vector3(at.x + s * (outer.x - rail) * 0.5, h * 0.5, at.y)))
	for x: int in int(size.x):
		for z: int in int(size.y):
			_mesh(root, _socket(0.78), _flat(LookPalette.socket(FELT_WORLD)), Transform3D(Basis.IDENTITY, Vector3(at.x - size.x * 0.5 + x + 0.5, 0.0, at.y - size.y * 0.5 + z + 0.5)))
	# centre x, centre z in cells from the tray corner, direction, length
	var pieces: Array[Array] = [
		[1.0, 0.5, 3, 2], [2.5, 1.0, 0, 2], [4.5, 1.0, 2, 2], [3.5, 0.5, 0, 1],
		[0.5, 2.0, 2, 2], [2.5, 3.5, 1, 1], [1.5, 3.0, 0, 2], [4.0, 3.5, 1, 2], [4.5, 2.5, 1, 1],
	]
	for p: Array in pieces:
		_piece(root, at - size * 0.5 + Vector2(p[0], p[1]), int(p[2]), int(p[3]))
	_piece(root, at - size * 0.5 + Vector2(-0.6, 3.5), 3, 1, 0.34)


# Pieces and rendering -------------------------------------------------------

func _piece(root: Node3D, at: Vector2, dir: int, length: int, lift: float = 0.0) -> void:
	var top: float = SlipStage3D.PIECE_H * 0.5
	var xf: Transform3D = Transform3D(Basis(Vector3.UP, SlipStage3D.YAW[dir]), Vector3(at.x, top + lift, at.y))
	var col: Color = LookPalette.body(dir, false)
	var ink: Color = BoardPalette.INK
	var hx: float = (length - 1) * 0.5
	_mesh(root, SlipStage3D._bar_mesh(length), _wood_mat(col), xf)
	for s: float in [-1.0, 1.0]:
		var e: Vector3 = Vector3(hx - 0.06, top, 0.15 * s)
		_mesh(root, _ball(), _flat(BoardPalette.EYE), xf * Transform3D(Basis.from_scale(Vector3(0.105, 0.035, 0.085)), e))
		_mesh(root, _ball(), _flat(ink), xf * Transform3D(Basis.from_scale(Vector3(0.05, 0.03, 0.05)), e + Vector3(0.035, 0.02, 0)))
	_mesh(root, MeshKit.nose(), _flat(ink), xf * Transform3D(Basis.IDENTITY, Vector3(hx + 0.27, top - 0.005, 0)))
	for i: int in range(1, length):
		_mesh(root, MeshKit.chevron(), _flat(ink.lerp(col, 0.3)), xf * Transform3D(Basis.IDENTITY, Vector3(hx - i, top - 0.005, 0)))


## A flat square with smooth corners, for the sockets.
func _socket(side: float) -> Mesh:
	var pts: PackedVector2Array = PackedVector2Array()
	var radius: float = 0.14
	for k: int in 4:
		var mid: Vector2 = Vector2.ONE.rotated(k * PI * 0.5) * (side * 0.5 - radius)
		for i: int in 13:
			pts.append(mid + Vector2.from_angle(k * PI * 0.5 + i * PI / 24.0) * radius)
	return MeshKit.extrude(pts, 0.012, "socket%.2f" % side)


## Smoother than the in-game ball, because the graphics are drawn much larger.
func _ball() -> Mesh:
	var s: SphereMesh = SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 48
	s.rings = 16
	return s


func _mesh(root: Node3D, mesh: Mesh, mat: Material, xf: Transform3D) -> MeshInstance3D:
	var m: MeshInstance3D = MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.transform = xf
	root.add_child(m)
	return m


func _flat(col: Color) -> StandardMaterial3D:
	var m: StandardMaterial3D = _plain.duplicate()
	m.vertex_color_use_as_albedo = false
	m.albedo_color = col
	return m


func _wood_mat(col: Color) -> ShaderMaterial:
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = _wood
	m.set_shader_parameter("use_custom", false)
	m.set_shader_parameter("tint", col)
	m.set_shader_parameter("grain", LookPalette.grain())
	return m


## Renders a scene built by fill, span board units wide, drawn large and scaled down.
func _render(size: Vector2i, span: float, clear: bool, fill: Callable) -> Image:
	var vp: SubViewport = SubViewport.new()
	vp.own_world_3d = true
	vp.size = size * SCALE
	vp.transparent_bg = clear
	vp.positional_shadow_atlas_size = 4096
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var root: Node3D = Node3D.new()
	vp.add_child(root)
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#d9dde8")
	env.ambient_light_energy = 0.24
	var we: WorldEnvironment = WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, -35.0, 0.0)
	sun.light_color = Color("#fff0d8")
	sun.light_energy = 0.58
	sun.shadow_enabled = true
	sun.shadow_opacity = 0.7
	sun.shadow_bias = 0.03
	sun.directional_shadow_max_distance = 60.0
	root.add_child(sun)
	var cam: Camera3D = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.size = span
	var b: Basis = Basis(Vector3.RIGHT, deg_to_rad(-PITCH))
	cam.transform = Transform3D(b, b.z * 30.0)
	root.add_child(cam)
	cam.current = true
	fill.call(root)
	await _frames(4)
	var img: Image = vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	img.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
	vp.queue_free()
	return img


func _frames(n: int) -> void:
	for i: int in n:
		await RenderingServer.frame_post_draw
