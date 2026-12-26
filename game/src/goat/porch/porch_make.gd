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
	var d := Garden.mat(&"oak", DARK, 0.8)
	var wide := Porch.X1 - Porch.X0
	var deep := Porch.Z1 - Porch.Z0
	var mid := Vector3((Porch.X0 + Porch.X1) * 0.5, Porch.DECK, (Porch.Z0 + Porch.Z1) * 0.5)
	for i in ceili(deep / 0.145): k.box(Vector3(wide + 0.06, 0.028, 0.138), Vector3(mid.x, Porch.DECK - 0.014, Porch.Z0 + 0.07 + i * 0.145), w, 0.004)
	k.box(Vector3(wide + 0.02, 0.20, 0.035), Vector3(mid.x, Porch.DECK - 0.13, Porch.Z1 + 0.02), d)
	for x: float in [Porch.X0 - 0.01, Porch.X1 + 0.01]: k.box(Vector3(0.035, 0.20, deep), Vector3(x, Porch.DECK - 0.13, mid.z), d)
	k.build(root, "Deck")


## Keep the gap in the boards, wire, lamps and collisions aligned with the ramp.
static func sides() -> Array:
	var west := Vector3(Porch.X0, 0, Porch.Z1)
	var east := Vector3(Porch.X1, 0, Porch.Z1)
	return [[Vector3(Porch.X0, 0, Porch.Z0 + 0.14), west], [west, east],
		[east, Vector3(Porch.X1, 0, Porch.GATE + Porch.GAP * 0.5)],
		[Vector3(Porch.X1, 0, Porch.GATE - Porch.GAP * 0.5), Vector3(Porch.X1, 0, Porch.Z0 + 0.14)]]


static func rail(root: Node3D) -> void:
	var k := Kit.new()
	var white := Kit.new()
	var w := Garden.mat(&"oak", WOOD, 0.75)
	var d := Garden.mat(&"oak", DARK, 0.6)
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
		var mid := (a + b) * 0.5
		k.box(Vector3(long, 0.032, 0.105), Transform3D(turn, mid + Vector3.UP * (top - 0.016)), w, 0.006)
		k.box(Vector3(long, 0.062, 0.036), Transform3D(turn, mid + Vector3.UP * (top - 0.066)), d)
		k.box(Vector3(long, 0.062, 0.036), Transform3D(turn, mid + Vector3.UP * (Porch.DECK + 0.13)), d)
		var posts := maxi(roundi(long / 1.55), 1)
		var n := int(long / 0.118)
		for i in posts + 1:
			if i == posts and nr < 2: continue                      # the next side begins with this post
			var p := a.lerp(b, i / float(posts))
			var gate := (nr == 2 and i == posts) or (nr == 3 and i == 0)
			_rail_post(k, Transform3D(turn, p), w, gate)
			cushion(white, Vector3(0.087, 0.025, 0.100), Transform3D(turn, p + Vector3.UP * (top + 0.080)), s, p.x * 3.0 + p.z)
			if i < posts:
				var q := a.lerp(b, (i + 1.0) / posts)
				var gap := p.distance_to(q) - 0.14
				cushion(white, Vector3(gap, 0.070, 0.120), Transform3D(turn, (p + q) * 0.5 + Vector3.UP * top), s, p.x + p.z * 2.0)
				# Keep the original count, but set out the clear spaces between
				# the post faces. No more half balusters inside the corner posts.
				var count := roundi(n * (i + 1.0) / posts) - roundi(n * i / float(posts))
				var pitch := (p.distance_to(q) - 0.092 + 0.034) / (count + 1)
				for j in count:
					var foot := p + way * (0.029 + pitch * (j + 1))
					bars.append(Transform3D(turn, foot + Vector3.UP * (Porch.DECK + Porch.RAIL * 0.5 + 0.02)))
		nr += 1
	k.build(root, "Rail")
	white.build(root, "RailSnow").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bar := Kit.new()
	bar.box(Vector3(0.034, Porch.RAIL - 0.20, 0.034), Vector3.ZERO, d, 0.004)
	Kit.spread(root, "Bars", bar.mesh(), bars)


## Folded cap over the end grain. Coach screws pass through square washers
## on the garden face. The two ends at the ramp have longer tie plates.
static func _rail_post(k: Kit, at: Transform3D, wood: Material, gate: bool) -> void:
	var top := Porch.DECK + Porch.RAIL
	var phase := at.origin.x * 8.5 + at.origin.z * 5.7
	k.frame = at
	k.tint = Color("d7d9da").lerp(Color.WHITE, 0.56 + 0.42 * sin(phase))
	var grain: Kit.Buf = k._bufs[wood]
	var first := grain.v.size()
	k.shift = false
	k.box(Vector3(0.092, Porch.RAIL + 0.366, 0.092), Vector3(0, Porch.DECK + (Porch.RAIL - 0.234) * 0.5, 0), wood, 0.005)
	k.shift = true
	# Centre one oak stave on the post, with a cooler damp foot.
	for j in range(first, grain.v.size()):
		grain.uv[j] += Vector2(fposmod(phase, 1.2), 0.05625)
		if grain.v[j].y < Porch.DECK: grain.c[j] *= Color("a6aaae")
	# Alpha selects iron in the opaque outdoor material. The cap fits
	# inside the original post width, including on the opening side.
	k.tint = Color("63666766")
	k.box(Vector3(0.092, 0.015, 0.092), Vector3(0, top + 0.0725, 0), wood, 0.002)
	for y: float in [top - 0.066, Porch.DECK + 0.13]:
		var sign_y := -1.0 if y > 0.5 else 1.0
		var reach := 0.060 if gate else 0.0
		k.tint = Color("53535966")
		k.box(Vector3(0.045, 0.045 + reach, 0.004), Vector3(0, y + sign_y * reach * 0.5, 0.047), wood, 0.0)
		for i in (2 if gate else 1):
			var bolt := Kit.put(0, y + sign_y * reach * i, 0.049, 0, 90)
			k.tint = Color("918b8266")
			k.lathe([[0.011, -0.001], [0.011, 0.004], [0.009, 0.006], [0, 0.006]], bolt, wood, 0.0, 6)
	k.tint = Color.WHITE
	k.frame = Kit.HERE


## A garden bench. In summer somebody reads here. at: the middle of its back, on the boards.
static func bench(root: Node3D, at: Transform3D) -> void:
	var k := Kit.new()
	k.frame = at
	var w := Garden.mat(&"oak", Color(0.56, 0.47, 0.39), 0.55)
	const L := 1.24
	for i in 4: k.box(Vector3(L, 0.022, 0.092), Vector3(0, 0.425, -0.085 - i * 0.104), w, 0.005)
	for x: float in [-1.0, 1.0]:
		k.box(Vector3(0.055, 0.86, 0.055), Transform3D(Basis(Vector3.RIGHT, -0.16), Vector3(x * (L * 0.5 - 0.04), 0.43, 0.030)), w)
		k.box(Vector3(0.055, 0.62, 0.055), Vector3(x * (L * 0.5 - 0.04), 0.31, -0.415), w)
		k.box(Vector3(0.070, 0.026, 0.52), Vector3(x * (L * 0.5 - 0.04), 0.632, -0.205), w, 0.006)
		k.box(Vector3(0.040, 0.060, 0.42), Vector3(x * (L * 0.5 - 0.04), 0.385, -0.21), w)
	for i in 3: k.box(Vector3(L - 0.06, 0.085, 0.020), Transform3D(Basis(Vector3.RIGHT, -0.16), Vector3(0, 0.56 + i * 0.115, 0.015 + i * 0.019)), w, 0.004)
	k.build(root, "Bench")
	var s := Kit.new()
	s.frame = at
	cushion(s, Vector3(L - 0.02, 0.125, 0.43), Kit.put(0, 0.434, -0.235), snow(), 4.0)
	cushion(s, Vector3(L - 0.05, 0.060, 0.075), Kit.put(0, 0.842, 0.060), snow(), 9.0)
	for x: float in [-1.0, 1.0]: cushion(s, Vector3(0.095, 0.055, 0.50), Kit.put(x * (L * 0.5 - 0.04), 0.643, -0.205), snow(), x * 5.0)
	s.build(root, "BenchSnow").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Kit.solid(root, Vector3(L, 0.14, 0.44), at * Kit.put(0, 0.46, -0.235), &"snow", null, World.L_WORLD).name = "BenchSeat"
	Kit.solid(root, Vector3(L, 0.50, 0.05), at * Kit.put(0, 0.64, 0.035, 0, -9.0), &"wood", null, World.L_WORLD).name = "BenchBack"
	for x: float in [-1.0, 1.0]: Kit.solid(root, Vector3(0.07, 0.66, 0.48), at * Kit.put(x * (L * 0.5 - 0.04), 0.33, -0.215), &"wood", null, World.L_WORLD).name = "BenchSide"


## See Shovel.
static func shovel_looks(n: Node3D) -> void:
	var k := Kit.new()
	var finish := Garden.mat(&"", Color.WHITE, 0.0)
	k.tint = Shovel.RED
	k.sheet(32, 10, func(u: float, v: float) -> Vector3:
		return _scoop((u - 0.5) * 0.44, (1.0 - v) * 0.34), Kit.HERE, finish, Vector2(0.44, 0.34), 0.004)
	var blade: Kit.Buf = k._bufs[finish]
	for i in blade.v.size():
		var p := blade.v[i]
		var salt := smoothstep(0.121, 0.031, p.y) * (0.16 + 0.12 * bumps(p * 88.0))
		var wear := 0.05 * sin(87.0 * p.x) + 0.04 * bumps(p * 36.0)
		blade.c[i] = Shovel.RED.darkened(wear).lerp(Color("dedad4"), salt)
	# Follow the bottom row of the scoop exactly, including the turned
	# corners. The steel sits above the lip, clear of the pivot at y = 0.
	k.tint = Color("879199")
	k.tint.a = 0.36 # galvanised steel
	k.sheet(32, 1, func(u: float, v: float) -> Vector3:
		return _scoop((u - 0.5) * 0.44, 0.034 - 0.032 * v) + Vector3.BACK * 0.002,
		Kit.HERE, finish, Vector2(0.44, 0.032), 0.003)
	for i in [-14, -8, 0, 8, 14]:
		_shovel_pin(k, finish, _scoop(i * 0.01375, 0.022) + Vector3.BACK * 0.002, 0.004)
	_shovel_socket(k, finish)
	_shovel_grip(k, finish)
	k.build(n, "Looks")


## The back faces the cat. Four pressed ribs die away before the steel edge.
static func _scoop(x: float, y: float) -> Vector3:
	var side := absf(x) / 0.22
	var bowl := -0.055 * pow(side, 3.0) - 0.035 * sin(PI * minf((1.0 - y / 0.34) * 1.1, 1.0))
	var ribs := 1.0 - smoothstep(0.002, 0.020, minf(absf(absf(x) - 0.06875), absf(absf(x) - 0.1375)))
	return Vector3(x, y, bowl + 0.008 * ribs * smoothstep(0.034, 0.14, y))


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
	k.tint = Color("343436")
	k.lathe([[0.010, -0.050], [0.0145, -0.045], [0.0145, -0.039], [0.013, -0.035],
		[0.013, 0.035], [0.0145, 0.039], [0.0145, 0.045], [0.010, 0.050]],
		Kit.put(0, 1.333, 0.004, 0, 0, 90), m, 0, 10)


## A box tree in a clay pot, for the look of the thing.
static func pot(root: Node3D, at: Vector3, r := 0.17) -> void:
	var k := Kit.new()
	k.frame = Transform3D(Basis(Vector3.UP, 0.6), at)
	var clay := Garden.mat(&"", Color(0.50, 0.255, 0.165), 0.25)
	k.lathe([[0.0, 0.0], [r * 0.68, 0.0], [r * 0.96, r * 1.55], [r * 1.10, r * 1.56], [r * 1.12, r * 1.86], [r * 1.00, r * 1.88], [r * 0.96, r * 1.70], [0.0, r * 1.66]], Kit.HERE, clay, 0.004, 28)
	var leaf := Garden.mat(&"leaf", Color(0.42, 0.45, 0.30), 1.0, 2.0)
	k.sheet(26, 16, func(u: float, v: float) -> Vector3:
		var t := TAU * u
		var q := PI * lerpf(0.0, 0.93, v)
		var d := Vector3(sin(q) * cos(t), cos(q), -sin(q) * sin(t))
		return d * r * 1.45 * (1.0 + 0.16 * bumps(d * 4.0) + 0.10 * bumps(d * 11.0)) + Vector3.UP * r * 3.05, Kit.HERE, leaf, Vector2(1.6, 0.8))
	cushion(k, Vector3(r * 2.1, r * 0.55, r * 2.1), Kit.put(0, r * 4.20, 0), snow(), 2.0)
	k.build(root, "PotTree")
	Kit.solid(root, Vector3(r * 2.1, r * 4.2, r * 2.1), at + Vector3.UP * r * 2.1, &"plant", null, World.L_WORLD).name = "PotSolid"


## The lamp on the wall and the little lights on the rail: one lamp for World.light, "porch".
static func lights(root: Node3D, at: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = "PorchLights"
	root.add_child(n)
	var iron := Garden.mat(&"", Color(0.055, 0.058, 0.062), 0.5)
	var k := Kit.new()
	k.frame = Transform3D(Basis.IDENTITY, at)
	k.box(Vector3(0.085, 0.20, 0.018), Vector3(0, 0.02, 0.009), iron)
	k.tube([Vector3(0, 0.07, 0.012), Vector3(0, 0.13, 0.05), Vector3(0, 0.135, 0.105)], 0.008, Kit.HERE, iron, true, 1, 8)
	k.lathe([[0.012, 0.145], [0.030, 0.125], [0.076, 0.098], [0.080, 0.088], [0.0, 0.092]], Kit.put(0, 0, 0.105), iron, 0.001, 18)
	k.lathe([[0.0, -0.105], [0.050, -0.100], [0.052, -0.088], [0.0, -0.086]], Kit.put(0, 0, 0.105), iron, 0.001, 18)
	for i in 6: k.rod(Vector3(cos(i * TAU / 6.0) * 0.050, -0.094, 0.105 + sin(i * TAU / 6.0) * 0.050), Vector3(cos(i * TAU / 6.0) * 0.068, 0.092, 0.105 + sin(i * TAU / 6.0) * 0.068), 0.0028, iron)
	k.build(n, "Lantern")
	var g := Kit.new()
	g.frame = Transform3D(Basis.IDENTITY, at)
	g.sphere(Vector3(0.026, 0.040, 0.026), Vector3(0, 0.0, 0.105), Fixtures.glow_mat(Color(1.0, 0.72, 0.42)), 14)
	g.build(n, "Bulb", Kit.HERE, false)
	# the wire hangs from post to post, a bulb every 14 cm, and some of them have slipped
	var wire := Kit.new()
	var green := Garden.mat(&"", Color(0.030, 0.055, 0.035), 0.0)
	var spots := []
	var top := Porch.DECK + Porch.RAIL - 0.045
	var i := 0
	for side: Array in sides():
		var a: Vector3 = side[0]
		var b: Vector3 = side[1]
		var in_ := Vector3.UP.cross((b - a).normalized()) * -0.062
		var c := Vector3((Porch.X0 + Porch.X1) * 0.5, 0, (Porch.Z0 + Porch.Z1) * 0.5)
		if in_.dot(c - (a + b) * 0.5) < 0.0: in_ = -in_
		var n_ := int(a.distance_to(b) / 0.14)
		var pts := []
		for j in n_ + 1:
			var u := j / float(n_)
			var sag := 0.055 * absf(sin(u * PI * maxf(roundf(a.distance_to(b) / 0.78), 1.0)))
			var p := a.lerp(b, u) + in_ + Vector3.UP * (top - sag)
			pts.append(p)
			spots.append(Transform3D(Basis(Vector3(1, 0, 0.3).normalized(), 0.5 * sin(i * 2.4)), p + Vector3.DOWN * 0.012))
			i += 1
		wire.tube(pts, 0.0022, Kit.HERE, green, true, 0, 4)
	wire.build(n, "Wire", Kit.HERE, false)
	var bulb := Kit.new()
	bulb.sphere(Vector3(0.0062, 0.0100, 0.0062), Vector3.ZERO, Fixtures.glow_mat(Color(1.0, 0.66, 0.33)), 8)
	Kit.spread(n, "Bulbs", bulb.mesh(), spots, false)
	return n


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
