class_name ClawMarks
extends RefCounted
## Scratches on sofas, posts and boxes: four torn lines, drawn once by code and laid on the surface as a decal. Scratching again at the same place makes the mark darker. At most MOST, then the oldest one moves.

const MOST := 24
static var _pic: ImageTexture
static var _list: Array[Decal] = []


static func add(at: Vector3, normal: Vector3) -> void:
	_list = _list.filter(func(d: Variant) -> bool: return is_instance_valid(d))
	for d in _list:
		if d.global_position.distance_to(at) < 0.030:
			d.albedo_mix = minf(d.albedo_mix + 0.13, 0.95)
			return
	var d: Decal
	if _list.size() >= MOST:
		d = _list.pop_front()
	else:
		d = Decal.new()
		d.texture_albedo = _draw()
		d.size = Vector3(0.075, 0.07, 0.17)
		d.cull_mask = 0xFFFFF & ~(World.SEE_CAT | World.SEE_HUMAN)
		d.normal_fade = 0.4
		d.distance_fade_enabled = true
		d.distance_fade_begin = 5.0
		World.props.add_child(d)
	d.albedo_mix = 0.35
	var down := (Vector3.DOWN + normal * normal.y).normalized()
	var turn := Basis(normal, randf_range(-0.10, 0.10))
	d.global_transform = Transform3D(turn * Basis(normal.cross(down), normal, down), at + Vector3(randf_range(-0.012, 0.012), randf_range(-0.05, 0.03), randf_range(-0.012, 0.012)))
	_list.append(d)


static func forget() -> void:
	for d: Variant in _list:
		if is_instance_valid(d): (d as Node).queue_free()
	_list.clear()


## Four lines from top to bottom, thin at both ends, with a torn light edge beside the dark middle.
static func _draw() -> ImageTexture:
	if _pic: return _pic
	const W := 96
	const H := 192
	var i := Image.create(W, H, false, Image.FORMAT_RGBA8)
	var n := FastNoiseLite.new()
	n.frequency = 0.09
	for y in H:
		var v := y / float(H)
		for x in W:
			var best := Color(0.5, 0.45, 0.4, 0.0)
			for l in 4:
				var from := 0.05 + 0.05 * absf(l - 1.4)
				var to := 0.95 - 0.07 * absf(l - 1.7)
				var s := (v - from) / (to - from)
				if s <= 0.0 or s >= 1.0: continue
				var mid := W * (0.17 + 0.22 * l) + 5.0 * sin(v * 2.6 + l) + 1.6 * n.get_noise_2d(l * 40.0, y)
				var wide := (0.8 + 2.0 * pow(sin(PI * pow(s, 0.7)), 0.8)) * (1.0 + 0.5 * n.get_noise_2d(l * 40.0 + 9.0, y * 2.0))
				var d := (x - mid) / wide
				var a := clampf(1.6 - absf(d), 0.0, 1.0)
				if a <= best.a: continue
				var torn := clampf(d * 1.3 - 0.3, 0.0, 1.0)          # on one side the threads stand up and catch the light
				best = Color(0.07, 0.055, 0.045).lerp(Color(0.80, 0.76, 0.70), torn)
				best.a = a * (0.75 + 0.25 * n.get_noise_2d(x * 3.0, y * 3.0))
			i.set_pixel(x, y, best)
	i.generate_mipmaps()
	_pic = ImageTexture.create_from_image(i)
	return _pic
