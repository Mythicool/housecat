class_name FloorSeat
extends RefCounted
## Robin sits down on the floor because they want to: bends the knees, a hand goes to the floor, the seat comes down, the legs are crossed. HumanMotionFalls knows only how one gets there by accident.
## The posture is "floor" as after a fall, so every other order gets Robin up first.
##   s.order(FloorSeat.sit.bind(human, Transform3D(place, -z ahead)), 40.0)       lap(human): where a book, a plate or a keyboard lies then

const P := preload("res://src/human/human_motion_poses.gd")
const F := preload("res://src/human/human_motion_falls.gd")
const NEAR := 0.25               ## who sits there already does not get up for it
const LAP := Vector3(0.0, 0.205, -0.31)          ## from the hips


static func sit(r: Human, at: Transform3D, how: StringName = &"walk") -> void:
	if r.motion.posture == &"floor" and Vector2(at.origin.x - r.global_position.x, at.origin.z - r.global_position.z).length() < NEAR: return
	r._style(how)
	r._begin(&"sit_down", [r._trip_job(at), [_down.bind(r), func() -> bool: return not r.motion.poses.moving], [_touch.bind(r), func() -> bool: return not r.motion.poses.moving], [_cross.bind(r), r.motion.settled], [_solid.bind(r), func() -> bool: return true]])


static func lap(r: Human) -> Vector3: return r.motion._x * (r.motion.rig.hips_at + LAP)


static func is_down(r: Human) -> bool: return r.motion.posture == &"floor" and not r.busy()


## Deep into the knees.
static func _down(r: Human) -> void:
	var m := r.motion
	m.crouch = Vector2.ZERO
	m.stop_play()
	m.posture = &"floor"
	m.arms.sits = false
	m.falls.stop()
	m.falls.t = 0.0                              # Human makes the legs solid as soon as this is later than the landing
	m.falls.hit_at = 99.0
	for i in 2: if not r.hands.holds(i): m.arms.give(i, HumanMotionArms.HANG, 0.5)
	var bend := P.stand()
	P.low(bend, 0.50, 0.62, 0.0, 0.0)
	var deep := P.stand()
	P.low(deep, 0.80, 1.0, 0.0, 0.10)
	for p: PackedVector3Array in [bend, deep]: _arms(p, 0.75, 0.25, 0.55)
	m.poses.move([[0.55, bend, Quaternion.IDENTITY], [1.05, deep, Quaternion.IDENTITY]])


## One hand looks for the floor behind the back, then the seat follows. The feet stay where they are.
static func _touch(r: Human) -> void:
	var m := r.motion
	m.falls._lean(1, 0.27, -0.13)
	var low := F.body(0.200, F.BACK * 0.80, -0.10, -0.26, -0.18, 0.30)
	var down := F.body(F.SEAT, F.BACK, 0.22, -0.18, -0.16, 0.02)
	for p: PackedVector3Array in [low, down]: _arms(p, 0.80, 0.22, 0.60)
	m.poses.move([[0.42, low, Quaternion.IDENTITY], [0.72, down, Quaternion.IDENTITY, [P.HIPS]], [0.95, down, Quaternion.IDENTITY]])
	Sfx.play(&"cloth", m.head_at(), -2.0)


static func _cross(r: Human) -> void:
	var m := r.motion
	var end := crossed(r)
	var half := end.duplicate()
	half[P.TURN].x += 0.12
	for i in 2: half[P.LEG + i].x += 0.22 if i == 0 else 0.10
	m.poses.move([[0.42, half, Quaternion.IDENTITY], [0.85, end, Quaternion.IDENTITY]])
	m.rest_arm(1, 0.8)
	m.arms.grip[1] = -1.0


## The seat of a tailor: knees out, one shin before the other, the back upright.
static func crossed(r: Human) -> PackedVector3Array:
	var p := F.body(F.SEAT, F.BACK, 0.02, -0.12, -0.10, -0.04)
	p[P.KNEE + 1].z = 0.85
	for i in 2:
		var s: float = HumanMotionRig.SIDE[i]
		r.motion.falls.leg_to(p, i, Vector3(-0.035 * s, 0.070, F.BACK - (0.385 if i == 0 else 0.255)), Vector3(1.0 * s, 0.42, -0.42), 0.0)
		p[P.FREE][i] = 1.0
	_arms(p, 0.42, 0.34, 0.95)
	return p


static func _arms(p: PackedVector3Array, raise: float, out: float, elbow: float) -> void:
	for i in 2:
		p[P.ARM + i] = Vector3(raise, out, 0.35)
		p[P.FORE + i] = Vector3(elbow, 0.6, 0.0)
		p[P.HAND + i] = Vector3(0.0, 0.0, 0.18)


## From now on a cat can lie on these legs.
static func _solid(r: Human) -> void:
	r.motion.falls.hit_at = 0.0
	r.motion.falls.t = 1.0
