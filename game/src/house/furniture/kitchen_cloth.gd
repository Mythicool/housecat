class_name KitchenCloth
extends RefCounted
## Cloth of the kitchen: towels over a bar, folded blinds in the windows, the striped runner before the sink, a cushion for a chair.

const P := preload("res://src/house/furniture/kitchen_parts.gd")


## A towel over a bar that runs along x. at: the highest line of the bar, +z is its front. front, back: how far it hangs down. colors: cloth, stripes.
static func towel(k: Kit, at: Transform3D, width: float, front: float, back: float, colors: Array, r := 0.010) -> void:
	var n := FastNoiseLite.new()
	n.seed = int(width * 1000.0 + front * 77.0)
	n.frequency = 3.0
	var arc := (r + 0.002) * PI
	var all := front + back + arc
	var over := func(u: float, v: float) -> Vector3:
		var s := v * all - back                                    # way along the cloth: below 0 behind the bar, above arc before it
		var x := (u - 0.5) * width
		var hang := maxf(-s, s - arc)
		var side := 1.0 if s > arc * 0.5 else -1.0
		var a := clampf(s / arc, 0.0, 1.0) * PI
		var soft := smoothstep(0.0, 0.20, hang)                     # folds grow from the bar down
		var low := hang / (front if side > 0.0 else back)
		var turn := u * TAU + 0.5 * n.get_noise_2d(s * 0.8, side * 3.0)
		var fold := 0.62 * sin(turn * 1.55 + 0.9) + 0.38 * sin(turn * 2.9 + 2.3 + 0.8 * low)
		fold = signf(fold) * pow(absf(fold), 0.8)                   # round backs, narrow valleys
		# the front leans forward and the back hangs flatter, so the two halves never cut through each other
		var wave := soft * ((0.009 + 0.0125 * fold) if side > 0.0 else (-0.003 + 0.0045 * fold)) + 0.006 * soft * n.get_noise_2d(u * 0.9, s * 1.2 + side * 4.0)
		var corner := pow(absf(u * 2.0 - 1.0), 5.0) * smoothstep(0.72, 1.0, low) * side
		x *= 1.0 - 0.085 * soft + 0.02 * n.get_noise_1d(s * 2.0)    # folds take away width
		x += 0.010 * soft * side * low
		var y := (r + 0.002) * sin(a) - hang * (1.0 + 0.055 * (u - 0.5) * side) - r - 0.004 * soft * fold + 0.010 * corner
		return Vector3(x, y, side * (r + 0.002) * absf(cos(a)) + wave + maxf(corner, 0.0) * 0.012)
	# strips side by side: cloth, stripe, cloth ... They share their edges, so the stripes follow every fold
	var cuts := [0.0, 0.055, 0.085, 0.105, 0.120, 0.880, 0.895, 0.915, 0.945, 1.0]
	for i in cuts.size() - 1:
		var a: float = cuts[i]
		var b: float = cuts[i + 1]
		k.sheet(30 if b - a > 0.5 else 2, 30, func(u: float, v: float) -> Vector3: return over.call(lerpf(a, b, u), v), at, P.m(k, &"cotton", colors[i % 2], 2.0), Vector2(width * (b - a), all), 0.0028)


## A raised Roman blind. The two windows have different drops, so the weight
## pocket takes its height out of the folded portion, even over the short west one.
static func blind(k: Kit, at: Transform3D, width: float, flat := 0.12, folds := 4) -> void:
	var linen := Color("eee0c6")
	var sage := Color("788964")
	var ochre := Color("bf8b47")
	var w := width - 0.008
	var hem := 0.025
	var drop := flat + 0.045 * folds - hem
	var pitch := (drop - flat) / float(folds)
	var bays := maxi(2, roundi(width / 0.60))
	var across := bays * 10
	# Each section turns under itself before rising back to the next lift seam.
	# The curve needs more samples than the flat fabric above it.
	var section := [Vector2(0.21, 0.26), Vector2(0.51, 0.65), Vector2(0.79, 0.91),
		Vector2(0.96, 1.0), Vector2(1.07, 0.94), Vector2(1.13, 0.76),
		Vector2(1.11, 0.46), Vector2(1.06, 0.18), Vector2(1.0, 0.0)]
	var profile := PackedVector2Array()
	var top := maxi(1, ceili(flat / 0.021))
	for j in top + 1:
		profile.append(Vector2(flat * j / top, 0.0))
	for fold in folds:
		for p: Vector2 in section:
			profile.append(Vector2(flat + (fold + p.x) * pitch, p.y * (0.030 + 0.003 * fold)))
	var field := func(u: float, v: float) -> Vector3:
		if v >= 1.0:
			return Vector3((u - 0.5) * w, -drop, 0.0) # shared edge with the weight pocket
		var row := profile[roundi(v * (profile.size() - 1))]
		var t := minf(row.x / drop, 1.0)
		var slack := sin(PI * t)
		var bay := (u - 0.07) * bays / 0.86
		var dip := sin(PI * bay)
		var ripple := sin(bay * 5.4 + t * 1.6) + 0.46 * sin(bay * 13.7 - t * 2.7)
		var fall := row.x + slack * (0.011 * dip * dip + 0.0018 * ripple)
		var depth := row.y * (0.96 + 0.09 * ripple) + slack * 0.004 * ripple * smoothstep(0.02, 0.05, row.x)
		depth -= 0.002 * (1.0 - smoothstep(0.0, 0.018, row.x)) # fixed to the face of the headrail
		return Vector3((u - 0.5) * w, -fall, depth)
	# Narrow woven borders share the fold profile, including the underside of each lip.
	var cuts := [0.0, 0.009, 0.025, 0.030, 0.034, w - 0.034, w - 0.030, w - 0.025, w - 0.009, w]
	var bands := [linen, sage, linen, ochre, linen, ochre, linen, sage, linen]
	for i in bands.size():
		var a: float = cuts[i]
		var b: float = cuts[i + 1]
		k.sheet(across if i == 4 else 1, profile.size() - 1, func(u: float, v: float) -> Vector3:
			return field.call(lerpf(a, b, u) / w, v), at, P.m(k, &"curtain", bands[i]), Vector2(b - a, flat + folds * 0.093))
	# A rod in a sewn sleeve keeps the last edge level. Its rounded bottom
	# and the return towards the glass are both visible looking up from the floor.
	var sleeve := [Vector2.ZERO, Vector2(0.004, 0.002), Vector2(0.007, 0.002),
		Vector2(0.010, 0.006), Vector2(0.018, 0.010), Vector2(0.023, 0.008),
		Vector2(hem, 0.003), Vector2(0.023, -0.002), Vector2(0.018, -0.004), Vector2(0.003, -0.003), Vector2.ZERO]
	for band: Array in [[0, 1, linen], [1, 2, ochre], [2, 3, linen], [3, 5, sage], [5, 10, linen]]:
		var first: int = band[0]
		var count: int = band[1] - first
		k.sheet(across, count, func(u: float, v: float) -> Vector3:
			var p: Vector2 = sleeve[first + roundi(v * count)]
			return Vector3((u - 0.5) * w, -drop - p.x, p.y),
			at, P.m(k, &"curtain", band[2]), Vector2(w, count * 0.005))
	k.box(Vector3(width, 0.022, 0.020), at * Kit.put(0, -0.008, -0.012), P.white(k), 0.002)
	for side: float in [-1.0, 1.0]:
		var bracket := at * Kit.put(side * (width * 0.5 - 0.013), -0.009, 0)
		k.box(Vector3(0.024, 0.023, 0.005), bracket, P.m(k, &"painted_wood", P.SAGE), 0.001)
		k.cylinder(0.0034, 0.0018, bracket * Kit.put(0, 0, 0.002, 0, 90), P.brass(k), 0.0006)
		k.cylinder(0.0067, 0.006, at * Kit.put(side * width * 0.5, -drop - 0.018, 0.003, 0, 0, side * 90), P.brass(k), 0.0006)


## A flat woven rug with stripes and fringes. It lies along x. The cat can surf on it, see RugSurf: that is why it has so many points and a back.
static func runner(root: Node3D, at: Transform3D, long := 1.62, wide := 0.60) -> void:
	var k := Kit.new()
	var turn := Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3.ZERO)          # x to z
	k.frame = turn
	var n := FastNoiseLite.new()
	n.seed = 12
	n.frequency = 1.1
	var base := Color(0.86, 0.81, 0.70)
	var rust := Color(0.66, 0.33, 0.22)
	var green := Color(0.40, 0.46, 0.35)
	var bands := [[0.045, base], [0.040, rust], [0.012, base], [0.012, rust], [0.10, base], [0.022, green], [0.014, base], [0.022, green], [0.11, base], [0.012, rust], [0.012, base], [0.040, rust]]
	bands = bands + [[1.0 - 2.0 * 0.441, base]] + _back(bands)
	var x := 0.0
	for b: Array in bands:
		var x0 := x
		var x1: float = x + b[0] * long
		var cells := clampi(ceili((x1 - x0) / 0.03), 1, 24)
		k.sheet(cells, 10, func(u: float, v: float) -> Vector3:
			var px := lerpf(x0, x1, u) - long * 0.5
			var pz := (v - 0.5) * wide * (1.0 + 0.012 * n.get_noise_1d(px * 4.0))
			return Vector3(px + 0.006 * n.get_noise_2d(pz * 5.0, 3.0), 0.0072 + 0.0035 * n.get_noise_2d(px * 3.0, pz * 3.0) - 0.004 * pow(absf(v * 2.0 - 1.0), 12.0), pz), P.HERE, P.m(k, &"linen", b[1], 2.5), Vector2(x1 - x0, wide), 0.0035)
		x = x1
	for s: float in [-1.0, 1.0]:
		for i in 34:
			var z := (i / 33.0 - 0.5) * wide * 0.985
			var a := s * long * 0.5
			k.tube([Vector3(a - s * 0.004, 0.007, z), Vector3(a + s * 0.028, 0.003, z + 0.008 * n.get_noise_1d(i * 5.0)), Vector3(a + s * 0.055, 0.0022, z + 0.018 * n.get_noise_1d(i * 9.0 + 40.0))], [0.0024, 0.0030, 0.0016], P.HERE, P.m(k, &"linen", base, 2.5), false, 0, 4)
	var r := RugSurf.lay(root, at * turn.affine_inverse(), k, Vector2(wide, long) * 0.5, "Runner", Color(0.72, 0.62, 0.50), 0.009)
	r.solid_.set_meta("scratch", true)


static func _back(list: Array) -> Array:
	var r := list.duplicate()
	r.reverse()
	return r


## A tied seat pad. Its back edge ends in front of the spindles. The ties
## alone wrap around the posts. All distances below are local to the seat.
static func cushion(k: Kit, at: Transform3D, size: float, color: Color) -> void:
	var half := Vector2(size * 0.48, size * 0.39)
	var linen := P.m(k, &"linen", color)
	var button := color.darkened(0.22)
	var stripe := Color("924631")
	var shape := func(a: float, b: float) -> Vector3:
		var corner := pow(absf(a * b), 6.0)
		var x := half.x * a * (1.0 - 0.052 * corner - 0.015 * b)
		var z := half.y * b * (1.0 - 0.058 * corner)
		var tuft := exp(-Vector2(absf(a) - 0.40, absf(b) - 0.40).length_squared() * 48.0)
		var fill := sqrt(maxf(0.0, (1.0 - pow(absf(a), 5.0)) * (1.0 - pow(absf(b), 5.0))))
		var fold := 0.0014 * sin(17.0 * a + 3.1 * b) * cos(18.0 * b) * pow(maxf(absf(a), absf(b)), 3.0)
		return Vector3(x, 0.015 + fill * (0.024 - 0.009 * tuft + fold), z - 0.040)
	# Extra columns at the two narrow woven bands, with no decal surfaces.
	var columns := PackedFloat32Array([0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.76, 0.768, 0.80, 0.808, 0.83, 0.838, 0.849, 0.857, 0.92, 0.98, 1.0])
	var n := columns.size() - 1
	var face := func(u: float, v: float) -> Vector3:
		var i := roundi((2.0 * u - 1.0) * n)
		return shape.call(signi(i) * columns[absi(i)], v * 2.0 - 1.0)
	k.sheet(n * 2, 20, face, at, linen, half * 2.0)
	var fabric: Kit.Buf = k._bufs[linen]
	var width := n * 2 + 1
	var start := fabric.c.size() - width * 21
	for j in 21:
		for i in width:
			var column := absi(i - n)
			var index := start + j * width + i
			if column in [9, 10, 13, 14]:
				fabric.c[index] = stripe
			else:
				var d := Vector2(columns[column], absf(j / 10.0 - 1.0)) - Vector2(0.4, 0.4)
				fabric.c[index] = color.darkened(0.15 * exp(-66.0 * d.length_squared()))
	# Match the underside to the piped edge and flatten the centre on the oak.
	var underside := func(u: float, v: float) -> Vector3:
		var point: Vector3 = face.call(1.0 - u, v)
		point.y = 0.015 - 0.015 * minf(1.0, (point.y - 0.015) / 0.016)
		return point
	k.sheet(n * 2, 8, underside, at, P.m(k, &"linen", color.darkened(0.12)), half * 2.0)
	var piping := []
	for edge in 4:
		for i in 18:
			var t := i / 9.0 - 1.0
			var ab: Vector2 = [Vector2(t, -1), Vector2(1, t), Vector2(-t, 1), Vector2(-1, -t)][edge]
			piping.append(shape.call(ab.x, ab.y))
	piping.append(piping[0])
	k.tube(piping, 0.003, at, P.m(k, &"linen", button), false, 0, 6)
	for side: float in [-1.0, 1.0]:
		for row: float in [-0.4, 0.4]:
			var p: Vector3 = shape.call(side * 0.4, row)
			k.sphere(Vector3(0.009, 0.003, 0.009), at * Kit.put(p.x, p.y, p.z), P.m(k, &"linen", button), 10)
			for angle: float in [-42, 42]:
				k.box(Vector3(0.0044, 0.0005, 0.00065), at * Kit.put(p.x, p.y + 0.0031, p.z, angle + row * 30.0), P.m(k, &"linen", color), 0.0)
		_tie(k, at, side, shape.call(side * 0.98, 1.0), color)


static func _tie(k: Kit, at: Transform3D, side: float, corner: Vector3, color: Color) -> void:
	# The sloping back post has its centre at z = 0.137 here.
	var knot := Vector3(side * 0.191, 0.016, 0.160)
	var cloth := P.m(k, &"linen", color)
	for s: float in [-1, 1]:
		var wrap := [corner]
		for j in 9:
			var a := PI * j / 8.0
			wrap.append(Vector3(side * (0.184 + s * 0.021 * sin(a)), 0.016 + s * 0.002 * sin(a), 0.137 - 0.021 * cos(a)))
		wrap.append(knot)
		k.tube(wrap, 0.0034, at, cloth, false, 0, 5)
		var loop := func(u: float, v: float) -> Vector3:
			var a := u * TAU
			return knot + Vector3(side * s * 0.020 * (1.0 - cos(a)), 0.010 * sin(a) + 0.003 * s * (1.0 - cos(a)) + (v - 0.5) * 0.009, 0.012 * (1.0 - cos(a)) + 0.006 * sin(a))
		k.sheet(14, 1, loop, at, cloth, Vector2(0.113, 0.009), 0.0012)
		var tail := func(u: float, v: float) -> Vector3:
			var bend := smoothstep(0.0, 0.48, u)
			var across := (v - 0.5) * 0.011
			var length := 0.076 + 0.012 * side - 0.014 * s
			var drop := smoothstep(0.22, 1.22, u) * length * 0.78
			var notch := 0.004 * (1.0 - absf(v * 2.0 - 1.0)) * pow(u, 14.0)
			var twist := (3.4 + 0.5 * s) * u
			var x := side * (s * (0.025 * u + 0.005 * sin(PI * u)) + 0.013 * bend)
			var z := 0.051 * bend + 0.009 * sin((4.3 + s) * u)
			return knot + Vector3(x + across * cos(twist), 0.003 * sin(u * PI) - drop + notch, z + across * sin(twist))
		k.sheet(14, 2, tail, at, cloth, Vector2(0.12, 0.011), 0.001)
	k.sphere(Vector3(0.008, 0.007, 0.008), at * Kit.put(knot.x, knot.y, knot.z), P.m(k, &"linen", color.darkened(0.13)), 10)
