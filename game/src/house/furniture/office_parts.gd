class_name OfficeParts
extends RefCounted
## Contact heights and local frames are shared with the loose-object list.

const DESK := Vector3(4.9, 0, -4.565)
const TOP := 0.76
const CHAIR := Vector3(5.10, 0.009, -3.86)
const SHELF := Transform3D(Basis(Vector3(0, 0, -1), Vector3.UP, Vector3.RIGHT), Vector3(3.01, 0, -4.13))
const BOARDS: Array[float] = [0.10, 0.46, 0.82, 1.18, 1.54, 1.90]
const CABINET := Vector3(3.35, 0, -2.99)
const CAB_TOP := 0.57
const INK := Color("252b2d")
const GREEN := Color("4f625c")
const CREAM := Color("e4dfce")
const RUST := Color("9b5d43")


static func warm() -> void:
	for mat: StringName in [&"oak", &"birch", &"walnut", &"painted_wood", &"black_metal", &"brushed_metal", &"brass", &"plastic", &"rubber", &"glass", &"leather", &"linen", &"knit", &"carpet", &"paper", &"cardboard", &"cork", &"porcelain"]:
		Mats.of(mat)


static func m(k: Kit, mat: StringName, tint := Color.WHITE) -> Material:
	return KitchenParts.m(k, mat, tint)


static func block(root: Node3D, k: Kit, size: Vector3, at: Transform3D, mat: StringName, tint := Color.WHITE, bevel := 0.003) -> StaticBody3D:
	k.box(size, at, m(k, mat, tint), bevel)
	return Kit.solid(root, size, k.frame * at, Mats.surf(mat), Mats.color(mat, tint))


static func board(root: Node3D, k: Kit, size: Vector3, at: Transform3D, mat := &"oak", tint := Color.WHITE) -> void:
	k.slab(size, 0.012, at, m(k, mat, tint))
	Kit.solid(root, size, k.frame * at, Mats.surf(mat), Mats.color(mat, tint))


static func pull(k: Kit, at: Vector3) -> void:
	KitchenParts.bar(k, at + Vector3(-0.055, 0, 0), at + Vector3(0.055, 0, 0), 0.023, 0.0035, m(k, &"brass"))


## A separate node lets later interaction turn the upper chair without rotating its wheels.
static func node(root: Node3D, title: String, at: Transform3D, group := &"") -> Node3D:
	var n := Node3D.new()
	n.name = title
	n.transform = at
	root.add_child(n)
	if group != &"":
		n.add_to_group(group)
	return n
