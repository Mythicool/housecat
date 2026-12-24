class_name CatMotionPaws
extends RefCounted
## Where the four paws are. A paw that stands is fixed to the floor, or to the moving thing below it, until it steps. That is why nothing slides.
## While the cat travels, the step cycle says when a paw lifts. When it stands or turns, a paw steps as soon as it is too far from its place.
## Paws that a pose takes off the floor (HELD) follow the pose.

enum { DOWN, STEP, HELD }

const P := preload("res://src/cat/cat_motion_poses.gd")
const UP_TO := 0.13              ## a paw finds floors from this much above the cat ..
const DOWN_TO := 0.17            ## .. to this much below

var cat: Cat
var rig: CatMotionRig
var gait: CatMotionGait
var state := PackedInt32Array([DOWN, DOWN, DOWN, DOWN])
var at := PackedVector3Array()           ## the sole, world
var up := PackedVector3Array()           ## normal of the floor below it, world
var way := PackedVector3Array()          ## where the toes point, world
var u := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])               ## how much of a step is done
var held := PackedFloat32Array([1.0, 1.0, 1.0, 1.0])            ## 1 = carries the cat, for the trunk
var load_ := PackedFloat32Array([1.0, 1.0, 1.0, 1.0])           ## how much weight is on it
var slides := false                      ## the paws slide on purpose now (tests do not count that)
var exact := false                       ## the pose wants its paws exactly on their places (sitting)
var hurry := 0.0                         ## the next steps by time take only so many seconds. 0 = a calm step
var calm := 0.0                          ## the next steps by time take at least so many seconds
var idle_shift := Vector3.ZERO           ## a standing cat puts one paw a little elsewhere now and then: x, z in metres, y = number of the paw

# what the legs need, in the space of the cat
var place := PackedVector3Array()        ## the joint above the toes
var foot: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY, Quaternion.IDENTITY, Quaternion.IDENTITY]
var toe := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var flex := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])            ## bends heel or wrist: end of the stance, and the fold in the air
var grip := PackedFloat32Array([1.0, 1.0, 1.0, 1.0])            ## 1 = the toes hold the floor
var slant := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])           ## HELD: the sole is turned up by this angle (1.57 = flat against a wall ahead), set in every picture

var _tip := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])            ## slant, smooth
var _foot_from: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY, Quaternion.IDENTITY, Quaternion.IDENTITY]
var _from_air := PackedByteArray([0, 0, 0, 0])
var _from := PackedVector3Array()        ## where a step began, world
var _from_s := PackedVector3Array()      ## the same in the space that the cat had then
var _out_s := PackedVector3Array()       ## how far the floor would have carried it back during the step, in that space
var _in_s := PackedVector3Array()        ## the same at the end of the step
var _goal := PackedVector3Array()        ## where it will land, world
var _goal_s := PackedVector3Array()      ## the same in the space that the cat will have then
var _aside := PackedVector3Array()       ## how much of that is for an edge
var _goal_up := PackedVector3Array()
var _yaw_from := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])       ## how the paw was turned when it lifted, in the space of the cat
var _yaw_goal := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])       ## how it will be turned when it lands
var _way_to := PackedVector3Array()
var _goal_on: Array[Node3D] = [null, null, null, null]
var _on: Array[Node3D] = [null, null, null, null]
var _mark := PackedVector3Array()
var _time := PackedFloat32Array([0.15, 0.15, 0.15, 0.15])
var _high := PackedFloat32Array([0.03, 0.03, 0.03, 0.03])
var _edge := PackedFloat32Array([0.8, 0.8, 0.8, 0.8])           ## up to this part of the time a paw is up on a higher floor (or: it comes down in this last part)
var _rise := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var _scanned := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])        ## height of the goal at the last look along the way
var _hop := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])            ## what is left of the height that it had before this look
var _was_up := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var _look := PackedInt32Array([0, 0, 0, 0])
var _f := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])              ## place of each paw in its own cycle, 0 = it comes down
var _span := PackedFloat32Array([0.34, 0.34, 0.34, 0.34])       ## part of the cycle that the step takes
var _blend := PackedByteArray([0, 0, 0, 0])                      ## 1 = the bend of heel and toes must go on from what was shown
var _flex_rest := PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])      ## what is left of it: x flex, y toe
var _early := PackedByteArray([0, 0, 0, 0])                      ## 1 = it already stands for its next stance
var _by_time := PackedByteArray([0, 0, 0, 0])                    ## 1 = this step takes _time seconds, whatever the cycle says
var _keep := Vector2.ONE                 ## 1 = a paw leaves the floor (x) and comes down (y) without any speed over the floor, as in a walk. Less in fast gaits
var _dt := 0.0167
var _starts := true
var _fine := PackedByteArray([0, 0, 0, 0])
var _nudge := PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
var _homes := PackedVector3Array()
var _yaws := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var _x := Transform3D.IDENTITY
var _x_was := Transform3D.IDENTITY       ## the same in the picture before
var _inv := Transform3D.IDENTITY
var _v := Vector3.ZERO                   ## speed of the cat in its own space
var _gain := 0.0                         ## how fast it gets faster, along the body
var _turn := 0.0
var _turn_left := 9.0


func _init(of: Cat, r: CatMotionRig, g: CatMotionGait) -> void:
	cat = of
	rig = r
	gait = g
	for l: PackedVector3Array in [at, up, way, place, _from, _from_s, _out_s, _in_s, _goal, _goal_s, _aside, _goal_up, _way_to, _mark, _homes]: l.resize(4)
	up.fill(Vector3.UP)
	_goal_up.fill(Vector3.UP)


## All paws at once on their places, after a jump of the cat through space.
func put_down(x: Transform3D, goal: PackedVector3Array) -> void:
	_x = x
	_inv = x.affine_inverse()
	for i in 4:
		_homes[i] = goal[P.PAW + i]
		_yaws[i] = goal[P.LAY + i].y
		_find_floor(i, x * Vector3(_homes[i].x, 0.0, _homes[i].z))
		_way_to[i] = x.basis * _heading(_yaws[i])
		_put(i)


## x: the cat as it is drawn. goal: the pose that is wanted. now: what is shown. free: 1 for each paw that the pose takes off the floor.
## num: the numbers of the controller, see CatMotion.
func tick(dt: float, x: Transform3D, goal: PackedVector3Array, now: PackedVector3Array, free: PackedByteArray, num: PackedFloat32Array, gain: float) -> void:
	_x_was = _x
	_x = x
	_inv = x.affine_inverse()
	_dt = dt
	_v = Vector3(num[CatMotion.SIDE], 0.0, -num[CatMotion.SPEED])
	_keep = Vector2.ONE.lerp(Vector2(0.45, 0.28), smoothstep(0.5, 2.6, _v.length()))
	_gain = gain
	_turn = num[CatMotion.TURN]
	_turn_left = 1.0
	if cat.wish.length_squared() > 0.01: _turn_left = absf(wrapf(atan2(-cat.wish.x, -cat.wish.z) - cat.yaw, -PI, PI)) + 0.05
	slides = false
	for i in 4:
		_homes[i] = goal[P.PAW + i]
		_yaws[i] = goal[P.LAY + i].y
		if free[i]:
			if state[i] != HELD:
				state[i] = HELD
				u[i] = 0.0
			continue
		if state[i] == HELD: _let_go(i)
		if state[i] == DOWN: _stand(i, dt)
	if gait.moving: _travel(dt)
	else: _settle(dt)
	for i in 4: _result(i, now, dt)


## A paw that followed the pose belongs to the floor again. It stays where it is when it already touches it.
func _let_go(i: int) -> void:
	foot[i] = rig.sole[i]
	_blend[i] = 1
	_nudge[i] = Vector3.ZERO
	var sole := rig.paw[i] - foot[i] * Vector3(0.0, CatMotionRig.SOLE, 0.0)
	var p := _x_was * sole
	_find_floor(i, p)
	if _goal[i].distance_to(p) < 0.014 and (foot[i] * Vector3.UP).y > 0.9:
		_way_to[i] = _x.basis * (foot[i] * Vector3.FORWARD)
		_put(i)
		return
	p = _x * sole                                         # it goes along with the body, also in the moment of a landing
	_find_floor(i, p)
	if hurry > 0.0 and (_goal[i] - p).dot(_x.basis.y) > -0.012:          # the body has pushed it onto the floor: there it stays
		_way_to[i] = _x.basis * (foot[i] * Vector3.FORWARD)
		_put(i)
	else: _lift(i, p, true)


## The leg could not hold this paw in the last picture, even with the heel up.
func _too_far(i: int) -> bool:
	return rig.miss_by[i] > 0.003


func ups() -> int:
	return int(state[0] == STEP) + int(state[1] == STEP) + int(state[2] == STEP) + int(state[3] == STEP)


## Fixes a paw to a place in the world, for example to an edge that it has caught.
func plant(i: int, p: Vector3, normal: Vector3, toes: Vector3) -> void:
	_goal[i] = p
	_goal_up[i] = normal
	_way_to[i] = toes
	_goal_on[i] = null
	_put(i)


# --- standing ---

func _stand(i: int, dt: float) -> void:
	if _on[i] != null:
		if is_instance_valid(_on[i]) and _on[i].is_inside_tree(): at[i] = _on[i].get_global_transform_interpolated() * _mark[i]
		else: _on[i] = null
	if cat.skid > 0.02 and cat.mode == Cat.Mode.GROUND:
		at[i] += _x.basis * _v * (cat.skid * dt)
		slides = true


# --- steps by the cycle ---

## A paw lifts when its time in the cycle has come, or when it is as far behind as it gets in a full stride. It lands when its next time to stand begins.
func _travel(dt: float) -> void:
	var swing := 1.0 - gait.duty
	var far := minf(gait.duty * gait.stride * 0.5 * 1.08 + 0.012, 0.05 + 0.25 * _v.length())       # less when the cat almost turns on the spot
	# in a walk a hind paw lifts a little earlier: a knee that is quite stretched must fold too fast
	var far_hind := minf(gait.duty * gait.stride * 0.5 * lerpf(0.98, 1.08, gait.trot) + lerpf(0.002, 0.012, gait.trot), far)
	var back := -_v.normalized()
	var rush := lerpf(1.3, 1.7, gait.trot)            # a late paw hurries. In a walk only a little, or its knee whips (30 degrees in 1/60 s)
	for i in 4:
		var f := fposmod(gait.phase - gait.land[i], 1.0)
		var was := _f[i]
		_f[i] = f
		if state[i] == HELD: continue
		var most_behind := far if i & 1 == 1 else far_hind
		if f < 0.5 and was >= 0.5: _early[i] = 0
		if state[i] == DOWN:
			if _starts: _early[i] = 1 if f > 1.0 - swing * 0.4 else 0
			var s := _inv * at[i]
			var off := Vector3(s.x - _homes[i].x, 0.0, s.z - _homes[i].z)
			var behind := off.dot(back)
			var due := f >= gait.duty and not _early[i] and (behind > most_behind * 0.25 or f > 0.5 + 0.5 * gait.duty)      # one that came down late stands longer
			var beside := (off - back * behind).length()
			var h := _inv.basis * way[i]
			var twist := absf(angle_difference(atan2(-h.x, -h.z), _yaws[i]))
			var crossed := s.x * (1.0 if i < 2 else -1.0)             # how far it is on the wrong side of the body
			if not due and behind < most_behind and beside < 0.055 and twist < 0.9 and crossed < 0.03 and not ((behind > 0.0 or beside > 0.03) and _too_far(i)): continue
			_lift(i, at[i], false)
			_span[i] = clampf(1.0 - f, swing * lerpf(0.88, 0.72, gait.trot), swing * 1.3)
			_out_s[i] = (_drift(_from_s[i]) * (_span[i] * gait.cycle)).limit_length(1.1)
		var time := _time[i] if _by_time[i] else _span[i] * gait.cycle
		var part := dt / time
		if _by_time[i]: u[i] += part
		else:
			var want := 1.0 if f < 0.5 and u[i] > 0.4 else 1.0 - (1.0 - f) / _span[i]
			u[i] = clampf(want, u[i] + part * 0.5, u[i] + part * lerpf(1.0, rush, minf(u[i] * 2.0, 1.0)))
			_time[i] = clampf(time, 0.09, 0.20)              # when the cat stops now, the step ends by time
		if u[i] >= 0.999:
			_come_down(i)
			_early[i] = 1 if f > 0.5 else 0
		else: _aim(i, (1.0 - u[i]) * time, gait.duty * gait.cycle * 0.5)
	_starts = false


# --- steps by time ---

func _settle(dt: float) -> void:
	_starts = true
	var quick := absf(_turn) > 2.0
	var time := clampf(0.19 - absf(_turn) * 0.011, 0.085, 0.19)
	if hurry > 0.0: time = minf(time, hurry)
	time = maxf(time, calm)
	for i in 4:
		if state[i] != STEP: continue
		if quick: _time[i] = minf(_time[i], maxf(time, 0.05))
		u[i] += dt / _time[i]
		if u[i] >= 0.999: _come_down(i)
		else: _aim(i, (1.0 - u[i]) * _time[i], time * 0.7 if quick else 0.0)
	for i in 4:                                              # out of reach, or far off after a quick turn: it cannot wait for its turn
		if state[i] != DOWN: continue
		var off := _inv * at[i] - _homes[i]
		if _too_far(i) or off.x * off.x + off.z * off.z > 0.0095: _step(i, minf(time, 0.12), 0.0)
	if ups() >= (2 if quick or exact or hurry > 0.0 else 1): return
	var worst := 1.0
	var who := -1
	var room := 0.012 if exact else 0.034
	for i in 4:
		if state[i] != DOWN or state[i ^ 2] == STEP: continue
		var s := _inv * at[i]
		var d := Vector2(s.x - _homes[i].x, s.z - _homes[i].z)
		if int(idle_shift.y) == i: d -= Vector2(idle_shift.x, idle_shift.z)
		var h := _inv.basis * way[i]
		var e := d.length() / room + absf(angle_difference(atan2(-h.x, -h.z), _yaws[i])) / 0.7
		if e > worst:
			worst = e
			who = i
	if who >= 0: _step(who, time, time * 0.7 if quick else 0.0)


func _step(i: int, time: float, half: float) -> void:
	_lift(i, at[i], false)
	_by_time[i] = 1
	_time[i] = time
	_out_s[i] = _drift(_from_s[i]) * time
	_high[i] = clampf(0.012 + 0.16 * (at[i] - _x * _homes[i]).length(), 0.012, 0.035)
	_aim(i, time, half)


# --- one step ---

func _lift(i: int, from: Vector3, from_air: bool) -> void:
	state[i] = STEP
	u[i] = 0.0
	_from[i] = from
	_from_s[i] = _inv * from
	_out_s[i] = Vector3.ZERO
	var h0 := _inv.basis * way[i]
	_yaw_from[i] = atan2(-h0.x, -h0.z) if not from_air else _yaws[i]
	_from_air[i] = 1 if from_air else 0
	_by_time[i] = _from_air[i]
	_foot_from[i] = foot[i]
	_on[i] = null
	_edge[i] = 0.8
	_hop[i] = 0.0
	_look[i] = 0
	_fine[i] = 0
	_nudge[i] = Vector3.ZERO
	_aside[i] = Vector3.ZERO
	_time[i] = 0.16
	_span[i] = 1.0 - gait.duty
	if from_air:
		var h := _from_s[i].y
		_time[i] = clampf(0.035 + absf(h) * 0.5, 0.04, 0.13) if cat.recover > 0.0 or hurry > 0.0 else 0.18
		_high[i] = 0.004
	else:
		var front := i & 1 == 1
		_high[i] = lerpf(lerpf(0.026 if front else 0.020, 0.040 if front else 0.034, gait.trot), 0.066 if front else 0.052, gait.gallop)
		if gait.sneak > 0.5: _high[i] = 0.034 if front else 0.024
		if not front: _high[i] = minf(_high[i], maxf((rig.root[i].y - 0.115) * 0.7, 0.012))       # a low body leaves no room for the knee


## How fast the floor goes by at a place, in the space of the cat.
func _drift(p: Vector3) -> Vector3:
	return -_v - Vector3(p.z, 0.0, -p.x) * _turn


## Where will the paw stand in the middle of its stance? On its place. So it has to land half a stance before that.
## t: seconds until it lands, half: half of the stance in seconds.
func _aim(i: int, t: float, half: float) -> void:
	var a := clampf(_turn * t, -_turn_left, _turn_left)
	var b := clampf(_turn * (t + half), -_turn_left, _turn_left) - a
	var v := Vector3(_v.x, 0.0, _v.z - _gain * t)
	if v.z * _v.z < 0.0: v.z = 0.0
	var home := Vector3(_homes[i].x, 0.0, _homes[i].z)
	if int(idle_shift.y) == i and not gait.moving: home += Vector3(idle_shift.x, 0.0, idle_shift.z)
	home = home.rotated(Vector3.UP, b) + (v * half).limit_length(0.17).rotated(Vector3.UP, b * 0.5)
	if gait.moving and cat.mode == Cat.Mode.GROUND: home = _in_reach(i, home)
	var soft := 1.0 - exp(-lerpf(30.0, 9.0, u[i]) * _dt) if _look[i] > 0 else 1.0          # near the end it goes where it goes
	_look[i] += 1
	_goal_s[i] = _goal_s[i].lerp(home, soft)
	var secs := _time[i] if _by_time[i] or not gait.moving else _span[i] * gait.cycle
	_in_s[i] = _in_s[i].lerp((_drift(home) * secs).limit_length(1.1), soft)
	_yaw_goal[i] = lerpf(_yaw_goal[i], _yaws[i] + b, soft)
	var p := _x * (_goal_s[i].rotated(Vector3.UP, a) + ((_v + v) * (0.5 * t)).limit_length(0.55).rotated(Vector3.UP, a * 0.5))
	var n := _x.basis.y
	if _look[i] % 2 == 1:
		_find_floor(i, p)
		if cat.mode == Cat.Mode.GROUND and u[i] < 0.6 and not _from_air[i] and (_look[i] == 1 or absf(_goal[i].y - _scanned[i]) > 0.012): _scan(i)
	else: _goal[i] = p + _x.basis * _aside[i].rotated(Vector3.UP, a) + n * (_goal[i] - p).dot(n)
	var c := (_inv.basis * (_goal[i] - p)).rotated(Vector3.UP, -a)
	_aside[i] = _aside[i].lerp(Vector3(c.x, 0.0, c.z), 1.0 - exp(-24.0 * _dt))


## A paw never lands so far away that the leg could not hold it.
func _in_reach(i: int, p: Vector3) -> Vector3:
	var foot_at := p + Vector3(0.0, CatMotionRig.SOLE, 0.0)
	var w := foot_at - rig.joint_for(i, foot_at)
	var most := rig.reach[i] - 0.007 - minf(0.2 * absf(_rise[i]), 0.012)         # on stairs the trunk goes up at the same time
	var flat := Vector3(w.x, 0.0, w.z)
	var wide := sqrt(maxf(most * most - w.y * w.y, 0.0025))
	return p if flat.length() <= wide else p - flat * (1.0 - wide / flat.length())


## Feels the floor along the way of a step. A paw goes up just in time for an edge, and comes down as soon as it is past it. Over a small thing it lifts higher.
func _scan(i: int) -> void:
	_scanned[i] = _goal[i].y
	if _look[i] > 1: _hop[i] = INF
	var way_to := _goal[i] - _from[i]
	var rise := way_to.y
	way_to.y = 0.0
	_edge[i] = 0.8
	if way_to.length_squared() < 0.0016: return
	var needs: Array[Vector2] = []                        # x part of the way, y height that the sole needs there
	var margin := 0.02 / way_to.length()
	for k in 7:
		var part := (k + 1) / 8.0
		var q := _from[i] + way_to * part
		var h := _feel(q + Vector3.UP * (maxf(rise, 0.0) + 0.09), q + Vector3.UP * (minf(rise, 0.0) - 0.02))
		if h.is_empty(): continue
		var high: float = (h.position as Vector3).y - _from[i].y
		if high < minf(rise, 0.0) + 0.008: continue
		needs.append(Vector2(clampf(part - margin * 1.4 - 0.06, 0.02, 0.98), high + 0.006))         # the toes are ahead of the place that is meant
		needs.append(Vector2(clampf(part + margin * 0.6 + 0.06, 0.02, 0.98), high + 0.006))
	if needs.is_empty(): return
	var lacks := 0.0
	for late: float in [0.8, 0.65, 0.5, 0.38, 0.28]:
		_edge[i] = late
		lacks = 0.0
		for need in needs:
			var t := 0.5 - sin(asin(1.0 - 2.0 * need.x) / 3.0)             # when the paw is there
			lacks = maxf(lacks, (need.y - _height(i, t, rise)) / maxf(_arc(t), 0.25))
		if lacks <= 0.0: return
	_high[i] = minf(_high[i] + lacks, 0.09)


## Height of the sole over the place where the step began.
func _height(i: int, t: float, rise: float) -> float:
	return rise * (smoothstep(0.0, _edge[i], t) if rise > 0.0 else smoothstep(1.0 - _edge[i], 1.0, t)) + _arc(t) * _high[i]


static func _arc(t: float) -> float:
	return smoothstep(0.0, 0.44, t) * (1.0 - smoothstep(0.46, 1.0, t))


## The step is over: the paw stands where it is now.
func _come_down(i: int) -> void:
	var n := _x.basis.y
	var p := _x * (_goal_s[i] + _aside[i])
	p += n * (_goal[i] - p).dot(n)
	var h := _feel(p + n * 0.05, p - n * 0.05)
	_goal[i] = h.position if not h.is_empty() else p
	if not h.is_empty(): _goal_up[i] = h.normal
	_way_to[i] = _x.basis * _heading(_yaw_goal[i])
	_put(i)


## Looks for the floor below a place. At an edge the paw comes nearer to the body until there is something to stand on.
func _find_floor(i: int, p: Vector3) -> void:
	var n := _x.basis.y
	var mid := _x.origin + (_x.basis.z * 0.05 if i & 1 == 0 else -_x.basis.z * 0.05)
	for k in 4:
		var q := p.lerp(mid, 0.28 * k) + _nudge[i]
		var h := _feel(q + n * UP_TO, q - n * DOWN_TO)
		if h.is_empty() or (h.normal as Vector3).dot(n) < 0.4: continue
		_goal[i] = h.position
		_goal_up[i] = h.normal
		if u[i] > 0.35 and _fine[i] < 3:
			_fine[i] += 1
			_nudge[i] += _off_the_edge(q, h.position, n)
		var b: Object = h.collider
		_goal_on[i] = b if b is AnimatableBody3D or b is RigidBody3D else null
		return
	_goal[i] = p
	_goal_up[i] = n
	_goal_on[i] = null


## A paw does not stand half in the air. Returns how far it has to move away from an edge.
func _off_the_edge(p: Vector3, floor_at: Vector3, n: Vector3) -> Vector3:
	var d := -_x.basis.z
	for s: float in [1.0, -1.0]:
		var q := p + d * (0.026 * s)
		var h := _feel(q + n * UP_TO, q - n * DOWN_TO)
		if h.is_empty() or (floor_at - (h.position as Vector3)).dot(n) > 0.018: return d * (-0.030 * s)
	return Vector3.ZERO


func _feel(a: Vector3, b: Vector3) -> Dictionary:
	if cat.mode == Cat.Mode.CLIMB: return cat.climb.feel(a, b)
	return cat.ray(a, b, World.SOLID | World.L_PROPS)


func _put(i: int) -> void:
	state[i] = DOWN
	u[i] = 0.0
	at[i] = _goal[i]
	up[i] = _goal_up[i]
	way[i] = _way_to[i]
	load_[i] = 0.0
	_on[i] = _goal_on[i] if is_instance_valid(_goal_on[i]) else null
	if _on[i]: _mark[i] = _on[i].get_global_transform_interpolated().affine_inverse() * at[i]


static func _heading(yaw: float) -> Vector3:
	return Vector3(-sin(yaw), 0.0, -cos(yaw))


# --- what the legs need ---

func _result(i: int, now: PackedVector3Array, dt: float) -> void:
	var front := i & 1 == 1
	if state[i] == HELD:
		var yaw := now[P.LAY + i].y
		_tip[i] = lerpf(_tip[i], slant[i], 1.0 - exp(-20.0 * dt))
		foot[i] = foot[i].slerp(Quaternion(Vector3.UP, yaw) * Quaternion(Vector3.RIGHT, _tip[i]), 1.0 - exp(-26.0 * dt))
		place[i] = now[P.PAW + i] + foot[i] * Vector3(0.0, CatMotionRig.SOLE, 0.0)
		at[i] = _x * now[P.PAW + i]
		if cat.skid > 0.0: slides = true
		held[i] = 0.0
		grip[i] = move_toward(grip[i], 0.0, dt * 9.0)
		load_[i] = move_toward(load_[i], 0.0, dt * 8.0)
		flex[i] = move_toward(flex[i], 0.0, dt * 9.0)
		var room := -0.3 * now[P.BEND].z
		if cat.mode == Cat.Mode.GROUND: room = maxf(room, _hang(now[P.PAW + i].y))
		toe[i] = move_toward(toe[i], room, dt * 9.0)
		return
	var s: Vector3
	var n: Vector3
	var d: Vector3
	var fold := 0.0
	var off := 0.0                                        # 1 = the toes are free of the floor
	var over := 0.0                                       # how high the sole is
	if state[i] == DOWN:
		s = _inv * at[i]
		n = _inv.basis * up[i]
		d = _inv.basis * way[i]
		held[i] = move_toward(held[i], 1.0, dt * 16.0)
		load_[i] = move_toward(load_[i], 1.0, dt * 14.0)
	else:
		var t := u[i]
		var a := _from_s[i]
		var b := _goal_s[i] + _aside[i]
		var from_y := (_inv * _from[i]).y
		var rise := (_inv * _goal[i]).y - from_y
		_rise[i] = rise if t < 0.08 else lerpf(_rise[i], rise, 1.0 - exp(-24.0 * dt))        # the place where it lands may change to another stair
		rise = _rise[i]
		var e := t * t * (3.0 - 2.0 * t)
		s = a + (b - a) * e + _out_s[i] * (_keep.x * t * (1.0 - t) * (1.0 - t)) - _in_s[i] * (_keep.y * t * t * (1.0 - t))
		over = _arc(t) * _high[i]
		var up_now := _height(i, t, rise)
		if _hop[i] == INF: _hop[i] = _was_up[i] - up_now                                  # after a new look the paw goes on from where it is
		_hop[i] *= exp(-18.0 * dt)
		s.y = from_y + up_now + _hop[i] * (1.0 - smoothstep(0.7, 1.0, t))
		_was_up[i] = s.y - from_y
		if _from_air[i] and from_y > 0.10 and front: s.z -= sin(PI * t) * 0.4 * from_y          # from the face to the floor: around, not through the chest
		n = _inv.basis * up[i].lerp(_goal_up[i], smoothstep(0.3, 0.8, t))
		d = _heading(lerpf(_yaw_from[i], _yaw_goal[i], e))
		fold = smoothstep(0.0, 0.40, t) * (1.0 - smoothstep(0.42, 0.86, t)) * clampf(_high[i] / 0.03, 0.4, 1.35)
		off = smoothstep(0.0, 0.14, t) * (1.0 - smoothstep(0.84, 1.0, t))
		held[i] = 0.0
		load_[i] = move_toward(load_[i], 0.0, dt * 14.0)
	var q := Quaternion(Vector3.UP, atan2(-d.x, -d.z))
	if n.y < 0.999: q = Quaternion(Vector3.UP, n.normalized()) * q
	# behind the body the heel comes up first while the toes stay, ahead of the body the paw reaches
	var r := rig.root[i]
	var back := atan2(s.z - r.z, maxf(r.y - s.y, 0.03))
	var roll: float
	if front: roll = -clampf((back - 0.10) * 1.75, 0.0, 1.25) + clampf((-back - 0.32) * 0.5, 0.0, 0.25)
	else: roll = -clampf((back - 0.06) * 1.05, 0.0, 0.78) + clampf((-back - 0.25) * 0.4, 0.0, 0.2)
	if state[i] == DOWN: grip[i] = move_toward(grip[i], 1.0, dt * 14.0)
	else: grip[i] = 1.0 - smoothstep(0.0, 0.35, u[i]) if not _from_air[i] else 0.0
	var old := Vector3(flex[i], toe[i], 0.0)
	flex[i] = roll - fold * (1.25 if front else 0.42)
	toe[i] = off * ((flex[i] * 0.72 if front else -0.75 * fold + roll * 0.8) + 0.30 * smoothstep(0.6, 0.9, u[i]))
	if state[i] == STEP: toe[i] = maxf(toe[i], _hang(over))
	if _blend[i]:
		_flex_rest[i] = old - Vector3(flex[i], toe[i], 0.0)
		_blend[i] = 0
	if _flex_rest[i] != Vector3.ZERO:
		_flex_rest[i] = _flex_rest[i] * exp(-15.0 * dt) if _flex_rest[i].length_squared() > 0.00001 else Vector3.ZERO
		flex[i] += _flex_rest[i].x
		toe[i] += _flex_rest[i].y
	_tip[i] = 0.0
	if state[i] == STEP and _from_air[i]: q = _foot_from[i].slerp(q, smoothstep(0.0, 0.8, u[i]))
	foot[i] = q
	place[i] = s + q * Vector3(0.0, CatMotionRig.SOLE, 0.0)
	now[P.PAW + i] = s


## How far the toes may hang down (-) when the sole is this high, without going into the floor.
static func _hang(high: float) -> float:
	return 0.38 - asin(clampf((high + CatMotionRig.SOLE - 0.002) / 0.0217, 0.0, 1.0))
