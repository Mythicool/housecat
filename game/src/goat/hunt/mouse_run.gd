extends Node3D
## Tunnels under bent seed heads. The tracks are a ring of paired prints in one draw call.
const HOLES := [Vector2(-7.08, 11.18), Vector2(-6.36, 13.38), Vector2(-1.35, 13.55), Vector2(0.10, 10.72)]
const PRINTS := 40
var _prints: MultiMesh
var _last := Vector2.ZERO
var _next := 0


static func on_snow(p: Vector2) -> Vector3:
	return Vector3(p.x, World.house.garden.snow_level(p.x, p.y) + 0.005, p.y)


## Align paws and prints to the local slope without querying physics.
static func slope(p: Vector2) -> Basis:
	var garden := World.house.garden as Garden
	var x := garden.snow_level(p.x - 0.05, p.y) - garden.snow_level(p.x + 0.05, p.y)
	var z := garden.snow_level(p.x, p.y - 0.05) - garden.snow_level(p.x, p.y + 0.05)
	return Basis(Quaternion(Vector3.UP, Vector3(x, 0.10, z).normalized()))


func _ready() -> void:
	name = "MouseRun"
	var grass := Garden.mat(&"", Color.WHITE, 0.0, 1.0, true)
	var k := Kit.new()
	var snow := Kit.Buf.new()
	k._bufs[grass] = snow
	var r := RandomNumberGenerator.new()
	r.seed = 3075
	for p: Vector2 in HOLES:
		var back := 1.0 if p.y < 12.0 else -1.0
		_mouth(snow, p, back)
		# Keep the centre open between two tall clumps and a broken, shorter tuft.
		var flank := 1.0 if r.randf() < 0.5 else -1.0
		_tuft(k, grass, r, p, Vector2(flank * 0.104, back * 0.068), 3, 1.0)
		_tuft(k, grass, r, p, Vector2(-flank * 0.131, back * 0.013), 2, 0.77)
		_tuft(k, grass, r, p, Vector2(flank * 0.142, -back * 0.060), 0, 0.58)
	k.build(self, "WinterGrass")
	var m := Garden.mat(&"", Color.WHITE, 0.0)
	k = Kit.new()
	k.tint = Color("9aaec8")
	for side: float in [-1.0, 1.0]:
		k.sphere(Vector3(0.009, 0.003, 0.016), Vector3(0.022 * side, -0.003, -0.025), m, 8)
		k.sphere(Vector3(0.007, 0.003, 0.009), Vector3(0.011 * side, -0.003, 0.016 * side + 0.021), m, 8)
	var places := []
	places.resize(PRINTS)
	places.fill(Kit.HERE)
	_prints = Kit.spread(self, "Tracks", k.mesh(), places, false).multimesh
	_prints.visible_instance_count = 0


## The near edge is trodden flat. On the other side the crust rolls
## forward over the tunnel, leaving a sheltered hollow under the lip.
static func _mouth(b: Kit.Buf, p: Vector2, back: float) -> void:
	var start := b.v.size()
	var lean := 0.25 * sin(p.x + 3.0 * p.y)
	_snow_vertex(b, p, 0.002, Vector3.UP, Color("282631"))
	for i in 24:
		var a := TAU * i / 24.0
		var dir := Vector2.from_angle(a)
		var across := Vector3(dir.x, 0, dir.y)
		var ripple := sin(3.0 * a + p.x) + 0.52 * cos(7.0 * a + p.y)
		var depth := dir.y * back + dir.x * lean
		var arch := smoothstep(-0.48, 0.94, depth)
		var wear := 1.0 - smoothstep(-0.95, 0.12, depth)
		var ray := dir * Vector2(0.084, 0.062) * (1.0 + 0.060 * ripple)
		var crest := 0.002 + arch * (0.040 + 0.004 * ripple) + 0.006 * maxf(0.0, ripple)
		var tip := 0.78 - arch * (0.29 + 0.044 * ripple)
		# Shade the floor into the roof. Keep the worn approach light so
		# it runs straight into the snow between the broken shoulders.
		_snow_vertex(b, p + ray * 0.40, 0.002, Vector3.UP, Color("221f28").lerp(Color("676775"), wear))
		_snow_vertex(b, p + ray * 0.68, 0.002, Vector3.UP, Color("262431").lerp(Color("adb5be"), wear))
		_snow_vertex(b, p + ray * 0.72, 0.002 + crest * 0.24, Vector3.UP - across * arch,
			Color("403e49").lerp(Color("d3d9e0"), wear))
		_snow_vertex(b, p + ray * tip, 0.002 + crest * 0.65, Vector3.UP.lerp(-across - Vector3.UP * 0.28, arch),
			Color("8a8991").lerp(Color("e3e8ed"), wear))
		_snow_vertex(b, p + ray * (tip + 0.054), 0.002 + crest * 0.90, Vector3.UP - across * arch * 2.0,
			Color("dce3e8"))
		_snow_vertex(b, p + ray * (tip + 0.23), 0.002 + crest, Vector3.UP, Color("eef2f6"))
		_snow_vertex(b, p + ray * 1.23, crest * 0.73, Vector3.UP + across * arch * 0.50, Color("e6ebf3"))
		_snow_vertex(b, p + ray * (1.52 + ripple * 0.11), crest * 0.26,
			Vector3.UP + across * arch * 0.38, Color("e4eaf2"))
		_snow_vertex(b, p + ray * (1.86 + ripple * 0.12), -0.005, Vector3.UP, Color("e7ecf4"))
	_rings(b, start, 24, 9)
	# Loosened snow lies in two short sprays either side of the entrance.
	for clod: Vector3 in [Vector3(-0.068, -0.054, 0.014), Vector3(-0.057, -0.062, 0.009),
			Vector3(-0.073, -0.075, 0.006), Vector3(0.063, -0.048, 0.011), Vector3(0.077, -0.055, 0.008)]:
		var at := p + Vector2(clod.x + lean * 0.024, clod.y * back)
		start = b.v.size()
		_snow_vertex(b, at, clod.z * 0.64, Vector3.UP, Color("eef3f6"))
		for i in 5:
			var dir := Vector2.from_angle(i * TAU / 5.0 + p.x + clod.z * 230.0)
			var ray := dir * Vector2(1.0, 0.76) * clod.z
			_snow_vertex(b, at + ray * 0.62, clod.z * 0.44, Vector3(dir.x, 1.0, dir.y), Color("e7eaf1"))
			_snow_vertex(b, at + ray, -0.002, Vector3.UP, Color("c7d1df"))
		_rings(b, start, 5, 2)


static func _rings(b: Kit.Buf, start: int, spokes: int, rows: int) -> void:
	for i in spokes:
		var j := start + 1 + i * rows
		var n := start + 1 + ((i + 1) % spokes) * rows
		b.tri.append(Vector3(start, j, n))
		for ring in rows - 1:
			b.tri.append(Vector3(j + ring, j + ring + 1, n + ring + 1))
			b.tri.append(Vector3(j + ring, n + ring + 1, n + ring))


static func _snow_vertex(b: Kit.Buf, at: Vector2, rise: float, normal: Vector3, shade: Color) -> void:
	b.v.append(on_snow(at) + Vector3.UP * (rise - 0.005))
	b.n.append(normal.normalized())
	b.t.append(Vector4(1, 0, 0, 1))
	b.uv.append(at)
	b.c.append(shade)


static func _tuft(k: Kit, m: Material, r: RandomNumberGenerator, hole: Vector2, offset: Vector2, heads: int, size: float) -> void:
	var at := hole + offset
	for i in 10 + heads:
		var a := i * 2.40 + at.y + r.randf_range(-0.32, 0.32)
		var out := Vector3(cos(a), 0, sin(a))
		var root := on_snow(at + Vector2.from_angle(a) * r.randf_range(0.004, 0.020)) - Vector3.UP * 0.020
		# The short blades near the tunnel grow up the bank. Leave the
		# space above the opening clear even when the tips fold over.
		var spread := 1.0 - 0.74 * maxf(0.0, -out.x * signf(offset.x))
		k.tint = Color("976435").lerp(Color("e5c988"), r.randf())
		if i >= heads:
			_blade(k, m, r, root, out, size, spread)
		else:
			_seed_head(k, m, r, root, out, size, spread)


## Each ribbon turns a little as it curls. The outer leaves have fallen
## under the weight of the snow and the inner ones still stand upright.
static func _blade(k: Kit, m: Material, r: RandomNumberGenerator, root: Vector3, out: Vector3, size: float, spread: float) -> void:
	var fall := r.randf()
	var angle := lerpf(0.88, 3.06, fall)
	var rise := lerpf(0.166, 0.055, fall) * size * r.randf_range(0.80, 1.16)
	var reach := lerpf(0.036, 0.107, fall) * size * spread / (1.0 - cos(angle))
	var half := r.randf_range(0.0024, 0.0042) * sqrt(size)
	var twist := r.randf_range(-1.25, 1.25)
	var side := Vector3.UP.cross(out)
	k.sheet(1, 9, func(u: float, t: float) -> Vector3:
		var s := sin(t * angle)
		var c := cos(t * angle)
		var centre := root + Vector3.UP * (rise * s) + out * (reach * (1.0 - c))
		var axis := (Vector3.UP * (rise * c) + out * (reach * s)).normalized()
		return centre + side.rotated(axis, twist * t) * (half * (2.0 * u - 1.0) * (1.0 - 0.98 * t * t)),
		Kit.HERE, m)


static func _seed_head(k: Kit, m: Material, r: RandomNumberGenerator, root: Vector3, out: Vector3, size: float, spread: float) -> void:
	var lift := Vector3.UP * size * r.randf_range(0.17, 0.255)
	var bow := (out * r.randf_range(0.06, 0.115) + Vector3.RIGHT * 0.023) * (spread * size)
	var stem := []
	for j in 7:
		var t := j / 6.0
		stem.append(root + lift * sin(t * 1.27) + bow * (t * t))
	var tip: Vector3 = stem[6]
	var axis := (lift * (1.27 * cos(1.27)) + 2.0 * bow).normalized()
	stem.append(tip + axis * 0.048)
	k.tube(stem, [0.0019, 0.0017, 0.0016, 0.0015, 0.0014, 0.0012, 0.001, 0.0003], Kit.HERE, m, false, 0, 3)
	var side := axis.cross(out).normalized()
	for j in 6:
		var taper := 1.0 - 0.085 * j
		var grain := tip + axis * (j * 0.0075)
		var lean := axis + side * (0.38 if j % 2 == 1 else -0.38) * taper
		k.tint = Color("dce5e9") if j == 5 else Color("ae783e").lerp(Color("efd396"), j * 0.24)
		k.tube([grain, grain + lean * 0.008, grain + lean * (0.022 * taper)],
			[0.0013, 0.0041 * taper, 0.00015], Kit.HERE, m, false, 0, 3)


func start(p: Vector2) -> void:
	_last = p
	_next = 0
	_prints.visible_instance_count = 0


func step(p: Vector2) -> void:
	if _last.distance_squared_to(p) < 0.12 * 0.12: return
	var d := p - _last
	var b := slope(_last) * Basis(Vector3.UP, atan2(-d.x, -d.y))
	_prints.set_instance_transform(_next, Transform3D(b, on_snow(_last)))
	_prints.visible_instance_count = mini(_prints.visible_instance_count + 1, PRINTS)
	_next = (_next + 1) % PRINTS
	_last = p
