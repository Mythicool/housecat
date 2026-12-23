class_name RunningTap
extends Node3D
## A tap that the cat can open: a paw on it, or the key "use". Then one can drink from the stream.
## When something lies on the drain (a sponge, a sock), the basin fills up and runs over. Nobody turns it off but the cat or Robin.
##   RunningTap.all   open(by)   shut()   is_on   level (0 empty .. 1 runs over)
## Origin: the mouth of the spout. Bus.mischief: tap_on 5, flood 40.

const FILL := 26.0               ## seconds until a blocked basin is full

static var all: Array[RunningTap] = []

var title := "tap"
var is_on := false
var level := 0.0
var bottom := 0.2                ## metres from the spout down to the basin
var rim := 0.2                   ## metres from the bottom to the edge over which it runs
var drain := Vector2.ZERO        ## from the stream to the drain, in the space of the basin
var half := Vector2(0.3, 0.2)    ## half of the water when the basin is full
var is_bed := false              ## the cat likes to sleep in this basin, then a closed tap is only offered from close by, to a cat that looks up at it
var spill_at := Vector3.ZERO     ## in the world: where the water comes down when it runs over

var _flow := 0.0
var _stream := MeshInstance3D.new()
var _stream_mat := ShaderMaterial.new()
var _water := MeshInstance3D.new()
var _water_mat := ShaderMaterial.new()
var _splash: MultiMeshInstance3D
var _splash_mat := ShaderMaterial.new()
var _hum := -1
var _next := 0.0
var _floods := 0
var _ask := 0
var _blocked := false


## at: mouth of the spout, y up. drain_y: height of the bottom in the world.
static func place(parent: Node3D, at: Transform3D, drain_y: float, o: Dictionary) -> RunningTap:
	var t := RunningTap.new()
	for k: String in o: t.set(k, o[k])
	t.name = "RunningTap"
	parent.add_child(t)
	t.global_transform = at
	t.bottom = at.origin.y - drain_y
	t._build()
	all.append(t)
	return t


func _exit_tree() -> void:
	all.erase(self)


func _build() -> void:
	_stream_mat.shader = load("res://shaders/props/set_stream.gdshader")
	var c := CylinderMesh.new()
	c.top_radius = 0.0058
	c.bottom_radius = 0.0058
	c.height = bottom
	c.radial_segments = 14
	c.rings = 40
	c.cap_top = false
	c.cap_bottom = false
	_stream.mesh = c
	_stream.material_override = _stream_mat
	_stream.position.y = -bottom * 0.5
	_stream_mat.set_shader_parameter("long", bottom)
	_water_mat.shader = load("res://shaders/props/set_basin.gdshader")
	_water.mesh = _uv_plane()
	_water.material_override = _water_mat
	_water.position = Vector3(drain.x, -bottom + 0.0035, drain.y)
	_water_mat.set_shader_parameter("size", half)
	_water_mat.set_shader_parameter("hit", -drain)
	_splash_mat.shader = load("res://shaders/props/set_splash.gdshader")
	var s := SphereMesh.new()
	s.radius = 0.0011
	s.height = 0.0022
	s.radial_segments = 6
	s.rings = 3
	var places := []
	for i in 34: places.append(Transform3D.IDENTITY)
	_splash = FirMake.many(self, "Splash", s, places, PackedColorArray(), _splash_mat)
	_splash.position.y = -bottom + 0.004
	_splash.custom_aabb = AABB(Vector3(-0.15, 0, -0.15), Vector3(0.3, 0.15, 0.3))
	_splash_mat.set_shader_parameter("strong", clampf(sqrt(bottom / 0.2), 0.8, 1.6))
	for m: GeometryInstance3D in [_stream, _water, _splash]:
		if m.get_parent() == null: add_child(m)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visible = false
		m.visibility_range_end = 9.0
	var v := Valve.new()
	v.tap = self
	v.collision_layer = World.L_INTERACT
	v.collision_mask = 0
	v.set_meta("surf", &"metal")
	var b := BoxShape3D.new()
	b.size = Vector3(0.24, bottom + 0.16, 0.10)
	var bc := CollisionShape3D.new()
	bc.shape = b
	v.add_child(bc)
	v.position = Vector3(0, -bottom * 0.5 + 0.08, -0.13)
	add_child(v)
	var d := Drink.new()
	d.tap = self
	d.put_on(self, Vector3(0, -bottom * 0.55, 0), 0.10)


func _uv_plane() -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-half.x, 0, -half.y), Vector3(half.x, 0, -half.y), Vector3(half.x, 0, half.y), Vector3(-half.x, 0, half.y)])
	a[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP])
	a[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)])
	a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


func open(by: StringName = &"cat") -> void:
	if is_on: return
	is_on = true
	_floods = 0
	Sfx.play(&"squeak", global_position, -8.0)
	_hum = Sfx.loop(&"tap", self)
	World.noise(global_position, 0.3, &"tap", self)
	if by == &"cat": Bus.mischief.emit(&"tap_on", self, 5, global_position)


func shut() -> void:
	if not is_on: return
	is_on = false
	Sfx.play(&"squeak", global_position, -8.0)
	Sfx.stop(_hum, 0.35)
	_hum = -1


func toggle() -> void:
	if is_on: shut()
	else: open()


## Something lies on the drain.
func is_blocked() -> bool:
	var at := global_transform * Vector3(drain.x, -bottom, drain.y)
	for p in Props.near(at, 0.10):
		if not p.carried and p.surf in [&"fabric", &"paper"] or p.kind in [&"plate", &"bowl"]: return true
	return false


func _physics_process(dt: float) -> void:
	if not is_on and _flow <= 0.0 and level <= 0.0: return
	_flow = move_toward(_flow, 1.0 if is_on else 0.0, dt * (5.0 if is_on else 3.0))
	_ask += 1
	if _ask % 30 == 1: _blocked = is_blocked()
	level = clampf(level + dt * (_flow / FILL if _blocked else (0.0 if level <= 0.0 else -0.09 + _flow * 0.03)), 0.0, 1.0)
	var y := -bottom + 0.0035 + level * rim
	_stream.visible = _flow > 0.02
	_splash.visible = _flow > 0.3
	_water.visible = _flow > 0.02 or level > 0.0
	_water.position.y = y
	_splash.position.y = y
	_stream_mat.set_shader_parameter("open", _flow)
	_water_mat.set_shader_parameter("run", _flow)
	_water_mat.set_shader_parameter("deep", level)
	if level < 1.0 or not is_on: return
	_next -= dt
	if _next > 0.0 or _floods >= 9: return
	_next = 3.0
	_floods += 1
	Spills.pour(&"water", spill_at + Vector3(randf_range(-0.12, 0.12), 0, 0), 0.10 + 0.03 * _floods, Vector3.ZERO, false, self)
	if _floods == 1:
		Bus.mischief.emit(&"flood", self, 40, spill_at)
		World.noise(spill_at, 0.5, &"flood", self)


class Valve extends StaticBody3D:
	var tap: RunningTap

	func shove(_at: Vector3, _impulse: Vector3) -> void:
		tap.toggle()


## Closed: it opens it. Open: it drinks from the stream.
class Drink extends Interact:
	var tap: RunningTap
	var _done := false

	func _init() -> void:
		super()
		rank = 1.25

	func can(cat: Cat) -> bool:
		verb = &"drink" if tap.is_on else &"swat"
		prompt = "Drink from the tap" if tap.is_on else "Turn on the tap"
		var p := tap.global_transform * Vector3(0, -tap.bottom, 0)
		if tap.is_bed and not tap.is_on:
			if Vector2(p.x - cat.global_position.x, p.z - cat.global_position.z).length() > 0.33: return false
			var eye := cat.view_from()
			var aim := cat.view_dir()
			if aim.dot((tap.global_position - eye).normalized()) < aim.dot((p - eye).normalized()): return false
		# the nearest place from which the nose reaches the stream, in the basin or beside it, wherever the cat stands now
		var here := cat.global_position
		var least := 0.55
		for far: float in [0.235, 0.29, 0.34]:
			for i in 16:
				var yaw := TAU * i / 16.0
				var at := Vector3(p.x + sin(yaw) * far, here.y, p.z + cos(yaw) * far)
				var way := Vector2(at.x - here.x, at.z - here.z).length() + (far - 0.235)
				if way >= least: continue
				var h := cat.ray(at + Vector3.UP * 0.12, at + Vector3.DOWN * 0.09)
				if h.is_empty() or (h.normal as Vector3).y < 0.85 or not cat.finder._room_at((h.position as Vector3) + Vector3.UP * 0.005): continue
				least = way
				spot = Transform3D(Basis(Vector3.UP, yaw), h.position)
				mouth = Vector3(p.x, minf(spot.origin.y + 0.155, tap.global_position.y - 0.03), p.z)
		return least < 0.55

	func begin(cat: Cat) -> void:
		super(cat)
		_done = false

	func tick(cat: Cat, dt: float) -> bool:
		time += dt
		if verb == &"swat":
			if time > 0.28 and not _done:
				_done = true
				tap.open()
			return time < 0.6
		if not tap.is_on: return false
		give(&"water", dt * 0.12)
		if not _done and time > 1.5:
			_done = true
			Bus.cat_did.emit(&"tap_drink", tap)
			Bus.cute.emit(&"tap_drink", cat.global_position, 0.4)
		return time < 8.0
