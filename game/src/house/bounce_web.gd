class_name BounceWeb
extends Bounce
## The bounce light without compute shaders (browser). Light adds up, so the Windows game works out once what the house makes of each lamp alone, of the sun and the moon from 40 sides and of the three parts of the sky
## (WebBake.light, "answers" in the pack, one picture for each). Here these pictures are added up with the colours and strengths of this moment, in one small picture that all materials read. It is drawn again only when
## something has changed, so it costs nothing and never wavers. The furniture does not move in it, and doors stand as they stood.
## The round pictures of the rooms for mirror images are made here, with rays through the rough copy of the house (field, paint), one room in each frame after a change.

const LAYERS := 96               ## most answers at once, see gi_sum.gdshader
const WIDE := 82 * 3
const HIGH := 7 * 15

var ready := false
var _names := {}                 ## name -> number of the layer
var _full: Array = []            ## what the light was when the answer was worked out, Vector3
var _scale := PackedFloat32Array()         ## brightness of the brightest probe
var _sides: Array = []           ## [direction to the light, number of the layer]
var _green: Array = []           ## the middle block of every layer for the exposure, bytes
var _means: Array = []           ## for every layer the mean brightness (green) of every room
var _now := PackedVector4Array() ## the weights of this moment
var _sum: SubViewport
var _view: SubViewport
var _strips: SubViewport
var _sum_mat: ShaderMaterial
var _quads: Array = []           ## for each room [quad of the round picture, quad of the strip]
var _turn := -1                  ## which room is next, -1: all are done
var _again := false              ## something has changed while the rooms took their turns
var _lamps_now := []


func _init() -> void:
	RenderingServer.global_shader_parameter_set(&"gi_on", 0.0)
	var d: Variant = WebPack.get_var("light")
	var field: Variant = WebPack.get_var("field")
	if d == null or field == null: return
	_full = d.full
	_scale = d.scale
	_sides = d.sides
	var list: Array[Image] = []
	for i in d.names.size():
		_names[d.names[i]] = i
		var bytes: PackedByteArray = d.layers[i]
		var whole := Image.create_from_data(WIDE, HIGH, false, Image.FORMAT_RGBA8, bytes)
		list.append(whole)
		_green.append(whole.get_region(Rect2i(CELLS.x, 0, CELLS.x, HIGH)).get_data())
		_means.append(_room_means(_green[i], _scale[i]))
	var answers := Texture2DArray.new()
	answers.create_from_images(list)
	var far := _solid_picture(field.far, Image.FORMAT_R8)
	var paint := _solid_picture(field.paint, Image.FORMAT_RGB565)
	_sum = _stage(Vector2i(WIDE, HIGH))
	_view = _stage(Vector2i(512, 256))
	_strips = _stage(Vector2i(1024, 224))
	_sum_mat = _quad(_sum, Rect2(0, 0, WIDE, HIGH), "gi_sum").material
	_sum_mat.set_shader_parameter("answers", answers)
	for r in ROOMS:
		var a := _quad(_view, Rect2(r % 4 * 128, r / 4 * 128, 128, 128), "gi_view")
		var b := _quad(_strips, Rect2(r * 128, 0, 128, 224), "gi_strips")
		for q: ColorRect in [a, b]:
			q.material.set_shader_parameter("room", r)
			q.material.set_shader_parameter("gi_far", far)
			q.material.set_shader_parameter("gi_sum", _sum.get_texture())
			q.visible = false
		a.material.set_shader_parameter("paint_of", paint)
		b.material.set_shader_parameter("sharp", _view.get_texture())
		_quads.append([a, b])
	RenderingServer.global_shader_parameter_set(&"gi_far", far)
	RenderingServer.global_shader_parameter_set(&"gi_sum", _sum.get_texture())
	RenderingServer.global_shader_parameter_set(&"gi_strips", _strips.get_texture())
	RenderingServer.global_shader_parameter_set(&"gi_on", 1.0)
	ready = true


static func _solid_picture(data: PackedByteArray, format: Image.Format) -> ImageTexture3D:
	var slices: Array[Image] = []
	var one := data.size() / SIZE.z
	for z in SIZE.z: slices.append(Image.create_from_data(SIZE.x, SIZE.y, false, format, data.slice(z * one, (z + 1) * one)))
	var t := ImageTexture3D.new()
	t.create(format, SIZE.x, SIZE.y, SIZE.z, false, slices)
	return t


func _stage(size: Vector2i) -> SubViewport:
	var v := SubViewport.new()
	v.size = size
	v.disable_3d = true
	v.use_hdr_2d = true
	v.transparent_bg = true
	v.render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE
	v.render_target_update_mode = SubViewport.UPDATE_DISABLED
	World.light.add_child(v)
	return v


func _quad(v: SubViewport, at: Rect2, shader: String) -> ColorRect:
	var q := ColorRect.new()
	q.position = at.position
	q.size = at.size
	var m := ShaderMaterial.new()
	m.shader = load(DIR + shader + ".gdshader")
	q.material = m
	v.add_child(q)
	return q


func gather() -> void: pass
func hurry() -> void: pass
func cost() -> Vector2: return Vector2.ZERO


func close() -> void:
	paused = true
	RenderingServer.global_shader_parameter_set(&"gi_on", 0.0)
	for n: StringName in [&"gi_sum", &"gi_strips", &"gi_far"]: RenderingServer.global_shader_parameter_set(n, null)


# =====================================================================  every frame
## lamps: [place, light, reach, name]
func step(sun_to: Vector3, sun_light: Vector3, up: Vector3, side: Vector3, down: Vector3, lamps: Array) -> void:
	if paused or not ready: return
	_frame += 1
	var w := PackedVector4Array()
	for s: Array in [["up", up], ["side", side], ["down", down]]: _weigh(w, _names[s[0]], s[1])
	if sun_light.length_squared() > 1e-6:                # between the two nearest sides
		var best := [9.0, -1, 9.0, -1]
		for s: Array in _sides:
			var a := sun_to.angle_to(s[0])
			if a < best[0]: best = [a, s[1], best[0], best[1]]
			elif a < best[2]: best = [best[0], best[1], a, s[1]]
		var k: float = best[0] / maxf(best[0] + best[2], 1e-5)
		_weigh(w, best[1], sun_light * (1.0 - k))
		_weigh(w, best[3], sun_light * k)
	for l: Array in lamps: if l.size() > 3 and _names.has(String(l[3])): _weigh(w, _names[String(l[3])], l[1])
	if _changed(w):
		_now = w
		var padded := w.duplicate()
		padded.resize(LAYERS)
		_sum_mat.set_shader_parameter("weight", padded)
		_sum_mat.set_shader_parameter("count", w.size())
		_sum.render_target_update_mode = SubViewport.UPDATE_ONCE
		_lamps_now = [sun_to, sun_light, up, side, down, lamps.duplicate(true)]
		if _turn < 0:
			_turn = 0
			return
		_again = true
	if _turn < 0: return
	for r in ROOMS:
		_quads[r][0].visible = r == _turn
		_quads[r][1].visible = r == _turn - 1
	if _turn < ROOMS:
		_tell(_quads[_turn][0].material)
		_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	if _turn > 0: _strips.render_target_update_mode = SubViewport.UPDATE_ONCE
	_turn += 1
	if _turn > ROOMS:
		_turn = 0 if _again else -1
		_again = false


func _weigh(w: PackedVector4Array, layer: int, light: Vector3) -> void:
	var f: Vector3 = _full[layer]
	var s := _scale[layer]
	w.append(Vector4(light.x / f.x * s, light.y / f.y * s, light.z / f.z * s, layer))


## More than one part in a hundred.
func _changed(w: PackedVector4Array) -> bool:
	if w.size() != _now.size(): return true
	for i in w.size():
		if w[i].w != _now[i].w or absf(w[i].y - _now[i].y) + absf(w[i].x - _now[i].x) > 0.01 * (w[i].y + w[i].x) + 1e-5: return true
	return false


func _tell(m: ShaderMaterial) -> void:
	var l := _lamps_now
	for k: Array in [["sun_to", l[0]], ["sun_light", l[1]], ["sky_up", l[2]], ["sky_side", l[3]], ["sky_down", l[4]]]: m.set_shader_parameter(k[0], k[1])
	var at := PackedVector4Array()
	var light := PackedVector3Array()
	for i in 24:
		var e: Array = l[5][i] if i < l[5].size() else [Vector3.ZERO, Vector3.ZERO, 1.0]
		at.append(Vector4(e[0].x, e[0].y, e[0].z, e[2]))
		light.append(e[1])
	m.set_shader_parameter("lamp_at", at)
	m.set_shader_parameter("lamp_light", light)
	m.set_shader_parameter("lamps", mini(l[5].size(), 24))


# =====================================================================  for the exposure
## As in Bounce, but worked out here from the answers. Nothing has to come back from the graphics card, that would stop the browser for a whole picture.
func brightness(p: Vector3, ahead: Vector3) -> float:
	if not ready or _now.is_empty(): return 0.0
	var room := -1
	for i in ROOMS:
		if RECT[i].grow(0.08).has_point(Vector2(p.x, p.z)): room = i
	if room < 0 or p.y > TOP + 0.1: return -1.0
	var g := GRID[room]
	var r := RECT[room]
	var o := _byte(g.x + _step(p.x - r.position.x, r.size.x, g.y), _step(p.y, TOP, CELLS.y), _step(p.z - r.position.y, r.size.y, g.z))
	var sum := 0.0
	var m := 0.0
	var d := Vector3.ZERO
	for w in _now:
		var i := int(w.w)
		sum += _means[i][room] * w.y / _scale[i]
		var b: PackedByteArray = _green[i]
		var v := pow(b[o] / 255.0, 4.0) * w.y
		m += v
		d += Vector3(b[o + 1] - 127, b[o + 2] - 127, b[o + 3] - 127) * (v / 127.5)
	m = maxf(m, 1e-6)
	return sqrt(maxf(sum, 1e-6) * maxf(m + d.dot(ahead), m * 0.1))


static func _byte(x: int, y: int, z: int) -> int: return ((y * CELLS.z + z) * CELLS.x + x) * 4


static func _room_means(green: PackedByteArray, scale: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for room in ROOMS:
		var g := GRID[room]
		var sum := 0.0
		var n := 0
		for z in range(0, g.z, 2):
			for x in range((z / 2) % 2, g.y, 2):
				sum += pow(green[_byte(g.x + x, 1 + (x + z) % 5, z)] / 255.0, 4.0) * scale
				n += 1
		out.append(sum / n)
	return out
