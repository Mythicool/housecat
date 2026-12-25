class_name CatBodyFur
extends RefCounted
## Makes what the fur shader needs: two tiling volumes with hairs and tufts, and the triangles for all layers of the coat.

const GAP := 0.00062             ## distance between two layers of the coat, metres. On the head it is 1.6 times as much, see fur.gdshader
const LIB := preload("res://src/gen/sdf_mesher_lib.gdshaderinc")
const CODE := preload("res://shaders/cat/strands.gdshaderinc")


## A tiling volume with all its smaller levels, as the slices of an ImageTexture3D. mode 1: single hairs, 2: tufts. May run in a thread.
static func slices(data: PackedByteArray, size: int) -> Array[Image]:
	var list: Array[Image] = []
	var at := 0
	var s := size
	while s >= 1:
		for z in s:
			list.append(Image.create_from_data(s, s, false, Image.FORMAT_RGBA8, data.slice(at, at + s * s * 4)))
			at += s * s * 4
		s /= 2
	return list


static func volume(list: Array[Image]) -> ImageTexture3D:
	var t := ImageTexture3D.new()
	var size := list[0].get_width()
	t.create(Image.FORMAT_RGBA8, size, size, size, true, list)
	return t


static func volume_key(size: int, cells: int) -> String: return "%d %d %s" % [size, cells, CODE.code + LIB.code]


static func bake(mode: int, size: int, cells: int) -> PackedByteArray:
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

const FORMAT := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT) \
	| (Mesh.ARRAY_CUSTOM_RGBA8_SNORM << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA8_SNORM << Mesh.ARRAY_FORMAT_CUSTOM3_SHIFT)

## One copy in the format of the engine. base: its arrays. frame: add normal and lie of the rest pose as custom2 and custom3.
## The triangles are still missing: they come from "ids", see finish. Must run in the main thread.
static func pack(base: Array, times: int, ids: Callable, frame := false) -> Dictionary:
	var one := base.duplicate()
	if frame:
		var n0 := PackedByteArray()
		var t0 := PackedByteArray()
		n0.resize(one[Mesh.ARRAY_VERTEX].size() * 4)
		t0.resize(n0.size())
		for i in n0.size() / 4:
			for k in 3:
				n0.encode_s8(i * 4 + k, roundi(one[Mesh.ARRAY_NORMAL][i][k] * 127.0))
				t0.encode_s8(i * 4 + k, roundi(one[Mesh.ARRAY_TANGENT][i * 4 + k] * 127.0))
		one[Mesh.ARRAY_CUSTOM2] = n0
		one[Mesh.ARRAY_CUSTOM3] = t0
	if one[Mesh.ARRAY_CUSTOM1] != null:            # shares of head, leg and tail: eight bits are enough
		var from: PackedFloat32Array = one[Mesh.ARRAY_CUSTOM1]
		var to := PackedByteArray()
		to.resize(from.size())
		for i in from.size(): to[i] = roundi(clampf(from[i], 0.0, 1.0) * 255.0)
		one[Mesh.ARRAY_CUSTOM1] = to
	one[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 0, 0])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, one, [], {}, FORMAT)
	return {"surface": (mesh.get("_surfaces") as Array)[0], "times": times, "ids": ids}


## Works out the triangles. The result can be kept in the cache. May run in a thread, like unfold.
static func finish(part: Dictionary) -> Dictionary:
	var ids: PackedInt32Array = part.ids.call()
	part.erase("ids")
	part.surface.index_count = ids.size()
	if int(part.surface.vertex_count) * int(part.times) > 65536:
		part.surface.index_data = ids.to_byte_array()
	else:
		var small := PackedByteArray()
		small.resize(ids.size() * 2)
		for i in ids.size(): small.encode_u16(i * 2, ids[i])
		part.surface.index_data = small
	return part


## Repeats the points. Adds "points": how many one copy has.
static func unfold(part: Dictionary) -> Dictionary:
	var s: Dictionary = part.surface
	var n: int = s.vertex_count
	var places: PackedByteArray = s.vertex_data
	part.points = n
	s.vertex_data = _repeat(places.slice(0, n * 12), part.times) + _repeat(places.slice(n * 12), part.times)       # all places come first, then all normals
	s.skin_data = _repeat(s.skin_data, part.times)
	s.attribute_data = _repeat(s.attribute_data, part.times)
	s.vertex_count = n * int(part.times)
	return part


static func mesh(part: Dictionary) -> ArrayMesh:
	var m := ArrayMesh.new()
	m.set("_surfaces", [part.surface])
	return m


static func _repeat(b: PackedByteArray, times: int) -> PackedByteArray:
	var out := b.duplicate()
	var have := 1
	while have < times:
		var more := mini(have, times - have)
		out.append_array(out if more == have else out.slice(0, more * b.size()))
		have += more
	return out


## The triangles of all layers. The outer layer comes first: what it covers is hidden for the layers below, which saves most of the drawing.
## Over short fur the upper layers are left out: a triangle only gets as many as its hair needs when it stands straight up.
static func layer_ids(a: Array, layers: int, gap := GAP) -> PackedInt32Array:
	var ids: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var color: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var part: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM1]
	var n := color.size()
	var need := PackedInt32Array()
	need.resize(n)
	for i in n:
		var long := color[i].r * 0.030
		need[i] = 0 if long < 0.0002 else mini(ceili(maxf(long / (gap * lerpf(1.0, 1.6, part[i * 4])), 5.0 * GAP / gap)) + 1, layers)
	var of_layer: Array[PackedInt32Array] = []             # triangles by the number of layers they need
	for l in layers + 1: of_layer.append(PackedInt32Array())
	for i in range(0, ids.size(), 3):
		var most := maxi(need[ids[i]], maxi(need[ids[i + 1]], need[ids[i + 2]]))
		of_layer[most].append_array([ids[i], ids[i + 1], ids[i + 2]])
	var many := PackedInt32Array()
	for l in layers:
		var add := l * n
		for most in range(layers - l, layers + 1):
			for i in of_layer[most]: many.append(i + add)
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
