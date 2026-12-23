class_name UtilityParts
extends RefCounted
## Shared dimensions keep the geometry, contacts and placement audit in agreement.

const TOP := 0.90
const SHELF := 1.58
const WHITE := Color(0.90, 0.91, 0.86)
const BLUE := Color(0.36, 0.51, 0.53)
const DARK := Color(0.065, 0.075, 0.072)
const OUT := Transform3D(Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN), Vector3.ZERO)


static func mat(k: Kit, name: StringName, color := Color.WHITE) -> Material:
	k.tint = color
	return Mats.of(name)


static func box(k: Kit, root: Node3D, size: Vector3, at: Transform3D, material: StringName, color := Color.WHITE) -> void:
	k.box(size, at, mat(k, material, color))
	Kit.solid(root, size, k.frame * at, Mats.surf(material), Mats.color(material, color))


static func ring(k: Kit, radius: float, y: float, mat_: Material, width := 0.004) -> void:
	var path: Array[Vector3] = []
	for i in 49:
		var a := TAU * i / 48.0
		path.append(Vector3(cos(a) * radius, y, sin(a) * radius))
	k.tube(path, width, Kit.HERE, mat_, false, 0, 8)


static func bounds() -> Dictionary:
	# These are conservative envelopes, including handles and pipe bends. Touching faces are allowed.
	return {
		"Washer": AABB(Vector3(-0.92, 0.0, -4.98), Vector3(0.60, 0.835, 0.555)),
		"Dryer": AABB(Vector3(-0.27, 0.0, -4.98), Vector3(0.58, 0.835, 0.555)),
		"Worktop": AABB(Vector3(-0.95, 0.837, -4.98), Vector3(1.28, 0.063, 0.57)),
		"WarmBasket": AABB(Vector3(-0.83, TOP, -4.91), Vector3(0.54, 0.265, 0.43)),
		"Shelf": AABB(Vector3(-0.94, 1.34, -4.985), Vector3(1.26, 0.24, 0.265)),
		"Litter": AABB(Vector3(-0.06, 0.0, -3.845), Vector3(0.35, 0.12, 0.45)),
		"ScoopHook": AABB(Vector3(0.295, 0.30, -3.72), Vector3(0.035, 0.37, 0.20)),
		"Cleaning": AABB(Vector3(0.04, 0.0, -3.38), Vector3(0.297, 1.65, 0.29)),
		"VacuumDock": AABB(Vector3(0.02, 0.0, -3.04), Vector3(0.31, 0.23, 0.31)),
		"IroningBoard": AABB(Vector3(-1.53, 0.08, -3.30), Vector3(0.13, 1.18, 0.34)),
		"FoodSack": AABB(Vector3(-1.45, 0.0, -4.93), Vector3(0.30, 0.48, 0.24)),
		"Boiler": AABB(Vector3(-1.48, 1.30, -4.98), Vector3(0.40, 0.60, 0.32)),
		"Pipes": AABB(Vector3(-1.51, 0.13, -4.985), Vector3(0.39, 1.17, 0.055)),
		"Shirts": AABB(Vector3(-0.65, 1.87, -4.10), Vector3(0.89, 0.57, 0.04)),
		"Socks": AABB(Vector3(-0.58, 2.23, -4.32), Vector3(0.81, 0.24, 0.02)),
		"DryingLine": AABB(Vector3(-1.46, 2.365, -4.16), Vector3(1.79, 0.14, 0.10)),
	}


static func audit() -> void:
	var envelopes := bounds()
	var doors: Array[AABB] = [AABB(Vector3(-1.6, 0, -4.4), Vector3(0.9, 2.06, 1.0)), AABB(Vector3(-1.2, 0, -3.3), Vector3(1.05, 2.06, 0.9))]
	var names: Array = envelopes.keys()
	for i in names.size():
		var a: AABB = envelopes[names[i]]
		assert(a.position.x >= -1.54 and a.end.x <= 0.34, "Utility outside inner wall: " + str(names[i]))
		assert(a.position.z >= -5.0 and a.end.z <= -2.46, "Utility outside room: " + str(names[i]))
		for d in doors:
			assert(not a.intersects(d), "Utility door clearance: " + str(names[i]))
		for j in range(i + 1, names.size()):
			# Clothes are pegged to the line; their envelope necessarily contains that contact.
			if names[j] == "DryingLine" and names[i] == "Shirts":
				continue
			var b: AABB = envelopes[names[j]]
			assert(not a.grow(-0.00001).intersects(b), "Utility overlap: %s / %s" % [names[i], names[j]])
