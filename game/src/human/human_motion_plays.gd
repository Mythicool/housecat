class_name HumanMotionPlays
extends RefCounted
## Small plays: type, drink, stir, wipe, sweep, phone, point, hips (fists on the hips), facepalm, stretch, yawn, laugh, stumble.
## before() bends the trunk and says what the face does, after() says where the hands go, once the trunk is in its place. A hand always gets a point, a side for the elbow and three angles of the wrist.
## spot: a place in the world that the play is about: the keyboard, the pot, the table, the thing to point at. Without it the play is done in the air before the body.

## Seconds that a play lasts, 0 = until it is stopped. Which hands it uses: 1 left, 2 right, 3 both.
const LONG := {&"type": 0.0, &"drink": 5.4, &"stir": 0.0, &"wipe": 0.0, &"sweep": 0.0, &"phone": 0.0, &"point": 0.0, &"hips": 0.0, &"facepalm": 3.0, &"stretch": 4.0, &"yawn": 3.4, &"laugh": 3.0, &"stumble": 1.25, &"flinch": 1.1, &"blind": 0.0, &"claws": 0.0, &"clap": 0.0, &"cheer": 2.6, &"pant": 0.0, &"ouch": 2.0}
const HANDS := {&"type": 3, &"drink": 2, &"stir": 3, &"wipe": 3, &"sweep": 3, &"phone": 2, &"point": 2, &"hips": 3, &"facepalm": 2, &"stretch": 3, &"yawn": 1, &"laugh": 2, &"stumble": 3, &"flinch": 3, &"blind": 3, &"claws": 3, &"clap": 3, &"cheer": 3, &"pant": 3, &"ouch": 2}
const P := preload("res://src/human/human_motion_poses.gd")
const KNUCKLES := Vector3(-0.012, -0.100, 0.0)
const REST := Vector3(-0.020, -0.075, 0.0)
const D := PI / 180.0

var title: StringName = &""
var t := 0.0
var w := 0.0                     ## 0 .. 1: how much of the play is there
var count := 0                   ## goes up when a play begins or ends
var spot: Variant = null         ## Vector3 or null, world
var point_at := Vector3.ZERO     ## the same in the space of the human, set in every picture

# what the arms read
var at := PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
var elbow := PackedVector3Array([Vector3.DOWN, Vector3.DOWN])
var wrist := PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
var offset := PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
var curl := PackedFloat32Array([0.3, 0.3])
var finger: Array[PackedFloat32Array] = [PackedFloat32Array([0, 0, 0, 0, 0]), PackedFloat32Array([0, 0, 0, 0, 0])]

# what the face reads
var face: StringName = &""
var jaw := 0.0                   ## degrees
var sip := 0.0                   ## 0 .. 1: how far the cup is tipped
var stare := 1.0                 ## 0 = the head does not follow the look


static func has(what: StringName) -> bool: return LONG.has(what)


func begin(what: StringName, where: Variant) -> void:
	title = what
	count += 1
	spot = where
	t = 0.0
	w = 0.0
	for f in finger: f.fill(0.0)


## False when the play is over.
func on(dt: float) -> bool:
	if title == &"": return false
	t += dt
	return LONG[title] == 0.0 or t < LONG[title]


static func _s(a: float) -> float: return smoothstep(0.0, 1.0, a)


## Up in "rise" seconds, then down again in the last "fall" seconds.
func _arc(rise: float, fall: float) -> float: return _s(t / rise) * (1.0 - _s((t - LONG[title] + fall) / fall))


## Bends the trunk (p, in place) and sets the face.
func before(p: PackedVector3Array, dt: float, sits: bool) -> void:
	w = move_toward(w, 1.0 if title != &"" else 0.0, dt * 2.6)
	face = &""
	jaw = 0.0
	stare = 1.0
	var e := _s(w)
	match title:
		&"type":
			P.lean(p, 0.10 * e, 0.0, 0.0)
			p[P.HEAD].x -= 9.0 * D * e
		&"drink":
			var up := _s(t / 1.1) * (1.0 - _s((t - 3.1) / 1.2))
			sip = _s((t - 1.0) / 0.4) * (1.0 - _s((t - 2.7) / 0.5))
			p[P.HEAD].x += (-5.0 * up + 17.0 * sip) * D
			p[P.HIGH].x += 3.0 * D * sip
			face = &"sip" if sip > 0.3 else &""
			stare = 1.0 - 0.7 * up
		&"stir":
			P.lean(p, 0.14 * e, 0.02 * sin(t * 5.0), 0.0)
			p[P.HEAD].x -= 24.0 * D * e
		&"wipe":
			var x := sin(t * 3.0)
			if sits: P.lean(p, 0.30 * e, -0.10 * x * e, -0.05 * x * e)
			else: P.low(p, 0.34 * e, 0.0, -0.12 * x * e, -0.06 * x * e)
			p[P.HEAD].x -= 16.0 * D * e
		&"sweep":
			var x := sin(t * TAU / 1.3)
			P.low(p, 0.20 * e, 0.02 * e, (-0.10 - 0.26 * x) * e, -0.05 * x * e)
			p[P.HEAD].x -= 24.0 * D * e
			p[P.HEAD].y += (-0.05 - 0.10 * x) * e
		&"phone":
			p[P.HEAD].x -= 24.0 * D * e
			p[P.HIGH].x -= 5.0 * D * e
			stare = 0.0
		&"point":
			var to := _angle()
			p[P.LOW].y += 0.25 * to * e
			p[P.HIGH].y += 0.25 * to * e
		&"hips":
			p[P.HIGH].x += 4.0 * D * e
			p[P.HIPS].x += 0.012 * e
		&"facepalm":
			var up := _arc(0.7, 0.8)
			p[P.HEAD].x -= 22.0 * D * up
			p[P.HEAD].y += 5.0 * D * up + 0.07 * sin(t * 3.4) * _s((t - 1.0) / 0.4) * (1.0 - _s((t - 2.0) / 0.4))
			p[P.HIGH].x -= 8.0 * D * up
			p[P.LOW].x -= 3.0 * D * up
			face = &"shut"
			stare = 1.0 - up
		&"stretch":
			var up := _arc(1.4, 1.1)
			p[P.HIGH].x += 9.0 * D * up
			p[P.LOW].x += 5.0 * D * up
			p[P.TURN].x -= 3.0 * D * up
			p[P.HIGH].z += 0.07 * sin(t * 1.9) * up
			p[P.HEAD].x += 12.0 * D * up
			face = &"strain" if up > 0.4 else &"sleepy"
			stare = 1.0 - up
		&"yawn":
			var up := _arc(1.1, 0.9)
			p[P.HEAD].x += 11.0 * D * up
			p[P.HIGH].x += 4.0 * D * up
			jaw = 25.0 * up
			face = &"yawn"
			stare = 1.0 - up
		&"laugh":
			var up := _arc(0.35, 0.8)
			var shake := sin(t * TAU * 4.3) * up
			p[P.HEAD].x += (8.0 * up + 1.4 * shake) * D
			p[P.HIGH].x += (3.0 * up - 1.7 * shake) * D
			p[P.LOW].x -= (5.0 * up - 1.0 * shake) * D
			jaw = (8.0 + 2.5 * shake) * up
			face = &"laugh"
			stare = 1.0 - 0.5 * up
		&"blind":                                # the weight of a cat on the head, and hands that look for the way
			p[P.HEAD] += Vector3(-0.10, 0.12 * sin(t * 2.3), 0.09 * sin(t * 3.1)) * e
			p[P.LOW] += Vector3(-0.05, 0.10 * sin(t * 1.9), 0.05 * sin(t * 3.1)) * e
			face = &"strain"
			jaw = 4.0 + 3.0 * sin(t * 3.7)
			stare = 0.0
		&"claws":                                # on tiptoe, one leg wants to get away
			P.lean(p, 0.10 * e, 0.10 * sin(t * 3.0) * e, 0.12 * sin(t * 4.3) * e)
			p[P.HIPS].y += (0.004 + 0.008 * sin(t * 9.0)) * e
			face = &"strain" if fposmod(t, 1.1) < 0.45 else &"oh"
			jaw = 6.0
		&"clap":
			var beat := sin(t * TAU * 2.6)
			P.lean(p, 0.05 * e, 0.0, 0.03 * sin(t * TAU * 1.3) * e)
			p[P.HIPS].y -= 0.006 * absf(beat) * e
			p[P.HEAD].x += 2.5 * D * beat * e
			face = &"laugh"
		&"cheer":
			var up := _arc(0.22, 0.7)
			var hop := absf(sin(t * TAU * 1.15)) * up
			p[P.HIPS].y -= 0.045 * (1.0 - hop) * up
			p[P.HIGH].x += 9.0 * D * up
			p[P.LOW].x += 4.0 * D * up
			p[P.HEAD].x += 6.0 * D * up
			face = &"laugh"
			jaw = 13.0 * up
		&"ouch":                                 # the lower back is rubbed. Nothing is wrong. Really
			var up := _arc(0.45, 0.55)
			p[P.HIPS] += Vector3(0.0, 0.0, -0.035) * up
			p[P.TURN].x += 5.0 * D * up
			p[P.HIGH].x += 6.0 * D * up
			p[P.LOW].z -= 0.10 * up
			p[P.HEAD].x += 6.0 * D * up
			face = &"strain" if t < 1.1 else &"sad"
		&"pant":                                 # hands on the knees, out of breath
			P.low(p, 0.82 * e, 0.16 * e, 0.0, 0.0)
			p[P.HIGH].x += 0.035 * sin(t * TAU * 0.9) * e
			p[P.HEAD].x += (16.0 + 2.5 * sin(t * TAU * 0.9)) * D * e
			face = &"oh"
			jaw = 6.0 + 4.0 * sin(t * TAU * 0.9)
		&"flinch":
			var up := _arc(0.24, 0.60)
			P.low(p, 0.20 * up, 0.16 * up, 0.35 * up, 0.12 * up)
			p[P.HEAD] += Vector3(-14.0 * D, 0.45, 0.0) * up
			face = &"strain" if up > 0.3 else &"oh"
			stare = 1.0 - up
		&"stumble":
			var up := _arc(0.20, 0.75)
			P.low(p, 0.62 * up, 0.10 * up, 0.16 * sin(t * 9.0) * up, 0.14 * sin(t * 7.0) * up)
			p[P.HEAD].x += 14.0 * D * up
			face = &"strain"
			jaw = 7.0 * up


func _angle() -> float:
	if spot == null: return 0.0
	return clampf(atan2(-point_at.x, -point_at.z), -1.3, 1.3)


func _hand(i: int, to: Vector3, elbow_to: Vector3, wrist_is: Vector3, how: float, by := HumanMotionRig.GRIP) -> void:
	at[i] = to
	elbow[i] = elbow_to
	wrist[i] = wrist_is
	curl[i] = how
	offset[i] = by


## Where the hands go. Trunk and head are in their places now.
func after(rig: HumanMotionRig) -> void:
	var h := rig.hips_at
	var turn := Quaternion(Vector3.UP, rig.chest.get_euler().y * 0.6)
	match title:
		&"type":
			var c := point_at if spot != null else h + Vector3(0.0, 0.205, -0.40)
			for i in 2:
				var s: float = HumanMotionRig.SIDE[i]
				var glide := 0.018 * sin(t * 1.3 + s) + 0.010 * sin(t * 2.9 - s)
				_hand(i, c + Vector3(0.088 * s + glide, 0.035, 0.03), Vector3(0.65 * s, -0.75, 0.3), Vector3(76.0, -10.0, 0.0), 0.24, Vector3(-0.012, -0.115, 0.0))
				for f in 5: finger[i][f] = (0.05 if f == 0 else 0.16) * pow(maxf(sin(t * (7.0 + f * 1.7) + f * 2.1 + s * 1.4), 0.0), 3.0)
		&"drink":
			var up := _s(t / 1.1) * (1.0 - _s((t - 3.1) / 1.2))
			var low := h + Vector3(0.15, 0.27, -0.29)
			var high := rig.head_at + rig.head * Vector3(0.012, -0.050, -0.158)
			_hand(1, low.lerp(high, up) + Vector3(0.03, 0.0, -0.05) * sin(up * PI), Vector3(0.75, -0.65, 0.0), Vector3(8.0, 4.0, lerpf(4.0, 24.0, sip)), 0.60)
		&"stir":
			var c := point_at if spot != null else h + Vector3(0.10, 0.17, -0.40)
			_hand(1, c + Vector3(0.045 * cos(t * 5.0), 0.10, 0.035 * sin(t * 5.0)), Vector3(0.6, -0.8, 0.2), Vector3(38.0, 6.0, -6.0), 0.74)
			_hand(0, c + Vector3(-0.23, 0.02, 0.07), Vector3(-0.6, -0.8, 0.2), Vector3(20.0, 0.0, 0.0), 0.80)
		&"wipe":
			var c := point_at if spot != null else h + Vector3(0.08, 0.10, -0.40)
			_hand(1, c + Vector3(0.17 * sin(t * 3.0), 0.022, 0.055 * sin(t * 1.5)), Vector3(0.7, -0.5, 0.3), Vector3(72.0, -36.0, 0.0), 0.05, REST)
			_hand(0, c + Vector3(-0.30, 0.022, 0.10), Vector3(-0.8, -0.3, 0.4), Vector3(72.0, -40.0, 0.0), 0.08, REST)
		&"sweep":
			var x := sin(t * TAU / 1.3)
			_hand(0, h + turn * Vector3(0.02 - 0.03 * x, 0.36, -0.27), Vector3(-0.85, -0.5, 0.1), Vector3(52.0, 6.0, 0.0), 0.86)
			_hand(1, h + turn * Vector3(0.12 + 0.13 * x, 0.02, -0.38), Vector3(0.7, -0.6, 0.35), Vector3(-6.0, 4.0, -8.0), 0.86)
		&"phone":
			_hand(1, h + turn * Vector3(0.055, 0.335, -0.30), Vector3(0.45, -0.88, 0.1), Vector3(-52.0, 12.0, 6.0), 0.42)
			finger[1][0] = 0.25 * pow(maxf(sin(t * 2.6), 0.0), 4.0) - 0.15
		&"blind":
			for i in 2:
				var s: float = HumanMotionRig.SIDE[i]
				var a := t * 2.6 + i * 2.1
				_hand(i, rig.chest_at + turn * Vector3((0.24 + 0.09 * sin(a)) * s, 0.10 + 0.10 * sin(a * 1.31 + 0.6), -0.47 + 0.05 * cos(a)), Vector3(0.8 * s, -0.7, 0.2), Vector3(58.0, -46.0, 0.0), 0.10 + 0.08 * sin(a * 1.9))
		&"claws":
			for i in 2:
				var s: float = HumanMotionRig.SIDE[i]
				_hand(i, rig.chest_at + turn * Vector3(0.36 * s, 0.12 + 0.05 * sin(t * 8.0 + i * 2.0), -0.22), Vector3(0.9 * s, -0.6, 0.2), Vector3(30.0, -30.0, 0.0), 0.05)
		&"clap":
			var apart := 0.035 + 0.115 * (0.5 + 0.5 * sin(t * TAU * 2.6))
			for i in 2:
				var s: float = HumanMotionRig.SIDE[i]
				_hand(i, rig.chest_at + turn * Vector3(apart * s, 0.00 + 0.02 * s, -0.33), Vector3(0.85 * s, -0.75, 0.0), Vector3(12.0, -8.0, 14.0), 0.10, REST)
		&"cheer":
			var up := _arc(0.22, 0.7)
			for i in 2:
				var s: float = HumanMotionRig.SIDE[i]
				var low := h + Vector3(0.26 * s, 0.10, -0.16)
				_hand(i, low.lerp(rig.shoulder[i] + Vector3(0.17 * s, 0.50 + 0.04 * sin(t * TAU * 2.3 + i), -0.10), up) + rig.chest * Vector3(0.12 * s, 0.0, -0.16) * sin(up * PI), Vector3(0.9 * s, -0.4, 0.1), Vector3(20.0, -12.0, 0.0), lerpf(0.4, 0.92, up))
		&"ouch":
			var up := _arc(0.45, 0.55)
			var low := h + Vector3(0.27, 0.0, 0.02)
			_hand(1, low.lerp(h + rig.hips * Vector3(0.075, 0.13 + 0.035 * sin(t * 9.0), 0.150), up) + Vector3(0.10, 0.0, 0.05) * sin(up * PI), Vector3(1.0, -0.1, 0.75), Vector3(-30.0, 30.0, 0.0), 0.12, REST)
		&"pant":
			for i in 2:
				var s: float = HumanMotionRig.SIDE[i]
				_hand(i, rig.knee[i] + Vector3(0.015 * s, 0.075, -0.045), Vector3(0.95 * s, -0.2, 0.4), Vector3(50.0, -30.0, 0.0), 0.22, REST)
		&"flinch":
			var up := _arc(0.24, 0.60)
			for i in 2:
				var s: float = HumanMotionRig.SIDE[i]
				var low := h + Vector3(0.24 * s, 0.05, -0.12)
				_hand(i, low.lerp(rig.head_at + rig.chest * Vector3(0.10 * s, 0.03, -0.19), up), Vector3(0.9 * s, -0.5, 0.1), Vector3(-60.0 * up, -10.0, 0.0), 0.10, REST)
		&"stumble":
			var up := _arc(0.20, 0.75)
			for i in 2:
				var side: float = HumanMotionRig.SIDE[i]
				var flail := 0.07 * sin(t * 11.0 + side * 1.3) * up
				_hand(i, h + Vector3((0.26 + 0.20 * up) * side, 0.02 + 0.30 * up + flail, -0.10 - 0.36 * up + flail * side), Vector3(0.8 * side, -0.5, 0.3), Vector3(60.0, -24.0 * up, 0.0), 0.10)
		&"point":
			var from := rig.shoulder[1]
			var d := (point_at - from).normalized() if spot != null else Vector3(0.05, -0.05, -1.0).normalized()
			var near := minf(0.655, from.distance_to(point_at) - 0.02) if spot != null else 0.655
			_hand(1, from + d * near, Vector3(0.6, -0.8, 0.1), Vector3(44.0, 0.0, 0.0), 0.80, HumanMotionRig.TIP)
			finger[1][1] = -0.80
			finger[1][0] = -0.25
		&"hips":
			for i in 2:
				var s: float = HumanMotionRig.SIDE[i]
				_hand(i, h + rig.hips * Vector3(0.190 * s, 0.105, 0.015), Vector3(1.0 * s, -0.05, 0.30), Vector3(34.0, 0.0, 0.0), 0.95, KNUCKLES)
		&"facepalm":
			_hand(1, rig.head_at + rig.head * Vector3(0.012, 0.040, -0.122), Vector3(0.50, -0.85, -0.25), Vector3(-80.0, 6.0, 0.0), 0.12, REST)
		&"stretch":
			var up := _arc(1.4, 1.1)
			for i in 2:
				var s: float = HumanMotionRig.SIDE[i]
				var low := h + Vector3(0.27 * s, 0.02, -0.10)
				var high := rig.shoulder[i] + rig.chest * Vector3(0.10 * s, 0.60, 0.02)
				var out := rig.chest * Vector3(0.16 * s, 0.0, -0.26) * sin(up * PI)
				_hand(i, low.lerp(high, up) + out, Vector3(0.95 * s, -0.1, 0.25), Vector3(30.0, -14.0 * up, 0.0), lerpf(0.75, 0.10, _s((t - 1.2) / 0.8)))
		&"yawn":
			var up := _arc(1.0, 1.1)
			var low := h + Vector3(-0.17, 0.20, -0.24)
			_hand(0, low.lerp(rig.head_at + rig.head * Vector3(-0.005, -0.052, -0.150), up), Vector3(-0.55, -0.80, -0.2), Vector3(-62.0, 10.0, 0.0), 0.34, REST)
		&"laugh":
			_hand(1, rig.chest_at + rig.chest * Vector3(0.015, -0.115, -0.165), Vector3(0.85, -0.5, 0.15), Vector3(2.0, 18.0, 0.0), 0.14, REST)
