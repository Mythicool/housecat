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
	var m := Garden.mat(&"", Color.WHITE, 0.0)
	var k := Kit.new()
	var snow := Kit.Buf.new()
	k._bufs[m] = snow
	var r := RandomNumberGenerator.new()
	r.seed = 3075
	for p: Vector2 in HOLES:
		var back := 1.0 if p.y < 12.0 else -1.0
		_mouth(snow, p, back)
		# Keep the centre open between two tall clumps and a broken, shorter tuft.
		var flank := 1.0 if r.randf() < 0.5 else -1.0
		_tuft(k, m, r, p + Vector2(flank * 0.104, back * 0.068), 3, 1.0)
		_tuft(k, m, r, p + Vector2(-flank * 0.131, back * 0.013), 2, 0.77)
		_tuft(k, m, r, p + Vector2(flank * 0.142, -back * 0.060), 0, 0.58)
	k.build(self, "WinterGrass")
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


## The near edge is worn down to the snow. A bank rises above the far wall.
## Follow the actual snow triangles so only the outer skirt goes below the crust.
static func _mouth(b: Kit.Buf, p: Vector2, back: float) -> void:
	var start := b.v.size()
	_snow_vertex(b, p, 0.002, Vector3.UP, Color("211f28"))
	for i in 24:
		var a := TAU * i / 24.0
		var dir := Vector2.from_angle(a)
		var across := Vector3(dir.x, 0, dir.y)
		var ripple := sin(3.0 * a + p.x) + 0.52 * cos(7.0 * a + p.y)
		var ray := dir * Vector2(0.082, 0.060) * (1.0 + 0.072 * ripple)
		var crest := 0.005 + (0.011 + 0.0025 * ripple) * (1.0 + dir.y * back)
		_snow_vertex(b, p + ray * 0.54, 0.002, Vector3.UP, Color("38313a"))
		_snow_vertex(b, p + ray * 0.74, 0.003, Vector3.UP - across * 0.6, Color("504855"))
		_snow_vertex(b, p + ray * 0.81, crest * 0.82, Vector3.UP - across * 1.6, Color("a1b4ca"))
		_snow_vertex(b, p + ray * 0.96, crest, Vector3.UP, Color("eef4fa"))
		_snow_vertex(b, p + ray * 1.31, crest * 0.60, Vector3.UP + across * 0.44, Color("e1eaf5"))
		_snow_vertex(b, p + ray * (1.78 + ripple * 0.12), -0.004, Vector3.UP, Color("e6edf6"))
		var j := start + 1 + i * 6
		var n := start + 1 + ((i + 1) % 24) * 6
		b.tri.append(Vector3(start, j, n))
		for ring in 5:
			b.tri.append(Vector3(j + ring, j + ring + 1, n + ring + 1))
			b.tri.append(Vector3(j + ring, n + ring + 1, n + ring))


static func _snow_vertex(b: Kit.Buf, at: Vector2, rise: float, normal: Vector3, shade: Color) -> void:
	b.v.append(on_snow(at) + Vector3.UP * (rise - 0.005))
	b.n.append(normal.normalized())
	b.t.append(Vector4(1, 0, 0, 1))
	b.uv.append(at)
	b.c.append(shade)


static func _tuft(k: Kit, m: Material, r: RandomNumberGenerator, at: Vector2, heads: int, size: float) -> void:
	for i in 6 + heads:
		var a := i * 2.40 + at.y + r.randf_range(-0.32, 0.32)
		var out := Vector3(cos(a), 0, sin(a))
		var root := on_snow(at + Vector2.from_angle(a) * r.randf_range(0.004, 0.026)) - Vector3.UP * 0.024
		var tall := size * r.randf_range(0.17, 0.28)
		var bend := size * (out * r.randf_range(0.05, 0.12) + Vector3.RIGHT * 0.033)
		k.tint = Color("805436").lerp(Color("d5ad67"), r.randf())
		if i >= heads:
			# Short leaves fold over and dry to fine points.
			var rise := Vector3.UP * tall * r.randf_range(0.27, 0.64)
			k.tube([root, root + rise * 0.68 + bend * 0.16, root + rise + bend * 0.57,
				root + rise * 0.91 + bend, root + rise * 0.54 + bend * 1.24],
				[0.003, 0.0042, 0.0034, 0.0021, 0.0002], Kit.HERE, m, false, 0, 3)
			continue
		var lift := Vector3.UP * tall
		var neck := root + lift * 0.86 + bend * 0.52
		var tip := root + lift + bend
		var axis := (tip - neck).normalized()
		var wing := axis.cross(out).normalized()
		k.tube([root, root + lift * 0.48 + bend * 0.11, neck, tip, tip + axis * 0.045],
			[0.0025, 0.002, 0.0016, 0.0011, 0.0004], Kit.HERE, m, false, 0, 4)
		for j in 5:
			var grain := tip + axis * j * 0.009
			var lean := axis + wing * (0.41 if j % 2 == 1 else -0.41)
			k.tint = Color("dce5e9") if j == 4 else Color("b8894f").lerp(Color("ebce95"), j * 0.25)
			k.tube([grain, grain + lean * 0.009, grain + lean * 0.022],
				[0.0015, 0.004, 0.00025], Kit.HERE, m, false, 0, 4)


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
