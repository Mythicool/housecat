extends RefCounted
## Dust in the air: soft balls in one mesh, the graphics card moves them (shaders/under/dust_cloud.gdshader). They are light, so they fly out fast, stop, hang there and sink.
##   Cloud.blow(parent, from, way, far, power)      the cone of a sneeze
##   Cloud.puff(parent, at, big)                    a round one. big: 0.1 a paw .. 1 a drift that somebody has dived into

const SHADER := preload("res://shaders/under/dust_cloud.gdshader")
const BALLS := 56
const LONG := 4.6                ## seconds

static var _balls: ArrayMesh


static func blow(parent: Node3D, from: Vector3, way: Vector3, far: float, power: float) -> void:
	_make(parent, from, way, {"far": far * 0.85, "spread": 0.60, "big": lerpf(0.35, 1.0, power), "thick": lerpf(0.42, 0.85, power)})


static func puff(parent: Node3D, at: Vector3, big: float) -> void:
	_make(parent, at, Vector3.UP, {"far": 0.85 * big, "ball": 1.0, "big": big, "thick": 0.75})


## Out of sight and long over: only so that the graphics card has its program before the first sneeze. It does not have to be drawn, the engine prepares whatever enters the scene.
static func warm(parent: Node3D) -> void:
	var c := _make(parent, (World.cat as Cat).global_position, Vector3.UP, {"far": 0.1, "spread": 0.1, "big": 0.02, "thick": 0.0})
	c.name = "WarmUp"


static func _make(parent: Node3D, at: Vector3, way: Vector3, values: Dictionary) -> MeshInstance3D:
	if _balls == null: _balls = _mesh()
	var c := MeshInstance3D.new()
	c.name = "Dust"
	c.mesh = _balls
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	c.custom_aabb = AABB(Vector3(-4, -4, -8), Vector3(8, 8, 12))
	var m := ShaderMaterial.new()
	m.shader = SHADER
	for k: String in values: m.set_shader_parameter(k, values[k])
	m.set_shader_parameter("born", World._time)
	c.material_override = m
	parent.add_child(c)
	c.add_to_group(&"under_puff")
	c.global_transform = Transform3D(Basis.looking_at(way, Vector3.UP if absf(way.y) < 0.98 else Vector3.RIGHT), at)
	var t := c.create_tween()
	t.tween_interval(LONG)
	t.tween_callback(c.queue_free)
	return c


static func _mesh() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var c := PackedColorArray()
	var id := PackedInt32Array()
	for i in BALLS:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf())
		var way := Vector3(cos(a) * r, sin(a) * r, lerpf(0.12, 1.0, pow(rng.randf(), 0.7)))          # across, and how far along
		var some := Color(rng.randf(), rng.randf(), rng.randf(), rng.randf())
		var n := v.size()
		for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			v.append(way)
			uv.append(q)
			c.append(some)
		id.append_array([n, n + 1, n + 2, n, n + 2, n + 3])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_INDEX] = id
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m
