class_name BathParts
extends RefCounted
## Shared dimensions keep props, visible surfaces and collision boards coincident.

const TUB := Vector3(0.86, 0, -4.11)
const BASIN := Transform3D(Basis(Vector3(0, 0, 1), Vector3.UP, Vector3(-1, 0, 0)), Vector3(2.81, 0, -4.43))
const TOILET := Transform3D(Basis(Vector3(0, 0, 1), Vector3.UP, Vector3(-1, 0, 0)), Vector3(2.80, 0, -3.59))
const BASKET := Vector3(0.77, 0, -2.79)
const STOOL := Vector3(1.72, 0, -4.63)
const MAT := Vector3(1.59, 0, -3.91)
const SAGE := Color(0.49, 0.61, 0.57)
const CREAM := Color(0.91, 0.86, 0.74)
const SHELF_TOP := 1.385
const COUNTER := 0.84
## Footprints include handles and protruding hardware; thin wall finishes are excluded.
const PLACES := {
	"Tub": Rect2(0.52, -4.92, 0.68, 1.62),
	"Basin": Rect2(2.30, -4.79, 0.52, 0.72),
	"Toilet": Rect2(2.16, -3.80, 0.66, 0.42),
	"Basket": Rect2(0.55, -3.00, 0.44, 0.42),
	"Stool": Rect2(1.55, -4.80, 0.34, 0.34),
	"Mat": Rect2(1.29, -4.24, 0.60, 0.66),
	"Scales": Rect2(2.38, -2.98, 0.32, 0.30),
}


static func m(k: Kit, name: StringName, tint := Color.WHITE) -> Material:
	k.tint = tint
	return Mats.of(name)


static func board(k: Kit, root: Node3D, size: Vector3, at: Variant, mat: StringName, tint := Color.WHITE, bevel := 0.002) -> StaticBody3D:
	k.box(size, at, m(k, mat, tint), bevel)
	var xf: Transform3D = at if at is Transform3D else Transform3D(Basis.IDENTITY, at as Vector3)
	return Kit.solid(root, size, k.frame * xf, Mats.surf(mat), Mats.color(mat, tint))


static func solid(root: Node3D, size: Vector3, at: Transform3D, mat: StringName, tint := Color.WHITE) -> StaticBody3D:
	return Kit.solid(root, size, at, Mats.surf(mat), Mats.color(mat, tint))


## Kitchen's rounded rectangular lathe is independent of its cabinetry and prints.
static func loft(k: Kit, size: Vector2, radius: float, profile: Array, at: Variant, mat: Material, lid := false) -> void:
	KitchenParts.loft(k, size, radius, profile, at, mat, 0.003, 8, lid)


static func ring(k: Kit, width: float, depth: float, radius: float, y: float, at: Variant, mat: Material, wire: float) -> void:
	var points: Array = []
	for q: Vector2 in Kit.round_rect(width, depth, radius, 8):
		points.append(Vector3(q.x, y, q.y))
	points.append(points[0])
	k.tube(points, wire, at, mat, false, 0, 10)


static func check_places() -> void:
	var door := Rect2(1.2, -3.35, 1.05, 0.95)
	var names: Array = PLACES.keys()
	for i in names.size():
		var a: Rect2 = PLACES[names[i]]
		assert(not a.intersects(door), "Bath doorway: " + str(names[i]))
		assert(Plan.ROOMS[&"bath"].encloses(a), "Bath boundary: " + str(names[i]))
		for j in range(i + 1, names.size()):
			var b: Rect2 = PLACES[names[j]]
			assert(not a.intersects(b), "Bath overlap: %s / %s" % [names[i], names[j]])


## Check the generated boxes too, so a later handle or pipe cannot silently foul the door.
static func check_geometry(room: Node3D) -> void:
	var door := AABB(Vector3(1.2, 0.001, -3.35), Vector3(1.05, 2.1, 0.95))
	# Apply the 0.2 mm tolerance to the opening. Shrinking the flat water
	# surface would give it a negative height and invalidate the test.
	var clearance := door.grow(-0.0002)
	var meshes := room.find_children("*", "MeshInstance3D", true, false)
	for node: MeshInstance3D in meshes:
		# Shadow cells combine separate pieces on opposite sides of the door.
		# The originals, their solids and the full lid sweeps are checked below.
		if node.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			continue
		# This mesh wraps all four walls; its individual collision boards check the door gap.
		if node.name == &"TileWainscot":
			continue
		var bounds: AABB = node.global_transform * node.get_aabb()
		assert(not bounds.intersects(clearance), "Bath mesh in doorway: " + str(node.get_path()))
	for node: CollisionShape3D in room.find_children("*", "CollisionShape3D", true, false):
		var shape := node.shape as BoxShape3D
		if shape == null:
			continue
		var bounds: AABB = node.global_transform * AABB(-shape.size * 0.5, shape.size)
		assert(not bounds.intersects(clearance), "Bath solid in doorway: " + str(node.get_parent().name))
	# Check all four moving leaves through their whole travel, then restore the starting pose.
	var leaves := 0
	for leaf: Leaf in room.find_children("*", "AnimatableBody3D", true, false):
		leaves += 1
		var before := leaf.amount
		for i in 17:
			leaf.place(i / 16.0)
			for node: MeshInstance3D in leaf.find_children("*", "MeshInstance3D", true, false):
				var bounds: AABB = node.global_transform * node.get_aabb()
				assert(not bounds.intersects(door), "Bath moving leaf in doorway: " + str(leaf.name))
		leaf.place(before)
	assert(leaves == 4, "Bath requires two cabinet doors and two lids")
	if World.arg("bath_audit") != "":
		print("Bath: 7 disjoint footprints, ", meshes.size(), " mesh nodes; doorway clear, ", leaves, " leaf sweeps checked")
