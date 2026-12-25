class_name ShowerBox
extends Node3D
## Robin has a shower. The curtain goes round the bath, water falls and steams, and nobody sees anything, until somebody uses the toilet. Then a head comes out of the curtain.
##   ShowerBox.now   on (0 .. 1), cold(seconds): the water is cold now, and out comes the head
## The scene "shower" itself is in mind_day.gd, it only stands before the bath. This here lifts Robin in as soon as they stand there, and puts them back in the very picture in which the scene is over.

const IN := Vector3(0.0, 0.215, -0.42)                          ## where Robin stands, in the bath
const SHUTS := 0.9               ## seconds of the curtain
const BEND := 52.0               ## degrees, then the head is outside and the robe is not

static var now: ShowerBox

var on := 0.0
var inside := false
var peeks := 0                   ## for the tests
var _curtain := MeshInstance3D.new()
var _rain := MeshInstance3D.new()
var _mat := ShaderMaterial.new()
var _wet := ShaderMaterial.new()
var _before := Vector3.ZERO
var _still := 0.0
var _peek := 0.0
var _bent := 0.0
var _step := -1.0
var _shown := -1.0


static func steps() -> Array:
	return [{"at": 728, "name": "Hanging up the curtain", "run": func() -> void:
		if World.house == null or World.stage == null: return
		var s := ShowerBox.new()
		World.stage.add_child(s)
		s.global_position = preload("res://src/house/furniture/bath_parts.gd").TUB}]


func _init() -> void:
	now = self
	name = "ShowerBox"


func _exit_tree() -> void:
	if now == self: now = null


func _ready() -> void:
	_mat.shader = load("res://shaders/goat/shower_curtain.gdshader")
	_curtain.mesh = _strip(416, 18)
	_curtain.material_override = _mat
	_curtain.custom_aabb = AABB(Vector3(-0.42, 0.4, -0.9), Vector3(0.84, 1.6, 1.8))
	_curtain.visibility_range_end = 14.0
	add_child(_curtain)
	_wet.shader = load("res://shaders/goat/shower_rain.gdshader")
	_rain.mesh = cones([[0.025, 0.05, 2.02, 0.22, 0.0], [0.055, 0.11, 2.02, 0.22, 0.0], [0.082, 0.17, 2.02, 0.22, 0.0], [0.22, 0.26, 2.45, 1.0, 1.0]])
	_rain.material_override = _wet
	_rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rain.position = Vector3(0.02, 0.0, -0.57)
	_rain.visible = not World.is_booted                                      # drawn once behind the loading screen
	if not World.is_booted: World.booted.connect(func() -> void: _rain.visible = on > 0.0, CONNECT_ONE_SHOT)
	add_child(_rain)
	if World.house.get("view"): World.house.view.attach(&"bath", self)
	Bus.state_changed.connect(func(s: StringName) -> void: if s == &"title": _out())
	var t := Timer.new()
	t.wait_time = 0.25
	t.autostart = true
	t.timeout.connect(_look)
	add_child(t)
	set_physics_process(false)


static func _strip(across: int, down: int) -> ArrayMesh:
	var v := PackedVector3Array()
	var u := PackedVector2Array()
	var t := PackedInt32Array()
	for y in down + 1: for x in across + 1:
		v.append(Vector3(x * 0.001, y * 0.001, 0.0))
		u.append(Vector2(x / float(across), y / float(down)))
	for y in down: for x in across:
		var i := y * (across + 1) + x
		t.append_array([i, i + 1, i + across + 1, i + 1, i + across + 2, i + across + 1])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = u
	a[Mesh.ARRAY_INDEX] = t
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


## Cones for shower_rain.gdshader: [radius and radius at the end, height and height at the end, 0 lines or 1 steam].
static func cones(list: Array) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var u := PackedVector2Array()
	var u2 := PackedVector2Array()
	var t := PackedInt32Array()
	for c: Array in list:
		var first := v.size()
		for y in 2: for a in 25:
			var w := a * TAU / 24.0
			var r: float = c[y]
			v.append(Vector3(cos(w) * r, c[2 + y], sin(w) * r))
			n.append(Vector3(cos(w), 0, sin(w)))
			u.append(Vector2(a / 24.0, y))
			u2.append(Vector2(c[4], 0))
		for a in 24:
			var i := first + a
			t.append_array([i, i + 1, i + 25, i + 1, i + 26, i + 25])
	var l := []
	l.resize(Mesh.ARRAY_MAX)
	l[Mesh.ARRAY_VERTEX] = v
	l[Mesh.ARRAY_NORMAL] = n
	l[Mesh.ARRAY_TEX_UV] = u
	l[Mesh.ARRAY_TEX_UV2] = u2
	l[Mesh.ARRAY_INDEX] = t
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, l)
	return m


static func _showers() -> bool:
	var h := World.human as Human
	if h == null or h.mind == null or h.mind.scene == null: return false
	return h.mind.scene.id == &"shower" and not h.mind.scene.over and not h.fall.holds() and not h.rodeo.on and h.motion.posture == &"stand" and World.state != &"title"


## Four times a second: does Robin stand before the bath and mean it?
func _look() -> void:
	if inside: return
	var h := World.human as Human
	if not _showers() or not h.still() or Vector2(h.global_position.x - global_position.x, h.global_position.z - global_position.z).length() > 0.75:
		_still = 0.0
		return
	_still += 0.25
	if _still < 0.75: return
	_still = 0.0
	inside = true
	_before = h.global_position
	_step = 0.0
	set_physics_process(true)


func cold(seconds := 3.4) -> void:
	if not inside or _step >= 0.0: return
	_peek = seconds
	peeks += 1
	(World.human as Human).reach("r", global_position + Vector3(0.35, 1.40, IN.z + 0.17))          # a hand holds the curtain


func _physics_process(dt: float) -> void:
	var h := World.human as Human
	if inside and not _showers(): _out()
	if inside:
		if _step >= 0.0:                                 # one leg over the edge, and the other
			_step += dt / 0.75
			var u := smoothstep(0.0, 1.0, _step)
			h.global_position = _before.lerp(global_position + IN, u) + Vector3.UP * sin(u * PI) * 0.34
			h.yaw = lerp_angle(h.yaw, -PI * 0.5, 1.0 - exp(-6.0 * dt))
			h.yaw_goal = h.yaw
			if _step >= 1.0:
				_step = -1.0
				h.teleport(global_position + IN, -PI * 0.5)              # the feet come, too
				h.set_meta(&"covered", true)
		else:
			h.global_position = global_position + IN + Vector3.RIGHT * 0.10 * _bent / BEND
			h.yaw_goal = -PI * 0.5
		if _peek > 0.0 and _peek <= dt: h.let_go("r")
		_peek = maxf(_peek - dt, 0.0)
	var bend := BEND if inside and _peek > 0.0 else 0.0
	_bent = move_toward(_bent, bend, dt * (190.0 if bend > 0.0 else 70.0))
	if inside: h.motion.crouch = Vector2(deg_to_rad(_bent), 0.0)
	on = move_toward(on, 1.0 if inside and _step < 0.0 else 0.0, dt / SHUTS)
	_rain.visible = on > 0.0
	_mat.set_shader_parameter("shut", smoothstep(0.0, 1.0, on))
	_mat.set_shader_parameter("shake", _peek * 0.3)
	if inside and _step < 0.0:                           # the cloth covers the shoulders, the head is out
		var head := h.motion.head_at() - global_position
		_mat.set_shader_parameter("poke", Vector3(clampf(head.x - 0.325 + 0.02, 0.0, 0.4), head.y - 0.13, head.z))
	_wet.set_shader_parameter("on", on if inside else on * 0.4)
	_wet.set_shader_parameter("cold", 1.0 if _peek > 0.0 else 0.0)
	if not inside and on <= 0.0: set_physics_process(false)


## Back to where the feet were, at once: the next thing that Robin does begins on the floor.
func _out() -> void:
	if not inside: return
	inside = false
	_step = -1.0
	_peek = 0.0
	_bent = 0.0
	var h := World.human as Human
	if h == null: return
	h.let_go("r")
	h.remove_meta(&"covered")
	if h.motion.crouch.x > 0.0: h.motion.crouch = Vector2.ZERO
	h.global_position = _before
	h.reset_physics_interpolation()
	h.motion.restart()                                   # not teleport(): the next scene may have given its first order already
