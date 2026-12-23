class_name HallParts
extends RefCounted
## Local +z points away from a wall; contact heights are shared with the loose-object list.

const CONSOLE := Transform3D(Basis(Vector3(0, 0, -1), Vector3.UP, Vector3(1, 0, 0)), Vector3(0.475, 0, 3.8))
const COATS := Transform3D(Basis(Vector3(0, 0, 1), Vector3.UP, Vector3(-1, 0, 0)), Vector3(2.325, 0, 2.1))
const CHEST := Transform3D(Basis(Vector3(-1, 0, 0), Vector3.UP, Vector3(0, 0, -1)), Vector3(-0.72, 0, -1.08))
const TOP := 0.79
const SHELF := 0.22
const LID := 0.528
const RUST := Color("884e40")
const OLIVE := Color("555c47")
const CREAM := Color("e4d6b8")


static func warm() -> void:
	for name: StringName in [&"oak", &"walnut", &"birch", &"brass", &"chrome", &"black_metal", &"painted_wood", &"rubber", &"leather", &"linen", &"cotton", &"knit", &"carpet", &"sisal", &"paper", &"snow", &"glazed_ceramic", &"plastic"]:
		Mats.of(name)


## Vertex colours keep all the different cloth and paint colours in one material surface.
static func m(k: Kit, name: StringName, tint := Color.WHITE) -> Material:
	k.tint = tint
	return Mats.of(name)


static func board(k: Kit, a: Vector3, b: Vector3, mat: Variant, bevel := 0.002) -> void:
	k.box(b - a, (a + b) * 0.5, mat, bevel)


static func solid(root: Node3D, f: Transform3D, a: Vector3, b: Vector3, surf: StringName, color: Color) -> StaticBody3D:
	return Kit.solid(root, b - a, f * Kit.put((a.x + b.x) * 0.5, (a.y + b.y) * 0.5, (a.z + b.z) * 0.5), surf, color)


static func ring(k: Kit, radius: float, y: float, z: float, mat: Material, wire := 0.003) -> void:
	var points: Array = []
	for i in 49:
		var a := TAU * i / 48.0
		points.append(Vector3(cos(a) * radius, y + sin(a) * radius, z))
	k.tube(points, wire, Kit.HERE, mat, false, 0, 7)
