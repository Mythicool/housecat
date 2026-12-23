class_name UtilityCloth
extends RefCounted
## Cloth uses continuous folded sheets with a back and a hem, rather than thin boxes.

const P := preload("res://src/house/furniture/utility_parts.gd")


static func towel(k: Kit, at: Transform3D, size: Vector2, color: Color) -> void:
	var folds := func(u: float, v: float) -> Vector3:
		return Vector3((u - 0.5) * size.x, 0.005 + 0.005 * sin(u * PI * 4 + v * 2) + 0.003 * sin(v * PI), (v - 0.5) * size.y)
	k.sheet(18, 16, folds, at, P.mat(k, &"terry", color), size, 0.003)
	for v: float in [0.035, 0.965]:
		var hem: Array[Vector3] = []
		for i in 19:
			hem.append(folds.call(i / 18.0, v) + Vector3(0, 0.0006, 0))
		k.tube(hem, 0.0014, at, P.mat(k, &"cotton", color * 0.85), false, 0, 6)


static func line(root: Node3D) -> void:
	var k := Kit.new()
	# The cord crosses above the door head. Low garments hang only east of the west swing box.
	var cord: Array[Vector3] = []
	for i in 25:
		var u := i / 24.0
		cord.append(Vector3(lerpf(-1.45, 0.32, u), 2.48 - 0.11 * sin(u * PI), -4.08))
	k.tube(cord, 0.002, Kit.HERE, P.mat(k, &"cotton", Color(0.79, 0.76, 0.66)), false, 0, 6)
	for x: float in [-1.45, 0.32]:
		k.rod(Vector3(x, 2.48, -4.08), Vector3(x, 2.48, -4.15), 0.004, P.mat(k, &"brass"))
	_shirt(k, -0.39, 0.45, 0.50, Color(0.73, 0.80, 0.77))
	_shirt(k, 0.055, 0.31, 0.36, Color(0.85, 0.81, 0.70))
	# Small socks hang further north on their own short cord, avoiding overlapping the shirts.
	k.rod(Vector3(-0.65, 2.43, -4.31), Vector3(0.25, 2.43, -4.31), 0.002, P.mat(k, &"cotton", Color(0.79, 0.76, 0.66)))
	for x: float in [-0.54, -0.34, -0.08, 0.15]:
		_sock(k, Kit.put(x, 2.43, -4.31), Color(0.63, 0.67, 0.72) if x < -0.20 else Color(0.85, 0.80, 0.69))
	k.build(root, "DryingClothes")


static func _shirt(k: Kit, x: float, width: float, height: float, color: Color) -> void:
	var u := (x + 1.45) / 1.77
	var y := 2.48 - 0.11 * sin(u * PI)
	var f := Kit.put(x, y - height, -4.08)
	# Hung upside down by the hem: sleeves and neck are at the bottom, shoulders remain recognisable.
	var outline: Array[Vector2] = [Vector2(-0.29, 1), Vector2(0.29, 1), Vector2(0.29, 0.30), Vector2(0.5, 0.38), Vector2(0.57, 0.12), Vector2(0.31, 0), Vector2(0.12, 0.06), Vector2(0.08, 0.12), Vector2(-0.08, 0.12), Vector2(-0.12, 0.06), Vector2(-0.31, 0), Vector2(-0.57, 0.12), Vector2(-0.5, 0.38), Vector2(-0.29, 0.30)]
	# Vertical strips are clipped against the outline, leaving actual space around the sleeves and neck.
	for i in outline.size():
		var a: Vector2 = outline[i]
		var b: Vector2 = outline[(i + 1) % outline.size()]
		var centre := Vector2(0, 0.46)
		var patch := func(s: float, t: float) -> Vector3:
			var q := centre.lerp(a.lerp(b, s), t)
			return Vector3(q.x * width, q.y * height, 0.012 * sin(q.x * 37 + q.y * 3) * (0.35 + 0.65 * (1 - q.y)))
		k.sheet(5, 8, patch, f, P.mat(k, &"cotton", color), Vector2(width, height), 0.0012)
	var hem: Array[Vector3] = []
	for i in 19:
		var q := i / 18.0 * 0.58 - 0.29
		hem.append(Vector3(q * width, height - 0.004, 0.0042 * sin(q * 37 + 3)))
	k.tube(hem, 0.0014, f, P.mat(k, &"cotton", color * 0.85), false, 0, 6)
	for s: float in [-1.0, 1.0]:
		_peg(k, Vector3(x + s * width * 0.255, y + 0.012, -4.08))


static func _sock(k: Kit, at: Transform3D, color: Color) -> void:
	var outline: Array[Vector2] = [Vector2(-0.027, 0), Vector2(0.027, 0), Vector2(0.026, -0.13), Vector2(0.067, -0.16), Vector2(0.072, -0.184), Vector2(0.057, -0.196), Vector2(-0.019, -0.17), Vector2(-0.030, -0.135)]
	k.extrude(outline, 0.008, at, P.mat(k, &"knit", color), 0.002)
	for i in 6:
		k.rod(at * Vector3(-0.023 + i * 0.009, -0.004, 0.005), at * Vector3(-0.023 + i * 0.009, -0.032, 0.005), 0.0007, P.mat(k, &"cotton", color * 0.85))
	_peg(k, at.origin + Vector3(0, 0.012, 0))


static func _peg(k: Kit, at: Vector3) -> void:
	# These pegs are attached to the cord; spare pegs are registered as loose things instead.
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.008, 0.042, 0.006), Kit.put(at.x, at.y, at.z + s * 0.005, 0, s * 7), P.mat(k, &"birch"), 0.001)
	k.rod(at + Vector3(-0.006, 0.002, 0), at + Vector3(0.006, 0.002, 0), 0.002, P.mat(k, &"brushed_metal"))
