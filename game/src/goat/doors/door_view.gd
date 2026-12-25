class_name DoorView
extends Node
## What the player sees while the cat is under a door: the house is cut open like a doll's house. The eye goes round to the right side of the cat, into the line of the wall, and looks along it:
## one room at the left, the other one at the right, the leaf between them seen from its edge, and below it something that was a cat.
## The near plane of the lens cuts away what stands before the cat. A sheet right behind that plane (shaders/goat/door_cut.gdshader) closes what was cut: raw wood in the leaf, boards and earth below the floor.
## The yaw of CatCamera is not touched, so "forward" stays forward for the hand. With "camera shake" 0 the eye goes through the door behind the cat, as it does everywhere.
##   DoorView.now.much   0 the usual view .. 1 the cut       lead(door, lane, way, ahead): call it in every picture as long as the view shall last

const SIDE := 0.86               ## metres from the lane of the cat to the eye
const HIGH := 0.115
const FOV := 47.0
const IN := 0.42                 ## seconds
const OUT := 0.40
const CUT := 0.16                ## what is nearer to the lane than this is seen

static var now: DoorView

var much := 0.0
var cost_usec := 0

var _cam: CatCamera
var _sheet: MeshInstance3D
var _mat: ShaderMaterial
var _door: Door
var _lane := 0.0
var _way := Vector3.FORWARD
var _ahead := 0.0
var _fov := FOV
var _led := 0                    ## the picture in which somebody asked for the view last
var _rooms: Array[StringName] = []


static func steps() -> Array:
	return [{"at": 742, "name": "Sawing the doors open", "run": func() -> void: World.stage.add_child(DoorView.new())}]


func _init() -> void:
	name = "DoorView"
	now = self
	process_priority = 9         # right before the eye
	process_mode = Node.PROCESS_MODE_PAUSABLE


func _ready() -> void:
	_cam = World.cam as CatCamera
	if _cam == null: return
	_cam.guide = _guide
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/goat/door_cut.gdshader")
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	q.material = _mat
	_sheet = MeshInstance3D.new()
	_sheet.name = "Cut"
	_sheet.mesh = q
	_sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sheet.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_sheet.visible = false
	add_child(_sheet)


func _exit_tree() -> void:
	_let_rooms_go()
	if now == self: now = null


## way: through the door, away from the cat. ahead: metres that the middle of the picture lies beyond the leaf.
func lead(door: Door, lane: float, way: Vector3, ahead := 0.0, fov := FOV) -> void:
	if door != _door or much <= 0.0:
		_fov = fov
		_lane = lane
		_ahead = ahead
	_door = door
	_way = way
	_lane = lerpf(_lane, lane, 0.2)
	_ahead = lerpf(_ahead, ahead, 0.12)
	_fov = lerpf(_fov, fov, 0.12)
	_led = Engine.get_process_frames()


func _process(_dt: float) -> void:
	var s := (World.cat as Cat).squeeze if World.cat else null
	if s and s.door and s.at < 0.36: lead(s.door, s._along, s.way, clampf(s.at, -0.2, 0.2) * 0.5)


## The camera asks this in every picture, after it has put itself where it wants to be.
func _guide(dt: float) -> bool:
	var t0 := Time.get_ticks_usec()
	var on := is_instance_valid(_door) and Engine.get_process_frames() - _led < 2 and float(Cfg.v("video/shake")) > 0.0 and World.state != &"title"
	much = move_toward(much, 1.0 if on else 0.0, dt / (IN if on else OUT))
	if much <= 0.0 or not is_instance_valid(_door):
		if _sheet.visible or not _rooms.is_empty(): _end()
		return false
	_place(smoothstep(0.0, 1.0, much))
	cost_usec = Time.get_ticks_usec() - t0
	return true


func _place(k: float) -> void:
	var own := _cam.global_transform
	var side := _way.cross(Vector3.UP).normalized()          # the right hand of the cat: it always goes from left to right in the picture
	var foot := _door.place(_lane, 0.0)
	var eye := foot + side * SIDE + _way * _ahead * 0.5 + Vector3.UP * HIGH
	var to := foot + _way * _ahead + Vector3.UP * (HIGH + 0.075 * _fov / FOV)
	var cut := Transform3D(Basis.looking_at(to - eye), eye)
	var x := Transform3D(Basis(own.basis.get_rotation_quaternion().slerp(cut.basis.get_rotation_quaternion(), k)), own.origin.lerp(eye, k))
	_cam.global_transform = x
	_cam.fov = lerpf(_cam.fov, _fov, k)
	# the frame of the door, the wall and what stands beside it open as soon as the eye comes near to them
	var into_wall := smoothstep(0.42, 0.16, absf((x.origin - foot).dot(_way)))
	var frame := (_door.wide - _lane if side.dot(_door.pose_at(0.0).basis.x) > 0.0 else _lane) - 0.012
	var far := (foot - x.origin).dot(-x.basis.z) - clampf(frame, 0.12, CUT)
	_cam.near = lerpf(CatCamera.NEAR, maxf(far, CatCamera.NEAR), into_wall)
	_sheet.visible = into_wall > 0.02
	if _sheet.visible:
		var deep := _cam.near + 0.0015
		var high := 2.0 * deep * tan(deg_to_rad(_cam.fov) * 0.5) * 1.05
		var s := get_viewport().get_visible_rect().size
		_sheet.global_transform = Transform3D(x.basis.scaled_local(Vector3(high * s.x / maxf(s.y, 1.0), high, 1.0)), x.origin - x.basis.z * deep)
		var facing := _door.pose_at(0.0).basis.z.dot(_door.into())
		_mat.set_shader_parameter(&"to_door", _door.pose_at(0.0).affine_inverse())
		_mat.set_shader_parameter(&"leaf", Vector4(_door.wide, 2.02, facing * -Door.THICK * 0.5, Door.THICK * 0.5))
		_mat.set_shader_parameter(&"sill", Vector4(_door.sill, facing * -(Shell.HALF + 0.001), 0.15 if _door.title == &"front" else 0.08, _door.sill + 0.018))
	_show_rooms(foot)
	_adapt(foot, k)
	_cam._fade_cat()


## The usual eye gets used to the room in which it stands, and here it sees two. The brighter one counts, or a sunny hall beside a dark bathroom would be white.
func _adapt(foot: Vector3, k: float) -> void:
	var l := World.light as HouseLight
	if l == null or l.bounce == null or l.exposure <= 0.0: return
	var most := 0.0
	for side: float in [-0.5, 0.5]:
		var b := l.bounce.brightness(foot + _way * side + Vector3.UP * 0.3, -_cam.global_basis.z)
		most = maxf(most, b if b >= 0.0 else l.sky_side.y * 0.5)
	if most > 0.0: l.env.tonemap_exposure = lerpf(l.exposure, minf(l.exposure, HouseLight.EYE * pow(maxf(most, HouseLight.DARKEST), -HouseLight.ADAPT) * 1.35), k)


## Both rooms are drawn, whatever the shut door says.
func _show_rooms(foot: Vector3) -> void:
	var v: VisibleRooms = (World.house as House).view
	if _rooms.is_empty(): for s: float in [-0.5, 0.5]: _rooms.append(Plan.room_at(foot + _way * s))
	for r in _rooms: if r != &"outside" and not v.also.has(r): v.also.append(r)


func _let_rooms_go() -> void:
	if _rooms.is_empty() or not is_instance_valid(World.house): return
	for r in _rooms: (World.house as House).view.also.erase(r)
	_rooms.clear()


func _end() -> void:
	_let_rooms_go()
	_sheet.visible = false
	_cam.near = 0.01 if _cam._inside else CatCamera.NEAR
	_door = null
