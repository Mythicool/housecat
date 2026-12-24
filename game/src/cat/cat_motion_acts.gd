class_name CatMotionActs
extends RefCounted
## Gives the still poses life: weight that shifts, washing in rounds, bites, laps of the tongue, pulls of the claws, dreams.
## title() chooses the pose, shape() moves it, after_trunk() puts mouth and paws together once the head has its place.

const P := preload("res://src/cat/cat_motion_poses.gd")
const LICK := 0.46               ## seconds of one stroke of the tongue. CatSounds plays the lick in the same time
const BITE := 0.36
const LAP := 0.25
## The way of a washing paw in the space of the head (right paw): from the mouth over the cheek, behind the ear and down over the eye.
const WIPE: Array[Vector3] = [Vector3(0.004, -0.022, -0.090), Vector3(0.034, -0.016, -0.076), Vector3(0.056, 0.010, -0.034), Vector3(0.050, 0.050, 0.010),
	Vector3(0.038, 0.066, -0.016), Vector3(0.030, 0.046, -0.056), Vector3(0.020, 0.012, -0.086)]

var m: CatMotion
var cat: Cat
var rig: CatMotionRig
var paws: CatMotionPaws
var t := 0.0                     ## seconds since this pose began
var flip := false                ## the pose for the other side
var side := 1.0                  ## the paw that washes, pushes or swats: 1 right, -1 left
var owed := false                ## a cat that has rested stretches as soon as it has a moment
var folds := Vector2.ZERO        ## how far a paw presses down the left and the right ear
var twitch := 0.0                ## a dream moves paws, ears and whiskers

var _bed: StringName = &"curl"
var _rested := 0.0
var _stage := 0
var _stage_t := 0.0
var _rounds := 0
var _wash := 0.0                 ## how much the washing paw follows the head
var _lick_at := Vector3.ZERO
var _reach := 0.0                ## how much the mouth is held at the food
var _food := Vector3.ZERO
var _work: StringName = &""       ## push or swat, also while it sits
var _work_t := 0.0
var _struck := false
var _wall := 0.20                ## metres to the thing that is scratched
var _shift_in := 4.0
var _twitch_in := 5.0
var _twitch_for := 0.0
const SHIFT := 0.045             ## how far a standing cat puts a paw elsewhere at most, metres
var _rng := RandomNumberGenerator.new()


func _init(of: CatMotion) -> void:
	m = of
	cat = m.cat
	rig = m.rig
	paws = m.paws


## The pose for this moment. More kinds than cat.pose has: a long rest becomes a side lie, a nap ends with a stretch.
func title(dt: float) -> StringName:
	var pose := cat.pose
	if pose == &"loaf" or pose == &"lie" or pose == &"sleep":
		_rested += dt
		if _rested > 12.0: owed = true
	else: _rested = 0.0
	match pose:
		&"stand":
			if owed and (m.title == &"stretch" or m.title == &"lunge" or cat.pose_time > 0.45 and cat.gesture == &"" and cat.roof > 0.4): return _stretching()
			return &"stand"
		&"sit": return &"sit" if cat.roof > 0.37 else &"loaf"
		&"lie": return &"lie" if cat.pose_time < 14.0 else &"side"
		&"sleep":
			if cat.pose_time < 0.05: _bed = &"side" if cat.is_warm() and _rng.randf() < 0.5 else &"curl"
			return _bed
	return pose if P.has(pose) else &"stand"


func _stretching() -> StringName:
	if m.title == &"stretch": return &"stretch" if t < 1.75 else &"lunge"
	if m.title == &"lunge":
		if t < 1.35: return &"lunge"
		owed = false
		return &"stand"
	return &"stretch"


## A new pose begins.
func begin(new_title: StringName, old: StringName) -> void:
	t = 0.0
	_stage = 0
	_stage_t = 0.0
	_rounds = 0
	if new_title in [&"lie", &"side", &"curl", &"sit", &"lunge"] and not old in [&"lie", &"side", &"curl"]: flip = _rng.randf() < 0.5
	if new_title == &"groom": side = -side
	if new_title == &"scratch": _feel_wall()


func is_mirrored(which: StringName) -> bool:
	return flip and which in [&"lie", &"side", &"curl", &"sit", &"lunge"]


## goal: a copy of the still pose, free: which paws leave the floor.
func shape(which: StringName, goal: PackedVector3Array, free: PackedByteArray, dt: float, inv: Transform3D) -> void:
	t += dt
	folds = folds.move_toward(Vector2.ZERO, dt * 8.0)
	_wash = move_toward(_wash, 1.0 if which == &"groom" and _stage < 2 else 0.0, dt / 0.22)
	_reach = move_toward(_reach, 1.0 if which == &"eat" or which == &"drink" else 0.0, dt / 0.25)
	twitch = 0.0
	if goal[P.LOOK].z > 0.5: free.fill(1)
	paws.idle_shift.y = -1.0 if which != &"stand" else paws.idle_shift.y
	match which:
		&"stand": _stand(goal, dt)
		&"sit": paws.exact = true
		&"loaf", &"lie": _doze(goal)
		&"side", &"curl": _sleep(goal, dt)
		&"stretch", &"lunge": _stretch(which, goal, free)
		&"groom": _groom(goal, free, dt)
		&"eat": _eat(goal, inv)
		&"drink": _drink(goal, inv)
		&"scratch": _scratch(goal, free)
		&"dig": _dig(goal, free)
		&"knead": _knead(goal, free)
		&"rub": _rub(goal, inv)
		&"stalk": _stalk(goal)
		&"carried": _dangle(goal, free)
	var work: StringName = which if which == &"push" or which == &"swat" else (cat.gesture if which == &"sit" else &"")
	if work != _work:
		if work != &"" and _work == &"": side = _nearer_paw()
		_work = work
		_work_t = 0.0
		_struck = false
	_work_t += dt
	if work != &"": _paw_work(work, goal, free, dt, inv)
	else: m.paw_out = move_toward(m.paw_out, 0.0, dt * 6.0)


## Called when the head has its place: the washing paw meets the mouth, the mouth meets the food.
func after_trunk(p: PackedVector3Array, dt: float) -> void:
	if _reach > 0.0:
		rig.stretch_neck(_food - rig.head * CatMotionRig.MOUTH, smoothstep(0.0, 1.0, _reach))
	if _wash <= 0.0: return
	var i := 3 if side > 0.0 else 1
	if paws.state[i] != CatMotionPaws.HELD: return
	var to := rig.head_at + rig.head * Vector3(0.004 * side, -0.016, -0.090)
	if _stage == 0:
		if _lick_at.distance_to(to) > 0.05: _lick_at = to
		_lick_at = _lick_at.lerp(to, 1.0 - exp(-3.7 * dt))               # the paw is held still, the head nods over it
		to = _lick_at
	else:
		var w := fposmod(_stage_t / 0.86, 1.0) * WIPE.size()
		var k := int(w)
		var n := WIPE.size()
		var q := WIPE[k].cubic_interpolate(WIPE[(k + 1) % n], WIPE[(k + n - 1) % n], WIPE[(k + 2) % n], w - k)
		to = rig.head_at + rig.head * Vector3(q.x * side, q.y, q.z)
		_lick_at = to
	var sole := paws.foot[i] * Vector3(0.0, CatMotionRig.SOLE, 0.0)
	paws.place[i] = paws.place[i].lerp(to, smoothstep(0.0, 1.0, _wash))
	p[P.PAW + i] = paws.place[i] - sole


# --- at rest ---

func _stand(goal: PackedVector3Array, dt: float) -> void:
	# weight goes slowly from side to side, and now and then a paw finds a better place
	goal[P.HIPS].x += 0.006 * sin(t * 0.61 + 1.0) * smoothstep(0.0, 2.0, t)
	goal[P.TURN].z += 0.022 * sin(t * 0.61 + 1.0) * smoothstep(0.0, 2.0, t)
	goal[P.HIGH].z -= 0.018 * sin(t * 0.61 + 1.6) * smoothstep(0.0, 2.0, t)
	goal[P.HIPS].y += 0.0015 * sin(t * 0.93)
	_shift_in -= dt
	if _shift_in > 0.0: return
	_shift_in = _rng.randf_range(3.5, 8.0)
	paws.idle_shift = Vector3(_rng.randf_range(-0.010, 0.010), float(_rng.randi_range(0, 3)), _rng.randf_range(-SHIFT, SHIFT))


## The longer it rests, the smaller the eyes and the lower the head.
func _doze(goal: PackedVector3Array) -> void:
	var d := smoothstep(14.0, 40.0, cat.pose_time) * (1.0 - m.face.awake)
	goal[P.FACE].x = lerpf(goal[P.FACE].x, 0.86, d)
	goal[P.HEAD].x -= 0.20 * d + 0.03 * d * sin(t * 0.7)
	goal[P.NECK] -= Vector3(0.22, 0.30, 0.0) * d
	goal[P.LOOK] = Vector3(goal[P.LOOK].x * (1.0 - 0.8 * d), goal[P.LOOK].y * (1.0 - 0.9 * d), goal[P.LOOK].z)


func _sleep(goal: PackedVector3Array, dt: float) -> void:
	if cat.pose == &"sleep": goal[P.FACE].x = 1.0
	if t < 6.0: return
	_twitch_in -= dt
	if _twitch_in < 0.0:
		_twitch_in = _rng.randf_range(4.0, 14.0)
		_twitch_for = _rng.randf_range(0.5, 1.6)
	if _twitch_for <= 0.0: return
	_twitch_for -= dt
	twitch = sin(clampf(_twitch_for * 2.5, 0.0, 1.0) * PI * 0.5)
	for i in 4:
		var q := sin(t * (23.0 + 5.0 * i)) * maxf(sin(t * (5.1 + i * 1.7)), 0.0) * twitch
		goal[P.PAW + i] += Vector3(-0.004, 0.003, 0.007) * q
		goal[P.LAY + i].x += 0.22 * q
	goal[P.HEAD].x += 0.012 * sin(t * 31.0) * twitch


func _stretch(which: StringName, goal: PackedVector3Array, free: PackedByteArray) -> void:
	paws.exact = true
	paws.calm = 0.30
	if which == &"stretch":
		# the front paws walk out, the chest sinks, then a yawn
		var hold := smoothstep(0.1, 0.8, t)
		goal[P.HIPS].y += 0.006 * hold
		goal[P.TURN].x -= 0.05 * hold
		goal[P.HEAD].x += 0.18 * _bump(t, 0.35, 1.7)
	else:
		var i := 2 if flip else 0
		free[i] = 1 if t > 0.12 else 0
		goal[P.PAW + i] = Vector3(-0.036 if i == 0 else 0.036, 0.012 + 0.018 * _bump(t, 0.3, 1.3), 0.262)
		goal[P.LAY + i] = Vector3(-0.5, 0.0, 0.0)
		paws.slant[i] = -1.1 * smoothstep(0.1, 0.5, t)
	var yawn := _bump(t, 0.25, 1.7) if which == &"stretch" else 0.0
	goal[P.FACE] = Vector3(maxf(goal[P.FACE].x, 0.95 * smoothstep(0.15, 0.6, yawn)), yawn * 0.95, 0.28 * smoothstep(0.5, 1.0, yawn))
	goal[P.EARS] -= Vector3(0.5, 0.35, 0.3) * yawn


static func _bump(x: float, from: float, to: float) -> float:
	return pow(sin(PI * clampf((x - from) / (to - from), 0.0, 1.0)), 0.7)


# --- wash ---

func _groom(goal: PackedVector3Array, free: PackedByteArray, dt: float) -> void:
	paws.exact = true
	_stage_t += dt
	var i := 3 if side > 0.0 else 1
	var stroke := sin(TAU * t / LICK)
	if _stage < 2:
		free[i] = 1
		paws.slant[i] = -1.75
		goal[P.LAY + i] = Vector3(0.0, 0.25, 1.0)
		goal[P.PAW + i] = Vector3(0.03 * side, 0.235, -0.185)
		goal[P.HIPS].x -= 0.008 * side
		goal[P.HIGH].z += 0.07 * side                      # the weight goes to the other front leg
		goal[P.LAY + (4 - i)].x = 0.0
	match _stage:
		0:
			goal[P.HEAD] = Vector3(-0.72 + 0.10 * stroke, -0.12 * side, -0.10 * side)
			goal[P.NECK].x += 0.03 * stroke
			goal[P.FACE] = Vector3(0.55, 0.13, 0.50 + 0.42 * stroke)
			if _stage_t > LICK * 5.0: _next(1)
		1:
			var w := fposmod(_stage_t / 0.86, 1.0)
			var over := _bump(w, 0.16, 0.86)
			goal[P.HEAD] = Vector3(-0.62 - 0.20 * over, -0.10 * side - 0.16 * side * over, -0.40 * side * over)
			goal[P.NECK] += Vector3(-0.05, -0.12, 0.0) * over
			goal[P.FACE] = Vector3(0.75 + 0.25 * over, 0.03, 0.0)
			var press := 0.9 * _bump(w, 0.30, 0.78)
			folds = Vector2(press, 0.0) if side < 0.0 else Vector2(0.0, press)
			if _stage_t > 0.86 * 3.0:
				_rounds += 1
				_next(0 if _rounds % 3 != 0 else 2)
		2:
			# the chest and the shoulder: chin tucked in, long strokes upwards
			var s := side
			goal[P.HEAD] = Vector3(-1.78 + 0.20 * stroke, -0.42 * s, 0.12 * s)
			goal[P.NECK] = Vector3(0.74, -1.10 + 0.05 * stroke, -0.10 * s)
			goal[P.HIGH].z -= 0.10 * s
			goal[P.HIPS].x += 0.010 * s
			goal[P.FACE] = Vector3(0.8, 0.14, 0.52 + 0.42 * stroke)
			if _stage_t > LICK * 9.0:
				side = -side
				_next(0)


func _next(stage: int) -> void:
	_stage = stage
	_stage_t = 0.0


# --- mouth ---

## Where the food is: the middle of the thing if it lies in reach, else on the floor before the cat.
func _find_food(inv: Transform3D, high: float) -> void:
	_food = Vector3(0.0, high, -0.225)
	var w := cat.acts.what
	if not is_instance_valid(w) or not w is Node3D: return
	var f := inv * ((w.get("mouth") as Vector3) if "mouth" in w and w.get("mouth") is Vector3 else (w as Node3D).global_position)
	if f.z > -0.10 or f.z < -0.36 or absf(f.x) > 0.12: return
	_food = Vector3(f.x, clampf(maxf(f.y, 0.0) + high, 0.01, 0.20), clampf(f.z, -0.27, -0.17))


func _eat(goal: PackedVector3Array, inv: Transform3D) -> void:
	_find_food(inv, 0.022)
	# six bites, then the head comes up a little and chews
	var w := fposmod(t, BITE * 8.5)
	var chew := smoothstep(BITE * 6.0, BITE * 6.5, w) * (1.0 - smoothstep(BITE * 8.0, BITE * 8.5, w))
	var bite := fposmod(w / BITE, 1.0)
	var open := sin(PI * clampf(bite * 1.5, 0.0, 1.0))
	_food.y += 0.012 * open * (1.0 - chew) + 0.030 * chew
	_food.x += 0.008 * sin(t * 1.7) + 0.004 * sin(t * 5.3)
	_food.z += 0.006 * sin(t * 1.1)
	goal[P.HEAD] = Vector3(goal[P.HEAD].x + 0.07 * open * (1.0 - chew) + 0.22 * chew, 0.05 * sin(t * 1.3), 0.13 * sin(t * 2.1) * (1.0 - chew))
	goal[P.FACE] = Vector3(0.35, open * lerpf(0.30, 0.12, chew), 0.0)


func _drink(goal: PackedVector3Array, inv: Transform3D) -> void:
	_find_food(inv, 0.020)
	# the tongue curls back 4 times a second and pulls up a column of water. After fourteen laps the cat swallows
	var w := fposmod(t, LAP * 17.0)
	var on := 1.0 - smoothstep(LAP * 14.0, LAP * 14.6, w) + smoothstep(LAP * 16.4, LAP * 17.0, w)
	var lap := maxf(sin(TAU * t / LAP), 0.0)
	_food.y += 0.016 * (1.0 - on) - 0.0025 * lap * on
	goal[P.FACE] = Vector3(0.38 + 0.2 * (1.0 - on), 0.13 * on * (0.5 + 0.5 * lap), 0.95 * lap * on)
	goal[P.HEAD].x += 0.12 * (1.0 - on) + 0.012 * lap * on


# --- claws and paws ---

func _feel_wall() -> void:
	var x := cat.global_transform
	_wall = 0.21
	var a := x * Vector3(0.0, 0.33, -0.02)
	var h := cat.ray(a, x * Vector3(0.0, 0.33, -0.42), World.SOLID | World.L_PROPS)
	if h.is_empty(): h = cat.ray(x * Vector3(0.0, 0.2, -0.02), x * Vector3(0.0, 0.2, -0.42), World.SOLID | World.L_PROPS)
	if not h.is_empty(): _wall = clampf((x.origin - (h.position as Vector3)).dot(x.basis.z), 0.10, 0.30)


## Stretched up at a sofa: one paw pulls down while the other one reaches up.
func _scratch(goal: PackedVector3Array, free: PackedByteArray) -> void:
	var c := t / 0.80
	var pull := sin(c * TAU)
	paws.exact = true
	var near := 0.135 - _wall                              # it stands close to the thing, however far away it was
	goal[P.HIPS] += Vector3(0.007 * pull, 0.006 * absf(pull), near)
	goal[P.PAW].z += near
	goal[P.PAW + 2].z += near + 0.02
	goal[P.TURN].y = 0.06 * pull
	goal[P.HIGH].y = -0.10 * pull
	goal[P.HIGH].z = 0.05 * pull
	for i in [1, 3]:
		free[i] = 1
		var w := fposmod(c + (0.0 if i == 1 else 0.5), 1.0)
		var down := smoothstep(0.0, 0.52, w)                # the claws hold and pull
		var up := smoothstep(0.56, 0.96, w)
		var s := -1.0 if i == 1 else 1.0
		goal[P.PAW + i] = Vector3(s * (0.036 + 0.01 * up * (1.0 - up)), lerpf(lerpf(0.455, 0.325, down), 0.455, up), -_wall + 0.004 + 0.045 * sin(PI * clampf((w - 0.54) / 0.44, 0.0, 1.0)))
		goal[P.LAY + i] = Vector3(-0.35 + 0.5 * down * (1.0 - up), 0.0, 1.0)
		paws.slant[i] = 1.45
	goal[P.HEAD].x += 0.05 * absf(pull)


## Litter flies: five quick strokes with the front paws in turn, then a look at the work.
func _dig(goal: PackedVector3Array, free: PackedByteArray) -> void:
	var w := fposmod(t, 3.5)
	var on := 1.0 - smoothstep(2.5, 2.7, w) * (1.0 - smoothstep(3.3, 3.5, w))
	for i in [1, 3]:
		free[i] = 1
		var c := fposmod(w / 0.52 + (0.0 if i == 1 else 0.5), 1.0)
		var back := smoothstep(0.0, 0.42, c)
		var ahead := smoothstep(0.48, 0.95, c)
		var s := -1.0 if i == 1 else 1.0
		var z := lerpf(lerpf(-0.205, -0.085, back), -0.205, ahead)
		goal[P.PAW + i] = Vector3(0.026 * s, 0.045 * sin(PI * clampf((c - 0.45) / 0.5, 0.0, 1.0)) * on, lerpf(-0.135, z, on))
		goal[P.LAY + i].x = (0.45 - 1.2 * back * (1.0 - ahead)) * on
	goal[P.HIGH].z += 0.05 * sin(TAU * w / 0.52) * on
	goal[P.HIPS].x += 0.004 * sin(TAU * w / 0.52) * on
	goal[P.HEAD].x += 0.25 * (1.0 - on)
	goal[P.HEAD].y += 0.12 * sin(w * 2.0) * on


## Milk tread: the paws press in turn, the toes spread, the eyes close.
func _knead(goal: PackedVector3Array, free: PackedByteArray) -> void:
	for i in [1, 3]:
		free[i] = 1
		var press := 0.5 + 0.5 * sin(TAU * t / 1.15 + (0.0 if i == 1 else PI))
		goal[P.PAW + i].y = 0.030 * (1.0 - press) * (1.0 - press)
		goal[P.PAW + i].z += 0.012 * press
		goal[P.LAY + i].x = -0.35 * (1.0 - press) + 0.12 * press
	var w := sin(TAU * t / 1.15)
	goal[P.HIGH].z -= 0.06 * w
	goal[P.HIPS].x += 0.004 * w
	goal[P.HEAD].z += 0.05 * w


## The cheek, then the flank, along the thing beside the cat.
func _rub(goal: PackedVector3Array, inv: Transform3D) -> void:
	var s := 1.0
	var w := cat.acts.what
	if is_instance_valid(w) and w is Node3D: s = 1.0 if (inv * (w as Node3D).global_position).x >= 0.0 else -1.0
	var c := fposmod(t / 1.7, 1.0)
	var push := _bump(c, 0.05, 0.75)
	goal[P.HEAD] = Vector3(0.10 - 0.25 * smoothstep(0.1, 0.6, c) * push, (-0.55 + 0.75 * smoothstep(0.1, 0.7, c)) * s * push, -0.55 * s * push)
	goal[P.NECK].z = -0.30 * s * push
	goal[P.HIPS].x += 0.016 * s * push
	goal[P.TURN].z -= 0.09 * s * push
	goal[P.HIGH].y -= 0.16 * s * push
	goal[P.TAIL_SIDE] = Vector3(-0.1, -0.3, -0.9) * s * push


## Low, still, eyes on the prey. Then the hips swing and the hind paws tread for a good hold.
func _stalk(goal: PackedVector3Array) -> void:
	var k := cat.wiggle * (1.0 if cat.stalking else 0.0)
	var w := TAU * 2.6 * t
	goal[P.HIPS].x += 0.022 * k * sin(w)
	goal[P.TURN].y += 0.13 * k * sin(w + 0.4)
	goal[P.TURN].z += 0.10 * k * sin(w)
	goal[P.LOW].y -= 0.13 * k * sin(w + 0.4)
	goal[P.LOW].z -= 0.10 * k * sin(w)
	goal[P.HIPS].y += 0.010 * k
	goal[P.HIPS].z -= 0.010 * k
	goal[P.HIGH].x += 0.03 * k


## In the arms of a person: relaxed legs swing a little.
func _dangle(goal: PackedVector3Array, _free: PackedByteArray) -> void:
	for i in 4: goal[P.PAW + i] += Vector3(0.004 * sin(t * 1.9 + i), 0.0, 0.008 * sin(t * 1.4 + i * 1.3))


# --- a paw at a thing ---

func _nearer_paw() -> float:
	if m.paw_side != 0: return signf(m.paw_side)
	if m.paw_target is Vector3: return 1.0 if (cat.global_transform.affine_inverse() * (m.paw_target as Vector3)).x >= -0.004 else -1.0
	return -side


## push: the paw follows m.paw_target. swat: it is drawn back, strikes through the target and comes back.
func _paw_work(kind: StringName, goal: PackedVector3Array, free: PackedByteArray, dt: float, inv: Transform3D) -> void:
	var i := 3 if side > 0.0 else 1
	free[i] = 1
	var top := rig.root[i]
	var to: Vector3 = inv * (m.paw_target as Vector3) if m.paw_target is Vector3 else Vector3(0.012 * side, 0.12, -0.27)
	var d := to - top
	var lean := clampf(d.length() - 0.185, 0.0, 0.055)              # the body helps when the thing is far away
	goal[P.HIPS] += Vector3(-0.012 * side, -lean * 0.25, -lean)
	goal[P.HIGH].z += 0.06 * side
	goal[P.HIGH].y += 0.05 * side
	d = d.limit_length(0.252)
	to = top + d + Vector3(0.0, -0.006, 0.020)                      # the toes are 2 cm ahead of the joint that is aimed
	var flat := atan2(d.y + 0.17, -d.z)
	goal[P.LAY + i] = Vector3(0.55, 0.0, 1.0)
	paws.slant[i] = clampf(flat * 0.35, -0.2, 0.7)
	if kind == &"swat":
		var s := _work_t
		var cock := Vector3(0.055 * side, 0.15, -0.165)
		var through := to + Vector3(-0.045 * side, -0.012, 0.01)
		var hit := smoothstep(0.10, 0.165, s)
		var past := smoothstep(0.16, 0.22, s)
		var back := smoothstep(0.24, 0.42, s)
		goal[P.PAW + i] = cock.lerp(to + Vector3(0.02 * side, 0.01, 0.0), hit).lerp(through, past).lerp(cock + Vector3(0.0, -0.02, 0.01), back)
		goal[P.LAY + i].x = lerpf(-0.7, 0.6, hit) - 0.9 * back
		if s >= 0.165 and not _struck:
			_struck = true
			m.struck.emit(int(side), m.paw_at(int(side)))
	else: goal[P.PAW + i] = to
	m.paw_out = move_toward(m.paw_out, 1.0, dt * 8.0)
