extends Node3D
## The thousand small ones of the great suck. The graphics card moves them (storm_bits.gdshader); this file scatters them, looks up once for each what it will fall onto, makes them ring, and takes them away while nobody looks.
##   prepare()      asks for their places, some in each tick      show_at(seconds)      hang and rain: see the part "storm"

const Way := preload("res://src/under/storm/way.gd")
const Work := preload("res://src/under/shell_work.gd")
const Under := preload("res://src/under/under.gd")

const COUNTS: Array[int] = [420, 300, 90]
const NAMES: Array[String] = ["Coins", "Buttons", "Clips"]
const WIDE := 4.6                ## metres around the nozzle from which they come
const FALLS := 8.0               ## the same as in the shader
const RAYS := 14                 ## in one tick
const COINS: Array[Color] = [Color(0.83, 0.60, 0.24), Color(0.80, 0.55, 0.22), Color(0.70, 0.69, 0.66), Color(0.56, 0.31, 0.19), Color(0.86, 0.68, 0.36)]
const BUTTONS: Array[Color] = [Color(0.52, 0.045, 0.035), Color(0.70, 0.62, 0.47), Color(0.035, 0.10, 0.19), Color(0.05, 0.16, 0.09), Color(0.62, 0.36, 0.06), Color(0.055, 0.045, 0.04), Color(0.64, 0.60, 0.55)]
const STAYS := 26.0              ## seconds on the floor before the first of them may go
const ALL_GONE := 62.0
const SHOWER := 300              ## of them come down around the cat, wherever it is
const AROUND := 7.0              ## metres
const FAR := 13.0                ## who is further from the cat than that may be asked

class Bit:
	var many: int                ## which mesh
	var i: int                   ## and which instance of it
	var from: Vector3
	var size: float
	var taken: float
	var follows: float
	var no: int                  ## its number, all that is random about its way comes from it
	var dye := Color.WHITE
	var land := 0.5
	var rings := 0.0             ## second of the rain in which it lands
	var there := true

var bits: Array[Bit] = []
var landed := 0
var showered := 0                ## how many come down around the cat
var own_sound := true

var _mats: Array[ShaderMaterial] = []
var _shows: Array[MultiMeshInstance3D] = []
var _batches: Array[Array] = []
var _asked := 0
var _landed_on := 0
var _asked_for := 0
var _order: Array[Bit] = []
var _heard := 0
var _quiet := 0.0
var _sweep := 0


func build(under: Node3D) -> void:
	name = "Bits"
	visible = false
	for n in 3:
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/under/storm_bits.gdshader")
		m.set_shader_parameter("kind", n)
		Way.tell(m)
		_mats.append(m)
	await under.call(&"breath")
	for n in 3:
		var mesh := await Work.mesh(under, func(k: Kit) -> void: _shape(k, n, _mats[n]))
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = mesh
		mm.instance_count = COUNTS[n]
		mm.visible_instance_count = 0
		var s := MultiMeshInstance3D.new()
		s.name = NAMES[n]
		s.multimesh = mm
		# The shader animates every trajectory. Instance data is only a seed,
		# and must not blend when a free slot changes hands.
		s.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		s.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		s.custom_aabb = Under.LAND
		add_child(s)
		_shows.append(s)
		await under.call(&"breath")


static func _shape(k: Kit, n: int, mat: Material) -> void:
	match n:
		0: k.lathe([[0.0, 0.0], [0.96, 0.0], [1.0, 0.02], [1.0, 0.11], [0.96, 0.13], [0.90, 0.13], [0.87, 0.10], [0.0, 0.10]], Kit.HERE, mat, 0.0, 26)
		1: k.lathe([[0.0, 0.0], [0.80, 0.0], [1.0, 0.10], [0.98, 0.22], [0.84, 0.25], [0.66, 0.15], [0.0, 0.13]], Kit.HERE, mat, 0.02, 24)
		2:
			var p := [Vector3(-0.18, 0.05, -0.45), Vector3(-0.18, 0.05, 0.55), Vector3(-0.09, 0.05, 0.72), Vector3(0.10, 0.05, 0.72), Vector3(0.20, 0.05, 0.55), Vector3(0.20, 0.05, -0.72), Vector3(0.10, 0.05, -0.90), Vector3(-0.18, 0.05, -0.90), Vector3(-0.30, 0.05, -0.72), Vector3(-0.30, 0.05, 0.80), Vector3(-0.18, 0.05, 0.98), Vector3(0.18, 0.05, 0.98), Vector3(0.32, 0.05, 0.80), Vector3(0.32, 0.05, -0.50)]
			k.tube(p, 0.042, Kit.HERE, mat, true, 1, 6)


# --- before the storm ---

## New places. After it prepare_some() asks what lies below, a few in each tick.
func scatter() -> void:
	visible = false
	bits.clear()
	_batches.clear()
	_order.clear()
	_asked = 0
	_landed_on = 0
	landed = 0
	_heard = 0
	_sweep = 0
	_asked_for = 0
	showered = 0
	for n in 3:
		var batch: Array[Bit] = []
		_shows[n].multimesh.visible_instance_count = 0
		for i in COUNTS[n]:
			var b := Bit.new()
			b.many = n
			b.no = bits.size() + 1000 * (randi() % 9)
			b.dye = COINS.pick_random() if n == 0 else (BUTTONS.pick_random() if n == 1 else Color(0.66, 0.66, 0.65))
			b.taken = Way.LONG * 0.90 * pow(randf(), 0.85) - 0.4
			if b.taken > Way.SNAG.x - 1.0 and b.taken < Way.SNAG.y: b.taken = Way.SNAG.y + randf() * 1.5
			b.follows = lerpf(1.6, 8.5, randf() * randf())
			var a := randf() * TAU
			var r := WIDE * sqrt(randf())
			var c := Way.lean(b.taken, 0.5)
			b.from = Vector3(clampf(c.x + cos(a) * r, 18.6, 53.4), 0.52, clampf(c.z + sin(a) * r, -27.4, 27.4))
			b.size = [lerpf(0.045, 0.17, randf() * randf()), lerpf(0.05, 0.20, randf() * randf()), lerpf(0.09, 0.22, randf())][n]
			bits.append(b)
			batch.append(b)
		# Only send the visible prefix to the shader, including its 0.9 second fade-in.
		batch.sort_custom(func(a: Bit, b: Bit) -> bool: return a.taken < b.taken)
		for i in batch.size(): batch[i].i = i
		_batches.append(batch)


## True when all of them know where they lie and where they will fall.
func prepare_some(space: PhysicsDirectSpaceState3D) -> bool:
	var q := PhysicsRayQueryParameters3D.new()
	q.collision_mask = World.SOLID
	for _k in RAYS:
		if _asked < bits.size():
			var b := bits[_asked]
			_asked += 1
			b.from.y = _below(space, q, b.from) + 0.004
			_write(b)
		elif _landed_on < bits.size():
			var b := bits[_landed_on]
			_landed_on += 1
			var p := place_at(b, Way.LONG + 1.0)
			b.land = _below(space, q, p) + 0.004
			b.rings = late(b) + sqrt(2.0 * maxf(p.y - b.land, 0.01) / FALLS)
			_write(b)
			if _landed_on == bits.size():
				_order = bits.duplicate()
				_order.sort_custom(func(x: Bit, y: Bit) -> bool: return x.rings < y.rings)
		else: return true
	return _landed_on >= bits.size()


static func _below(space: PhysicsDirectSpaceState3D, q: PhysicsRayQueryParameters3D, p: Vector3) -> float:
	q.from = Vector3(p.x, 21.0, p.z)
	q.to = Vector3(p.x, 0.0, p.z)
	var h := space.intersect_ray(q)
	return 0.5 if h.is_empty() else maxf(float(h.position.y), 0.5)


func _write(b: Bit) -> void:
	var mm := _shows[b.many].multimesh
	mm.set_instance_transform(b.i, Transform3D(Basis.from_scale(Vector3.ONE * b.size), b.from))
	mm.set_instance_custom_data(b.i, Color(b.taken, b.follows, b.land, b.no))
	mm.set_instance_color(b.i, b.dye)


## Shortly before the end: whoever rattles along far away comes down around the cat instead, or the player would only hear the rain. Some in each call, true when it is done.
func shower(at: Vector3, space: PhysicsDirectSpaceState3D) -> bool:
	var q := PhysicsRayQueryParameters3D.new()
	q.collision_mask = World.SOLID
	for _k in RAYS:
		if _asked_for >= bits.size() or showered >= SHOWER:
			_order.sort_custom(func(x: Bit, y: Bit) -> bool: return x.rings < y.rings)
			return true
		var b := bits[_asked_for]
		_asked_for += 1
		var p := place_at(b, Way.LONG + 1.0)
		if Vector2(p.x - at.x, p.z - at.z).length() < FAR: continue
		var a := randf() * TAU
		var r := AROUND * sqrt(randf())
		# taken long before the storm and carried nowhere: so it hangs right above its own place
		b.taken = -5.0
		b.follows = 0.0
		b.from = Vector3(clampf(at.x + cos(a) * r, 18.6, 53.4), 0.5, clampf(at.z + sin(a) * r, -27.4, 27.4))
		p = place_at(b, Way.LONG + 1.0)
		b.land = _below(space, q, p) + 0.004
		b.rings = late(b) + sqrt(2.0 * maxf(p.y - b.land, 0.01) / FALLS)
		_write(b)
		showered += 1
	return false


# --- the same arithmetic as in the shader ---

## Whole numbers, because a sine of the graphics card is not the sine of the processor.
static func _number(n: int) -> float:
	var x := (n * 747796405 + 2891336453) & 0xFFFFFFFF
	x = (((x >> 16) ^ x) * 277803737) & 0xFFFFFFFF
	x = (x >> 16) ^ x
	return (x % 10000) / 10000.0


static func late(b: Bit) -> float:
	var h1 := _number(b.no)
	var h3 := _number(b.no + 11000)
	return h3 * 1.3 if h1 < 0.72 else (1.0 + h3 * 3.6 if h1 < 0.95 else 4.0 + h3 * 4.5)


static func place_at(b: Bit, t: float) -> Vector3:
	var h2 := _number(b.no + 3000)
	var h3 := _number(b.no + 11000)
	var h4 := _number(b.no + 23000)
	var age := t - b.taken
	var c := Way.lean(b.taken, 0.5)
	var off := Vector2(b.from.x - c.x, b.from.z - c.z)
	var along := clampf(age, 0.0, b.follows)
	var up := smoothstep(0.0, lerpf(2.4, 5.0, h2), age)
	var y := lerpf(b.from.y, Way.top(b.from.x), up)
	var o := off.rotated(along * lerpf(1.1, 2.4, h3)) * lerpf(1.0, 0.55, sin(minf(up, 1.0) * PI))
	var m := Way.lean(b.taken + along, y)
	var xz := Vector2(b.from.x, b.from.z).lerp(Vector2(m.x, m.z) + o, smoothstep(0.0, 0.7, age))
	return Vector3(xz.x, lerpf(b.from.y, Way.top(xz.x) - h4 * 0.5, up * up * (3.0 - 2.0 * up)), xz.y)


# --- during it ---

## now: seconds since things fall up. gone: seconds since they fall down again, below zero before that.
func show_at(now: float, gone: float) -> void:
	if gone < 0.0:
		for n in _batches.size():
			var mm := _shows[n].multimesh
			var count := mm.visible_instance_count
			while count < _batches[n].size() and _batches[n][count].taken <= now + 0.9:
				count += 1
			if count != mm.visible_instance_count: mm.visible_instance_count = count
		visible = true
	if not visible: return
	for m in _mats:
		m.set_shader_parameter("now", now)
		m.set_shader_parameter("gone", gone)


## They land one after the other, and those that are near enough are heard. dt: since the last call.
func ring_down(gone: float, dt: float) -> void:
	_quiet -= dt
	var ears := (World.cat as Node3D).global_position
	while _heard < _order.size() and _order[_heard].rings <= gone:
		var b := _order[_heard]
		_heard += 1
		landed += 1
		if not own_sound or _quiet > 0.0: continue
		var p := place_at(b, Way.LONG + 1.0)
		p.y = b.land
		var far := p.distance_to(ears)
		if far > 17.0: continue
		_quiet = 0.035 if far < 6.0 else 0.06
		if b.many == 1: Sfx.impact(&"plastic", &"wood", 2.5, p, 0.10 + b.size)
		else: Sfx.play(&"coin", p, 10.0 + b.size * 30.0, lerpf(1.25, 0.62, b.size / 0.2))


## A few in each call: who is not in the picture is gone, at last all of them.
func tidy(gone: float) -> bool:
	if gone < STAYS: return false
	if gone > ALL_GONE:
		visible = false
		return true
	var cam := get_viewport().get_camera_3d()
	for _k in 12:
		_sweep = (_sweep + 1) % bits.size()
		var b := bits[_sweep]
		if not b.there: continue
		var p := Vector3(b.from.x, b.land, b.from.z)
		if gone < ALL_GONE - 14.0:
			p = place_at(b, Way.LONG + 1.0)
			p.y = b.land
			if cam and cam.is_position_in_frustum(p) and cam.global_position.distance_to(p) < 22.0: continue
		# Fill the hole with the last visible instance. Its trajectory is seeded by
		# the custom data, so its new index cannot change where it appears.
		b.there = false
		var batch := _batches[b.many]
		var last: Bit = batch.pop_back()
		if last != b:
			last.i = b.i
			batch[last.i] = last
			_write(last)
		_shows[b.many].multimesh.visible_instance_count = batch.size()
	return false
