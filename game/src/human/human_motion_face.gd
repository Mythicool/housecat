class_name HumanMotionFace
extends RefCounted
## Eyes, head, lids, breath and the look on the face. The eyes jump to a thing first, the head follows softly and does most of the way, the eyes do the rest.
## moods: rest, happy, sleepy, laugh, oh, angry, sad, shut, sip, strain, yawn. asleep closes the eyes and slows the breath.

const MOODS := {      # lids (left and right), brows up (left and right), brows together, smile, teeth, round lips, jaw in degrees
	&"rest": [0.0, 0.0, 0.0, 0.20, 0.0, 0.0, 0.0], &"happy": [0.10, 0.2, 0.0, 0.75, 0.25, 0.0, 0.0], &"sleepy": [0.46, -0.4, 0.0, 0.10, 0.0, 0.0, 0.0],
	&"laugh": [0.24, 0.4, 0.0, 1.0, 1.0, 0.0, 0.0], &"oh": [-0.4, 1.0, 0.0, 0.0, 0.0, 0.9, 9.0], &"angry": [0.16, -0.9, 1.0, -0.8, 0.0, 0.0, 0.0],
	&"sad": [0.12, 0.35, 0.8, -0.6, 0.0, 0.0, 0.0], &"shut": [1.0, -0.2, 0.3, -0.1, 0.0, 0.0, 0.0], &"sip": [0.42, 0.1, 0.0, 0.0, 0.0, 0.55, 2.0],
	&"strain": [0.92, -0.3, 0.45, 0.1, 0.0, 0.2, 0.0], &"yawn": [0.88, 0.6, 0.0, 0.0, 0.45, 0.0, 0.0]}
const D := PI / 180.0

var body: HumanBody
var rig: HumanMotionRig
var mood: StringName = &"rest"
var target: Variant = null       ## Vector3, Node3D or null
var asleep := false
var talk := 0.0                  ## 0 .. 1: how far the mouth is open for a word, set in every picture by whoever speaks
var pace := 6.6                  ## how fast the head turns to a thing. 2.2 is a long, slow look
var effort := 0.0                ## 0 .. 1: out of breath

var _head := HumanSpring.new()
var _gaze := Vector2.ZERO
var _look := Vector2.ZERO        ## yaw and pitch from the head to the target
var _n := PackedFloat32Array([0.0, 0.0, 0.0, 0.2, 0.0, 0.0, 0.0])
var _air := 0.0
var _jaw := 0.0
var _follow := 1.0
var _has := 0.0                  ## 0 .. 1: there is something to look at
var _wait := 2.0
var _blink := 0.0
var _rng := RandomNumberGenerator.new()


func _init(b: HumanBody, r: HumanMotionRig) -> void:
	body = b
	rig = r
	_rng.seed = 77


## The turn of the head. base: what the head counts from, extra: the turn that the pose wants, lead: the head turns into a curve first, follow: 0 = the target is ignored.
func look(dt: float, inv: Transform3D, base: Quaternion, extra: Vector3, lead: float, follow: float) -> void:
	var goal := Vector3(0.0, lead, 0.0)
	var to: Variant = null
	if typeof(target) == TYPE_VECTOR3: to = inv * (target as Vector3)
	elif is_instance_valid(target) and target is Node3D: to = inv * (target as Node3D).get_global_transform_interpolated().origin          # valid first: what they looked at may be gone
	if asleep: to = null
	_follow = move_toward(_follow, follow, dt * 2.6)
	_has = move_toward(_has, 0.0 if to == null else 1.0, dt * 2.6)
	follow = smoothstep(0.0, 1.0, _follow)
	if to != null:
		var d := base.inverse() * ((to as Vector3) - rig.head_at - rig.head * Vector3(0.0, 0.044, -0.06))
		var over := rig.chest.get_euler().y if base == Quaternion.IDENTITY else 0.0
		var y := clampf(wrapf(atan2(-d.x, -d.z), -PI, PI), over - 1.20, over + 1.20)
		var x := clampf(atan2(d.y, Vector2(d.x, d.z).length()), -0.95, 0.75)
		_look = Vector2(y, x)
		if absf(y - _head.at.y) < 0.10 and absf(x - _head.at.x) < 0.08 and _head.speed.length_squared() < 0.01: goal = _head.at       # a short way is done by the eyes alone
		else: goal = Vector3(x * 0.80, y * 0.90, 0.0)
	var h := _head.tick(goal * follow, pace, dt)
	var turn := base * Quaternion.from_euler(h + extra * (1.0 - 0.8 * follow * smoothstep(0.0, 1.0, _has)))
	rig.set_head(turn.normalized())
	var g := Vector2.ZERO
	if to != null:
		var e := rig.head.inverse() * ((to as Vector3) - rig.head_at) - Vector3(0.0, 0.044, -0.06)
		g = Vector2(clampf(atan2(e.x, -e.z), -0.48, 0.48), clampf(atan2(e.y, Vector2(e.x, e.z).length()), -0.42, 0.36)) * follow
	elif not asleep and absf(lead) > 0.05: g.x = clampf(-lead * 0.8, -0.3, 0.3)
	var step := g - _gaze
	_gaze = g if step.length() < 0.004 else _gaze + step * (1.0 - exp(-34.0 * dt))
	if _gaze.distance_to(body.gaze) > 0.0035 or _gaze == g: body.gaze = _gaze


## play_mood and jaw: what a small play wants.
func tick(dt: float, play_mood: StringName, jaw: float) -> void:
	var m: Array = MOODS.get(play_mood if play_mood != &"" else (&"shut" if asleep else mood), MOODS.rest)
	var e := 1.0 - exp(-9.0 * dt)
	for k in 7: _n[k] = m[k] if absf(m[k] - _n[k]) < 0.003 else lerpf(_n[k], m[k], e)
	_wait -= dt
	if _wait <= 0.0:
		_wait = _rng.randf_range(1.8, 6.0) if _rng.randf() > 0.12 else 0.28
		_blink = 0.17
	_blink = maxf(_blink - dt, 0.0)
	var shut := 0.0 if _blink <= 0.0 else sin(PI * clampf(_blink / 0.17, 0.0, 1.0))
	var lid := lerpf(_n[0], 1.0, shut) + clampf(-_gaze.y * 0.55, 0.0, 0.22) * (1.0 - shut)
	body.lids = Vector2(lid, lid)
	body.brow_up = Vector2(_n[1], _n[1])
	body.brow_in = _n[2]
	body.smile = lerpf(_n[3], 0.35 if asleep else _n[3], 0.5)
	body.part = maxf(_n[4], 0.35 * talk)
	body.pucker = _n[5]
	var open := _n[6] + jaw + 9.0 * talk
	_jaw = open if absf(open - _jaw) < 0.05 else lerpf(_jaw, open, 1.0 - exp(-26.0 * dt))
	rig.jaw = _jaw * D
	_air = fposmod(_air + dt * (0.17 if asleep else lerpf(0.24, 0.62, effort)), 1.0)
	var b := sin(PI * smoothstep(0.0, 0.42, _air) * 0.5) if _air < 0.42 else 0.5 + 0.5 * cos(PI * smoothstep(0.42, 0.92, _air))
	body.breath = b * (1.0 if asleep else lerpf(0.55, 1.0, effort))
