extends Node3D
## The thousand small ones of the great suck. The graphics card moves them (storm_bits.gdshader); this file scatters them, looks up once for each what it will fall onto, makes them ring, and takes them away while nobody looks.
##   prepare()      asks for their places, some in each tick      show_at(seconds)      hang and rain: see the part "storm"

const Way := preload("res://src/under/storm/way.gd")
const Close := preload("res://src/under/close.gd")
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
	var shade := -1
	var final_at: Vector3

var bits: Array[Bit] = []
var landed := 0
var showered := 0                ## how many come down around the cat
var own_sound := true

var _mats: Array[ShaderMaterial] = []
var _shows: Array[MultiMeshInstance3D] = []
var _casters: Array[MultiMeshInstance3D] = []
var _batches: Array[Array] = []
var _asked := 0
var _landed_on := 0
var _asked_for := 0
var _order: Array[Bit] = []
var _heard := 0
var _quiet := 0.0
var _sweep := 0
var _feet: MultiMesh
var _ink: ShaderMaterial
var _on_floor: Array[Bit] = []


func build(under: Node3D) -> void:
	name = "Bits"
	visible = false
	var wear := Close.texture(&"tex_close")
	for n in 3:
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/under/storm_bits.gdshader")
		m.set_shader_parameter("kind", n)
		if not wear.is_empty(): m.set_shader_parameter("close_map", wear.albedo)
		Way.tell(m)
		_mats.append(m)
	await under.call(&"breath")
	for n in 3:
		# Both meshes use the same vertex animation, including the rise,
		# spin and bounces. Only the lamps see the simpler silhouettes.
		_shows.append(_batch(n, await Work.mesh(under, func(k: Kit) -> void: _shape(k, n, _mats[n])), false))
		_casters.append(_batch(n, await Work.mesh(under, func(k: Kit) -> void: _shape(k, n, _mats[n], true)), true))
		await under.call(&"breath")
	# One batch for the soft shadows of all three kinds. Its first
	# instance appears when a piece actually lands on a floorboard.
	_ink = ShaderMaterial.new()
	_ink.shader = load("res://shaders/under/storm_feet.gdshader")
	_feet = MultiMesh.new()
	_feet.transform_format = MultiMesh.TRANSFORM_3D
	_feet.use_custom_data = true
	_feet.mesh = PlaneMesh.new()
	_feet.instance_count = COUNTS[0] + COUNTS[1] + COUNTS[2]
	_feet.visible_instance_count = 0
	var marks := MultiMeshInstance3D.new()
	marks.name = "OnTheBoards"
	marks.multimesh = _feet
	marks.material_override = _ink
	marks.custom_aabb = Under.LAND
	marks.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	marks.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	marks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(marks)


func _batch(n: int, mesh: ArrayMesh, shadow: bool) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not shadow
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = COUNTS[n]
	mm.visible_instance_count = 0
	var s := MultiMeshInstance3D.new()
	s.name = NAMES[n] + ("Shadow" if shadow else "")
	s.multimesh = mm
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The shader animates every trajectory. Instance data is only a seed,
	# and must not blend when a free slot changes hands.
	s.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	s.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	s.custom_aabb = Under.LAND
	add_child(s)
	return s


static func _shape(k: Kit, n: int, mat: Material, shadow := false) -> void:
	match n:
		0:
			var profile := [[0.0, 0.0], [1.0, 0.0], [1.0, 0.13], [0.0, 0.13]] if shadow else [
				[0.0, 0.0], [0.96, 0.0], [1.0, 0.02], [1.0, 0.11], [0.96, 0.13], [0.90, 0.13], [0.87, 0.10], [0.0, 0.10]]
			k.lathe(profile, Kit.HERE, mat, 0.0, 26)
		1: _button(k, mat, shadow)
		2:
			# Bend one continuous wire around three mandrels. Keep the
			# straight sections straight without any extra rings.
			var p := [Vector3(-0.18, 0.05, -0.45)]
			var steps := 6 if shadow else 9
			for bend: Vector3 in [Vector3(0.01, 0.55, 0.19), Vector3(-0.05, -0.65, -0.25), Vector3(0.01, 0.67, 0.31)]:
				for i in steps + 1:
					var a := i * PI / steps
					p.append(Vector3(bend.x - bend.z * cos(a), 0.05, bend.y + bend.z * sin(a)))
			p.append(Vector3(0.32, 0.05, -0.50))
			k.tube(p, 0.042, Kit.HERE, mat, false, 1, 5 if shadow else 7)


## Preserve the four through holes even in the shadow. Half of each
## quadrant's edges meet the turned rim, the rest meet the next quarter.
static func _button(k: Kit, mat: Material, shadow: bool) -> void:
	var steps := 2 if shadow else 3
	var sides := 4 * steps
	var profile := [[0.66, 0.0], [0.80, 0.0], [1.0, 0.114], [0.943, 0.25], [0.66, 0.15]] if shadow else [
		[0.66, 0.0], [0.80, 0.0], [1.0, 0.114], [0.983, 0.204], [0.943, 0.242], [0.84, 0.25], [0.66, 0.15]]
	k.lathe(profile, Kit.HERE, mat, 0.0, 2 * sides)
	var outside := PackedVector3Array()
	var inside := PackedVector3Array()
	for i in sides + 1:
		var a := TAU * i / (2 * sides)
		if i <= 2 * steps: outside.append(Vector3(cos(a), 0, sin(a)) * 0.66)
		elif i <= 3 * steps: outside.append(Vector3.BACK * (0.66 / steps * (3 * steps - i)))
		else: outside.append(Vector3.RIGHT * (0.66 / steps * (i - 3 * steps)))
		var angle := i * TAU / sides - PI * 0.25
		inside.append(Vector3(0.21, 0, 0.21) + Vector3(cos(angle), 0, sin(angle)) * 0.107)
	var top := func(u: float, v: float) -> Vector3:
		var j := roundi(u * sides)
		return outside[j].lerp(inside[j], v) + Vector3.UP * 0.15
	var wall := func(u: float, v: float) -> Vector3:
		return inside[roundi(u * sides)] + Vector3.UP * (0.15 * (1.0 - v))
	var bottom := func(u: float, v: float) -> Vector3:
		var j := roundi(u * sides)
		return inside[j].lerp(outside[j], v)
	for i in 4:
		var at := Transform3D(Basis(Vector3.UP, i * PI * 0.5), Vector3.ZERO)
		for surface: Callable in [top, wall, bottom]:
			k.sheet(sides, 1, surface, at, mat)


# --- before the storm ---

## New places. After it prepare_some() asks what lies below, a few in each tick.
func scatter() -> void:
	visible = false
	_on_floor.clear()
	_feet.visible_instance_count = 0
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
		_count(n, 0)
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
		elif _landed_on < bits.size():
			var b := bits[_landed_on]
			_landed_on += 1
			var p := place_at(b, Way.LONG + 1.0)
			_landing(b, p, _below(space, q, p))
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


func _count(n: int, count: int) -> void:
	_shows[n].multimesh.visible_instance_count = count
	_casters[n].multimesh.visible_instance_count = count


func _write(b: Bit) -> void:
	var at := Transform3D(Basis.from_scale(Vector3.ONE * b.size), b.from)
	var seed_data := Color(b.taken, b.follows, b.land, b.no)
	for mm: MultiMesh in [_shows[b.many].multimesh, _casters[b.many].multimesh]:
		mm.set_instance_transform(b.i, at)
		mm.set_instance_custom_data(b.i, seed_data)
	_shows[b.many].multimesh.set_instance_color(b.i, b.dye)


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
		_landing(b, p, _below(space, q, p))
		_write(b)
		showered += 1
	return false


# --- the same arithmetic as in the shader ---

## Same roll across the board as in storm_bits, when w2 reaches 1.4.
static func drift(no: int) -> Vector3:
	return Vector3(_number(no + 3000) - 0.5, 0, _number(no + 23000) - 0.5) * 0.49


static func _landing(b: Bit, p: Vector3, below: float) -> void:
	b.land = below + 0.004
	b.rings = late(b) + sqrt(2.0 * maxf(p.y - b.land, 0.01) / FALLS)
	b.final_at = Vector3(p.x, b.land, p.z) + drift(b.no)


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
			if count != mm.visible_instance_count: _count(n, count)
		visible = true
	if not visible: return
	if gone >= 0.0: _ink.set_shader_parameter("rain", gone)
	for m in _mats:
		m.set_shader_parameter("now", now)
		m.set_shader_parameter("gone", gone)


## Only on the bare boards. On top of a narrow book the shadow
## would otherwise project into space beyond the edge.
func _mark(b: Bit) -> void:
	if b.land > 0.5041: return
	if b.shade < 0:
		b.shade = _on_floor.size()
		_on_floor.append(b)
		_feet.visible_instance_count = _on_floor.size()
	var turn := Basis(Vector3.UP, _number(b.no + 23000) * 6.28).scaled(Vector3.ONE * (1.32 * b.size))
	_feet.set_instance_transform(b.shade, Transform3D(turn, b.final_at + Vector3.UP * 0.001))
	_feet.set_instance_custom_data(b.shade, Color(b.rings, b.many, 0, 1))


func _unmark(b: Bit) -> void:
	if b.shade < 0: return
	var last: Bit = _on_floor.pop_back()
	if last != b:
		last.shade = b.shade
		_on_floor[last.shade] = last
		_mark(last)
	b.shade = -1
	_feet.visible_instance_count = _on_floor.size()


## They land one after the other, and those that are near enough are heard. dt: since the last call.
func ring_down(gone: float, dt: float) -> void:
	_quiet -= dt
	var ears := (World.cat as Node3D).global_position
	while _heard < _order.size() and _order[_heard].rings <= gone:
		var b := _order[_heard]
		_heard += 1
		landed += 1
		_mark(b)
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
		_unmark(b)
		var batch := _batches[b.many]
		var last: Bit = batch.pop_back()
		if last != b:
			last.i = b.i
			batch[last.i] = last
			_write(last)
		_count(b.many, batch.size())
	return false
