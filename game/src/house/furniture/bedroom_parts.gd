class_name BedroomParts
extends RefCounted
## Shared dimensions keep contact heights and the loose-object list in agreement.

const BED := Vector3(4.65, 0, 0.145)
const LEFT := Vector3(3.40, 0, -0.52)
const RIGHT := Vector3(5.99, 0, -0.49)
const LEFT_TOP := 0.56
const RIGHT_TOP := 0.515
const DRESSER := Vector3(3.13, 0, 4.66)
const DRESSER_TOP := 0.94
const SHELF_TOP := 1.30
const CREAM := Color(0.94, 0.90, 0.80)
const BLUE := Color(0.37, 0.49, 0.54)
const WOOL := Color(0.57, 0.31, 0.23)
const PAINT := Color(0.76, 0.78, 0.69)


static func m(k: Kit, name: StringName, tint := Color.WHITE) -> Material:
	return KitchenParts.m(k, name, tint)


static func block(root: Node3D, k: Kit, size: Vector3, at: Transform3D, mat: StringName, tint := Color.WHITE, bevel := 0.003) -> StaticBody3D:
	k.box(size, at, m(k, mat, tint), bevel)
	return Kit.solid(root, size, k.frame * at, Mats.surf(mat), Mats.color(mat, tint))


static func leg(root: Node3D, k: Kit, x: float, z: float, height: float, mat := &"oak") -> void:
	k.tube([Vector3(x, height, z), Vector3(x, 0.006, z)], [0.024, 0.016], Kit.HERE, m(k, mat), false, 1, 8)
	Kit.solid(root, Vector3(0.044, height, 0.044), k.frame * Kit.put(x, height * 0.5, z), &"wood", Mats.color(mat))


static func pull(k: Kit, at: Vector3) -> void:
	KitchenParts.bar(k, at + Vector3(-0.055, 0, 0), at + Vector3(0.055, 0, 0), 0.025, 0.004, m(k, &"brass"))


## A broad, safe landing is more useful than a single enormous box filling the space beneath it.
static func shelf(root: Node3D, k: Kit, size: Vector3, at: Transform3D, mat := &"oak", tint := Color.WHITE) -> void:
	k.slab(size, 0.012, at, m(k, mat, tint))
	Kit.solid(root, size, k.frame * at, Mats.surf(mat), Mats.color(mat, tint))


static func lamp(root: Node3D, at: Transform3D, id: StringName, ceramic: bool) -> void:
	var node := Node3D.new()
	node.name = "BedLampLeft" if ceramic else "BedLampRight"
	node.transform = at
	root.add_child(node)
	var k := Kit.new()
	if ceramic:
		k.lathe([[0, 0], [0.044, 0], [0.064, 0.018], [0.074, 0.09], [0.053, 0.16], [0.018, 0.19], [0, 0.19]], Kit.HERE, m(k, &"glazed_ceramic", BLUE), 0.002, 32)
	else:
		k.lathe([[0, 0], [0.068, 0], [0.070, 0.008], [0.061, 0.018], [0.012, 0.025], [0.008, 0.20], [0, 0.20]], Kit.HERE, m(k, &"brass"), 0.002, 32)
	k.cylinder(0.012, 0.052, Vector3(0, 0.19, 0), m(k, &"brass"))
	# The translucent fabric receives the actual registered light; no extra shader or image is needed.
	k.lathe([[0.116, 0.19], [0.074, 0.37], [0.072, 0.37], [0.114, 0.19]], Kit.HERE, m(k, &"curtain", CREAM), 0.0, 48)
	for edge: Vector2 in [Vector2(0.115, 0.19), Vector2(0.073, 0.37)]:
		var ring: Array[Vector3] = []
		for i: int in 49:
			var a := TAU * i / 48.0
			ring.append(Vector3(cos(a) * edge.x, edge.y, sin(a) * edge.x))
		k.tube(ring, 0.002, Kit.HERE, m(k, &"linen", CREAM), false, 0, 5)
	k.sphere(Vector3(0.022, 0.03, 0.022), Vector3(0, 0.272, 0), m(k, &"porcelain"), 12)
	k.build(node, "Lamp")
	Kit.solid(node, Vector3(0.13, 0.19, 0.13), Kit.put(0, 0.095, 0), &"ceramic" if ceramic else &"metal", Mats.color(&"glazed_ceramic", BLUE) if ceramic else Mats.color(&"brass"))
	if World.light != null:
		World.light.add_lamp(id, node, Color(1.0, 0.84, 0.64), 0.34 if ceramic else 0.29, 3.8, Vector3(0, 0.272, 0))
	# Cords follow the back of each table, leaving the landing area clear.
	var wire := Kit.new()
	wire.tube([Vector3(0, 0.012, -0.035), Vector3(0.015, -0.02, -0.11), Vector3(0.02, -at.origin.y + 0.018, -0.14), Vector3(-0.08, -at.origin.y + 0.004, -0.18)], 0.0028, at, m(wire, &"rubber", Color(0.19, 0.17, 0.15)), false, 1, 6)
	wire.build(root, "LampCord")
