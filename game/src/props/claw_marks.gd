class_name ClawMarks
extends RefCounted
## Scratches on sofas, posts and boxes: four torn lines, drawn once by code and laid on the surface. Scratching again at the same place makes the mark darker. At most MOST, then the oldest one moves.

const MOST := 24
static var _pic: ImageTexture
static var _sheet: PlaneMesh
static var _list: Array[MeshInstance3D] = []


## Browser: a sheet on the surface instead of a decal, see claw_mark.gdshader.
static func add(at: Vector3, normal: Vector3) -> void:
	_list = _list.filter(func(d: Variant) -> bool: return is_instance_valid(d))
	for d in _list:
		if d.global_position.distance_to(at) < 0.030:
			d.material_override.set_shader_parameter("deep", minf(d.material_override.get_shader_parameter("deep") + 0.13, 0.95))
			return
	var d: MeshInstance3D
	if _list.size() >= MOST:
		d = _list.pop_front()
	else:
		if _sheet == null:
			_sheet = PlaneMesh.new()
			_sheet.size = Vector2(0.075, 0.17)
			_sheet.subdivide_depth = 3
		d = MeshInstance3D.new()
		d.mesh = _sheet
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/props/claw_mark.gdshader")
		m.set_shader_parameter("marks", _draw())
		d.material_override = m
		d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		World.props.add_child(d)
	d.material_override.set_shader_parameter("deep", 0.35)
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
