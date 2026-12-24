class_name HumanMotion
extends Node
## Moves the body of Robin. It reads Human (place, speed, way, orders), turns the bones of HumanBody and sets the face, once per picture. No rules of the game in here.
##
## The order in every picture: still pose or move between two poses (HumanMotionPoses) -> feet in the world (HumanMotionFeet) -> swing of the walk, weight shift, bending for a reach,
## small play on top -> hips low enough for the legs -> trunk -> head and eyes (HumanMotionFace) -> legs -> arms (HumanMotionArms) -> bones (HumanMotionRig) -> face.
##
## Others use the functions of Human. To read: posture, settled(), hand_at(side), palm(side), chest_at(), head_at(), lap(), cost_usec.

const P := preload("res://src/human/human_motion_poses.gd")
const SEAT := 0.088              ## the hip joints are this much above the seat

var human: Human
var body: HumanBody
var rig: HumanMotionRig
var feet: HumanMotionFeet
var arms: HumanMotionArms
var plays: HumanMotionPlays
var face: HumanMotionFace
var poses: HumanMotionPoses
var falls: HumanMotionFalls

var posture: StringName = &"stand"               ## stand, sit, lie, floor (sits on it, see HumanMotionFalls). It changes at the beginning of a move
var roll := 0.0                  ## lying: 1 on the left side, 0 on the back, -1 on the right side
var crouch := Vector2.ZERO       ## an order to bend (radians) and squat (0 .. 1), for as long as it is set
var shape := PackedVector3Array()                ## the pose of this picture with everything on it
var low := HumanSpring.new()     ## how far Robin is bent and squats now
var cost_usec := 0
var extra := Callable()          ## func(pose, dt): somebody changes the pose of every picture a little, on top of the play (one leg up, see src/goat/gadgets)

var _x := Transform3D.IDENTITY
var _inv := Transform3D.IDENTITY
var _twist := HumanSpring.new()
var _weight := HumanSpring.new()
var _weight_goal := 0.0
var _weight_wait := 3.0
var _lead := HumanSpring.new()
var _down := 0.0
var _open := 0.10                ## how far the knees point outwards
var _rest: Array[HumanSpring] = []               ## see _soften()
var _shown := PackedVector3Array()
var _moves := PackedVector3Array()
var _wish := PackedVector3Array()
var _late := false
var _play_count := 0
var _seat := Transform3D.IDENTITY                ## the seat or the mattress, world
var _sat := Transform3D.IDENTITY                 ## the last seat, to sit up again from a bed
var _seat_back := 0.42
var _seat_lean := 6.0
var _fresh := true
var _rng := RandomNumberGenerator.new()
var _old := PackedFloat32Array([0.0, 0.0, 0.0])
var _new := PackedFloat32Array([0.0, 0.0, 0.0])
var _tick := -1
var _way: Human.Way


func _ready() -> void:
	process_priority = -4                        # before the body (0)
	_rng.seed = 5
	rig = HumanMotionRig.new(body.skel)
	feet = HumanMotionFeet.new()
	plays = HumanMotionPlays.new()
	arms = HumanMotionArms.new(rig, plays)
	face = HumanMotionFace.new(body, rig)
	poses = HumanMotionPoses.new()
	falls = HumanMotionFalls.new(self)
	for i in P.SIZE: _rest.append(HumanSpring.new())
	_shown = P.stand()
	_moves.resize(P.SIZE)


# --- orders, called by Human ---

## at: the middle of the seat, -z ahead. Robin stands before it with the back to it. lean: how far the trunk leans back in the end, degrees.
func sit(at: Transform3D, lean: float) -> void:
	_seat = at
	_sat = at
	_seat_lean = lean
	var s := human.global_transform.affine_inverse() * at
	_seat_back = s.origin.z
	var high := s.origin.y + SEAT
	var end := P.sit(_seat_back, high, lean)
	if posture == &"lie":
		_sit_up(end)
		return
	posture = &"sit"
	arms.sits = true
	var drop := P.HEIGHT - high
	var mid := P.stand()
	mid[P.HIPS] = Vector3(0.0, P.HEIGHT - drop * 0.40, _seat_back * 0.72)
	_bend(mid, clampf(0.40 + drop * 0.85, 0.40, 0.80))
	var touch := P.sit(_seat_back, high, 0.0)
	_bend(touch, clampf(0.30 + drop * 0.40, 0.30, 0.50))
	for p: PackedVector3Array in [mid, touch]:
		for i in 2:
			p[P.ARM + i] = Vector3(0.42, 0.20, 0.25)
			p[P.FORE + i] = Vector3(0.62, 0.7, 0.8)
	var long := 0.95 + drop * 0.85
	poses.move([[long * 0.52, mid, Quaternion.IDENTITY], [long * 0.86, touch, Quaternion.IDENTITY], [long * 1.35, end, Quaternion.IDENTITY]])
	_hands_to_lap(long * 0.8)


static func _bend(p: PackedVector3Array, a: float) -> void:
	p[P.TURN].x -= 0.62 * a
	p[P.LOW].x -= 0.26 * a
	p[P.HIGH].x -= 0.12 * a
	p[P.HEAD].x -= 0.10 * a


var _lap_in := -1.0
func _hands_to_lap(seconds: float) -> void: _lap_in = seconds


## Up from a seat. From a bed Robin sits up first, see Human.
func rise() -> void:
	if posture == &"floor":
		falls.get_up()
		return
	posture = &"stand"
	arms.sits = false
	_lap_in = -1.0
	var high: float = poses.now[P.HIPS].y
	var drop := P.HEIGHT - high
	var ahead := P.sit(_seat_back - 0.035, high + 0.006, 0.0)
	_bend(ahead, clampf(0.58 + drop * 0.45, 0.58, 0.85))
	var mid := P.stand()
	mid[P.HIPS] = Vector3(0.0, high + drop * 0.50, _seat_back * 0.66)
	_bend(mid, clampf(0.45 + drop * 0.65, 0.45, 0.78))
	var long := 1.05 + drop * 0.9
	poses.move([[long * 0.36, ahead, Quaternion.IDENTITY], [long * 0.66, mid, Quaternion.IDENTITY], [long * 1.08, P.stand(), Quaternion.IDENTITY]])
	_free_arms = long * 0.55


var _free_arms := -1.0


## bed: the place of the hips on the mattress, -z of it leads to the head. Robin sits on the edge. to_roll: how Robin lies in the end, see roll. INF: looking to the edge.
func lie(bed: Transform3D, to_roll: float) -> void:
	posture = &"lie"
	arms.sits = false
	_seat = bed
	_lap_in = -1.0
	_let_go_arms(0.8)
	var b := human.global_transform.affine_inverse() * bed
	var from := bed.affine_inverse() * (human.global_transform * poses.now[P.HIPS])      # the edge on which Robin sits, in the space of the bed
	var side := 1.0 if from.x > 0.0 else -1.0
	var edge := Transform3D(b.basis, b * Vector3(from.x * 0.62, 0.0, from.z * 0.75))
	var full := P.lying_base(b, side)
	# the trunk goes down to the side while the legs still hang, then the legs come up
	var half: PackedVector3Array = poses.now.duplicate()
	half[P.HIPS] = poses.now[P.HIPS].lerp(P.lying(edge, side)[P.HIPS], 0.35) + Vector3(0.0, 0.01, 0.0)
	half[P.KNEE].z = 0.45
	half[P.KNEE + 1].z = 0.55
	for i in 2:
		half[P.LEG + i] = Vector3(1.40, 0.10, 0.0)
		half[P.KNEE + i].x = 1.35
		half[P.KNEE + i].y = -0.15
		var under := (i == 0) == (side > 0.0)
		half[P.ARM + i] = Vector3(0.45, 0.85, 0.35) if under else Vector3(0.75, 0.10, 0.45)
		half[P.FORE + i] = Vector3(0.75 if under else 0.9, 0.8, 0.0)
	var down := P.lying(edge, side)
	for i in 2:
		down[P.LEG + i].x += 0.35
		down[P.KNEE + i].x += 0.30
	roll = side
	poses.move([[1.05, half, Quaternion.IDENTITY.slerp(full, 0.45)], [2.15, down, full], [3.5, P.lying(b, side), full]])
	if to_roll != INF and absf(to_roll - side) > 0.01: _then_roll = to_roll


var _then_roll := INF


## Turns over in bed: 1 = to the left side, 0 = to the back, -1 = to the right side.
func turn_over(to_roll: float) -> void:
	if posture != &"lie" or absf(to_roll - roll) < 0.01: return
	var b := human.global_transform.affine_inverse() * _seat
	var keys := []
	var t := 0.0
	if absf(to_roll - roll) > 1.5 or to_roll == 0.0:
		var back := P.lying(b, 0.0)
		for i in 2:                                  # over the back, with the knees up
			back[P.LEG + i] = Vector3(0.80, 0.12, 0.0)
			back[P.KNEE + i].x = 1.45
		t = 1.25
		keys.append([t, back, P.lying_base(b, 0.0)])
	keys.append([t + (1.5 if to_roll != 0.0 else 1.1), P.lying(b, to_roll), P.lying_base(b, to_roll)])
	roll = to_roll
	poses.move(keys)


## From lying to sitting on the edge, the feet on the floor where they were.
func _sit_up(end: PackedVector3Array) -> void:
	posture = &"sit"
	arms.sits = true
	var full := poses.base
	var up: PackedVector3Array = end.duplicate()
	up[P.HIPS] = poses.now[P.HIPS].lerp(end[P.HIPS], 0.72) + Vector3(0.0, 0.015, 0.0)
	up[P.KNEE].z = 0.35
	up[P.KNEE + 1].z = 0.5
	for i in 2:
		up[P.LEG + i] = Vector3(1.40, 0.10, 0.0)
		up[P.KNEE + i].x = 1.3
		up[P.ARM + i] = Vector3(0.35, 0.60, 0.3)
		up[P.FORE + i] = Vector3(0.7, 0.8, 0.0)
	_bend(up, 0.25)
	poses.move([[1.35, up, Quaternion.IDENTITY.slerp(full, 0.42)], [2.4, end, Quaternion.IDENTITY]])
	_hands_to_lap(1.9)


func _let_go_arms(seconds: float) -> void:
	for i in 2:
		if arms.job[i] != HumanMotionArms.HANG: arms.give(i, HumanMotionArms.HANG, seconds)


## An arm without another job: on the thigh while Robin sits, else it hangs.
func rest_arm(i: int, seconds: float) -> void:
	if human.hands and human.hands.holds(i):
		human.hands.take_up(i, seconds)
		return
	arms.give(i, HumanMotionArms.LAP if posture == &"sit" and _lap_in < 0.0 else HumanMotionArms.HANG, seconds)


func play(what: StringName, spot: Variant) -> void:
	plays.begin(what, spot)
	for i in 2:
		if HumanMotionPlays.HANDS[what] & (1 << i): arms.give(i, HumanMotionArms.PLAY, 0.60)
		elif arms.job[i] == HumanMotionArms.PLAY: rest_arm(i, 0.6)


func stop_play() -> void:
	if plays.title == &"": return
	plays.title = &""
	plays.count += 1
	for i in 2:
		if arms.job[i] == HumanMotionArms.PLAY: rest_arm(i, 0.7)


# --- to read ---

## No move between two postures is under way, and Robin is as low as ordered.
func settled() -> bool: return not poses.moving and _then_roll == INF and absf(low.at.x - crouch.x) < 0.02 and absf(low.at.y - crouch.y) < 0.02


## Middle of the closed hand in the world. side: 0 left, 1 right.
func hand_at(side: int) -> Vector3: return _x * rig.grip(side)


## Place and turn of the closed hand in the world: -y along the fingers, -z to the thumb, x out of the back of the right hand (into the palm of the left one).
func palm(side: int) -> Transform3D: return _x * Transform3D(Basis(rig.hand[side]), rig.grip(side))


func chest_at() -> Vector3: return _x * rig.chest_at


func head_at() -> Vector3: return _x * rig.head_at


## The top of the thighs, -z to the knees, in the space of the human. Only while Robin sits.
func lap() -> Transform3D:
	var a := (rig.hip[0] + rig.hip[1]) * 0.5
	var b := (rig.knee[0] + rig.knee[1]) * 0.5
	var z := (a - b).normalized()
	var x := Vector3.UP.cross(z).normalized()
	return Transform3D(Basis(x, z.cross(x), z), a.lerp(b, 0.52))


# --- every picture ---

func _process(delta: float) -> void:
	var t0 := Time.get_ticks_usec()
	var dt := clampf(delta, 0.0004, 0.05)
	var x := human.get_global_transform_interpolated().orthonormalized()
	arms.thick = 0.024 if body.outfit == "robe" else 0.0
	if _fresh or x.origin.distance_to(_x.origin) > 0.4: _start_again(x)
	_x = x
	_inv = x.affine_inverse()
	_read_numbers()
	var f := Engine.get_physics_interpolation_fraction()
	var v := lerpf(_old[0], _new[0], f)
	var turning := lerpf(_old[1], _new[1], f)
	var gone := lerpf(_old[2], _new[2], f)
	var stands := posture == &"stand" and not poses.moving
	_timers(dt)

	poses.tick(dt)
	var p := poses.now.duplicate()
	falls.on(dt, p, x)
	shape = p
	feet.heel_up = 0.62 * smoothstep(0.55, 1.0, low.at.y)
	feet.over = human.over
	feet.tick(dt, x, v, human.way, gone, human.yaw_goal, stands)
	feet.sway(p)
	p[P.HIPS] += feet.shift.at
	_idle(dt, p, stands and not feet.walks)
	if plays.title != &"" and not plays.on(dt): stop_play()
	if plays.spot is Vector3: plays.point_at = _inv * (plays.spot as Vector3)
	_go_low(dt, p, stands)
	plays.before(p, dt, posture == &"sit")
	if extra.is_valid(): extra.call(p, dt)
	_soften(dt, p)

	var hips := (poses.base * Quaternion.from_euler(p[P.TURN])).normalized()
	_keep_legs(dt, p, hips)
	rig.trunk(p[P.HIPS], hips, p[P.LOW], p[P.HIGH])
	var level := p[P.KNEE + 1].z
	var base := Quaternion.IDENTITY if level > 0.999 else rig.chest.slerp(Quaternion.IDENTITY, level)
	var lead := _lead.tick(Vector3(clampf(turning * 0.30, -0.55, 0.55), 0.0, 0.0), 7.0, dt).x
	face.look(dt, _inv, base, p[P.HEAD], lead, plays.stare)
	var open := 0.10 + 0.30 * low.at.y + (0.14 if posture == &"sit" else 0.0)
	_open = open if absf(open - _open) < 0.0005 else lerpf(_open, open, 1.0 - exp(-5.0 * dt))
	_legs(p)
	if plays.title != &"": plays.after(rig)
	arms.tick(dt, p, _inv)
	face.tick(dt, plays.face, plays.jaw)
	rig.write()
	if (rig.bends - body.bends).length_squared() > 0.00002: body.bends = rig.bends
	body.clock = World.clock.hour if World.clock else 9.0
	cost_usec = Time.get_ticks_usec() - t0


## Human works 60 times a second. Its numbers are smooth in between, like its place.
func _read_numbers() -> void:
	var tick := Engine.get_physics_frames()
	if tick == _tick: return
	_old = _new.duplicate()
	_new[0] = human.speed
	_new[1] = human.turning
	_new[2] = human.gone
	if human.way != _way or tick - _tick > 3: _old[2] = _new[2]
	_way = human.way
	_tick = tick


## Robin was put somewhere else and stands there.
func restart() -> void:
	posture = &"stand"
	falls.stop()
	poses.put(P.stand())
	crouch = Vector2.ZERO
	low.put(Vector3.ZERO)
	_lap_in = -1.0
	_free_arms = -1.0
	_then_roll = INF
	arms.sits = false
	stop_play()
	for i in 2:
		arms.give(i, HumanMotionArms.HANG, 0.3)
		if human.hands and human.hands.holds(i): human.hands.take_up(i, 0.3)
	_fresh = true


func _start_again(x: Transform3D) -> void:
	_fresh = false
	feet.put_down(x)
	arms.forget()
	_shown = poses.now.duplicate()
	_moves.fill(Vector3.ZERO)
	for r in _rest: r.put(Vector3.ZERO)


func _timers(dt: float) -> void:
	if _lap_in >= 0.0:
		_lap_in -= dt
		if _lap_in < 0.0 and posture == &"sit":
			for i in 2:
				if arms.job[i] == HumanMotionArms.HANG: arms.give(i, HumanMotionArms.LAP, 0.75)
	if _free_arms >= 0.0:
		_free_arms -= dt
		if _free_arms < 0.0:
			for i in 2:
				if arms.job[i] == HumanMotionArms.LAP: arms.give(i, HumanMotionArms.HANG, 0.7)
	if _then_roll != INF and not poses.moving:
		var to := _then_roll
		_then_roll = INF
		turn_over(to)


## Nobody stands on both legs alike for long. Every 4 to 9 seconds the weight goes to one leg: the other hip sinks and its knee gives way. In between every bone rests.
func _idle(dt: float, p: PackedVector3Array, on: bool) -> void:
	_weight_wait -= dt
	if not on or low.at.x > 0.1: _weight_goal = 0.0
	elif _weight_wait <= 0.0:
		_weight_wait = _rng.randf_range(4.0, 9.0)
		var old := _weight_goal
		while _weight_goal == old: _weight_goal = [-1.0, -0.7, 0.0, 0.75, 1.0][_rng.randi() % 5]
	var w := _weight.tick(Vector3(_weight_goal, 0.0, 0.0), 3.4 if on else 8.0, dt).x
	if w == 0.0: return
	p[P.HIPS] += Vector3(0.044 * w, -0.005 * absf(w), 0.0)
	p[P.TURN] += Vector3(0.0, -0.07 * w, 0.090 * w)
	p[P.LOW] += Vector3(0.0, 0.04 * w, -0.082 * w)
	p[P.HIGH] += Vector3(0.0, 0.02 * w, -0.030 * w)
	p[P.HEAD].z += 0.02 * w


## Bends and squats by order or because a hand cannot get to its point.
func _go_low(dt: float, p: PackedVector3Array, stands: bool) -> void:
	var want := arms.want(_inv)
	var sits := posture == &"sit"
	var goal := Vector3(maxf(want.x, crouch.x), maxf(want.y, crouch.y), 0.0) if stands and not feet.walks or sits else Vector3.ZERO
	var l := low.tick(goal, 4.6, dt)
	if posture == &"stand" and _free_arms < 0.0:                    # who squats deep rests a free hand on the knee
		var rests := goal.y > 0.5 and l.y > 0.35 and goal.x < 0.75        # but not when the trunk hangs far down to the floor
		for i in 2:
			if rests and arms.job[i] == HumanMotionArms.HANG: arms.give(i, HumanMotionArms.LAP, 0.8)
			elif not rests and arms.job[i] == HumanMotionArms.LAP: arms.give(i, HumanMotionArms.HANG, 0.8)
	var side := _twist.tick(Vector3(want.z, want.w, 0.0) if stands or sits else Vector3.ZERO, 5.0, dt)
	if l == Vector3.ZERO and side == Vector3.ZERO: return
	if sits: P.lean(p, l.x, side.x, side.y)
	else: P.low(p, l.x, l.y, side.x, side.y)


## When a play begins or ends, or a walk begins anew in the middle of a swing, the wanted pose jumps. What is shown goes on from its place and speed, and the difference fades away.
func _soften(dt: float, p: PackedVector3Array) -> void:
	if plays.count != _play_count or feet.restarted:
		_play_count = plays.count
		_late = true
		for k in P.SIZE: _rest[k].put(_shown[k] - p[k], _moves[k])
	elif _late:                                  # the new goal moves too, so the rest must not have that speed twice
		_late = false
		for k in P.SIZE: _rest[k].speed -= (p[k] - _wish[k]) / dt
	_wish = p.duplicate()
	for k in P.SIZE:
		p[k] += _rest[k].tick(Vector3.ZERO, 7.5, dt)
		_moves[k] = (p[k] - _shown[k]) / dt
	_shown = p.duplicate()


## The hips come down when a standing leg would be too short, and rise again softly.
func _keep_legs(dt: float, p: PackedVector3Array, hips: Quaternion) -> void:
	var planted := p[P.KNEE].z
	if planted < 0.5:
		_down = 0.0
		return
	var down := 0.0
	for i in 2:
		if p[P.FREE][i] > 0.5: continue
		var j: Vector3 = p[P.HIPS] + hips * Vector3(0.088 * HumanMotionRig.SIDE[i], 0.0, 0.0)
		var w := feet.place[i] - j
		var long := (rig.leg_long[i].x + rig.leg_long[i].y) * 0.9985
		down = maxf(down, -w.y - sqrt(maxf(long * long - w.x * w.x - w.z * w.z, 0.01)))
	_down = maxf(minf(down, 0.12) * smoothstep(0.5, 1.0, planted), _down * exp(-13.0 * dt))
	if _down < 0.00002: _down = 0.0
	p[P.HIPS].y -= _down


## Legs in the air follow the angles of the pose, standing legs their feet. In between, ankle and knee go from one to the other, so a leg is always whole.
func _legs(p: PackedVector3Array) -> void:
	for i in 2:
		var planted := clampf(p[P.KNEE].z * (1.0 - p[P.FREE][i]), 0.0, 1.0)
		var s: float = HumanMotionRig.SIDE[i]
		var l := rig.leg_long[i]
		var to := feet.place[i]
		var sole := feet.turn[i]
		var toe := feet.toe[i]
		var ahead := sole * Vector3.FORWARD
		var knee := (Vector3(ahead.x, 0.0, ahead.z).normalized() * 0.55 + rig.hips * Vector3(_open * s, 0.0, -0.45)).normalized()
		if planted < 0.999:
			var a := p[P.LEG + i]
			var k := p[P.KNEE + i]
			var free := rig.hips * Quaternion(Vector3.RIGHT, a.x) * Quaternion(Vector3.BACK, a.y * s) * Quaternion(Vector3.UP, a.z * s)
			var low_free := free * Quaternion(Vector3.RIGHT, -k.x)
			to = (rig.hip[i] + free * Vector3(0.0, -l.x, 0.0) + low_free * Vector3(0.0, -l.y, 0.0)).lerp(to, planted)
			knee = (free * Vector3.FORWARD).slerp(knee, planted)
			sole = (low_free * Quaternion(Vector3.RIGHT, k.y)).slerp(sole, planted)
			toe *= planted
		if planted < 0.999 and (falls.kind != &"" or posture == &"floor"):       # nothing goes through the floor on its way
			to.y = maxf(to.y, 0.050)
			for again in 4:
				rig.solve(rig.hip[i], to, knee, l.x, l.y, true)
				var deep := 0.052 - rig.hip[i].y - (rig.q * Vector3(0.0, -l.x, 0.0)).y
				if deep < 0.0: break
				knee = (knee + Vector3.UP * (0.15 + deep * 6.0)).normalized()
		rig.solve(rig.hip[i], to, knee, l.x, l.y, true)
		rig.leg(i, rig.q, maxf(rig.bend, 0.02), sole, toe)
		if i == 0: rig.bends.z = rig.bend
		else: rig.bends.w = rig.bend
