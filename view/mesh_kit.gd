class_name MeshKit
extends RefCounted
## Meshes for the 3D board, built once in code and shared. Units are cells.
## Vertex colours carry painted shading (darker low down), so one material serves many pieces.

static var _cache: Dictionary = {}


static func clear_cache() -> void:
	_cache.clear()


## Rounded box centred on the origin. bevel is the corner radius, segments the steps per bevel.
static func rounded_box(box: Vector3, bevel: float, segments: int = 2, shade: float = 0.25) -> ArrayMesh:
	var key: String = "box%s|%.3f|%d|%.2f" % [box, bevel, segments, shade]
	if _cache.has(key):
		return _cache[key]
	var half: Vector3 = box * 0.5
	var b: float = minf(bevel, minf(half.x, minf(half.y, half.z)) * 0.99)
	var inner: Vector3 = half - Vector3(b, b, b)
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var normals: Array[Vector3] = [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]
	for n: Vector3 in normals:
		var ua: Vector3 = Vector3(n.y, n.z, n.x).abs()
		var va: Vector3 = n.cross(ua)
		var us: PackedFloat32Array = _steps(absf(ua.dot(half)), absf(ua.dot(inner)), segments)
		var vs: PackedFloat32Array = _steps(absf(va.dot(half)), absf(va.dot(inner)), segments)
		var grid: Array[PackedVector3Array] = []
		var gnorm: Array[PackedVector3Array] = []
		for u: float in us:
			var row: PackedVector3Array = PackedVector3Array()
			var nrow: PackedVector3Array = PackedVector3Array()
			for v: float in vs:
				var q: Vector3 = n * absf(n.dot(half)) + ua * u + va * v
				var c: Vector3 = q.clamp(-inner, inner)
				var dir: Vector3 = q - c
				var nn: Vector3 = dir.normalized() if dir.length() > 0.00001 else n
				row.append(c + nn * b)
				nrow.append(nn)
			grid.append(row)
			gnorm.append(nrow)
		for i: int in us.size() - 1:
			for j: int in vs.size() - 1:
				var quad: Array[Vector2i] = [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]
				var tri: Array[int] = [0, 1, 2, 0, 2, 3]
				var p0: Vector3 = grid[i][j]
				var p1: Vector3 = grid[i + 1][j]
				var p2: Vector3 = grid[i + 1][j + 1]
				if (p1 - p0).cross(p2 - p0).dot(n) > 0.0:
					tri = [0, 2, 1, 0, 3, 2]
				for k: int in tri:
					var g: Vector2i = quad[k]
					var p: Vector3 = grid[g.x][g.y]
					st.set_normal(gnorm[g.x][g.y])
					st.set_color(_shade(p, half, gnorm[g.x][g.y], shade))
					st.set_uv(Vector2(p.x, p.z))
					st.add_vertex(p)
	var mesh: ArrayMesh = st.commit()
	_cache[key] = mesh
	return mesh


## Surface positions along one axis: the flat middle plus the bevel arc at both ends.
static func _steps(half: float, inner: float, segments: int) -> PackedFloat32Array:
	var out: PackedFloat32Array = PackedFloat32Array()
	for k: int in segments + 1:
		out.append(-half + (half - inner) * float(k) / segments)
	for k: int in segments + 1:
		out.append(inner + (half - inner) * float(k) / segments)
	return out


## Painted light: lower faces and undersides darker, so the pieces read as solid without real AO.
static func _shade(p: Vector3, half: Vector3, n: Vector3, amount: float) -> Color:
	var height: float = clampf((p.y + half.y) / maxf(half.y * 2.0, 0.0001), 0.0, 1.0)
	var down: float = clampf(-n.y, 0.0, 1.0)
	var v: float = 1.0 - amount * (1.0 - height) - amount * 0.6 * down
	return Color(v, v, v)


## Cylinder with chamfered rims, centred on the origin, axis Y.
static func chamfer_cylinder(radius: float, height: float, chamfer: float, sides: int = 24, shade: float = 0.25) -> ArrayMesh:
	var key: String = "cyl%.3f|%.3f|%.3f|%d|%.2f" % [radius, height, chamfer, sides, shade]
	if _cache.has(key):
		return _cache[key]
	var h: float = height * 0.5
	var c: float = minf(chamfer, minf(radius, h) * 0.9)
	## Profile from bottom centre to top centre: (radius, y, normal radial, normal y).
	var prof: Array[Vector4] = [
		Vector4(0.0, -h, 0.0, -1.0),
		Vector4(radius - c, -h, 0.0, -1.0),
		Vector4(radius - c, -h, 0.5, -0.86),
		Vector4(radius, -h + c, 0.86, -0.5),
		Vector4(radius, -h + c, 1.0, 0.0),
		Vector4(radius, h - c, 1.0, 0.0),
		Vector4(radius, h - c, 0.86, 0.5),
		Vector4(radius - c, h, 0.5, 0.86),
		Vector4(radius - c, h, 0.0, 1.0),
		Vector4(0.0, h, 0.0, 1.0),
	]
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s: int in sides:
		var a0: float = TAU * s / sides
		var a1: float = TAU * (s + 1) / sides
		for k: int in prof.size() - 1:
			var A: Vector4 = prof[k]
			var B: Vector4 = prof[k + 1]
			var pts: Array[Vector3] = [_ring(A, a0), _ring(B, a0), _ring(B, a1), _ring(A, a1)]
			var ns: Array[Vector3] = [_rnorm(A, a0), _rnorm(B, a0), _rnorm(B, a1), _rnorm(A, a1)]
			for i: int in [0, 2, 1, 0, 3, 2]:
				st.set_normal(ns[i])
				st.set_color(_shade(pts[i], Vector3(radius, h, radius), ns[i], shade))
				st.set_uv(Vector2(pts[i].x, pts[i].z))
				st.add_vertex(pts[i])
	var mesh: ArrayMesh = st.commit()
	_cache[key] = mesh
	return mesh


static func _ring(p: Vector4, a: float) -> Vector3:
	return Vector3(cos(a) * p.x, p.y, sin(a) * p.x)


static func _rnorm(p: Vector4, a: float) -> Vector3:
	return Vector3(cos(a) * p.z, p.w, sin(a) * p.z).normalized()


## A flat polygon (x, z) raised by height from y = 0. Convex polygons only.
static func extrude(poly: PackedVector2Array, height: float, key: String = "") -> ArrayMesh:
	if key != "" and _cache.has(key):
		return _cache[key]
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_prism(st, poly, height)
	var mesh: ArrayMesh = st.commit()
	if key != "":
		_cache[key] = mesh
	return mesh


static func _add_prism(st: SurfaceTool, poly: PackedVector2Array, height: float) -> void:
	var n: int = poly.size()
	var centre: Vector2 = Vector2.ZERO
	for p: Vector2 in poly:
		centre += p / n
	for i: int in range(1, n - 1):
		_tri(st, [Vector3(poly[0].x, height, poly[0].y), Vector3(poly[i].x, height, poly[i].y), Vector3(poly[i + 1].x, height, poly[i + 1].y)], Vector3.UP, Color.WHITE)
	for i: int in n:
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % n]
		var out: Vector2 = Vector2(b.y - a.y, a.x - b.x).normalized()
		if out.dot((a + b) * 0.5 - centre) < 0.0:
			out = -out
		var nn: Vector3 = Vector3(out.x, 0.0, out.y)
		var shade: Color = Color(0.8, 0.8, 0.8)
		_tri(st, [Vector3(a.x, 0.0, a.y), Vector3(b.x, 0.0, b.y), Vector3(b.x, height, b.y)], nn, shade)
		_tri(st, [Vector3(a.x, 0.0, a.y), Vector3(b.x, height, b.y), Vector3(a.x, height, a.y)], nn, shade)


## One triangle wound clockwise as seen from the side its normal points to (Godot's front face).
static func _tri(st: SurfaceTool, pts: Array[Vector3], n: Vector3, col: Color) -> void:
	var order: Array[int] = [0, 1, 2]
	if (pts[1] - pts[0]).cross(pts[2] - pts[0]).dot(n) > 0.0:
		order = [0, 2, 1]
	for k: int in order:
		st.set_normal(n)
		st.set_color(col)
		st.add_vertex(pts[k])


## A raised line through points (x, z), width wide: one box per segment.
static func ribbon(points: PackedVector2Array, width: float, height: float, key: String) -> ArrayMesh:
	if _cache.has(key):
		return _cache[key]
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in points.size() - 1:
		var a: Vector2 = points[i]
		var b: Vector2 = points[i + 1]
		var along: Vector2 = (b - a).normalized()
		var side: Vector2 = Vector2(-along.y, along.x) * width * 0.5
		a -= along * width * 0.3
		b += along * width * 0.3
		_add_prism(st, PackedVector2Array([a + side, b + side, b - side, a - side]), height)
	var mesh: ArrayMesh = st.commit()
	_cache[key] = mesh
	return mesh


## Chevron pointing +X, for the trailing cells of a bar.
static func chevron() -> ArrayMesh:
	return ribbon(PackedVector2Array([Vector2(-0.09, -0.15), Vector2(0.08, 0.0), Vector2(-0.09, 0.15)]), 0.06, 0.025, "chevron")


## Nose wedge pointing +X.
static func nose() -> ArrayMesh:
	return extrude(PackedVector2Array([Vector2(0.09, 0.0), Vector2(-0.07, 0.11), Vector2(-0.07, -0.11)]), 0.035, "nose")


## Carved turning arrow on a round piece, pointing +X at its tip.
static func turn_arrow() -> ArrayMesh:
	if _cache.has("turn_arrow"):
		return _cache["turn_arrow"]
	var pts: PackedVector2Array = PackedVector2Array()
	var r: float = 0.27
	var a0: float = PI * 0.35
	var a1: float = a0 + PI * 1.3
	for i: int in 13:
		var a: float = lerpf(a0, a1, i / 12.0)
		pts.append(Vector2(cos(a), sin(a)) * r)
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var side: Vector2 = Vector2(-(b - a).normalized().y, (b - a).normalized().x) * 0.025
		_add_prism(st, PackedVector2Array([a + side, b + side, b - side, a - side]), 0.02)
	var tip_dir: Vector2 = Vector2(cos(a1 + PI * 0.5), sin(a1 + PI * 0.5))
	var tip: Vector2 = pts[pts.size() - 1]
	var radial: Vector2 = Vector2(cos(a1), sin(a1))
	_add_prism(st, PackedVector2Array([tip + tip_dir * 0.09, tip + radial * 0.07, tip - radial * 0.07]), 0.02)
	var mesh: ArrayMesh = st.commit()
	_cache["turn_arrow"] = mesh
	return mesh


## Colour-blind marks per direction: up dash, right dot, down ring, left cross.
static func mark(dir: int) -> Mesh:
	var key: String = "mark%d" % dir
	if _cache.has(key):
		return _cache[key]
	var m: Mesh
	match dir:
		0:
			m = ribbon(PackedVector2Array([Vector2(-0.05, 0.0), Vector2(0.05, 0.0)]), 0.03, 0.02, "mark_dash")
		1:
			m = chamfer_cylinder(0.035, 0.03, 0.01, 10, 0.0)
		2:
			var t: TorusMesh = TorusMesh.new()
			t.inner_radius = 0.025
			t.outer_radius = 0.045
			t.rings = 12
			t.ring_segments = 6
			m = t
		_:
			m = ribbon(PackedVector2Array([Vector2(-0.045, -0.045), Vector2(0.045, 0.045)]), 0.025, 0.02, "mark_x1")
			var st: SurfaceTool = SurfaceTool.new()
			st.append_from(m, 0, Transform3D.IDENTITY)
			st.append_from(m, 0, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO))
			m = st.commit()
	_cache[key] = m
	return m


## Thin square with rounded corners, side long, for sockets in the felt and path tiles.
static func rounded_plate(side: float, radius: float, height: float) -> ArrayMesh:
	var key: String = "plate%.3f|%.3f|%.3f" % [side, radius, height]
	if _cache.has(key):
		return _cache[key]
	var h: float = side * 0.5 - radius
	var poly: PackedVector2Array = PackedVector2Array()
	for corner: int in 4:
		var c: Vector2 = Vector2(h if corner == 0 or corner == 3 else -h, h if corner < 2 else -h)
		var a0: float = corner * PI * 0.5
		for k: int in 3:
			var a: float = a0 + k * PI * 0.25
			poly.append(c + Vector2(cos(a), sin(a)) * radius)
	var mesh: ArrayMesh = extrude(poly, height)
	_cache[key] = mesh
	return mesh


## Low sphere for eyes and pupils.
static func ball() -> Mesh:
	if _cache.has("ball"):
		return _cache["ball"]
	var s: SphereMesh = SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 8
	s.rings = 3
	_cache["ball"] = s
	return s


## Flat quad on the XZ plane, 1x1, for blob shadows and path tiles.
static func flat_quad() -> Mesh:
	if _cache.has("quad"):
		return _cache["quad"]
	var q: PlaneMesh = PlaneMesh.new()
	q.size = Vector2.ONE
	_cache["quad"] = q
	return q


## Soft round shadow texture: dark centre, clear edge.
static func blob_texture() -> Texture2D:
	if _cache.has("blob_tex"):
		return _cache["blob_tex"]
	var g: Gradient = Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0.55))
	g.set_color(1, Color(0, 0, 0, 0.0))
	g.add_point(0.55, Color(0, 0, 0, 0.3))
	var tex: GradientTexture2D = GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 64
	_cache["blob_tex"] = tex
	return tex


## Triangle count of a mesh, for the budget tests.
static func triangles(m: Mesh) -> int:
	var total: int = 0
	for s: int in m.get_surface_count():
		var arr: Array = m.surface_get_arrays(s)
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		total += (idx.size() if idx.size() > 0 else verts.size()) / 3
	return total
