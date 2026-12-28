class_name LawThings
extends Node3D
## What Robin needs when the furniture belongs to somebody else: the old laptop for the floor, and a plate with a fork for a dinner on two feet.
## The laptop is carried below the left arm, lies on the crossed legs, and stays on the floor until it is needed again.

enum { AWAY, ARM, LAP, FLOOR }
const SHUT := deg_to_rad(88.0)   ## the lid, when somebody carries it
const OPEN := deg_to_rad(-18.0)
const ON_HAND := 0.010           ## the skin of the palm lies so much lower than the middle of a closed hand

var human: Human
var state := AWAY
var plate: Node3D
var fork: Node3D
var _laptop: Node3D
var _lid: Node3D
var _solids: Array[StaticBody3D] = []
var _to := Transform3D.IDENTITY
var _fade := 1.0                 ## 0 .. 1 of the way from the last place to the present one
var _from := Transform3D.IDENTITY
var _food := 0
var _bits: Array[MeshInstance3D] = []
var _hold := {}                  ## side -> a point before the chest that goes along with Robin


func _init(of: Human) -> void:
	human = of
	name = "LawThings"
	top_level = true
	process_priority = -3                        # after the motion, as everything in a hand
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF             # the hand is smooth already, twice would lag behind


func _ready() -> void: set_process(false)


func _exit_tree() -> void:
	for n: Variant in _hold.values(): if is_instance_valid(n): (n as Node).queue_free()


## Where a hand carries something, for Human.reach(): a point in the world would stay behind when Robin walks.
func before(side: String) -> Node3D:
	if not is_instance_valid(_hold.get(side)):
		var n := Node3D.new()
		n.name = "Hold_" + side
		n.position = Vector3(-0.15, 1.10, -0.32) if side == "l" else Vector3(0.20, 1.04, -0.34)
		human.add_child(n)
		_hold[side] = n
	return _hold[side]


# =====================================================================  the laptop

func laptop(to: int) -> void:
	if to == state: return
	if _laptop == null: _make_laptop()
	_from = _laptop.global_transform if state != AWAY and to != ARM else _place(to)
	_fade = 0.0
	if to == FLOOR:                              # there it stays, whatever Robin does then
		var l := FloorSeat.lap(human) if state == LAP else human.global_transform * Vector3(-0.30, 0.0, -0.22)
		_to = Transform3D(Basis(Vector3.UP, human.yaw + 0.35), Vector3(l.x, human.global_position.y + 0.004, l.z))
	state = to
	_laptop.visible = to != AWAY
	# The floor laptop is solid to the cat without blocking Robin's map.
	for body in _solids: if is_instance_valid(body): body.collision_layer = World.L_PROPS if to == FLOOR else 0
	set_process(to != AWAY or is_instance_valid(plate))
	if to == LAP: Sfx.play(&"key", _from.origin, 0.0, 0.8)


## Does it lie so near to this place that somebody who sits down there can reach it?
func lies_at(place: Vector3) -> bool: return state == FLOOR and Vector2(_to.origin.x - place.x, _to.origin.z - place.z).length() < 0.8


func _place(at: int) -> Transform3D:
	match at:
		ARM:                                     # upright between the arm and the ribs
			var palm := human.motion.palm(0)
			return Transform3D(Basis(Vector3.UP, human.yaw) * Basis(Vector3.BACK, PI * 0.5 + 0.12), palm.origin + Vector3.UP * 0.115 + human.global_basis.x * 0.035)
		LAP: return Transform3D(Basis(Vector3.UP, human.yaw) * Basis(Vector3.RIGHT, 0.10), FloorSeat.lap(human))
	return _to


func _make_laptop() -> void:
	_laptop = Node3D.new()
	add_child(_laptop)
	var k := Kit.new()
	var grey := Mats.of("plastic", Color(0.30, 0.31, 0.33))
	var ink := Mats.of("plastic", Color(0.045, 0.045, 0.05))
	k.slab(Vector3(0.300, 0.020, 0.215), 0.010, Vector3(0, 0.010, 0), grey, 0.003)
	k.box(Vector3(0.262, 0.0012, 0.092), Vector3(0, 0.0206, -0.035), ink, 0.0004)
	for row in 4: for col in 11: k.box(Vector3(0.0195, 0.0016, 0.0175), Vector3((col - 5) * 0.0232, 0.0216, -0.069 + row * 0.0228), Mats.of("plastic", Color(0.10, 0.10, 0.11)), 0.0006)
	k.box(Vector3(0.075, 0.0008, 0.045), Vector3(0, 0.0204, 0.068), Mats.of("plastic", Color(0.20, 0.21, 0.22)), 0.0)
	k.build(_laptop, "Base")
	_solids.append(Kit.solid(_laptop, Vector3(0.300, 0.020, 0.215), Vector3(0, 0.010, 0), &"plastic", null, 0))
	_lid = Node3D.new()
	_lid.position = Vector3(0, 0.021, -0.104)
	_lid.rotation.x = SHUT
	_laptop.add_child(_lid)
	k = Kit.new()
	k.slab(Vector3(0.300, 0.205, 0.008), 0.006, Vector3(0, 0.103, 0), grey, 0.002)
	k.box(Vector3(0.276, 0.176, 0.001), Vector3(0, 0.106, 0.0043), ink, 0.0)
	# a sticker on the lid. It has always been there
	k.cylinder(0.021, 0.0008, Kit.put(0.08, 0.05, -0.0044, 0, 90), Mats.of("plastic", Color(0.86, 0.52, 0.18)), 0.0)
	k.build(_lid, "Lid")
	_solids.append(Kit.solid(_lid, Vector3(0.300, 0.205, 0.008), Vector3(0, 0.103, 0), &"plastic", null, 0))
	var screen := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.262, 0.164)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.36, 0.46, 0.56)
	q.material = m
	screen.mesh = q
	screen.position = Vector3(0, 0.106, 0.0052)
	screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lid.add_child(screen)


# =====================================================================  the plate

func dinner(on: bool) -> void:
	if on == (plate != null): return
	human.grip("l", 0.04 if on else -1.0)        # a flat hand
	if not on:
		plate.queue_free()
		fork.queue_free()
		plate = null
		fork = null
		if state == AWAY: set_process(false)
		return
	set_process(true)
	plate = Node3D.new()
	add_child(plate)
	var look := PropLooks.of(&"plate", {"size": 0.21})
	var m := MeshInstance3D.new()
	m.mesh = look.mesh
	m.scale = look.fit
	plate.add_child(m)
	_bits.clear()
	var tones := [Color(0.30, 0.46, 0.15), Color(0.85, 0.42, 0.12), Color(0.80, 0.68, 0.42), Color(0.52, 0.30, 0.16)]
	for i in 11:
		var k := Kit.new()
		var a := i * 2.4
		k.sphere(Vector3(0.013 + 0.004 * (i % 3), 0.009, 0.011 + 0.003 * (i % 2)), Vector3.ZERO, Mats.of("plastic", tones[i % 4]), 10)
		_bits.append(k.build(plate, "Bit%d" % i, Transform3D(Basis(Vector3.UP, a), Vector3(cos(a) * 0.016 * sqrt(i), 0.024 + 0.006 * (i % 2), sin(a) * 0.016 * sqrt(i))), false))
	_food = _bits.size()
	fork = Node3D.new()
	add_child(fork)
	var f := Kit.new()
	var steel := Mats.of("brushed_metal")
	f.rod(Vector3(0, 0, 0.075), Vector3(0, 0.004, -0.050), 0.0028, steel)
	f.box(Vector3(0.018, 0.0018, 0.022), Vector3(0, 0.005, -0.060), steel, 0.0006)
	for i in 4: f.rod(Vector3(-0.0075 + i * 0.005, 0.005, -0.068), Vector3(-0.0075 + i * 0.005, 0.0085, -0.100), 0.0011, steel)
	f.build(fork, "Fork")


## Something has been eaten. The plate is never empty while Robin eats: they take more.
func bite() -> void:
	if plate == null: return
	_food -= 1
	if _food < 0:
		_food = _bits.size() - 1
		for b in _bits: b.visible = true
	_bits[_food].visible = false


func plate_at() -> Vector3: return plate.global_position + Vector3.UP * 0.05 if plate else human.global_position + Vector3.UP


## Robin does something else now.
func clear() -> void:
	dinner(false)
	if state in [ARM, LAP]: laptop(FLOOR)


## The next morning it is back in its drawer.
func tidy() -> void:
	clear()
	laptop(AWAY)


func _process(dt: float) -> void:
	# The cat gets the lap before the laptop does.
	if state == LAP and is_instance_valid(World.cat) and (World.cat as Cat).floor_body == human.sleeper: laptop(FLOOR)
	if plate:
		plate.global_transform = Transform3D(Basis(Vector3.UP, human.yaw), human.motion.palm(0).origin - Vector3.UP * ON_HAND - human.global_basis.z * 0.02)
		var hand := human.motion.palm(1)
		var out := (-hand.basis.z * 0.8 - hand.basis.y * 0.6).normalized()
		fork.global_transform = Transform3D(Basis.looking_at(out, Vector3.UP), hand.origin + out * 0.03)
	if state == AWAY or _laptop == null: return
	_fade = minf(_fade + dt / 0.45, 1.0)
	_lid.rotation.x = move_toward(_lid.rotation.x, SHUT if state == ARM else OPEN, dt * 4.5)
	var at := _place(state)
	_laptop.global_transform = at if _fade >= 1.0 else _from.interpolate_with(at, smoothstep(0.0, 1.0, _fade))
	if state == FLOOR and _fade >= 1.0 and is_equal_approx(_lid.rotation.x, OPEN) and not is_instance_valid(plate): set_process(false)
