class_name WebBake
extends RefCounted
## Writes the pack for the browser (see WebPack): the Windows game with `-- --auto=bake --bake_web` (auto: the window stays outside the screens). It starts as always, then takes what the graphics card has made, makes it smaller and ends the program.
##   --bake_web=light,tex      only some parts: tex mesh prints shards light
##   --pack=<folder>           somewhere else than build/web_pack/

const LAYERS := 16               ## of the coat, instead of 32
const PIXELS := {&"oak_floor": 2048, &"floor_wear": 512, &"plaster": 1024, &"checker_tile": 1024, &"stone_counter": 1024, &"subway_tile": 1024, &"smudge": 512}
const PIXELS_MOST := 512
const PICTURES := 220            ## how long each light is watched until it is calm

static var on: bool:             ## not worked out once: some scripts are read before the words of the command line
	get: return World.args.has("bake_web")
static var used := {}            ## title -> file in user://cache, filled by SdfMesher.held

static var _kits := {}           ## name -> [[two times four sums, size, points of a finished Kit, squeezed], ...]
static var _dir := ""


static func keep_kit(name: String, sums: Array[Vector4], what: Dictionary) -> void:
	var b := var_to_bytes(slim(what, 1.0 / 16384.0))
	if not _kits.has(name): _kits[name] = []
	for k: Array in _kits[name]: if k[0] == sums[0] and k[1] == sums[1]: return
	_kits[name].append([sums[0], sums[1], b.size(), b.compress(FileAccess.COMPRESSION_ZSTD)])


static func run() -> void:
	_dir = World.arg("pack", ProjectSettings.globalize_path("res://").path_join("../build/web_pack")).simplify_path().trim_suffix("/") + "/"
	DirAccess.make_dir_recursive_absolute(_dir)
	var parts := World.arg("bake_web").split(",")
	for p: String in ["tex", "mesh", "prints", "shards", "light"]:
		if parts[0] != "1" and not parts.has(p): continue
		var t0 := Time.get_ticks_msec()
		match p:
			"tex": _tex()
			"mesh": _mesh()
			"prints": _prints()
			"shards": await _shards()
			"light": await _light()
		print("bake  %s  %.1f s, pack %.1f MB" % [p, (Time.get_ticks_msec() - t0) / 1000.0, _size() / 1048576.0])
	var f := FileAccess.open(_dir + "pack.txt", FileAccess.WRITE)
	f.store_line("made %s" % Time.get_datetime_string_from_system())
	f.close()
	print("bake  done")
	World.get_tree().quit()


static func _put(name: String, v: Variant) -> void:
	var b := var_to_bytes(v)
	var f := FileAccess.open(_dir + name + ".var", FileAccess.WRITE)
	f.store_64(b.size())                       # squeezed as a whole: FileAccess.open_compressed does it in pieces of 4 KB, that is half as good
	f.store_buffer(b.compress(FileAccess.COMPRESSION_ZSTD))
	f.close()


## Numbers get only as many digits as somebody can see, in steps of a power of two: such numbers end with zeros, and zeros need no room. fine: step for places in metres.
static func slim(v: Variant, fine: float) -> Variant:
	match typeof(v):
		TYPE_DICTIONARY:
			if v.has("surface"): return _slim_surface(v, fine)
			for k: Variant in v: v[k] = slim(v[k], fine)
		TYPE_ARRAY: for i in v.size(): v[i] = slim(v[i], fine)
		TYPE_PACKED_VECTOR3_ARRAY:
			var unit := true                       # directions: seven bits are enough
			for i in range(0, v.size(), 1 + v.size() / 24): unit = unit and absf((v[i] as Vector3).length() - 1.0) < 0.002
			var whole: bool = v.size() > 0 and (v[0] as Vector3) == (v[0] as Vector3).round() and (v[-1] as Vector3) == (v[-1] as Vector3).round() and (v[v.size() / 2] as Vector3) == (v[v.size() / 2] as Vector3).round()
			if whole: return v                     # numbers of points
			var by := Vector3.ONE * (1.0 / 128.0 if unit else fine)
			for i in v.size(): v[i] = (v[i] as Vector3).snapped(by)
		TYPE_PACKED_VECTOR4_ARRAY: for i in v.size(): v[i] = (v[i] as Vector4).snapped(Vector4.ONE / 128.0)
		TYPE_PACKED_VECTOR2_ARRAY: for i in v.size(): v[i] = (v[i] as Vector2).snapped(Vector2.ONE / 4096.0)
		TYPE_PACKED_FLOAT32_ARRAY: for i in v.size(): v[i] = snappedf(v[i], 1.0 / 1024.0)
		TYPE_PACKED_COLOR_ARRAY: for i in v.size(): v[i] = Color(snappedf(v[i].r, 1.0 / 256.0), snappedf(v[i].g, 1.0 / 256.0), snappedf(v[i].b, 1.0 / 256.0), v[i].a)
	return v


## The same for a mesh in the format of the graphics card: places, and the four numbers of custom0 (place in the rest pose, and one more).
static func _slim_surface(part: Dictionary, fine: float) -> Dictionary:
	var s: Dictionary = part.surface
	var n: int = s.vertex_count
	var v: PackedByteArray = s.vertex_data
	for i in n * 3: v.encode_float(i * 4, snappedf(v.decode_float(i * 4), fine))
	s.vertex_data = v
	if int(s.format) & Mesh.ARRAY_FORMAT_CUSTOM0 and s.get("attribute_data") is PackedByteArray:
		var a: PackedByteArray = s.attribute_data
		var wide := RenderingServer.mesh_surface_get_format_attribute_stride(s.format, n)
		var from := RenderingServer.mesh_surface_get_format_offset(s.format, n, Mesh.ARRAY_CUSTOM0)
		for i in n:
			for k in 4: a.encode_float(i * wide + from + k * 4, snappedf(a.decode_float(i * wide + from + k * 4), fine))
		s.attribute_data = a
	return part


static func _size() -> int:
	var n := 0
	for file in DirAccess.get_files_at(_dir): n += FileAccess.get_file_as_bytes(_dir + file).size()
	return n


static func _tex() -> void:
	for n: StringName in TexBaker.names():
		var two := TexBaker.pictures(n, PIXELS.get(n, PIXELS_MOST))
		if TexBaker.HIGH.has(n): _put("tex_%s" % n, [two[0].get_width(), two[0].get_data()])          # a .webp forgets the colour where the alpha is 0
		two[0].convert(Image.FORMAT_RGB8)
		for i in 2:
			if i == 0 and TexBaker.HIGH.has(n): continue
			var f := FileAccess.open(_dir + "tex_%s_%s.webp" % [n, ["albedo", "relief"][i]], FileAccess.WRITE)
			f.store_buffer(two[i].save_webp_to_buffer(true, [0.82, 0.88][i]))
			f.close()


static func _mesh() -> void:
	for title: String in used:
		if title == "kitchen_prints": continue
		var f := FileAccess.open_compressed(used[title], FileAccess.READ, FileAccess.COMPRESSION_ZSTD) if title.begins_with("living_") else FileAccess.open(used[title], FileAccess.READ)
		var v: Variant = f.get_var() if f else null
		if v == null:
			push_error("WebBake: %s is not in the cache" % title)
			continue
		if title == "cat_coat": v = CatBodyFur.finish(CatBodyMake.coat(LAYERS))
		if title.begins_with("fur_"):
			if title == "fur_strands": for i in range(0, v.size(), 4): v.encode_u32(i, v.decode_u32(i) & 0xFCFC)        # height and number of the hair, six bits each
		else: v = slim(v, 1.0 / 16384.0 if title.begins_with("living_") else 1.0 / 65536.0)
		_put(title, v)
	CatBodyMake.close()
	_put("kits", _kits)
	print("bake  %d kinds of kits" % _kits.size())


static func _shards() -> void:
	var t0 := Time.get_ticks_msec()
	PropShards.prepare(Props.all.filter(func(p: Prop) -> bool: return is_instance_valid(p)))          # the game itself asks for it only after the last step of the start
	while not PropShards.is_ready and Time.get_ticks_msec() - t0 < 400000: await World.get_tree().process_frame
	_put("shards", PropShards.pack())


static func _prints() -> void:
	var i := KitchenParts.read_prints(used.kitchen_prints)
	var f := FileAccess.open(_dir + "kitchen_prints.webp", FileAccess.WRITE)
	f.store_buffer(i.save_webp_to_buffer(true, 0.88))
	f.close()


# =====================================================================  light
static func _light() -> void:
	var light: HouseLight = World.light
	var b := light.bounce
	light.set_process(false)
	var names := PackedStringArray()
	var full := []
	var scale := PackedFloat32Array()
	var layers := []
	var sides := []
	var jobs := []                             # [name, light when it was worked out, arguments of step]
	const NONE := Vector3.ZERO
	const ONE := Vector3.ONE
	jobs.append(["up", ONE, [Vector3.UP, NONE, ONE, NONE, NONE, []]])
	jobs.append(["side", ONE, [Vector3.UP, NONE, NONE, ONE, NONE, []]])
	jobs.append(["down", ONE, [Vector3.UP, NONE, NONE, NONE, ONE, []]])
	for i in 21:                               # the sun, every half an hour
		var d := HouseLight.sun_at(7.2 + i * 0.48)
		sides.append([d, jobs.size()])
		jobs.append(["sun%d" % i, ONE * 4.0, [d, ONE * 4.0, NONE, NONE, NONE, []]])
	for i in 12:                               # the moon, every hour and a quarter
		var d := HouseLight.moon_at(16.5 + i * 1.36)
		sides.append([d, jobs.size()])
		jobs.append(["moon%d" % i, ONE * 4.0, [d, ONE * 4.0, NONE, NONE, NONE, []]])
	for id: StringName in light.lamps:
		var l: Dictionary = light.lamps[id]
		var c: Color = (l.light as Light3D).light_color.srgb_to_linear() * float(l.full)
		var v := Vector3(c.r, c.g, c.b)
		jobs.append([String(id), v, [Vector3.UP, NONE, NONE, NONE, NONE, [[(l.light as Light3D).global_position, v, l.reach]]]])
	for j: Array in jobs:
		b.hurry()
		for i in PICTURES:
			b.step.callv(j[2])
			if i % 6 == 5: await World.get_tree().process_frame
		var got := b.probes()
		var most := 0.0
		for at in range(0, got[0].size(), 8):
			for k in 3: most = maxf(most, got[k].decode_half(at))
		most = maxf(most, 1e-6)
		names.append(j[0])
		full.append(j[1])
		scale.append(most)
		layers.append(_flat(got, most))
	print("bake  light: %d answers" % jobs.size())
	_put("light", {"names": names, "full": full, "scale": scale, "layers": layers, "sides": sides})
	_put("field", _field(b))


## The probes of one answer as a picture, see gi_sum.gdshader. The places in memory are x, y, z, in the picture the heights lie below each other.
static func _flat(got: Array, most: float) -> PackedByteArray:
	var size := Bounce.CELLS
	var out := PackedByteArray()
	out.resize(size.x * 3 * size.y * size.z * 4)
	for z in size.z:
		for y in size.y:
			for x in size.x:
				var from := ((z * size.y + y) * size.x + x) * 8
				for c in 3:
					var d: PackedByteArray = got[c]
					var to := ((y * size.z + z) * size.x * 3 + c * size.x + x) * 4
					var m := maxf(d.decode_half(from), 0.0)
					out[to] = roundi(pow(m / most, 0.25) * 255.0)
					for k in 3: out[to + 1 + k] = clampi(127 + roundi(d.decode_half(from + 2 + k * 2) / maxf(m, 1e-7) * 127.5), 0, 255) if m > 1e-7 else 127
	return out


## Distances in 8 bits (-4 cm to 60 cm), colours in 16.
static func _field(b: Bounce) -> Dictionary:
	var two := b.field()
	var n: int = two[0].size() / 2
	var far := PackedByteArray()
	far.resize(n)
	for i in n: far[i] = clampi(roundi((two[0].decode_half(i * 2) + 0.04) / 0.64 * 255.0), 0, 255)
	var i := Image.create_from_data(Bounce.SIZE.x, Bounce.SIZE.y * Bounce.SIZE.z, false, Image.FORMAT_RGBA8, two[1])
	i.convert(Image.FORMAT_RGB565)
	return {"far": far, "paint": i.get_data()}
