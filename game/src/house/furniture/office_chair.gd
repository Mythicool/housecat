class_name OfficeChair
extends RefCounted
## The looks of the office chair. It turns and rolls: SwivelChair (src/goat/toys) is the body with castors and gas lift, its seat is a body of its own.

const P := preload("res://src/house/furniture/office_parts.gd")


static func build(root: Node3D) -> void:
	var chair := SwivelChair.new()
	chair.transform = Transform3D(Basis.IDENTITY, P.CHAIR)
	root.add_child(chair)
	var k := Kit.new()
	k.cylinder(0.028, 0.29, Vector3(0, 0.09, 0), P.m(k, &"black_metal"))
	k.cylinder(0.018, 0.17, Vector3(0, 0.27, 0), P.m(k, &"brushed_metal"))
	chair.solid(Vector3(0.055, 0.36, 0.055), Kit.put(0, 0.24, 0), &"metal", Mats.color(&"black_metal"))
	for i in 5:
		var a := TAU * i / 5.0 + 0.18
		var d := Vector3(cos(a), 0, sin(a))
		var end := d * 0.285
		k.tube([Vector3(0, 0.14, 0), d * 0.13 + Vector3(0, 0.12, 0), end + Vector3(0, 0.068, 0)], [0.022, 0.019, 0.012], Kit.HERE, P.m(k, &"black_metal"), true, 2, 10)
		k.cylinder(0.008, 0.025, end + Vector3(0, 0.045, 0), P.m(k, &"brushed_metal"))
		for side: float in [-1.0, 1.0]:
			k.cylinder(0.029, 0.014, Kit.put(end.x, 0.029, end.z, -rad_to_deg(a), 0, 90) * Kit.put(0, side * 0.010, 0), P.m(k, &"rubber", P.INK), 0.003)
		chair.solid(Vector3(0.065, 0.058, 0.065), Kit.put(end.x, 0.029, end.z), &"plastic", Mats.color(&"rubber", P.INK))
	k.build(chair, "FiveCastors")
	var upper := chair.seat
	upper.transform = Kit.put(0, 0.42, 0, -9)
	upper.add_to_group(&"swivel")
	k = Kit.new()
	k.slab(Vector3(0.47, 0.026, 0.45), 0.065, Vector3(0, 0.006, 0), P.m(k, &"plastic", P.INK))
	k.pillow(Vector3(0.47, 0.07, 0.45), Vector3(0, 0.039, 0), P.m(k, &"linen", P.GREEN), 0.002, 0.018, 0.85)
	chair.solid(Vector3(0.45, 0.080, 0.43), Kit.put(0, 0.026, 0), &"fabric", Mats.color(&"linen", P.GREEN), upper)
	for side: float in [-1.0, 1.0]:
		k.tube([Vector3(side * 0.18, -0.025, 0.15), Vector3(side * 0.21, 0.12, 0.23), Vector3(side * 0.18, 0.31, 0.28)], 0.012, Kit.HERE, P.m(k, &"black_metal"), true, 1, 8)
		k.tube([Vector3(side * 0.20, 0, 0.12), Vector3(side * 0.28, 0.12, 0.12), Vector3(side * 0.28, 0.20, -0.02)], 0.012, Kit.HERE, P.m(k, &"black_metal"), true, 2, 8)
		k.slab(Vector3(0.052, 0.028, 0.25), 0.012, Kit.put(side * 0.28, 0.21, 0.015), P.m(k, &"rubber", P.INK))
		chair.solid(Vector3(0.052, 0.028, 0.25), Kit.put(side * 0.28, 0.21, 0.015), &"fabric", Mats.color(&"rubber", P.INK), upper)
	var back := Kit.put(0, 0.29, 0.25, 0, 10)
	k.pillow(Vector3(0.44, 0.065, 0.39), back * Kit.put(0, 0, 0, 0, 90), P.m(k, &"linen", P.GREEN), 0.002, 0.015, 0.8)
	chair.solid(Vector3(0.43, 0.38, 0.065), back, &"fabric", Mats.color(&"linen", P.GREEN), upper)
	k.rod(Vector3(0.08, -0.035, 0), Vector3(0.26, -0.035, -0.04), 0.005, P.m(k, &"black_metal"))
	k.sphere(Vector3(0.025, 0.012, 0.018), Vector3(0.26, -0.035, -0.04), P.m(k, &"plastic", P.INK), 12)
	# A cardigan rests over the back in continuous folds, with its hem above the wheels.
	k.sheet(24, 24, func(u: float, v: float) -> Vector3:
		var x := (u - 0.5) * 0.35
		var t := v * PI
		var y := 0.49 - 0.31 * v + 0.010 * sin(u * 8.0 * PI) * sin(t)
		return Vector3(x, y, 0.25 + (y - 0.29) * 0.176 + 0.042 + 0.007 * cos(u * 8.0 * PI)), Kit.HERE, P.m(k, &"knit", Color("b69475")), Vector2(0.35, 0.50), 0.004)
	k.build(upper, "UpholsteryAndCardigan")
	upper.set_meta("scratch", true)
