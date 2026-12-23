class_name HallShoes
extends RefCounted
## The tall boot bay has no middle shelf; the other bay holds two more pairs.

const P := preload("res://src/house/furniture/hall_parts.gd")


static func build(root: Node3D) -> void:
	var f := P.COATS
	var k := Kit.new()
	k.frame = f
	var oak := Mats.color("oak")
	for y: float in [0.068, 0.50]:
		for strip in 4:
			var z := 0.048 + strip * 0.079
			k.box(Vector3(1.12, 0.018, 0.068), Vector3(0, y - 0.009, z), P.m(k, &"oak"))
			P.solid(root, f, Vector3(-0.56, y - 0.018, z - 0.034), Vector3(0.56, y, z + 0.034), &"wood", oak)
	for x: float in [-0.545, 0.545]:
		for z: float in [0.035, 0.31]:
			k.box(Vector3(0.026, 0.50, 0.026), Vector3(x, 0.25, z), P.m(k, &"oak"))
			P.solid(root, f, Vector3(x - 0.013, 0, z - 0.013), Vector3(x + 0.013, 0.50, z + 0.013), &"wood", oak)
	for z: float in [0.048, 0.127, 0.206, 0.285]:
		k.box(Vector3(0.60, 0.018, 0.068), Vector3(0.23, 0.266, z), P.m(k, &"oak"))
		P.solid(root, f, Vector3(-0.07, 0.257, z - 0.034), Vector3(0.53, 0.275, z + 0.034), &"wood", oak)
	for x: float in [-0.53, 0.53]:
		k.rod(Vector3(x, 0.08, 0.02), Vector3(x, 0.47, 0.31), 0.004, P.m(k, &"black_metal"))
	k.build(root, "SlattedShoeRack")
	for pair in 3:
		for side in 2:
			var x: float = [-0.425, 0.08, 0.15][pair] + side * 0.145
			var y := 0.275 if pair == 2 else 0.068
			_shoe(root, f * Kit.put(x, y, 0.163, -3.0 if side == 0 else 4.0), pair)


static func _shoe(root: Node3D, f: Transform3D, kind: int) -> void:
	var k := Kit.new()
	k.frame = f
	var c: Color = [Color("513a2c"), Color("b2b6ad"), Color("542b24")][kind]
	var mat: StringName = &"cotton" if kind == 1 else &"leather"
	k.slab(Vector3(0.105, 0.019, 0.268), 0.039, Vector3(0, 0.0095, 0), P.m(k, &"rubber", Color("383833")), 0.003)
	# A continuous leather welt joins the upper to the sole; a cushion-shaped upper left a visible air gap.
	KitchenParts.loft(k, Vector2(0.098, 0.205), 0.035, [[0, 0.018], [0, 0.040], [-0.006, 0.062], [-0.014, 0.077], [-0.024, 0.080]], Vector3(0, 0, 0.022), P.m(k, mat, c), 0.0015, 6, true)
	if kind == 0:
		k.lathe([[0.041, 0.045], [0.044, 0.14], [0.049, 0.29], [0.047, 0.31], [0.040, 0.31], [0.037, 0.29], [0.034, 0.07]], Vector3(0, 0, -0.066), P.m(k, mat, c), 0.002, 20)
		k.box(Vector3(0.013, 0.04, 0.004), Vector3(0, 0.30, -0.116), P.m(k, &"leather", c.lightened(0.1)))
		P.solid(root, f, Vector3(-0.043, 0.080, -0.109), Vector3(0.043, 0.306, -0.023), &"fabric", Mats.color(mat, c))
	else:
		k.lathe([[0.034, 0.04], [0.040, 0.075], [0.037, 0.088], [0.030, 0.088], [0.028, 0.055]], Vector3(0, 0, -0.075), P.m(k, mat, c.darkened(0.10)), 0.001, 18)
	# Crossed laces and loose bows are readable from the cat's eye beside the rack.
	for i in 5:
		var z := -0.025 + i * 0.019
		var y := 0.084 - i * 0.003
		k.rod(Vector3(-0.020, y, z), Vector3(0.020, y - 0.002, z + 0.015), 0.0012, P.m(k, &"cotton", P.CREAM), 0)
		k.rod(Vector3(0.020, y, z), Vector3(-0.020, y - 0.002, z + 0.015), 0.0012, P.m(k, &"cotton", P.CREAM), 0)
		for side: float in [-1.0, 1.0]:
			k.sphere(0.0023, Vector3(side * 0.023, y, z), P.m(k, &"brass"), 6)
	for side: float in [-1.0, 1.0]:
		k.tube([Vector3(0, 0.088, -0.027), Vector3(side * 0.033, 0.096, -0.037), Vector3(side * 0.035, 0.09, -0.012), Vector3(0, 0.088, -0.027), Vector3(side * 0.038, 0.073, 0.005)], 0.0012, Kit.HERE, P.m(k, &"cotton", P.CREAM), true, 0, 5)
	if kind == 1:
		k.tube([Vector3(-0.043, 0.030, 0.095), Vector3(0, 0.032, 0.129), Vector3(0.043, 0.030, 0.095)], 0.003, Kit.HERE, P.m(k, &"rubber", P.CREAM), true, 0, 7)
	k.build(root, ["Boot", "Sneaker", "Oxford"][kind])
	P.solid(root, f, Vector3(-0.0525, 0, -0.134), Vector3(0.0525, 0.019, 0.134), &"plastic", Mats.color("rubber", Color("383833")))
	P.solid(root, f, Vector3(-0.044, 0.019, -0.086), Vector3(0.044, 0.082, 0.114), &"fabric", Mats.color(mat, c))
