extends MultiMeshInstance3D
## A single batch on the ground, with a few loose curls that come away on
## a sweater. The pattern is repeatable, even when the box is opened again.
const COUNT := 146
const RADIUS := 0.80
var _poses: Array[Transform3D] = []
var _age := 1.0
var _snag: BoneAttachment3D
var _left := -4.0
var _rustle := 0.0


static func curls() -> ArrayMesh:
	var k := Kit.new()
	k.tube([Vector3(-0.029,0,0.01),Vector3(-0.014,0,-0.011),Vector3(0.014,0,0.011),Vector3(0.029,0,-0.01)], 0.012, Kit.HERE, Mats.of("plastic", Color("fff7e3")), false, 1, 6)
	return k.mesh()


func setup(p: Prop, freshly_opened: bool) -> void:
	name = "Spill"
	top_level = true
	p.add_child(self)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = curls()
	multimesh.instance_count = COUNT
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	scatter(freshly_opened)


func scatter(burst := true) -> void:
	global_position = (get_parent() as Prop).global_position
	reset_physics_interpolation()
	_poses.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1426
	var space := get_world_3d().direct_space_state
	for i in COUNT:
		var a := rng.randf() * TAU
		var q := Vector3(sin(a), 0, cos(a)) * (RADIUS * sqrt(rng.randf()))
		var pos := global_position + q
		var ray := PhysicsRayQueryParameters3D.create(pos + Vector3.UP * 0.10, pos + Vector3.DOWN * 6.0, World.SOLID)
		var hit := space.intersect_ray(ray)
		if hit.is_empty():
			q = Vector3.ZERO
		else: q.y = hit.position.y - global_position.y
		q.y += 0.015
		var rot := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.21,0.21))
		_poses.append(Transform3D(rot, q))
	_age = 0.0 if burst else 1.0
	_place()


func _place() -> void:
	for i in COUNT:
		var t := _poses[i]
		var f := minf(1.0, _age * (1.1 + (i % 11) * 0.045))
		t.origin = (Vector3.UP * 0.07).lerp(t.origin, f) + Vector3.UP * (f * (1.0 - f) * (0.9 + (i % 6) * 0.12))
		multimesh.set_instance_transform(i, t)


func _physics_process(dt: float) -> void:
	if World.state != &"playing" or not is_visible_in_tree(): return
	if _age < 1.0:
		_age += dt
		_place()
	_rustle -= dt
	_left -= dt
	var cat := World.cat as Cat
	if _rustle <= 0.0 and absf(cat.speed) > 0.25 and cat.global_position.distance_squared_to(global_position) < RADIUS * RADIUS:
		Sfx.play(&"crinkle_paper", cat.global_position, -14.0, randf_range(1.1,1.4))
		_rustle = 0.37
	var h := World.human as Human
	if _left <= 0.0 and is_instance_valid(_snag): _snag.queue_free()
	if not h or not h.visible or not h.body or not h.body.skel or _left > -3.0: return
	if h.global_position.distance_squared_to(global_position) > RADIUS * RADIUS: return
	_snag = BoneAttachment3D.new()
	h.body.skel.add_child(_snag)
	_snag.bone_name = "spine2"
	var k := Kit.new()
	for i in 5:
		k.add(multimesh.mesh, Kit.put(0.125 * sin(i * 2.7), 0.053 * (i - 2), -0.122, 0, 0, i * 61))
	k.build(_snag, "Static", Kit.HERE, false)
	_left = 22.0
	Sfx.play(&"crinkle_bag", h.global_position, -8.0, 1.2)


func _exit_tree() -> void:
	if is_instance_valid(_snag): _snag.queue_free()
