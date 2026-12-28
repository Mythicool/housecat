class_name PorchMake
extends RefCounted
## How the porch looks: boards, rail, a bench under snow, a shovel, a pot, the lamp beside the door and the lights on the rail. Nothing in here moves. Porch puts it in its place.

const WOOD := Color(0.47, 0.41, 0.36)
const DARK := Color(0.40, 0.35, 0.31)

static var _noise: FastNoiseLite


static func bumps(p: Vector3) -> float:
	if _noise == null:
		_noise = FastNoiseLite.new()
		_noise.seed = 77
		_noise.frequency = 1.0
	return _noise.get_noise_3dv(p)


## Snow that lies on something: a cushion around the middle of its lower side, x by z, thick in the middle, uneven, hanging over a little.
static func cushion(k: Kit, size: Vector3, at: Transform3D, mat: Material, seed_ := 0.0) -> void:
	var nu := clampi(ceili(size.x / 0.035), 6, 60)
	var nv := clampi(ceili(size.z / 0.035), 5, 20)
	k.sheet(nu, nv, func(u: float, v: float) -> Vector3:
		var a := (u - 0.5) * 2.0
		var b := (v - 0.5) * 2.0
		# a round edge: the grid goes over the side and down
		var ea := signf(a) * (1.0 - pow(1.0 - absf(a), 1.8))
		var eb := signf(b) * (1.0 - pow(1.0 - absf(b), 1.8))
		var rim := pow(clampf((1.0 - absf(ea)) * size.x / size.z * 1.6, 0.0, 1.0), 0.45) * pow(clampf((1.0 - absf(eb)) * 1.6, 0.0, 1.0), 0.45)
		var p := Vector3(ea * size.x * 0.5, 0.0, eb * size.z * 0.5)
		var n := bumps(Vector3(p.x * 2.6 + seed_, 3.0, p.z * 2.6)) * 0.45 + bumps(Vector3(p.x * 8.0, seed_, p.z * 8.0)) * 0.16
		return Vector3(p.x * (1.0 + 0.02 * n), size.y * rim * (0.78 + 0.5 * n) - 0.004, p.z * (1.0 + 0.10 * n)), at, mat, Vector2(size.x, size.z))


static func snow() -> Material: return Garden.mat(&"", Color.WHITE, 1.0)


## Boards that nobody sees in winter except at the edge, and the rail on three sides.
static func deck(root: Node3D) -> void:
	var k := Kit.new()
	var w := Garden.mat(&"oak", WOOD, 0.9)
	# The fascia under the boards and the sheltered sill share a dry surface.
	var d := Garden.mat(&"oak", Color.WHITE, 0.0)
	var wide := Porch.X1 - Porch.X0
	var deep := Porch.Z1 - Porch.Z0
	var mid := Vector3((Porch.X0 + Porch.X1) * 0.5, Porch.DECK, (Porch.Z0 + Porch.Z1) * 0.5)
	for i in ceili(deep / 0.145): k.box(Vector3(wide + 0.06, 0.028, 0.138), Vector3(mid.x, Porch.DECK - 0.014, Porch.Z0 + 0.07 + i * 0.145), w, 0.004)
	k.tint = DARK
	k.box(Vector3(wide + 0.02, 0.20, 0.035), Vector3(mid.x, Porch.DECK - 0.13, Porch.Z1 + 0.02), d)
	for x: float in [Porch.X0 - 0.01, Porch.X1 + 0.01]: k.box(Vector3(0.035, 0.20, deep), Vector3(x, Porch.DECK - 0.13, mid.z), d)
	_outer_sill(k, d)
	k.lod_edge = 0.0016
	k.build(root, "Deck")


## Profiles are (distance out from the room, height). The oak threshold
## ends at 300 mm. Below its nose follow Porch._ground's 90 in 140 slope.
static func _outer_sill(k: Kit, mat: Material) -> void:
	var door: Dictionary = Plan.OPENINGS[&"porch"]
	var half := (float(door.to) - float(door.from)) * 0.5
	k.frame = Kit.put(float(door.from) + half, 0, door.at)
	_sill_apron(k, mat, half)
	# A continuous rubber bed shows through the joint between the two
	# zinc covers. The folded hem kicks water clear of the wood below.
	k.tint = Color("393737")
	k.box(Vector3(2.0 * half - 0.002, 0.027, 0.0264), Vector3(0, 0.0035, 0.2892), mat, 0.0007)
	for side: float in [-1.0, 1.0]:
		k.tint = Color("a9a5995c") # outdoor.gdshader, galvanised steel
		k.extrude([[0.280, 0.0165], [0.280, 0.019], [0.301, 0.018],
			[0.305, 0.014], [0.305, 0.003], [0.309, 0.000], [0.308, -0.002],
			[0.302, 0.002], [0.302, 0.0165]], half - 0.003,
			Kit.put(side * half * 0.5, 0, 0, -90), mat, 0.0004)
		for i in 4:
			var x := side * lerpf(0.065, half - 0.065, i / 3.0)
			var at := Kit.put(x, 0.0085, 0.305, 0, 0, side * (25 + 47 * i))
			k.tint = Color("d5cfc25c")
			k.lathe([[0.0044, -0.0005], [0.0044, 0.0004], [0.0036, 0.001], [0, 0.001]],
				at * Kit.put(0, 0, 0, 0, 90), mat, 0.0, 8)
			k.tint = Color("3c3834")
			k.box(Vector3(0.006, 0.001, 0.0004), at * Kit.put(0, 0, 0.001), mat, 0.0)
	k.frame = Kit.HERE
	k.tint = Color.WHITE


## Three shallow grooves give wet paws traction. Keep the tops on the
## collision slope, with the dark wet grain inside the cuts and at the toe.
static func _sill_apron(k: Kit, mat: Material, half: float) -> void:
	const SLOPE := 9.0 / 14.0
	var downhill := Vector2(1.0, -SLOPE).normalized()
	var profile := [[0.297, -0.008], [0.303, -0.008], [0.303, -0.0205]]
	for centre: float in [0.315, 0.332, 0.349]:
		for edge: float in [-0.0026, 0.0, 0.0026]:
			var z := centre + edge
			var dip := 0.0016 if edge == 0.0 else 0.0
			profile.append([z, -0.0205 - (z - 0.303) * SLOPE - dip])
	profile.append_array([[0.380, -0.070], [0.380, Porch.DECK - 0.002], [0.297, Porch.DECK - 0.002]])
	var oak: Kit.Buf = k._bufs[mat]
	var first := oak.v.size()
	k.extrude(profile, 2.0 * half, Kit.put(0, 0, 0, -90), mat, 0.0007, true)
	for i in range(first, oak.v.size()):
		var p := oak.v[i] - k.frame.origin
		var dip := -0.0205 - (p.z - 0.303) * SLOPE - p.y
		var shade := smoothstep(0.0001, 0.0016, dip) * 0.24
		var damp := smoothstep(0.313, 0.357, p.z)
		oak.c[i] = Color("bcaf9f").lerp(Color("827366"), damp).darkened(shade)
		# Keep the exposed slope within one 150 mm stave of the oak texture.
		oak.uv[i].y = 0.035 + downhill.dot(Vector2(p.z - 0.303, p.y + 0.0205))


## Keep the gap in the boards, wire, lamps and collisions aligned with the ramp.
static func sides() -> Array:
	var west := Vector3(Porch.X0, 0, Porch.Z1)
	var east := Vector3(Porch.X1, 0, Porch.Z1)
	return [[Vector3(Porch.X0, 0, Porch.Z0 + 0.14), west], [west, east],
		[east, Vector3(Porch.X1, 0, Porch.GATE + Porch.GAP * 0.5)],
		[Vector3(Porch.X1, 0, Porch.GATE - Porch.GAP * 0.5), Vector3(Porch.X1, 0, Porch.Z0 + 0.14)]]


## Wind rounds the short pile on each post and pushes the longer drifts
## over the lee side of the rail. The outer row tucks back into the wood.
static func _rail_snow(k: Kit, size: Vector3, at: Transform3D, mat: Material, seed_ := 0.0) -> void:
	var cap := size.x < 1.1 * size.z
	var nu := clampi(ceili(size.x / 0.039), 6, 60)
	var arc := 1.80 if cap else 2.12
	var width := 0.828 if cap else 0.91
	var wind := at.basis.z.dot(Vector3(0.80, 0, -0.60))
	k.sheet(nu, 6, func(u: float, v: float) -> Vector3:
		var a := 2.0 * u - 1.0
		var b := 2.0 * v - 1.0
		var x := 0.5 * a * size.x
		var roll := smoothstep(0.0, minf(0.108, 0.5 * size.x), 0.5 * size.x - absf(x))
		var ridge := sin(6.7 * x + seed_ + 1.3 * sin(3.3 * x + seed_))
		var ripple := sin(21.0 * x - 1.3 * seed_) + 0.47 * cos(36.0 * x + seed_)
		var lee := 0.128 * wind + 0.065 * sin(seed_ + 8.0 * x)
		# The first and last sections are buried. Let the raised part
		# of the arc shift across the rail while its foot stays put.
		var rise := roll * (cos(arc * b) - cos(arc)) / (1.0 - cos(arc))
		var z := lerpf(0.76 * b, width * sin(arc * b), roll)
		z += rise * (0.52 * lee + z * (0.043 * ridge + 0.033 * ripple))
		var bend := (0.013 if cap else 0.031) * (0.67 * z * z + 0.13 * z * wind + 0.05)
		x -= signf(a) * bend * (1.0 - roll)
		var depth := 0.837 + 0.096 * ridge + 0.060 * ripple + lee * b
		if cap: depth += 0.064 * sin(a * 2.4 + seed_)
		return Vector3(x, size.y * rise * depth - 0.0035, z * size.z * 0.5), at, mat, Vector2(size.x, size.z))
	# The turned edge receives mostly blue light reflected off the yard.
	var snow: Kit.Buf = k._bufs[mat]
	for i in range(snow.v.size() - 7 * (nu + 1), snow.v.size()):
		var sky := smoothstep(-0.15, 0.65, snow.n[i].y)
		snow.c[i] = Color("97aac2").lerp(Color("e4edf6"), sky)


static func rail_spans(length: float) -> int:
	return maxi(roundi(length / 1.55), 1)


static func rail(root: Node3D) -> void:
	var k := Kit.new()
	var white := Kit.new()
	var w := Garden.mat(&"oak", WOOD, 0.75)
	var d := Garden.mat(&"oak", DARK.lerp(WOOD, 0.56), 0.6)
	# The same weathered oak and forged iron as the garden fence. The
	# balusters share a mesh but take their grain from different cuts.
	w.set_shader_parameter("fence_oak", true)
	d.set_shader_parameter("fence_oak", true)
	var s := snow()
	var bars := []
	var top := Porch.DECK + Porch.RAIL
	var nr := 0
	for side: Array in sides():
		var a: Vector3 = side[0]
		var b: Vector3 = side[1]
		var way := (b - a).normalized()
		var long := a.distance_to(b)
		var turn := Basis(Vector3.UP, atan2(-way.z, way.x))
		var posts := rail_spans(long)
		# Cut each length to the faces of its own posts. The top board
		# sits on the upper rail, the lower one stays damp under the snow.
		var span := long / posts
		for bay in posts:
			var mid := a + way * (span * (bay + 0.5))
			var age := 0.5 + 0.5 * sin(mid.x * 11.7 + mid.z * 5.2)
			k.tint = Color("e4e7ea").lerp(Color.WHITE, age)
			k.box(Vector3(span - 0.092, 0.032, 0.105), Transform3D(turn, mid + Vector3.UP * (top - 0.016)), w, 0.006)
			k.tint = Color("e0dcd6").lerp(Color.WHITE, 1.0 - age)
			k.box(Vector3(span - 0.090, 0.066, 0.036), Transform3D(turn, mid + Vector3.UP * (top - 0.064)), d)
			k.tint = Color("b8bfc5").lerp(Color("d5d8d9"), age)
			k.box(Vector3(span - 0.090, 0.062, 0.036), Transform3D(turn, mid + Vector3.UP * (Porch.DECK + 0.13)), d)
		k.tint = Color.WHITE
		var n := int(long / 0.118)
		for i in posts + 1:
			if i == posts and nr < 2: continue                      # the next side begins with this post
			var p := a.lerp(b, i / float(posts))
			var gate := (nr == 2 and i == posts) or (nr == 3 and i == 0)
			preload("res://src/goat/porch/rail_post.gd").make(k, Transform3D(turn, p), w, gate)
			_rail_snow(white, Vector3(0.087, 0.025, 0.100), Transform3D(turn, p + Vector3.UP * (top + 0.080)), s, p.x * 3.0 + p.z)
			if i < posts:
				var q := a.lerp(b, (i + 1.0) / posts)
				var gap := p.distance_to(q) - 0.14
				_rail_snow(white, Vector3(gap, 0.070, 0.120), Transform3D(turn, (p + q) * 0.5 + Vector3.UP * top), s, p.x + p.z * 2.0)
				# Keep the original count, but set out the clear spaces between
				# the post faces. No more half balusters inside the corner posts.
				var count := roundi(n * (i + 1.0) / posts) - roundi(n * i / float(posts))
				var pitch := (p.distance_to(q) - 0.092 + 0.034) / (count + 1)
				for j in count:
					var foot := p + way * (0.029 + pitch * (j + 1))
					bars.append(Transform3D(turn, foot + Vector3.UP * (Porch.DECK + Porch.RAIL * 0.5 + 0.02)))
		nr += 1
	k.lod_edge = 0.0016
	white.lod_edge = 0.0016
	k.build(root, "Rail")
	white.build(root, "RailSnow").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Both ends of a baluster are buried in the rails. Spend their faces
	# on a damp foot, a paler length of oak and a short shadow at the head.
	var bar := Kit.new()
	var rise := Porch.RAIL - 0.20
	const LEVEL := [0.0, 0.09, 0.23, 0.92, 1.0]
	const TONE := [Color("a8acb2"), Color("c5cbd3"), Color("f1ede9"), Color("ede6df"), Color("b2b0ad")]
	# One face of a 34 mm square with 4 mm roundovers, repeated four times.
	const FACE := [Vector3(-0.013, 0, 0.017), Vector3(0.013, 0, 0.017), Vector3(0.015828, 0, 0.015828)]
	bar.sheet(4, 12, func(u: float, v: float) -> Vector3:
		var j := roundi(v * 12.0) % 12
		var p: Vector3 = FACE[j % 3]
		p.y = rise * (float(LEVEL[roundi(u * 4.0)]) - 0.5)
		return p.rotated(Vector3.UP, (j / 3) * PI * 0.5), Kit.HERE, d)
	var oak: Kit.Buf = bar._bufs[d]
	for i in oak.v.size():
		var p := oak.v[i]
		var j := i / 5
		# Keep the fibres vertical and carry them around each worn corner.
		oak.uv[i] = Vector2(p.y, (j / 3) * 0.032 + minf(0.026 * (j % 3), 0.029))
		oak.n[i] = Vector3(p.x - clampf(p.x, -0.013, 0.013), 0, p.z - clampf(p.z, -0.013, 0.013)).normalized()
		var tone: Color = TONE[i % 5]
		oak.c[i] = tone.lightened(0.49) if j % 3 == 2 else tone
	bar.lod_edge = 0.0016
	Kit.spread(root, "Bars", bar.mesh(), bars)


## A garden bench. In summer somebody reads here. at: the middle of its back, on the boards.
static func bench(root: Node3D, at: Transform3D) -> void:
	preload("res://src/goat/porch/porch_bench.gd").make(root, at)


## See Shovel.
static func shovel_looks(n: Node3D) -> void:
	var k := Kit.new()
	var finish := Garden.mat(&"", Color.WHITE, 0.0)
	k.tint = Shovel.RED
	# Keep the five rivets on the original grid. Put the extra samples
	# on the shoulder and at the foot of each pressed channel.
	var xs := PackedFloat32Array()
	for i in range(-16, 17): xs.append(i * 0.01375)
	for rib: float in [-0.1375, -0.06875, 0.06875, 0.1375]:
		for dx: float in [-0.018, -0.005, 0.005, 0.018]: xs.append(rib + dx)
	xs.sort()
	var ys := [0.340, 0.336, 0.328, 0.320, 0.299, 0.266, 0.225, 0.180, 0.136, 0.102, 0.068, 0.034, 0.0]
	var across := xs.size() - 1
	var down := ys.size() - 1
	k.sheet(across, down, func(u: float, v: float) -> Vector3:
		return _scoop(xs[roundi(u * across)], ys[roundi(v * down)]),
		Kit.HERE, finish, Vector2(0.44, 0.34), 0.004)
	var blade: Kit.Buf = k._bufs[finish]
	for i in blade.v.size():
		var p := blade.v[i]
		var salt := smoothstep(0.121, 0.031, p.y) * (0.16 + 0.12 * bumps(p * 88.0))
		var wear := 0.05 * sin(87.0 * p.x) + 0.04 * bumps(p * 36.0)
		# Dirt lodges at the roots of the ribs. Clothing and boots rub
		# the high spots clean on the back of the scoop.
		var d := _rib_distance(p.x)
		var crease := 1.0 - smoothstep(0.001, 0.010, absf(d - 0.014))
		var polish := 1.0 - smoothstep(0.004, 0.011, d)
		var shade := (0.21 * crease - 0.11 * polish) * _rib_length(p.y)
		var rim := smoothstep(0.326, 0.336, p.y)
		blade.c[i] = Shovel.RED.darkened(wear + shade - 0.12 * rim).lerp(Color("dedad4"), salt)
	# Follow the bottom row of the scoop exactly, including the turned
	# corners. The steel sits above the lip, clear of the pivot at y = 0.
	k.tint = Color("879199")
	k.tint.a = 0.36 # galvanised steel
	k.sheet(across, 1, func(u: float, v: float) -> Vector3:
		return _scoop(xs[roundi(u * across)], 0.034 - 0.032 * v) + Vector3.BACK * 0.002,
		Kit.HERE, finish, Vector2(0.44, 0.032), 0.003)
	for i in [-14, -8, 0, 8, 14]:
		_shovel_pin(k, finish, _scoop(i * 0.01375, 0.022) + Vector3.BACK * 0.002, 0.004)
	_shovel_socket(k, finish)
	_shovel_grip(k, finish)
	k.build(n, "Looks")


static func _rib_distance(x: float) -> float:
	return minf(absf(absf(x) - 0.06875), absf(absf(x) - 0.1375))


static func _rib_length(y: float) -> float:
	return smoothstep(0.034, 0.108, y) * (1.0 - smoothstep(0.299, 0.328, y))


## The back faces the cat. Each rib dies away below the rolled top and
## above the steel. The sheet carries the same relief on the scoop face.
static func _scoop(x: float, y: float) -> Vector3:
	var side := absf(x) / 0.22
	var bowl := -0.055 * pow(side, 3.0) - 0.035 * sin(PI * minf((1.0 - y / 0.34) * 1.1, 1.0))
	var ribs := (1.0 - smoothstep(0.003, 0.016, _rib_distance(x))) * _rib_length(y)
	var rim := smoothstep(0.041, 0.060, absf(x)) * (1.0 - smoothstep(0.002, 0.012, absf(y - 0.336)))
	return Vector3(x, y, bowl + 0.012 * ribs + 0.006 * rim)


static func _shovel_pin(k: Kit, m: Material, p: Vector3, r: float) -> void:
	k.tint = Color("bbc1bf")
	k.lathe([[r, -0.002], [r, 0.0008], [r * 0.77, 0.0017], [0, 0.0024]],
		Kit.put(p.x, p.y, p.z, 0, 90), m, 0, 8)


static func _shovel_socket(k: Kit, m: Material) -> void:
	# A flared moulding closes the gap between the shaft and the curved blade.
	k.tint = Shovel.RED.darkened(0.22)
	k.sheet(10, 6, func(u: float, v: float) -> Vector3:
		var across := 2.0 * u - 1.0
		var p := _scoop(across * lerpf(0.035, 0.053, v), 0.34 - 0.204 * v)
		var rise := (1.0 - smoothstep(0.0, 0.79, absf(across))) * (1.0 - smoothstep(0.56, 1.0, v))
		# Keep the central ridge under the black sleeve at its narrow end.
		p.z = lerpf(p.z + 0.002, 0.019, rise)
		return p, Kit.HERE, m, Vector2(0.106, 0.204), 0.005)
	for side: float in [-1.0, 1.0]:
		for v: float in [1.0 / 6, 5.0 / 6]:
			_shovel_pin(k, m, _scoop(side * 0.8 * lerpf(0.035, 0.053, v), 0.34 - 0.204 * v) + Vector3.BACK * 0.002, 0.0047)
	k.tint = Color("343539")
	k.lathe([[0, 0.242], [0.019, 0.254], [0.022, 0.325], [0.020, 0.365],
		[0.021, 0.370], [0.021, 0.380], [0.015, 0.382]], Vector3(0, 0, 0.004), m, 0, 12)
	_shovel_pin(k, m, Vector3(0, 0.352, 0.0245), 0.004)


static func _shovel_grip(k: Kit, m: Material) -> void:
	var ash := Garden.mat(&"oak", Color(0.77, 0.64, 0.48), 0.0)
	# The grain runs up the shaft. The wood darkens under the hand.
	k.shift = false
	k.tint = Color.WHITE
	k.tube([Vector3(0, 0.368, 0.004), Vector3(0, 0.502, 0.004), Vector3(0, 0.76, 0.004),
		Vector3(0, 0.90, 0.004), Vector3(0, 1.195, 0.004)],
		[0.016, 0.0155, 0.0146, 0.0148, 0.016], Kit.HERE, ash, false, 0, 12)
	var shaft: Kit.Buf = k._bufs[ash]
	for i in shaft.v.size():
		var y := shaft.v[i].y
		var hand := 1.0 - smoothstep(0.07, 0.27, absf(y - 0.78))
		shaft.c[i] = Color.WHITE.lerp(Color("c7ada1"), hand)
	k.tint = Color("242427")
	k.lathe([[0.015, 1.169], [0.020, 1.170], [0.020, 1.182], [0.018, 1.187],
		[0.018, 1.212], [0.012, 1.224], [0, 1.225]], Vector3(0, 0, 0.004), m, 0, 12)
	_shovel_pin(k, m, Vector3(0, 1.199, 0.022), 0.0038)
	k.tint = Color("1d1d20")
	for s: float in [-1.0, 1.0]:
		k.tube([Vector3(0.005 * s, 1.207, 0.004), Vector3(0.047 * s, 1.264, 0.004),
			Vector3(0.057 * s, 1.317, 0.004), Vector3(0.052 * s, 1.331, 0.004),
			Vector3(0.043 * s, 1.333, 0.004)], 0.0105, Kit.HERE, m, true, 0, 8)
	# Raised rubber lands help a mitten hold the wet grip. Recesses
	# retain the original dark rubber between the worn, lighter rings.
	var grip := [[0.010, -0.050], [0.0145, -0.045], [0.0145, -0.039], [0.012, -0.035]]
	for i in range(-3, 4):
		var centre := i * 0.010
		grip.append_array([[0.0138, centre - 0.003], [0.0138, centre + 0.003], [0.012, centre + 0.005]])
	grip.append_array([[0.0145, 0.039], [0.0145, 0.045], [0.010, 0.050]])
	var rubber: Kit.Buf = k._bufs[m]
	var first := rubber.v.size()
	k.lathe(grip, Kit.put(0, 1.333, 0.004, 0, 0, 90), m, 0, 10)
	for i in range(first, rubber.v.size()):
		var p := rubber.v[i]
		var height := Vector2(p.y - 1.333, p.z - 0.004).length()
		rubber.c[i] = Color("212124").lerp(Color("505053"), smoothstep(0.012, 0.014, height))


## A box tree in a clay pot, for the look of the thing.
static func pot(root: Node3D, at: Vector3, r := 0.17) -> void:
	var k := Kit.new()
	# Model in pot radii. The turned foot, deep collar and curled lip are
	# part of one continuous profile, down to the soil on the inside.
	k.frame = Transform3D(Basis(Vector3.UP, 0.6).scaled(Vector3.ONE * r), at)
	k.shift = false
	# The outdoor shader skips the texture on fired clay (alpha 0.28).
	# Leave the soil exposed below the boxwood's own scraps of snow.
	var mat := Garden.mat(&"soil", Color.WHITE, 0.0)
	k.lathe([[0, 0], [0.63, 0], [0.685, 0.080], [0.68, 0.11],
		[0.728, 0.34], [0.767, 0.57], [0.805, 0.685], [0.813, 0.77], [0.831, 0.843],
		[0.839, 0.89], [0.837, 0.915], [0.845, 0.943],
		[0.856, 1.02], [0.89, 1.14], [0.903, 1.20], [0.898, 1.223], [0.917, 1.247],
		[0.922, 1.279], [0.913, 1.30], [0.926, 1.33], [0.96, 1.49],
		[1.05, 1.50], [1.085, 1.53], [1.091, 1.566], [1.082, 1.586], [1.094, 1.606],
		[1.10, 1.72], [1.087, 1.74], [1.11, 1.765], [1.125, 1.80], [1.118, 1.84],
		[1.082, 1.875], [1.012, 1.884], [0.973, 1.86], [0.96, 1.82],
		[0.94, 1.68], [0.925, 1.58]], Kit.HERE, mat, 0.0, 36)
	var potter: Kit.Buf = k._bufs[mat]
	for i in potter.v.size():
		var p := potter.v[i] - at
		var h := p.y / r
		var radial := Vector3(p.x, 0, p.z)
		var radius := radial.length() / r
		var a := atan2(-p.z, p.x)
		# Darker where the pot draws in meltwater. Lime dries at its
		# upper edge, in broken patches following the porous streaks.
		var run := bumps(p * Vector3(27, 5, 27))
		var mottling := bumps(p * 64.0)
		var line := h - 0.87 + 0.31 * run + 0.045 * sin(5.0 * a)
		var damp := 1.0 - smoothstep(-0.32, 0.07, line)
		var salt := (1.0 - smoothstep(0.02, 0.15, absf(line))) * smoothstep(-0.18, 0.38, mottling - run)
		var fired := smoothstep(-0.47, 0.42, bumps(p * 11.0) + 0.54 * run)
		var shade := Color("733626").lerp(Color("9c5134"), fired)
		shade = shade.darkened(0.40 * damp + 0.13 * mottling).lerp(Color("b5987c"), 0.27 * salt)
		# The clay shows through where flakes have broken off the roll.
		# The same shallow cuts take a few millimetres off its silhouette.
		var wear := 0.64 * sin(7.0 * a + 1.23) + 0.36 * cos(13.0 * a + 3.8)
		var lip := smoothstep(1.755, 1.845, h) * smoothstep(1.00, 1.105, radius)
		var flake := lip * smoothstep(0.58, 0.98, wear)
		shade = shade.lerp(Color("d6a277"), lip * 0.13 + flake * 0.67)
		var cut := minf(absf(h - 1.223), absf(h - 1.30))
		cut = minf(cut, minf(absf(h - 1.586), absf(h - 1.74)))
		var groove := 1.0 - smoothstep(0.0, 0.022, cut)
		var inside := smoothstep(1.54, 1.64, h) * (1.0 - smoothstep(0.938, 0.969, radius))
		var under := 1.0 - smoothstep(0.01, 0.13, absf(h - 1.486))
		shade = shade.darkened(0.35 * groove + 0.24 * under + 0.47 * inside)
		shade.a = 0.28
		potter.c[i] = shade
		# A slight sway from the wheel. Leave the foot level and let
		# the fine throwing lines in the shader follow each turn.
		var sway := smoothstep(0.11, 0.57, h) * sin(3.0 * a + 1.7 * h)
		var outward := radial.normalized()
		potter.v[i] += outward * r * (0.008 * sway - 0.022 * flake)
		# A chip leaves a flatter face across the roll.
		if flake > 0.0:
			potter.n[i] = potter.n[i].lerp((outward + Vector3.UP).normalized(), 0.68 * flake).normalized()
		potter.v[i].y += r * (0.009 * sway - 0.019 * flake)
		potter.uv[i].y = -p.y
	_pot_soil(k, mat, r)
	_pot_roots(k, mat)
	_boxwood(k)
	# The turned grooves and chipped rim are a few mm deep. Keep them until
	# even that relief is smaller than a pixel.
	k.lod_edge = 0.0048
	k.build(root, "PotTree")
	Kit.solid(root, Vector3(r * 2.1, r * 4.2, r * 2.1), at + Vector3.UP * r * 2.1, &"plant", null, World.L_WORLD).name = "PotSolid"


static func _pot_soil(k: Kit, mat: Material, r: float) -> void:
	var b: Kit.Buf = k._bufs[mat]
	var first := b.v.size()
	# A square grid mapped to a disc keeps the fibres and grains at the
	# right scale through the centre. Bury the perimeter in the inner wall.
	k.sheet(14, 14, func(u: float, v: float) -> Vector3:
		var x := u * 2.0 - 1.0
		var z := v * 2.0 - 1.0
		var p := Vector3(x * sqrt(1.0 - 0.5 * z * z), 0, z * sqrt(1.0 - 0.5 * x * x)) * 0.96
		p.y = 1.675 + 0.078 * (1.0 - p.length_squared()) + 0.043 * bumps(p * 5.3)
		return p, Kit.HERE, mat, Vector2.ONE * 1.92 * r)
	var local := k.frame.affine_inverse()
	for i in range(first, b.v.size()):
		var p := local * b.v[i]
		var d := Vector2(p.x, p.z).length()
		var light := smoothstep(0.12, 0.39, d) * (1.0 - smoothstep(0.71, 0.96, d))
		b.c[i] = Color("564234").lerp(Color("d3bead"), light)
	# Start each flake of bark at a mesh vertex, with its lower edge buried.
	var chips := [Vector2i(3, 4), Vector2i(8, 2), Vector2i(5, 2), Vector2i(11, 5),
		Vector2i(10, 6), Vector2i(4, 6), Vector2i(2, 9), Vector2i(12, 9),
		Vector2i(4, 10), Vector2i(7, 11), Vector2i(10, 12), Vector2i(8, 4)]
	for i in chips.size():
		var cell: Vector2i = chips[i]
		var p := local * b.v[first + cell.x + 15 * cell.y]
		var chip := Kit.put(p.x, p.y, p.z, i * 137.5, 12 * sin(i), 10 * cos(i))
		k.tint = Color("54362147").lerp(Color("a4754147"), 0.5 + 0.5 * sin(i * 2.3))
		k.lathe([[0.035, -0.033], [0.031, 0.014], [0, 0.025]],
			chip.scaled_local(Vector3(1.48 + 0.62 * cos(i), 1, 0.72)), mat, 0.0, 5)


static func _pot_roots(k: Kit, mat: Material) -> void:
	var b: Kit.Buf = k._bufs[mat]
	var first := b.v.size()
	k.tube([Vector3(0, 1.66, 0), Vector3(0, 1.76, 0), Vector3(0.011, 1.84, -0.014),
		Vector3(-0.009, 1.98, -0.006), Vector3(0, 2.22, 0)],
		[0.18, 0.138, 0.107, 0.098, 0.09], Kit.HERE, mat, false, 0, 12)
	for angle: float in [22.0, 121.0, 218.0, 282.0]:
		k.tube([Vector3(0.041, 1.832, 0), Vector3(0.175, 1.756, 0.013),
			Vector3(0.30, 1.677, -0.026)], [0.047, 0.040, 0.017],
			Kit.put(0, 0, 0, angle), mat, false, 0, 6)
	var local := k.frame.affine_inverse()
	for i in range(first, b.v.size()):
		var p := local * b.v[i]
		var grain := bumps(p * Vector3(16, 2, 16))
		var shade := 1.0 - smoothstep(1.74, 1.86, p.y) + smoothstep(1.89, 2.09, p.y)
		b.c[i] = Color("68463447").darkened(0.40 * shade + 0.28 * grain)


static func _boxwood_skin(d: Vector3) -> Vector3:
	var reach := 1.16 + 0.12 * bumps(d * 2.3) + 0.046 * bumps(d * 5.0)
	return Vector3.UP * 3.13 + d * Vector3(1.03, 0.93, 1.0) * reach


static func _boxwood(k: Kit) -> void:
	var green := Garden.mat(&"", Color("325438"), 0.018, 1.0, true, Garden.Foliage.SHRUB)
	k.tint = Color("bbcca3")
	k.sheet(24, 14, func(u: float, v: float) -> Vector3:
		var q := PI * v
		return _boxwood_skin(Vector3(sin(q) * cos(TAU * u), cos(q), -sin(q) * sin(TAU * u))),
		Kit.HERE, green, Vector2(2.0, 1.42))
	var leaves: Kit.Buf = k._bufs[green]
	for i in leaves.v.size(): leaves.uv[i].x -= 4.0 # the shaded inner leaves
	for i in 25:
		leaves.n[i] = Vector3.UP
		leaves.n[i + 14 * 25] = Vector3.DOWN
		leaves.t[i] = Vector4(1, 0, 0, 1)
		leaves.t[i + 14 * 25] = Vector4(1, 0, 0, 1)
	# Place the shoots at nearly equal areas along a spiral. Two leaves
	# fan out from each shoot and a younger one often hangs between them.
	# A patch turns together but its individual leaves curl either way.
	const SHOOTS := 162
	for i in SHOOTS:
		var a := 2.399963 * i + 0.046 * sin(4.17 * i)
		var q := acos(lerpf(cos(0.57), cos(2.58), (i + 0.5) / SHOOTS)) + 0.037 * sin(17.3 * i)
		var sweep := 0.086 * sin(4.0 * a + 4.0 * q) + 0.056 * cos(2.27 * i)
		var tone := 0.47 + 0.24 * sin(5.0 * a + 3.0 * q) + 0.12 * sin(1.71 * i)
		for flank: int in [-1, 1, 0]:
			if flank == 0 and sin(i * 1.93) < -0.56: continue
			var phase := 4.31 * i + 2.17 * flank
			var root := q + 0.034 * sin(phase) + (0.066 if flank == 0 else 0.0)
			var start := a - (0.043 * flank + 0.03 * sin(phase)) / sin(root)
			var droop := 0.203 + 0.047 * sin(1.34 * phase) + (0.046 if flank == 0 else 0.0)
			var lean := sweep + flank * (0.127 + 0.047 * cos(phase)) + 0.034 * sin(phase)
			var end := start - lean / sin(root + 0.5 * droop)
			if root + droop < _box_rim(end) - 0.08: continue
			var shade := Color("98b8a3").lerp(Color("ece7b6"), tone + 0.16 * cos(phase))
			_box_leaf(leaves, k.frame.basis, start, root, end, root + droop, phase, shade)
	_box_snow(k)


## Sample the actual triangles of the 24 by 14 canopy. Independent noise
## at a leaf root can leave a gap between it and the coarser inner mesh.
static func _box_surface(b: Kit.Buf, a: float, q: float) -> Vector3:
	var u := fposmod(a, TAU) * 24.0 / TAU
	var v := q * 14.0 / PI
	var i := floori(v) * 25 + floori(u)
	u -= floorf(u)
	v -= floorf(v)
	var edge := b.v[i + 1] if u > v else b.v[i + 25]
	return b.v[i] * (1.0 - maxf(u, v)) + b.v[i + 26] * minf(u, v) + edge * absf(u - v)


## Both ends follow the mesh. The heel sinks a few millimetres into
## the clipped surface while the free tip lifts and rolls with its shoot.
static func _box_leaf(b: Kit.Buf, frame: Basis, a: float, q: float, az: float, polar: float,
		phase: float, shade: Color) -> void:
	var first := b.v.size()
	var out := frame * Vector3(sin(q) * cos(a), cos(q), -sin(q) * sin(a))
	var ray := frame * Vector3(sin(polar) * cos(az), cos(polar), -sin(polar) * sin(az))
	var root := _box_surface(b, a, q) - out * 0.023
	var tip := _box_surface(b, az, polar) + ray * (0.156 + 0.058 * cos(1.63 * phase))
	var along := root.direction_to(tip)
	var broad := along.cross(out + ray).normalized()
	var width := out.length() * (0.101 + 0.017 * sin(1.56 * phase))
	var turn := 0.56 * cos(0.74 * phase)
	var curve := 0.18 * sin(0.93 * phase)
	var camber := 0.135 + 0.033 * cos(phase)
	var arch := root.distance_to(tip) * camber
	const SHAPE := [Vector2(0.54, 0), Vector2.ZERO, Vector2(0.24, -0.66), Vector2(0.53, -1),
		Vector2(0.78, -0.88), Vector2(0.93, -0.55), Vector2(1, 0), Vector2(0.93, 0.55),
		Vector2(0.78, 0.88), Vector2(0.53, 1), Vector2(0.24, 0.66)]
	for p: Vector2 in SHAPE:
		var t := p.x + curve * p.y * p.x * (1.0 - p.x)
		var side := broad.rotated(along, turn * (1.25 * t - 0.25))
		var up := side.cross(along)
		var bow := 4.0 * t * (1.0 - t)
		var ridge := root.lerp(tip, t) + broad * (width * curve * bow)
		var lift := arch * bow - width * 0.19 * p.y * p.y
		b.v.append(ridge + up * lift + side * (width * p.y))
		b.uv.append(Vector2(0.5 + 0.5 * p.y, t))
		b.c.append(shade.darkened(0.31 * (1.0 - t) + 0.09 * p.y * turn))
		var n := (up + along * (camber * (8.0 * t - 4.0)) + side * (0.38 * p.y)).normalized()
		var tangent := side.slide(n).normalized()
		b.n.append(n)
		b.t.append(Vector4(tangent.x, tangent.y, tangent.z, 1.0))
	var rim := SHAPE.size() - 1
	for i in rim: b.tri.append(Vector3(first, first + 1 + i, first + 1 + (i + 1) % rim))


static func _box_rim(a: float) -> float:
	return (0.90 + 0.175 * sin(3.0 * a) + 0.086 * cos(5.0 * a + 0.6)
			+ 0.074 * sin(8.0 * a) + 0.041 * cos(12.0 * a - 1.3))


static func _box_snow(k: Kit) -> void:
	var frost := Garden.mat(&"", Color.WHITE, 0.0)
	k.tint = Color("e8eff8")
	# Wind thins the exposed side. The heavier pockets sag beyond the
	# outer leaves, then roll back into the shade beneath the crown.
	const SIDES := 44
	k.sheet(SIDES, 9, func(u: float, v: float) -> Vector3:
		var a := TAU * u
		var lip := smoothstep(0.26, 0.84, v)
		var pocket := sin(5.0 * a + 0.73 * cos(3.0 * a))
		var q := _box_rim(a) * sin(1.91 * v)
		var d := Vector3(sin(q) * cos(a), cos(q), -sin(q) * sin(a))
		var depth := 0.272 + 0.063 * bumps(d * 3.8) - 0.41 * smoothstep(0.62, 1.0, v)
		depth += lip * (0.043 * pocket + 0.025 * cos(2.0 * a))
		return _boxwood_skin(d) + d * depth - Vector3.UP * (0.041 * lip * (1.0 + pocket)), Kit.HERE, frost)
	var cap: Kit.Buf = k._bufs[frost]
	for i in SIDES + 1:
		cap.n[i] = Vector3.UP
		cap.t[i] = Vector4(1, 0, 0, 1)
		cap.c[i + 6 * (SIDES + 1)] = Color("e2ecf4")
		cap.c[i + 7 * (SIDES + 1)] = Color("c3d7e8")
		cap.c[i + 8 * (SIDES + 1)] = Color("92aac3")
		cap.c[i + 9 * (SIDES + 1)] = Color("829bb8")
	# A few scraps have lodged inside the lip on the exposed side.
	k.sheet(14, 4, func(u: float, v: float) -> Vector3:
		var a := 3.65 + 2.4 * u
		var reach := lerpf(0.53 + 0.11 * sin(6.0 * a), 0.97, v)
		var y := 1.64 + 0.18 * sin(PI * u) * sin(PI * 0.83 * v) * (1.0 + 0.25 * cos(8.0 * a))
		return Vector3(reach * cos(a), y, -reach * sin(a)), Kit.HERE, frost)


## The lamp on the wall and the little lights on the rail: one lamp for World.light, "porch".
static func lights(root: Node3D, at: Vector3) -> Node3D:
	return preload("res://src/goat/porch/porch_lights.gd").make(root, at)


## Boxes for the rail. What is thrown over it lands in the garden.
static func rail_solids(root: Node3D) -> void:
	for side: Array in sides():
		var a: Vector3 = side[0]
		var b: Vector3 = side[1]
		var way := (b - a).normalized()
		var s := Kit.solid(root, Vector3(a.distance_to(b) + 0.09, Porch.RAIL + 0.42, 0.075), Transform3D(Basis(Vector3.UP, atan2(-way.z, way.x)), (a + b) * 0.5 + Vector3.UP * (Porch.DECK + (Porch.RAIL - 0.36) * 0.5)), &"wood", null, World.L_WORLD)
		s.name = "RailSolid"
		# the cat looks for a place 13 cm behind an edge (CatFinder.INSET), so the top is a little wider than the board with its snow
		Kit.solid(root, Vector3(a.distance_to(b) + 0.16, 0.05, 0.19), Transform3D(Basis(Vector3.UP, atan2(-way.z, way.x)), (a + b) * 0.5 + Vector3.UP * (Porch.DECK + Porch.RAIL + 0.005)), &"snow", null, World.L_WORLD).name = "RailTop"
