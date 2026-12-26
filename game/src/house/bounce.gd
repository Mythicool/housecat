class_name Bounce
extends RefCounted
## Bounce light, worked out by the graphics card in every frame. About 6000 light probes stand in the rooms. Each one sends rays through a rough copy of the house, 8 in every frame,
## (all boxes with the metadata `gi`), sees what the sun, the sky and the lamps light up there, and remembers it. The materials read the probes (shaders/house/gi.gdshaderinc).
## Compared on 2026-12-22 at 1080p: VoxelGI 1.8 ms, dark lines in corners, no light from the sky. SDFGI 0.9 ms, good contrast, but it needs every detailed mesh, lags and jumps
## when the camera runs. This one: 0.35 ms by day, 0.55 ms with all lamps, at any size of the picture (measured with t_cost), no leaks because every room has its own grid, all lamps, the sky and endless bounces.

const VOXEL := 0.05
const SIZE := Vector3i(288, 64, 272)            ## of the distance field
const CELLS := Vector3i(82, 7, 15)              ## of the probe texture
const DIR := "res://shaders/house/"
const THIN := 0.075                             ## thinner boxes would fall through the 5 cm grid
const VIEW := 256                               ## pixels of the round room pictures, and how far every blur level spreads (tangent of the angle)
const BLUR: Array[float] = [0.0, 0.10, 0.20, 0.38, 0.65, 1.0]
const ROOMS := 8
## Free space of the rooms (x, z, width, depth) and their part of the probe texture: first column, number along x, number along z. The same numbers stand in gi_core.gdshaderinc.
const RECT: Array[Rect2] = [Rect2(-6.60, -5.00, 4.94, 3.94), Rect2(-1.54, -5.00, 1.88, 2.54), Rect2(0.46, -5.00, 2.38, 2.54), Rect2(2.96, -5.00, 3.64, 3.94),
	Rect2(-1.54, -2.34, 4.38, 1.28), Rect2(0.46, -1.06, 1.88, 6.06), Rect2(-6.60, -0.94, 6.94, 5.94), Rect2(2.46, -0.94, 4.14, 5.94)]
const GRID: Array[Vector3i] = [Vector3i(0, 12, 10), Vector3i(12, 6, 7), Vector3i(18, 7, 7), Vector3i(25, 10, 10), Vector3i(35, 12, 4), Vector3i(47, 6, 15), Vector3i(53, 18, 15), Vector3i(71, 11, 15)]
const EDGE := 0.07
const TOP := 2.6

var boxes := 0
var paused := false                             ## for measuring
var _rd: RenderingDevice
var _pipes := []                                ## [shader, pipeline] for filling the field and for the probes
var _tex := {}                                  ## name -> RID
var _shown := {}                                ## name -> Texture3DRD
var _box_buf: RID
var _now_buf: RID
var _clouds: WinterClouds
var _beam := 0.0
var _sets := []
var _frame := 0
var _age := 0                                   ## frames since the light changed suddenly (a lamp was switched, the clock jumped)
var _nodes: Array = []                          ## [node, last transform]
var _look := 0
var _room_means: Dictionary[int, float] = {}     ## shared by the camera and movers until the next readback
var _seen: PackedByteArray:                     ## the green probes in normal memory, a few frames old
	set(data):
		_seen = data
		_room_means.clear()
var _asked := false


func _init(clouds: WinterClouds = null) -> void:
	_clouds = clouds
	_rd = RenderingServer.get_rendering_device()
	if _rd == null: return                       # a test without a window: nobody sees the light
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
	_now_buf = _rd.storage_buffer_create(9 * 16 + 24 * 32)


static func _translate(mode: int) -> Array:
	var rd := RenderingServer.get_rendering_device()
	var core: String = (load(DIR + "gi_core.gdshaderinc") as ShaderInclude).code
	var deck: String = (load(DIR + "clouds.gdshaderinc") as ShaderInclude).code
	var src: String = "#version 450\n#define MODE %d\n" % mode + (load(DIR + "bounce.gdshaderinc") as ShaderInclude).code.replace("//CORE", core).replace("//CLOUDS", deck)
	return TexBaker.translate_text("bounce%d" % mode, src)


# =====================================================================  the rough copy of the house
## Reads all boxes again and fills the whole field. Call it when furniture was added or removed (World.light.refresh()).
func gather() -> void:
	if _rd == null: return
	_nodes.clear()
	for n: Node3D in World.get_tree().get_nodes_in_group("gi"): _nodes.append([n, n.global_transform])
	boxes = _nodes.size()
	_upload()
	_fill(Vector3i.ZERO, SIZE)
	_age = 0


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
		var d := PackedFloat32Array()            # only this box goes to the card. All of them take 20 ms, in every picture in which a door moves
		_box(d, e[0])
		_rd.buffer_update(_box_buf, _look * d.size() * 4, d.size() * 4, d.to_byte_array())
	if moved.size == Vector3.ZERO: return
	_age = mini(_age, 70)
	var o := Vector3(-7.2, -0.2, -5.6)
	var from := Vector3i(((moved.position - o) / VOXEL).floor()).clamp(Vector3i.ZERO, SIZE)
	var to := Vector3i(((moved.end - o) / VOXEL).ceil()).clamp(Vector3i.ZERO, SIZE)
	_fill(from, to)


# =====================================================================  every frame
## sun, sky: linear light. lamps: Array of [place, light (linear colour * energy), reach]
func step(sun_to: Vector3, sun_light: Vector3, up: Vector3, side: Vector3, down: Vector3, lamps: Array) -> void:
	if _nodes.is_empty() or paused or _rd == null: return
	_watch()
	if _sets.is_empty(): _make_sets()
	var d := PackedFloat32Array()
	var n := mini(lamps.size(), 24)
	d.append_array([sun_to.x, sun_to.y, sun_to.z, float(n), sun_light.x, sun_light.y, sun_light.z, 1.0 if sun_light.length_squared() > 1e-6 else 0.0])
	for c: Vector3 in [up, side, down]: d.append_array([c.x, c.y, c.z, 0.0])
	d.append_array(_clouds.parameters)
	for i in n:
		var l: Array = lamps[i]
		d.append_array([l[0].x, l[0].y, l[0].z, l[2], l[1].x, l[1].y, l[1].z, 0.0])
	var bytes := d.to_byte_array()
	_rd.buffer_update(_now_buf, 0, bytes.size(), bytes)
	_frame += 1
	_rd.capture_timestamp("bounce")
	# after a jump the average starts anew: the first pictures count a lot, later ones less and less, until the light is calm
	var blend := clampf(3.0 / (_age + 5.0), 0.007, 0.5)
	# A settled probe takes about 100 frames to lose half of its old light.
	# Shorten that memory while a cloud passes without tracing extra rays.
	var beam := sun_light.length()
	var change := absf(beam - _beam) / maxf(maxf(beam, _beam), 0.12)
	blend = maxf(blend, 0.026 * smoothstep(0.02, 0.12, change))
	_beam = lerpf(_beam, beam, blend)
	var rays := 24 if _age < 45 else 8
	_age += 1
	var l := _rd.compute_list_begin()
	_rd.compute_list_bind_compute_pipeline(l, _pipes[1][1])
	_rd.compute_list_bind_uniform_set(l, _sets[1], 0)
	_push(l, Vector3i.ZERO, CELLS, rays, blend)
	# Each workgroup covers one vertical column, eight ray lanes at each height.
	_rd.compute_list_dispatch(l, CELLS.x, 1, CELLS.z)
	_rd.compute_list_end()
	_rd.capture_timestamp("bounce pictures")
	if _age < 45:
		_room_picture(_frame % ROOMS, 1.0)
		_room_picture((_frame + 4) % ROOMS, 1.0)
	elif _frame % 2 == 0: _room_picture((_frame / 2) % ROOMS, 0.5)
	for c: String in ["r", "g", "b"]: _rd.texture_copy(_tex["new_" + c], _tex[c], Vector3.ZERO, Vector3.ZERO, Vector3(CELLS), 0, 0, 0, 0)
	_rd.capture_timestamp("bounce done")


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


## Milliseconds on the graphics card for the last finished frame: probes, room pictures. The engine does not count this in the time of the picture.
func cost() -> Vector2:
	var t := [0, 0]
	for i in _rd.get_captured_timestamps_count():
		var n := _rd.get_captured_timestamp_name(i)
		if n == "bounce": t[0] = _rd.get_captured_timestamp_gpu_time(i)
		elif n == "bounce pictures": t[1] = _rd.get_captured_timestamp_gpu_time(i)
		elif n == "bounce done": return Vector2(t[1] - t[0], _rd.get_captured_timestamp_gpu_time(i) - t[1]) / 1e6
	return Vector2.ZERO


## Call it when the light changes suddenly: the probes then learn quickly for a moment.
func hurry() -> void:
	_age = 0


## Gives everything back when the game ends. The card may still owe an answer to brightness(). It would call this script after the scripts are gone, which crashes, so fetch it now.
func close() -> void:
	paused = true
	if _asked: _rd.texture_get_data(_tex.g, 0)
	RenderingServer.global_shader_parameter_set(&"gi_on", 0.0)
	for n: String in _shown: _shown[n].texture_rd_rid = RID()
	for k: String in _tex:
		if k.begins_with("view_") and _tex[k].is_valid(): _rd.free_rid(_tex[k])
	for k: String in _tex:
		if not k.begins_with("view_") and _tex[k].is_valid(): _rd.free_rid(_tex[k])
	for b: RID in [_box_buf, _now_buf]: if b.is_valid(): _rd.free_rid(b)
	for p: Array in _pipes: for r: RID in [p[1], p[0]]: if r.is_valid(): _rd.free_rid(r)
	_tex.clear()


# =====================================================================  for the exposure
## How bright it is for an eye at p that looks along ahead: the whole room and what lies in front of it. 0: not known yet, -1: p is outside.
func brightness(p: Vector3, ahead: Vector3) -> float:
	if _rd == null: return 0.0
	if not _asked and _frame % 4 == 0:
		var e := _rd.texture_get_data_async(_tex.g, 0, func(d: PackedByteArray) -> void:
			_seen = d
			_asked = false)
		_asked = e == OK
		if e != OK: push_warning("Bounce: the card did not take the question, error %d" % e)
	return _sample_brightness(p, ahead)


func _sample_brightness(p: Vector3, ahead: Vector3) -> float:
	if _seen.is_empty(): return 0.0
	var room := -1
	for i in ROOMS:
		if RECT[i].grow(0.08).has_point(Vector2(p.x, p.z)): room = i
	if room < 0 or p.y > TOP + 0.1: return -1.0
	var g := GRID[room]
	if not _room_means.has(room):
		var sum := 0.0
		var n := 0
		for z in range(0, g.z, 2):
			for x in range((z / 2) % 2, g.y, 2):
				sum += _seen.decode_half(_place(g.x + x, 1 + (x + z) % 5, z))
				n += 1
		_room_means[room] = sum / n
	var r := RECT[room]
	var o := _place(g.x + _step(p.x - r.position.x, r.size.x, g.y), _step(p.y, TOP, CELLS.y), _step(p.z - r.position.y, r.size.y, g.z))
	var m := maxf(_seen.decode_half(o), 1e-6)
	var d := Vector3(_seen.decode_half(o + 2), _seen.decode_half(o + 4), _seen.decode_half(o + 6))
	return sqrt(maxf(_room_means[room], 1e-6) * maxf(m + d.dot(ahead), m * 0.1))


static func _place(x: int, y: int, z: int) -> int:
	return ((z * CELLS.y + y) * CELLS.x + x) * 8

static func _step(at: float, size: float, count: int) -> int:
	return clampi(roundi((at - EDGE) / (size - EDGE * 2.0) * (count - 1)), 0, count - 1)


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
	# Borrow the visible sky's texture. WinterClouds owns it, so close() frees only the sampler.
	var cloud := _sampled(10, _sampler(true, true), RenderingServer.texture_get_rd_texture(_clouds.texture.get_rid()))
	look.append(cloud)
	var rooms := []
	for r in ROOMS:
		var levels := []
		for i in BLUR.size():
			var list: Array[RDUniform] = []
			list.append_array(look.slice(0, 7))
			list.append(_sampled(7, smooth, _slice(r, maxi(i - 1, 0)) if i > 0 else _dummy()))
			list.append(_image(8, _slice(r, i)))
			if i == 0: list.append(cloud)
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

func _sampler(linear: bool, wrap := false) -> RID:
	var key := "cloud" if wrap else ("smooth" if linear else "hard")
	if _tex.has(key): return _tex[key]
	var s := RDSamplerState.new()
	s.min_filter = RenderingDevice.SAMPLER_FILTER_LINEAR if linear else RenderingDevice.SAMPLER_FILTER_NEAREST
	s.mag_filter = s.min_filter
	if wrap:
		s.repeat_u = RenderingDevice.SAMPLER_REPEAT_MODE_REPEAT
		s.repeat_v = RenderingDevice.SAMPLER_REPEAT_MODE_REPEAT
		s.mip_filter = s.min_filter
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
