class_name CatMotionGait
extends RefCounted
## How a cat goes: which paw stands when, and how hips, back and shoulders swing over the paws.
##
## The controller drives the place in the step cycle ("phase") by the way travelled. One cycle = every paw once. The hind left paw comes down at 0.
##   walk    hind left, front left, hind right, front right, a quarter of the cycle apart. Each paw stands for two thirds of the time.
##   trot    the front paw comes later and later the faster the cat goes, until it comes down together with the hind paw across.
##   gallop  both hind paws, then both front paws, one after the other in a circle (rotary, as cats do). Twice in every cycle no paw stands:
##           once stretched out, once with all paws gathered below the arched back.

const P := preload("res://src/cat/cat_motion_poses.gd")
## [speed, share of the cycle that a paw stands]. Measured cats: 0.7 in a slow walk, 0.4 in a trot, 0.25 in a gallop. More would need longer legs.
const DUTY := [[0.0, 0.74], [0.35, 0.71], [0.7, 0.63], [1.1, 0.53], [1.8, 0.40], [3.0, 0.28], [5.0, 0.21], [7.0, 0.165]]

var phase := 0.0
var duty := 0.66
var land := PackedFloat32Array([0.0, 0.25, 0.5, 0.75])       ## where in the cycle each paw comes down
var cycle := 1.0                 ## seconds of one cycle
var stride := 0.44               ## metres of one cycle
var moving := false
var go := 0.0                    ## 0 stands .. 1 travels
var trot := 0.0                  ## 0 walk .. 1 trot
var gallop := 0.0                ## 0 .. 1
var lead := 1.0                  ## which front paw comes down last in a gallop: 1 left, -1 right. It is the one on the inside of a curve
var sneak := 0.0
var _speed := 0.0


## num: the numbers of the controller, see CatMotion.
func tick(cat: Cat, num: PackedFloat32Array, dt: float) -> void:
	var speed := num[CatMotion.SPEED]
	var turn := num[CatMotion.TURN]
	var v := Vector2(speed, num[CatMotion.SIDE]).length()
	_speed = v
	if cat.mode == Cat.Mode.CLIMB:
		_climb(cat, v, dt)
		return
	phase = cat.draw_stride
	moving = v > (0.09 if moving else 0.14) and cat.mode == Cat.Mode.GROUND and cat.pose != &"skid"
	go = move_toward(go, smoothstep(0.05, 0.45, v) if moving else 0.0, dt * 7.0)
	trot = smoothstep(0.92, 1.5, v)
	gallop = move_toward(gallop, 1.0 if cat.pose == &"run" else 0.0, dt / 0.17)
	sneak = move_toward(sneak, 1.0 if cat.pose == &"sneak" or cat.pose == &"stalk" else 0.0, dt / 0.2)
	if absf(turn) > 1.2 and gallop > 0.0: lead = move_toward(lead, signf(turn), dt * 5.0)
	duty = lerpf(CatGround._table(DUTY, v), 0.76, sneak * (1.0 - trot))
	var way := absf(speed) + absf(turn) * 0.045            # the same sum as in CatGround._report
	stride = CatGround.stride_length(absf(speed))
	cycle = clampf(stride / maxf(way, 0.05), 0.12, 1.4)
	var late := lerpf(0.25, 0.5, trot)
	land[0] = lerpf(0.0, 0.045 - 0.045 * lead, gallop)
	land[2] = lerpf(0.5, 0.045 + 0.045 * lead, gallop)
	land[1] = lerpf(late, 0.515 + 0.045 * lead, gallop)
	land[3] = lerpf(0.5 + late, 0.515 - 0.045 * lead, gallop)


## Adds the swing of the trunk to a pose.
func sway(p: PackedVector3Array) -> void:
	if go <= 0.001 and gallop <= 0.0: return
	var w := phase * TAU
	var stands := duty * 0.5 * TAU                    # from landing to the middle of the stance
	var hind := w - stands
	var front := w - land[1] * TAU - stands
	var a := go * (1.0 - gallop)
	if a > 0.001:
		# the weight goes to the side that stands, the hip on that side is higher and stays behind
		p[P.HIPS].x -= a * lerpf(0.0085, 0.003, trot) * cos(hind)
		p[P.TURN].y -= a * lerpf(0.105, 0.07, trot) * cos(w)
		p[P.TURN].z += a * lerpf(0.075, 0.035, trot) * cos(hind)
		p[P.LOW].y += a * (lerpf(0.105, 0.07, trot) * cos(w) - lerpf(0.02, 0.01, trot) * cos(front + stands)) * 0.8
		p[P.HIGH].y -= a * lerpf(0.075, 0.05, trot) * cos(front + stands)
		p[P.LOW].z -= a * lerpf(0.075, 0.035, trot) * cos(hind)
		p[P.HIGH].z += a * lerpf(0.05, 0.025, trot) * cos(front)
		# a walking cat is highest over the standing leg, a trotting cat is lowest there, because the leg gives way like a spring
		var bounce := a * lerpf(lerpf(0.0035, 0.0015, sneak), -0.0085, trot)
		var h := bounce * cos(2.0 * hind)
		var c := bounce * cos(2.0 * front)
		p[P.HIPS].y += h
		p[P.TURN].x += (c - h) / CatMotionRig.BACK
		# the tail follows the hips like a rope, each part a little later
		p[P.TAIL_SIDE] += Vector3(0.05 * cos(w - 0.4), 0.13 * cos(w - 1.2), 0.26 * cos(w - 2.1)) * (a * lerpf(1.0, 0.7, trot))
		p[P.TAIL_UP] += Vector3(0.02, 0.05 * cos(2.0 * hind - 0.8), 0.12 * cos(2.0 * hind - 1.7)) * (a * trot)
	if gallop > 0.0:
		var big := gallop * clampf(remap(absf(_speed), 2.4, 6.5, 0.72, 1.18), 0.6, 1.2)
		var gather := cos(w - 0.93 * TAU)                # 1 all paws below the body .. -1 stretched
		var arch := big * (0.24 + 0.42 * gather)         # at the other end the back is almost straight, not hollow
		p[P.TURN].x += arch * 0.95
		p[P.LOW].x -= arch * 1.05
		p[P.HIGH].x -= arch * 0.80
		p[P.HIPS].z -= big * 0.009 * gather
		var back := -big * 0.011 * cos(w - 0.15 * TAU)
		var chest := -big * 0.011 * cos(w - 0.62 * TAU)
		p[P.HIPS].y += back
		p[P.TURN].x += (chest - back) / CatMotionRig.BACK
		p[P.TURN].z += big * 0.05 * cos(w) * lead
		p[P.NECK] += Vector3(-0.10, -0.10, 0.0) * big * gather
		p[P.TAIL_UP] += Vector3(0.10 * cos(w - 0.2), 0.20 * cos(w - 1.1), 0.34 * cos(w - 2.0)) * big


## On a curtain or a post: one front paw pulls together with the hind paw across, while the other two reach.
func _climb(cat: Cat, v: float, dt: float) -> void:
	var to: float = cat.climbing.get("reach", 0.0)
	phase = fposmod(phase + wrapf(to - phase, -0.5, 0.5) * (1.0 - exp(-40.0 * dt)), 1.0)       # it changes 60 times a second, pictures may come faster
	moving = v > 0.08
	go = 0.0
	gallop = 0.0
	trot = 1.0
	duty = 0.60
	stride = 0.46
	cycle = clampf(stride / maxf(v, 0.2), 0.45, 1.2)
	for i in 4: land[i] = 0.5 if i == 0 or i == 3 else 0.0
