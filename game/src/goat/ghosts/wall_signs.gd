class_name WallSigns
extends Node3D
## All that one ever sees and hears of the things in the walls: a shiver in the air, dry dust, a patter, a picture that trembles, a spoon that turns, a vase that rattles.
##   show(thing, dt)   in every tick for everyone that is near enough      knock(at, count)   from the inside of a wall      pop(at)   something was caught, it was nothing

const PUFFS := 56
const SHIVERS := 22              ## fifteen of them, and some rings
const DUST_FALLS := 0.16         ## metres per second
const TALK := 9.0                ## patters in a second, all together
const LIGHT := 0.08              ## kilograms: such things turn around when something runs past
const RATTLES := {"glass": &"tick_glass", "ceramic": &"tick_ceramic", "metal": &"tick_metal", "wood": &"tick_wood", "plastic": &"tick_plastic", "stone": &"tick_stone"}

var pictures := HangingPictures.new()
var cost_usec := 0
var _dust := MultiMeshInstance3D.new()
var _air := MultiMeshInstance3D.new()
var _air_mat := ShaderMaterial.new()
var _dust_rows := PackedFloat32Array()       ## the numbers of all instances, see _row
var _air_rows := PackedFloat32Array()
var _clouds: Array[Dictionary] = []          ## {at, v, age, life, size, a, b, turn}
var _rings: Array[Dictionary] = []           ## {at, age, life, size, power}
var _bodies := {}                ## nr -> [place, way, how strong]
var _to_puff := {}               ## nr -> metres until the next cloud
var _to_talk := {}               ## nr -> seconds until the next patter
var _to_stir := {}               ## nr -> seconds until the thing before it moves again
var _knocks: Array[Dictionary] = []          ## {wait, at, out, db, pitch}
var _words := TALK
var _light_ones: Array = []      ## [Prop, place]: what lies in the room of the cat and is light enough to be turned around
var _clock: LivingClock
var _jolted := -99.0


func _init() -> void:
	name = "WallSigns"
	_make(_dust, PUFFS, preload("res://shaders/goat/wall_dust.gdshader"), ShaderMaterial.new())
	_make(_air, SHIVERS, preload("res://shaders/goat/wall_shiver.gdshader"), _air_mat)
	_dust_rows.resize(PUFFS * 16)
	_air_rows.resize(SHIVERS * 16)
	add_child(pictures)


func _make(m: MultiMeshInstance3D, count: int, shader: Shader, mat: ShaderMaterial) -> void:
	mat.shader = shader
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = QuadMesh.new()
	mm.instance_count = count
	mm.visible_instance_count = 0
	m.multimesh = mm
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	m.custom_aabb = AABB(Vector3(-8, -1, -7), Vector3(16, 5, 14))
	m.visible = false
	add_child(m)


## When the house stands: the pictures get their nails.
func prepare() -> void:
	pictures.take()
	_clock = World.house.find_child("WallClock", true, false) as LivingClock if World.house else null


## What lies about in this room, looked up twice a second. Returns the things behind which something can hide.
func look_round(space: StringName) -> Array[Prop]:
	_light_ones.clear()
	var hides: Array[Prop] = []
	for q in Props.all:
		if not is_instance_valid(q) or q.room != space and not (space == &"hall" and q.room == &"entry") or q.carried or q.is_broken or q.freeze: continue
		if q.mass < LIGHT: _light_ones.append([q, q.center()])
		elif q.kind in WallThing.HIDES and q.sleeping: hides.append(q)
	return hides


# --- one of them ---

func show_it(t: WallThing, dt: float) -> void:
	var runs := t.speed > 0.3
	_bodies[t.nr] = [t.at, t.way, 1.0 if runs else 0.36 + 0.14 * sin(World._time * 3.0 + t.nr)]
	if t.landed: _land(t)
	if t.behind and t.state == WallThing.SIT: _stir(t, dt)
	if not runs: return
	_to_puff[t.nr] = float(_to_puff.get(t.nr, 0.0)) - t.speed * dt
	if _to_puff[t.nr] < 0.0:
		_to_puff[t.nr] = randf_range(0.03, 0.34)             # uneven, or it is a row of dots
		puff(t.at + t.normal * randf_range(-0.02, 0.03), t.way * randf_range(0.05, 0.5) + t.normal * randf_range(0.02, 0.2), randf_range(0.010, 0.046))
		_brush(t)
	_to_talk[t.nr] = float(_to_talk.get(t.nr, 0.0)) - dt
	if _to_talk[t.nr] < 0.0 and _words >= 1.0 and (t.state == WallThing.RUN or t.state == WallThing.HOP and t.on_feet):
		_to_talk[t.nr] = randf_range(0.26, 0.34)
		_words -= 1.0
		patter(t)


## Everyone has a voice of its own.
func patter(t: WallThing, db := 0.0) -> void:
	var glass := not t.ring.hole(t.p).is_empty() and t.p.y > 0.1
	Sfx.play(&"wall_patter", t.at, db - (0.0 if t.speed > 2.0 else 3.0), (0.84 + 0.028 * t.nr) * (1.45 if glass else 1.0))


func _land(t: WallThing) -> void:
	for i in 3: puff(t.at, Vector3(randf_range(-0.4, 0.4), 0.15, randf_range(-0.4, 0.4)) + t.normal * 0.2, 0.035)
	if t.dazed > 0.0:                                  # from the ceiling
		ring(t.at, 0.22, 0.8)
		Sfx.impact(&"fabric", &"wood", 1.6, t.at, 0.1)
		for i in 5: puff(t.at, Vector3(cos(TAU * i / 5.0), 0.3, sin(TAU * i / 5.0)) * 0.3, 0.05)
	else: Sfx.play(&"wall_patter", t.at, -7.0, 1.3)


## It sits behind a vase, and the vase does not like it. A light thing turns around.
func _stir(t: WallThing, dt: float) -> void:
	_to_stir[t.nr] = float(_to_stir.get(t.nr, 0.3)) - dt
	if _to_stir[t.nr] > 0.0: return
	_to_stir[t.nr] = randf_range(0.9, 2.4)
	stir(t.behind)


func stir(q: Prop) -> void:
	if not is_instance_valid(q) or q.carried or q.is_broken or q.freeze: return
	q.touch(&"")
	if q.mass < LIGHT: q.angular_velocity += Vector3.UP * randf_range(5.0, 9.0) * (1.0 if randf() < 0.5 else -1.0)
	else: q.angular_velocity += Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0)).normalized() * 0.9          # a third of what makes a vase fall over
	var n: StringName = RATTLES.get(String(q.surf), &"paw")
	for i in 3: later(0.05 + 0.07 * i, func() -> void: if is_instance_valid(q): Sfx.play(n, q.center(), 2.0 - 3.0 * i, 1.1 + 0.05 * i))
	puff(q.center() + Vector3.DOWN * q.look.box.size.y * 0.4, Vector3.UP * 0.1, 0.03)


## What hangs or lies on its way.
func _brush(t: WallThing) -> void:
	pictures.brush(t.at)
	for l: Array in _light_ones: if (l[1] as Vector3).distance_squared_to(t.at) < 0.03 and is_instance_valid(l[0]) and (l[0] as Prop).sleeping: stir(l[0])
	for c in Curtain.all:
		if not is_instance_valid(c) or c.is_down(): continue
		var p := c.global_transform.affine_inverse() * t.at
		if absf(p.x) < c.wide * 0.5 and p.y < 0.05 and p.y > -c.high and absf(p.z) < 0.3: c.shove(t.at, t.normal * 0.10 + t.way * 0.07)
	if t.at.y > 2.2:
		for l: Variant in LampSwing.all.values():
			if is_instance_valid(l) and Vector2(t.at.x - l.global_position.x, t.at.z - l.global_position.z).length() < 0.5: l.push(t.way * 0.5)
	if is_instance_valid(_clock) and World._time - _jolted > 12.0 and _clock.global_position.distance_to(t.at) < 0.3:
		_jolted = World._time
		_clock.jolt()


# --- dust, air, knocks ---

func puff(at: Vector3, v: Vector3, size: float) -> void:
	if _clouds.size() >= PUFFS: _clouds.pop_front()
	_clouds.append({"at": at, "v": v + Vector3(randf_range(-0.05, 0.05), randf_range(0.0, 0.06), randf_range(-0.05, 0.05)), "age": 0.0, "life": randf_range(0.9, 1.9), "size": size, "a": randf(), "b": randf(), "turn": randf() * TAU})


func ring(at: Vector3, size: float, power: float, seconds := 0.35) -> void:
	if _rings.size() >= SHIVERS - WallHunt.MANY: _rings.pop_front()
	_rings.append({"at": at, "age": 0.0, "life": seconds, "size": size, "power": power})


## From the inside of a wall, one after the other. out: away from the wall. gaps: seconds between them, when they have a rhythm
func knock(at: Vector3, out: Vector3, count := 1, db := 0.0, gaps: Array = []) -> void:
	var wait := 0.0
	for i in count:
		_knocks.append({"wait": wait, "at": at, "out": out, "db": db, "pitch": randf_range(0.96, 1.05)})
		wait += float(gaps[i]) if i < gaps.size() else randf_range(0.17, 0.21)


func _hit(k: Dictionary) -> void:
	var at: Vector3 = k.at
	Sfx.play(&"wall_knock", at, k.db, k.pitch)
	World.noise(at, 0.3, &"knock", self)
	ring(at + (k.out as Vector3) * 0.03, 0.30, 0.9)
	for i in 3: puff(at + Vector3(0, randf_range(-0.05, 0.05), 0), (k.out as Vector3) * 0.25 + Vector3.DOWN * 0.1, 0.04)
	Grains.toss(&"clay_dust", at + (k.out as Vector3) * 0.02, (k.out as Vector3) * 0.35, 6, 0.2)
	pictures.shake(at, 1.3)


## Something was caught. It was nothing.
func pop(at: Vector3) -> void:
	Toys.sound(&"nothing", &"swat", at, 2.0, randf_range(0.95, 1.06))
	ring(at, 0.42, 1.0, 0.42)
	for i in 9:
		var a := TAU * i / 9.0
		puff(at, Vector3(cos(a) * 0.55, randf_range(0.1, 0.5), sin(a) * 0.55), randf_range(0.03, 0.055))


func later(seconds: float, what: Callable) -> void: get_tree().create_timer(seconds, false).timeout.connect(what)


## A new tick: who is still there is shown again.
func forget() -> void: _bodies.clear()


func clear() -> void:
	_bodies.clear()
	_knocks.clear()


# --- to draw them ---

func _physics_process(dt: float) -> void:
	_words = minf(_words + TALK * dt, TALK)
	for i in range(_knocks.size() - 1, -1, -1):
		_knocks[i].wait -= dt
		if _knocks[i].wait <= 0.0: _hit(_knocks.pop_at(i))


func _process(dt: float) -> void:
	var t0 := Time.get_ticks_usec()
	_draw_dust(dt)
	_draw_air(dt)
	cost_usec = Time.get_ticks_usec() - t0


func _draw_dust(dt: float) -> void:
	for i in range(_clouds.size() - 1, -1, -1):
		_clouds[i].age += dt
		if _clouds[i].age >= _clouds[i].life: _clouds.remove_at(i)
	_dust.visible = not _clouds.is_empty()
	if not _dust.visible: return
	var slow := exp(-dt * 3.2)
	var k := 0
	for c in _clouds:
		var share: float = c.age / c.life
		c.v = Vector3(c.v.x * slow, lerpf(-DUST_FALLS, c.v.y, slow), c.v.z * slow)
		c.at += (c.v as Vector3) * dt
		c.at.y = maxf(c.at.y, 0.015)
		_row(_dust_rows, k, Basis.from_scale(Vector3.ONE * float(c.size) * (1.0 + 2.2 * sqrt(share))), c.at, [smoothstep(0.0, 0.08, share) * (1.0 - share) * (1.0 - share) * lerpf(0.35, 1.0, c.b), c.a, c.b, c.turn])
		k += 1
	_dust.multimesh.buffer = _dust_rows
	_dust.multimesh.visible_instance_count = k


func _draw_air(dt: float) -> void:
	for i in range(_rings.size() - 1, -1, -1):
		_rings[i].age += dt
		if _rings[i].age >= _rings[i].life: _rings.remove_at(i)
	_air.visible = not (_bodies.is_empty() and _rings.is_empty())
	if not _air.visible: return
	_air_mat.set_shader_parameter(&"sense", 1.0 if Input.is_action_pressed(&"sense") else 0.0)
	var k := 0
	for nr: int in _bodies:
		var one: Array = _bodies[nr]
		_row(_air_rows, k, Basis((one[1] as Vector3) * 0.17, Vector3.UP * 0.095, Vector3.BACK * 0.095), one[0], [one[2], nr * 0.7, 0.0, 0.0])
		k += 1
	for r in _rings:
		_row(_air_rows, k, Basis.from_scale(Vector3.ONE * float(r.size)), r.at, [r.power, 0.0, 1.0, r.age / r.life])
		k += 1
	_air.multimesh.buffer = _air_rows
	_air.multimesh.visible_instance_count = k


## One instance in the memory of a MultiMesh: three rows of the transform, then four numbers of its own.
static func _row(b: PackedFloat32Array, i: int, basis_: Basis, at: Vector3, own: Array) -> void:
	var k := i * 16
	for r in 3:
		b[k + r * 4] = basis_.x[r]
		b[k + r * 4 + 1] = basis_.y[r]
		b[k + r * 4 + 2] = basis_.z[r]
		b[k + r * 4 + 3] = at[r]
	for j in 4: b[k + 12 + j] = own[j]


## Behind the loading screen, for some pictures: one cloud, one shiver and one ring before the eye.
func show_all(at: Vector3) -> void:
	puff(at, Vector3.ZERO, 0.05)
	ring(at, 0.2, 1.0, 1.0)
	_bodies[0] = [at, Vector3.RIGHT, 1.0]
