class_name HumanMotionFeet
extends RefCounted
## Where the two feet are, and how Robin walks. A foot that stands is fixed in the world until it steps. That is why nothing slides.
##
## Walking: the way travelled drives the step cycle ("phase", 0 = the left heel comes down, half a cycle later the right one). A foot stands for the share DUTY:
## it lands with the toes up, rolls around the heel, is flat, then the heel rises around the ball of the foot while the toes stay on the floor.
## The place of the next step is worked out on the way itself, so steps fit into curves and the last step ends beside the other foot.
## Standing and turning on the spot: a foot steps when it is too far from its place below the body. The hips move above the other foot first.

const P := preload("res://src/human/human_motion_poses.gd")
enum { DOWN, STEP }
enum { SPEED, STRIDE, DUTY, LAND, PUSH, RISE, LIFT, WIDE, SINK, BOB, SWAY, TWIST, LIST, SWING, ELBOW, RAISE, OUT, LEAN, SLUMP, NOD, NUMBERS }

## speed m/s, step length = STRIDE * sqrt(speed), share that a foot stands, toes up at the landing, heel up at the end, heel always up (degrees), height of a step, half the width (m),
## hips lower (m), hips up and down, hips to the side (m), turn and tilt of the hips, swing of the arms, elbow, arms ahead, arms out, trunk ahead, back round, head down (degrees)
const STYLES := {
	&"walk": [0.95, 0.60, 0.62, 18.0, 55.0, 0.0, 1.0, 0.052, 0.0, 1.0, 0.022, 4.5, 3.6, 15.0, 17.0, -2.0, 11.0, 3.0, 0.0, -3.0],
	&"tired": [0.52, 0.50, 0.69, 6.0, 32.0, 0.0, 0.42, 0.068, 0.012, 0.6, 0.030, 2.4, 3.0, 5.0, 12.0, 1.0, 9.0, 4.0, 17.0, -17.0],
	&"hurry": [1.65, 0.62, 0.585, 20.0, 58.0, 0.0, 1.1, 0.042, 0.004, 0.85, 0.016, 6.0, 3.6, 24.0, 56.0, -9.0, 14.0, 8.0, 3.0, -2.0],
	&"blind": [0.80, 0.40, 0.66, 4.0, 26.0, 0.0, 0.9, 0.080, 0.022, 0.7, 0.036, 3.0, 4.0, 2.0, 30.0, 4.0, 20.0, 1.0, 3.0, 2.0],
	&"chase": [2.15, 0.66, 0.53, 10.0, 62.0, 0.0, 1.9, 0.036, 0.020, 1.0, 0.014, 7.0, 4.0, 30.0, 84.0, 14.0, 20.0, 15.0, 2.0, 4.0],
	&"tiptoe": [0.42, 0.60, 0.70, 0.0, 12.0, 34.0, 2.7, 0.060, 0.032, 0.5, 0.032, 2.0, 1.5, 4.0, 62.0, 16.0, 30.0, 7.0, 10.0, -14.0],
}
const HOME := 0.098              ## half the distance of standing feet
const OUTWARD := 0.12            ## the toes point outwards a little, radians
const BEFORE := 0.21             ## from the ankle to a thing before the toes ..
const BEHIND := 0.13             ## .. and to one behind the heel
const BALL := Vector3(0.008, 0.024, -0.120)      ## what a foot turns around, from the floor below the ankle: the joint of the toes ..
const HEEL := Vector3(0.0, 0.036, 0.018)         ## .. and the middle of the round heel
const ANKLE := Vector3(0.0, 0.080, 0.0)
const D := PI / 180.0

signal landed(i: int, at: Vector3, surf: StringName)

var style: StringName = &"walk"
var s := PackedFloat32Array()    ## the numbers of the style, blended
var _s := PackedFloat32Array()   ## the same, a little ahead: two soft steps, so that a change begins softly too
var phase := 0.0
var go := 0.0                    ## 0 stands .. 1 walks
var gain := 0.0                  ## 0 .. 1, how much of a full step a slow step is
var walks := false
var restarted := false           ## the cycle has just jumped to another place, while the body still swings
var state := PackedInt32Array([DOWN, DOWN])
var at := PackedVector3Array([Vector3.ZERO, Vector3.ZERO])       ## the floor below the ankle of a flat foot, world
var yaw := PackedFloat32Array([0.0, 0.0])
var u := PackedFloat32Array([0.0, 0.0])                          ## how much of a step is done
var busy := false                ## a foot is in the air or will soon be
var heel_up := 0.0               ## for squatting: the heels rise, radians

# what the legs need, in the space of the human
var place := PackedVector3Array([Vector3.ZERO, Vector3.ZERO])    ## the ankles
var turn: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]
var toe := PackedFloat32Array([0.0, 0.0])
var shift := HumanSpring.new()   ## the hips move above the standing foot

var _from := PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
var _yaw_from := PackedFloat32Array([0.0, 0.0])
var _goal := PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
var _yaw_goal := PackedFloat32Array([0.0, 0.0])
var _surf: Array[StringName] = [&"wood", &"wood"]
var _plan := PackedVector3Array([Vector3.ZERO, Vector3.ZERO])    ## the goal of the picture before. When a new order moves it far, the foot goes over softly
var _plan_yaw := PackedFloat32Array([0.0, 0.0])
var _aside: Array[HumanSpring] = [HumanSpring.new(), HumanSpring.new()]
var _aside_yaw: Array[HumanSpring] = [HumanSpring.new(), HumanSpring.new()]
var _p := Vector3.ZERO           ## a place for a foot, from _aim() or _home()
var _y := 0.0
var _s_goal := 0.0
var _late := 0.0                 ## metres that a standing foot is farther behind than the cycle thinks
var _s_next := PackedFloat32Array([0.0, 0.0])
var _timed := PackedByteArray([0, 0])                            ## 1 = a step on the spot: it takes _time seconds
var _time := PackedFloat32Array([0.45, 0.45])
var _ready := PackedByteArray([1, 1])                            ## 0 = it has come down and waits until the cycle has begun again
var _since := PackedFloat32Array([1.0, 1.0])                     ## cycles since it came down
var _big := PackedFloat32Array([1.0, 1.0])
var _pitch := PackedFloat32Array([0.0, 0.0])
var _high := PackedFloat32Array([0.0, 0.0])
var _rest: Array[HumanSpring] = [HumanSpring.new(), HumanSpring.new()]        ## what is left of the old turn (x) and height (y) of a foot after a sudden change
var over := Vector3.ZERO         ## see Human.over
var _cross := PackedFloat32Array([0.0, 0.0])     ## how high this step has to go to get over a thing, 0 = a normal step
var _s_at := PackedFloat32Array([0.0, 0.0])      ## the place of a foot on the way, metres
var _next := -1                  ## this foot steps as soon as the hips are above the other one
var _wait := 0.0
var _pause := 0.0
var _yaw := 0.0
var _way: Human.Way
var _x := Transform3D.IDENTITY
var _floor := 0.0


func _init() -> void:
	s = PackedFloat32Array(STYLES.walk)
	_s = s.duplicate()


## Both feet at once below the body, after a jump through space.
func put_down(x: Transform3D) -> void:
	_x = x
	_yaw = x.basis.get_euler().y
	_floor = x.origin.y
	walks = false
	go = 0.0
	gain = 0.0
	_next = -1
	shift.put(Vector3.ZERO)
	for i in 2:
		state[i] = DOWN
		_ready[i] = 1
		yaw[i] = _yaw - OUTWARD * HumanMotionRig.SIDE[i]
		at[i] = _on_floor(i, x * Vector3(HOME * HumanMotionRig.SIDE[i], 0.0, HumanMotionPoses.ANKLE_BACK))
		_rest[i].put(Vector3.ZERO)
		_pitch[i] = 0.0
		_high[i] = 0.0


## The feet slide over the floor with the body: places in the space of the human. For who stands on something wet.
func glide(x: Transform3D, left: Vector3, right: Vector3) -> void:
	for i in 2:
		if state[i] == STEP: _change(i, func() -> void: state[i] = DOWN)
		_ready[i] = 1
		at[i] = _on_floor(i, x * (left if i == 0 else right))
		yaw[i] = _yaw - OUTWARD * HumanMotionRig.SIDE[i]
	_next = -1


## Half the length of a cycle at a speed.
func step_long(v: float) -> float: return maxf(s[STRIDE] * sqrt(maxf(v, 0.0)), 0.20)


## x: the human as it is drawn. way: null or the way with the metres that are done. to_yaw: where the body will look in the end. free: Robin stands on the feet and may step.
func tick(dt: float, x: Transform3D, v: float, way: Human.Way, gone: float, to_yaw: float, free: bool) -> void:
	_x = x
	_yaw = x.basis.get_euler().y
	_floor = x.origin.y
	if way != _way:                              # places on the old way mean nothing on the new one
		_way = way
		for i in 2: _s_at[i] = gone + (at[i] - x.origin).dot(-x.basis.z)
	var goal: Array = STYLES[style]
	var e := 1.0 - exp(-10.0 * dt)
	for k in NUMBERS:
		if s[k] == goal[k] and _s[k] == goal[k]: continue
		_s[k] = goal[k] if absf(goal[k] - _s[k]) < 0.0002 else lerpf(_s[k], goal[k], e)
		s[k] = _s[k] if absf(_s[k] - s[k]) < 0.0002 else lerpf(s[k], _s[k], e)
	var was := walks
	restarted = false
	walks = way != null and way.length - gone > 0.004 and (v > (0.05 if was else 0.10) or absf(angle_difference(_yaw, way.yaw(gone + 0.12))) < 0.75)          # else Robin turns on the spot first
	go = move_toward(go, 1.0 if walks and v > 0.04 else 0.0, dt * (3.2 if walks else 2.6))
	gain = lerpf(gain, clampf(v / 0.75, 0.0, 1.0), 1.0 - exp(-9.0 * dt)) if walks or gain > 0.001 else 0.0
	_pause -= dt
	if walks:
		if not was: _set_off(way, gone)
		_travel(dt, v, way, gone)
	else:
		if was: _halt()
		if free: _settle(dt, to_yaw)
	busy = state[0] == STEP or state[1] == STEP or _next >= 0
	_above(dt, free)
	for i in 2: _result(i, dt)


# --- walking ---

func _set_off(way: Human.Way, gone: float) -> void:
	_next = -1
	_late = 0.0
	restarted = go > 0.001
	var first := 0 if angle_difference(_yaw, way.yaw(gone + 0.4)) > 0.0 else 1        # a turn to the left begins with the left foot
	var ahead := (way.at(gone + 0.4) - _x.origin).normalized()
	if absf((at[0] - at[1]).dot(ahead)) > 0.04: first = 0 if (at[0] - at[1]).dot(ahead) < 0.0 else 1        # or the foot that is behind
	for i in 2:
		if state[i] == STEP: first = i
	phase = fposmod(s[DUTY] - (0.055 if state[first] == DOWN else -u[first] * (1.0 - s[DUTY])) - 0.5 * first, 1.0)
	for i in 2:
		_ready[i] = 1
		_since[i] = 1.0
		_timed[i] = 0
	for i in 2: _rest[i].put(Vector3(_pitch[i] - _want(i), _high[i] - _rise(i), 0.0))


func _halt() -> void:
	_pause = 0.10
	for i in 2:
		if state[i] == DOWN: _rest[i].put(Vector3(_pitch[i] - _want(i), _high[i], 0.0))


## Something about the turn of a foot changes suddenly. The difference fades away.
func _change(i: int, what: Callable) -> void:
	what.call()
	_rest[i].put(Vector3(_pitch[i] - _want(i), _high[i] - _rise(i), 0.0))


func _travel(dt: float, v: float, way: Human.Way, gone: float) -> void:
	var stride := 2.0 * step_long(v)
	var step := v * dt / stride
	var duty := s[DUTY]
	var late := 0.0                              # a foot that is left farther behind than the cycle thinks: the cycle hurries, before the leg gets too short
	for i in 2:
		if state[i] == DOWN and _ready[i] == 1: late = maxf(late, _x.basis.z.dot(at[i] - _x.origin) + 0.02 - (fposmod(phase + 0.5 * i, 1.0) - 0.26) * stride)
	_late += (minf(late, 0.25) - _late) * (1.0 - exp(-14.0 * dt))
	step += _late / stride * minf(dt * 9.0, 1.0) * smoothstep(0.1, 0.4, v) * smoothstep(0.25, 0.60, way.length - gone)      # not at the end, where the steps get short on purpose
	phase = fposmod(phase + step, 1.0)
	for i in 2:
		var f := fposmod(phase + 0.5 * i, 1.0)
		_since[i] += step
		if state[i] == DOWN:
			if f < duty: _ready[i] = 1
			elif _ready[i] == 1:
				_aim(i, way, gone, (1.0 - f) * stride, stride)
				if _p.distance_to(at[i]) > 0.03: _lift(i, false)
				else: _change(i, func() -> void: _ready[i] = 0)
		else:
			u[i] = minf(u[i] + maxf(step / (1.0 - duty), dt / (0.85 if style == &"tiptoe" else 0.62)), 1.0)
			if u[i] < 0.86:
				_aim(i, way, gone, (1.0 - u[i]) * (1.0 - duty) * stride, stride)
			else:                                # the goal stays now, but what is left of a correction still fades
				_p = _plan[i]
				_y = _plan_yaw[i]
			_follow(i, dt)
			if u[i] >= 1.0: _land(i)


## Where foot i comes down when the body still travels "left" metres until then.
func _aim(i: int, way: Human.Way, gone: float, left: float, stride: float) -> void:
	var body := minf(gone + left, way.length)
	var ahead := 0.26 * stride + 0.056
	var there := minf(body + ahead, way.length)
	if over.z > 0.0 and state[i] == DOWN: _cross[i] = 0.0
	if over.z > 0.0 and there > over.x - BEFORE and _s_at[i] < over.x:            # no foot comes down on what lies there: one step ends before it, the next one behind it
		var other := 1 - i
		if _cross[i] > 0.0 or state[i] == DOWN and _s_at[other] > over.x - BEFORE - 0.10 and state[other] == DOWN:
			there = maxf(there, over.y + BEHIND)
			_cross[i] = over.z
		else: there = maxf(over.x - BEFORE, _s_at[i])
	var last := smoothstep(way.length - 0.10, way.length, there)
	var y := way.yaw(there)
	var side: float = HumanMotionRig.SIDE[i]
	var b := Basis(Vector3.UP, y)
	var p := way.at(there) + b * Vector3(side * lerpf(s[WIDE], HOME, last), 0.0, HumanMotionPoses.ANKLE_BACK)
	_p = _on_floor(i, p)
	_y = y - OUTWARD * side * lerpf(0.7, 1.0, last)
	_s_goal = there
	_big[i] = lerpf(_big[i], clampf((there - body) / 0.26, 0.15, 1.0), 0.15) if state[i] == STEP else clampf((there - body) / 0.26, 0.15, 1.0)


## A foot in the air goes to the place in _p and _y. A sudden change of the plan fades in.
func _follow(i: int, dt: float) -> void:
	var far := _plan[i] - _p
	if far.length() > 0.9 * dt: _aside[i].put(_aside[i].at + far, _aside[i].speed)
	var bent := angle_difference(_y, _plan_yaw[i])
	if absf(bent) > 4.0 * dt: _aside_yaw[i].put(_aside_yaw[i].at + Vector3(bent, 0.0, 0.0), _aside_yaw[i].speed)
	_plan[i] = _p
	_plan_yaw[i] = _y
	if u[i] < 0.86 or state[i] == DOWN: _s_next[i] = _s_goal
	_goal[i] = _p + _aside[i].tick(Vector3.ZERO, 14.0, dt)
	_yaw_goal[i] = _y + _aside_yaw[i].tick(Vector3.ZERO, 14.0, dt).x


## Begins a step to the place in _p and _y.
func _lift(i: int, timed: bool) -> void:
	_plan[i] = _p
	_plan_yaw[i] = _y
	_goal[i] = _p
	_yaw_goal[i] = _y
	_aside[i].put(Vector3.ZERO)
	_aside_yaw[i].put(Vector3.ZERO)
	_change(i, func() -> void:
		state[i] = STEP
		u[i] = 0.0
		_from[i] = at[i]
		_yaw_from[i] = yaw[i]
		_timed[i] = 1 if timed else 0)


func _land(i: int) -> void:
	at[i] = _goal[i]
	yaw[i] = _yaw_goal[i]
	_s_at[i] = _s_next[i]
	_cross[i] = 0.0
	_change(i, func() -> void:
		state[i] = DOWN
		_ready[i] = 0
		_since[i] = 0.0)
	_pause = 0.05
	landed.emit(i, at[i], _surf[i])


# --- standing ---

func _settle(dt: float, to_yaw: float) -> void:
	for i in 2:
		if state[i] == DOWN: continue
		u[i] = minf(u[i] + dt / (_time[i] if _timed[i] == 1 else 0.55), 1.0)
		if u[i] < 0.75:
			_home(i, to_yaw, (1.0 - u[i]) * _time[i])
			_follow(i, dt)
		if u[i] >= 1.0: _land(i)
	if state[0] == STEP or state[1] == STEP: return
	if _next >= 0:
		_wait -= dt
		if _wait <= 0.0:
			_home(_next, to_yaw, _time[_next])
			_lift(_next, true)
			_next = -1
		return
	if _pause > 0.0: return
	var left := angle_difference(_yaw, to_yaw)
	var turns := absf(left) > 0.12
	var worst := 1.0
	for i in 2:
		_home(i, to_yaw, 0.0)
		var off := Vector2(_p.x - at[i].x, _p.z - at[i].z).length()
		var bent := absf(angle_difference(yaw[i], _y))
		var score := off / (0.09 if turns else 0.035) + bent / (0.50 if turns else 0.16)
		if turns and (i == 0) == (left > 0.0): score *= 1.5          # the foot on the inside opens the turn
		if score <= worst: continue
		worst = score
		_next = i
		_time[i] = clampf(0.30 + 0.5 * off + 0.10 * bent, 0.30, 0.55) * (1.35 if style == &"tired" else 1.0)
		_wait = 0.07 if turns else 0.13
		_big[i] = clampf(off / 0.3 + bent * 0.25, 0.25, 0.9)


## The place of a foot below the body, as the body will stand in some seconds.
func _home(i: int, to_yaw: float, seconds: float) -> void:
	var side: float = HumanMotionRig.SIDE[i]
	var y := _yaw + clampf(angle_difference(_yaw, to_yaw), -Human.TURN * seconds, Human.TURN * seconds)
	_p = _on_floor(i, _x.origin + Basis(Vector3.UP, y) * Vector3(side * HOME, 0.0, HumanMotionPoses.ANKLE_BACK))
	_y = y - OUTWARD * side


## The weight goes to the foot that stands.
func _above(dt: float, free: bool) -> void:
	var inv := _x.affine_inverse()
	var want := Vector3.ZERO
	if free and not walks:
		var on := -1
		if _next >= 0: on = 1 - _next
		elif state[0] == STEP and u[0] < 0.7: on = 1
		elif state[1] == STEP and u[1] < 0.7: on = 0
		if on >= 0:
			var p := inv * at[on]
			want = Vector3(p.x * 0.42, 0.0, (p.z - HumanMotionPoses.ANKLE_BACK) * 0.6)
		else:
			var m := inv * ((at[0] + at[1]) * 0.5)
			want = Vector3(m.x, 0.0, m.z - HumanMotionPoses.ANKLE_BACK) * 0.7
	shift.tick(want.limit_length(0.10), 9.0, dt)


# --- the shape of a step ---

static func _ease(a: float) -> float: return smoothstep(0.0, 1.0, a)


## Turn of the foot that the cycle wants now, radians, + = toes up.
func _want(i: int) -> float:
	var up := s[RISE] * D * maxf(go, 0.0)
	if state[i] == STEP and _timed[i] == 1: return -0.42 * _big[i] * _ease(u[i] / 0.3) * (1.0 - _ease((u[i] - 0.3) / 0.5)) - up - heel_up
	var amount := lerpf(0.35, 1.0, gain)
	var push := s[PUSH] * D * amount
	var land := s[LAND] * D * amount * _big[i]
	if state[i] == STEP: return -push * (1.0 - _ease(u[i] / 0.72)) + land * _ease((u[i] - 0.5) / 0.45) - up - heel_up
	if not walks: return -up - heel_up
	var x := clampf((fposmod(phase + 0.5 * i, 1.0) / s[DUTY] - 0.55) / 0.45, 0.0, 1.0) if _ready[i] == 1 else 0.0
	return land * (1.0 - _ease(_since[i] / (0.15 * s[DUTY]))) - push * _ease(x * x) - up - heel_up


## Height of a foot in the air that the step wants now.
func _rise(i: int) -> float:
	if state[i] == DOWN: return 0.0
	var k := u[i]
	if _cross[i] > 0.0: return (_cross[i] + 0.05) * _ease(k / 0.34) * (1.0 - _ease((k - 0.74) / 0.26))
	var top := 0.038 * s[LIFT] * clampf(0.45 + _from[i].distance_to(_goal[i]), 0.6, 1.0) if _timed[i] == 0 else 0.030 + 0.030 * _big[i]
	return top * _ease(k / 0.3) * (1.0 - 0.70 * _ease((k - 0.35) / 0.4)) * (1.0 - _ease((k - 0.8) / 0.2))


func _result(i: int, dt: float) -> void:
	var inv := _x.affine_inverse()
	var side: float = HumanMotionRig.SIDE[i]
	var rest := _rest[i].tick(Vector3.ZERO, 14.0, dt)
	var pitch := _want(i) + rest.x
	var high := maxf(_rise(i) + rest.y, 0.0)
	_pitch[i] = pitch
	_high[i] = high
	var p := at[i]
	var y := yaw[i]
	var on_heel := 1.0 - clampf(s[RISE] * go * 0.1 + heel_up * 8.0, 0.0, 1.0)            # who squats or goes on tiptoe comes down on the ball of the foot
	var round_heel := on_heel if pitch > 0.0 else 0.0
	var flat := 1.0
	if state[i] == STEP:
		var k := u[i]
		var e := _ease(k) if _cross[i] == 0.0 else _ease((k - 0.12) / 0.74)
		p = _from[i].lerp(_goal[i], e)
		p.y = lerpf(_from[i].y, _goal[i].y, _ease(k / 0.6))
		y = lerp_angle(_yaw_from[i], _yaw_goal[i], _ease(k * 1.15))
		round_heel = e * on_heel
		flat = 1.0 - _ease(k / 0.35)
	var ball := Vector3(BALL.x * side, BALL.y, BALL.z)
	var pivot := ball.lerp(HEEL, round_heel)
	var r := Quaternion(Vector3.RIGHT, pitch)
	var here := pivot + r * (ANKLE - pivot) + Vector3(0.0, 0.0, HEEL.y * maxf(pitch, 0.0) * round_heel)         # the round heel rolls, it does not turn on one spot
	var w := Quaternion(Vector3.UP, y)
	place[i] = inv * (p + w * here + Vector3(0.0, high, 0.0))
	turn[i] = inv.basis.get_rotation_quaternion() * w * r
	toe[i] = clampf(-pitch, 0.0, 0.9) * flat + 0.10 * (1.0 - flat)


## The floor below a point, also a rug. Everything that is no floor counts as the plain floor.
func _on_floor(i: int, p: Vector3) -> Vector3:
	p.y = _floor
	var h := World.ray(p + Vector3.UP * 0.30, p + Vector3.DOWN * 0.12)
	if h.is_empty(): return p
	if h.normal.y > 0.8 and absf(h.position.y - _floor) < 0.07:
		p.y = h.position.y
		_surf[i] = World.surface(h.collider)
	return p


# --- what the rest of the body does in a walk ---

## Adds the swing of hips, back and arms to a pose.
func sway(p: PackedVector3Array) -> void:
	if go <= 0.0005: return
	var w := phase * TAU
	var a := _ease(go)
	var part := a * lerpf(0.45, 1.0, gain)
	var long := step_long(lerpf(0.2, maxf(s[SPEED], 0.2), gain))
	p[P.HIPS].x -= part * s[SWAY] * cos(w - 0.31 * TAU)
	p[P.HIPS].y += a * (-0.053 * long * long - s[SINK]) + part * 0.047 * long * long * s[BOB] * cos(2.0 * (w - 0.30 * TAU))
	var yaw_hips := -part * s[TWIST] * D * cos(w)
	var list := -part * s[LIST] * D * cos(w - 0.20 * TAU)
	var yaw_chest := part * s[TWIST] * 1.1 * D * cos(w - 0.03 * TAU)
	p[P.TURN] += Vector3(-0.55 * s[LEAN] * D * a, yaw_hips, list)
	p[P.LOW] += Vector3((-0.35 * s[SLUMP] - 0.30 * s[LEAN]) * D * a, 0.45 * (yaw_chest - yaw_hips), -0.65 * list)
	p[P.HIGH] += Vector3((-0.65 * s[SLUMP] - 0.15 * s[LEAN]) * D * a, 0.55 * (yaw_chest - yaw_hips), -0.50 * list)
	p[P.HEAD].x += s[NOD] * D * a
	for i in 2:
		var swing := (1.0 if i == 1 else -1.0) * cos(w - 0.05 * TAU)
		var late := (1.0 if i == 1 else -1.0) * cos(w - 0.12 * TAU)
		p[P.ARM + i] += Vector3((s[RAISE] + s[SWING] * swing * lerpf(0.4, 1.0, gain)) * D * a, (s[OUT] - 11.0) * D * a, 0.0)
		p[P.FORE + i].x += (s[ELBOW] - 15.0 + 0.55 * s[SWING] * late) * D * a
		p[P.HAND + i].z += 0.30 * smoothstep(30.0, 56.0, s[ELBOW]) * (1.0 - clampf(s[RISE] * 0.1, 0.0, 1.0)) * a          # who hurries has half closed hands
