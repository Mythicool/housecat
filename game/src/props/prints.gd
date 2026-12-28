class_name Prints
extends MultiMeshInstance3D
## Paw prints of a cat with wet or dirty paws. At most MOST prints, the oldest one is used again.

const MOST := 140
const STEPS := 13                ## prints until a paw is clean again
const TONE := {&"water": Color(0.10, 0.10, 0.10), &"milk": Color(0.93, 0.92, 0.88), &"soil": Color(0.13, 0.085, 0.055), &"flour": Color(0.96, 0.95, 0.92), &"honey": Color(0.55, 0.28, 0.05), &"egg": Color(0.90, 0.60, 0.12)}

var cat: Cat
var count := 0                   ## all prints so far, for wishes and tests
var _motion: CatMotion
var _last := [Vector3.INF, Vector3.INF, Vector3.INF, Vector3.INF]
var _was := [0, 0, 0, 0]
var _dirt := [0, 0, 0, 0]
var _kind: Array[StringName] = [&"", &"", &"", &""]


func _init(of: Cat) -> void:
	cat = of
	name = "Prints"


func _ready() -> void:
	_motion = cat.get_node_or_null("Motion") as CatMotion
	var q := PlaneMesh.new()
	q.size = Vector2(0.030, 0.034)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = q
	mm.instance_count = MOST
	mm.custom_aabb = AABB(Vector3(-13, -0.8, -5.3), Vector3(26.5, 3.2, 20.8))
	for i in MOST: mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3.DOWN))
	multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/props/print.gdshader")
	material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _physics_process(_dt: float) -> void:
	if _motion == null or _motion.paws == null: return
	for i in 4:
		var down: bool = _motion.paws.state[i] == CatMotionPaws.DOWN
		if down and _was[i] != 1 and cat.is_on_floor(): _step(i, _motion.paws.at[i])
		_was[i] = 1 if down else 0


## All four paws carry it now: snow that melts in the fur.
func soak(kind: StringName) -> void:
	for i in 4:
		_kind[i] = kind
		_dirt[i] = STEPS


static func snow_normal(g: Garden, p: Vector3) -> Vector3:
	const E := 0.05
	return Vector3(g.snow_level(p.x - E, p.z) - g.snow_level(p.x + E, p.z), E * 2.0,
			g.snow_level(p.x, p.z - E) - g.snow_level(p.x, p.z + E)).normalized()


## A flat paw sheet can straddle the diagonal between two snow triangles.
## Lift it only where the far side rises through a toe. The corners test
## the plane through the paw, keeping its own normal and direction.
static func snow_origin(g: Garden, p: Vector3, up: Vector3) -> Vector3:
	const EDGE := 0.020
	var centre := g.snow_level(p.x, p.z)
	for x: float in [-EDGE, EDGE]:
		for z: float in [-EDGE, EDGE]:
			var slope := (x * up.x + z * up.z) / maxf(up.y, 0.4)
			centre = maxf(centre, g.snow_level(p.x + x, p.z + z) + slope)
	p.y = centre + 0.00095
	return p


## A hind paw can still point down the ramp where the board crosses the
## snow at the same height. Keep its heading, but fit the whole print to
## the crust even when the centre of the paw needs no correction.
static func snow_step(g: Garden, at: Vector3, ahead: Vector3, yaw: float) -> Transform3D:
	var up := snow_normal(g, at)
	if absf(ahead.dot(up)) > 0.95:
		ahead = Vector3.FORWARD.rotated(Vector3.UP, yaw)
	var x := ahead.cross(up).normalized()
	var basis := Basis(x, up, x.cross(up).normalized()).scaled(Vector3.ONE * 1.56)
	return Transform3D(basis, snow_origin(g, at, up))


func _step(i: int, at: Vector3) -> void:
	var dirt := Spills.at_paw(at)
	if dirt != &"":
		_kind[i] = dirt
		_dirt[i] = STEPS
		return
	var snow := is_instance_valid(cat.floor_body) and cat.floor_body.has_meta(&"paw_tracks")
	if _dirt[i] <= 0 and not snow: return
	if _dirt[i] > 0: _dirt[i] -= 1
	var n := count % MOST
	count += 1
	var ahead: Vector3 = _motion.paws.way[i]
	if snow:
		# The edges of a print crumble outwards in the crust. Tracks fade
		# with the same clock as wet prints but never wet a clean paw.
		multimesh.set_instance_transform(n, snow_step(World.house.garden, at, ahead, cat.yaw))
		multimesh.set_instance_custom_data(n, Color(0.14, 0.23, 0.34, World._time))
		multimesh.set_instance_color(n, Color(0, 0 if i < 2 else 1, 1, 0.46))
		return
	var up: Vector3 = _motion.paws.up[i]
	var x := ahead.cross(up).normalized()
	var basis := Basis(x, up, x.cross(up).normalized())
	multimesh.set_instance_transform(n, Transform3D(basis, at + up * 0.0022))
	var c: Color = TONE.get(_kind[i], (Spills.LIQUIDS.get(_kind[i], [Color(0.1, 0.1, 0.1)])[0] as Color))
	multimesh.set_instance_custom_data(n, Color(c.r, c.g, c.b, World._time))
	multimesh.set_instance_color(n, Color(1, 1, 1, (0.30 if _kind[i] == &"water" else 0.85) * _dirt[i] / float(STEPS)))
