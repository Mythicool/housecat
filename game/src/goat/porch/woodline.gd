extends RefCounted
## Sheltered groups of trees beyond the last houses, in front of the two
## distant forest silhouettes. The gaps leave strips of open field between.

# Bearing from +X toward +Z, range, half width and trees along the ridge.
# The letters place bare forks on the edges of groups of darker firs.
const GROVES := [
	[9, 57, 14, "ffbfb"], [37, 55, 12, "bff"], [65, 60, 15, "fffb"],
	[97, 53, 10, "bfbb"], [120, 58, 16, "bfffbb"], [148, 52, 10, "fbf"],
	[178, 57, 16, "bffbf"], [199, 52, 14, "ffbbff"], [231, 58, 17, "ffbffb"],
	[269, 58, 12, "bffb"], [315, 55, 14, "bffff"],
]


static func make(root: Node3D, garden: Garden) -> void:
	var k := Kit.new()
	k.shift = false
	# Shade the middle distance with the same snow and branch edges as
	# the two forest rings. Only the crown strips have alpha below one.
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/house/woodland.gdshader")
	m.set_shader_parameter("near_rank", true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 22913
	for grove: Array in GROVES:
		var a := deg_to_rad(float(grove[0]))
		var outward := Vector3(cos(a), 0, sin(a))
		var along := Vector3(outward.z, 0, -outward.x)
		var centre := outward * float(grove[1])
		var width := float(grove[2])
		var trees: String = grove[3]
		var lift := rng.randf_range(1.2, 2.4)
		# The outer skirt goes below the actual terrain triangles. Offset
		# the crest from the centre so the sun catches just one shoulder.
		var ridge := func(u: float, v: float) -> Vector3:
			var p := centre + along * ((2.0 * u - 1.0) * width) + outward * ((v - 0.5) * 16.0)
			var crest := sin(PI * u) * sin(PI * v)
			var swell := 1.0 + 0.25 * sin(8.0 * u + a) + 0.16 * cos(6.0 * v - 3.0 * u)
			p.y = garden.snow_level(p.x, p.z) - 0.42 + crest * swell * lift
			return p
		k.tint = Color("e3e9f2")
		k.sheet(14, 6, ridge, Kit.HERE, m)
		var scale := rng.randf_range(0.77, 1.08)
		for i in trees.length():
			var u := 0.11 + 0.78 * (i + rng.randf_range(0.23, 0.77)) / trees.length()
			var foot: Vector3 = ridge.call(u, rng.randf_range(0.29, 0.72))
			foot.y -= 0.42
			var h := scale * rng.randf_range(4.4, 8.6)
			if trees[i] == "b": _bare(k, m, rng, foot, h)
			else: _fir(k, m, rng, foot, h)
	k.build(root, "Woodline", Kit.HERE, false)


static func _bare(k: Kit, m: Material, rng: RandomNumberGenerator, foot: Vector3, h: float) -> void:
	# Branches alternate around the stem. On the lower limbs a second
	# fork grows outwards, while the upper shoots reach for the light.
	var phase := rng.randf() * TAU
	var lean := Vector3(sin(phase), 0, cos(phase)) * h * 0.09
	var stem := [foot]
	for i in range(1, 5):
		var sway := lean.rotated(Vector3.UP, 0.5 * sin(phase + i * 1.8))
		stem.append(foot + (Vector3.UP * h + sway) * i * 0.25)
	k.tint = Color("554e49").lerp(Color("918981"), rng.randf())
	k.tube(stem, [0.026 * h, 0.020 * h, 0.014 * h, 0.009 * h, 0.004], Kit.HERE, m, false, 0, 4)
	for i in 6:
		var a := phase + 2.40 * i
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-out.z, 0, out.x) * rng.randf_range(0.05, 0.12) * h
		var j := 1 + i / 2
		var start: Vector3 = stem[j].lerp(stem[j + 1], 0.04 + 0.36 * (i % 2))
		var spread := out * h * rng.randf_range(0.21, 0.34) * (1.0 - i * 0.09)
		var up := Vector3.UP * h * rng.randf_range(0.22, 0.35)
		var elbow := start + spread * 0.5 + up * 0.31
		var fork := start + spread * 0.76 + up * 0.58 + side * 0.37
		var tip := start + spread + up + side
		k.tube([start, elbow, fork, tip], [0.011 * h, 0.008 * h, 0.005 * h, 0.004], Kit.HERE, m, false, 0, 3)
		k.tube([elbow, fork - side * 0.88, tip - side * 1.83 + up * 0.08],
			[0.007 * h, 0.005 * h, 0.003], Kit.HERE, m, false, 0, 3)
		if i < 3:
			k.tube([fork, fork + up * 0.31, fork + up * 0.66 - spread * 0.16],
				[0.005 * h, 0.003 * h, 0.003], Kit.HERE, m, false, 0, 3)


static func _fir(k: Kit, m: Material, rng: RandomNumberGenerator, foot: Vector3, h: float) -> void:
	var axis := Vector3(rng.randf_range(-0.07, 0.07), 1, rng.randf_range(-0.06, 0.06)) * h
	var width := rng.randf_range(0.14, 0.24) * h
	k.tint = Color("504940")
	k.tube([foot, foot + axis], [0.017 * h, 0.003], Kit.HERE, m, false, 0, 3)
	var green := Color("263d39").lerp(Color("40574b"), rng.randf())
	# Overlap the whorls right up to the leader. Each branch has a
	# separate droop so clear sky can't divide the crown into triangles.
	var phase := rng.randf() * TAU
	for i in 8:
		var level := i / 7.0
		var turn := phase + 2.4 * i
		var span := width * (1.0 - level * 0.79) * (1.0 + 0.14 * sin(turn))
		var crown := foot + axis * (0.39 + level * 0.61)
		k.tint = green.lerp(Color("677b71"), level * 0.18)
		k.tint.a = 0.11 + level * 0.23
		k.sheet(16, 1, func(u: float, v: float) -> Vector3:
			var a := TAU * u + turn
			var droop := 0.5 + 0.32 * sin(7.0 * a) + 0.18 * cos(3.0 * a + turn)
			var reach := span * lerpf(0.025, 0.41 + 0.81 * droop, v)
			var fall := v * h * (0.17 + 0.13 * droop) * (1.0 - 0.24 * level)
			return crown + Vector3(cos(a) * reach, -fall, -sin(a) * reach), Kit.HERE, m)
