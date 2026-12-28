extends RefCounted
## The jaws follow actual parcels only as long as they are claimed. Delivered
## parcels belong to the sender. Only our own spent cartons may be recycled.
const Carton := preload("res://src/depot/carton.gd")
const Steel := preload("res://src/depot/steel.gd")
const Express := preload("res://src/depot/arm/express.gd")
const START := Vector3(-1.94, 1.003, 1.86)
const END := Vector3(-0.87, 1.053, 2.05)
const JOB := &"depot_grip"
var cradle: Node3D
var bow: Node3D
var tape: Node3D
var stock: Node3D
var held: Prop
var pending: Prop
var relay: Express
var sent := 0
var waiting := 0
var _queue_time := 0.0
var _made: Array[Prop] = []
var _parent: Node3D

func build(parent: Node3D, depot: Node3D, hand: Node3D) -> void:
	_parent = parent
	relay = Express.new()
	parent.add_child(relay)
	relay.setup(depot, hand)
	cradle = Carton.open(parent, Transform3D(Basis.IDENTITY, START), Vector3(0.46, 0.30, 0.36), {"tape": false, "seed": 4})
	cradle.body.collision_layer = 0
	cradle.visible = false
	stock = Carton.many(parent, &"small", 12)
	var k := Kit.new()
	k.box(Vector3(0.466, 0.004, 0.061), Vector3(0, 0.302, 0), Steel.paint(Color("c9a27c")))
	tape = k.build(cradle, "Seal")
	k = Kit.new()
	var red := Steel.paint(Color("b92e2d"))
	for side: float in [-1.0, 1.0]:
		k.tube([Vector3.ZERO, Vector3(0.056 * side, 0.061, 0), Vector3(0.089 * side, 0.039, 0), Vector3(0.052 * side, 0.009, 0), Vector3.ZERO], 0.012, Kit.HERE, red)
		k.box(Vector3(0.023,0.006,0.075), Kit.put(0.023 * side,0.004,0.036,-26 * side), red)
	bow = k.build(parent, "Bow")
	bow.visible = false


func accept(p: Prop) -> bool:
	if is_instance_valid(pending) or not is_instance_valid(p) or p.carried or not p.claim(JOB): return false
	pending = p
	p.freeze = true
	p.collision_layer = 0
	p.collision_mask = 0
	p.global_transform = Transform3D(Basis.IDENTITY, _parent.to_global(START))
	p.reset_physics_interpolation()
	cradle.visible = false
	return true


func pack(t: float, hand: Node3D, express: bool, distracted: bool) -> Vector3:
	var pickup := START + Vector3.UP * 0.30
	var parcel := held if is_instance_valid(held) else pending
	if is_instance_valid(parcel): pickup.y = START.y + parcel.look.box.size.y
	if t < 1.62 and not is_instance_valid(parcel):
		cradle.visible = true
		cradle.flaps(1.0 - smoothstep(0.33, 1.04, t))
		tape.visible = t > 1.04
		tape.scale.x = lerpf(0.02, 1.0, smoothstep(1.04,1.5,t))
	if t < 0.50: return pickup + Vector3.UP * 0.48
	if t < 1.51: return pickup + Vector3.RIGHT * lerpf(-0.15,0.15,smoothstep(0.85,1.47,t))
	if t < 1.77: return pickup
	if not is_instance_valid(held) and t < 2.3:
		if is_instance_valid(pending):
			held = pending
			pending = null
		else:
			var p := _make(START, &"middle")
			if p and accept(p):
				held = p
				pending = null
		cradle.visible = false
	if t < 3.26:
		var a := smoothstep(1.91, 2.96, t)
		var to := END + Vector3.UP * (pickup.y - START.y)
		if express and relay.aiming:
			# Wind up over the rollers, then cast towards the black printer.
			to += Vector3(-0.74, 0.32, 0.52) * smoothstep(0.57, 1.0, a)
		elif distracted: to.z += 0.92
		return pickup.lerp(to, a) + Vector3.UP * (0.41 * sin(PI * a))
	if is_instance_valid(held):
		if express and relay.launch(held): held = null
		else: drop(Vector3(5.6, 3.15, 0.32) if express else Vector3(1.84, 0.42, 0.0))
		sent += 1
		Sfx.play(&"depot_stamp", hand.global_position)
	return END + Vector3.UP * 0.62


func follow(hand: Node3D) -> void:
	if is_instance_valid(held):
		held.global_transform = Transform3D(Basis.IDENTITY, hand.global_position - Vector3.UP * held.look.box.size.y)


func drop(velocity := Vector3.ZERO) -> void:
	if is_instance_valid(held):
		held.unclaim(JOB)
		held.linear_velocity = velocity
		held.angular_velocity = Vector3(0.0,0.21,-0.34)
		held.sleeping = false
	held = null
	cradle.visible = false


func backlog(dt: float) -> void:
	_queue_time += dt
	if _queue_time < 1.3: return
	_queue_time = 0
	if waiting < 12:
		var at := Vector3(-3.03 + (waiting % 2) * 0.32, 1.401 + floorf(waiting * 0.5) * 0.20, 1.76)
		stock.set_one(waiting, Transform3D(Basis.IDENTITY, at), {"seed": waiting})
		waiting += 1
	else:
		clear_stack()
		for i in 6:
			var p := _make(Vector3(-3.06, 1.51 + i * 0.218, 1.79), &"small")
			if p:
				p.sleeping = false
				p.linear_velocity = Vector3(-0.74, 0.0, 0.48 * (i - 2))


func clear_stack() -> void:
	for i in waiting: stock.hide_one(i)
	waiting = 0
	_queue_time = 0.0


func _make(point: Vector3, size: StringName) -> Prop:
	for i in range(_made.size() - 1, -1, -1):
		if not is_instance_valid(_made[i]) or not _made[i].has_meta(&"depot"): _made.remove_at(i)
	if _made.size() >= 8:
		for old in _made:
			if old.carried or old.global_position.distance_to(World.cat.global_position) < 1.25: continue
			if not old.sleeping and old.linear_velocity.length() > 0.3: continue
			_made.erase(old)
			old.queue_free()
			break
	if _made.size() >= 8: return null
	var p := Carton.loose(Transform3D(Basis.IDENTITY, _parent.to_global(point)), size, {"seed": 4})
	_made.append(p)
	return p


func reset() -> void:
	relay.reset()
	drop()
	if is_instance_valid(pending): pending.unclaim(JOB)
	pending = null
	clear_stack()
	bow.visible = false
