extends Node3D
## The way home: the same box stands in the van behind the open door. A cat that sits down in it, or comes near with the label RETURN, is driven home.
## Depot.leave calls drive() while the hall is awake, then way_in.arrive() in the house. stop() breaks off whatever goes on.

const Depot := preload("res://src/depot/depot.gd")

const VAN := Vector3(-14.0, 0.0, 23.0)         ## hall numbers. The height is that of the floor there
const DOOR := Vector3(-14.0, 0.0, 19.6)        ## as long as there is no van
const WORDS := "RETURN"
const STILL := 0.8                             ## so long a cat has to be quiet in the box
const REACH := 1.3                             ## metres: so near a cat with RETURN is taken in
const SHUTS := 0.9
const DRIVES := 2.6                            ## seconds in the dark, with two bumps

var box: Node3D
var _depot: Node3D
var _still := 0.0
var _on := false


func build(depot: Node3D) -> void:
	_depot = depot
	depot.way_in.make_hall_box()


## The box comes here: at the start of a visit, or when the belt has got rid of it.
func receive(hall_box: Node3D) -> void:
	box = hall_box
	var way: Node = _depot.way_in
	var at: Vector3 = Depot.at(VAN.x, VAN.y, VAN.z)
	var floor_y: float = way.travel.floor_at(at, 1.6, 2.5, -INF)
	if floor_y == -INF: at = Depot.at(DOOR.x, DOOR.y, DOOR.z)
	else: at.y = floor_y
	box.let_go()
	box.global_transform = Transform3D(Basis(Vector3.UP, PI), at + Vector3.UP * 0.004)          # the hand hole looks into the yard
	box.reset_physics_interpolation()
	box.say(WORDS)
	box.flaps(1.0)
	box.visible = true
	box.process_mode = Node.PROCESS_MODE_INHERIT


func stop() -> void:
	_on = false
	_still = 0.0


func _physics_process(dt: float) -> void:
	if box == null or _depot == null or not _depot.inside or _depot.is_travelling or _depot.way_in._rolls: return
	var cat := World.cat as Cat
	var far := cat.global_position.distance_to(box.global_position)
	if far > 3.0 or not box.visible: return
	if _depot.tags.has(cat, &"return") and far < REACH and cat.mode == Cat.Mode.GROUND:
		_depot.leave(&"van")
		return
	_still = _still + dt if cat.mode == Cat.Mode.GROUND and box.holds(cat) and cat.wish.length() < 0.1 and absf(cat.speed) < 0.15 else 0.0
	if _still > STILL: _depot.leave(&"van")


## The flaps close, the van drives. Returns the label that the cat wore before RETURN. Afterwards the eyes are shut.
func drive() -> StringName:
	var cat := World.cat as Cat
	var way: Node = _depot.way_in
	_on = true
	_still = 0.0
	if box == null or way._rolls:              # it is still on the belt
		box = way.hall_box
		way._rolls = false
	var label: StringName = &""
	for k: StringName in _depot.tags.kinds(cat): if k != &"return": label = k
	box.take(cat, true)
	Sfx.play(&"depot_lid_shut", box.global_position)
	var t := 0.0
	while t < SHUTS:
		t += await way.travel.tick()
		if not _on: return label
		box.flaps(1.0 - smoothstep(0.0, 1.0, t / SHUTS))
	Sfx.play(&"thud_paper", box.global_position, 2.0, 0.8)
	box.leans = true
	way.look_inside(box)
	way.drive(true)
	t = 0.0
	var bumps := [0.7, 1.7]
	while t < DRIVES:
		t += await way.travel.tick()
		if not _on: return label
		if not bumps.is_empty() and t > bumps[0]:
			bumps.pop_front()
			box.bump(0.95)
	way.travel.eyes.shut(0.2)
	t = 0.0
	while t < 0.24:
		t += await way.travel.tick()
		if not _on: return label
	way.drive(false)
	way._look_away()
	box.let_go()
	way.travel.eyes.half(1.0)
	_on = false
	return label
