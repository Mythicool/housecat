extends RefCounted
## The flying cartons and the physics pile share one mesh. Only after a push
## does Jolt need to solve the stack. The last four parcels are the two ears.

const Carton := preload("res://src/depot/carton.gd")
const Steel := preload("res://src/depot/steel.gd")
const COUNT := 48
const FALL := 2.1
const BEAT := 0.47
var centre: Vector3
var boxes: Node3D
var face: MeshInstance3D
var bodies: Array[RigidBody3D] = []
var places: Array[Vector3] = []
var landed := 0
var crumbled := false
var _side := 1.0


func make(depot: Node3D, at: Vector3) -> void:
	centre = at
	var stage: Node3D = depot.zone(&"stage")
	boxes = Carton.many(stage, &"large", COUNT)
	var shape := BoxShape3D.new()
	shape.size = Carton.SIZE[&"large"] - Vector3.ONE * 0.003
	var paper := PhysicsMaterial.new()
	paper.friction = 0.42
	for i in COUNT:
		var b := RigidBody3D.new()
		b.freeze = true
		b.mass = Carton.MASS[&"large"]
		b.collision_layer = 0
		b.collision_mask = 0
		b.physics_material_override = paper
		b.set_meta(&"statue", i)
		Kit.mark(b, &"paper")
		var c := CollisionShape3D.new()
		c.shape = shape
		b.add_child(c)
		stage.add_child(b)
		b.position = at
		bodies.append(b)
		if i % 8 == 7: await depot.breath()
	var k := Kit.new()
	var dark := Steel.rubber()
	var gold := Steel.screen(Color("f19627"), 1.4)
	var ivory := Steel.paint(Color("ffefc7"))
	for side: float in [-1, 1]:
		k.sphere(Vector3(0.134, 0.103, 0.020), Vector3(0.39 * side, 2.91, 0.46), dark, 20)
		k.sphere(Vector3(0.110, 0.086, 0.020), Vector3(0.39 * side, 2.91, 0.47), gold, 20)
		k.sphere(Vector3(0.027, 0.084, 0.016), Vector3(0.39 * side, 2.91, 0.48), dark, 14)
		k.sphere(0.017, Vector3(0.39 * side - 0.03, 2.946, 0.502), ivory, 10)
		for j in range(-1, 2):
			k.rod(Vector3(side * 0.22, 2.49 + 0.055 * j, 0.46), Vector3(side * 1.06, 2.46 + 0.19 * j, 0.56), 0.009, ivory)
		k.rod(Vector3(0, 2.47, 0.47), Vector3(side * 0.092, 2.39, 0.47), 0.012, dark)
	k.box(Vector3(0.112, 0.112, 0.021), Kit.put(0, 2.56, 0.47, 0, 0, 45), Steel.paint(Color("bd5749")))
	face = k.build(stage, "Recognised", Transform3D(Basis.IDENTITY, centre))
	clear()


func clear() -> void:
	face.visible = false
	boxes.visible = false
	landed = 0
	crumbled = false
	for i in COUNT:
		bodies[i].freeze = true
		bodies[i].collision_layer = 0
		bodies[i].collision_mask = 0


func begin(reverse: bool) -> void:
	clear()
	_side = -1.0 if reverse else 1.0
	places.clear()
	# Four courses of haunches, a narrow neck and a broad head.
	for row in 7:
		var width := 2 if row == 4 else 3
		for depth in 2:
			for col in width:
				places.append(centre + Vector3((col - (width - 1) * 0.5) * 0.6, row * 0.45, (depth - 0.5) * 0.45))
	for j in 4: places.append(centre + Vector3(_side * (1.20 + j * 0.6), 0, 0.18))
	for x: float in [-0.6, 0.6]:
		for z: float in [-0.225, 0.225]: places.append(centre + Vector3(x, 3.15, z))
	for i in COUNT:
		var shade := Color("5c5149") if i < 24 and i % 6 == 4 else Color.WHITE
		boxes.set_one(i, Transform3D.IDENTITY, {"seed": 70 + i, "tint": shade, "label": &"none" if i >= 28 else &"white"})
		boxes.hide_one(i)
	boxes.visible = true


func stack(seconds: float) -> void:
	for i in range(landed, COUNT):
		var t := (seconds - i * BEAT) / FALL
		if t < 0: break
		var end := places[i]
		if t >= 1.0:
			boxes.move_one(i, Transform3D(Basis.IDENTITY, end))
			var b := bodies[i]
			b.transform = Transform3D(Basis.IDENTITY, end + Vector3.UP * 0.225)
			b.collision_layer = World.L_FURNITURE
			b.reset_physics_interpolation()
			landed += 1
			if i % 3 == 0: Sfx.play(&"thud_paper", end, -7, 0.88 + 0.04 * (i % 7))
			continue
		var start := centre + Vector3(4.5 if i % 2 else -4.5, 1.1 + i % 3, 5.2 - (i % 7))
		var p := start.lerp(end, t) + Vector3.UP * (16.0 * t * (1.0 - t))
		var turn := Basis(Vector3.UP, (1.0 - t) * (i % 5 - 2)) * Basis(Vector3.BACK, sin(t * TAU) * 0.35)
		boxes.move_one(i, Transform3D(turn, p))
	face.visible = landed == COUNT
	if seconds >= 24.3 and seconds <= 26.0:
		var curl := sin(PI * clampf((seconds - 24.3) / 1.5, 0.0, 1.0))
		for j in 4:
			var p := places[40 + j] + Vector3.UP * (0.04 * j * j * curl)
			boxes.move_one(40 + j, Transform3D(Basis(Vector3.BACK, _side * 0.1 * j * curl), p))


func push(from: Vector3) -> void:
	if landed != COUNT or crumbled: return
	crumbled = true
	face.visible = false
	var away := centre - from
	away.y = 0
	away = away.normalized() if away.length_squared() > 0.001 else Vector3.FORWARD
	for i in COUNT:
		var b := bodies[i]
		b.collision_layer = World.L_PROPS
		b.collision_mask = World.SOLID | World.L_PROPS
		b.freeze = false
		b.sleeping = false
		# Sweep the feet out together. Giving just one carton a nudge wedges
		# it under seven courses of cardboard before the face has time to tip.
		var spread := Vector3((i % 3 - 1) * 0.31, 0.18, 0.0)
		b.linear_velocity = away * (3.8 if i < 6 else -0.32 * b.position.y) + spread
		b.angular_velocity = Vector3(0.19 * b.position.y, 0.08 * (i % 5), 0.18 * (i % 3 - 1))


func scatter() -> void:
	for i in COUNT:
		var b := bodies[i]
		if not b.sleeping: boxes.move_one(i, b.transform.translated_local(Vector3.DOWN * 0.225))
