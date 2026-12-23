extends Bench
## Checks the parts of Kit by numbers: triangles look outside, normals have length 1, the direction of the texture lies on the surface (a direction along the normal makes black pixels), textures keep their size.
## Then it shows one of each part.  tools/gd.sh 60 --resolution 1280x720 -- --auto=t_kit --mods=core,gen
func go() -> void:
	var list := {
		"box": func(k: Kit) -> void: k.box(Vector3(0.3, 0.2, 0.12), Kit.HERE, "oak"),
		"sharp box": func(k: Kit) -> void: k.box(Vector3(0.1, 0.2, 0.3), Kit.HERE, "oak", 0.0),
		"lathe": func(k: Kit) -> void: k.lathe([[0, 0], [0.06, 0], [0.09, 0.05], [0.05, 0.14], [0.07, 0.2], [0.064, 0.2], [0.044, 0.14], [0.08, 0.05], [0.05, 0.01], [0, 0.01]], Kit.HERE, "glazed_ceramic"),
		"cylinder": func(k: Kit) -> void: k.cylinder(0.08, 0.2, Kit.HERE, "brass"),
		"sphere": func(k: Kit) -> void: k.sphere(0.1, Kit.HERE, "brass"),
		"egg": func(k: Kit) -> void: k.sphere(Vector3(0.12, 0.05, 0.08), Kit.HERE, "porcelain"),
		"tube": func(k: Kit) -> void: k.tube([Vector3(-0.1, 0, 0), Vector3(0, 0.12, 0.03), Vector3(0.1, 0.05, 0), Vector3(0.12, 0.2, 0)], [0.02, 0.015, 0.02, 0.008], Kit.HERE, "walnut"),
		"round tube": func(k: Kit) -> void: k.tube([Vector3(-0.1, 0, 0), Vector3(0.1, 0.1, 0)], 0.02, Kit.HERE, "walnut", false, 2),
		"extrude": func(k: Kit) -> void: k.extrude([[-0.1, 0], [0.1, 0], [0.1, 0.05], [0.0, 0.18], [-0.1, 0.05]], 0.06, Kit.HERE, "birch"),
		"extrude, grain": func(k: Kit) -> void: k.extrude([[-0.1, 0], [0.1, 0], [0.1, 0.05], [0.0, 0.18], [-0.1, 0.05]], 0.06, Kit.HERE, "birch", 0.004, true),
		"slab": func(k: Kit) -> void: k.slab(Vector3(0.3, 0.03, 0.2), 0.05, Kit.HERE, "oak"),
		"long slab": func(k: Kit) -> void: k.slab(Vector3(0.12, 0.03, 0.3), 0.03, Kit.HERE, "oak"),
		"trim": func(k: Kit) -> void: k.trim([[0.02, 0], [0.02, 0.05], [0, 0.07]], [Vector3(-0.1, 0, 0.1), Vector3(-0.1, 0, -0.1), Vector3(0.1, 0, -0.1)], Vector3.UP, "painted_wood"),
		"closed trim": func(k: Kit) -> void: k.trim([[0.02, 0], [0.02, 0.05], [0, 0.07]], [Vector3(-0.1, 0, 0.1), Vector3(-0.1, 0, -0.1), Vector3(0.1, 0, -0.1), Vector3(0.1, 0, 0.1)], Vector3.UP, "painted_wood", true),
		"pillow": func(k: Kit) -> void: k.pillow(Vector3(0.36, 0.13, 0.36), Kit.HERE, Mats.of("velvet", Color(0.31, 0.36, 0.18)), 0.004),
		"seat": func(k: Kit) -> void: k.pillow(Vector3(0.4, 0.14, 0.36), Kit.HERE, Mats.of("linen", Color(0.75, 0.68, 0.55)), 0.004, 0.09),
		"sheet": func(k: Kit) -> void: k.sheet(16, 16, func(u: float, v: float) -> Vector3: return Vector3((u - 0.5) * 0.3, 0.03 * sin(u * 9.0) * cos(v * 7.0), (v - 0.5) * 0.3), Kit.HERE, "knit", Vector2(0.3, 0.3), 0.012),
		"quad": func(k: Kit) -> void: k.quad(Vector3(-0.1, 0.2, 0), Vector3(0.1, 0.2, 0), Vector3(0.1, 0, 0), Vector3(-0.1, 0, 0), "subway_tile"),
		"mirrored": func(k: Kit) -> void: k.box(Vector3(0.3, 0.2, 0.12), Transform3D(Basis.from_scale(Vector3(-1, 1, 1)), Vector3.ZERO), "oak"),
		"stretched": func(k: Kit) -> void: k.sphere(0.1, Transform3D(Basis.from_scale(Vector3(1, 2, 0.5)), Vector3.ZERO), "oak"),
	}
	var t_mats: GDScript = load("res://tests/t_mats.gd")
	t_mats.studio(World.stage)
	var i := 0
	for n: String in list:
		var k := Kit.new()
		var t0 := Time.get_ticks_usec()
		list[n].call(k)
		var us := Time.get_ticks_usec() - t0
		var m := k.mesh()
		var why := _judge(m)
		expect(why == "", "%-15s %5d points, %4d us %s" % [n, m.surface_get_array_len(0), us, why])
		var node := MeshInstance3D.new()
		node.mesh = m
		node.position = Vector3((i % 7) * 0.45, 0.12, (i / 7) * 0.5)
		World.stage.add_child(node)
		i += 1
	await TexBaker.finish()
	look(Vector3(1.35, 1.35, 2.2), Vector3(1.35, 0.05, 0.45), 50.0)
	await wait(30)
	await snap("kit", 1280)


## Empty when everything is right.
static func _judge(m: ArrayMesh) -> String:
	var a := m.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var t: PackedFloat32Array = a[Mesh.ARRAY_TANGENT]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for i in v.size():
		if absf(n[i].length() - 1.0) > 0.02: return "a normal has length %.3f" % n[i].length()
		if absf(n[i].dot(Vector3(t[i * 4], t[i * 4 + 1], t[i * 4 + 2]))) > 0.97: return "texture direction along the normal at %s" % v[i]
	var wrong := 0
	var hand := 0
	var world := 0.0
	var tex := 0.0
	for i in range(0, idx.size(), 3):
		var p := v[idx[i]]
		var q := v[idx[i + 1]]
		var r := v[idx[i + 2]]
		var f := (r - p).cross(q - p)              # clockwise triangles look towards the viewer
		if f.length() < 1e-9: continue
		if f.dot(n[idx[i]] + n[idx[i + 1]] + n[idx[i + 2]]) < 0.0: wrong += 1
		var du := uv[idx[i + 1]] - uv[idx[i]]
		var dv := uv[idx[i + 2]] - uv[idx[i]]
		var c := du.cross(dv)
		world += f.length()
		tex += absf(c)
		if absf(c) > 1e-9:
			var along := ((q - p) * dv.y - (r - p) * du.y) / c          # the way of +u in space
			var k := idx[i]
			if along.dot(Vector3(t[k * 4], t[k * 4 + 1], t[k * 4 + 2])) < 0.0: hand += 1
	if wrong > idx.size() / 60: return "%d triangles look inside" % wrong
	if hand > idx.size() / 30: return "%d triangles have the texture direction the wrong way round" % hand
	if world > 0.0 and (tex / world < 0.3 or tex / world > 3.3): return "the texture is stretched %.2f times" % (tex / world)
	return ""
