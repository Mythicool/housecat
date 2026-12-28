class_name CatMotionFace
extends RefCounted
## Where the cat looks, and what its face says: head, eyes, lids, pupils, ears, whiskers, mouth and breath.
## Cats look in small quick turns and then hold still. The eyes go first, the head follows, the body last.

const P := preload("res://src/cat/cat_motion_poses.gd")

var m: CatMotion
var cat: Cat
var body: CatBody
var yaw := 0.0                   ## of the head against the body, + = left
var pitch := 0.0
var awake := 0.0                 ## something woke its interest: a resting cat opens its eyes
var fright := 0.0                ## 1 right after a bang .. 0
var effort := 0.0                ## out of breath, 0..1
var blink := 0.0
var purr: Node                   ## the node of the sounds, when it is there

var _yaw_v := 0.0
var _pitch_v := 0.0
var _hold := Vector2.ZERO        ## the turn that the head is holding
var _want := Vector2.ZERO        ## where the eyes want to go: yaw, pitch
var _t := 0.0
var _rng := RandomNumberGenerator.new()
var _noise_at := Vector3.ZERO
var _noise_left := 0.0
var _noise_all := 1.0
var _thing: Node3D               ## something small that moves nearby
var _thing_left := 0.0
var _scan := 0.0
var _glance := Vector2.ZERO
var _glance_left := 0.0
var _glance_in := 2.0
var _last_look := Vector3.INF
var _same_look := 0.0
var _blink_in := 3.0
var _blink_t := 9.0
var _slow := false               ## a slow blink: I like you
var _breath := 0.0
var _meow_t := 9.0
var _meow_long := 0.5
var _pupil := 0.45
var _light := 0.45
var _light_in := 0.0
var _ear := [Vector2.ZERO, Vector2.ZERO]
var _flick := Vector2(9.0, 9.0)
var _flick_in := 4.0
var _sniff := 0.0
var _near_query := PhysicsShapeQueryParameters3D.new()


func _init(of: CatMotion) -> void:
	m = of
	cat = m.cat
	body = m.body
	var s := SphereShape3D.new()
	s.radius = 1.4
	_near_query.shape = s
	_near_query.collision_mask = World.L_PROPS | World.L_HUMAN
	Bus.noise.connect(_heard)
	Bus.cat_meowed.connect(_meow)


func close() -> void:
	Bus.noise.disconnect(_heard)
	Bus.cat_meowed.disconnect(_meow)


func _heard(at: Vector3, loudness: float, _kind: StringName, source: Node) -> void:
	if source == cat: return
	var far := at.distance_to(cat.global_position)
	var strong := loudness / (0.6 + far * 0.55)
	if strong < 0.03: return
	_noise_at = at
	_noise_all = clampf(0.7 + strong * 3.0, 0.7, 3.0)
	_noise_left = _noise_all
	if strong > 0.38: fright = maxf(fright, clampf(strong * 1.3, 0.0, 1.0))


func _meow(kind: StringName, _at: Vector3) -> void:
	_meow_t = 0.0
	_meow_long = {&"ask": 0.62, &"trill": 0.35, &"hurt": 0.5, &"angry": 0.8, &"long": 1.1}.get(kind, 0.6)


# --- before the trunk is placed: where the head points ---

## Turns head and neck of the pose p. inv: from the world to the cat.
func look(dt: float, x: Transform3D, inv: Transform3D, p: PackedVector3Array) -> void:
	_t += dt
	_noise_left -= dt
	fright = move_toward(fright, 0.0, dt * 0.55)
	var amount := p[P.LOOK]
	var target: Variant = m.title_gaze if m.title_paw is Vector3 else _choose(dt, x)
	var still := cat.mode == Cat.Mode.GROUND and absf(cat.speed) < 0.3
	var quick := 13.0
	var want := Vector2(0.0, p[P.HEAD].x)
	var distance := 1.5
	if target != null:
		var d := inv * (target as Vector3) - m.rig.head_at
		distance = clampf(d.length() - 0.055, 0.23, 8.0)  # from the eye plane, just ahead of the head joint
		if d.length() > 0.05: want = Vector2(atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))
		if absf(want.x) > 2.5: want.x = 2.5 * signf(_hold.x if absf(_hold.x) > 0.2 else want.x)       # behind the cat: do not flip from side to side
	elif not still and cat.mode == Cat.Mode.GROUND:
		# the head turns first and shows where the cat will go
		var lead := cat.turn * 0.055
		if cat.wish.length_squared() > 0.04: lead = clampf(wrapf(atan2(-cat.wish.x, -cat.wish.z) - cat.yaw, -PI, PI), -1.1, 1.1) * 0.85
		want = Vector2(lead, -0.05 if cat.pose != &"sneak" else -0.10)
		quick = 17.0
	if still and target != null and _glance_left > 0.0 and m.title_paw == null: want += _glance
	want.x = clampf(want.x, -1.42, 1.42)
	want.y = clampf(want.y, -1.0, 0.85)
	_want = want
	# Smooth inverse distance, proportional to the small turn each eye makes.
	body.focus_distance = 1.0 / lerpf(1.0 / maxf(0.23, body.focus_distance), 1.0 / distance, 1.0 - exp(-25.0 * dt))
	# hold still for small changes, then go there at once
	if want.distance_to(_hold) > (0.055 if still else 0.0): _hold = want
	if m.gait.moving: yaw -= cat.turn * dt * 0.8                     # the head does not take part in the turn of the body
	var e := _hold.x - yaw
	_yaw_v += (e * quick * quick - _yaw_v * 2.0 * quick) * dt
	yaw = clampf(yaw + _yaw_v * dt, -1.6, 1.6)
	e = _hold.y - pitch
	_pitch_v += (e * quick * quick - _pitch_v * 2.0 * quick) * dt
	pitch = clampf(pitch + _pitch_v * dt, -1.1, 1.0)
	_sniff = move_toward(_sniff, 1.0 if still and target != null and (inv * (target as Vector3) - m.rig.head_at).length() < 0.24 and fposmod(_t, 5.0) < 1.6 else 0.0, dt * 4.0)
	var nod := pitch + _sniff * 0.028 * sin(_t * 27.0) + 0.10 * _meow_curve()
	var h := p[P.HEAD]
	h.y += yaw * amount.x
	h.x = lerpf(h.x, nod, amount.y)
	h.z -= yaw * amount.x * 0.16
	p[P.HEAD] = h
	# the neck goes along: up when it looks up, down and ahead when it looks at the floor
	var n := p[P.NECK]
	var a := (pitch - p[P.LOOK].z * 0.0) * amount.y
	n.x += a * 0.46 + 0.05 * absf(yaw) * amount.x - 0.35 * fright
	n.y += a * 0.52 - 0.25 * fright
	p[P.NECK] = n


## What is most interesting now? A point in the world or null.
func _choose(dt: float, x: Transform3D) -> Variant:
	awake = move_toward(awake, 0.0, dt * 0.25)
	if m.title == &"push" or m.title == &"swat":
		if m.paw_target is Vector3: return m.paw_target
	if cat.attention != null and cat.look_target != null: return cat.look_target
	if cat.mode != Cat.Mode.GROUND or cat.stalking: return cat.look_target
	var asleep := cat.pose == &"sleep"
	if _noise_left > 0.0 and not asleep and absf(cat.speed) < 1.0:
		awake = 1.0
		if _noise_all - _noise_left > 0.10: return _noise_at          # the ears are first
	if asleep: return null
	_look_for_things(dt, x)
	if _thing_left > 0.0 and is_instance_valid(_thing) and absf(cat.speed) < 0.5:
		awake = 1.0
		return _thing.global_position
	if cat.look_target == null: return null
	var to: Vector3 = cat.look_target
	# nobody moves the view: the cat looks around by itself
	var from := x.origin
	if _last_look.is_finite() and (to - from).normalized().distance_to(_last_look) < 0.02: _same_look += dt
	else:
		_same_look = 0.0
		_last_look = (to - from).normalized()
	_glance_left -= dt
	if _same_look > 1.6:
		_glance_in -= dt
		if _glance_in < 0.0:
			_glance_left = _rng.randf_range(0.7, 2.6)
			_glance_in = _glance_left + _rng.randf_range(0.8, 3.0)
			_glance = Vector2(_rng.randf_range(-0.95, 0.95), _rng.randf_range(-0.22, 0.30))
	else: _glance_left = 0.0
	return to


## Balls, mice, feet: something that moves within one jump.
func _look_for_things(dt: float, x: Transform3D) -> void:
	_thing_left -= dt
	_scan -= dt
	if _scan > 0.0: return
	_scan = 0.3
	_near_query.transform.origin = x.origin - x.basis.z * 0.7
	var best := 0.12
	for h in cat.space.intersect_shape(_near_query, 6):
		var b := h.collider as RigidBody3D
		if b == null or b == cat.holding or b.sleeping: continue
		var v := b.linear_velocity.length() + b.angular_velocity.length() * 0.03
		if v < best: continue
		best = v
		_thing = b
		_thing_left = 0.9


# --- after the trunk ---

func tick(dt: float, x: Transform3D, p: PackedVector3Array) -> void:
	var head := m.rig.head
	var ahead := head * Vector3.FORWARD
	var free := p[P.LOOK]
	# the eyes take what the head has not done yet
	var left := Vector2(_want.x * free.x - atan2(-ahead.x, -ahead.z), _want.y - asin(clampf(ahead.y, -1.0, 1.0)))
	var gaze := Vector2(clampf(-left.x, -0.34, 0.34), clampf(left.y, -0.24, 0.24)) * clampf(free.x * 1.4, 0.0, 1.0)
	body.gaze = body.gaze.lerp(gaze, 1.0 - exp(-45.0 * dt))
	_lids(dt, p)
	_eyes(dt, x)
	_ears(dt, x, p)
	_mouth(dt, p)
	_breathe(dt)
	var fear := maxf(m.mood_scared, fright)
	var bristle := clampf(maxf(maxf(fear * 1.1 - 0.25, m.mood_annoyed * 0.3 - 0.1), cat.wanted_look("puff")), 0.0, 1.0)
	body.puff = move_toward(body.puff, bristle, dt * (6.0 if bristle > body.puff and (fear > body.puff or cat.wanted_look("puff") >= 0.0) else 0.5))
	body.claws = move_toward(body.claws, m.claws_out, dt * 9.0)
	var curious := clampf(p[P.EARS].z + 0.35 * awake + 0.8 * cat.wiggle - 0.8 * fear - 0.5 * m.mood_annoyed, -1.0, 1.0)
	body.whiskers = lerpf(body.whiskers, curious + 0.16 * _sniff * sin(_t * 54.0) + 0.3 * m.acts.twitch * sin(_t * 41.0), 1.0 - exp(-16.0 * dt))


func _lids(dt: float, p: PackedVector3Array) -> void:
	var hunts := cat.stalking or m.title in [&"air", &"gather", &"swat", &"push", &"climb"]
	if not hunts: _blink_in -= dt                                       # no blink when it counts
	_blink_t += dt
	if _blink_in < 0.0:
		var fond := (m.mood_happy > 0.45 or purring() > 0.2) and absf(cat.speed) < 0.1 and fright <= 0.0
		_slow = fond and _rng.randf() < 0.45
		_blink_t = 0.0
		_blink_in = _rng.randf_range(2.5, 9.0)
	var long := 1.7 if _slow else 0.19
	var u := _blink_t / long
	blink = 0.0
	if u < 1.0: blink = smoothstep(0.0, 0.38, u) * (1.0 - smoothstep(0.52, 1.0, u)) * (0.88 if _slow else 1.0)
	var fear := maxf(m.mood_scared, fright)
	var base := p[P.FACE].x
	base = lerpf(base, minf(base, 0.02), awake * (0.0 if cat.pose == &"sleep" else 1.0))
	base += 0.14 * m.mood_happy * (1.0 if base > 0.05 else 0.4) + 0.22 * m.mood_annoyed * (1.0 - fear) + 0.10 * _light_glare() - 0.26 * fear - 0.16 * cat.wiggle
	body.lids = lerpf(body.lids, clampf(maxf(base, blink), -0.3, 1.0), 1.0 - exp(-(60.0 if blink > 0.0 and not _slow else 14.0) * dt))


## In bright light the pupil is a slit, in the dark and in excitement it is a wide circle.
func _eyes(dt: float, x: Transform3D) -> void:
	_light_in -= dt
	if _light_in < 0.0:
		_light_in = 0.25
		if World.light and "exposure" in World.light and float(World.light.get("exposure")) > 0.0:
			_light = clampf(remap(log(float(World.light.get("exposure"))), -1.3, 1.5, 0.10, 0.92), 0.06, 0.95)
			if _in_the_sun(x): _light = 0.04
	var thrill := maxf(maxf(cat.wiggle, m.mood_playful * 0.8), maxf(maxf(m.mood_scared, fright), 0.75 if cat.zooming else 0.0))
	var want := lerpf(_light, 0.96, thrill * 0.85)
	if cat.stalking or m.title == &"swat": want = maxf(want, 0.7)
	var asked := cat.wanted_look("pupil")
	if asked >= 0.0: want = asked
	_pupil = lerpf(_pupil, want, 1.0 - exp(-(5.0 if want > _pupil else 7.0) * dt))
	body.pupil = clampf(_pupil + 0.02 * sin(_t * 1.7), 0.0, 1.0)


func _in_the_sun(x: Transform3D) -> bool:
	if not "sun" in World.light or float(World.light.get("elevation")) < 3.0 or World.light.get("sun") == null: return false
	var to: Vector3 = (World.light.get("sun") as Node3D).global_basis.z
	var a := x * m.rig.head_at + Vector3.UP * 0.05
	for i in 3:
		var h := cat.ray(a, a + to * 30.0)
		if h.is_empty(): return true
		if World.surface(h.collider) != &"glass": return false
		a = h.position + to * 0.06
	return true


func _light_glare() -> float:
	return clampf((0.09 - _light) / 0.05, 0.0, 1.0)


func _ears(dt: float, x: Transform3D, p: PackedVector3Array) -> void:
	var base := Vector2(p[P.EARS].x, p[P.EARS].y)
	var fear := maxf(m.mood_scared, fright)
	base.x += 0.35 * awake - 0.75 * m.mood_annoyed - 0.35 * fear + 0.25 * m.mood_playful
	base.y += -0.42 * m.mood_annoyed - 0.95 * fear + 0.12 * awake
	_flick_in -= dt
	_flick += Vector2(dt, dt)
	if _flick_in < 0.0:
		_flick_in = _rng.randf_range(2.5, 9.0)
		if _rng.randf() < 0.5: _flick.x = 0.0
		else: _flick.y = 0.0
	var sound := 0.0
	if _noise_left > 0.0:
		var d := m.rig.head.inverse() * (x.basis.inverse() * (_noise_at - x * m.rig.head_at))
		sound = atan2(d.x, -d.z)                                     # + = to the right of the nose
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var e := base
		if _noise_left > 0.0:
			var off := absf(wrapf(sound - side * 0.5, -PI, PI))          # 0 = right before this ear
			e.x = lerpf(e.x, clampf(1.0 - off * 0.85, -1.0, 1.0), 0.9 * (1.0 - fear * 0.5))
			e.y = maxf(e.y, 0.25 - fear)
		else: e.x += 0.16 * sin(_t * 0.37 + i * 2.0) + 0.10 * sin(_t * 0.91 + i)
		var f := _flick[i]
		if f < 0.16: e += Vector2(-0.55, -0.35) * sin(PI * f / 0.16)
		e.y -= m.acts.folds[i]
		e.x -= 0.5 * m.acts.folds[i]
		e += Vector2(0.4, -0.2) * (m.acts.twitch * sin(_t * (37.0 + 6.0 * i)))
		e = e.clamp(-Vector2.ONE, Vector2.ONE)
		_ear[i] = (_ear[i] as Vector2).lerp(e, 1.0 - exp(-20.0 * dt))
	body.ear_l = _ear[0]
	body.ear_r = _ear[1]


func _meow_curve() -> float:
	var u := _meow_t / _meow_long
	return smoothstep(0.0, 0.22, u) * (1.0 - smoothstep(0.55, 1.0, u)) if u < 1.0 else 0.0


func _mouth(dt: float, p: PackedVector3Array) -> void:
	_meow_t += dt
	var talk := _meow_curve()
	var hiss := clampf(m.mood_scared * m.mood_annoyed * 2.0 - 0.6, 0.0, 1.0)
	var grip := 0.16 if is_instance_valid(cat.holding) else 0.0
	body.jaw = clampf(maxf(maxf(maxf(p[P.FACE].y, talk * 0.42), maxf(hiss * 0.6, grip)), cat.wanted_look("jaw")), 0.0, 1.0)
	body.tongue = clampf(p[P.FACE].z, 0.0, 1.0)


func purring() -> float:
	return float(purr.get("purring")) if is_instance_valid(purr) else m.purr


## 25 breaths a minute at rest, slower in sleep, fast after a run.
func _breathe(dt: float) -> void:
	var v := absf(cat.speed)
	effort = clampf(effort + dt * (0.10 * smoothstep(2.5, 5.0, v) - 0.055 * (1.0 - smoothstep(0.5, 2.5, v))), 0.0, 1.0)
	var rate := lerpf(0.33 if cat.pose == &"sleep" else 0.42, 1.9, effort) + 0.6 * fright
	_breath = fposmod(_breath + rate * dt, 1.0)
	var b := smoothstep(0.0, 0.42, _breath) * (1.0 - smoothstep(0.46, 0.98, _breath))
	body.breath = clampf(maxf(b * lerpf(0.72, 1.0, effort) + purring() * 0.10 * sin(_t * 157.0), cat.wanted_look("breath")), 0.0, 1.0)
