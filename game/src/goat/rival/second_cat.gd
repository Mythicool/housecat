class_name SecondCat
extends Node3D
## Another cat that walks, jumps, sits, washes and puts on a face exactly like the first one, for whoever needs one: Maple and Socks (GardenRivals), a spare life, the cat in the mirror.
## It is never the cat of the game: no keys, no body in the physics, Robin does not hear it, World.cat stays what it is. Whoever makes one tells it what to do.
##
##   var c := SecondCat.make(World.stage, &"smokey", 1 << 15)      a copy of the cat of the player as it looks right now, seen on this picture layer. Ready in the same picture
##   var snap := SecondCat.snapshot(body)      how any CatBody looks now: place, bones, face. body: World.cat.get_meta("body") or c.body. Can be kept, also many of them
##   c.apply_pose(snap)                        shows exactly that and holds still. Call it in every picture for a film. at: another place than that of the snapshot
##   c.wake(0.6)                               from the shown pose it goes on with a life of its own, the body finds its way in 0.6 s. It stands where the snapshot was
##   c.set_active(false)                       not drawn, no script, hears nothing. true: it goes on
##   c.release()                               done with it. The next make() takes it again, so nothing is built twice
##
## While it lives by itself:
##   c.put(at, yaw)            is there at once              c.go([a, b, c], 1.2)    walks this way, metres per second. Signal arrived
##   c.jump_to(place)          signal landed                 c.turn_to(yaw)          turns on the spot
##   c.act(&"groom")           a pose until act(&""): sit loaf lie side curl groom stalk rub knead stretch ... (CatMotionPoses), and arch: the back of an angry cat
##   c.look_to(place or node or null)                        c.paw(place or null)    a front paw goes there, also while it sits
##   c.mood(happy, scared, annoyed)                          c.hiss(0.9)   c.speak(0.9)   only the face, the sound is yours
##   c.ground                  func(x, z) -> float: the floor there. Without it (Callable()) rays find the floor of the house

signal arrived
signal landed(at: Vector3)
signal stepped(at: Vector3, strength: float)               ## a front and a hind paw have come down there, on one side

const FACE: Array[StringName] = [&"pupil", &"lids", &"wink", &"gaze", &"jaw", &"tongue", &"ear_l", &"ear_r", &"whiskers", &"claws", &"puff", &"wet", &"powder", &"breath"]

static var _pool: Array[SecondCat] = []

var look: StringName = &"smokey"
var body: RivalBody
var cat: StandIn                 ## its values may be read as those of the real cat, but places in it are divided by "big"
var motion: SecondMotion
var big := 1.0                   ## who changes it changes cat.size, too
var at := Vector3.ZERO           ## between the paws, in the house
var yaw := 0.0
var speed := 0.0
var ground := Callable():
	set(v):
		ground = v
		cat.floor_of = v
var is_on := false
var is_puppet := false           ## it shows what apply_pose says
var cost_usec := 0
var _way := PackedVector3Array()
var _next := 0
var _pace := 1.0
var _face := INF                 ## where it turns when it does not go
var _act: StringName = &""
var _arc: CatArc
var _fly := -1.0                 ## seconds in the air, < 0: on its paws
var _gather := 0.0               ## seconds of the crouch before a jump
var _look: Variant = null
var _hiss := 0.0
var _beat := 0


static func make(under: Node, how: StringName = &"smokey", seen := 1, casts := 0) -> SecondCat:
	var c: SecondCat
	for i in range(_pool.size() - 1, -1, -1):
		if not is_instance_valid(_pool[i]): _pool.remove_at(i)
		elif c == null and _pool[i].look == how: c = _pool.pop_at(i)
	if c == null: c = SecondCat.new(how, seen, casts if casts else seen)
	elif c.body.seen != seen or c.body.casts != (casts if casts else seen):
		c.body.seen = seen
		c.body.casts = casts if casts else seen
		c.body._layers()
	if c.get_parent() == null: under.add_child(c)
	elif c.get_parent() != under: c.reparent(under)
	if how == &"smokey": c.body.dress()
	c._reset()
	c.set_active(true)
	return c


func _init(how: StringName = &"smokey", seen := 1, casts := 1) -> void:
	name = "SecondCat"
	look = how
	top_level = true
	process_priority = -10       # before its motion (-5) and its body (0), as the real one
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	body = RivalBody.new()
	body.name = "Body"
	body.look = how
	body.seen = seen
	body.casts = casts
	cat = StandIn.new()
	motion = SecondMotion.new()
	motion.name = "Motion"
	motion.cat = cat
	motion.body = body
	for n: Node in [body, cat, motion]: add_child(n)
	_arched()


## Nothing of the last use is left.
func _reset() -> void:
	ground = Callable()
	mood(0.4, 0.0, 0.0)
	cat._looks.clear()
	_look = null
	_hiss = 0.0
	is_puppet = false
	motion.process_mode = Node.PROCESS_MODE_INHERIT          # it may have come back as a puppet
	body.wet = 0.0
	body.powder = 0.0
	put(at, yaw)


func release() -> void:
	park()
	for s: Signal in [arrived, landed, stepped]: for c: Dictionary in s.get_connections(): s.disconnect(c.callable)
	if not _pool.has(self): _pool.append(self)


## Between visits only. A brief pause off camera keeps the buffers warm.
func park() -> void:
	set_active(false)
	body.bind_meshes(false)


func set_active(on: bool) -> void:
	if on: body.bind_meshes(true)
	is_on = on
	visible = on
	body.visible = on            # the bell is a top level node, it asks its own parent
	process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED


# =====================================================================  as a puppet

static func snapshot(of: CatBody) -> Dictionary:
	var bones: Array[Transform3D] = []
	for i in of.skel.get_bone_count(): bones.append(of.skel.get_bone_pose(i))
	var face := []
	for n in FACE: face.append(of.get(n))
	var p := of.get_parent() as Node3D
	return {"at": (p.get_global_transform_interpolated() * of.transform if p and not of.top_level else of.global_transform).orthonormalized(), "bones": bones, "face": face}


func apply_pose(snap: Dictionary, where: Variant = null) -> void:
	is_puppet = true
	motion.process_mode = Node.PROCESS_MODE_DISABLED
	var x: Transform3D = where if where is Transform3D else snap.at
	at = x.origin
	yaw = x.basis.get_euler().y
	body.global_transform = Transform3D(x.basis.orthonormalized() * Basis.from_scale(Vector3.ONE * big), x.origin)
	for i in body.skel.get_bone_count(): body.skel.set_bone_pose(i, snap.bones[i])
	for i in FACE.size(): body.set(FACE[i], snap.face[i])


func wake(seconds := 0.6) -> void:
	if not is_puppet: return
	is_puppet = false
	var was := body.global_transform.orthonormalized() * body.skel.get_bone_pose(0)
	was.origin = body.global_transform * body.skel.get_bone_pose(0).origin
	put(at, yaw)
	motion.process_mode = Node.PROCESS_MODE_INHERIT
	motion.take_over(Transform3D(was.basis.orthonormalized(), was.origin / big), Transform3D(Basis(Vector3.UP, yaw), at / big), seconds)


# =====================================================================  what it does

func put(where: Vector3, to_yaw: float) -> void:
	at = where
	yaw = to_yaw
	stop()
	cat.recover = 0.0
	motion._fresh = true
	_write(0.0)


func stop() -> void:
	_way.clear()
	_next = 0
	_face = INF
	_fly = -1.0
	_gather = 0.0
	_act = &""
	speed = 0.0
	cat.mode = Cat.Mode.GROUND
	cat.jump = {}
	cat.air_left = 0.0
	cat.velocity = Vector3.ZERO
	paw(null)


func go(way: Array, pace := 1.0) -> void:
	_way = PackedVector3Array(way)
	_next = 0
	_pace = pace
	_act = &""
	_face = INF


func goes() -> bool: return _next < _way.size() or _fly >= 0.0 or _gather > 0.0


## Metres that are left of the way.
func left() -> float:
	var sum := 0.0
	var p := at
	for i in range(_next, _way.size()):
		sum += Vector2(_way[i].x - p.x, _way[i].z - p.z).length()
		p = _way[i]
	return sum


## Places of the way that it has passed, and another pace for the rest of it.
func passed() -> int: return _next
func hurry(pace: float) -> void: _pace = pace


func turn_to(to_yaw: float) -> void: _face = to_yaw


## clear: how much higher than the higher end it flies. crouch: seconds before the paws leave the floor.
func jump_to(to: Vector3, clear := 0.12, crouch := 0.34) -> void:
	_way.clear()
	_next = 0
	_act = &""
	speed = 0.0
	_arc = CatArc.make(at, to, clear)
	_gather = crouch
	_fly = -1.0
	var d := to - at
	if Vector2(d.x, d.z).length() > 0.08: _face = atan2(-d.x, -d.z)
	cat.mode = Cat.Mode.LEAP
	cat.jump = {"kind": &"up" if d.y > 0.2 else (&"down" if d.y < -0.2 else &"level"), "from": at / big, "to": to / big, "t": 0.0, "height": 0.0, "time": 0.0, "ready": 0.0, "crouch": crouch}


func act(pose: StringName) -> void: _act = pose
func look_to(what: Variant) -> void: _look = what


func mood(happy: float, scared: float, annoyed: float) -> void:
	motion.mood_happy = happy
	motion.mood_scared = scared
	motion.mood_annoyed = annoyed


## A front paw reaches for a place. swat: it strikes through it once.
func paw(where: Variant, swat := false) -> void:
	motion.paw_target = (where as Vector3) / big if where is Vector3 else null
	cat.gesture = &"" if where == null else (&"swat" if swat else &"push")


func hiss(seconds := 0.9) -> void: _hiss = seconds
func speak(long := 0.9) -> void: motion.calls(long)


## The nose, in the house.
func nose() -> Vector3: return motion.head_at() * big + Basis(Vector3.UP, yaw) * Vector3(0.0, 0.0, -0.09)


# =====================================================================  every picture

func _process(delta: float) -> void:
	var t0 := Time.get_ticks_usec()
	var dt := clampf(delta, 0.0004, 0.05)
	if not is_puppet:
		if _gather > 0.0 or _fly >= 0.0: _leap(dt)
		else: _walk(dt)
		_write(dt)
	cost_usec = Time.get_ticks_usec() - t0


func _walk(dt: float) -> void:
	var top := 0.0
	var face := _face
	var goal := Vector3.ZERO
	while _next < _way.size():
		goal = _way[_next] - at
		goal.y = 0.0
		var last := _next == _way.size() - 1
		if goal.length() > (0.05 if last else 0.28): break
		_next += 1
		if last:
			arrived.emit()
			if goes(): return
	if _next < _way.size():
		face = atan2(-goal.x, -goal.z)
		top = minf(_pace, sqrt(5.0 * left()) + 0.10)
		cat.wish = goal.normalized() * clampf(_pace / 2.5, 0.3, 1.0)
	else: cat.wish = Vector3.ZERO
	var off := angle_difference(yaw, face) if face != INF else 0.0
	if top > 0.0: top *= clampf(1.25 - absf(off) * 0.85, 0.10, 1.0)
	speed = move_toward(speed, top, dt * (3.4 if top > speed else 6.0))
	var most := lerpf(3.6, 6.0, clampf(speed / 2.0, 0.0, 1.0))
	var w := clampf(off * 7.0, -most, most)
	if absf(off) < 0.02 and top <= 0.0: w = 0.0
	cat.turn = move_toward(cat.turn, w, dt * 40.0)
	yaw = wrapf(yaw + cat.turn * dt, -PI, PI)
	at += Vector3(-sin(yaw), 0.0, -cos(yaw)) * speed * dt
	var y := _floor(at)
	at.y = y if absf(at.y - y) > 0.25 or dt == 0.0 else lerpf(at.y, y, 1.0 - exp(-18.0 * dt))
	cat.velocity = Vector3(-sin(yaw), 0.0, -cos(yaw)) * speed / big
	if cat.recover > 0.0: cat.recover = maxf(cat.recover - dt / 0.22, 0.0)


func _leap(dt: float) -> void:
	cat.wish = Vector3.ZERO
	if _face != INF: yaw = rotate_toward(yaw, _face, (9.0 if _fly < 0.0 else 12.0) * dt)
	cat.turn = 0.0
	if _fly < 0.0:
		_gather -= dt
		cat.jump.ready = clampf(1.0 - _gather / float(cat.jump.crouch), 0.0, 1.0)
		if _gather > 0.0: return
		_gather = 0.0
		_fly = 0.0
		_arc = CatArc.make(at, _arc.to, _arc.height - maxf(_arc.to.y - _arc.from.y, 0.0))
		cat.jump.merge({"height": _arc.height / big, "time": _arc.time, "from": at / big}, true)
	_fly += dt
	var u := _fly / _arc.time
	if u >= 1.0:
		at = _arc.to
		var hit := -_arc.velocity(_arc.time).y
		_fly = -1.0
		cat.mode = Cat.Mode.GROUND
		cat.jump = {}
		cat.air_left = 0.0
		cat.velocity = Vector3.ZERO
		cat.recover = 1.0
		cat.landed.emit(hit / big, maxf(_arc.from.y - at.y, 0.0))
		landed.emit(at)
		return
	at = _arc.at(_fly)
	cat.velocity = _arc.velocity(_fly) / big
	cat.jump.t = maxf(u, 0.001)
	cat.air_left = _arc.time - _fly


func _floor(p: Vector3) -> float:
	if ground.is_valid(): return float(ground.call(p.x, p.z))
	var h := cat.ray((p + Vector3.UP * 0.25) / big, (p + Vector3.DOWN * 0.6) / big)
	return (h.position as Vector3).y * big if not h.is_empty() else p.y


## What the motion reads, and where the body is drawn.
func _write(dt: float) -> void:
	var x := Basis(Vector3.UP, yaw)
	cat.global_transform = Transform3D(x, at / big)
	body.global_transform = Transform3D(x * Basis.from_scale(Vector3.ONE * big), at)
	cat.yaw = yaw
	cat.speed = speed / big
	var v := cat.speed
	var way := v + absf(cat.turn) * 0.045
	if way > 0.05 and cat.mode == Cat.Mode.GROUND:
		cat.stride = fposmod(cat.stride + way * dt / CatGround.stride_length(v), 1.0)
		var beat := int(cat.stride * 2.0)
		if beat != _beat:
			_beat = beat
			if v > 0.1: stepped.emit(at + x * Vector3(0.034 if beat == 0 else -0.034, 0.0, 0.0) * big, clampf(v / 5.0, 0.05, 1.0))
	cat.draw_stride = cat.stride
	if cat.mode == Cat.Mode.GROUND:
		var d := x * Vector3(0.0, 0.0, -0.12 * big)
		var slope := atan2(_floor(at + d) - _floor(at - d), 0.24 * big) if ground.is_valid() and v > 0.02 else 0.0
		cat.tilt = lerpf(cat.tilt, clampf(slope, -0.6, 0.6), 1.0 - exp(-9.0 * dt))
	cat.draw_tilt = cat.tilt
	var p := _pose()
	cat.pose_time += dt
	if p != cat.pose:
		cat.pose = p
		cat.pose_time = 0.0
	cat.stalking = p == &"stalk"
	var eye: Variant = null
	if _look is Node3D: eye = (_look as Node3D).global_position + Vector3.UP * 0.2 if is_instance_valid(_look) else null
	elif _look is Vector3: eye = _look
	if cat.mode == Cat.Mode.LEAP: eye = _arc.to
	cat.look_target = (eye as Vector3) / big if eye != null else null
	cat.attention = cat.look_target
	_hiss -= dt
	if _hiss > 0.0: cat.look(&"hiss", {"jaw": 0.62, "puff": 0.9, "pupil": 0.9})
	elif cat._looks.has(&"hiss"): cat.look(&"hiss", {})


func _pose() -> StringName:
	if cat.mode == Cat.Mode.LEAP: return &"jump"
	var v := cat.speed
	if cat.recover > 0.0 and v < 1.2: return &"land"
	if v < 0.06 and absf(cat.turn) < 0.5: return _act if _act != &"" else (cat.gesture if cat.gesture != &"" else &"stand")
	if _act == &"sneak": return _act
	if v > (2.7 if cat.pose == &"run" else 3.0): return &"run"
	return &"trot" if v > (1.05 if cat.pose == &"trot" or cat.pose == &"run" else 1.25) else &"walk"


## The back of an angry cat, side on: it is not in the list of Smokey. Registered here, because the file of the poses belongs to somebody else.
static func _arched() -> void:
	const P := preload("res://src/cat/cat_motion_poses.gd")
	if P.has(&"arch"): return
	P._pose(&"arch", &"stand", {"hips": [0, 214, 104], "turn": [16, 0, 0], "low": [-25, 0, 0], "high": [-27, 0, 0], "neck": [22, 4, 0], "head": [-6, 0, 0], "hind": [30, 0, 92], "front": [28, 0, -72],
		"tail_up": [62, 74, 40], "tail_side": [0, 8, 30], "ears": [-0.8, -0.75, 0.5], "bend": [0.0, 0.0, 0], "look": [1, 0.7, 0]})
