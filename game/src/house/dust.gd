class_name Dust
extends MeshInstance3D
## Dust motes in all rooms, one mesh. The shader lets them drift and shows them only where light falls on them.

const PER_M3 := 34.0             ## motes in a cubic metre


static func make() -> Dust:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()
	for room: StringName in Plan.ROOMS:
		if room == &"utility" or room == &"bath": continue          # no sun ever comes in there
		var r := Shell.inner_rect(room).grow(-0.12)
		for i in int(r.get_area() * Plan.CEIL * PER_M3):
			var p := Vector3(rng.randf_range(r.position.x, r.end.x), rng.randf_range(0.02, Plan.CEIL - 0.1), rng.randf_range(r.position.y, r.end.y))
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
	var d := Dust.new()
	d.name = "Dust"
	d.mesh = m
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/house/dust.gdshader")
	d.material_override = mat
	d.cast_shadow = SHADOW_CASTING_SETTING_OFF
	d.custom_aabb = AABB(Vector3(-7, 0, -5.5), Vector3(14, 3, 11))
	return d
