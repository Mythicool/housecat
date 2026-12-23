class_name HumanMake
extends RefCounted
## Makes the meshes of Robin from the shape (shaders/human/shape.gdshaderinc) and keeps them in user://cache.

const VERSION := 1               ## raise it when the numbers in this file change
const FACE := preload("res://shaders/human/face.gdshaderinc")
const CLOTH := preload("res://shaders/human/cloth.gdshaderinc")
const SHAPE := preload("res://shaders/human/shape.gdshaderinc")
const FORMAT := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)

## What SdfMesher needs for each piece. Metres.
static var specs := {
	"head": {"part": 0, "bounds": AABB(Vector3(-0.162, 1.374, -0.136), Vector3(0.324, 0.356, 0.252)), "cell": 0.0034, "triangles": 9000, "error": 0.0004, "detail": [
		{"bounds": AABB(Vector3(-0.0620, 1.484, -0.130), Vector3(0.124, 0.158, 0.088)), "cell": 0.0012, "triangles": 15000, "error": 0.00010, "detail": [
			{"bounds": AABB(Vector3(-0.0500, 1.5935, -0.0950), Vector3(0.100, 0.0270, 0.0260)), "cell": 0.00055, "triangles": 13000, "error": 0.00004},
			{"bounds": AABB(Vector3(-0.0300, 1.5250, -0.1080), Vector3(0.060, 0.0220, 0.0420)), "cell": 0.00055, "triangles": 7000, "error": 0.00006}]},
		{"bounds": AABB(Vector3(-0.0960, 1.555, -0.018), Vector3(0.034, 0.080, 0.052)), "cell": 0.0011, "triangles": 3500, "error": 0.00012},
		{"bounds": AABB(Vector3(0.0620, 1.555, -0.018), Vector3(0.034, 0.080, 0.052)), "cell": 0.0011, "triangles": 3500, "error": 0.00012}]},
	"hand_r": {"part": 1, "bounds": AABB(Vector3(0.420, 0.795, -0.135), Vector3(0.230, 0.270, 0.180)), "cell": 0.0013, "triangles": 9000, "error": 0.00014},
	"hand_l": {"part": 1, "bounds": AABB(Vector3(-0.650, 0.795, -0.135), Vector3(0.230, 0.270, 0.180)), "cell": 0.0013, "triangles": 9000, "error": 0.00014},
	"sweater": {"part": 2, "bounds": AABB(Vector3(-0.590, 0.850, -0.170), Vector3(1.180, 0.640, 0.340)), "cell": 0.0046, "triangles": 26000, "error": 0.0006},
	"trousers": {"part": 3, "bounds": AABB(Vector3(-0.290, 0.090, -0.140), Vector3(0.580, 0.935, 0.300)), "cell": 0.0046, "triangles": 17000, "error": 0.0006},
	"sock_r": {"part": 4, "bounds": AABB(Vector3(0.105, -0.004, -0.185), Vector3(0.150, 0.226, 0.305)), "cell": 0.0024, "triangles": 5000, "error": 0.0004},
	"sock_l": {"part": 4, "bounds": AABB(Vector3(-0.255, -0.004, -0.185), Vector3(0.150, 0.226, 0.305)), "cell": 0.0024, "triangles": 5000, "error": 0.0004},
}

static var log_text := ""
static var _tool: SdfMesher


static func mesher() -> SdfMesher:
	if _tool == null: _tool = SdfMesher.new(HumanBones.glsl() + FACE.code + CLOTH.code + SHAPE.code, HumanBones.order.size(), 4)
	return _tool


static func close() -> void:
	if _tool == null: return
	log_text += _tool.log_text
	_tool.free_all()
	_tool = null


## The arrays of one or more pieces as one.
static func arrays(pieces: Array) -> Array:
	var all := []
	for n: String in pieces:
		var a := mesher().mesh(specs[n])
		if a.is_empty(): return []
		all = a if all.is_empty() else SdfMesher.joined(all, a)
	return all


## In the format of the graphics card, so that the cache can be read without any work.
static func pack(a: Array) -> Dictionary:
	var b := a.duplicate()
	if b[Mesh.ARRAY_CUSTOM1] != null:              # the normal of the rest pose
		var n: PackedVector3Array = b[Mesh.ARRAY_NORMAL]
		var to := PackedByteArray()
		to.resize(n.size() * 4)
		for i in n.size():
			for k in 3: to[i * 4 + k] = roundi(n[i][k] * 127.0 + 128.0)
		b[Mesh.ARRAY_CUSTOM1] = to
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b, [], {}, FORMAT)
	return (m.get("_surfaces") as Array)[0]


static func mesh(surface: Dictionary) -> ArrayMesh:
	var m := ArrayMesh.new()
	m.set("_surfaces", [surface])
	return m
