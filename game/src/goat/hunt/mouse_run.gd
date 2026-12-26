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
	var r := RandomNumberGenerator.new()
	r.seed = 3075
	for p: Vector2 in HOLES:
		k.frame = Transform3D(slope(p), on_snow(p))
		k.tint = Color("40373b")
		k.sphere(Vector3(0.079, 0.012, 0.057), Vector3.ZERO, m, 16)
		for i in 15:
			var a := TAU * i / 15.0
			k.tint = Color("deebfa")
			k.sphere(Vector3(0.033, r.randf_range(0.014, 0.026), 0.031), Vector3(0.087*cos(a), -0.004, 0.065*sin(a)), m, 10)
		for j in 23:
			var a := r.randf_range(0.0, TAU)
			var base := Vector3(cos(a), 0, sin(a)) * r.randf_range(0.08, 0.18)
			var tall := r.randf_range(0.09, 0.36)
			var tip := base * 1.7 + Vector3(0.045, tall * 0.77, 0)
			k.tint = Color("8a6543").lerp(Color("e2ba79"), r.randf())
			k.tube([base + Vector3.DOWN * 0.04, base + Vector3.UP * tall * 0.58, tip], [0.004, 0.0025, 0.0008], Kit.HERE, m, true, 0, 4)
			if j % 3 == 0:
				var dir := (tip - base - Vector3.UP * tall * 0.58).normalized()
				k.tube([tip, tip + dir * 0.023, tip + dir * 0.070], [0.004, 0.009, 0.001], Kit.HERE, m, false, 1, 6)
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
