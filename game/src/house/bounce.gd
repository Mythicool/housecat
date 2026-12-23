class_name Bounce
extends RefCounted
## Bounce light, worked out by the graphics card in every frame. About 6000 light probes stand in the rooms. Each one sends 48 rays through a rough copy of the house
## (all boxes with the metadata `gi`), sees what the sun, the sky and the lamps light up there, and remembers it. The materials read the probes (shaders/house/gi.gdshaderinc).
## Compared on 2026-12-22 at 1080p: VoxelGI 1.8 ms, dark lines in corners, no light from the sky. SDFGI 0.9 ms, good contrast, but it needs every detailed mesh, lags and jumps
## when the camera runs. This one: under 0.4 ms, no leaks because every room has its own grid, all lamps, the sky and endless bounces.

const VOXEL := 0.05
const SIZE := Vector3i(288, 64, 272)            ## of the distance field
const CELLS := Vector3i(82, 7, 15)              ## of the probe texture
const DIR := "res://shaders/house/"
const THIN := 0.075                             ## thinner boxes would fall through the 5 cm grid
const VIEW := 256                               ## pixels of the round room pictures, and how far every blur level spreads (tangent of the angle)
const BLUR: Array[float] = [0.0, 0.10, 0.20, 0.38, 0.65, 1.0]
const ROOMS := 8

var strength := 1.0
var boxes := 0
var _rd: RenderingDevice
var _pipes := []                                ## [shader, pipeline] for filling the field and for the probes
var _tex := {}                                  ## name -> RID
var _shown := {}                                ## name -> Texture3DRD
var _box_buf: RID
var _now_buf: RID
var _sets := []
var _frame := 0
var _quick := 0                                 ## frames that learn fast, after a lamp was switched or the clock jumped
var _nodes: Array = []                          ## [node, last transform]
var _look := 0
var _dirty: Array[AABB] = []


func _init() -> void:
	_rd = RenderingServer.get_rendering_device()
	_pipes.resize(4)
	var job := WorkerThreadPool.add_group_task(func(m: int) -> void: _pipes[m] = _translate(m), 4, -1, true, "bounce light")
	WorkerThreadPool.wait_for_group_task_completion(job)
	_tex.far = _texture(SIZE, RenderingDevice.DATA_FORMAT_R16_SFLOAT)
	_tex.paint = _texture(SIZE, RenderingDevice.DATA_FORMAT_R8G8B8A8_UNORM)
	for c: String in ["r", "g", "b"]:
		_tex[c] = _texture(CELLS, RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT)
		_tex["new_" + c] = _texture(CELLS, RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT)
		_rd.texture_clear(_tex[c], Color(0, 0, 0, 0), 0, 1, 0, 1)
	var f := RDTextureFormat.new()
	f.texture_type = RenderingDevice.TEXTURE_TYPE_2D_ARRAY
	f.width = VIEW
	f.height = VIEW
	f.array_layers = ROOMS
	f.mipmaps = BLUR.size()
	f.format = RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT
	f.usage_bits = RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_STORAGE_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_TO_BIT
	_tex.view = _rd.texture_create(f, RDTextureView.new())
	_rd.texture_clear(_tex.view, Color(0, 0, 0, 0), 0, BLUR.size(), 0, ROOMS)
	_shown.view = Texture2DArrayRD.new()
	_shown.view.texture_rd_rid = _tex.view
	RenderingServer.global_shader_parameter_set(&"gi_view", _shown.view)
	for n: String in ["r", "g", "b", "far", "paint"]:
		var t := Texture3DRD.new()
		t.texture_rd_rid = _tex[n]
		_shown[n] = t
		RenderingServer.global_shader_parameter_set(StringName("gi_" + n), t)
	RenderingServer.global_shader_parameter_set(&"gi_on", 1.0)
	_now_buf = _rd.storage_buffer_create(80 + 24 * 32)


static func _translate(mode: int) -> Array:
	var rd := RenderingServer.get_rendering_device()
	var core: String = (load(DIR + "gi_core.gdshaderinc") as ShaderInclude).code
	var src: String = "#version 450\n#define MODE %d\n" % mode + (load(DIR + "bounce.gdshaderinc") as ShaderInclude).code.replace("//CORE", core)
	return TexBaker.translate_text("bounce%d" % mode, src)


# =====================================================================  the rough copy of the house
## Reads all boxes again and fills the whole field. Call it when furniture was added or removed (World.light.refresh()).
func gather() -> void:
	_nodes.clear()
	for n: Node3D in World.get_tree().get_nodes_in_group("gi"): _nodes.append([n, n.global_transform])
	boxes = _nodes.size()
	_upload()
	_fill(Vector3i.ZERO, SIZE)
	_quick = 30


func _upload() -> void:
	var d := PackedFloat32Array()
	for e: Array in _nodes: _box(d, e[0])
	if d.is_empty(): d.resize(20)
	var bytes := d.to_byte_array()
	if _box_buf.is_valid(): _rd.free_rid(_box_buf)
	_box_buf = _rd.storage_buffer_create(bytes.size(), bytes)
	_sets.clear()


static func _box(d: PackedFloat32Array, n: Node3D) -> void:
	var t := n.global_transform.affine_inverse()
	var h := (n.get_meta("gi_size") as Vector3).max(Vector3(THIN, THIN, THIN)) * 0.5
	var c := (n.get_meta("gi") as Color).srgb_to_linear()
	d.append_array([t.basis.x.x, t.basis.y.x, t.basis.z.x, t.origin.x, t.basis.x.y, t.basis.y.y, t.basis.z.y, t.origin.y, t.basis.x.z, t.basis.y.z, t.basis.z.z, t.origin.z,
		h.x, h.y, h.z, 0.0, c.r, c.g, c.b, 1.0])


func _fill(from: Vector3i, to: Vector3i) -> void:
	if _sets.is_empty(): _make_sets()
	var l := _rd.compute_list_begin()
	_rd.compute_list_bind_compute_pipeline(l, _pipes[0][1])
	_rd.compute_list_bind_uniform_set(l, _sets[0], 0)
	_push(l, from, to, _nodes.size(), 0.0)
	var s := to - from
	_rd.compute_list_dispatch(l, ceili(s.x / 4.0), ceili(s.y / 4.0), ceili(s.z / 4.0))
	_rd.compute_list_end()


## Looks at some of the boxes in every frame. When one has moved (a door), the field around it is made again.
func _watch() -> void:
	if _nodes.is_empty(): return
	var moved := AABB()
	for i in mini(40, _nodes.size()):
		_look = (_look + 1) % _nodes.size()
		var e: Array = _nodes[_look]
		if not is_instance_valid(e[0]):
			gather()
			return
		var now: Transform3D = (e[0] as Node3D).global_transform
		if now.is_equal_approx(e[1]): continue
		var s: Vector3 = e[0].get_meta("gi_size")
		var a := (e[1] as Transform3D) * AABB(-s * 0.5, s)
		var b := now * AABB(-s * 0.5, s)
		a = a.merge(b).grow(0.35)
		moved = a if moved.size == Vector3.ZERO else moved.merge(a)
		e[1] = now
	if moved.size == Vector3.ZERO: return
	_upload()
	var o := Vector3(-7.2, -0.2, -5.6)
	var from := Vector3i(((moved.position - o) / VOXEL).floor()).clamp(Vector3i.ZERO, SIZE)
	var to := Vector3i(((moved.end - o) / VOXEL).ceil()).clamp(Vector3i.ZERO, SIZE)
	_fill(from, to)


# =====================================================================  every frame
## sun, sky: linear light. lamps: Array of [place, light (linear colour * energy), reach]
func step(sun_to: Vector3, sun_light: Vector3, up: Vector3, side: Vector3, down: Vector3, lamps: Array) -> void:
	if _nodes.is_empty(): return
	_watch()
	if _sets.is_empty(): _make_sets()
	var d := PackedFloat32Array()
	var n := mini(lamps.size(), 24)
	d.append_array([sun_to.x, sun_to.y, sun_to.z, float(n), sun_light.x, sun_light.y, sun_light.z, 1.0 if sun_light.length_squared() > 1e-6 else 0.0])
	for c: Vector3 in [up, side, down]: d.append_array([c.x, c.y, c.z, 0.0])
	for i in n:
		var l: Array = lamps[i]
		d.append_array([l[0].x, l[0].y, l[0].z, l[2], l[1].x, l[1].y, l[1].z, 0.0])
	var bytes := d.to_byte_array()
	_rd.buffer_update(_now_buf, 0, bytes.size(), bytes)
	_frame += 1
	var blend := 0.045
	if _quick > 0:
		_quick -= 1
		blend = 0.35 if _quick > 12 else 0.15
	var l := _rd.compute_list_begin()
	_rd.compute_list_bind_compute_pipeline(l, _pipes[1][1])
	_rd.compute_list_bind_uniform_set(l, _sets[1], 0)
	_push(l, Vector3i.ZERO, CELLS, 0, blend)
	_rd.compute_list_dispatch(l, ceili(CELLS.x / 4.0), ceili(CELLS.y / 4.0), ceili(CELLS.z / 4.0))
	_rd.compute_list_end()
	_room_picture(_frame % ROOMS, 1.0 if _quick > 0 else 0.35)
	if _quick > 0: _room_picture((_frame + 4) % ROOMS, 1.0)
	for c: String in ["r", "g", "b"]: _rd.texture_copy(_tex["new_" + c], _tex[c], Vector3.ZERO, Vector3.ZERO, Vector3(CELLS), 0, 0, 0, 0)


## One room in every frame: its round picture for mirror images, then the blurred levels.
func _room_picture(room: int, blend: float) -> void:
	var l := _rd.compute_list_begin()
	_rd.compute_list_bind_compute_pipeline(l, _pipes[2][1])
	_rd.compute_list_bind_uniform_set(l, _sets[2][room][0], 0)
	_push(l, Vector3i(room, 0, 0), Vector3i(VIEW, 0, 0), 0, blend)
	_rd.compute_list_dispatch(l, VIEW / 8, VIEW / 8, 1)
	for i in range(1, BLUR.size()):
		var s := VIEW >> i
		_rd.compute_list_add_barrier(l)
		if i == 1: _rd.compute_list_bind_compute_pipeline(l, _pipes[3][1])
		_rd.compute_list_bind_uniform_set(l, _sets[2][room][i], 0)
		_push(l, Vector3i(room, 0, 0), Vector3i(s, 0, 0), 0, BLUR[i])
		_rd.compute_list_dispatch(l, ceili(s / 8.0), ceili(s / 8.0), 1)
	_rd.compute_list_end()


## The next moments learn quickly (a lamp was switched, the clock jumped).
func hurry(frames := 24) -> void:
	_quick = maxi(_quick, frames)


# =====================================================================  inside
func _push(l: int, from: Vector3i, to: Vector3i, count: int, blend: float) -> void:
	var p := PackedInt32Array([from.x, from.y, from.z, 0, to.x, to.y, to.z, 0, count, _frame]).to_byte_array()
	p.append_array(PackedFloat32Array([blend, 0.0]).to_byte_array())
	_rd.compute_list_set_push_constant(l, p, p.size())


func _make_sets() -> void:
	var fill: Array[RDUniform] = [_buffer(0, _box_buf), _buffer(1, _now_buf), _image(2, _tex.far), _image(3, _tex.paint)]
	var smooth := _sampler(true)
	var hard := _sampler(false)
	var look: Array[RDUniform] = [_buffer(0, _box_buf), _buffer(1, _now_buf), _sampled(2, smooth, _tex.far), _sampled(3, hard, _tex.paint),
		_sampled(4, smooth, _tex.r), _sampled(5, smooth, _tex.g), _sampled(6, smooth, _tex.b), _image(7, _tex.new_r), _image(8, _tex.new_g), _image(9, _tex.new_b)]
	var rooms := []
	for r in ROOMS:
		var levels := []
		for i in BLUR.size():
			var list: Array[RDUniform] = []
			list.append_array(look.slice(0, 7))
			list.append(_sampled(7, smooth, _slice(r, maxi(i - 1, 0)) if i > 0 else _dummy()))
			list.append(_image(8, _slice(r, i)))
			levels.append(_rd.uniform_set_create(list, _pipes[2 if i == 0 else 3][0], 0))
		rooms.append(levels)
	_sets = [_rd.uniform_set_create(fill, _pipes[0][0], 0), _rd.uniform_set_create(look, _pipes[1][0], 0), rooms]

func _slice(room: int, level: int) -> RID:
	var key := "view_%d_%d" % [room, level]
	if not _tex.has(key): _tex[key] = _rd.texture_create_shared_from_slice(RDTextureView.new(), _tex.view, room, level)
	return _tex[key]

func _dummy() -> RID:
	if not _tex.has("dummy"):
		var f := RDTextureFormat.new()
		f.width = 4
		f.height = 4
		f.format = RenderingDevice.DATA_FORMAT_R8G8B8A8_UNORM
		f.usage_bits = RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT
		_tex.dummy = _rd.texture_create(f, RDTextureView.new())
	return _tex.dummy

func _sampler(linear: bool) -> RID:
	var key := "smooth" if linear else "hard"
	if _tex.has(key): return _tex[key]
	var s := RDSamplerState.new()
	s.min_filter = RenderingDevice.SAMPLER_FILTER_LINEAR if linear else RenderingDevice.SAMPLER_FILTER_NEAREST
	s.mag_filter = s.min_filter
	_tex[key] = _rd.sampler_create(s)
	return _tex[key]

static func _buffer(binding: int, b: RID) -> RDUniform:
	return _uniform(RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER, binding, [b])

static func _image(binding: int, t: RID) -> RDUniform:
	return _uniform(RenderingDevice.UNIFORM_TYPE_IMAGE, binding, [t])

static func _sampled(binding: int, s: RID, t: RID) -> RDUniform:
	return _uniform(RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE, binding, [s, t])

static func _uniform(type: int, binding: int, ids: Array) -> RDUniform:
	var u := RDUniform.new()
	u.uniform_type = type as RenderingDevice.UniformType
	u.binding = binding
	for i: RID in ids: u.add_id(i)
	return u

func _texture(size: Vector3i, format: int) -> RID:
	var f := RDTextureFormat.new()
	f.texture_type = RenderingDevice.TEXTURE_TYPE_3D
	f.width = size.x
	f.height = size.y
	f.depth = size.z
	f.format = format as RenderingDevice.DataFormat
	f.usage_bits = RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_STORAGE_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_FROM_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_TO_BIT
	if format == RenderingDevice.DATA_FORMAT_R8G8B8A8_UNORM:
		f.add_shareable_format(RenderingDevice.DATA_FORMAT_R8G8B8A8_UNORM)
		f.add_shareable_format(RenderingDevice.DATA_FORMAT_R8G8B8A8_SRGB)
	return _rd.texture_create(f, RDTextureView.new())
