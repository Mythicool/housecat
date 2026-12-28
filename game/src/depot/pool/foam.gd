extends Node3D
## Fixed batches for the foam sea, a spray of tumbling curls and a coat.

const Steel := preload("res://src/depot/steel.gd")
const COLORS := [Color("fff8e7"), Color("fffdf3"), Color("eeeada"), Color("c3e6c0"), Color("ffcec9")]

var hair: MultiMesh
var spray: MultiMesh
var rng := RandomNumberGenerator.new()
var _fur: Array[Transform3D] = []
var _vel: Array[Vector3] = []
var _time := 0.0
var _max_time := 0.0
var _start := Vector3.ZERO


func build(depot: Node3D, centre: Vector3) -> void:
	rng.seed = 557731
	var board := Steel.own("peanut")
	var sea := board.duplicate() as ShaderMaterial
	sea.set_shader_parameter("floating", true)
	var k := Kit.new()
	k.tube([Vector3(-0.057, 0, 0.018), Vector3(-0.031, 0, -0.024), Vector3(0.031, 0, 0.024), Vector3(0.057, 0, -0.018)], 0.027, Kit.HERE, sea, false, 1, 6)
	var curl := k.mesh()
	var surface := _batch(curl, 3200, true)
	for i in 3200:
		var a := rng.randf() * TAU
		var radius := 2.79 * sqrt(rng.randf())
		var p := centre + Vector3(sin(a) * radius, rng.randf_range(1.13, 1.215), cos(a) * radius)
		surface.set_instance_transform(i, Transform3D(_roll(), p))
		if i % 160 == 0: await depot.breath()
	curl = curl.duplicate() as ArrayMesh
	curl.surface_set_material(0, board)
	var scattered := _batch(curl, 94, true)
	for i in 94:
		var a := rng.randf() * TAU
		var r := rng.randf_range(3.14, 4.29)
		scattered.set_instance_transform(i, Transform3D(_roll(), centre + Vector3(sin(a) * r, 0.048, cos(a) * r)))
	hair = _batch(curl, 30)
	for i in 30:
		var a := rng.randf_range(-1.5, 1.5)
		var p := Vector3(0.09 * sin(a), 0.18 + 0.085 * cos(a), rng.randf_range(-0.15, 0.16))
		if i % 4 == 0: p = Vector3(0.06 * sin(a), 0.301, -0.19)
		_fur.append(Transform3D(_roll().scaled(Vector3.ONE * 0.55), p))
	spray = _batch(curl, 68)
	clear()


func _batch(mesh: Mesh, n: int, fixed := false) -> MultiMesh:
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = true
	m.mesh = mesh
	m.instance_count = n
	for i in n: m.set_instance_color(i, COLORS[rng.randi_range(0, COLORS.size() - 1)])
	var node := MultiMeshInstance3D.new()
	if fixed: node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	node.multimesh = m
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return m


func _roll() -> Basis:
	return Basis.from_euler(Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() - 0.5))


func burst(at: Vector3, strength: float, seconds := 1.1) -> void:
	_start = at
	_time = 0.0
	_max_time = seconds
	_vel.clear()
	for i in spray.instance_count:
		var a := rng.randf() * TAU
		_vel.append(Vector3(sin(a) * 1.85, rng.randf_range(1.7, 4.8), cos(a) * 1.85) * strength)
	spray.visible_instance_count = spray.instance_count


func tick(dt: float, cat: Cat, count: int) -> void:
	hair.visible_instance_count = count
	for i in count: hair.set_instance_transform(i, cat.global_transform * _fur[i])
	if _time >= _max_time: return
	_time += dt
	for i in _vel.size():
		var p := _start + _vel[i] * _time + Vector3.DOWN * 4.9 * _time * _time
		p.y = maxf(p.y, 0.045)
		spray.set_instance_transform(i, Transform3D(Basis(Vector3.RIGHT, _time * 7 + i), p))
	if _time >= _max_time: spray.visible_instance_count = 0


func clear() -> void:
	hair.visible_instance_count = 0
	spray.visible_instance_count = 0
	_max_time = 0.0
