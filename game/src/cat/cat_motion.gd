class_name CatMotion
extends Node
## Moves the body of the cat. It reads the public state of Cat, turns the bones of CatBody and sets its face, once per picture. No game rules in here.
##
## The order in every picture: choose a still pose and give it life (CatMotionActs, CatMotionAir) -> blend from what was shown (CatMotionPoses)
## -> paws in the world (CatMotionPaws, CatMotionGait) -> swing, lean, landing and look on top -> trunk, legs (CatMotionRig) -> tail -> face.
##
## Others may set the moods, purr, paw_target and paw_side, and read paw_at(), mouth(), paw_out and the signal struck.
## A paw at work: set cat.gesture to "push" (the paw follows paw_target) or "swat" (it strikes through paw_target 0.17 s after the start, then "struck" is sent).
## Extra poses for things to do (what.pose): rub, knead, stretch, besides the poses of the contract.

enum { SPEED, SIDE, TURN, SKID, READY, LEFT, VX, VY, VZ, REACH, NUMBERS }

signal struck(side: int, at: Vector3)            ## the paw of a swat is at its target. side: 1 right, -1 left

const P := preload("res://src/cat/cat_motion_poses.gd")
## Seconds until the old pose is gone.
const TIMES := {&"stand": 0.32, &"walk": 0.26, &"trot": 0.22, &"run": 0.17, &"sneak": 0.30, &"stalk": 0.34, &"skid": 0.15, &"land": 0.17, &"gather": 0.10, &"air": 0.10,
	&"climb": 0.16, &"sit": 0.44, &"loaf": 0.55, &"lie": 0.62, &"side": 0.80, &"curl": 0.95, &"stretch": 0.60, &"lunge": 0.50, &"groom": 0.42, &"eat": 0.38, &"drink": 0.38,
	&"scratch": 0.32, &"dig": 0.30, &"knead": 0.45, &"rub": 0.40, &"push": 0.24, &"flop": 0.10, &"slide": 0.12, &"swat": 0.10, &"carried": 0.30, &"flow": 0.13, &"reach": 0.24}
const RESTS: Array[StringName] = [&"loaf", &"lie", &"side", &"curl"]

# --- set by others ---
var cat: Cat
var body: CatBody
var mood_happy := 0.4            ## 0..1: tail up, slow blinks
var mood_scared := 0.0           ## ears flat, low, tail puffed
var mood_annoyed := 0.0          ## ears back, tail beats
var mood_playful := 0.0          ## wide pupils, ears ahead
var purr := 0.0                  ## 0..1, only used while the sounds of the cat are missing
var paw_target: Variant = null   ## Vector3 or null: where the paw of push and swat goes, world
var paw_side := 0                ## 1 right, -1 left, 0 the nearer one
var title_paw: Variant = null    ## World-space contact for the tip of the right paw on the title screen.
var title_gaze := Vector3.ZERO  ## Look just under the lens while the paw is on the mug.

# --- to read ---
var paw_out := 0.0               ## 0..1: how far a paw is taken off for push or swat
var title: StringName = &"stand" ## the pose that is drawn. It knows more than cat.pose: gather, air, side, curl, stretch, lunge
var cost_usec := 0

var rig: CatMotionRig
var gait: CatMotionGait
var paws: CatMotionPaws
var poses: CatMotionPoses
var air: CatMotionAir
var acts: CatMotionActs
var tail: CatMotionTail
var face: CatMotionFace
var limp: CatMotionFlop
var is_limp := false
var claws_out := 0.0
var shape := PackedVector3Array()                ## the pose of this picture with everything on it
var root_x := Transform3D.IDENTITY               ## the bone "root" in the space of the cat: how the whole body is turned over (CatSpin) or lies (CatMotionFlop)

## The numbers of the controller, by the names above. It works 60 times a second, but pictures may come faster. These are smooth in between, like the place of the cat.
var num := PackedFloat32Array()

var _num_old := PackedFloat32Array()
var _num_new := PackedFloat32Array()
var _num_tick := -1
var _num_mode := -1
var _x := Transform3D.IDENTITY                   ## the body as it is drawn
var _place := Vector3.ZERO                       ## the cat in the last picture
var _ride_v := Vector3.ZERO
var _push := Vector3.ZERO                        ## how the thing below it speeds up, in the space of the cat
var _tuck := 0.0                                 ## 1 = rolled up for a turn in the air
var _t := 0.0
var _free := PackedByteArray([0, 0, 0, 0])
var _was_free := PackedByteArray([0, 0, 0, 0])
var _speed := 0.0                                ## a little behind cat.speed, to feel how fast the cat gets faster
var _gain := 0.0
var _trail := 0.0                                ## the hips point the old way for a moment when the cat turns
var _lean := 0.0
var _shift := Vector3.ZERO                       ## the trunk stays above the paws
var _sink := Vector2.ZERO                        ## how far a landing pushes down chest and hips, metres
var _sink_v := Vector2.ZERO
var _hit := 0.0
var _hit_in := 0.0
var _fresh := true


func _ready() -> void:
	process_priority = -5                        # after the cat (-10), before its body (0) and the camera
	for l: PackedFloat32Array in [num, _num_old, _num_new]: l.resize(NUMBERS)
	rig = CatMotionRig.new(body.skel)
	gait = CatMotionGait.new()
	paws = CatMotionPaws.new(cat, rig, gait)
	poses = CatMotionPoses.new()
	air = CatMotionAir.new(cat, rig, paws)
	face = CatMotionFace.new(self)
	acts = CatMotionActs.new(self)
	limp = CatMotionFlop.new(cat, rig, paws)
	tail = CatMotionTail.new(body.skel)
	cat.landed.connect(_landed)


func _exit_tree() -> void:
	face.close()


# --- for others ---

## The tip of a front paw in the world. side: 1 right, -1 left.
func paw_at(side: int) -> Vector3:
	var i := 3 if side > 0 else 1
	return _x * cat.squeeze.sink(rig.tip[i])


## Where a carried thing hangs: between the teeth, -z ahead.
func mouth() -> Transform3D:
	return _x * Transform3D(Basis(rig.head), cat.squeeze.sink(rig.head_at + rig.head * Vector3(0.0, -0.014, -0.086), 1.0))


func head_at() -> Vector3:
	return _x * cat.squeeze.sink(rig.head_at, 1.0)


# --- every picture ---

func _process(delta: float) -> void:
	var t0 := Time.get_ticks_usec()
	var dt := clampf(delta, 0.0004, 0.05)
	_t += dt
	var x := cat.get_global_transform_interpolated().orthonormalized()
	var inv := x.affine_inverse()
	if _fresh or x.origin.distance_to(_place) > 0.35 + 16.0 * dt:
		_start_again(x)
		_x = x                                   # also a limp cat stands up over there, it does not glide through the room
	_place = x.origin
	_turn_over()
	var goes_limp := cat.mode == Cat.Mode.FLOP
	if goes_limp: root_x = inv * CatMotionFlop.space_of(cat.stunt.limp.get_global_transform_interpolated())
	if goes_limp != is_limp:
		is_limp = goes_limp
		rig.keep(_x, x, 0.09 if is_limp else 0.17)
		if is_limp: limp.begin(_x, tail, cat.stunt.limp.linear_velocity)
		else: limp.end(tail)
	var upright := inv
	if root_x != Transform3D.IDENTITY:
		x = x * root_x                           # from here on everything lives in the space of the turned body
		inv = x.affine_inverse()
	_x = x
	_read_numbers()
	gait.tick(cat, num, dt)
	_watch(dt)

	var next := &"stand" if title_paw is Vector3 else _choose(dt)
	var changed := next != title
	if changed:
		acts.begin(next, title)
	var old := title
	title = next
	var goal := P.still(&"stand" if title == &"gather" or title == &"flop" else title, acts.is_mirrored(title)).duplicate()
	_free.fill(0)
	paws.exact = false
	paws.hurry = 0.0
	paws.calm = 0.0
	paws.slant.fill(0.0)
	match title:
		&"gather": air.gather(goal, _free, num)
		&"air":
			air.fly(goal, _free, num, dt, upright)
			air.tuck(goal, _tuck, dt)
		&"climb":
			if cat.mode == Cat.Mode.CLIMB: air.climb(goal, gait)
			else: air.pull_up(goal, _free, num[REACH])
		&"flop": limp.shape(goal, _free, x, dt)
		&"flow", &"reach": cat.squeeze.shape(title, goal, _free, dt)
		&"land": paws.hurry = 0.085
		&"skid": _free.fill(1)                   # braced legs that slide with the body
		_: acts.shape(title, goal, _free, dt, inv)
	_ride(goal, dt)
	if _bat_t < BAT_LONG: _bat(goal, inv, dt)
	_upright(goal)
	if title_paw is Vector3: _title_reach(goal, inv * (title_paw as Vector3))
	if changed: poses.change(goal, _time(title, old))
	for i in 4:
		if _free[i] != _was_free[i] and not changed:
			poses.change_one(P.PAW + i, goal[P.PAW + i])
			poses.change_one(P.LAY + i, goal[P.LAY + i])
	_was_free = _free.duplicate()
	poses.tick(goal, dt)

	_follow_hips(goal)
	paws.tick(dt, x, goal, poses.now, _free, num, _gain)
	shape = poses.now.duplicate()
	gait.sway(shape)
	_swing(shape, goal, dt)
	face.look(dt, x, inv, shape)
	if _teeth > 0.0: _reach_for_it(inv)
	rig.trunk(shape, paws.place, paws.held, dt)
	if _teeth > 0.0 and not is_limp: _bite_it(inv)
	if is_limp: limp.place_paws(inv)
	acts.after_trunk(poses.now, dt)
	if title_paw is Vector3:
		# The foot rotates as it reaches. Keep the pads on the moving ceramic, not the wrist.
		var toes := paws.foot[3] * Quaternion(Vector3.RIGHT, paws.toe[3])
		paws.place[3] = inv * (title_paw as Vector3) - toes * CatMotionRig.TIP
	_legs()
	if not is_limp: tail.tick(dt, cat, rig, x, inv, shape)
	if is_limp: limp.hang(inv, tail.ids)
	if is_limp and _teeth > 0.0: _bite_it(inv)
	rig.write(tail.ids, root_x, dt)
	face.tick(dt, x, shape)
	if title_paw is Vector3: body.lids = lerpf(-0.27, 1.0, face.blink)
	if is_limp: limp.stare(body, x)
	cost_usec = Time.get_ticks_usec() - t0


## Keep looking at the player as the shoulder follows the mug out over the edge.
func _title_reach(goal: PackedVector3Array, at: Vector3) -> void:
	_free[3] = 1
	paws.idle_shift.y = -1.0
	var reach := at - Vector3(0.038, 0.185, -0.13)
	var lean := clampf(reach.length() - 0.165, 0.0, 0.046)
	goal[P.HIPS] += Vector3(-0.006, -lean * 0.20, -lean)
	goal[P.HIGH].z += 0.07
	goal[P.HIGH].y -= 0.08
	goal[P.NECK] = Vector3(0.04, 0.08, 0.0)
	goal[P.HEAD].z = 0.078
	goal[P.PAW + 3] = at + Vector3(0.0, -0.005, 0.020)
	goal[P.LAY + 3] = Vector3(1.25, clampf(atan2(-reach.x, -reach.z), -1.0, 0.4), 1.0)
	paws.slant[3] = 0.015
	goal[P.TAIL_UP] = Vector3(0.66, 1.48, 3.05)
	goal[P.TAIL_SIDE] = Vector3(0.20, 0.28, 0.24)
	goal[P.EARS] = Vector3(0.28, 0.09, 0.19)


## Turns the whole body around its middle, between two ticks as smooth as the way of the cat.
func _turn_over() -> void:
	var spin := cat.stunt.spin
	_tuck = move_toward(_tuck, 1.0 if spin.on or spin.off() > 1.0 else 0.0, get_process_delta_time() / 0.09)
	if spin.q_was.w > 0.99999 and spin.q.w > 0.99999:
		root_x = Transform3D.IDENTITY
		return
	var q := spin.q_was.slerp(spin.q, Engine.get_physics_interpolation_fraction())
	root_x = Transform3D(Basis(q), CatMotionAir.MID - q * CatMotionAir.MID)
	if cat.global_position.y < 1.8 or cat.mode == Cat.Mode.FLOP: return
	# under the ceiling a cat on its head needs more room above its middle than one on its paws
	var m := cat.global_transform * CatMotionAir.MID
	var h := cat.ray(m, m + Vector3.UP * HEADROOM, World.L_WORLD)
	if not h.is_empty(): root_x.origin.y -= (HEADROOM - m.distance_to(h.position)) * smoothstep(0.3, 1.2, spin.off())
const HEADROOM := 0.34


func _read_numbers() -> void:
	var tick := Engine.get_physics_frames()
	if tick != _num_tick:
		_num_old = _num_new.duplicate()
		var v := cat.velocity
		var jumps := not cat.jump.is_empty()
		_num_new[SPEED] = cat.speed
		_num_new[SIDE] = cat.side
		_num_new[TURN] = cat.turn
		_num_new[SKID] = cat.skid
		_num_new[READY] = clampf(float(cat.jump.ready), 0.0, 1.0) if jumps else 0.0
		_num_new[LEFT] = maxf(cat.air_left, 0.0)
		_num_new[VX] = v.x
		_num_new[VY] = v.y
		_num_new[VZ] = v.z
		_num_new[REACH] = float(cat.climbing.get("reach", 0.0))
		var mode := int(cat.mode) * 2 + int(jumps and float(cat.jump.t) > 0.0)
		if mode != _num_mode or tick - _num_tick > 3 or _num_new[REACH] < _num_old[REACH]: _num_old = _num_new.duplicate()
		_num_mode = mode
		_num_tick = tick
	var f := Engine.get_physics_interpolation_fraction()
	for i in NUMBERS: num[i] = lerpf(_num_old[i], _num_new[i], f)


## The cat was put somewhere else: nothing of the old place counts.
func _start_again(x: Transform3D) -> void:
	_fresh = false
	paws.put_down(x, P.still(&"stand"))
	tail.reset(x, poses.now)
	_trail = 0.0
	_shift = Vector3.ZERO


func _choose(dt: float) -> StringName:
	if cat.mode == Cat.Mode.FLOP: return &"flop"
	if cat.mode == Cat.Mode.LEAP and not cat.jump.is_empty() and float(cat.jump.t) <= 0.0: return &"gather"
	if air.is_flying(): return &"air"
	if cat.mode == Cat.Mode.CLIMB or cat.mode == Cat.Mode.GLIDE: return &"climb"
	return acts.title(dt)


func _time(now: StringName, old: StringName) -> float:
	var s: float = TIMES.get(now, 0.3)
	if old in RESTS and not now in RESTS and now != &"stretch": s = maxf(minf(s, 0.45), 0.26)
	return s


## Speeds, moods and springs that need every picture.
func _watch(dt: float) -> void:
	var speed := num[SPEED]
	var turn := num[TURN]
	_speed += (speed - _speed) * (1.0 - exp(-dt / 0.055))
	var gain := clampf((speed - _speed) / 0.055, -30.0, 22.0) if cat.mode == Cat.Mode.GROUND else 0.0
	_gain = lerpf(_gain, gain, 1.0 - exp(-24.0 * dt))
	var ground := cat.mode == Cat.Mode.GROUND
	var follow := 9.0 + 4.0 * absf(speed)
	_trail = clampf((_trail - (turn * dt if ground else 0.0)) * exp(-follow * dt), -0.62, 0.62)
	var lean := clampf(turn * speed * 0.021, -0.36, 0.36) * lerpf(0.8, 1.0, gait.gallop) if ground else 0.0
	_lean = lerpf(_lean, lean, 1.0 - exp(-11.0 * dt))
	if _hit_in > 0.0:
		_hit_in -= dt
		if _hit_in <= 0.0: _sink_v.y += _hit * 0.9
	var steps := 2 if dt > 0.012 else 1
	for i in steps:
		_sink_v += (_sink * -380.0 - _sink_v * 25.0) * (dt / steps)
		_sink += _sink_v * (dt / steps)
	_sink = _sink.clamp(Vector2(-0.02, -0.02), Vector2(0.058, 0.065))
	var claws := 0.0
	if title == &"climb" or title == &"scratch" or cat.mode == Cat.Mode.CLIMB: claws = 1.0
	elif title == &"swat": claws = 0.35 + 0.6 * mood_annoyed
	elif title == &"air": claws = 0.8 if not cat.jump.is_empty() and (cat.jump.kind == &"cling" or cat.jump.kind == &"catch" or cat.jump.kind == &"pounce") else 0.25
	elif cat.skid > 0.3 or title == &"knead" or title == &"dig": claws = 0.5
	elif title == &"stretch": claws = 0.7
	claws_out = claws
	var asleep := title == &"curl" or title == &"side"
	tail.tip = maxf(maxf(0.9 * maxf(cat.wiggle, 0.3) if cat.stalking else 0.0, mood_annoyed * 0.9), maxf(0.10 if title == &"sit" or title == &"loaf" or title == &"lie" else 0.0, 0.5 * acts.twitch)) * (0.5 if asleep else 1.0)
	tail.lash = smoothstep(0.45, 1.0, mood_annoyed) * (0.0 if asleep else 1.0)
	if face.purr == null and fposmod(_t, 2.0) < dt and World.main: face.purr = World.main.get_node_or_null("CatSounds")


## On something that moves: the paws go along with it, the body leans against the curve, and in fast motion the ears lie back.
func _ride(goal: PackedVector3Array, dt: float) -> void:
	var v := cat.velocity if cat.mode == Cat.Mode.RIDE else Vector3.ZERO
	var push := Vector3.ZERO
	_watch_teeth(dt)
	if cat.mode == Cat.Mode.FLOAT: _free.fill(1)
	if cat.mode == Cat.Mode.RIDE:
		_free.fill(1)
		if is_instance_valid(cat.stunt.on) and cat.stunt.on.has_method(&"pose_rider"): cat.stunt.on.call(&"pose_rider", goal, dt)          # it moves the paws itself (a cat that runs on a ball)
		push = (_x.basis.inverse() * ((v - _ride_v) / dt)).limit_length(22.0)
	_ride_v = v
	_push = _push.lerp(push, 1.0 - exp(-7.0 * dt))
	if _push.length() < 0.05: return
	var fast := smoothstep(1.2, 3.8, v.length())
	goal[P.TURN].z -= clampf(_push.x * 0.026, -0.38, 0.38)
	goal[P.HIPS].x += clampf(_push.x * 0.0012, -0.02, 0.02)
	goal[P.TURN].x += clampf(_push.z * 0.010, -0.16, 0.16)
	goal[P.HEAD].z += clampf(_push.x * 0.014, -0.2, 0.2)
	goal[P.EARS] = goal[P.EARS].lerp(Vector3(-0.85, -0.6, -0.5), fast)
	goal[P.FACE].x = maxf(goal[P.FACE].x, 0.30 * fast)


# --- a paw in the air or in a run (CatPaw) ---

var _bat_t := 1.0                                ## seconds since it went out
var _bat_side := 1
var _bat_to: Variant = null                      ## world, null = ahead

func bat(to: Variant, side: int) -> void:
	if to == null or _bat_t > 0.10: _bat_t = 0.0
	_bat_to = to
	_bat_side = side
const BAT_LONG := 0.30


## Out in two pictures, through the thing, and back.
func _bat(goal: PackedVector3Array, inv: Transform3D, dt: float) -> void:
	_bat_t += dt
	if _bat_t > BAT_LONG or is_limp: return
	var i := 3 if _bat_side > 0 else 1
	var s := float(_bat_side)
	var out := smoothstep(0.0, 0.05, _bat_t) * (1.0 - smoothstep(0.14, BAT_LONG, _bat_t))
	var at: Vector3 = inv * (_bat_to as Vector3) if _bat_to is Vector3 else Vector3(0.05 * s, 0.20, -0.30)
	var d := (at - rig.root[i]).limit_length(0.24)
	var across := smoothstep(0.05, 0.16, _bat_t)
	_free[i] = 1
	goal[P.PAW + i] = goal[P.PAW + i].lerp(rig.root[i] + d + Vector3((0.06 - 0.13 * across) * s, 0.02 - 0.03 * across, 0.02), out)
	goal[P.LAY + i] = goal[P.LAY + i].lerp(Vector3(0.55, 0.0, 1.0), out)
	goal[P.HIGH].y += 0.16 * s * out
	goal[P.HIGH].z += 0.10 * s * out
	goal[P.HEAD].y += 0.10 * s * out
	paws.slant[i] = 0.5 * out


# --- the teeth hold something (CatBite) ---

var _teeth := 0.0                                ## 0..1
var _bite_at := Vector3.ZERO                     ## world

func _watch_teeth(dt: float) -> void:
	var on := cat.bite.on and not cat.bite.grip.is_soft()
	_teeth = move_toward(_teeth, 1.0 if on else 0.0, dt / 0.09)
	if on: _bite_at = cat.bite.anchor_now()


## The body comes to the thing as far as the neck is too short: chest down for something on the floor, back and rump low when it pulls.
func _reach_for_it(inv: Transform3D) -> void:
	if is_limp or title == &"air" or title == &"climb": return
	var k := _teeth
	var at := inv * _bite_at
	var pull := cat.bite.strain * k
	var low := smoothstep(0.17, 0.04, at.y) * k
	shape[P.HIPS] += Vector3(0.0, -0.034 * pull - 0.012 * low, 0.030 * pull)
	shape[P.TURN].x -= 0.24 * low
	shape[P.NECK].x -= 0.35 * low
	shape[P.NECK].y -= 0.30 * low
	shape[P.EARS] = shape[P.EARS].lerp(Vector3(-0.7, -0.5, -0.2), pull)
	shape[P.TAIL_UP] = shape[P.TAIL_UP].lerp(Vector3(-0.25, 0.1, 0.4), pull)
	shape[P.LOOK].y *= 1.0 - k
	var far := at - (rig.neck_at + Vector3(0.0, 0.0, -0.17))        # the neck of the picture before
	shape[P.HIPS] += Vector3(clampf(far.x, -0.05, 0.05), 0.0, clampf(far.z, -0.07, 0.05)) * k * 0.7


## Muzzle on the thing: the head looks at it and the neck stretches there.
func _bite_it(inv: Transform3D) -> void:
	var at := inv * _bite_at
	var d := (at - rig.neck_at).normalized()
	var up := (rig.chest * Vector3.UP).lerp(rig.head * Vector3.UP, 0.5)
	up = (up - d * up.dot(d)).normalized()
	if up == Vector3.ZERO: return
	rig.head = rig.head.slerp(Basis.looking_at(d, up).get_rotation_quaternion(), _teeth)
	rig.stretch_neck(at - rig.head * Vector3(0.0, -0.014, -0.080), _teeth)


## A mattress pushes the body together for a moment.
func squash(speed: float) -> void: _landed(speed, 0.0)


func _landed(fall_speed: float, _height: float) -> void:
	_hit = clampf(fall_speed * 0.26, 0.12, 1.4)
	_sink_v.x += _hit
	_hit_in = 0.045


## What all standing and going poses share: low roofs, a flag of joy, a thing in the mouth.
func _upright(goal: PackedVector3Array) -> void:
	var stands := title == &"stand" or title == &"walk" or title == &"trot" or title == &"push" or title == &"swat"
	var goes := stands or title == &"run" or title == &"sneak" or title == &"land"
	if goes:
		var low := cat.draw_crouch if title != &"sneak" else clampf(cat.draw_crouch * 2.0 - 1.0, 0.0, 1.0)
		if low > 0.01:
			var flat := P.still(&"crawl")
			for i in P.SIZE: goal[i] = goal[i].lerp(flat[i], low)
	if stands:
		var joy := mood_happy + 0.17 * sin(_t * 0.13 + 0.6) + 0.14 * sin(_t * 0.31) - mood_scared - mood_annoyed
		var flag := smoothstep(0.22, 0.72, joy) * (1.0 - cat.draw_crouch) * smoothstep(0.3, 0.6, cat.roof)
		if title == &"push" or title == &"swat": flag *= 0.4
		flag *= 1.0 - 0.62 * smoothstep(0.8, 1.7, absf(num[SPEED]))              # the faster it goes the lower it carries the tail
		goal[P.TAIL_UP] = goal[P.TAIL_UP].lerp(Vector3(1.12, 1.42, 0.55), flag)
		goal[P.TAIL_SIDE] = goal[P.TAIL_SIDE].lerp(Vector3(0.0, 0.06, 0.5), flag)
		tail.shiver = smoothstep(0.8, 1.0, mood_happy) * flag
	else: tail.shiver = 0.0
	var fear := maxf(mood_scared, face.fright * 0.8)
	if goes and fear > 0.01:
		goal[P.HIPS].y -= 0.035 * fear
		goal[P.TURN].x -= 0.05 * fear
		goal[P.NECK] -= Vector3(0.40, 0.30, 0.0) * fear
		goal[P.TAIL_UP] = goal[P.TAIL_UP].lerp(Vector3(-0.95, -0.75, -0.1), fear * (1.0 - face.fright * 0.7))
	if goes and is_instance_valid(cat.holding):
		goal[P.NECK] += Vector3(0.26, 0.22, 0.0)
		goal[P.HEAD].x += 0.10
		goal[P.LOOK].y *= 0.4


## The hind paws belong below the hips, also while these swing out in a turn.
func _follow_hips(goal: PackedVector3Array) -> void:
	if cat.mode != Cat.Mode.GROUND: return
	for i in [0, 2]:
		goal[P.PAW + i].x += 0.055 * _trail
		goal[P.LAY + i].y += 0.6 * _trail
	for i in [1, 3]: goal[P.LAY + i].y -= 0.3 * _trail


## Everything that the body does on top of its pose: it bends into the turn, leans, gives way after a landing and follows the slope.
func _swing(p: PackedVector3Array, goal: PackedVector3Array, dt: float) -> void:
	p[P.TURN].y += _trail
	p[P.LOW].y -= 0.62 * _trail
	p[P.HIGH].y -= 0.73 * _trail
	p[P.HIPS].x += 0.055 * _trail - 0.12 * sin(_lean)
	p[P.TURN].z += _lean
	if cat.mode != Cat.Mode.GROUND:
		p[P.HIPS].y -= _sink.y
		p[P.TURN].x += (_sink.y - _sink.x) / CatMotionRig.BACK
		return
	var off := Vector3.ZERO
	if not gait.moving and _free.count(0) == 4:
		for i in 4: off += paws.place[i] - goal[P.PAW + i]
		off *= 0.25 * 0.45
	off.y = 0.0
	_shift = _shift.lerp(off.limit_length(0.03), 1.0 - exp(-7.0 * dt))
	p[P.HIPS] += _shift
	var push := clampf(_gain * 0.0021, -0.030, 0.026)
	p[P.HIPS].z -= push
	p[P.HIPS].y -= absf(push) * 0.35 + _sink.y
	p[P.TURN].x += clampf(_gain * 0.0055, -0.09, 0.11) + (_sink.y - _sink.x) / CatMotionRig.BACK
	p[P.LOW].x -= (_sink.x + _sink.y) * 1.6
	p[P.HIGH].x += (_sink.x + _sink.y) * 0.5
	p[P.NECK].x -= _sink.x * 2.0
	if title == &"stand" or title == &"sit" or title == &"loaf" or title == &"lie":
		p[P.HIGH].x += 0.010 * body.breath
		p[P.NECK].x -= 0.008 * body.breath
	var slope := cat.draw_tilt
	if absf(slope) > 0.002:
		p[P.HIPS] = Quaternion(Vector3.RIGHT, slope) * p[P.HIPS]
		p[P.TURN].x += slope
		p[P.NECK] += Vector3(0.45, 0.25, 0.0) * slope
	p[P.HIPS].y += cat.draw_lift


func _legs() -> void:
	for i in 4:
		var front := i & 1 == 1
		var lay := shape[P.LAY + i]
		var foot := paws.foot[i]
		var at := paws.place[i]
		var soft := 1.0 - lay.z if front else shape[P.BEND].z
		if soft > 0.0 and paws.state[i] == CatMotionPaws.HELD:
			var over := rig.chest if front else rig.hips
			foot = foot.slerp(over * Quaternion(Vector3.UP, lay.y), soft)
			at = poses.now[P.PAW + i] + foot * Vector3(0.0, CatMotionRig.SOLE, 0.0)
		var lift := (paws.load_[i] - 0.5) * 2.0 * lerpf(0.0045, 0.010, gait.sneak) * gait.go
		rig.leg(i, at, foot, lay.x + (paws.flex[i] if front else paws.flex[i] * lay.z), lay.z, paws.flex[i], shape[P.BEND].y if front else shape[P.BEND].x, paws.toe[i], lift, paws.grip[i])
