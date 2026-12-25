class_name CallView
extends Node3D
## The small camera over the desk screen: what the six people see. It is a real picture of the room, a small one, ten times a second, and only while somebody can see the screen.
## It also knows what is before its lens:
##   view.what      "" nothing, cat, eye (a face, very near), behind, tail, sleep          view.near   metres to the nearest bit of cat
##   view.places    where cat and Robin are on the picture, for the background that cuts them out badly

const SIZE := Vector2i(320, 180)
const FOV := 78.0                ## wide, as these things are: it sees the keys below it and the face of somebody on the chair
const TILT := -27.0
const EVERY := 0.1               ## seconds between two pictures
const LENS := Vector3(5.04, 1.371, -4.719)
const CAT := ["head", "chest", "hips", "tail4", "tail7"]
const ROUND := [0.075, 0.090, 0.095, 0.030, 0.030]          ## metres, for the cut-out

var what: StringName = &""
var near := 99.0
var places := PackedVector4Array()
var robin_there := false
var pictures := 0                ## for the tests
var usec := 0
var _view := SubViewport.new()
var _cam := Camera3D.new()
var _env: Environment
var _next := 0.0
var _look := 0.0
var _seen := VisibleOnScreenNotifier3D.new()


func _init() -> void:
	name = "CallView"
	places.resize(8)


func _ready() -> void:
	_view.size = SIZE
	_view.msaa_3d = get_tree().root.msaa_3d
	_view.positional_shadow_atlas_size = 0
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_view.gui_disable_input = true
	add_child(_view)
	_view.add_child(_cam)
	_cam.fov = FOV
	_cam.near = 0.012
	_cam.far = 12.0
	_cam.current = true
	_cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_cam.global_transform = Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, deg_to_rad(TILT)), LENS)
	_seen.aabb = AABB(Vector3(-0.27, -0.15, 0.0), Vector3(0.54, 0.30, 0.01))
	add_child(_seen)
	_seen.global_position = Vector3(5.04, 1.175, -4.73)


func texture() -> Texture2D: return _view.get_texture()


func is_seen() -> bool: return _seen.is_on_screen() and World.cam != null and World.cam.global_position.distance_to(LENS) < 9.0


func rest() -> void:
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	what = &""


## Call it in every picture while there is a call.
func tick(dt: float) -> void:
	_look -= dt
	if _look <= 0.0:
		_look = 0.12
		_judge()
	_next -= dt
	if _next > 0.0 or not is_seen(): return
	_next = EVERY
	var t0 := Time.get_ticks_usec()
	if _env == null and World.light:
		_env = World.light.env.duplicate() as Environment
		for p: String in ["ssao_enabled", "ssr_enabled", "glow_enabled", "volumetric_fog_enabled"]: _env.set(p, false)
		_env.adjustment_enabled = World.web          # see pet_eye.gd
		_cam.environment = _env
	if _env:
		var l: float = World.light.bounce.brightness(LENS + Vector3(0, 0, 0.3), Vector3.BACK)
		if l < 0.0: l = World.light.sky_side.y
		_env.tonemap_exposure = HouseLight.EYE * pow(maxf(l, 0.012), -HouseLight.ADAPT) * 1.25
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	pictures += 1
	usec = Time.get_ticks_usec() - t0


## Where a place in the house is on the picture: x and y 0..1, z metres before the lens (negative: behind it).
func _on(p: Vector3) -> Vector3:
	var q := _cam.global_transform.affine_inverse() * p
	var d := maxf(-q.z, 0.02)
	var h := d * tan(deg_to_rad(FOV * 0.5))
	return Vector3(0.5 + 0.5 * q.x / (h * SIZE.x / SIZE.y), 0.5 - 0.5 * q.y / h, -q.z)


static func _inside(p: Vector3, wide := 0.0) -> bool: return p.z > 0.0 and p.x > -wide and p.x < 1.0 + wide and p.y > -wide and p.y < 1.0 + wide


func _judge() -> void:
	for i in 8: places[i] = Vector4.ZERO
	what = &""
	near = 99.0
	robin_there = false
	var r := Office.robin()
	if r and r.global_position.distance_to(LENS) < 3.4:
		var k := 5
		for h: float in [1.22, 0.95, 0.70]:
			var q := _on(r.global_position * Vector3(1, 0, 1) + Vector3.UP * (h if r.global_position.distance_to(LENS) < 1.5 else h + 0.35))
			if _inside(q, 0.1):
				places[k] = Vector4(q.x, q.y, 0.17 / maxf(q.z, 0.2), 1.0)
				robin_there = true
			k += 1
	var skel := Office.skel()
	var cat := World.cat as Cat
	if skel == null or cat == null or cat.global_position.distance_to(LENS) > 3.6 or Plan.room_at(cat.global_position) != &"office": return
	var all := []
	for i in CAT.size():
		var p := skel.global_transform * skel.get_bone_global_pose(skel.find_bone(CAT[i])).origin
		var q := _on(p)
		all.append(q)
		if not _inside(q, 0.05): continue
		places[i] = Vector4(q.x, q.y, ROUND[i] / maxf(q.z, 0.08) * 1.1, 1.0)
		near = minf(near, q.z)
	if near > 90.0: return
	var ahead := -cat.global_basis.z                               # +z of the room is away from the lens
	what = &"cat"
	if cat.pose == &"sleep": what = &"sleep"
	elif _inside(all[4]) and all[4].z < 0.24 or _inside(all[3]) and all[3].z < 0.20: what = &"tail"
	elif _inside(all[0], 0.05) and all[0].z < 0.50 and ahead.z < -0.45: what = &"eye"
	elif _inside(all[2]) and all[2].z < 0.75 and ahead.z > 0.45: what = &"behind"
