class_name TexBaker
extends RefCounted
## Makes tileable textures with relief on the graphics card, directly in its memory. One texture is one GLSL file in shaders/tex (see lib.gdshaderinc for the tools there).
##   TexBaker.get_set(&"oak") -> {albedo, relief, tile, gain}
## albedo: colour, alpha = the free mask of the texture. relief: normal in red and green (slopes times gain), roughness in blue, shade in alpha.
## On Vulkan with BC7, pack both RGBA maps on the card after filtering. Otherwise keep the original RGBA8 images.
## Drawing one texture takes a few milliseconds, so the pictures are made again at every start. Only the translated shaders are kept (user://cache/tex, hash of the source in the name).
## Translating is slow the first time (0.2 to 1 s each, the graphics driver keeps the result). It runs on all cores beside the other boot steps. A texture is a gray stand-in
## until its shader is ready; TexBaker.finish() waits for all of them.

const DIR := "res://shaders/tex/"
const CACHE := "user://cache/tex/"
const PARTS: Array[String] = ["lib", "surface", "finish", "bc7"]
const BC7 := RenderingDevice.DATA_FORMAT_BC7_UNORM_BLOCK
const BC7_SRGB := RenderingDevice.DATA_FORMAT_BC7_SRGB_BLOCK
const BLOCKS := RenderingDevice.DATA_FORMAT_R32G32B32A32_UINT
const SAMPLED := RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_FROM_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_TO_BIT
const SCRATCH := RenderingDevice.TEXTURE_USAGE_STORAGE_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_FROM_BIT
const HEAD := "#version 450\nlayout(push_constant, std430) uniform P { ivec2 size; vec2 mm; int step_no; float gain; float shade; int zero; } pc;\n#define ZERO pc.zero\n"

static var _sets := {}           ## name -> finished set
static var _pipes := {}          ## name -> [shader, pipeline], empty until the main thread has taken it over in _ready
static var _tasks := {}          ## name -> number of the running job
static var _queue: Array[StringName] = []    ## textures that wait for their shader
static var _dummies: Array[RID] = []
static var _pumping := false
static var _done := {}           ## name -> [shader, pipeline] fresh from a worker thread. Only this list and times are shared, _lock guards them
static var _lock := Mutex.new()
static var times := {}           ## name -> [milliseconds to translate, milliseconds in the driver]


## Starts to translate many textures at once, without waiting.
static func warm(list: Array) -> void:
	for n: StringName in [&"finish", &"bc7"] + list:
		if _pipes.has(n) or _tasks.has(n): continue
		if n == &"bc7" and not _can_pack(RenderingServer.get_rendering_device()):
			_pipes[n] = []
			continue
		var src := _source(n)
		if src == "": continue
		_pipes[n] = []
		_tasks[n] = WorkerThreadPool.add_task(_translate.bind(n, src), false, "texture " + n)


## Only Vulkan's image copy in block units is used here. RGBA8 stays usable without the optional pass.
static func _can_pack(rd: RenderingDevice) -> bool:
	return rd != null and RenderingServer.get_current_rendering_driver_name() == "vulkan" \
			and rd.texture_is_format_supported_for_usage(BC7, SAMPLED) \
			and rd.texture_is_format_supported_for_usage(BC7_SRGB, SAMPLED) \
			and rd.texture_is_format_supported_for_usage(BLOCKS, SCRATCH)


## Waits until every texture that was asked for is drawn. tell(share) shows the progress.
static func finish(tell := Callable()) -> void:
	var all := _queue.size()
	while not _queue.is_empty():
		if tell.is_valid(): tell.call(1.0 - _queue.size() / float(all))
		await World.get_tree().process_frame


static func get_set(name: StringName) -> Dictionary:
	if _sets.has(name): return _sets[name]
	var src := _source(name)
	if src == "": return {}
	var s := {
		"albedo": Texture2DRD.new(), "relief": Texture2DRD.new(), "px": Vector2i(_vec(src, "PX", Vector2(1024, 1024))),
		"tile": _vec(src, "TILE", Vector2.ONE), "gain": _vec(src, "GAIN", Vector2(2, 2)).x, "shade": _vec(src, "SHADE", Vector2.ONE).x,
	}
	_sets[name] = s
	warm([name])
	_queue.append(name)
	if not _pumping: _pump.call_deferred()
	return s


## Forgets a texture, so that the next get_set draws it again. The live bench uses it after a change of the file.
static func forget(name: StringName) -> void:
	_pipes.erase(name)
	_sets.erase(name)


## Gives the memory of the card back when the game ends.
static func close() -> void:
	var rd := RenderingServer.get_rendering_device()
	for n: StringName in _tasks.keys():
		WorkerThreadPool.wait_for_task_completion(_tasks[n])
		_take(n)
	_queue.clear()
	for n: StringName in _sets:
		for t: Texture2DRD in [_sets[n].albedo, _sets[n].relief]:
			var r := t.texture_rd_rid
			t.texture_rd_rid = RID()
			if r.is_valid(): rd.free_rid(r)
	for r in _dummies: rd.free_rid(r)
	for n: StringName in _pipes:
		if _pipes[n].size() == 2:
			rd.free_rid(_pipes[n][1])
			rd.free_rid(_pipes[n][0])
	_sets.clear()
	_pipes.clear()
	_tasks.clear()
	_dummies.clear()


static func _pump() -> void:
	if _pumping: return
	_pumping = true
	while not _queue.is_empty():
		var t0 := Time.get_ticks_msec()
		var pixels := 0
		for n: StringName in _queue.duplicate():
			if not _ready(&"finish") or not _ready(&"bc7") or not _ready(n): continue
			_queue.erase(n)
			if _pipes[n].is_empty(): continue
			RenderingServer.call_on_render_thread(_bake.bind(n, _sets[n]))
			# The driver keeps the temporary images until the frame retires, even after free_rid.
			var px: Vector2i = _sets[n].px
			pixels += px.x * px.y
			if pixels >= 8 * 1024 * 1024 or Time.get_ticks_msec() - t0 > 12: break
		await World.get_tree().process_frame
	_pumping = false

static func _ready(n: StringName) -> bool:
	if not _tasks.has(n): return true
	if not WorkerThreadPool.is_task_completed(_tasks[n]): return false
	WorkerThreadPool.wait_for_task_completion(_tasks[n])
	_tasks.erase(n)
	_take(n)
	return true


static func _take(n: StringName) -> void:
	_lock.lock()
	if _done.has(n): _pipes[n] = _done[n]
	_done.erase(n)
	_lock.unlock()


# --- translating ---
static func _read(file: String) -> String:
	var r := load(DIR + file + ".gdshaderinc") as ShaderInclude
	return r.code if r else ""

static func _source(name: StringName) -> String:
	if name == &"bc7": return "#version 450\n" + _read("bc7")
	if name == &"finish": return HEAD + _read("lib") + _read("finish")
	if not ResourceLoader.exists(DIR + name + ".gdshaderinc"): return ""
	return HEAD + _read("lib") + _read(name) + _read("surface")

static func _vec(src: String, key: String, fallback: Vector2) -> Vector2:
	var e := RegEx.create_from_string("#define\\s+%s\\s+(?:i?vec2\\()?([-0-9.]+)(?:\\s*,\\s*([-0-9.]+))?" % key)
	var m := e.search(src)
	if m == null: return fallback
	var a := m.get_string(1).to_float()
	return Vector2(a, m.get_string(2).to_float() if m.get_string(2) != "" else a)

## Runs in a worker thread.
static func _translate(name: StringName, src: String) -> void:
	var made := translate_text(name, src)
	_lock.lock()
	_done[name] = made
	_lock.unlock()

## Turns GLSL text into [shader, pipeline]. The result of the first half is kept in user://cache, so it is quick at the next start. Works in any thread. Empty after a mistake.
static func translate_text(name: String, src: String) -> Array:
	DirAccess.make_dir_recursive_absolute(CACHE)
	var rd := RenderingServer.get_rendering_device()
	if rd == null: return []                     # a test without a window: nothing is drawn
	var t0 := Time.get_ticks_msec()
	var file := CACHE + "%s_%s.program" % [name, (src + Engine.get_version_info().string).md5_text().left(12)]
	var spv := kept(file)
	if spv == null:
		var s := RDShaderSource.new()
		s.source_compute = src
		spv = rd.shader_compile_spirv_from_source(s)
		if spv.compile_error_compute != "":
			push_error("SHADER ERROR in %s: %s" % [name, _explain(spv.compile_error_compute, src)])
			return []
		keep(file, spv.bytecode_compute)
		Keep.only(file, name + "_")
	var t1 := Time.get_ticks_msec()
	var sh := rd.shader_create_from_spirv(spv)
	if not sh.is_valid(): return []
	var pipe := rd.compute_pipeline_create(sh)
	if not pipe.is_valid():
		rd.free_rid(sh)
		return []
	_lock.lock()
	times[name] = [t1 - t0, Time.get_ticks_msec() - t1]
	_lock.unlock()
	return [sh, pipe]


## A translated program from the cache, or null. The file ends with a mark of its content, so a damaged one is not used. Any thread.
static func kept(file: String) -> RDShaderSPIRV:
	file = Keep.source(file)
	var all := FileAccess.get_file_as_bytes(file) if FileAccess.file_exists(file) else PackedByteArray()
	if all.size() <= 32: return null
	var code := all.slice(0, all.size() - 32)
	if all.slice(all.size() - 32).get_string_from_ascii() != _mark(code): return null
	var spv := RDShaderSPIRV.new()
	spv.bytecode_compute = code
	return spv


static func keep(file: String, code: PackedByteArray) -> void:
	if code.is_empty(): return
	Keep.write(file, func(f: FileAccess) -> void:
		f.store_buffer(code)
		f.store_buffer(_mark(code).to_ascii_buffer()))


static func _mark(code: PackedByteArray) -> String:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_MD5)
	h.update(code)
	return h.finish().hex_encode()

## Adds the text of the wrong lines to a message of the translator.
static func _explain(msg: String, src: String) -> String:
	var lines := src.split("\n")
	var out := PackedStringArray()
	for l in msg.split("\n"):
		var m := RegEx.create_from_string("ERROR: \\d+:(\\d+)").search(l)
		if m and int(m.get_string(1)) <= lines.size(): out.append("%s   >> %s" % [l, lines[int(m.get_string(1)) - 1].strip_edges()])
	return "\n".join(out.slice(0, 6))


# --- drawing ---
static func _bake(name: StringName, s: Dictionary) -> void:
	var rd := RenderingServer.get_rendering_device()
	var px: Vector2i = s.px
	var levels := int(floor(log(maxi(px.x, px.y)) / log(2.0))) + 1
	var a := _texture(rd, px, levels)
	var b := _texture(rd, px, levels)
	var raw := _texture(rd, px, 1, RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT)
	if _dummies.is_empty():
		for i in 3: _dummies.append(_texture(rd, Vector2i(4, 4), 1))
	var fin: Array = _pipes[&"finish"]
	var views_a: Array[RID] = []
	var views_b: Array[RID] = []
	for i in levels:
		views_a.append(rd.texture_create_shared_from_slice(RDTextureView.new(), a, 0, i))
		views_b.append(rd.texture_create_shared_from_slice(RDTextureView.new(), b, 0, i))
	var l := rd.compute_list_begin()
	rd.compute_list_bind_compute_pipeline(l, _pipes[name][1])
	rd.compute_list_bind_uniform_set(l, _uniforms(rd, [raw, views_a[0]], _pipes[name][0]), 0)
	_push(rd, l, px, s, 0)
	rd.compute_list_dispatch(l, ceili(px.x / 8.0), ceili(px.y / 8.0), 1)
	rd.compute_list_add_barrier(l)
	rd.compute_list_bind_compute_pipeline(l, fin[1])
	rd.compute_list_bind_uniform_set(l, _uniforms(rd, [raw, _dummies[0], _dummies[1], _dummies[2], views_b[0]], fin[0]), 0)
	_push(rd, l, px, s, 1)
	rd.compute_list_dispatch(l, ceili(px.x / 8.0), ceili(px.y / 8.0), 1)
	var size := px
	for i in levels - 1:
		rd.compute_list_add_barrier(l)
		rd.compute_list_bind_uniform_set(l, _uniforms(rd, [raw, views_a[i], views_b[i], views_a[i + 1], views_b[i + 1]], fin[0]), 0)
		_push(rd, l, size, s, 2)
		size = (size / 2).max(Vector2i.ONE)
		rd.compute_list_dispatch(l, ceili(size.x / 8.0), ceili(size.y / 8.0), 1)
	rd.compute_list_end()
	rd.free_rid(raw)
	var encoder: Array = _pipes[&"bc7"]
	if not encoder.is_empty():
		a = _pack(rd, encoder, px, a, views_a)
		b = _pack(rd, encoder, px, b, views_b)
	(s.albedo as Texture2DRD).texture_rd_rid = a
	(s.relief as Texture2DRD).texture_rd_rid = b


## Both maps carry four independent channels. BC5 would drop roughness and occlusion.
## Encode the finished mips (including the variance correction) without a readback.
## Each uint4 texel is one BC7 block. Stack the mip levels in one temporary image.
static func _pack(rd: RenderingDevice, encoder: Array, px: Vector2i, source: RID, views: Array[RID]) -> RID:
	var sizes: Array[Vector2i] = []
	var height := 0
	var size := px
	for i in views.size():
		var blocks := (size + Vector2i(3, 3)) / 4
		sizes.append(blocks)
		height += blocks.y
		size = (size / 2).max(Vector2i.ONE)
	var dst := _texture(rd, px, views.size(), BC7)
	if not dst.is_valid(): return source
	var atlas := _texture(rd, Vector2i(sizes[0].x, height), 1, BLOCKS)
	if not atlas.is_valid():
		rd.free_rid(dst)
		return source
	var y := 0
	var l := rd.compute_list_begin()
	rd.compute_list_bind_compute_pipeline(l, encoder[1])
	for i in views.size():
		var blocks := sizes[i]
		var bindings := _uniforms(rd, [views[i], atlas], encoder[0])
		if not bindings.is_valid():
			rd.compute_list_end()
			rd.free_rid(atlas)
			rd.free_rid(dst)
			return source
		rd.compute_list_bind_uniform_set(l, bindings, 0)
		rd.compute_list_set_push_constant(l, PackedInt32Array([0, y, 0, 0]).to_byte_array(), 16)
		rd.compute_list_dispatch(l, ceili(blocks.x / 8.0), ceili(blocks.y / 8.0), 1)
		y += blocks.y
	rd.compute_list_end()
	y = 0
	for i in views.size():
		var blocks := sizes[i]
		if rd.texture_copy(atlas, dst, Vector3(0, y, 0), Vector3.ZERO, Vector3(blocks.x, blocks.y, 1), 0, i, 0, 0) != OK:
			rd.free_rid(atlas)
			rd.free_rid(dst)
			return source
		y += blocks.y
	rd.free_rid(atlas)
	rd.free_rid(source)
	return dst


static func _push(rd: RenderingDevice, l: int, size: Vector2i, s: Dictionary, step: int) -> void:
	var p := PackedByteArray()
	p.resize(32)
	p.encode_s32(0, size.x)
	p.encode_s32(4, size.y)
	p.encode_float(8, s.tile.x * 1000.0 / s.px.x)
	p.encode_float(12, s.tile.y * 1000.0 / s.px.y)
	p.encode_s32(16, step)
	p.encode_float(20, s.gain)
	p.encode_float(24, s.shade)
	rd.compute_list_set_push_constant(l, p, p.size())

static func _uniforms(rd: RenderingDevice, images: Array[RID], shader: RID) -> RID:
	var list: Array[RDUniform] = []
	for i in images.size():
		var u := RDUniform.new()
		u.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE
		u.binding = i
		u.add_id(images[i])
		list.append(u)
	return rd.uniform_set_create(list, shader, 0)

static func _texture(rd: RenderingDevice, px: Vector2i, levels: int, format := RenderingDevice.DATA_FORMAT_R8G8B8A8_UNORM) -> RID:
	var f := RDTextureFormat.new()
	f.width = px.x
	f.height = px.y
	f.mipmaps = levels
	f.format = format
	f.usage_bits = SCRATCH
	if format == BC7 or format == RenderingDevice.DATA_FORMAT_R8G8B8A8_UNORM:
		# Godot needs both views, even for a map that is only sampled as linear data.
		f.usage_bits = SAMPLED if format == BC7 else SCRATCH | RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT
		f.add_shareable_format(format)
		f.add_shareable_format(BC7_SRGB if format == BC7 else RenderingDevice.DATA_FORMAT_R8G8B8A8_SRGB)
	return rd.texture_create(f, RDTextureView.new())
