class_name CatMotionAir
extends RefCounted
## The body without a floor: the crouch before a jump, the flight, the fall, and the way over an edge.
## Everything follows from cat.jump, the speed, and cat.air_left. The legs are aimed at places: the hind legs push at the spot where they stood until they are
## straight, the front paws look for the spot where they will land, and come down on it a moment before the cat does.

const P := preload("res://src/cat/cat_motion_poses.gd")
const MID := Vector3(0.0, 0.200, 0.053)          ## the middle of the back of a standing cat. The body turns around it in the air
const HALF := 0.0755             ## from there to the hips

var cat: Cat
var rig: CatMotionRig
var paws: CatMotionPaws
var _spot := PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])     ## where the paws left the floor, world
var _time := 0.0                 ## seconds in the air
var _whirl := 0.0
var _spin := 0.0                 ## the tail turns against the body in a long fall


func _init(of: Cat, r: CatMotionRig, p: CatMotionPaws) -> void:
	cat = of
	rig = r
	paws = p


func is_flying() -> bool:
	return cat.mode == Cat.Mode.FALL or cat.mode == Cat.Mode.FLOAT and cat.pose == &"fall" or cat.mode == Cat.Mode.LEAP and not cat.jump.is_empty() and float(cat.jump.t) > 0.0


## Before the paws leave the floor: weight goes back, the body sinks, then the hind legs open and the front paws come off.
func gather(goal: PackedVector3Array, free: PackedByteArray, num: PackedFloat32Array) -> void:
	_time = 0.0
	for i in 4: _spot[i] = paws.at[i]
	var r := num[CatMotion.READY]
	var kind: StringName = cat.jump.kind
	if kind == &"down":
		_slide_down(goal, free, r)
		return
	var rise := ((cat.jump.to as Vector3) - cat.global_position).y
	var k := 0.42 + 0.58 * clampf(rise / 1.1, 0.0, 1.0)
	if kind == &"hop": k = 0.32
	var open := smoothstep(0.55, 1.2, r)
	var sink := smoothstep(0.0, 0.6, r) * (1.0 - open * 0.8)
	goal[P.HIPS] += Vector3(0.0, -0.102 * k * sink, 0.018 * sink)                # the rump goes down first, the chest stays higher
	goal[P.TURN].x = 0.09 * sink * k + open * k * (0.75 if kind != &"pounce" else 0.2)
	goal[P.LOW].x = -0.16 * sink * k
	goal[P.HIGH].x = -0.10 * sink * k
	goal[P.NECK] = Vector3(0.05, 0.12, 0.0)
	goal[P.BEND] = Vector3(0.35, 0.18, 0.0)
	goal[P.TAIL_UP] = Vector3(-0.35, -0.1, 0.3)
	goal[P.EARS] = Vector3(0.5, 0.2, 0.5)
	if open > 0.10 and k > 0.6 and kind != &"pounce":
		for i in [1, 3]:
			free[i] = 1
			goal[P.PAW + i] = Vector3(-0.034 if i == 1 else 0.034, 0.095, -0.165)
			goal[P.LAY + i].x = -1.1


## Down from an edge: the hind paws hold on while the front paws slide down the side.
func _slide_down(goal: PackedVector3Array, free: PackedByteArray, r: float) -> void:
	var s := smoothstep(0.0, 1.0, r)
	goal[P.HIPS] = Vector3(0.0, lerpf(0.198, 0.186, s), lerpf(0.128, 0.068, s))
	goal[P.TURN].x = lerpf(-0.06, -0.66, s)
	goal[P.LOW].x = 0.05 * s
	goal[P.HIGH].x = -0.04 * s
	goal[P.NECK] = Vector3(-0.35 * s, -0.25 * s, 0.0)
	goal[P.HEAD].x = -0.62 * s
	goal[P.BEND] = Vector3(0.5, 0.12, 0.0)
	goal[P.TAIL_UP] = Vector3(0.35, 0.75, 0.9) * s
	goal[P.LAY + 0].z = 0.4 * s
	goal[P.LAY + 2].z = 0.4 * s
	for i in [1, 3]:
		if r < 0.12: continue
		free[i] = 1
		var one := clampf(s * 1.25 - (0.0 if i == 1 else 0.22), 0.0, 1.0)                 # one paw goes first
		goal[P.PAW + i] = Vector3(-0.03 if i == 1 else 0.03, lerpf(0.0, -0.135, one), lerpf(-0.112, -0.158, one))
		goal[P.LAY + i].x = -0.2
		paws.slant[i] = -1.25 * one


## In the air. x: the cat as it is drawn.
func fly(goal: PackedVector3Array, free: PackedByteArray, num: PackedFloat32Array, dt: float, inv: Transform3D) -> void:
	_time += dt
	free.fill(1)
	var v := Vector3(num[CatMotion.VX], num[CatMotion.VY], num[CatMotion.VZ])
	var flat := Vector2(v.x, v.z).length()
	var left := num[CatMotion.LEFT]
	var planned := not cat.jump.is_empty() and float(cat.jump.time) > 0.0
	var kind: StringName = cat.jump.kind if planned else &"fall"
	var u := _time / maxf(_time + left, 0.05)
	var to: Vector3 = cat.jump.to if planned else inv.affine_inverse().origin + Vector3(v.x, v.y - 0.5 * CatArc.G * left, v.z) * left
	var hit := maxf(-(v.y - CatArc.G * left), 0.0)                     # speed downwards when it lands
	var wall := kind == &"cling" or kind == &"catch"
	# the body points where it flies, and lands with the front paws first
	var near := smoothstep(0.17, 0.02, left)
	var nose := clampf(atan2(v.y, maxf(flat, 1.0)), -0.8, 1.15)
	nose *= 0.92 if v.y > 0.0 else 0.62
	if kind == &"hop": nose *= 0.55
	if kind == &"pounce": nose = nose * 0.6 + 0.1
	if kind == &"down": nose = minf(nose, lerpf(-0.62, -0.22, smoothstep(0.0, 0.5, u)))       # it tips over the edge, the head stays below the hips
	nose = lerpf(nose, -clampf(0.05 + hit * 0.04, 0.08, 0.26), near) if not wall else nose * (1.0 - near)
	var long := smoothstep(0.1, 0.9, flat * (_time + left)) * smoothstep(3.4, 1.0, absf(v.y))
	var arch := lerpf(-0.10, 0.34, smoothstep(0.12, 0.5, u)) - 0.42 * long * sin(PI * clampf(u * 1.25, 0.0, 1.0))
	arch = lerpf(arch, 0.12, near)
	_trunk(goal, nose, arch)
	goal[P.NECK] = Vector3(0.12 - maxf(-nose, 0.0) * 0.55, 0.20 - maxf(-nose, 0.0) * 0.3, 0.0) + Vector3(0.45, 0.35, 0.0) * maxf(nose, 0.0)
	goal[P.HEAD].x = nose * 0.32
	var turn := Quaternion(Vector3.RIGHT, nose)
	var there := inv * to
	var land := P.still(&"climb" if wall else &"land")
	var fall := smoothstep(0.30, 0.55, _time + left) * (1.0 - long) if not wall else 0.0       # a long way down: legs spread like a parachute
	for i in 4:
		var side := -1.0 if i < 2 else 1.0
		var home := land[P.PAW + i] + there
		var p: Vector3
		if i & 1 == 0:
			var hip := MID + turn * Vector3(0.024 * side, -0.006, HALF)
			var push := inv * _spot[i] - hip
			var back := turn * Vector3(0.0, -0.10, 0.21)
			var a := hip + push.limit_length(0.236) if push.y < -0.03 else hip + back
			a = a.lerp(hip + back.limit_length(0.236), smoothstep(0.05, 0.3, u) * maxf(long, 0.35))
			var fold := hip + turn * Vector3(side * (0.012 + 0.035 * fall), -0.128, -0.022 + 0.06 * fall)
			p = a.lerp(fold, smoothstep(0.12 + 0.24 * long, 0.46 + 0.22 * long, u))
			var reach := hip + (home - hip).limit_length(0.205)
			p = p.lerp(reach, smoothstep(0.70, 1.04, u) * 0.92)
			goal[P.LAY + i] = Vector3(0.0, 0.0, 0.0)
		else:
			var top := MID + turn * Vector3(0.022 * side, 0.026, -HALF - 0.055)
			var a := top + turn * Vector3(0.012 * side, -0.135, -0.085)
			var ahead := top + turn * Vector3(side * (0.008 + 0.045 * fall), -0.066 - 0.07 * fall, -0.224 + 0.09 * fall)
			p = a.lerp(ahead, smoothstep(0.02, 0.26, u))
			var reach := top + (home - top).limit_length(0.262)
			p = p.lerp(reach, smoothstep(0.52, 0.90, u))
			goal[P.LAY + i] = Vector3(lerpf(lerpf(-1.25, 0.45, smoothstep(0.1, 0.4, u)), 0.0, near), 0.0, 1.0)
		goal[P.PAW + i] = p
		paws.slant[i] = nose * 0.6 * (1.0 - near)
	goal[P.BEND] = Vector3(0.2 + 0.3 * fall, 0.12 + 0.3 * fall, 0.0)
	goal[P.TAIL_UP] = Vector3(0.25 - nose * 0.7, 0.2 - nose * 0.5, 0.35)
	goal[P.EARS] = Vector3(-0.2 * fall + 0.2, -0.25 * fall, 0.4)
	_right_itself(goal, inv, dt, fall)


## Rolled up for a turn: back round, chin down, legs folded, and the tail goes round like a propeller. much: 0..1.
func tuck(goal: PackedVector3Array, much: float, dt: float) -> void:
	if much <= 0.0: return
	var k := smoothstep(0.0, 1.0, much)
	_whirl += dt * 34.0
	var from := goal.duplicate()
	_trunk(goal, 0.0, 0.62)
	goal[P.NECK] = Vector3(-0.42, -0.30, 0.0)
	goal[P.HEAD] = Vector3(-0.55, 0.0, 0.0)
	for i in 4:
		var side := -1.0 if i < 2 else 1.0
		goal[P.PAW + i] = MID + (Vector3(0.030 * side, -0.132, 0.045) if i & 1 == 0 else Vector3(0.026 * side, -0.112, -0.085))
		goal[P.LAY + i] = Vector3.ZERO if i & 1 == 0 else Vector3(-1.5, 0.0, 1.0)
		paws.slant[i] = lerpf(paws.slant[i], -0.5, k)
	goal[P.BEND] = Vector3(0.35, 0.2, 0.0)
	goal[P.TAIL_UP] = Vector3(0.9, 1.0, 1.0) * sin(_whirl)
	goal[P.TAIL_SIDE] = Vector3(0.9, 1.0, 1.0) * cos(_whirl)
	goal[P.EARS] = Vector3(-0.5, -0.35, 0.6)
	goal[P.LOOK] = Vector3(0.0, 0.0, 1.0)
	for i in P.SIZE: goal[i] = from[i].lerp(goal[i], k)


## A trunk that is turned by "nose" around its middle. arch: + = back up, - = stretched.
func _trunk(goal: PackedVector3Array, nose: float, arch: float) -> void:
	goal[P.TURN] = Vector3(nose + arch * 0.62, 0.0, 0.0)
	goal[P.LOW] = Vector3(-arch * 0.70, 0.0, 0.0)
	goal[P.HIGH] = Vector3(-arch * 0.54, 0.0, 0.0)
	goal[P.HIPS] = MID + Quaternion(Vector3.RIGHT, nose) * Vector3(0.0, -arch * 0.022, HALF)


## A cat that falls on its back turns the front half first, the hind half follows, and the tail spins the other way.
func _right_itself(goal: PackedVector3Array, inv: Transform3D, dt: float, fall: float) -> void:
	var sky := inv.basis * Vector3.UP
	var roll := atan2(-sky.x, sky.y)
	if absf(roll) > 0.05 and absf(sky.z) < 0.95:
		var most := clampf(roll, -1.5, 1.5)
		goal[P.TURN].z -= most * 0.22
		goal[P.LOW].z += most * 0.32
		goal[P.HIGH].z += most * 0.32
		goal[P.HEAD].z += clampf(roll, -2.2, 2.2) * 0.7
	var want := maxf(clampf(absf(roll) * 1.4, 0.0, 1.0), fall * 0.55)
	_spin += dt * (19.0 if roll >= 0.0 else -19.0)
	if want > 0.02:
		goal[P.TAIL_UP] = goal[P.TAIL_UP].lerp(Vector3.ONE * (0.55 + 0.75 * sin(_spin)), want)
		goal[P.TAIL_SIDE] = Vector3.ONE * (1.05 * cos(_spin) * want)


# --- on a wall and over an edge ---

## Holding on with the claws. The step cycle moves the paws, the body swings with the pulls.
func climb(goal: PackedVector3Array, p_gait: CatMotionGait) -> void:
	_time = 0.0
	for i in 4: _spot[i] = paws.at[i]
	if not p_gait.moving: return
	var w := p_gait.phase * TAU
	goal[P.TURN].y = 0.13 * sin(w)
	goal[P.LOW].y = -0.13 * sin(w)
	goal[P.HIGH].y = -0.15 * sin(w)
	goal[P.HIPS].x = 0.008 * sin(w)
	goal[P.HIPS].z += 0.014 * cos(2.0 * w)


## The front paws hold an edge, the hind paws kick against the wall, then the cat pulls itself up and over.
func pull_up(goal: PackedVector3Array, free: PackedByteArray, u: float) -> void:
	_time = 0.0
	var s: CatFinder.Spot = cat.leap.spot
	if cat.leap.kind != &"catch" or s == null: return
	var level := smoothstep(0.35, 0.95, u)
	var stand := P.still(&"stand")
	for i in P.SIZE:
		if i < P.PAW or i > P.LAY + 3: goal[i] = goal[i].lerp(stand[i], level)
	goal[P.HIPS].y += 0.03 * sin(PI * u)
	if u < 0.60:
		var e := CatLeap.edge_of(s)
		var right := Vector3.UP.cross(s.normal)
		for i in [1, 3]:
			free[i] = 0
			paws.plant(i, e - s.normal * 0.028 + right * (0.036 if i == 3 else -0.036), Vector3.UP, -s.normal)
	for i in [0, 2]:
		if u < 0.52:
			free[i] = 1
			var kick := sin(u * 30.0 + (0.0 if i == 0 else PI)) * smoothstep(0.02, 0.15, u)
			goal[P.PAW + i] = Vector3(-0.042 if i == 0 else 0.042, 0.004 + 0.02 * maxf(kick, 0.0), 0.150 - 0.09 * u + 0.045 * kick)
		elif u < 0.86:
			free[i] = 1
			goal[P.PAW + i] = Vector3(-0.04 if i == 0 else 0.04, 0.055, 0.075)
			goal[P.LAY + i] = Vector3.ZERO
