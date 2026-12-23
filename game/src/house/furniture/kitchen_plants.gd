class_name KitchenPlants
extends RefCounted
## Plants of the kitchen, leaf by leaf.

const P := preload("res://src/house/furniture/kitchen_parts.gd")


## One leaf in the shape of a heart, flat along -z from `at`, its tip hangs down.
static func heart_leaf(k: Kit, at: Transform3D, size: float, droop: float, color: Color) -> void:
	var f := func(u: float, v: float) -> Vector3:
		var s := u * 2.0 - 1.0
		var w := 1.0 - v                                       # 0 at the stem, 1 at the tip
		var wide := size * 0.46 * pow(sin(PI * pow(clampf(w * 0.93 + 0.05, 0.0, 1.0), 0.62)), 0.85)
		var back := size * 0.10 * absf(s) * (1.0 - w) * (1.0 - w)
		return Vector3(s * wide, -droop * size * w * w + 0.10 * size * absf(s) * sin(PI * w), -w * size + back)
	k.sheet(4, 6, f, at, P.m(k, &"leaf", color), Vector2(size * 0.8, size))


## A hanging plant in a white pot. Its vines fall over the edge at +z and to both sides.
static func pothos(k: Kit, at: Transform3D, vines: int) -> void:
	var home := k.frame
	k.frame = home * at
	k.lathe([[0.0, 0.0], [0.052, 0.0], [0.056, 0.004], [0.073, 0.120], [0.079, 0.122], [0.079, 0.142], [0.071, 0.142], [0.068, 0.118], [0.0, 0.112]], P.HERE, P.m(k, &"glazed_ceramic", Color(0.93, 0.91, 0.86)), 0.002, 32)
	k.lathe([[0.0, 0.122], [0.04, 0.124], [0.069, 0.120]], P.HERE, P.m(k, &"soil"), 0.0, 24)
	var r := RandomNumberGenerator.new()
	r.seed = 15
	var green := func() -> Color: return Color(0.86, 0.96, 0.66).lerp(Color(1.0, 1.0, 0.82), r.randf())
	for i in 13:                                              # leaves over the pot
		var yaw := i * 137.5
		var t := Kit.put(0, 0.125, 0, yaw) * Kit.put(0, r.randf_range(0.03, 0.09), -r.randf_range(0.02, 0.06), 0, r.randf_range(5, 40))
		k.tube([Kit.put(0, 0.12, 0, yaw) * Vector3(0, 0, -0.01), t.origin], [0.002, 0.0016], P.HERE, P.m(k, &"leaf", Color(1.0, 1.0, 0.7)), false, 0, 5)
		heart_leaf(k, t, r.randf_range(0.060, 0.090), r.randf_range(0.2, 0.7), green.call())
	for i in vines:
		var side := lerpf(-1.0, 1.0, i / maxf(vines - 1.0, 1.0))
		var long := r.randf_range(0.32, 0.72) * (1.0 if i % 2 else 0.75)
		var pts := [Vector3(side * 0.03, 0.125, 0.03), Vector3(side * 0.070, 0.150, 0.080), Vector3(side * 0.12 + 0.02, 0.070, 0.165), Vector3(side * 0.15 + 0.03, 0.055, 0.232)]
		var p: Vector3 = pts[3]
		var steps := int(long / 0.075)
		for j in steps:
			p += Vector3(r.randf_range(-0.012, 0.016) + side * 0.004, -0.075, r.randf_range(-0.004, 0.006))
			pts.append(p)
		k.tube(pts, [0.0024, 0.0024, 0.0022, 0.0018], P.HERE, P.m(k, &"leaf", Color(0.95, 0.95, 0.62)), true, 1, 5)
		for j in range(1, pts.size()):
			var young := j / float(pts.size())
			var yaw := (90.0 if j % 2 else -90.0) + 180.0 + r.randf_range(-45, 45)
			var q: Vector3 = pts[j]
			heart_leaf(k, Kit.put(q.x, q.y, q.z, yaw, r.randf_range(-50, -15)), lerpf(0.085, 0.040, young) * r.randf_range(0.85, 1.15), r.randf_range(0.3, 0.8), green.call())
	k.frame = home


## Herbs in a pot of clay, for the window sill. kind: 0 basil, 1 chives, 2 parsley. Used by the loose things.
static func herb(k: Kit, kind: int) -> void:
	k.lathe([[0.0, 0.0], [0.036, 0.0], [0.050, 0.078], [0.055, 0.079], [0.056, 0.096], [0.050, 0.097], [0.047, 0.078], [0.0, 0.074]], P.HERE, P.m(k, &"terracotta"), 0.0015, 28)
	k.lathe([[0.0, 0.084], [0.03, 0.086], [0.049, 0.082]], P.HERE, P.m(k, &"soil"), 0.0, 20)
	var r := RandomNumberGenerator.new()
	r.seed = 40 + kind
	if kind == 1:
		for i in 46:
			var a := r.randf() * TAU
			var d := Vector3(cos(a), 0, sin(a))
			var b := d * r.randf_range(0.0, 0.030) + Vector3(0, 0.083, 0)
			var h := r.randf_range(0.09, 0.17)
			var lean := r.randf_range(0.01, 0.06)
			k.tube([b, b + Vector3(0, h * 0.55, 0) + d * lean * 0.3, b + Vector3(0, h, 0) + d * lean], [0.0014, 0.0013, 0.0006], P.HERE, P.m(k, &"leaf", Color(0.75, 0.95, 0.62)), true, 1, 4)
		return
	for i in 11 if kind == 0 else 15:
		var a := i * 2.39996
		var d := Vector3(cos(a), 0, sin(a))
		var h := r.randf_range(0.07, 0.13)
		var top := d * r.randf_range(0.012, 0.050) + Vector3(0, 0.084 + h, 0)
		k.tube([d * 0.012 + Vector3(0, 0.083, 0), d * 0.014 + Vector3(0, 0.084 + h * 0.6, 0), top], [0.0019, 0.0016, 0.0011], P.HERE, P.m(k, &"leaf", Color(0.95, 1.0, 0.7)), true, 0, 5)
		for j in 5:
			var size := r.randf_range(0.026, 0.044) if kind == 0 else r.randf_range(0.018, 0.027)
			var t := Transform3D(Basis(Vector3.UP, a + j * 1.7), top - Vector3(0, 0.010 * (j / 2), 0)) * Kit.put(0, 0, 0, 0, r.randf_range(-5, 45))
			heart_leaf(k, t, size, 0.5, Color(0.80, 1.0, 0.62).lerp(Color(0.95, 1.0, 0.7), r.randf()))
