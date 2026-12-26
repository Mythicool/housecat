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


## The trailing plant sits behind the cornice. Local z=0.24 is its front bead,
## x=0.092 the gap between the two opposing cupboard doors.
const SEAM := 0.092


static func pothos(k: Kit, at: Transform3D, vines: int, shade: Kit = null) -> void:
	var home := k.frame
	var dark_home := shade.frame if shade else P.HERE
	var tint := k.tint
	k.frame = home * at
	if shade: shade.frame = dark_home * at
	_cachepot(k, shade)
	var rng := RandomNumberGenerator.new()
	rng.seed = 15
	# Fan the high growth towards the room. Shorter leaves face the plaster.
	for i in 14:
		var a := 2.39996 * i + 0.6
		var direction := Vector3(cos(a), 0, sin(a))
		var back := smoothstep(0.36, 0.95, -direction.z)
		var reach := rng.randf_range(0.038, 0.068) - 0.024 * back
		var height := rng.randf_range(0.167, 0.211) + 0.032 * back
		var tip := direction * reach + Vector3.UP * height
		var root := direction * 0.015 + Vector3.UP * 0.119
		var crown := [root, tip.lerp(root, 0.53) + Vector3.UP * 0.019, tip]
		k.tube(crown, [0.002, 0.0017, 0.001], P.HERE, P.m(k, &"leaf", Color(1.12, 1.09, 0.58)), false, 0, 5)
		var length := rng.randf_range(0.060, 0.085) - 0.020 * back
		_blade(k, shade, tip, direction, length, rng.randf_range(-0.52, 0.24), a, false)
	for i in vines:
		var side := 2.0 * i / maxf(1.0, vines - 1.0) - 1.0
		if absf(side) > 0.9:
			_runner(k, shade, side)
		else:
			_cascade(k, shade, side * 2.0, rng)
	k.frame = home
	k.tint = tint
	if shade: shade.frame = dark_home


## Rolled lip, a bare foot ring and bands of coloured slip under the glaze.
## All colours share the pot's surface. The soil turns inwards, facing up.
static func _cachepot(k: Kit, shade: Kit) -> void:
	var glaze := P.m(k, &"glazed_ceramic", Color("efe9d9"))
	var profile := [[0, 0.003], [0.044, 0.003], [0.046, 0], [0.052, 0], [0.054, 0.002],
			[0.054, 0.006], [0.058, 0.008], [0.059, 0.012], [0.060, 0.019], [0.062, 0.036],
			[0.069, 0.090], [0.070, 0.100], [0.0705, 0.102], [0.071, 0.105], [0.071, 0.106],
			[0.072, 0.113], [0.072, 0.114], [0.073, 0.117], [0.073, 0.120],
			[0.077, 0.121], [0.079, 0.124], [0.079, 0.138], [0.077, 0.141], [0.074, 0.142],
			[0.071, 0.141], [0.069, 0.138], [0.068, 0.119], [0.063, 0.114], [0, 0.114]]
	k.lathe(profile, P.HERE, glaze, 0, 32)
	var buf: Kit.Buf = k._bufs[glaze]
	var first := buf.c.size() - 33 * profile.size()
	for j in [2, 3, 4, 11, 12, 15, 16, 22, 23, 24]:
		var ink := Color("527575")
		if j < 5: ink = Color("c09a78")
		if j == 15 or j == 16: ink = Color("c29b61")
		for i in 33:
			var fade := 0.095 + 0.087 * sin(TAU * i * 7.0 / 32.0 + j * 0.48)
			buf.c[first + j * 33 + i] = ink.lerp(k.tint, fade)
	var soil := P.m(k, &"soil")
	k.lathe([[0.0685, 0.120], [0.054, 0.123], [0.026, 0.126], [0, 0.125]], P.HERE, soil, 0, 24)
	for i in 22:
		var a := 2.39996 * i
		var r := 0.016 + 0.046 * sqrt((i + 0.5) / 22.0)
		var h := 0.126 - maxf(r - 0.026, 0.0) * 0.116
		var chip := Kit.put(r * cos(a), h, r * sin(a), i * 39.0)
		var bark := i % 3 != 0
		k.tint = Color(1.7, 1.4, 1.1) if bark else Color(3.3, 3.5, 3.2)
		var w := 0.0035 if bark else 0.002
		k.lathe([[w, -0.0017], [0.82 * w, 0.0008], [0, 0.0024]],
				chip.scaled_local(Vector3(1.45, 1.0, 0.73)), soil, 0, 5)
	if shade:
		shade.lathe([[0, 0], [0.055, 0], [0.073, 0.120], [0.079, 0.141],
				[0.068, 0.141], [0.067, 0.122], [0, 0.124]], P.HERE, P.dark(shade), 0, 12)


## The outer two runners lie across the crown. Short stems lift each blade
## clear of the bead and the opposing pair of doors can open below them.
static func _runner(k: Kit, shade: Kit, side: float) -> void:
	var path := [Vector3(0.022 * side, 0.121, 0.011), Vector3(0.068 * side, 0.157, 0.045),
			Vector3(0.091 * side, 0.108, 0.115), Vector3(0.127 * side, 0.060, 0.193),
			Vector3(0.177 * side, 0.0445, 0.224), Vector3(0.226 * side, 0.044, 0.233)]
	if side > 0: path.append(Vector3(0.278, 0.046, 0.222))
	_stem(k, shade, path)
	for j in range(1, path.size()):
		var a := j * 2.75 + side
		var direction := Vector3(side * (0.49 + 0.36 * sin(a)), 0, 0.75 + 0.40 * cos(a)).normalized()
		var length := 0.084 - j * 0.006
		_shoot(k, shade, path[j], direction, length, 0.14 + 0.20 * sin(a), a, false)
	# A few of the older, heavier hearts turn down over the front moulding.
	var out := Vector3(0.43 - 0.23 * side, 0, 1).normalized()
	_shoot(k, shade, path[3], out, 0.081, 0.80, side * 1.5, false)
	_shoot(k, shade, path[5], Vector3(-0.36 * side, 0, 0.933), 0.068, 0.72, side + 4.1, false)


## At the seam the available half-width increases with distance from
## the door face. Keep the first bend narrow and fan out below it.
static func _cascade(k: Kit, shade: Kit, side: float, rng: RandomNumberGenerator) -> void:
	var x := SEAM + 0.007 * side
	var z := 0.33 + 0.018 * side
	var path := [Vector3(0.012 * side, 0.121, 0.026),
			Vector3(0.029 * side, 0.171 - 0.012 * absf(side), 0.075),
			Vector3(0.033 + 0.042 * side, 0.111 + 0.018 * side, 0.144 - 0.011 * side),
			Vector3(x + 0.018 * side, 0.055 + 0.004 * side, 0.207),
			Vector3(x + 0.008 * side, 0.0465, 0.235), Vector3(x, 0.033, 0.278),
			Vector3(x, -0.015 * side, z)]
	var p: Vector3 = path[-1]
	var steps := 8 if side == 0 else (5 if side > 0 else 6)
	for j in steps:
		var t := (j + 1.0) / steps
		p.y -= rng.randf_range(0.052, 0.075)
		var spread := 1.0 - exp(-4.0 * t)
		p.x = x + side * 0.018 * spread + 0.006 * t * sin(6.2 * t + side)
		p.z = z + (0.040 + 0.042 * absf(side) - 0.012 * side) * spread + 0.004 * sin(j * 0.91 + side)
		path.append(p)
	_stem(k, shade, path)
	var reach := Vector3(side + 0.12, 0, 0.79).normalized()
	_shoot(k, shade, path[2], reach, 0.075, 0.28, side + 6.0, false)
	_shoot(k, shade, path[4], reach, 0.063, 0.16, side * 3.1, false)
	if side < 0:
		_shoot(k, shade, path[3], Vector3(-0.78, 0, 0.626), 0.078, 0.67, 2.15, false)
	for j in range(6, path.size()):
		var a := side * 2.47 + j * 2.62
		var direction := Vector3(0.90 * cos(a) + 0.60 * side, 0, 0.71 + 0.3 * sin(a)).normalized()
		var length := lerpf(0.075, 0.043, (j - 6.0) / steps) * rng.randf_range(0.90, 1.08)
		var dip := rng.randf_range(0.48, 1.12)
		_shoot(k, shade, path[j], direction, length, dip, a, true, j == path.size() - 1)


static func _stem(k: Kit, shade: Kit, path: Array) -> void:
	var stem := P.m(k, &"leaf", Color(1.14, 1.08, 0.61))
	k.tube(path, [0.0024, 0.0024, 0.0022, 0.0019, 0.0017], P.HERE, stem, true, 1, 5)
	if shade: shade.tube(path, 0.0019, P.HERE, P.dark(shade), false, 0, 3)


static func _shoot(k: Kit, shade: Kit, node: Vector3, direction: Vector3, size: float,
		dip: float, phase: float, hanging: bool, terminal := false) -> void:
	var offset := direction * (0.026 * size / 0.065)
	if hanging:
		offset.x *= 0.52
		offset.z += 0.018
	offset.y = 0.010 + 0.006 * sin(phase) if hanging else 0.021
	if terminal:
		offset.y = -0.008
		dip = 1.14
	var tip := node + offset
	var end := _between_doors(tip) if hanging else tip
	var stalk := [node, node.lerp(end, 0.55) + Vector3.UP * 0.006, end]
	k.tube(stalk, [0.00155, 0.00125, 0.0008], P.HERE,
			P.m(k, &"leaf", Color(1.33, 1.19, 0.65)), false, 0, 5)
	_blade(k, shade, tip, direction, size, dip, phase, hanging)


## At distance d from the hinge plane the available width on either
## side of the centre seam grows at least as d² / (2 * door width).
## Use the same bend on a petiole and the first vertex of its blade.
static func _between_doors(p: Vector3) -> Vector3:
	var reach := maxf(p.z - 0.218, 0.0)
	var limit := maxf(0.004, reach * reach / 0.94)
	p.x = SEAM + limit * tanh((p.x - SEAM) / limit)
	return p


## Unequal lobes turn back past the petiole. An arched, gently twisting
## blade carries the light across the rib instead of reading as a flat card.
const LENGTH := [0.0, 0.06, 0.205, 0.405, 0.61, 0.795, 0.925, 1.0]
const WIDTH := [0.16, 0.315, 0.415, 0.396, 0.30, 0.17, 0.061, 0.006]


static func _blade(k: Kit, shade: Kit, base: Vector3, direction: Vector3, size: float,
		dip: float, phase: float, hanging: bool) -> void:
	var axis := direction * cos(dip) - Vector3.UP * sin(dip)
	var side := direction.cross(Vector3.UP).rotated(axis, 0.42 * sin(phase))
	var face := side.cross(axis)
	var blade := func(u: float, v: float) -> Vector3:
		var row := roundi(7 * v)
		var t: float = LENGTH[row]
		var half_width: float = WIDTH[row]
		var s := 1.0 - 2.0 * u
		var across := s * half_width * (1.0 + 0.09 * s * cos(phase)) + 0.062 * t * t * sin(phase)
		var along := t - 0.144 * sin(2.5 * absf(s)) * pow(1.0 - t, 3.0)
		var fold := half_width * (0.27 * absf(s) - 0.21 * s * s + 0.18 * s * sin(phase + 3.4 * t))
		fold += 0.062 * sin(PI * t) - 0.16 * t * t + 0.018 * s * s * sin(phase + t * 14)
		var p := base + (side * across + axis * along + face * fold) * size
		if hanging:
			p = _between_doors(p)
		else:
			p.z = maxf(-0.112, p.z)
			p.y = maxf(p.y, 0.045 if p.z < 0.247 else 0.005)
		return p
	var green := Color(0.69, 0.92, 0.86).lerp(Color(1.08, 1.12, 0.63), 0.5 + 0.46 * cos(phase))
	var leaf := P.m(k, &"leaf", green)
	k.sheet(6, 7, blade, P.HERE, leaf, Vector2(size * 0.85, size))
	# Lighter streaks fork away from the midrib. Colour the blade vertices
	# themselves so that both faces transmit the same pattern.
	var buf: Kit.Buf = k._bufs[leaf]
	var first := buf.c.size() - 56
	var gold := Color(1.80, 1.39, 0.55)
	for row in 8:
		for col in 7:
			var d := col - 3
			var fleck := sin(phase + 3.7 * row - 1.23 * absf(d)) + 0.7 * sin(1.79 * phase + 2.1 * col)
			var amount := smoothstep(0.70, 1.72, fleck) * (0.42 + 0.24 * sin(phase))
			if d == 0: amount = maxf(amount, 0.28 - 0.032 * row)
			buf.c[first + row * 7 + col] = green.lerp(gold, amount)
	var line := []
	for j in 7: line.append(blade.call(0.5, j / 7.0))
	k.tube(line, [0.00077, 0.00064, 0.00052, 0.00041, 0.00032, 0.00024, 0.00012],
			P.HERE, P.m(k, &"leaf", Color(1.74, 1.45, 0.84)), false, 0, 3)
	if shade:
		# Six triangles per leaf, using the actual edge positions and curl.
		var edge := func(u: float, v: float) -> Vector3:
			var row: int = [0, 2, 4, 7][roundi(3.0 * v)]
			return blade.call(0.07 + u * 0.86, row / 7.0)
		shade.sheet(1, 3, edge, P.HERE, P.dark(shade))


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
