class_name StareView
extends RefCounted
## The picture of a contest at the pane: the eye of the player leans over the shoulder of Smokey until both faces are big. The view of the player is not touched: whoever turns it away
## leaves this picture, and that is what it looks like to lose. With "camera shake" 0 the eye stays where it is.
##   lead(window, cat, maple)    in every tick as long as it shall last        drop()   back at once

const IN := 0.55                 ## seconds
const OUT := 0.40
const BACK := 0.66               ## metres from the wall to the eye
const HIGH := 0.31               ## above the sill
const FOV := 46.0

var much := 0.0
var _led := -9
var _before := Callable()
var _eye := Vector3.ZERO
var _to := Vector3.ZERO


func lead(w: StringName, cat: Cat, maple: SecondCat) -> void:
	var cam := cat.camera
	# The cat's own eyes must stay inside its hidden body.
	if cam == null or cam.eyes or float(Cfg.v("video/shake")) <= 0.0: return
	var f := Shell.frame(Plan.OPENINGS[w])
	var q := RivalWay.local(w, cat.global_position)
	var m := RivalWay.local(w, maple.at)
	var side := signf(m.x - q.x) if absf(m.x - q.x) > 0.02 else 1.0
	var sill := float(Plan.OPENINGS[w].sill)
	var eye := f * Vector3(q.x + side * 0.15, maxf(q.y, sill) + HIGH, maxf(q.z, 0.0) + BACK)
	var face := maple.motion.head_at() * maple.big
	var mine := cat.global_position + cat.ahead() * 0.10 + Vector3.UP * 0.17
	var to := mine.lerp(face, 0.66)
	if much <= 0.0:
		_eye = eye
		_to = to
		if cam.guide != _guide:
			_before = cam.guide
			cam.guide = _guide
	_eye = _eye.lerp(eye, 0.06)
	_to = _to.lerp(to, 0.10)
	_led = Engine.get_physics_frames()


func drop() -> void:
	much = 0.0
	var cam := World.cam as CatCamera
	if cam and cam.guide == _guide: cam.guide = _before
	_before = Callable()


## The camera asks this in every picture, after it has put itself where it wants to be.
func _guide(dt: float) -> bool:
	if _before.is_valid() and _before.call(dt): return true
	var cam := World.cam as CatCamera
	var on := Engine.get_physics_frames() - _led < 3 and World.state == &"playing"
	much = move_toward(much, 1.0 if on else 0.0, dt / (IN if on else OUT))
	if much <= 0.0:
		drop()
		return false
	var own := cam.global_transform
	var way := (_to - _eye).normalized()
	var turned := rad_to_deg((-own.basis.z).angle_to(way))
	var k := smoothstep(0.0, 1.0, much) * smoothstep(62.0, 34.0, turned)
	var shot := Basis.looking_at(way)
	cam.global_transform = Transform3D(Basis(own.basis.get_rotation_quaternion().slerp(shot.get_rotation_quaternion(), k)), own.origin.lerp(_eye, k))
	cam.fov = lerpf(cam.fov, FOV, k)
	return k > 0.0
