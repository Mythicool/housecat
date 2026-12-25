class_name CallerMotion
extends VisitorMotion
## What the people who ring the bell can do and Robin cannot.
##   Pat:  crawl_in(front)  on his back, head and chest below the sink, knees up.   crawl_out()   bonk()  sits up and hits his head    work: how busy his arms are
##         tap: the foot goes with a song that nobody else hears
##   Alex: stiff 0 .. 1  sits like somebody on a chair that belongs to somebody else: a straight back, knees together, chin up, hands off the cat
## Poses: see HumanMotionPoses. All of it is laid on the pose in _idle().

const LIE := Vector3(0.0, 0.0, 0.30)          ## the hips from the place where he kneels down, in his own space (+z is towards the head, below the sink)

var stiff := 0.0
var lift := 0.0                  ## Alex: both hands in the air, 0 .. 1
var tap := 0.0                   ## seconds of a song that are left
var under := false
var slim := true                 ## no belly that holds the arms away
var _stiff := 0.0
var _lift := 0.0
var _hands_off := false
var _bonk := 0.0
var _song := 0.0
var _weight_on := 0.0            ## of a cat on the belly
var press := 0.0                 ## that weight, the goal


# =====================================================================  Pat, below the sink

## The pose on his back: hips on the floor, the small of the back over the edge of the cupboard, shoulders on its bottom, 12 cm higher.
static func below() -> PackedVector3Array:
	var p := P.lying(Transform3D(Basis.IDENTITY, LIE), 0.0)
	p[P.HIPS] = LIE + Vector3(0.0, 0.118, 0.0)
	p[P.TURN] = Vector3(-0.27, 0.0, 0.0)
	p[P.LOW] = Vector3(-0.10, 0.0, 0.0)
	p[P.HIGH] = Vector3(0.26, 0.0, 0.0)
	p[P.HEAD] = Vector3(-0.38, 0.0, 0.0)
	for i in 2:
		p[P.LEG + i] = Vector3(0.95 if i == 0 else 1.12, 0.16 if i == 0 else 0.10, 0.0)
		p[P.KNEE + i] = Vector3(1.56 if i == 0 else 1.98, -0.67 if i == 0 else -0.43, 0.0)          # so both soles stand flat on the floor
		p[P.ARM + i] = Vector3(0.75, 0.35, 0.3)
		p[P.FORE + i] = Vector3(1.15, 0.6, 0.0)
		p[P.HAND + i] = Vector3(0.1, 0.0, 0.35)
	return p


## The head goes back, to where he does not look (+z)
static func below_base() -> Quaternion: return P.lying_base(Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO), 0.0)


## He kneels down, sits, and slides in on his back. He stands before the sink and looks away from it.
func crawl_in() -> void:
	posture = &"lie"
	under = true
	arms.sits = false
	_lap_in = -1.0
	roll = 0.0
	_let_go_arms(0.6)
	var low_ := P.stand()                        # down on one knee, a hand on the stone
	low_[P.HIPS] = Vector3(0.0, 0.50, 0.10)
	_bend(low_, 0.45)
	low_[P.ARM + 1] = Vector3(1.35, 0.35, 0.0)
	low_[P.FORE + 1] = Vector3(0.5, 0.4, 0.0)
	var down := below()                          # on the seat, the back still upright
	down[P.HIPS] = LIE + Vector3(0.0, 0.110, -0.13)
	down[P.TURN] = Vector3(-0.15, 0.0, 0.0)
	down[P.LOW] = Vector3(-0.12, 0.0, 0.0)
	for i in 2:
		down[P.LEG + i].x += 0.74                # half upright: the thighs keep their angle to the floor
		down[P.ARM + i] = Vector3(-0.55, 0.35, 0.0)
		down[P.FORE + i] = Vector3(0.35, 0.5, 0.0)
	var full := below_base()
	poses.move([[1.0, low_, Quaternion.IDENTITY], [2.1, down, Quaternion.IDENTITY.slerp(full, 0.45)], [3.5, below(), full]])


func put_in() -> void:
	posture = &"lie"
	under = true
	arms.sits = false
	roll = 0.0
	_lap_in = -1.0
	poses.put(below(), below_base())
	_fresh = true


## Out again the same way, and onto his feet.
func crawl_out() -> void:
	under = false
	press = 0.0
	posture = &"stand"
	arms.sits = false
	_let_go_arms(0.6)
	var full := below_base()
	var up := below()
	up[P.HIPS] = LIE + Vector3(0.0, 0.110, -0.16)
	up[P.TURN] = Vector3(-0.20, 0.0, 0.0)
	up[P.LOW] = Vector3(-0.30, 0.0, 0.0)
	up[P.HIGH] = Vector3(-0.1, 0.0, 0.0)
	for i in 2:
		up[P.LEG + i].x += 0.79
		up[P.ARM + i] = Vector3(-0.35, 0.40, 0.0)
		up[P.FORE + i] = Vector3(0.4, 0.5, 0.0)
	var low_ := P.stand()
	low_[P.HIPS] = Vector3(0.0, 0.46, 0.06)
	_bend(low_, 0.70)
	poses.move([[1.4, up, Quaternion.IDENTITY.slerp(full, 0.45)], [2.5, low_, Quaternion.IDENTITY], [3.6, P.stand(), Quaternion.IDENTITY]])
	_free_arms = 2.6


## Something warm has landed on him: he comes up, and there is a sink.
func bonk() -> void: _bonk = 1.0


func _under(dt: float, p: PackedVector3Array) -> void:
	_bonk = maxf(_bonk - dt * 1.9, 0.0)
	_weight_on = lerpf(_weight_on, press, 1.0 - exp(-5.0 * dt))
	_song += dt
	tap = maxf(tap - dt, 0.0)
	var up := _bonk * _bonk * sin(minf((1.0 - _bonk) * 4.2, 1.0) * PI * 0.5) if _bonk > 0.0 else 0.0
	p[P.TURN].x -= 0.10 * up
	p[P.LOW].x -= 0.16 * up
	p[P.HIGH].x -= 0.34 * up
	p[P.HEAD].x -= 0.42 * up
	p[P.HIPS].y -= 0.014 * _weight_on
	for i in 2: p[P.LEG + i].x += 0.10 * up + 0.05 * _weight_on
	var e := smoothstep(0.0, 0.5, tap)
	if e > 0.0:                                  # the toes of the left boot: tap, tap, tap-tap
		var beat := sin(_song * TAU * 1.9)
		p[P.KNEE].y += e * 0.16 * maxf(beat, 0.0)
		p[P.LEG + 1].y += e * 0.035 * sin(_song * TAU * 0.95)
	p[P.LEG].y += 0.02 * sin(_song * 0.5)
	p[P.LEG + 1].x += 0.02 * sin(_song * 0.37 + 1.0)


# =====================================================================  both

func _idle(dt: float, p: PackedVector3Array, on: bool) -> void:
	super(dt, p, on)
	for i in 2: p[P.ARM + i].y -= 0.27 if slim or posture == &"lie" else 0.12
	if posture == &"lie" and under and not poses.moving: _under(dt, p)
	_stiff = move_toward(_stiff, stiff if posture == &"sit" else 0.0, dt * 1.6)
	_lift = move_toward(_lift, lift, dt * 2.6)
	if (lift > 0.0 and posture == &"sit") != _hands_off:                     # the hands of a person who sits lie on the thighs, whatever the pose says
		_hands_off = not _hands_off
		for i in 2:
			if _hands_off and arms.job[i] == HumanMotionArms.LAP: arms.give(i, HumanMotionArms.HANG, 0.30)
			elif not _hands_off and posture == &"sit" and arms.job[i] == HumanMotionArms.HANG: arms.give(i, HumanMotionArms.LAP, 0.9)
	if _stiff > 0.0: _sit_stiffly(smoothstep(0.0, 1.0, _stiff), p)


## Nothing touches the back of the chair. The knees touch each other.
func _sit_stiffly(w: float, p: PackedVector3Array) -> void:
	p[P.TURN].x = lerpf(p[P.TURN].x, 0.02, w)
	p[P.LOW].x = lerpf(p[P.LOW].x, 0.0, w)
	p[P.HIGH].x = lerpf(p[P.HIGH].x, 0.05, w)
	p[P.HEAD].x += 0.06 * w
	for i in 2:
		p[P.LEG + i].y = lerpf(p[P.LEG + i].y, -0.02, w)
		if _lift > 0.0: _arm(p, i, _lift * w, Vector3(0.95, 0.42, 0.0), Vector3(1.55, 0.7, 0.0), Vector3(-0.35, 0.0, 0.05))


func _legs(p: PackedVector3Array) -> void:
	if _stiff > 0.0: _open = lerpf(_open, 0.02, smoothstep(0.0, 1.0, _stiff))
	super(p)
