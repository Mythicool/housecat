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


## A linen blind, pulled up into soft folds. at: middle of the upper edge, +z looks into the room.
static func blind(k: Kit, at: Transform3D, width: float, flat := 0.12, folds := 4) -> void:
	var n := FastNoiseLite.new()
	n.seed = int(width * 100.0)
	n.frequency = 1.6
	var tall := flat + 0.045 * folds
	var f := func(u: float, v: float) -> Vector3:
		var d := v * tall
		var t := maxf(d - flat, 0.0) / 0.045                        # number of the fold
		var part := fposmod(t, 1.0)
		var bulge := sin(part * PI) * minf(t * 3.0, 1.0)
		var sag := 0.010 * (1.0 - pow(absf(u * 2.0 - 1.0), 2.0)) * (0.4 + 0.25 * floorf(t))
		return Vector3((u - 0.5) * width, -d - sag * minf(t, 1.0) - 0.012 * bulge, 0.004 * n.get_noise_2d(u * 2.0, d * 3.0) + (0.030 + 0.004 * floorf(t)) * bulge * (1.0 + 0.22 * n.get_noise_2d(u * 3.0, floorf(t) * 7.0)))
	k.sheet(22, 8 + folds * 9, f, at, P.m(k, &"curtain", Color(0.93, 0.87, 0.76)), Vector2(width, tall))
	k.box(Vector3(width, 0.022, 0.020), at * Kit.put(0, -0.008, -0.012), P.white(k), 0.002)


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


## A flat cushion for a chair with ribbons at its back corners. at: middle of the seat, the back of the chair is at +z.
static func cushion(k: Kit, at: Transform3D, size: float, color: Color) -> void:
	k.pillow(Vector3(size, 0.058, size), at * Kit.put(0, 0.021, 0), P.m(k, &"linen", color), 0.0032, 0.0, 0.9)
	for s: float in [-1.0, 1.0]:
		var c := Vector3(s * size * 0.47, 0.018, size * 0.47)
		k.tube([c, c + Vector3(s * 0.012, 0.004, 0.022), c + Vector3(s * 0.020, -0.030, 0.030), c + Vector3(s * 0.016, -0.085, 0.026)], [0.004, 0.0035, 0.0035, 0.002], at, P.m(k, &"linen", color), true, 0, 5)
