extends Node3D
## The way home: the same box stands in the van behind the open door. A cat that sits down in it, or comes near with the label RETURN, is driven home.
## Depot.leave calls drive() while the hall is awake, then way_in.arrive() in the house. stop() breaks off whatever goes on.

const Depot := preload("res://src/depot/depot.gd")
const Steel := preload("res://src/depot/steel.gd")
const Yard := preload("res://src/depot/shell/yard.gd")
const Contacts := preload("res://src/depot/floor_contacts.gd")

const VAN := Vector3(-14.0, 0.0, 23.0)         ## hall numbers. The height is that of the floor there
const DOOR := Vector3(-14.0, 0.0, 19.6)        ## as long as there is no van
const WORDS := "RETURN"
const STILL := 0.8                             ## so long a cat has to be quiet in the box
const REACH := 1.3                             ## metres: so near a cat with RETURN is taken in
const BOARD := 1.12
const DESTINATION := "NEXT STOP\nHOME"
const SHUTS := 0.9
const DRIVES := 2.6                            ## seconds in the dark, with two bumps

var box: Node3D
var _depot: Node3D
var _still := 0.0
var _on := false
var _display: ShaderMaterial
var _shadow: Contacts
var _key := ""


func build(depot: Node3D) -> void:
	_depot = depot
	depot.way_in.make_hall_box()
	_shadow = Contacts.new()
	_shadow.setup(1)
	_shadow.visible = false
	add_child(_shadow)
	# The destination board on the van's front bulkhead doubles as the
	# boarding prompt. The house's usual E prompt is hidden with a full mouth.
	var back := Depot.at(Yard.X, 0.87, Yard.FROM + Yard.LONG - 0.122)
	var sign := Steel.sign(self, DESTINATION, Transform3D(Basis(Vector3.UP, PI), back),
			Vector2(1.04, 0.33), Color("fff1cc"), Color("0c302d"), 0.74)
	_display = sign.get_active_material(0).duplicate() as ShaderMaterial
	sign.material_override = _display


func _prompt(key: String) -> void:
	if _key == key: return
	_key = key
	Steel.write(_display, DESTINATION if key.is_empty() else key + " - GO HOME")
	_display.set_shader_parameter("glow", 0.74 if key.is_empty() else 1.8)


## The box comes here: at the start of a visit, or when the belt has got rid of it.
func receive(hall_box: Node3D) -> void:
	box = hall_box
	var way: Node = _depot.way_in
	var at: Vector3 = Depot.at(VAN.x, VAN.y, VAN.z)
	var floor_y: float = way.travel.floor_at(at, 1.6, 2.5, -INF)
	if floor_y == -INF: at = Depot.at(DOOR.x, DOOR.y, DOOR.z)
	else: at.y = floor_y
	_shadow.position.y = at.y + Yard.Deck.BED
	_shadow.put(0, at, Vector2(box.SIZE.z, box.SIZE.x), 0.20)
	_shadow.visible = floor_y != -INF
	box.let_go()
	box.global_transform = Transform3D(Basis(Vector3.UP, PI), at + Vector3.UP * 0.004)          # the hand hole looks into the yard
	box.reset_physics_interpolation()
	var labels: Node = _depot.part(&"labels")
	box.say(WORDS, labels.stock(&"return") if labels else null)
	box.flaps(1.0)
	box.visible = true
	box.process_mode = Node.PROCESS_MODE_INHERIT


func stop() -> void:
	if _shadow: _shadow.visible = false
	_on = false
	_still = 0.0
	_prompt("")


func _physics_process(dt: float) -> void:
	if box == null or _depot == null or not _depot.inside or _depot.is_travelling or _depot.way_in._rolls: return
	var cat := World.cat as Cat
	var far := cat.global_position.distance_to(box.global_position)
	if far > 3.0 or not box.visible:
		_prompt("")
		_still = 0.0
		return
	if _depot.tags.has(cat, &"return") and far < REACH and cat.mode == Cat.Mode.GROUND:
		_depot.leave(&"van")
		return
	var ready := far < BOARD and cat.mode == Cat.Mode.GROUND and cat.listening() \
			and is_instance_valid(cat.holding) and cat.holding.has_meta(&"surprise") \
			and cat.ahead().dot(cat.global_position.direction_to(box.global_position)) > 0.55
	_prompt(KeyCap.word("use") if ready else "")
	if ready and Input.is_action_just_pressed(&"use"):
		_depot.leave(&"van")
		return
	_still = _still + dt if cat.mode == Cat.Mode.GROUND and box.holds(cat) and cat.wish.length() < 0.1 and absf(cat.speed) < 0.15 else 0.0
	if _still > STILL: _depot.leave(&"van")


## The flaps close, the van drives. Returns the label that the cat wore before RETURN. Afterwards the eyes are shut.
func drive() -> StringName:
	_prompt("")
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
	_shadow.visible = false
	way._look_away()
	box.let_go()
	way.travel.eyes.half(1.0)
	_on = false
	return label
