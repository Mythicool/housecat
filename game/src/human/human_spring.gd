class_name HumanSpring
extends RefCounted
## A value that goes to its goal softly and stops there exactly: the exact solution of a spring that never swings over, so the length of a picture does not matter.
## With the goal zero it is what is left of an old pose after a sudden change. strength: 4.74 / seconds until 95 percent are done.

var at := Vector3.ZERO
var speed := Vector3.ZERO


func tick(goal: Vector3, strength: float, dt: float) -> Vector3:
	if at == goal and speed == Vector3.ZERO: return at
	var d := at - goal
	var j := speed + d * strength
	var e := exp(-strength * dt)
	d = (d + j * dt) * e
	speed = (speed - j * strength * dt) * e
	if d.length_squared() < 0.00000001 and speed.length_squared() < 0.000001:
		at = goal
		speed = Vector3.ZERO
	else: at = goal + d
	return at


func put(v: Vector3, moving := Vector3.ZERO) -> void:
	at = v
	speed = moving


## A turn as axis times angle, and back.
static func to_turn(v: Vector3) -> Quaternion:
	var l := v.length()
	return Quaternion(v / l, l) if l > 0.000001 else Quaternion.IDENTITY


static func from_turn(q: Quaternion) -> Vector3:
	if q.w < 0.0: q = -q
	var v := Vector3(q.x, q.y, q.z)
	var l := v.length()
	return v * (2.0 * atan2(l, q.w) / l) if l > 0.000001 else Vector3.ZERO
