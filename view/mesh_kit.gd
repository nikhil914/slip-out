class_name MeshKit
extends RefCounted
## Meshes for the 3D board, built once in code and shared. Units are cells.
## Vertex colours carry painted shading (darker low down), so one material serves many pieces.
## Meshes of the live board take a detail level: 0 smooth, 1 crisp, 2 plain silhouette.

## Painted shade by height on pieces and frame, as shares of the full colour.
const SHADE_FOOT: float = 0.46
const SHADE_WALL: float = 0.74
const SHADE_BEVEL: float = 0.9
const SHADE_EDGE: float = 1.0
const SHADE_TOP: float = 0.95
## Steps per rounded corner, seen from above.
const CORNER_STEPS: Array[int] = [4, 2, 2]
const ROUND_SIDES: Array[int] = [28, 20, 16]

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


# --- lofted meshes ----------------------------------------------------------

## One closed loop of a loft. Loops of the same mesh have the same number of points.
class Loop:
	var pts: PackedVector3Array = PackedVector3Array()
	var nrm: PackedVector3Array = PackedVector3Array()
	var uv: PackedVector2Array = PackedVector2Array()
	var col: Color = Color.WHITE


## Rounded rectangle seen from above, half its half size; the first point is repeated at the end.
## Returns corner centres and outward directions, so the outline can be grown or shrunk.
static func _plan(half: Vector2, radius: float, steps: int) -> Array[PackedVector2Array]:
	var mids: PackedVector2Array = PackedVector2Array()
	var dirs: PackedVector2Array = PackedVector2Array()
	var quadrants: Array[Vector2] = [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]
	for corner: int in 4:
		for k: int in steps + 1:
			mids.append(quadrants[corner] * (half - Vector2(radius, radius)))
			dirs.append(Vector2.from_angle((corner + float(k) / steps) * PI * 0.5))
	mids.append(mids[0])
	dirs.append(dirs[0])
	return [mids, dirs]


## Circle in the same form as _plan().
static func _round_plan(sides: int) -> Array[PackedVector2Array]:
	var mids: PackedVector2Array = PackedVector2Array()
	var dirs: PackedVector2Array = PackedVector2Array()
	for i: int in sides + 1:
		mids.append(Vector2.ZERO)
		dirs.append(Vector2.from_angle(TAU * (i % sides) / sides))
	return [mids, dirs]


## Loop at height y, reach out from the corner centres. tilt is the normal: 0 sideways, 1 up, -1 down.
static func _loop(plan: Array[PackedVector2Array], reach: float, y: float, tilt: float, col: Color) -> Loop:
	var l: Loop = Loop.new()
	l.col = col
	for i: int in plan[0].size():
		var d: Vector2 = plan[1][i]
		var p: Vector2 = plan[0][i] + d * reach
		l.pts.append(Vector3(p.x, y, p.y))
		var flat: float = sqrt(maxf(1.0 - tilt * tilt, 0.0))
		l.nrm.append(Vector3(d.x * flat, tilt, d.y * flat))
		l.uv.append(p)
	return l


static func _loft(st: SurfaceTool, loops: Array[Loop]) -> void:
	for k: int in loops.size() - 1:
		var a: Loop = loops[k]
		var b: Loop = loops[k + 1]
		for i: int in a.pts.size() - 1:
			_face(st, [a, a, b], [i, i + 1, i + 1])
			_face(st, [a, b, b], [i, i + 1, i])


## Flat lid over a loop.
static func _lid(st: SurfaceTool, l: Loop) -> void:
	for i: int in range(1, l.pts.size() - 2):
		_face(st, [l, l, l], [0, i, i + 1])


## One triangle between loop points, wound for the side its normals point to. Empty ones are skipped.
static func _face(st: SurfaceTool, loops: Array[Loop], at: Array[int]) -> void:
	var p0: Vector3 = loops[0].pts[at[0]]
	var cross: Vector3 = (loops[1].pts[at[1]] - p0).cross(loops[2].pts[at[2]] - p0)
	if cross.length_squared() < 0.0000000001:
		return
	var n: Vector3 = loops[0].nrm[at[0]] + loops[1].nrm[at[1]] + loops[2].nrm[at[2]]
	var order: Array[int] = [0, 1, 2]
	if cross.dot(n) > 0.0:
		order = [0, 2, 1]
	for k: int in order:
		var l: Loop = loops[k]
		st.set_normal(l.nrm[at[k]])
		st.set_color(l.col)
		st.set_uv(l.uv[at[k]])
		st.add_vertex(l.pts[at[k]])


static func _grey(v: float, mask: float = 0.0) -> Color:
	return Color(v, v, v, mask)


static func _finish(st: SurfaceTool, key: String) -> ArrayMesh:
	st.index()
	var mesh: ArrayMesh = st.commit()
	_cache[key] = mesh
	return mesh


## Profile shared by bars and pucks: dark foot, straight wall, soft chamfer, bright top edge, flat top.
## Alpha marks the top edge, which the wood shader lights up for a highlighted piece.
static func _toy(plan: Array[PackedVector2Array], radius: float, height: float, bevel: float, detail: int, key: String) -> ArrayMesh:
	var h: float = height * 0.5
	var loops: Array[Loop] = []
	if detail < 2:
		loops.append(_loop(plan, radius - 0.025, -h, -0.5, _grey(SHADE_FOOT)))
		loops.append(_loop(plan, radius, -h + 0.04, 0.0, _grey(SHADE_FOOT + 0.06)))
	else:
		loops.append(_loop(plan, radius, -h, 0.0, _grey(SHADE_FOOT)))
	loops.append(_loop(plan, radius, h - bevel, 0.0, _grey(SHADE_WALL)))
	if detail == 0:
		var c: float = bevel * (1.0 - sqrt(0.5))
		loops.append(_loop(plan, radius - c, h - c, sqrt(0.5), _grey(SHADE_BEVEL, 0.6)))
	loops.append(_loop(plan, radius - bevel, h, 1.0, _grey(SHADE_EDGE, 1.0)))
	if detail < 2:
		loops.append(_loop(plan, radius - bevel - 0.055, h, 1.0, _grey(SHADE_TOP, 0.0)))
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_loft(st, loops)
	_lid(st, loops[loops.size() - 1])
	var under: Loop = _loop(plan, radius - 0.025, -h, -1.0, _grey(SHADE_FOOT))
	_lid(st, under)
	return _finish(st, key)


## Wooden bar centred on the origin.
static func bar(box: Vector3, detail: int) -> ArrayMesh:
	var key: String = "bar%s|%d" % [box, detail]
	if _cache.has(key):
		return _cache[key]
	var radius: float = 0.16
	return _toy(_plan(Vector2(box.x, box.z) * 0.5, radius, CORNER_STEPS[detail]), radius, box.y, 0.07 if detail < 2 else 0.05, detail, key)


## Round turning piece.
static func puck(radius: float, height: float, detail: int) -> ArrayMesh:
	var key: String = "puck%.3f|%.3f|%d" % [radius, height, detail]
	if _cache.has(key):
		return _cache[key]
	return _toy(_round_plan(ROUND_SIDES[detail]), radius, height, 0.06, detail, key)


## The wooden tray around a bed of w by d: one closed rail with round corners.
## UV runs along and across the rail, so the grain follows the wood round the corners.
static func tray(w: float, d: float, rail: float, top: float, foot: float, detail: int) -> ArrayMesh:
	var key: String = "tray%.2f|%.2f|%.2f|%.2f|%.2f|%d" % [w, d, rail, top, foot, detail]
	if _cache.has(key):
		return _cache[key]
	var steps: int = [6, 4, 3][detail]
	var round_out: float = 0.34
	var round_in: float = 0.12
	var bevel: float = 0.09
	var out: Array[PackedVector2Array] = _plan(Vector2(w * 0.5 + rail, d * 0.5 + rail), round_out, steps)
	var inn: Array[PackedVector2Array] = _plan(Vector2(w * 0.5, d * 0.5), round_in, steps)
	var c: float = bevel * (1.0 - sqrt(0.5))
	var loops: Array[Loop] = [
		_loop(out, round_out - 0.05, foot, -0.4, _grey(0.42)),
		_loop(out, round_out, foot + 0.07, 0.0, _grey(0.5)),
		_loop(out, round_out, top - bevel, 0.0, _grey(0.72)),
		_loop(out, round_out - c, top - c, sqrt(0.5), _grey(0.9)),
		_loop(out, round_out - bevel, top, 1.0, _grey(1.0)),
		_loop(out, round_out - bevel - 0.05, top, 1.0, _grey(0.94)),
		_loop(inn, round_in + 0.09, top, 1.0, _grey(0.94)),
		_loop(inn, round_in + 0.05, top, 1.0, _grey(1.0)),
		_loop(inn, round_in, top - 0.05, 0.0, _grey(0.78)),
		_loop(inn, round_in, 0.0, 0.0, _grey(0.45)),
	]
	# Inside walls face the bed.
	for k: int in [7, 8, 9]:
		for i: int in loops[k].nrm.size():
			var n: Vector3 = loops[k].nrm[i]
			loops[k].nrm[i] = Vector3(-n.x, n.y, -n.z)
	var along: float = 0.0
	for i: int in loops[2].pts.size():
		if i > 0:
			along += loops[2].pts[i].distance_to(loops[2].pts[i - 1])
		var across: float = 0.0
		for k: int in loops.size():
			if k > 0:
				across += loops[k].pts[i].distance_to(loops[k - 1].pts[i])
			loops[k].uv[i] = Vector2(along, minf(across, 1.2))
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_loft(st, loops)
	return _finish(st, key)


## Felt bed of a tray, at y = 0. The painted edge is the shade the rail throws on the felt:
## deep along the back and left rails, thin along the other two.
static func bed(w: float, d: float) -> ArrayMesh:
	var key: String = "bed%.2f|%.2f" % [w, d]
	if _cache.has(key):
		return _cache[key]
	var xs: Array[float] = [-w * 0.5, -w * 0.5 + 0.1, -w * 0.5 + 0.34, w * 0.5 - 0.14, w * 0.5]
	var zs: Array[float] = [-d * 0.5, -d * 0.5 + 0.1, -d * 0.5 + 0.38, d * 0.5 - 0.14, d * 0.5]
	var shade_x: Array[float] = [0.6, 0.8, 1.0, 1.0, 0.8]
	var shade_z: Array[float] = [0.52, 0.72, 1.0, 1.0, 0.8]
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in 4:
		for j: int in 4:
			for c: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				st.set_normal(Vector3.UP)
				st.set_color(_grey(minf(shade_x[i + c.x], shade_z[j + c.y]), 1.0))
				st.add_vertex(Vector3(xs[i + c.x], 0.0, zs[j + c.y]))
	return _finish(st, key)


## Pressed square in the felt: shaded under its back edge, lit on its front lip.
static func dent(side: float, radius: float, detail: int) -> ArrayMesh:
	var key: String = "dent%.3f|%.3f|%d" % [side, radius, detail]
	if _cache.has(key):
		return _cache[key]
	var plan: Array[PackedVector2Array] = _plan(Vector2(side, side) * 0.5, radius, [3, 2, 2][detail])
	var rim: Loop = _loop(plan, radius, 0.0, 1.0, Color.WHITE)
	var inner: Loop = _loop(plan, radius - 0.07, 0.0, 1.0, _grey(0.93, 1.0))
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in rim.pts.size() - 1:
		for v: Array in [[rim, i], [rim, i + 1], [inner, i + 1], [rim, i], [inner, i + 1], [inner, i]]:
			var l: Loop = v[0]
			var at: int = v[1]
			var tone: float = 0.93
			if l == rim:
				tone = 0.87 + 0.13 * plan[1][at].y - 0.04 * maxf(-plan[1][at].x, 0.0)
			st.set_normal(Vector3.UP)
			st.set_color(_grey(tone, 1.0))
			st.set_uv(l.uv[at])
			st.add_vertex(l.pts[at])
	_lid(st, inner)
	return _finish(st, key)


## Soft contact shadow: solid under a box of half size half, fading out over spread.
## UV.x is the distance from the edge, so the shadow shader can stretch it or make it round.
static func soft_plate(half: Vector2, radius: float, spread: float, detail: int) -> ArrayMesh:
	var key: String = "soft%s|%.3f|%.3f|%d" % [half, radius, spread, detail]
	if _cache.has(key):
		return _cache[key]
	var plan: Array[PackedVector2Array] = _plan(half, radius, [3, 3, 2][detail])
	var steps: Array[Vector2] = [Vector2(-0.05, 1.0), Vector2(spread * 0.4, 0.5), Vector2(spread, 0.0)]
	if detail == 2:
		steps = [Vector2(-0.05, 1.0), Vector2(spread, 0.0)]
	var loops: Array[Loop] = []
	for s: Vector2 in steps:
		var l: Loop = _loop(plan, radius + s.x, 0.0, 1.0, Color(1, 1, 1, s.y))
		for i: int in l.uv.size():
			l.uv[i] = Vector2(s.x, 0.0)
		loops.append(l)
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_loft(st, loops)
	_lid(st, loops[0])
	return _finish(st, key)


## Soft round puff of radius 1, facing up: solid in the middle, clear at the edge.
static func puff() -> ArrayMesh:
	if _cache.has("puff"):
		return _cache["puff"]
	var plan: Array[PackedVector2Array] = _round_plan(14)
	var loops: Array[Loop] = [
		_loop(plan, 0.35, 0.0, 1.0, Color(1, 1, 1, 0.85)),
		_loop(plan, 0.7, 0.0, 1.0, Color(1, 1, 1, 0.4)),
		_loop(plan, 1.0, 0.0, 1.0, Color(1, 1, 1, 0.0)),
	]
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_loft(st, loops)
	_lid(st, loops[0])
	return _finish(st, "puff")


## Low dome of radius 1 for eyes and pupils; scale it flat.
static func dome(detail: int) -> ArrayMesh:
	var key: String = "dome%d" % detail
	if _cache.has(key):
		return _cache[key]
	var plan: Array[PackedVector2Array] = _round_plan([14, 10, 8][detail])
	var loops: Array[Loop] = [
		_loop(plan, 1.0, 0.0, 0.3, Color(0.8, 0.8, 0.84)),
		_loop(plan, 0.8, 0.6, 0.8, Color.WHITE),
	]
	if detail == 0:
		loops.append(_loop(plan, 0.45, 0.9, 0.95, Color.WHITE))
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_loft(st, loops)
	_lid(st, loops[loops.size() - 1])
	return _finish(st, key)


## Flat ring around the outline of a piece. The outline shader pushes the outer edge (UV.x 1)
## out along its normal.
static func band(plan: Array[PackedVector2Array], radius: float, key: String) -> ArrayMesh:
	if _cache.has(key):
		return _cache[key]
	var inner: Loop = _loop(plan, radius - 0.05, 0.0, 0.0, Color.WHITE)
	var outer: Loop = _loop(plan, radius, 0.0, 0.0, Color.WHITE)
	for i: int in inner.uv.size():
		inner.uv[i] = Vector2.ZERO
		outer.uv[i] = Vector2.RIGHT
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_loft(st, [inner, outer])
	return _finish(st, key)


static func bar_band(box: Vector3, detail: int) -> ArrayMesh:
	return band(_plan(Vector2(box.x, box.z) * 0.5, 0.16, CORNER_STEPS[detail]), 0.16, "band%s|%d" % [box, detail])


static func puck_band(radius: float, detail: int) -> ArrayMesh:
	return band(_round_plan(ROUND_SIDES[detail]), radius, "band%.3f|%d" % [radius, detail])


## Adds a copy of a mesh with its vertex colours multiplied by col, to bake several parts into one.
static func append_tinted(st: SurfaceTool, mesh: Mesh, xf: Transform3D, col: Color) -> void:
	for s: int in mesh.get_surface_count():
		var arr: Array = mesh.surface_get_arrays(s)
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var norms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR] if arr[Mesh.ARRAY_COLOR] != null else PackedColorArray()
		var order: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(verts.size()))
		var turn: Basis = xf.basis.inverse().transposed()
		for i: int in order:
			st.set_normal((turn * norms[i]).normalized())
			st.set_color(col * cols[i] if not cols.is_empty() else col)
			st.add_vertex(xf * verts[i])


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


## Chevron pointing +X, for the trailing cells of a bar: two mitred arms.
static func chevron() -> ArrayMesh:
	if _cache.has("chevron"):
		return _cache["chevron"]
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-1.0, 1.0]:
		_add_prism(st, PackedVector2Array([Vector2(0.12, 0.0), Vector2(-0.05, 0.19 * side), Vector2(-0.115, 0.125 * side), Vector2(0.0, 0.0)]), 0.025)
	return _finish(st, "chevron")


## Arrowhead pointing +X with soft corners. Its tip stays on the flat top of a bar.
static func nose() -> ArrayMesh:
	var pts: PackedVector2Array = PackedVector2Array()
	for corner: Vector3 in [Vector3(0.07, 0.0, 0.0), Vector3(-0.085, 0.13, TAU / 3.0), Vector3(-0.085, -0.13, -TAU / 3.0)]:
		for k: int in 3:
			pts.append(Vector2(corner.x, corner.y) + Vector2.from_angle(corner.z + (k - 1) * 0.8) * 0.025)
	return extrude(pts, 0.035, "nose")


## Carved turning arrow on a round piece, pointing +X at its tip.
static func turn_arrow() -> ArrayMesh:
	if _cache.has("turn_arrow"):
		return _cache["turn_arrow"]
	var pts: PackedVector2Array = PackedVector2Array()
	var r: float = 0.29
	var a0: float = PI * 0.42
	var a1: float = a0 + PI * 1.08
	for i: int in 13:
		var a: float = lerpf(a0, a1, i / 12.0)
		pts.append(Vector2(cos(a), sin(a)) * r)
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var side: Vector2 = Vector2(-(b - a).normalized().y, (b - a).normalized().x) * 0.03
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
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	match dir:
		0:
			_add_prism(st, PackedVector2Array([Vector2(0.085, 0.03), Vector2(-0.085, 0.03), Vector2(-0.085, -0.03), Vector2(0.085, -0.03)]), 0.02)
		1:
			_add_prism(st, _circle(0.06, 10), 0.02)
		2:
			var outer: PackedVector2Array = _circle(0.074, 12)
			var inner: PackedVector2Array = _circle(0.036, 12)
			for i: int in 12:
				var j: int = (i + 1) % 12
				for tri: Array[Vector2] in [[outer[i], outer[j], inner[j]] as Array[Vector2], [outer[i], inner[j], inner[i]] as Array[Vector2]]:
					_tri(st, [Vector3(tri[0].x, 0.02, tri[0].y), Vector3(tri[1].x, 0.02, tri[1].y), Vector3(tri[2].x, 0.02, tri[2].y)], Vector3.UP, Color.WHITE)
		_:
			for turn: float in [PI * 0.25, -PI * 0.25]:
				var along: Vector2 = Vector2.from_angle(turn) * 0.082
				var side: Vector2 = along.orthogonal().normalized() * 0.025
				_add_prism(st, PackedVector2Array([along + side, -along + side, -along - side, along - side]), 0.02)
	return _finish(st, key)


static func _circle(radius: float, sides: int) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in sides:
		pts.append(Vector2.from_angle(TAU * i / sides) * radius)
	return pts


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
