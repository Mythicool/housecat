extends RefCounted
## Dust that a step shakes out of a joint between two boards. It comes down as a veil, slower and thinner the longer it falls. The graphics card moves it (veil.gdshader).
##   Veil.fall(parent, at, 0.6)       at: a place on the joint, big: 0.2 a trickle .. 1 a heavy step. It lies on the floor after about LONG seconds
##   Veil.way(seconds)                how many metres it has fallen by then, the same as in the shader

const SHADER := preload("res://src/under/above/veil.gdshader")
const PUFFS := 120
const LONG := 9.5
const PACE := 4.2                ## metres per second after the first moment
const EASE := 0.55               ## seconds until it has got there

static var _mesh: ArrayMesh


static func way(t: float) -> float: return PACE * (t - EASE * (1.0 - exp(-t / EASE)))


static func fall(parent: Node3D, at: Vector3, big: float) -> MeshInstance3D:
	if _mesh == null: _mesh = _balls()
	var v := MeshInstance3D.new()
	v.name = "Veil"
	v.mesh = _mesh
	v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	v.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	v.custom_aabb = AABB(Vector3(-4, -25, -3), Vector3(8, 26, 6))
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("born", World._time)
	m.set_shader_parameter("big", big)
	m.set_shader_parameter("pace", PACE)
	m.set_shader_parameter("ease_in", EASE)
	v.material_override = m
	parent.add_child(v)
	v.add_to_group(&"under_puff")
	v.global_position = at
	var t := v.create_tween()
	t.tween_interval(LONG)
	t.tween_callback(v.queue_free)
	return v


static func _balls() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 24
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var c := PackedColorArray()
	var id := PackedInt32Array()
	for i in PUFFS:
		var along := clampf(rng.randfn(0.0, 0.45), -1.15, 1.15)
		var some := Color(rng.randf(), rng.randf(), rng.randf(), rng.randf())
		var n := v.size()
		for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			v.append(Vector3(along, 0, 0))
			uv.append(q)
			c.append(some)
		id.append_array([n, n + 1, n + 2, n, n + 2, n + 3])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_INDEX] = id
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m
