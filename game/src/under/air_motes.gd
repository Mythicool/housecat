extends RefCounted
## Dust that has hung in the light for forty years: one mesh of small squares, all of it moves in the shader. Motes are only there where the shafts are, because nobody sees the others.

const COUNT := 16000


## The points, for another core.
static func mesh(lines: Array[Vector4], fall: Vector3) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 40
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()
	var long := 0.0
	for l in lines: long += l.y - l.x
	for l in lines:
		for i in int(COUNT * (l.y - l.x) / long):
			var down := pow(rng.randf(), 0.75) * 23.2          # more of them near the floor, where the cat is
			var p := Vector3(rng.randf_range(l.x, l.y), 24.0, l.z + rng.randfn(0.0, 0.30)) + fall * down
			if p.x < 18.5: continue
			var k := Color(rng.randf(), rng.randf(), rng.randf(), rng.randf())
			var a := v.size()
			for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
				v.append(p)
				uv.append(q)
				c.append(k)
			for q: int in [0, 1, 2, 0, 2, 3]: idx.append(a + q)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


static func make(m: ArrayMesh) -> MeshInstance3D:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/under/motes.gdshader")
	m.surface_set_material(0, mat)
	var i := MeshInstance3D.new()
	i.name = "Motes"
	i.mesh = m
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	i.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	i.custom_aabb = AABB(Vector3(17, 0, -29), Vector3(38, 25, 58))
	return i
