class_name VisitorMotion
extends HumanMotion
## What the man in the chimney can do and Robin cannot: hang in a chimney and kick, sit on the hearth with his legs ahead, walk with a hand on his back, pull his head in, be a coat rack, be a parcel, chase on tiptoe with his arms ahead.
## All of it is laid on the pose in _idle(), the place where HumanMotion lays its small movements on the pose.
##   hang()   deep (0 up in the chimney .. 1 almost out)   kick(kind)   jerk()   sit_down()   get_up()   stunt = &"" back reach_out rack parcel holds_head crawl
##   fear: 1 = his head is between his shoulders, fades away

var stunt: StringName = &""
var fear := 0.0
var deep := 0.0
var up_there := 0.0              ## metres that he is higher in the chimney than when he is stuck
var wriggle := 0.0               ## seconds of kicking that are left
var kind := 0                    ## 0 both legs, 1 slowly one after the other, 2 one boot scratches the other
var _k := 0.0
var _w := {}                     ## stunt -> weight
var _deep := 0.0
var _jerk := 0.0


func hang() -> void:
	posture = &"stuck"
	poses.put(P.stand())
	poses.now[P.KNEE].z = 0.0
	deep = 0.0
	_deep = 0.0
	_fresh = true


func kick(how := -1) -> void:
	kind = how if how >= 0 else [0, 0, 1, 2].pick_random()
	wriggle = [1.5, 2.4, 2.6][kind]
	_k = 0.0


func jerk() -> void: _jerk = 1.0


## He is out: on his seat, the legs ahead.
func seat() -> void:
	posture = &"floor"
	falls.kind = &""
	falls.t = 9.0
	falls.hit_at = 0.0
	poses.put(falls.seated())
	_fresh = true


func _idle(dt: float, p: PackedVector3Array, on: bool) -> void:
	if posture == &"stuck":
		_hang(dt, p)
		return
	super(dt, p, on)
	fear = maxf(fear - dt * 0.55, 0.0)
	for i in 2: p[P.ARM + i].y += 0.27                                           # the belly holds the arms away
	var f := smoothstep(0.0, 0.35, fear)
	if f > 0.0 and posture == &"stand":
		p[P.HIPS].y -= 0.045 * f
		p[P.LOW].x -= 0.10 * f
		p[P.HIGH].x -= 0.22 * f
		p[P.HEAD].x += 0.30 * f
		for i in 2:
			p[P.ARM + i].x += 0.25 * f
			p[P.FORE + i].x = lerpf(p[P.FORE + i].x, 1.9, f)
	for s: StringName in [&"back", &"reach_out", &"rack", &"holds_head", &"crawl"]:
		var w: float = move_toward(_w.get(s, 0.0), 1.0 if stunt == s else 0.0, dt * 3.2)
		_w[s] = w
		if w > 0.0: _lay(s, smoothstep(0.0, 1.0, w), p)


func _arm(p: PackedVector3Array, i: int, w: float, raise: Vector3, fore: Vector3, hand := Vector3(0.1, 0.0, 0.2)) -> void:
	p[P.ARM + i] = p[P.ARM + i].lerp(raise, w)
	p[P.FORE + i] = p[P.FORE + i].lerp(fore, w)
	p[P.HAND + i] = p[P.HAND + i].lerp(hand, w)


func _lay(s: StringName, w: float, p: PackedVector3Array) -> void:
	var walks := sin(human.gone * 6.0) * smoothstep(0.05, 0.3, human.speed)
	match s:
		&"back":                                 # a hand on the back that hurts since 1823
			_arm(p, 0, w, Vector3(-0.62, 0.62, -0.55), Vector3(1.55, 1.2, 0.2), Vector3(0.5, 0.0, 0.25))
			p[P.TURN].x -= 0.10 * w
			p[P.LOW].x -= 0.10 * w
			p[P.HIGH].x += 0.02 * w
			p[P.HEAD].x += 0.12 * w
		&"reach_out":                            # after the thief: arms ahead, on the tips of his toes
			for i in 2: _arm(p, i, w, Vector3(1.30 + 0.12 * walks * (i * 2 - 1), 0.12, 0.0), Vector3(0.42, 0.9, 0.0), Vector3(-0.35, 0.0, 0.05))
			p[P.TURN].x -= 0.16 * w
			p[P.HEAD].x += 0.14 * w
		&"rack":                                 # he is a coat rack. Coat racks do not breathe
			_arm(p, 0, w, Vector3(0.15, 1.42, 0.0), Vector3(1.35, -1.2, 0.0), Vector3(-0.7, 0.0, 0.0))
			_arm(p, 1, w, Vector3(0.15, 1.12, 0.0), Vector3(1.15, 1.2, 0.0), Vector3(0.6, 0.0, 0.0))
			p[P.HEAD] = p[P.HEAD].lerp(Vector3(0.02, 0.0, 0.0), w)
		&"holds_head":                           # cold up there without a cap
			for i in 2: _arm(p, i, w, Vector3(1.05, 1.35, 0.4), Vector3(2.15, 0.2, 0.0), Vector3(-0.2, 0.0, 0.1))
		&"crawl":
			p[P.TURN].x -= 1.15 * w
			p[P.HIPS].y -= 0.42 * w
			p[P.HEAD].x += 0.75 * w
			for i in 2: _arm(p, i, w, Vector3(1.5 + 0.25 * walks * (i * 2 - 1), 0.12, 0.0), Vector3(0.25, 0.9, 0.0), Vector3(-0.9, 0.0, 0.05))


## Only what is below the hips is seen. The hips hang at 1.15 m, a pull brings them lower.
func _hang(dt: float, p: PackedVector3Array) -> void:
	_deep = lerpf(_deep, deep, 1.0 - exp(-9.0 * dt))
	_jerk = maxf(_jerk - dt * 2.6, 0.0)
	wriggle = maxf(wriggle - dt, 0.0)
	_k += dt
	var j := sin(_jerk * PI)
	var e := smoothstep(0.0, 0.35, wriggle) * smoothstep(0.0, 0.2, _k)
	var sway := 0.035 * sin(_k * 1.3)
	p[P.HIPS] = Vector3(0.018 * sin(_k * 11.0) * e * (1.0 if kind == 0 else 0.3), 1.075 - 0.15 * _deep - 0.05 * j + up_there, 0.0)
	p[P.TURN] = Vector3(0.05 * sin(_k * 9.0) * e, 0.10 * sin(_k * 5.0) * e, 0.0)
	p[P.KNEE].z = 0.0
	p[P.KNEE + 1].z = 0.0
	for i in 2:
		var s := i * 2.0 - 1.0
		var raise := 0.10 + sway * s
		var bend := 0.20 + 0.04 * sin(_k * 1.7 + i)
		var foot := -0.30 + 0.10 * sin(_k * 2.1 + i * 2.0)
		var out := 0.10
		match kind:
			0:                                   # both, like somebody who swims
				raise += e * (0.42 + 0.46 * sin(_k * 14.0 + i * PI))
				bend += e * (0.62 + 0.55 * sin(_k * 14.0 + i * PI - 1.1))
				foot += e * 0.35 * sin(_k * 14.0 + i * PI)
			1:
				var one := clampf(sin(_k * 4.8 + i * PI), 0.0, 1.0)
				raise += e * 0.95 * one
				bend += e * 0.5 * one
				foot += e * 0.5 * one
			2:
				if i == 1:                       # the right heel on the left shin
					raise += e * 0.10
					bend += e * (0.75 + 0.17 * sin(_k * 17.0))
					out -= e * 0.34
				else: out -= e * 0.06
		p[P.LEG + i] = Vector3(raise, out, 0.0)
		p[P.KNEE + i].x = bend
		p[P.KNEE + i].y = foot
	for i in 2: p[P.ARM + i] = Vector3(2.8, 0.1, 0.0)
