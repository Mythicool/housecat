class_name CatBodyFur
extends RefCounted
## Makes what the fur shader needs: two tiling volumes with hairs and tufts, and the triangles for all layers of the coat.

const LIB := preload("res://src/gen/sdf_mesher_lib.gdshaderinc")
const CODE := preload("res://shaders/cat/strands.gdshaderinc")


## A tiling volume with all its smaller levels. mode 1: single hairs, 2: tufts.
static func volume(mode: int, size: int, cells: int) -> ImageTexture3D:
	var data: PackedByteArray = SdfMesher.kept("fur%d" % mode, "%d %d %s" % [size, cells, CODE.code + LIB.code], _bake.bind(mode, size, cells))
	var list: Array[Image] = []
	var at := 0
	var s := size
	while s >= 1:
		for z in s:
			list.append(Image.create_from_data(s, s, false, Image.FORMAT_RGBA8, data.slice(at, at + s * s * 4)))
			at += s * s * 4
		s /= 2
	var t := ImageTexture3D.new()
	t.create(Image.FORMAT_RGBA8, size, size, size, true, list)
	return t


static func _bake(mode: int, size: int, cells: int) -> PackedByteArray:
	var rd := RenderingServer.create_local_rendering_device()
	var total := 0
	var s := size
	while s >= 1:
		total += s * s * s
		s /= 2
	var buf := rd.storage_buffer_create(total * 4)
	var from := 0
	var to := 0
	s = size
	var use := mode
	var made := {}
	while s >= 1:
		if not made.has(use):
			var src := RDShaderSource.new()
			src.source_compute = "#version 450\n#define MODE %d\n%s\n%s" % [use, LIB.code, CODE.code]
			var spirv := rd.shader_compile_spirv_from_source(src)
			if spirv.compile_error_compute != "": push_error("fur volume: " + spirv.compile_error_compute)
			var sh := rd.shader_create_from_spirv(spirv)
			var u := RDUniform.new()
			u.uniform_type = RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER
			u.binding = 0
			u.add_id(buf)
			made[use] = [sh, rd.compute_pipeline_create(sh), rd.uniform_set_create([u], sh, 0)]
		var c := rd.compute_list_begin()
		rd.compute_list_bind_compute_pipeline(c, made[use][1])
		rd.compute_list_bind_uniform_set(c, made[use][2], 0)
		rd.compute_list_set_push_constant(c, PackedInt32Array([s, cells, from, to]).to_byte_array(), 16)
		var g := ceili(s / 4.0)
		rd.compute_list_dispatch(c, g, g, g)
		rd.compute_list_end()
		rd.submit()
		rd.sync()
		use = 3
		from = to
		to += s * s * s
		s /= 2
	var out := rd.buffer_get_data(buf)
	for m: Array in made.values(): rd.free_rid(m[0])
	rd.free_rid(buf)
	rd.free()
	return out


# --- meshes with many copies of the same points ---
# The shaders tell the copies apart by VERTEX_ID. Only one copy and the list of triangles are kept in the cache, in the format of the
# graphics card. Loading then only repeats bytes, which is ten times faster than arrays that the engine has to convert.

## base: arrays of one copy. ids: triangles of all copies.
static func pack(base: Array, times: int, ids: PackedInt32Array) -> Dictionary:
	var one := base.duplicate()
	one[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 0, 0])
	if one[Mesh.ARRAY_CUSTOM1] != null:            # shares of head, leg and tail: eight bits are enough
		var from: PackedFloat32Array = one[Mesh.ARRAY_CUSTOM1]
		var to := PackedByteArray()
		to.resize(from.size())
		for i in from.size(): to[i] = roundi(clampf(from[i], 0.0, 1.0) * 255.0)
		one[Mesh.ARRAY_CUSTOM1] = to
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, one, [], {}, (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
	var d: Dictionary = (mesh.get("_surfaces") as Array)[0]
	d.times = times
	d.index_count = ids.size()
	if int(d.vertex_count) * times > 65536:
		d.index_data = ids.to_byte_array()
	else:
		var small := PackedByteArray()
		small.resize(ids.size() * 2)
		for i in ids.size(): small.encode_u16(i * 2, ids[i])
		d.index_data = small
	return d


static func unpack(d: Dictionary) -> ArrayMesh:
	var s := d.duplicate()
	var n: int = d.vertex_count
	var places: PackedByteArray = d.vertex_data
	s.vertex_data = _repeat(places.slice(0, n * 12), d.times) + _repeat(places.slice(n * 12), d.times)       # all places come first, then all normals
	s.skin_data = _repeat(d.skin_data, d.times)
	s.attribute_data = _repeat(d.attribute_data, d.times)
	s.vertex_count = n * int(d.times)
	s.erase("times")
	var mesh := ArrayMesh.new()
	mesh.set("_surfaces", [s])
	return mesh


static func _repeat(b: PackedByteArray, times: int) -> PackedByteArray:
	var out := b.duplicate()
	var have := 1
	while have < times:
		var more := mini(have, times - have)
		out.append_array(out if more == have else out.slice(0, more * b.size()))
		have += more
	return out


## The triangles of all layers. The outer layer comes first: what it covers is hidden for the layers below, which saves most of the drawing.
static func layer_ids(ids: PackedInt32Array, n: int, layers: int) -> PackedInt32Array:
	var many := PackedInt32Array()
	many.resize(ids.size() * layers)
	var at := 0
	for l in layers:
		var add := l * n
		for i in ids:
			many[at] = i + add
			at += 1
	return many


## Triangles of ribbons: n roots, every ribbon has "rows" cross lines of two corners. Copy number = row * 2 + side.
static func ribbon_ids(n: int, rows: int) -> PackedInt32Array:
	var ids := PackedInt32Array()
	ids.resize(n * (rows - 1) * 6)
	var at := 0
	for i in n:
		for r in rows - 1:
			var p := i + r * 2 * n
			ids[at] = p
			ids[at + 1] = p + n
			ids[at + 2] = p + 2 * n
			ids[at + 3] = p + n
			ids[at + 4] = p + 3 * n
			ids[at + 5] = p + 2 * n
			at += 6
	return ids
