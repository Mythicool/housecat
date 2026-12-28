class_name Synth
extends RefCounted
## Works out sounds on the graphics card. It has a device of its own and must live in one thread (Sfx starts it), so it never holds up the picture.
##   var y := Synth.new(); if y.open(): ... y.render(score) -> [{pcm, loud, average}, ...] one per take

const DIR := "res://shaders/audio/"
const CACHE := "user://cache/sound/"

var dir := CACHE                 ## a test keeps its programs elsewhere, others read these
const USES := {"ring": [0, 1], "air": [0, 1], "throat": [0, 1], "weigh": [0, 1, 2], "tally": [0, 1, 2], "blend": [0, 1, 2], "press": [0, 1, 2, 3], "band": [0, 1, 2]}      ## buffers of each program

var rd: RenderingDevice
var log_text := ""
var failed := false
var _pipes := {}
var _bufs: Array[RID] = []       # scratch for one score or half beat
var _instruments: RID            # the trio reuses these samples across scores and beats
var _open: Score                 # non-null only between submit and sync
var _out: RID
var _info: RID
var _info_at := 0


## False when there is no graphics card to work with (a run without a window).
func open() -> bool:
	if rd != null: return true
	var t0 := Time.get_ticks_usec()
	rd = RenderingServer.create_local_rendering_device()
	if rd == null: return false
	failed = false
	DirAccess.make_dir_recursive_absolute(CACHE)
	note("device", t0)
	return true


func close() -> void:
	if rd == null: return
	if _open != null:
		rd.sync()
		_open = null
	_free_scratch()
	if _instruments.is_valid():
		rd.free_rid(_instruments)
		_instruments = RID()
	for p: Array in _pipes.values(): rd.free_rid(p[0])
	_pipes.clear()
	rd.free()
	rd = null


func note(what: String, since: int) -> void:
	log_text += "%s %.0f ms, " % [what, (Time.get_ticks_usec() - since) / 1000.0]


func render(s: Score) -> Array[Dictionary]:
	begin(s)
	return finish()


## Hands the work to the card and returns at once, so the next recipes can be written meanwhile.
func begin(s: Score) -> void:
	s.close()
	if s.takes.is_empty() or failed or rd == null: return
	if _open != null:
		push_error("Finish the previous sound score before starting another.")
		return
	var all := s.d
	var at := {}
	for part: Array in [["ring", s.rings], ["air", s.airs], ["throat", s.throats], ["pieces", s.pieces], ["layers", s.layers], ["refs", s.refs], ["takes", s.takes], ["whole", s.whole_takes], ["sums", s.take_sums], ["press", s.pressed]]:
		at[part[0]] = all.size()
		all.append_array(part[1])
	var layers := s.layers.size() / 3
	var takes := s.samples.size()
	for i in takes: all[at.takes + i * 6 + 3] += at.refs
	# in info: loudness of layers, loudness of takes, then the blocks of both
	_info_at = layers * 3
	var blocks := (layers + takes) * 3
	var data := _buffer(all.size() * 4, all.to_byte_array())
	var work := _buffer(maxi(s.used, 1) * 256)
	_info = _buffer((blocks + (s.blocks + s.take_blocks) * 2) * 4)
	_out = _buffer(maxi(s.out, 1) * 4)
	if failed:
		_free_scratch()
		return
	var b := [data, work, _info, _out]
	var l := rd.compute_list_begin()
	_run(l, "ring", b, [at.ring, s.rings.size() / 6, 0, 0], s.ring_tiles)
	_run(l, "air", b, [at.air, s.airs.size(), 0, 0], ceili(s.airs.size() / 32.0))
	_run(l, "throat", b, [at.throat, s.throats.size(), 0, 0], ceili(s.throats.size() / 32.0))
	rd.compute_list_add_barrier(l)
	_run(l, "weigh", b, [at.pieces, s.pieces.size() / 3, blocks, 0], ceili(s.blocks / 64.0))
	rd.compute_list_add_barrier(l)
	_run(l, "tally", b, [at.layers, layers, 0, blocks], ceili(layers / 32.0))
	rd.compute_list_add_barrier(l)
	_run(l, "blend", b, [at.takes, takes, 0, 0], s.blend_tiles)
	rd.compute_list_add_barrier(l)
	_run(l, "weigh", b, [at.whole, takes, blocks + s.blocks * 2, 0], ceili(s.take_blocks / 64.0))
	rd.compute_list_add_barrier(l)
	_run(l, "tally", b, [at.sums, takes, _info_at, blocks + s.blocks * 2], ceili(takes / 32.0))
	rd.compute_list_add_barrier(l)
	_run(l, "press", b, [at.press, takes, _info_at, 0], s.press_tiles)
	rd.compute_list_end()
	rd.submit()
	_open = s


## Waits for the card and gives the takes: pcm (16 bit, one channel), loud (dB, the loudest moment), average (dB), n (samples).
func finish() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if _open == null: return out
	var t0 := Time.get_ticks_usec()
	rd.sync()
	note("sync", t0)
	t0 = Time.get_ticks_usec()
	var s := _open
	_open = null
	if failed:
		_free_scratch()
		return out
	var pcm := rd.buffer_get_data(_out)
	var info := rd.buffer_get_data(_info).to_float32_array()
	note("read", t0)
	_free_scratch()
	var at := _info_at
	if pcm.size() < s.out * 4 or info.size() < at + s.samples.size() * 3:
		failed = true
		return out
	for i in s.samples.size():
		var gain := 0.9 / maxf(info[at + i * 3 + 2] * (1.0 + 0.4 * s.pressed[i * 10 + 8]), 1e-9)
		out.append({"pcm": pcm.slice(s.starts[i] * 4, s.starts[i] * 4 + s.samples[i] * 2), "n": s.samples[i], "loop": s.loops[i],
			"loud": linear_to_db(maxf(info[at + i * 3] * gain, 1e-6)), "average": linear_to_db(maxf(info[at + i * 3 + 1] * gain, 1e-6))})
	return out


## Only the sound thread owns the device. Every mix has synced before it can replace this bank.
func load_instruments(pcm: PackedByteArray) -> bool:
	if failed or rd == null or _open != null or pcm.is_empty(): return false
	var samples := rd.storage_buffer_create(pcm.size(), pcm)
	if not samples.is_valid(): return false
	if _instruments.is_valid(): rd.free_rid(_instruments)
	_instruments = samples
	return true


## Mixes notes of the trio, see band.gdshaderinc. notes: 8 numbers each.
func mix(notes: PackedFloat32Array, frames: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	if failed or notes.is_empty() or not _instruments.is_valid() or _open != null:
		out.resize(frames)
		return out
	var data := _buffer(notes.size() * 4, notes.to_byte_array())
	var work := _buffer(frames * 8)
	if not failed:
		var l := rd.compute_list_begin()
		_run(l, "band", [data, work, _instruments], [0, notes.size() / 8, frames, 0], ceili(frames / 64.0))
		rd.compute_list_end()
		rd.submit()
		rd.sync()
		if not failed: out = rd.buffer_get_data(work).to_vector2_array()
	_free_scratch()
	if out.size() != frames: out.resize(frames)
	return out


func _free_scratch() -> void:
	for r in _bufs: rd.free_rid(r)
	_bufs.clear()
	_info = RID()
	_out = RID()


func _run(l: int, name: String, buffers: Array, push: Array, groups: int) -> void:
	if groups == 0 or failed or not _pipe(name): return
	var list: Array[RDUniform] = []
	for i: int in USES[name]:
		var u := RDUniform.new()
		u.uniform_type = RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER
		u.binding = i
		u.add_id(buffers[i])
		list.append(u)
	var uniforms := rd.uniform_set_create(list, _pipes[name][0], 0)
	if not uniforms.is_valid():
		failed = true
		return
	rd.compute_list_bind_compute_pipeline(l, _pipes[name][1])
	rd.compute_list_bind_uniform_set(l, uniforms, 0)
	rd.compute_list_set_push_constant(l, PackedInt32Array(push).to_byte_array(), 16)
	rd.compute_list_dispatch(l, mini(groups, 32768), ceili(groups / 32768.0), 1)


func _buffer(bytes: int, data := PackedByteArray()) -> RID:
	if failed: return RID()
	var b := rd.storage_buffer_create(bytes, data)
	if b.is_valid(): _bufs.append(b)
	else: failed = true
	return b


# =====================================================================  programs

## All programs are translated before the first use, one after the other. The result is kept, so later starts are quick.
func warm(names := USES.keys()) -> void:
	for n: String in names: _pipe(n)


func _pipe(name: String) -> bool:
	if _pipes.has(name): return true
	if failed: return false
	var t0 := Time.get_ticks_usec()
	var src: String = (load(DIR + "head.gdshaderinc") as ShaderInclude).code + (load(DIR + name + ".gdshaderinc") as ShaderInclude).code
	var file := dir + "%s_%s.program" % [name, (src + Engine.get_version_info().string).md5_text().left(12)]
	var spv := TexBaker.kept(file)
	if spv == null:
		var s := RDShaderSource.new()
		s.source_compute = src
		spv = rd.shader_compile_spirv_from_source(s)
		if spv.compile_error_compute != "":
			push_error("SHADER ERROR in sound program %s: %s" % [name, _explain(spv.compile_error_compute, src)])
			failed = true
			return false
		TexBaker.keep(file, spv.bytecode_compute)
		Keep.only(file, name + "_")
	note("translate " + name, t0)
	t0 = Time.get_ticks_usec()
	var shader := rd.shader_create_from_spirv(spv)
	var pipeline := rd.compute_pipeline_create(shader) if shader.is_valid() else RID()
	if not pipeline.is_valid():
		if shader.is_valid(): rd.free_rid(shader)
		failed = true
		return false
	_pipes[name] = [shader, pipeline]
	note("pipeline " + name, t0)
	return true


static func _explain(msg: String, src: String) -> String:
	var lines := src.split("\n")
	var out := PackedStringArray()
	for l in msg.split("\n"):
		var m := RegEx.create_from_string("ERROR: \\d+:(\\d+)").search(l)
		if m and int(m.get_string(1)) <= lines.size(): out.append("%s   >> %s" % [l, lines[int(m.get_string(1)) - 1].strip_edges()])
	return "\n".join(out.slice(0, 6))
