extends Node3D
## Station 04 uses a carton as a very long finger. The real impact runs
## the ordinary printer, so a cat in front of the slot can steal the job.
const Steel := preload("res://src/depot/steel.gd")
const FLIGHT := 1.60
const DOCK := 1.35
const RED := Color("ec3724")
var aiming := false
var carton: Prop
var impacts := 0
var _depot: Node3D
var _hand: Node3D
var _printer: Node3D
var _fleet: Node
var _runner: Node3D
var _from: Vector3
var _time := 0.0
var _thrown := false
var _deferred := false
var _hit := false


func setup(depot: Node3D, hand: Node3D) -> void:
	_depot = depot
	_hand = hand
	name = "ExpressLane"
	process_physics_priority = -6  # Read the same contact as labels, before Props consumes it.
	hide()
	set_physics_process(false)
	var labels: Node = depot.part(&"labels")
	_fleet = depot.part(&"movers")
	if not labels or not _fleet or not _fleet.has_method(&"call_to"): return
	for p: Node3D in labels.printers:
		if p.kind == &"heavy": _printer = p
	if not _printer: return
	global_transform = _printer.global_transform
	var k := Kit.new()
	var ink := Steel.screen(RED, 2.7)
	# Dashed loading bay and three arrows from the slot to the waiting mover.
	for side: float in [-1.0, 1.0]:
		for z: float in [0.89, 1.21, 1.53, 1.85]:
			k.box(Vector3(.039, .005, .218), Vector3(.53 * side, .008, z), ink)
		for z: float in [.31, .51, .71]:
			Steel.rail(k, Vector3(.14 * side, .016, z), Vector3(0, .016, z + .11), ink, .026)
	k.build(self, "LandingLights", Kit.HERE, false)
	Steel.sign(get_parent(), "EXPRESS TO HEAVY", Kit.put(-1.54, .94, 2.786), Vector2(1.05, .10), Color.WHITE, RED)
	depot.tags.put_on.connect(_ticket)


func _ticket(who: Node3D, kind: StringName, by_cat: bool) -> void:
	if who != _hand or kind != &"express" or not by_cat or visible: return
	if not _depot.inside or _depot.is_travelling: return
	var called: Array = _fleet.call_to(to_global(Vector3.BACK * DOCK), 1)
	_runner = called[0] if not called.is_empty() else null
	aiming = true
	show()
	set_physics_process(true)
	_depot.voice("EXPRESS TO HEAVY")
	Sfx.play(&"robot_chime", global_position, -3, 1.23)


func focus() -> Vector3:
	return carton.center() if is_instance_valid(carton) else global_position


func winding_up() -> bool:
	if not aiming: return false
	# Give the cat time to turn round and race the ticket to the black slot.
	if _time < 1.5: return true
	return _time < 3.5 and is_instance_valid(_runner) and _runner.global_position.distance_to(to_global(Vector3.BACK * DOCK)) > 2.9


func launch(p: Prop) -> bool:
	if not aiming: return false
	aiming = false
	carton = p
	# The red dispatch tape stays readable against the dark roof, even
	# while STOP dims the bay. Fit the actual parcel accepted by the jaws.
	if not p.has_node(^"ExpressTape"):
		var size: Vector3 = p.look.box.size
		var k := Kit.new()
		k.box(Vector3(.085, size.y + .006, size.z + .006), Vector3.UP * size.y * .5, Steel.screen(RED, 2.8))
		k.box(Vector3(size.x + .006, size.y + .008, .046), Vector3.UP * size.y * .5, Steel.screen(RED, 2.8))
		k.build(p, "ExpressTape")
	_from = p.global_position
	_time = 0.0
	_depot.tags.off(_hand, &"done", &"express")
	Sfx.play(&"depot_pusher", _from, -3, 1.2)
	return true


func _physics_process(dt: float) -> void:
	if not _depot.inside or _depot.is_travelling or World.state != &"playing": return
	var stopped: bool = _depot.pulse.is_stopped()
	if _thrown and not _hit:
		for hit: Array in Props.hits:
			if hit[0] == carton and hit[1] == _printer.body and hit[2] > 1.0:
				_hit = true
				impacts += 1
				_deferred = stopped
				break
	if stopped: return
	_time += dt
	if aiming:
		if not _depot.tags.has(_hand, &"express"): reset()
		return
	if _thrown:
		if _deferred:
			_printer.fire()
			_deferred = false
		if _time > FLIGHT + 1.0: reset()
		return
	if not is_instance_valid(carton) or carton.claimed_by != &"depot_grip":
		reset()
		return
	# A timed parabola can stop with the hall. Return the last metre to
	# physics so a stack, paw or other parcel can really spoil the shot.
	var u := _time / FLIGHT
	var to := global_position + Vector3.UP * .30
	var arc := Vector3.UP * (4.9 * FLIGHT * FLIGHT)
	var pos := _from.lerp(to, u) + arc * u * (1.0 - u)
	carton.global_transform = Transform3D(Basis(Vector3.UP, TAU * u), pos)
	if _time >= FLIGHT - .15:
		_thrown = true
		carton.unclaim(&"depot_grip")
		carton.linear_velocity = (to - _from + arc * (1.0 - 2.0 * u)) / FLIGHT
		carton.angular_velocity = Vector3.UP * (TAU / FLIGHT)


func reset() -> void:
	if is_instance_valid(carton) and not _thrown and carton.claimed_by == &"depot_grip":
		carton.global_transform = Transform3D(Basis.IDENTITY, _from)
		carton.unclaim(&"depot_grip")
		carton.linear_velocity = Vector3.ZERO
		carton.angular_velocity = Vector3.ZERO
	carton = null
	_runner = null
	_time = 0.0
	aiming = false
	_thrown = false
	_hit = false
	_deferred = false
	hide()
	set_physics_process(false)
