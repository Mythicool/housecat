class_name Deed
extends Node
## The deed to the house. What the cat has rubbed its cheek on belongs to it until the next morning, and Robin knows the law.
##   Hold the key "groom" beside a thing: the cheek goes along its edge, and after HOLD seconds it is owned. Whoever goes on holding walks along and takes the next thing, too. A tap washes the paw, as ever.
##   Deed.me      owns(id)   owner_of(station)   take(id)   signal taken(id)       big() how many of the five great pieces
## Keeper "deed" in the saved life. A new morning takes everything back.

signal taken(id: StringName, first: bool)        ## first: it did not belong to the cat before

const HOLD := 0.8                ## seconds of the key until it is owned
const TAP := 0.16                ## shorter than this is no rubbing
const TOUCH := 0.28              ## and so long the cheek has to lie on the thing itself
const LONGEST := 7.0
const WORTH := 15
const STILL := ["Still MINE.", "Mine. As before.", "MINE, too. Both sides."]
const FIRST := ["Everything that smells of me is MINE.", "That is how you sign in this house."]

static var me: Deed

var mine := {}                   ## id -> PackedVector3Array, where the cheek has been. In the space of the thing when it can move
var cat: Cat
var cheek: CheekRub
var marks: DeedMarks
var held := -1.0                 ## seconds that the key is down, -1 = it is not ours
var cost_usec := 0

var _on := 0.0                   ## seconds that the cheek is on the present thing
var _last: StringName = &""      ## the thing that was signed in this stroke
var _found := {}
var _purr := 0
var _loud := 0.0
var _swish := 0.0
var _near := {}                  ## what a cat that stands here could take, for the words on the screen
var _near_wait := 0.0


func _init() -> void:
	name = "Deed"
	me = self
	process_physics_priority = -20               # the place of the cat moves before the cat goes there


func _ready() -> void:
	cat = World.cat as Cat
	cheek = CheekRub.new(cat)
	add_child(cheek)
	marks = DeedMarks.new(self)
	add_child(marks)
	add_child(HouseLaw.new(self))
	add_child(HouseStaff.new(self))
	if World.sim: (World.sim as Sim).keepers["deed"] = self
	Bus.morning.connect(func(_d: int) -> void: clear())
	Bus.spells_end.connect(func(_why: StringName) -> void: let_go())


func _exit_tree() -> void:
	let_go()
	if me == self: me = null


# =====================================================================  the register

func owns(id: StringName) -> bool: return mine.has(id)


## What belongs to the cat and has this place of Robin on it, &"" = Robin may sit down.
func owner_of(station: StringName) -> StringName:
	for id: StringName in Belongings.of_station(station): if mine.has(id): return id
	return &""


func big() -> int: return Belongings.BIG.filter(owns).size()


## Signs for a thing. path: where the cheek was (world), nothing = one mark at the thing itself.
func take(id: StringName, path := PackedVector3Array()) -> bool:
	var first := not mine.has(id)
	if first: mine[id] = PackedVector3Array()
	_keep_line(id, path)
	taken.emit(id, first)
	return first


## The longest line stays.
func _keep_line(id: StringName, path: PackedVector3Array) -> void:
	if path.size() <= (mine[id] as PackedVector3Array).size(): return
	var on := Belongings.anchor(id)
	var line := PackedVector3Array()
	for p in path: line.append(on.global_transform.affine_inverse() * p if on else p)
	mine[id] = line
	marks.forget(id)


func clear() -> void:
	mine.clear()
	marks.clear()


func pack() -> Dictionary:
	var list := []
	for id: StringName in mine:
		var line := []
		var path: PackedVector3Array = mine[id]
		var step := maxi(ceili(path.size() / 12.0), 1)
		for k in range(0, path.size(), step): line.append([snappedf(path[k].x, 0.001), snappedf(path[k].y, 0.001), snappedf(path[k].z, 0.001)])
		list.append({"id": String(id), "path": line})
	return {"mine": list}


func unpack(d: Dictionary) -> void:
	let_go()
	clear()
	if HouseStaff.now: HouseStaff.now.off()          # another life: nobody bows in it yet
	if HouseLaw.now: HouseLaw.now.new_day()
	for row: Variant in d.get("mine", []):
		if not row is Dictionary or not row.get("id") is String: continue
		var id := Belongings.known(row.id)
		if id == &"": continue
		var path := PackedVector3Array()
		for q: Variant in row.get("path", []): if q is Array and q.size() == 3: path.append(Vector3(float(q[0]), float(q[1]), float(q[2])))
		mine[id] = path


# =====================================================================  the key

## Is this a moment for the cheek? The key washes when something has to look innocent, and a cat with a bag on its head sees no furniture.
func may() -> bool:
	var a := cat.acts
	return cat.listening() and cat.mode == Cat.Mode.GROUND and a.verb == &"" and not a.rest in [&"groom", &"sleep"] and not cat.stalking and not cat.zooming and cat.recover < 0.3 \
		and cat.holding == null and not cat.bite.on and not cat.driver.is_valid() and not (Tricks.me and Tricks.me.innocent.is_time())


func _input(e: InputEvent) -> void:
	if not e.is_action_pressed(&"groom"): return
	if held < 0.0:
		_found = cheek.feel() if may() else {}
		if _found.is_empty(): return             # nothing here can be owned: the cat washes, as ever
		held = 0.0
	get_viewport().set_input_as_handled()
	_on = 0.0
	_last = &""
	cat.acts.stir()


## The stick leads the cat along the edge and does not end it.
func _drive(c: Cat) -> void:
	cheek.stick = c.wish
	cheek.push = Input.get_vector(&"left", &"right", &"back", &"forward")
	c.wish = Vector3.ZERO
	c.running = false


func _physics_process(dt: float) -> void:
	if held < 0.0:
		if _loud > 0.0: _fade(dt)
		return
	var t0 := Time.get_ticks_usec()
	held += dt
	var down := cat.listening() and Input.is_action_pressed(&"groom")
	if not cheek.on:
		if held < TAP and down: return
		if not down or _last != &"" or held > TAP + 0.1 or not may() or not cheek.start(_found): return _end(down)
		cat.driver = _drive
		_sound(true)
		return
	if not down: return _end(false)
	if not cheek.step(dt) or cheek.leaves or held > LONGEST: return _end(true)
	if cat.camera: cat.camera.come_round(cheek.view(), dt)
	_loud = minf(_loud + dt * 1.4, 1.0)
	_tune()
	# Time without contact cannot sign a thing.
	if cheek.target.id == _last: _on = 0.0
	elif cheek._lost == 0.0:
		_on += dt
		if held >= HOLD and _on >= TOUCH: _sign()
	cost_usec = Time.get_ticks_usec() - t0


## down: the key is still held, so the player has not asked for a clean paw.
func _end(down: bool) -> void:
	var signed := _last != &""
	if signed and cheek.target.get("id", &"") == _last: _keep_line(_last, cheek.path)           # it has gone on since then
	let_go()
	if not down and not signed and cat.listening(): cat.acts.groom()


## Everything of the stroke is over at once.
func let_go() -> void:
	held = -1.0
	_found = {}
	if cheek and cheek.on: cheek.stop()
	if is_instance_valid(cat) and cat.driver == _drive: cat.driver = Callable()
	cheek.stick = Vector3.ZERO
	# A pause or a silent first tick must not leave a loop running.
	if _purr != 0 and (_loud <= 0.0 or World.state != &"playing"):
		_loud = 0.0
		_sound(false)
		CatSounds.content = -1.0


func _sign() -> void:
	var id: StringName = cheek.target.id
	_last = id
	_on = 0.0
	var at := cheek.global_position
	var first := take(id, cheek.path)
	marks.flash(id)
	Bus.cute.emit(&"rub", at, 0.6)
	if cat.camera: cat.camera.kick(0.03)
	Sfx.play(&"label_peel", at, -5.0, 1.1)
	if World.sim: (World.sim as Sim).hints["deed"] = int((World.sim as Sim).hints.get("deed", 0)) + 1          # the player knows it now
	if first:
		Bus.trick.emit(&"deed", "Mine now", WORTH, at)
		if World.ui and World.ui.get("hud"): World.ui.hud.stick("Mine now.", WORTH, Belongings.title(id))
		if mine.size() == 1: Bus.thought.emit(FIRST.pick_random(), 3.0)
	else: Bus.thought.emit(STILL.pick_random(), 1.6)
	var p := cheek.target.body as Prop           # a mug feels it, too
	if p and not p.carried and p.mass < 1.5: p.shove(at, (p.center() - at).slide(Vector3.UP).normalized() * p.mass * 0.16)


# =====================================================================  the purr

func _sound(on: bool) -> void:
	if on and _purr == 0: _purr = Sfx.loop(&"purr_deep", cat, -30.0)
	elif not on and _purr != 0:
		Sfx.stop(_purr, 0.4)
		_purr = 0


## It swells with the pressure of the cheek, and the whole cat trembles with it.
func _tune() -> void:
	if _purr != 0: Sfx.tune(_purr, lerpf(-16.0, 7.0, sqrt(_loud)), lerpf(0.86, 1.0, _loud))
	CatSounds.content = maxf(0.35, _loud)


func _fade(dt: float) -> void:
	_loud = maxf(_loud - dt * 0.55, 0.0)
	_tune()
	if _loud > 0.0: return
	_sound(false)
	CatSounds.content = -1.0


# =====================================================================  for the words on the screen

## The thing beside a standing cat that does not belong to it yet, looked for four times a second. "" = nothing.
func offer() -> String:
	_near_wait -= 0.12
	if _near_wait <= 0.0:
		_near_wait = 0.36
		_near = cheek.feel() if held < 0.0 and absf(cat.speed) < 0.5 and may() else {}
	return "" if _near.is_empty() or mine.has(_near.id) else Belongings.title(_near.id)
