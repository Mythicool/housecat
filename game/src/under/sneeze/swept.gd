extends Node3D
## Where somebody has sneezed, the floor is clean for a minute: nothing for the nose there, and one sees the old wood. The dust comes back slowly.

const LONG := 60.0
const MOST := 8                  ## fans at the same time, the oldest one goes first
const WOOD := Color(0.17, 0.115, 0.075)

static var _fan: ImageTexture

var _places: Array[Dictionary] = []          ## {at, r, born, mark}


func _init() -> void: name = "Swept"


func prepare(under: Node3D) -> void:
	if _fan: return
	var result: Array[Image] = []
	await under.aside(func() -> void: result.append(_draw_fan()))
	_fan = ImageTexture.create_from_image(result[0])


func sweep(from: Vector3, way: Vector3, far: float, nose: RefCounted) -> void:
	var cat := World.cat as Cat
	var flat := Vector3(way.x, 0.0, way.z)
	var down := clampf(-way.y, 0.0, 1.0)
	var long := lerpf(far * 0.72, 1.3, smoothstep(0.25, 0.95, down))
	var middle := from + (flat.normalized() * long * lerpf(0.55, 0.15, down) if flat.length() > 0.05 else Vector3.ZERO)
	var h := cat.ray(middle, middle + Vector3.DOWN * 2.2)
	if h.is_empty() or nose.call(&"dust_at", cat, h.position + Vector3.UP * 0.02) < 0.12: return
	var mark: Decal = null
	if (h.position as Vector3).y < 0.56:                  # elsewhere the dust lies too thin to see it go
		mark = _mark(h.position, atan2(-way.x, -way.z) if flat.length() > 0.05 else cat.yaw, long)
	_places.append({"at": h.position, "r": long * 0.55, "born": World._time, "mark": mark})
	if _places.size() > MOST: _drop(0)


## 1 = nobody has sneezed here, 0 = just now.
func left_at(p: Vector3) -> float:
	var left := 1.0
	for s in _places:
		var at: Vector3 = s.at
		if absf(at.y - p.y) > 0.4 or Vector2(at.x - p.x, at.z - p.z).length() > float(s.r): continue
		left = minf(left, smoothstep(0.35, 1.0, (World._time - float(s.born)) / LONG))
	return left


func clear() -> void: while not _places.is_empty(): _drop(0)


func _process(_dt: float) -> void:
	for i in range(_places.size() - 1, -1, -1):
		var age := (World._time - float(_places[i].born)) / LONG
		if age >= 1.0: _drop(i)
		elif is_instance_valid(_places[i].mark): (_places[i].mark as Decal).albedo_mix = 0.72 * smoothstep(0.0, 0.004, age) * (1.0 - smoothstep(0.35, 1.0, age))


func _drop(i: int) -> void:
	if is_instance_valid(_places[i].mark): (_places[i].mark as Decal).queue_free()
	_places.remove_at(i)


func _mark(at: Vector3, yaw: float, long: float) -> Decal:
	var d := Decal.new()
	d.texture_albedo = _fan
	d.modulate = WOOD
	d.albedo_mix = 0.0
	d.size = Vector3(long * 1.15, 0.7, long * 1.15)
	# Fixed hall surfaces still receive the same swept-dust decal.
	d.cull_mask = 1 | preload("res://src/under/air.gd").FIXED
	d.upper_fade = 0.6
	d.lower_fade = 0.6
	d.normal_fade = 0.4
	d.distance_fade_enabled = true
	d.distance_fade_begin = 22.0
	add_child(d)
	d.global_transform = Transform3D(Basis(Vector3.UP, yaw), at)
	return d


## A fan that opens to the top of the picture, with rays, ragged at its end.
static func _draw_fan() -> Image:
	const PX := 128
	var noise := FastNoiseLite.new()
	noise.seed = 4
	noise.frequency = 1.0
	noise.fractal_octaves = 3
	var i := Image.create(PX, PX, false, Image.FORMAT_RGBA8)
	for y in PX:
		for x in PX:
			var p := Vector2((x + 0.5) / PX - 0.5, 1.0 - (y + 0.5) / PX)
			var r := p.length()
			var a := absf(atan2(p.x, p.y + 0.06)) / deg_to_rad(33.0)
			var ray := 0.5 + 0.5 * noise.get_noise_2d(atan2(p.x, p.y + 0.06) * 16.0, r * 1.2)
			var clean := (1.0 - smoothstep(0.55, 1.05, a + 0.35 * noise.get_noise_2d(p.x * 9.0, p.y * 9.0))) * (1.0 - smoothstep(0.42 + 0.35 * ray, 0.62 + 0.40 * ray, r)) * smoothstep(0.0, 0.10, r)
			i.set_pixel(x, y, Color(1, 1, 1, clean * lerpf(0.55, 1.0, ray)))
	i.generate_mipmaps()
	return i
