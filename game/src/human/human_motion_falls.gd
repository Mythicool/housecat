class_name HumanMotionFalls
extends RefCounted
## How Robin loses their balance, as movement only. When, why and where is decided by HumanFall.
##   sit_down   both feet shoot ahead, a free fall of 0.4 s onto the seat, the legs come down after it, the hands go to the floor. Then posture is "floor" until get_up()
##   windmill   one leg goes up, the arms go round, bent back, bent ahead, saved
##   skate      both feet slide with the body, stiff legs, arms out. After that saved, or into sit_down
##   get_up     a foot is pulled in, a hand on the floor, a knee, up
## Everything is a list of still poses for HumanMotionPoses. on() adds what goes round or trembles, and holds the feet where they belong.

const P := preload("res://src/human/human_motion_poses.gd")
const BACK := 0.28               ## Robin sits this much behind their place. So the feet are below the body again when they get up
const SEAT := 0.094              ## height of the hips on the floor
const FLOOR_PALM := Vector3(-28.0, -50.0, 0.0)   ## a hand that leans on the floor: bent back

var motion: HumanMotion
var kind: StringName = &""       ## sit windmill skate rise, "" = nothing goes on
var t := 0.0
var lead := 0                    ## the foot that goes first
var long := 0.0                  ## seconds of the present move
var turns := 0.0                 ## how often the arms go round
var hit_at := 0.0                ## seconds until the seat meets the floor
var jolt := 0.0                  ## 1 = has just run into something with the whole front, fades away
var _slides := 0.0


func _init(of: HumanMotion) -> void:
	motion = of


var _shock := 0.0


func stop() -> void: kind = &""


# --- to build a pose ---

## Bends a leg so that its ankle is at a place (space of the human). knee_to: where the knee points. pitch: the foot against the floor, + = toes up, radians.
func leg_to(p: PackedVector3Array, i: int, ankle: Vector3, knee_to: Vector3, pitch: float) -> void:
	var r := motion.rig
	var hips := Quaternion.from_euler(p[P.TURN])
	r.solve(p[P.HIPS] + hips * r._hang[i], ankle, knee_to, r.leg_long[i].x, r.leg_long[i].y, true)
	var e := Basis(hips.inverse() * r.q).get_euler(EULER_ORDER_XZY)
	var s: float = HumanMotionRig.SIDE[i]
	p[P.LEG + i] = Vector3(e.x if e.x > -2.0 else e.x + TAU, e.z * s, e.y * s)
	var shin := r.q * Quaternion(Vector3.RIGHT, -r.bend) * Vector3.DOWN
	p[P.KNEE + i].x = r.bend
	p[P.KNEE + i].y = clampf(pitch - atan2(-shin.z, -shin.y), -1.0, 0.45)


## A leg by its angles against the plumb line: thigh, knee, foot against the shin.
static func leg_up(p: PackedVector3Array, i: int, thigh: float, knee: float, out := 0.06, foot := -0.25) -> void:
	p[P.LEG + i] = Vector3(thigh - p[P.TURN].x, out, 0.0)
	p[P.KNEE + i].x = knee
	p[P.KNEE + i].y = foot
	p[P.FREE][i] = 1.0


static func arms(p: PackedVector3Array, raise: float, out: float, elbow: float, other := INF) -> void:
	for i in 2:
		p[P.ARM + i] = Vector3(raise if i == 0 or other == INF else other, out, 0.15)
		p[P.FORE + i] = Vector3(elbow, 0.2, 0.25)
		p[P.HAND + i] = Vector3(-0.25, 0.0, 0.04)


## A pose from the height and place of the hips and the bends of hips, loins, ribs and head (+ = back).
static func body(high: float, back: float, hips: float, low: float, ribs: float, head: float) -> PackedVector3Array:
	var p := P.stand()
	p[P.HIPS] = Vector3(0.0, high, back)
	p[P.TURN] = Vector3(hips, 0.0, 0.0)
	p[P.LOW] = Vector3(low, 0.0, 0.0)
	p[P.HIGH] = Vector3(ribs, 0.0, 0.0)
	p[P.HEAD] = Vector3(head, 0.0, 0.0)
	p[P.KNEE + 1].z = 0.35
	return p


## On the floor with the legs stretched out, the trunk a little back on the hands.
func seated() -> PackedVector3Array:
	var p := body(SEAT, BACK, 0.26, -0.14, -0.16, -0.05)
	p[P.KNEE + 1].z = 0.75
	for i in 2:
		var s: float = HumanMotionRig.SIDE[i]
		leg_to(p, i, Vector3((0.15 if i == lead else 0.21) * s, 0.052, BACK - (0.80 if i == lead else 0.76)), Vector3(0.25 * s, 1.0, 0.0), 1.36)
		p[P.LEG + i].z = 0.0
		p[P.FREE][i] = 1.0
		p[P.ARM + i] = Vector3(-0.50, 0.42, 0.0)
		p[P.FORE + i] = Vector3(0.12, 0.2, 0.2)
		p[P.HAND + i] = Vector3(-0.85, 0.0, 0.05)
	return p


# --- the moves ---

## already: Robin slides, so there is no moment of surprise.
func sit_down(already := false) -> void:
	kind = &"sit"
	t = 0.0
	turns = 0.0
	motion.posture = &"floor"
	motion.arms.sits = false
	_free_hands(0.10)
	var o := 1 - lead
	var a := 0.02 if already else 0.09
	var oh := body(0.880, 0.0, 0.20, 0.04, -0.02, -0.05)          # the foot goes first, the rest of the body hears of it later
	leg_up(oh, lead, 0.55, 0.22)
	arms(oh, 0.55, 0.70, 0.95, 0.95)
	var fly := body(0.750, 0.10, 0.78, -0.02, -0.20, -0.45)
	leg_up(fly, lead, 1.75, 0.18)
	leg_up(fly, o, 1.15, 0.45)
	arms(fly, 2.35, 0.80, 0.45, 1.55)
	hit_at = a + 0.40
	var hit := body(SEAT + 0.004, BACK, 0.66, -0.06, -0.28, -0.50)
	leg_up(hit, lead, 2.25, 0.20, 0.10)
	leg_up(hit, o, 1.95, 0.42, 0.16)
	arms(hit, 2.0, 0.85, 0.35, 2.6)
	var bounce := body(SEAT + 0.040, BACK - 0.03, 0.16, -0.24, -0.20, 0.22)
	leg_up(bounce, lead, 1.72, 0.22, 0.12)
	leg_up(bounce, o, 1.66, 0.20, 0.17)
	arms(bounce, 1.05, 0.90, 0.75)
	var end := seated()
	var down := end.duplicate()
	down[P.TURN].x += 0.10
	down[P.HEAD].x -= 0.25
	motion.poses.move([[a, oh, Quaternion.IDENTITY], [a + 0.19, fly, Quaternion.IDENTITY], [hit_at, hit, Quaternion.IDENTITY, [P.HIPS]], [hit_at + 0.13, bounce, Quaternion.IDENTITY],
		[hit_at + 0.26, down, Quaternion.IDENTITY, [P.HIPS, P.LEG, P.LEG + 1]], [hit_at + 0.62, end, Quaternion.IDENTITY]])
	long = hit_at + 0.62


func windmill() -> void:
	kind = &"windmill"
	t = 0.0
	_free_hands(0.10)
	var i := lead
	turns = 3.0
	var oh := body(0.880, 0.0, 0.08, 0.05, 0.02, 0.10)
	arms(oh, 0.75, 0.75, 0.75)
	var back := body(0.868, 0.02, 0.46, 0.02, -0.10, -0.25)
	leg_up(back, i, 1.45, 0.22)
	arms(back, 0.9, 0.62, 0.25)
	var most := body(0.850, -0.02, 0.58, 0.08, -0.10, -0.30)
	leg_up(most, i, 1.75, 0.10)
	arms(most, 0.9, 0.62, 0.18)
	var ahead := body(0.850, 0.09, -0.52, -0.38, -0.12, 0.50)
	leg_up(ahead, i, -0.55, 0.35, 0.08, -0.5)
	arms(ahead, 0.9, 0.62, 0.18)
	var again := body(0.860, 0.05, 0.22, -0.02, -0.06, -0.10)
	leg_up(again, i, 0.62, 0.30)
	arms(again, 0.7, 0.85, 0.35)
	var caught := body(0.790, 0.07, -0.26, -0.22, -0.10, 0.30)
	arms(caught, 0.55, 1.05, 0.55)
	motion.poses.move([[0.13, oh, Quaternion.IDENTITY], [0.34, back, Quaternion.IDENTITY], [0.62, most, Quaternion.IDENTITY], [1.02, ahead, Quaternion.IDENTITY], [1.36, again, Quaternion.IDENTITY],
		[1.62, caught, Quaternion.IDENTITY, [P.HIPS]], [1.95, caught, Quaternion.IDENTITY], [2.55, P.stand(), Quaternion.IDENTITY]])
	long = 2.55


## seconds: how long the feet slide.
func skate(seconds: float) -> void:
	kind = &"skate"
	t = 0.0
	turns = 0.0
	_slides = seconds
	_free_hands(0.10)
	var o := 1 - lead
	var keys := []
	for k in 5:
		var back := [0.16, 0.34, 0.02, 0.30, -0.10][k] as float
		var p := body(0.862, 0.05, back, 0.02 if k % 2 == 0 else -0.16, -0.06, -back * 0.7)
		p[P.TURN].z = [0.0, 0.17, -0.19, 0.13, 0.0][k]
		p[P.LOW].z = -p[P.TURN].z * 1.5
		arms(p, [0.7, 0.35, 0.20, 0.55, 0.9][k], [0.9, 1.45, 1.25, 1.50, 1.1][k], 0.28)
		p[P.ARM + lead].y += 0.25 * sin(k * 2.0)
		p[P.ARM + o].y -= 0.25 * sin(k * 2.0)
		keys.append([0.12 + (seconds - 0.12) * k / 4.0, p, Quaternion.IDENTITY])
	var caught := body(0.800, 0.10, -0.36, -0.26, -0.10, 0.45)
	arms(caught, 1.05, 0.55, 0.50)
	keys.append([seconds + 0.24, caught, Quaternion.IDENTITY])
	keys.append([seconds + 0.50, caught, Quaternion.IDENTITY])
	keys.append([seconds + 1.05, P.stand(), Quaternion.IDENTITY])
	motion.poses.move(keys)
	long = seconds + 1.05


## From the floor onto the feet, the way people do it when nobody helps: a foot comes in, a hand on the floor, onto a knee, the other hand on the thigh, up.
func get_up() -> void:
	kind = &"rise"
	t = 0.0
	turns = 0.0
	motion.posture = &"stand"
	var near := 1 - lead                         # this foot is set flat first
	var far := lead                              # this one goes below the body
	var sn: float = HumanMotionRig.SIDE[near]
	var sf: float = HumanMotionRig.SIDE[far]
	var home := Vector3(HumanMotionFeet.HOME, 0.080, P.ANKLE_BACK)
	var a := body(SEAT + 0.012, BACK, 0.02, -0.22, -0.18, 0.05)
	a[P.TURN].z = -0.20 * sf
	a[P.LOW].z = 0.16 * sf
	a[P.HIPS].x = 0.05 * sf
	a[P.FREE] = Vector3.ONE
	var b := body(0.300, BACK - 0.06, -0.42, -0.30, -0.16, 0.45)
	b[P.TURN].z = -0.18 * sf
	b[P.LOW].z = 0.12 * sf
	b[P.HIPS].x = 0.05 * sf
	b[P.FREE][far] = 1.0
	var c := body(0.475, 0.12, -0.30, -0.20, -0.10, 0.30)
	c[P.FREE][far] = 1.0
	var d := body(0.690, 0.10, -0.58, -0.22, -0.10, 0.50)
	d[P.FREE][far] = 1.0
	var e := body(0.842, 0.055, -0.24, -0.12, -0.05, 0.22)
	motion.poses.move([[0.46, a, Quaternion.IDENTITY], [0.86, b, Quaternion.IDENTITY], [1.18, c, Quaternion.IDENTITY], [1.62, d, Quaternion.IDENTITY], [1.95, e, Quaternion.IDENTITY], [2.35, P.stand(), Quaternion.IDENTITY]])
	motion.poses.haste = 1.12
	long = 2.35
	var now := motion.rig.ankle
	_walk_in = [
		[near, 0.0, now[near], Vector3(0.25 * sn, 1.0, 0.0), 1.2], [near, 0.30, Vector3(home.x * 1.3 * sn, 0.150, home.z - 0.22), Vector3(0.25 * sn, 1.0, -0.3), 0.35], [near, 0.52, Vector3(home.x * sn, 0.085, home.z), Vector3(0.2 * sn, 0.6, -0.8), 0.05],
			[near, 0.90, Vector3(home.x * sn, 0.080, home.z), Vector3(0.1 * sn, 0.3, -1.0), 0.0],
		[far, 0.0, now[far], Vector3(0.25 * sf, 1.0, 0.0), 1.2], [far, 0.46, Vector3(0.02 * sf, 0.080, -0.10), Vector3(1.0 * sf, 0.45, -0.3), 0.5], [far, 0.80, Vector3(0.03 * sf, 0.085, 0.20), Vector3(0.95 * sf, 0.05, -0.6), -0.5],
			[far, 1.18, Vector3(0.085 * sf, 0.105, 0.48), Vector3(0.20 * sf, -0.45, -1.0), -1.10], [far, 1.36, Vector3(0.090 * sf, 0.110, 0.46), Vector3(0.10 * sf, -0.30, -1.0), -1.05], [far, 1.62, Vector3(0.100 * sf, 0.160, 0.26), Vector3(0.10 * sf, 0.0, -1.0), -0.60],
			[far, 1.84, Vector3(home.x * sf, 0.105, home.z + 0.02), Vector3(0.10 * sf, 0.0, -1.0), -0.10], [far, 3.0, Vector3(home.x * sf, 0.080, home.z), Vector3(0.10 * sf, 0.0, -1.0), 0.0]]


var _walk_in: Array = []         ## while Robin gets up: [leg, seconds, ankle, where the knee points, pitch of the foot]. Angles alone would take a knee through the floor

func _legs_in(p: PackedVector3Array) -> void:
	for k in _walk_in.size() - 1:
		var a: Array = _walk_in[k]
		var b: Array = _walk_in[k + 1]
		if a[0] != b[0] or t < a[1] or t >= b[1]: continue
		var e := smoothstep(0.0, 1.0, (t - a[1]) / (b[1] - a[1])) if b[1] < 2.9 else 1.0
		leg_to(p, a[0], (a[2] as Vector3).lerp(b[2], e), (a[3] as Vector3).lerp(b[3], e), lerpf(a[4], b[4], e))


## Both arms follow the pose, quickly.
func _free_hands(seconds: float) -> void:
	motion.crouch = Vector2.ZERO
	motion.stop_play()
	motion._lap_in = -1.0
	motion._free_arms = -1.0
	for i in 2:
		motion.arms.grip[i] = -1.0
		motion.arms.give(i, HumanMotionArms.HANG, seconds)


## A hand leans on the floor beside the seat. ahead: metres ahead of the hips.
func _lean(i: int, out: float, ahead: float) -> void:
	var s: float = HumanMotionRig.SIDE[i]
	motion.arms.reach(i, motion._x * Vector3(out * s, 0.062, BACK - ahead), &"down", false)
	motion.arms.palm[i] = FLOOR_PALM
	motion.arms.grip[i] = 0.06


# --- every picture ---

func on(dt: float, p: PackedVector3Array, x: Transform3D) -> void:
	if jolt > 0.0:
		_shock += dt
		var j := jolt * exp(-5.0 * _shock) * sin(minf(_shock * 13.0, PI * 3.0))
		p[P.TURN].x += 0.16 * j
		p[P.HIGH].x += 0.14 * j
		p[P.HEAD].x -= 0.30 * j
		p[P.HIPS].z += 0.05 * j
		if _shock > 0.9: jolt = 0.0
	else: _shock = 0.0
	if kind == &"": return
	var was := t
	t = motion.poses.t if kind == &"rise" and motion.poses.moving else t + dt
	if turns > 0.0:                              # whole turns, so the arms are back where they were
		var k := clampf((t - 0.16) / 1.36, 0.0, 1.0)
		var go := TAU * turns * (k - 0.10 * sin(TAU * k) / TAU)
		p[P.ARM].x -= go
		p[P.ARM + 1].x -= go + 0.9 * sin(PI * k)
	match kind:
		&"sit":
			var on_floor := hit_at + 0.42
			if was < on_floor and t >= on_floor: for i in 2: _lean(i, 0.27 if i == lead else 0.30, -0.15 if i == lead else -0.09)
			if t > 0.15 and p[P.FREE].x > 0.98 and p[P.FREE].y > 0.98: motion.feet.put_down(x)
		&"skate":
			if t > 0.06 and t < _slides + 0.05:
				var apart := smoothstep(0.06, 0.45, t)
				var f := Vector3(-0.135, 0.0, P.ANKLE_BACK - 0.27 * apart)
				var b := Vector3(0.135, 0.0, P.ANKLE_BACK + 0.15 * apart)
				if lead == 1:
					f.x = -f.x
					b.x = -b.x
				motion.feet.glide(x, f if lead == 0 else b, b if lead == 0 else f)
		&"rise":
			if t < 0.40: motion.feet.put_down(x)
			_legs_in(p)
			if was < 0.05 and t >= 0.05:
				_lean(lead, 0.33, 0.03)
			if was < 0.24 and t >= 0.24: motion.arms.give(1 - lead, HumanMotionArms.LAP, 0.40)
			if was < 1.02 and t >= 1.02: motion.rest_arm(lead, 0.55)
			if was < 1.72 and t >= 1.72: motion.rest_arm(1 - lead, 0.60)
	if t < long: return
	if kind == &"rise":
		for i in 2: if motion.arms.job[i] != HumanMotionArms.HANG and not motion.human.hands.holds(i): motion.arms.give(i, HumanMotionArms.HANG, 0.5)
		for i in 2: motion.arms.grip[i] = -1.0 if not motion.human.hands.holds(i) else motion.arms.grip[i]
	kind = &""
