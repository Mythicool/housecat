extends Bench
## Run with --mods=core,gen. Compare the same GPU bakes with and without the final packing pass.
const Studio := preload("res://tests/t_mats.gd")
const MIB := 1024.0 * 1024.0


func go() -> void:
	var rd := RenderingServer.get_rendering_device()
	if rd == null:
		expect(not TexBaker._can_pack(null), "no encoder without a rendering device")
		return
	var names := Mats.textures()
	names.append(&"living_pile")
	TexBaker.warm(names)
	for n: StringName in [&"finish", &"bc7"] + names:
		while not TexBaker._ready(n): await wait()
	var encoder: Array = TexBaker._pipes[&"bc7"]
	var supported := TexBaker._can_pack(rd)
	print("  ", rd.get_device_name(), " ", RenderingServer.get_current_rendering_driver_name(),
			" BC7 supported=", supported, " compile/driver ms=", TexBaker.times.get(&"bc7", []))
	if not expect(supported == (encoder.size() == 2), "encoder available where supported"): return
	await wait(6)
	var used := await _measure(rd, names, supported)
	if failed > 0 or not supported: return

	# Keep both sets until close() so the material comparisons use identical lighting and UVs.
	for n in names: TexBaker._sets["bc7_" + n] = TexBaker._sets[n]
	for n in names: TexBaker._sets.erase(n)
	TexBaker._pipes[&"bc7"] = []
	var raw := await _measure(rd, names, false)
	TexBaker._pipes[&"bc7"] = encoder
	expect(used > 0 and used < raw * 0.30, "saved %.1f MiB of texture memory" % ((raw - used) / MIB))
	if failed > 0: return
	for n: StringName in [&"oak", &"oak_floor", &"floor_wear", &"plaster", &"walnut"]:
		for key: String in ["albedo", "relief"]:
			_compare(n + " " + key, TexBaker._sets[n][key], TexBaker._sets["bc7_" + n][key])
	await _photos()


func _measure(rd: RenderingDevice, names: Array[StringName], packed_maps: bool) -> int:
	var before := rd.get_memory_usage(RenderingDevice.MEMORY_TEXTURES)
	var start := Time.get_ticks_msec()
	for n in names: TexBaker.get_set(n)
	await TexBaker.finish()
	await wait(6) # allow temporary images from the last submission to retire
	var used := rd.get_memory_usage(RenderingDevice.MEMORY_TEXTURES) - before
	var wanted := TexBaker.BC7 if packed_maps else RenderingDevice.DATA_FORMAT_R8G8B8A8_UNORM
	var maps := 0
	for n in names:
		var s := TexBaker.get_set(n)
		for t: Texture2DRD in [s.albedo, s.relief]:
			if not t.texture_rd_rid.is_valid(): continue
			var f := rd.texture_get_format(t.texture_rd_rid)
			if f.format == wanted and Vector2i(f.width, f.height) == s.px and f.mipmaps == 1 + floori(log(maxi(f.width, f.height)) / log(2.0)):
				maps += 1
	expect(maps == 2 * names.size(), "%d maps including all mips, %s, %.1f MiB, %d ms including six settle frames" %
			[maps, "BC7" if packed_maps else "RGBA8", used / MIB, Time.get_ticks_msec() - start])
	return used


func _compare(label: String, original: Texture2DRD, encoded: Texture2DRD) -> void:
	var ref := original.get_image()
	var got := encoded.get_image()
	if got == null or got.get_format() != Image.FORMAT_BPTC_RGBA or got.decompress() != OK:
		expect(false, "BC7 readback " + label)
		return
	if ref == null or got.get_data_size() != ref.get_data_size():
		expect(false, "decoded size " + label)
		return
	var a := ref.get_data()
	var b := got.get_data()
	var worst := Vector4.ZERO
	var px := ref.get_size()
	for i in ref.get_mipmap_count() + 1:
		var offset := ref.get_mipmap_offset(i)
		var count := px.x * px.y
		var step := maxi(1, count / 4096) | 1
		var error := Vector4.ZERO
		for j in range(0, count, step):
			var p := offset + j * 4
			error += Vector4(absi(a[p] - b[p]), absi(a[p + 1] - b[p + 1]), absi(a[p + 2] - b[p + 2]), absi(a[p + 3] - b[p + 3]))
		error /= ceili(float(count) / step)
		if error[error.max_axis_index()] >= 8.0: print("  ", label, " ", px, " ", error)
		worst = worst.max(error)
		px = (px / 2).max(Vector2i.ONE)
	expect(worst[worst.max_axis_index()] < 8.0, "%s worst mip mean absolute errors /255 %s" % [label, worst])


func _photos() -> void:
	Studio.studio(World.stage)
	var frames: Array[Image] = []
	for n: StringName in [&"oak_floor", &"plaster"]:
		var at := Vector3(frames.size(), 0, 0)
		Studio.add_sample(n, at)
		look(at + Vector3(0.06, 0.30, 0.60), at + Vector3(0, 0.05, 0.24), 37.0)
		var m := Mats.of(n) as ShaderMaterial
		for prefix: String in ["", "bc7_"]:
			var s: Dictionary = TexBaker._sets[prefix + n]
			m.set_shader_parameter("tex_col", s.albedo)
			m.set_shader_parameter("tex_relief", s.relief)
			if n == &"oak_floor":
				var w: Dictionary = TexBaker._sets[prefix + "floor_wear"]
				m.set_shader_parameter("wear_col", w.albedo)
				m.set_shader_parameter("wear_relief", w.relief)
			await wait(10)
			frames.append(await picture(680))
	paste("rgba_bc7", frames)
