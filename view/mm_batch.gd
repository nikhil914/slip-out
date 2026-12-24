class_name MmBatch
extends RefCounted
## Fills one MultiMesh per frame through its raw buffer: one draw call for many pieces,
## no allocations after the first frame.

const STRIDE: int = 20

var node: MultiMeshInstance3D
var capacity: int = 0
var count: int = 0
var _buf: PackedFloat32Array = PackedFloat32Array()


func _init(mesh: Mesh, material: Material, cap: int, parent: Node3D, label: String) -> void:
	capacity = maxi(cap, 1)
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = capacity
	mm.visible_instance_count = 0
	node = MultiMeshInstance3D.new()
	node.name = label
	node.multimesh = mm
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Shaders stretch instances, and the board always fits the camera, so culling has nothing to do.
	node.custom_aabb = AABB(Vector3(-40, -40, -40), Vector3(80, 80, 80))
	parent.add_child(node)
	_buf.resize(capacity * STRIDE)


func begin() -> void:
	count = 0


func add(t: Transform3D, col: Color, custom: Color = Color(0, 0, 0, 0)) -> void:
	if count >= capacity:
		return
	var i: int = count * STRIDE
	var b: Basis = t.basis
	_buf[i] = b.x.x
	_buf[i + 1] = b.y.x
	_buf[i + 2] = b.z.x
	_buf[i + 3] = t.origin.x
	_buf[i + 4] = b.x.y
	_buf[i + 5] = b.y.y
	_buf[i + 6] = b.z.y
	_buf[i + 7] = t.origin.y
	_buf[i + 8] = b.x.z
	_buf[i + 9] = b.y.z
	_buf[i + 10] = b.z.z
	_buf[i + 11] = t.origin.z
	_buf[i + 12] = col.r
	_buf[i + 13] = col.g
	_buf[i + 14] = col.b
	_buf[i + 15] = col.a
	_buf[i + 16] = custom.r
	_buf[i + 17] = custom.g
	_buf[i + 18] = custom.b
	_buf[i + 19] = custom.a
	count += 1


func commit() -> void:
	node.visible = count > 0
	if count == 0:
		return
	node.multimesh.buffer = _buf
	node.multimesh.visible_instance_count = count
