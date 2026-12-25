class_name CatSqueeze
extends Node
## A cat is a liquid (node "Squeeze" of the cat, Cat.Mode.SQUEEZE). Hold "sneak" and walk against a shut door: it gets flat like a rug, flows under the leaf, the paws first and the tail last,
## and pops up again on the other side. A lock is no reason not to.
## Let go of the stick on the way and it stays there: head and paws in one room, the rest in the other. The same direction goes on, the other one goes back, left and right swim along the door.
## jump and flop end it in a moment. When somebody wants to open the door, the cat hurries out.
##
## The cat is moved here on one line through the door and nothing of the physics has a say until it is out again. The shaders draw it (shaders/cat/flow.gdshaderinc), this file tells them where the gap is.
##   cat.squeeze    door (null: it is not under one), at (metres from the leaf to the middle of the cat, + = beyond it), is_half(), out(how), let_go() (at once, on the nearer side)
##   began(door)    halfway(door): it lies still in the middle    ended(door, through)
## Others who want a flat cat or a long arm (src/goat/doors/paw_search.gd) set reacher, press, gap_at and arm, and call show().

signal began(door: Door)
signal halfway(door: Door)
signal ended(door: Door, through: bool)

const P := preload("res://src/cat/cat_motion_poses.gd")
const REACH := 0.37              ## from the middle of the leaf to the middle of a cat that stands before it
const START := 0.29              ## it is out of the gap on the old side
const END := 0.45                ## and on the new one, with the tip of the tail
const STAYS := 0.17              ## between - and + this it can lie still
const HALF := 0.06               ## so far it gets when there is no room behind the door, or only snow
const FAST := 0.8                ## metres per second in the gap
const EDGE := 0.13               ## the frame of the door is this far away
const THIN := 0.010              ## so thin it is below the leaf
const WAIT := 0.09               ## seconds of pushing until it begins
const BIG := 0.085               ## the smallest side of a thing that does not come along in the mouth

var cat: Cat
var door: Door
var way := Vector3.FORWARD       ## through the door
var at := 0.0
var v := 0.0
var time := 0.0
var still := 0.0                 ## seconds that it has not moved
var turned_back := false         ## there is no room behind this door
var passed := 0                  ## for the tests

# --- what is drawn, see flow.gdshaderinc ---
var behind := 0.0                ## how flat the part before the door is, and the part beyond it
var beyond := 0.0
var press := 0.0                 ## how much the gap presses
var gap_at := 0.0                ## its place in the space of the cat
var longer := 0.0
var sill := Vector3.ZERO         ## the board below the leaf in the space of the cat, as in the shader
var arm := Vector4.ZERO          ## a paw that is pulled out, w: 1 right, -1 left
var arch := 0.0
var reacher := Callable()        ## func(goal, free, dt) -> void: the pose "reach"

var _goes := &""                 ## how it wants to leave: jump flop hurry
var _key := Vector2.UP           ## where the stick pointed when it began
var _along := 0.0                ## metres from the hinge
var _lane := 0.0
var _y := 0.0
var _pushed := 0.0
var _most := END
var _told := false
var _behind_v := 0.0
var _beyond_v := 0.0
var _shown := false
var _shiver := -1.0
var _mats: Array[ShaderMaterial] = []
var _step := 0.0
var _sound := 0.0
var _q := PhysicsShapeQueryParameters3D.new()


func _init(of: Cat) -> void:
	cat = of
	name = "Squeeze"
	process_priority = -4                        # after the motion, before the body
	var s := SphereShape3D.new()
	s.radius = Cat.RADIUS - 0.008
	_q.shape = s
	_q.collision_mask = World.SOLID
	Bus.spells_end.connect(func(why: StringName) -> void: if why != &"carried": let_go())


func is_half() -> bool: return door != null and still > 0.25 and absf(at) < STAYS + 0.02


## In every tick, before the body moves: does it begin? And has somebody else taken the cat?
func check(dt: float) -> void:
	if door:
		if cat.mode != Cat.Mode.SQUEEZE or not is_instance_valid(door): _over(false)
		return
	if not cat.sneaking or cat.mode != Cat.Mode.GROUND or cat.wish.length() < 0.3 or cat.acts.is_busy() or cat.bite.on or cat.locked:
		_pushed = 0.0
		return
	var d := before()
	_pushed = _pushed + dt if d else 0.0
	if _pushed > WAIT: start(d)


## The shut door that the cat walks against, or null.
func before(far := REACH) -> Door:
	var h := World.house as House
	if h == null: return null
	for d: Door in h.doors.values():
		if not d.is_shut() or d.is_held(): continue
		var p := d.beside(cat.global_position)
		if absf(p.y) > far or p.x < 0.02 or p.x > d.wide - 0.02 or absf(cat.global_position.y - d.global_position.y) > 0.12: continue
		var to := d.into() * (-signf(p.y))
		if (cat.wish if cat.wish != Vector3.ZERO else cat.ahead()).normalized().dot(to) > 0.6: return d
	return null


func start(d: Door) -> void:
	var p := d.beside(cat.global_position)
	door = d
	way = d.into() * (-signf(p.y))
	at = -absf(p.y)
	v = 0.0
	time = 0.0
	still = 0.0
	turned_back = false
	_goes = &""
	_along = p.x
	_lane = clampf(p.x, EDGE, d.wide - EDGE)
	_y = cat.global_position.y
	_key = cat.stick.normalized() if cat.stick.length() > 0.2 else Vector2(0, 1)
	_told = false
	_sound = 0.0
	_most = END if _is_free() else HALF
	turned_back = _most == HALF
	cat.acts.stop()
	cat.ground_move.end_slide()
	cat.ground_move.halt()
	cat.finder.forget()
	cat.jump = {}
	cat.at_edge = false
	cat.lift = 0.0
	cat.mode = Cat.Mode.SQUEEZE
	d.hold(&"cat")
	_leave_big_things()
	Sfx.play(&"ball_skin", cat.global_position, -5.0, 1.15)
	Sfx.play(&"cloth", cat.global_position, 2.0, 0.8)
	Bus.cat_did.emit(&"squeeze", d)
	began.emit(d)


## Is there a floor and room for a cat behind the door? The two sides beside the lane count too.
func _is_free() -> bool:
	if Plan.room_at(door.place(_lane, 0.0) + way * 0.5) == &"outside": return false
	_q.exclude = [door.get_rid()]
	for off: float in [0.0, 0.10, -0.10, 0.22, -0.22]:
		var x := _lane + off
		if x < EDGE or x > door.wide - EDGE: continue
		var free := true
		for far: float in [0.24, END]:
			var p := _place(x, far)
			var low := cat.ray(p + Vector3.UP * 0.12, p + Vector3.DOWN * 0.08)
			if low.is_empty() or (low.normal as Vector3).y < 0.8:
				free = false
				break
			_q.transform.origin = (low.position as Vector3) + Vector3.UP * (Cat.RADIUS + 0.004)
			if not cat.space.intersect_shape(_q, 1).is_empty(): free = false
		if free:
			_lane = x
			return true
	return false


## The place on the line of the cat, so many metres beyond the leaf.
func _place(along: float, far: float) -> Vector3:
	var p := door.place(along, 0.0) + way * far
	return Vector3(p.x, _y, p.z)


func _leave_big_things() -> void:
	var p := cat.holding as Prop if is_instance_valid(cat.holding) else null
	if p == null: return
	var b := p.look.box.size
	if minf(b.x, minf(b.y, b.z)) < BIG: return
	var m := cat.get_node_or_null(^"Mouth") as CatMouth
	if m: m.drop()
	Bus.thought.emit("The cat fits. The rest does not.", 2.5)


# =====================================================================  the way through

func tick(dt: float) -> void:
	time += dt
	if door.wants_open() and _goes == &"": _goes = &"hurry"
	var go := _wanted()
	var fast := FAST * (1.5 if cat.zooming else 1.25 if cat.running else 1.0) * clampf(cat.full_pace(), 0.6, 1.3)
	var goal := go * fast * lerpf(0.30, 1.0, smoothstep(0.04, 0.24, time))
	if go == 0.0 and absf(at) > STAYS: goal = signf(at) * fast                          # only in the middle it can lie still
	if at > _most and goal > 0.0: goal = 0.0
	v = move_toward(v, goal, (9.0 if goal != 0.0 else 14.0) * dt)
	at += v * dt
	if turned_back and at >= _most - 0.004:
		still += dt
		if still > 0.9 or go < 0.0:                       # a look, and that was enough
			_goes = &"back"
			if not _told: Bus.thought.emit("No. Too cold." if _is_outside() else "Full. Try again later.", 2.5)
			_told = true
	elif absf(v) < 0.03 and go == 0.0: still += dt
	else: still = 0.0
	if still > 0.4 and not _told and is_half():
		_told = true
		halfway.emit(door)
		Bus.trick.emit(&"half_in", "Half in, half out", 15, cat.global_position)
	_swim(dt)
	_y = lerpf(_y, _floor(), 1.0 - exp(-dt * 14.0))
	cat.yaw = rotate_toward(cat.yaw, atan2(-way.x, -way.z), 12.0 * dt)
	cat.global_transform = Transform3D(Basis(Vector3.UP, cat.yaw), _place(_along, at))
	cat.velocity = way * v
	cat.speed = v
	cat.side = 0.0
	cat.turn = 0.0
	cat.skid = 0.0
	cat.crouch = 1.0
	cat.recover = 0.0
	_step = fposmod(_step + absf(v) * dt / 0.24, 1.0)
	_squish(dt)
	if at >= END: _arrive(true)
	elif at <= -START and v <= 0.0 and time > 0.15: _arrive(false)


func _is_outside() -> bool: return Plan.room_at(door.place(_lane, 0.0) + way * 0.5) == &"outside"


## 1 on, -1 back, 0 nothing. The stick counts from the side to which it pointed at the beginning, or simply ahead and back: nobody has to think about where the eye is now.
func _wanted() -> float:
	match _goes:
		&"back": return -1.0
		&"jump", &"hurry", &"flop": return -1.0 if turned_back or at < -STAYS else 1.0
	var s := cat.stick
	if s.length() < 0.25: return 0.0
	var on := s.normalized().dot(_key)
	if absf(on) < 0.5: on = s.normalized().y
	return signf(on) * minf(s.length() + 0.15, 1.0) if absf(on) > 0.4 else 0.0


## To the sides, along the door.
func _swim(dt: float) -> void:
	var across := door.pose_at(0.0).basis.x
	var side := cat.stick.x if absf(_key.y) > 0.7 and absf(cat.stick.x) > 0.4 and absf(at) < STAYS + 0.05 and _goes == &"" else 0.0
	_lane = clampf(_lane + side * signf(across.dot(cat.global_basis.x)) * 0.28 * dt, EDGE, door.wide - EDGE)
	_along = move_toward(_along, _lane, 0.45 * dt)


func _floor() -> float:
	var p := _place(_along, at)
	var from := Vector3(p.x, door.global_position.y + 0.16, p.z)
	if absf(at) < 0.05: return door.global_position.y
	var h := cat.ray(from, from + Vector3.DOWN * 0.28)
	return float(h.position.y) if not h.is_empty() else door.global_position.y


## Fur on wood, and something wet that does not exist.
func _squish(dt: float) -> void:
	_sound -= absf(v) * dt
	if _sound > 0.0 or absf(v) < 0.1: return
	_sound = 0.17
	Sfx.play(&"ball_skin", cat.global_position, -13.0, randf_range(1.3, 1.7))


# =====================================================================  the end

## Ends it in a moment: jump, flop, or somebody opens the door.
func out(how: StringName) -> void:
	if door: _goes = how


func _arrive(through: bool) -> void:
	var how := _goes
	var d := door
	var p := cat.global_position
	var fast := v
	cat.global_position = Vector3(p.x, _floor(), p.z)
	cat.mode = Cat.Mode.GROUND
	cat.crouch = 0.6
	_over(through)
	cat.ground_move.start_with(way * clampf(fast, -0.8, 0.8))
	if through:
		passed += 1
		_shiver = 0.0
		Sfx.play(&"cork_plop", cat.global_position, -7.0, 1.25)
		Bus.trick.emit(&"liquid", "Liquid. Locks are for solids" if d.locked else "Liquid", 30, cat.global_position)
		Bus.cat_did.emit(&"squeezed", d)
	if how == &"flop": cat.flop()
	elif how == &"jump" and through: cat.leap.pop(way * 0.9)


## At once, wherever it is: the cat stands on the nearer side. For everybody who takes the cat away from here (a throw, no bones, the end of all spells).
func let_go() -> void:
	if door == null: return
	var far := -START - 0.02 if at < 0.0 or turned_back else 0.34
	if cat.mode == Cat.Mode.SQUEEZE:
		at = far
		cat.global_transform = Transform3D(Basis(Vector3.UP, atan2(-way.x, -way.z)), _place(_lane, far))
		cat.global_position.y = _floor()
		cat.yaw = atan2(-way.x, -way.z)
		cat.mode = Cat.Mode.GROUND
		cat.ground_move.halt()
		cat.reset_physics_interpolation()
	_over(far > 0.0)


func _over(through: bool) -> void:
	var d := door
	door = null
	v = 0.0
	_pushed = 0.0
	if is_instance_valid(d): d.release(&"cat")
	ended.emit(d if is_instance_valid(d) else null, through)


# =====================================================================  what is drawn

## Where the head looks to: with the eye of the player, as soon as it is out.
func looks_at() -> Variant:
	if at < 0.02: return null
	var look := cat.view_dir()
	return cat.global_position + Vector3.UP * 0.15 + (look if look.dot(way) > -0.2 else way) * 2.0


## The same as in the shader, for a place in the space of the cat: what hangs in the mouth goes under the door too.
func sink(p: Vector3, on_head := 0.0) -> Vector3:
	if not _shown: return p
	if arm.w != 0.0 and on_head == 0.0 and p.x * arm.w > 0.0 and p.z < -0.02: p += Vector3(arm.x, arm.y, arm.z)
	return Vector3(p.x, p.y * high_at(p.z, on_head) + sill.x * smoothstep(sill.z + 0.03, sill.z * 0.68, absf(p.z - sill.y)), p.z)


func high_at(z: float, on_head := 0.0) -> float:
	var k := 1.0 - lerpf(behind, beyond, smoothstep(0.03, -0.03, z - gap_at)) * lerpf(0.66, 0.42, on_head)
	var d := clampf((absf(z - gap_at) - 0.02) / 0.135, 0.0, 1.0)
	return lerpf(THIN / 0.11, k, lerpf(1.0, sqrt(d * (2.0 - d)), press))


func _process(dt: float) -> void:
	if door == null and not _shown and _shiver < 0.0: return
	dt = clampf(dt, 0.0005, 0.05)
	if door: _flatten(dt)
	elif not reacher.is_valid(): _pop_up(dt)
	_shiver_bones(dt)
	show()


## The place of the leaf follows the picture and not the tick, or the gap would tremble.
func _flatten(dt: float) -> void:
	var x := cat.get_global_transform_interpolated()
	gap_at = -(door.place(_along, 0.0) - x.origin).dot(-x.basis.z)
	sill_from(door, x, way)
	var calm := smoothstep(0.15, 0.5, still)
	var k := 1.0 - exp(-dt * 16.0)
	press = lerpf(press, smoothstep(0.0, 0.12, time), 1.0 - exp(-dt * 30.0))
	behind = lerpf(behind, lerpf(1.0, 0.30, calm), k)
	beyond = lerpf(beyond, lerpf(lerpf(1.0, 0.10, smoothstep(-0.05, 0.24, at)), 0.12, calm), k)
	longer = lerpf(longer, 0.035, k)
	_behind_v = 0.0
	_beyond_v = 0.0


## Where the board of this door lies, for a cat that stands at x and looks along to_.
func sill_from(d: Door, x: Transform3D, to_: Vector3) -> void:
	var middle := gap_at + (Shell.HALF - Door.THICK * 0.5 + 0.001) * signf(d.into().dot(to_))
	sill = Vector3(maxf(d.global_position.y + d.sill - x.origin.y, 0.0), middle, 0.15 if d.title == &"front" else 0.08)


## Out: a spring that swings over once, so the cat is a little too tall for a moment.
func _pop_up(dt: float) -> void:
	for i in 2:
		_behind_v += (-behind * 760.0 - _behind_v * 19.0) * dt * 0.5
		_beyond_v += (-beyond * 760.0 - _beyond_v * 19.0) * dt * 0.5
		behind += _behind_v * dt * 0.5
		beyond += _beyond_v * dt * 0.5
	press = move_toward(press, 0.0, dt * 9.0)
	sill.x = move_toward(sill.x, 0.0, dt * 0.12)
	longer = move_toward(longer, 0.0, dt * 0.4)
	arm = arm.lerp(Vector4(0, 0, 0, arm.w), 1.0 - exp(-dt * 14.0))
	if absf(behind) + absf(beyond) < 0.01 and absf(_behind_v) + absf(_beyond_v) < 0.15 and press <= 0.0:
		behind = 0.0
		beyond = 0.0
		longer = 0.0
		arch = 0.0
		sill = Vector3.ZERO
		arm = Vector4.ZERO


## Hands the numbers to every material of the cat. The bell hangs below a flat cat, nobody sees it.
func show() -> void:
	var body := cat.get_meta(&"body") as CatBody if cat.has_meta(&"body") else null
	if body == null or body._mats.is_empty(): return
	var on := press > 0.0 or behind != 0.0 or beyond != 0.0 or arm.w != 0.0
	if not on and not _shown: return
	_shown = on
	body.bell.visible = body.collar and maxf(behind, beyond) < 0.25 and press < 0.5
	var back := cat.get_global_transform_interpolated().affine_inverse()
	var tip := Vector3.ZERO
	var m := cat.get_node_or_null(^"Motion") as CatMotion
	if m and arm.w != 0.0: tip = m.rig.tip[3 if arm.w > 0.0 else 1]
	for s: ShaderMaterial in body._mats + body._eye_mats:
		s.set_shader_parameter(&"flat_gap", Vector4(behind, beyond, gap_at, press) if on else Vector4.ZERO)
		s.set_shader_parameter(&"flat_size", Vector4(Door.THICK * 0.5, THIN, arch, longer))
		s.set_shader_parameter(&"flat_sill", sill)
		s.set_shader_parameter(&"arm", arm if on else Vector4.ZERO)
		s.set_shader_parameter(&"arm_at", tip)
	for s in body._eye_mats: s.set_shader_parameter(&"to_cat", back)
	for g: GeometryInstance3D in [body.coat, body.skin, body.hairs, body.down, body.whisker_mesh, body.extras, body.nose]: g.extra_cull_margin = (0.3 + Vector3(arm.x, arm.y, arm.z).length()) if on else 0.05


## The pose under the door. The paws pull in turns, and where the cat lies still, it lies there as if it had always lived there.
func shape(title: StringName, goal: PackedVector3Array, free: PackedByteArray, dt: float) -> void:
	free.fill(1)
	if title == &"reach":
		if reacher.is_valid(): reacher.call(goal, free, dt)
		return
	var calm := smoothstep(0.15, 0.5, still)
	var go := clampf(absf(v) / 0.5, 0.0, 1.0)
	for i in 4:
		var w := (_step + (0.5 if i in [0, 3] else 0.0)) * TAU
		goal[P.PAW + i].z += 0.045 * sin(w) * go
		goal[P.PAW + i].y += 0.020 * maxf(cos(w), 0.0) * go
		goal[P.PAW + i].x += (0.020 if i > 1 else -0.020) * calm
	goal[P.TAIL_SIDE] += Vector3(0.10, 0.25, 0.45) * sin(time * (3.0 + 9.0 * go)) * lerpf(1.0, 0.8, calm)
	goal[P.TAIL_UP] += Vector3(0.25, 0.55, 0.65) * calm
	if at > -0.02:                                       # the head is through: up with it, and look
		var up := smoothstep(-0.02, 0.10, at)
		goal[P.NECK] += Vector3(0.50, 0.52, 0.0) * up * lerpf(0.55, 1.0, calm)
		goal[P.HIGH].x += 0.12 * up
		goal[P.FACE].x = lerpf(goal[P.FACE].x, -0.25, up)
		goal[P.EARS] = goal[P.EARS].lerp(Vector3(0.5, 0.35, 0.5), up * lerpf(0.5, 1.0, calm))
		goal[P.LOOK] = Vector3(0.9 * up, 0.7 * up, 1.0)
	else: goal[P.FACE].x = 0.95


## Once from the ears to the tail: every hair back to its place.
func _shiver_bones(dt: float) -> void:
	if _shiver < 0.0: return
	_shiver += dt
	var m := cat.get_node_or_null(^"Motion") as CatMotion
	if _shiver > 0.62 or m == null or cat.mode != Cat.Mode.GROUND or absf(cat.speed) > 1.3:
		_shiver = -1.0
		return
	var s := m.rig.skel
	for part: Array in [["head", 0.0, 0.50], ["neck1", 0.03, 0.18], ["chest", 0.08, 0.20], ["spine2", 0.14, 0.17], ["hips", 0.20, 0.19], ["tail2", 0.26, 0.45], ["tail5", 0.30, 0.55]]:
		var t: float = _shiver - 0.05 - part[1]
		var on := smoothstep(0.0, 0.06, t) * (1.0 - smoothstep(0.16, 0.27, t))
		if on <= 0.0: continue
		var b := s.find_bone(part[0])
		s.set_bone_pose_rotation(b, s.get_bone_pose_rotation(b) * Quaternion(Vector3.FORWARD, sin(_shiver * TAU * 9.0 - float(part[1]) * 12.0) * float(part[2]) * on))
