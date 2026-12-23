class_name CatBodyFur
extends RefCounted
## Makes what the fur shader needs: two tiling volumes with hairs and tufts, and the mesh with all layers of the coat.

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


## One mesh with all layers. The shader finds the layer from VERTEX_ID, so the copies are plain copies. The outer layer comes first:
## what it covers is hidden for the layers below, which saves most of the drawing.
static func layered(base: Array, layers: int) -> Array:
	var n: int = base[Mesh.ARRAY_VERTEX].size()
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	for k in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_COLOR, Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]:
		var one: Variant = base[k]
		var all: Variant = one.duplicate()
		for i in layers - 1: all.append_array(one)
		a[k] = all
	var ids: PackedInt32Array = base[Mesh.ARRAY_INDEX]
	var many := PackedInt32Array()
	many.resize(ids.size() * layers)
	var at := 0
	for l in layers:
		var add := l * n
		for i in ids:
			many[at] = i + add
			at += 1
	a[Mesh.ARRAY_INDEX] = many
	return a
