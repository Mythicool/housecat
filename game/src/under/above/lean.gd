extends RefCounted
## The eye of the player looks up with the cat: when the great eye comes, for a moment, and as long as somebody looks in its direction. The view of the player is not touched, whoever turns away has the usual picture at once.
##   lead(place, true)   in every tick. true: also without being asked (the first glance)          drop()

const IN := 0.9
const OUT := 0.5
const TOWARDS := 46.0            ## degrees from the view to the eye: nearer than that is meant
const FOV := 50.0

var much := 0.0
var _want := false
var _led := -9
var _before := Callable()
var _to := Vector3.ZERO


## Does the player look up there? Straight above nobody can turn the view, so looking up as far as it goes is enough.
static func looks_at(at: Vector3) -> bool:
	var cam := World.cam as CatCamera
	var cat := World.cat as Cat
	if cam == null or cat == null: return false
	var way := (at - cat.global_position - Vector3.UP * 0.2).normalized()
	if rad_to_deg(way.angle_to(CatCamera._dir(cam.yaw, cam.pitch))) < TOWARDS: return true
	return cam.pitch < -0.55 and way.y > 0.80


func lead(at: Vector3, unasked: bool) -> void:
	var cam := World.cam as CatCamera
	if cam == null or cam.eyes or float(Cfg.v("video/shake")) <= 0.0: return
	_want = unasked or looks_at(at)
	_led = Engine.get_physics_frames()
	_to = at if much <= 0.0 else _to.lerp(at, 0.12)
	if _want and cam.guide != _guide:
		_before = cam.guide
		cam.guide = _guide


func drop() -> void:
	much = 0.0
	_want = false
	var cam := World.cam as CatCamera
	if cam and cam.guide == _guide: cam.guide = _before
	_before = Callable()


## From behind and below the cat, so that its ears stand in the picture before the light.
func _guide(dt: float) -> bool:
	if _before.is_valid() and _before.call(dt): return true
	var cam := World.cam as CatCamera
	var cat := World.cat as Cat
	var on := _want and Engine.get_physics_frames() - _led < 3 and World.state == &"playing" and cat.velocity.length() < 3.5
	much = move_toward(much, 1.0 if on else 0.0, dt / (IN if on else OUT))
	if much <= 0.0:
		drop()
		return false
	var own := cam.global_transform
	var foot := cat.get_global_transform_interpolated() * Vector3(0, 0, -0.14)
	var way := (_to - foot).normalized()
	var back := Vector3(way.x, 0, way.z)
	back = (-back.normalized() if back.length() > 0.12 else -cat.ahead()).rotated(Vector3.UP, 0.75)          # a little from the side, or its tail would stand before everything
	var up := asin(clampf(way.y, -1.0, 1.0))
	var eye := foot + back * lerpf(1.0, 0.55, smoothstep(0.7, 1.3, up)) + Vector3.UP * 0.10
	var h := cat.ray(foot + Vector3.UP * 0.22, eye)
	if not h.is_empty(): eye = (foot + Vector3.UP * 0.22).lerp(h.position, 0.85)
	var side := eye.direction_to(_to).cross(Vector3.UP).normalized()
	var shot := Basis.looking_at(eye.direction_to(_to).rotated(side, -deg_to_rad(FOV * 0.34)), Vector3.UP if absf(eye.direction_to(_to).y) < 0.985 else -back)
	var k := smoothstep(0.0, 1.0, much)
	cam.global_transform = Transform3D(Basis(own.basis.get_rotation_quaternion().slerp(shot.get_rotation_quaternion(), k)), own.origin.lerp(eye, k))
	cam.fov = lerpf(cam.fov, FOV, k)
	return true
