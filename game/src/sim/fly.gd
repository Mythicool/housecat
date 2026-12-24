class_name Fly
extends Node3D
## A fly in the house. It circles in the room of the cat, sits down now and then, and can be caught with a pounce, a jump or a swat.

var _to := Vector3.ZERO
var _v := Vector3.ZERO
var _rest := 0.0
var _hum := 0
var _t := 0.0


func _ready() -> void:
	name = "Fly"
	var m := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.0045
	s.height = 0.013
	s.radial_segments = 8
	s.rings = 4
	m.mesh = s
	m.rotation.x = PI * 0.5
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.03, 0.03, 0.035)
	dark.roughness = 0.35
	m.material_override = dark
	add_child(m)
	for side: float in [-1.0, 1.0]:
		var w := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.006, 0.013)
		w.mesh = q
		var glass := StandardMaterial3D.new()
		glass.albedo_color = Color(0.7, 0.72, 0.75, 0.35)
		glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glass.cull_mode = BaseMaterial3D.CULL_DISABLED
		w.material_override = glass
		w.position = Vector3(side * 0.005, 0.004, 0.004)
		w.rotation = Vector3(-PI * 0.5, side * 0.5, 0)
		add_child(w)
	global_position = World.cat.global_position + Vector3(0.6, 1.0, 0.4)
	_hum = Sfx.loop(&"fly", self, -6.0)
	_choose()


func _exit_tree() -> void:
	if _hum: Sfx.stop(_hum)


func _choose() -> void:
	var c := World.cat.global_position
	var r: Rect2 = Plan.ROOMS.get(Plan.room_at(c), Plan.ROOMS[&"living"])
	_to = Vector3(clampf(c.x + randf_range(-1.3, 1.3), r.position.x + 0.3, r.end.x - 0.3), clampf(c.y + randf_range(0.25, 0.95), 0.2, 2.2), clampf(c.z + randf_range(-1.3, 1.3), r.position.y + 0.3, r.end.y - 0.3))


func _physics_process(dt: float) -> void:
	var cat := World.cat as Cat
	if cat == null: return
	_t += dt
	_rest -= dt
	if _rest <= 0.0:
		_v = _v.lerp((_to - global_position).normalized() * 1.1 + Vector3(sin(_t * 9.0), cos(_t * 11.0), sin(_t * 7.3)) * 0.6, 1.0 - exp(-dt * 5.0))
		var step := global_position + _v * dt
		var hit := cat.ray(global_position, step + _v.normalized() * 0.02)
		if hit.is_empty(): global_position = step
		else:
			global_position = (hit.position as Vector3) + (hit.normal as Vector3) * 0.006
			_rest = randf_range(1.0, 4.0)
			_v = (hit.normal as Vector3) * 0.5
			_choose()
		if global_position.distance_to(_to) < 0.15: _choose()
		if _v.length() > 0.1: look_at(global_position + _v, Vector3.UP if absf(_v.normalized().y) < 0.95 else Vector3.RIGHT)
	var reach := cat.global_transform * Vector3(0, 0.16, -0.24)
	if reach.distance_to(global_position) < (0.24 if cat.pose in [&"pounce", &"jump", &"swat"] else 0.0):
		Bus.cat_did.emit(&"pounce_hit", self)
		Bus.cute.emit(&"fly", global_position, 0.3)
		Bus.thought.emit(["You ate it. It tasted of victory and window.", "Got it. Nobody saw. Do it again.", "It is quiet now. You miss it already."][randi() % 3], 5.0)
		queue_free()
	elif reach.distance_to(global_position) < 0.6: _rest = minf(_rest, 0.0)
