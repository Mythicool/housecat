extends Node3D
## The Depot: a parcel depot at night, the place where all boxes come from. The node World.stage/Depot.
## It knows if the cat is here, finds and builds the parts in src/depot/parts/, and lets the hall sleep while the cat is in the house. docs/depot/CONTRACTS.md says what it promises.
##   Depot          this node, always awake and cheap. It holds the box at the front door (way_in.gd)
##   Depot/Place    everything else: light, shell, zones, parts. Hidden and without a body while the cat is in the house
## The frame is that of src/under/under.gd. Both places are never awake or built at the same time.

signal entered()                               ## everything is awake, the player holds the keys
signal restored()                              ## another life was loaded: read kept() again
signal packing()                               ## snapshot movable keepsakes before copying this life
signal left(how: StringName)                   ## the cat is in the house again, and the house is awake
signal arrived(label: StringName, thing: Prop) ## it sits in the box at the front door after the van: the label that it wore before RETURN, and what it has in its mouth or null

const FLOOR := 0.0
const MIDDLE := Vector3(-39.0, 0.0, 0.0)       ## the middle of the floor of the hall in the world
const LAND := AABB(Vector3(-57.0, 0.0, -21.0), Vector3(36.0, 12.5, 42.0))
const BOX := AABB(Vector3(-58.5, -0.5, -22.0), Vector3(38.1, 14.5, 48.0))          ## everything of ours that has a body
const HERE := Vector3(-39.0, 0.02, 8.6)        ## where a test arrives: on the free floor, the red button and the tower ahead
const ZONES: Array[StringName] = [&"gate", &"infeed", &"stage", &"tower", &"grid", &"city", &"pool", &"packing", &"fits", &"rack", &"den", &"control", &"roof"]
const PARTS := "res://src/depot/parts/"
const ENDS: Array[StringName] = [&"title", &"quit", &"vet", &"bath_day"]       ## these bring the cat home at once
const SHARE := 3.0                             ## milliseconds of building in one picture while somebody plays
const SHARE_BOX := 9.0                         ## while the cat sits in the dark box, which must not stutter
const SHARE_DARK := 60.0                       ## and while a test waits

const Away := preload("res://src/depot/away.gd")
const Things := preload("res://src/depot/things.gd")
const Under := preload("res://src/under/under.gd")

static var now: Node3D

var inside := false
var is_built := false
var is_travelling := false
var only: Array[StringName] = []               ## a test wants only these parts, [] = all
var disguise: StringName = &""                 ## what the machines take the cat for: &"" a cat, &"box", or a word of the scanner
var place: Node3D
var light: Node                                ## src/depot/light.gd
var shell: Node                                ## src/depot/shell.gd
var tags: Node                                 ## src/depot/tags.gd
var pulse: Node                                ## src/depot/pulse.gd
var way_in: Node
var way_out: Node
var things := Things.new()                     ## the loose things of the place, see things.gd
var visits := 0
var build_ms := {}                             ## part -> milliseconds of work, for the tests
var bites := {}                                ## part -> its longest bite between two breaths, in milliseconds
var waits_ms := {}                             ## time waiting for background work, excluded from build_ms
var _frame_start := 0

var _away := Away.new()
var _voice: Node
var _zones := {}
var _parts := {}                               ## id -> node, also those that are not built yet
var _order: Array[StringName] = []
var _kept := {}
var _known := false
var _listed := false                           ## all parts are read and stand in their order
var _building := false
var _in_a_hurry := false
var _since := 0
var _worked := 0
var _trip := 0
var _job := -1
var _loading := ""
var _now_builds: StringName = &""


func _init() -> void:
	name = "Depot"
	now = self
	place = Node3D.new()
	place.name = "Place"
	place.visible = false
	place.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(place)
	for id in ZONES:
		var z := Node3D.new()
		z.name = String(id).capitalize()
		place.add_child(z)
		_zones[id] = z


func _ready() -> void:
	Bus.spells_end.connect(func(why: StringName) -> void: if why in ENDS: leave(why))
	if World.sim: World.sim.get("keepers")["depot"] = self
	Away.name_our_runs(func() -> bool: return inside)
	light = _extra("light", place)
	tags = _extra("tags", place)
	pulse = _extra("pulse", place)
	_voice = _extra("voice", place)
	way_in = _extra("way_in", self)
	way_out = _extra("way_out", place)
	if not World.is_booted: await World.booted
	know_parts()


func _exit_tree() -> void:
	if not _loading.is_empty(): ResourceLoader.load_threaded_get(_loading)
	if _job >= 0: WorkerThreadPool.wait_for_task_completion(_job)
	_job = -1
	if now == self: now = null


## Hall numbers of docs/depot/PLAN.md -> a place in the world.
static func at(x: float, y: float, z: float) -> Vector3: return MIDDLE + Vector3(x, y, z)


static func is_in(p: Vector3) -> bool: return BOX.has_point(p)


func zone(id: StringName) -> Node3D: return _zones.get(id)


## Another part, or null. It may not be built yet when you ask while the place is being built.
func part(id: StringName) -> Node: return _parts.get(id)


## Everybody with a face turns to it: a Node3D or a Vector3.
func stare(at_what: Variant, seconds: float) -> void: get_tree().call_group(&"depot_look", &"stare", at_what, seconds)


## The voice of the hall says something. moods: calm, annoyed, offended.
func voice(words: String, mood: StringName = &"calm") -> void: if inside: _voice.call(&"say", words, mood)


# --- what is kept in the life of the cat ---

## A dictionary of your own that is saved with the life of the cat. Ask for it each time, and put only what JSON knows into it: numbers, words, lists, dictionaries with words as keys.
func kept(id: StringName) -> Dictionary:
	return _kept.get_or_add(String(id), {})


func pack() -> Dictionary:
	packing.emit()
	return _kept.duplicate(true)


## {} is a new life, or an old one that has never been here.
func unpack(d: Dictionary) -> void:
	_kept.clear()
	for k: Variant in d: if d[k] is Dictionary: _kept[String(k)] = (d[k] as Dictionary).duplicate(true)
	restored.emit()


# --- building ---

## The normal start has already read these. Support a later installation
## on a bench as well, without running a cold load in a worker closure.
func _read_part(path: String) -> GDScript:
	if ResourceLoader.has_cached(path): return load(path) as GDScript
	if ResourceLoader.load_threaded_request(path) != OK: return load(path) as GDScript
	_loading = path
	while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame
	_loading = ""
	return ResourceLoader.load_threaded_get(path) as GDScript


## Finds the parts and tells them that the game has begun. They are read on another core, one after the other: read here they would stop the picture right when the game begins.
func know_parts() -> void:
	if _known:
		if not _listed: await _all_known
		return
	_known = true
	var ids: Array[StringName] = []
	for f in ResourceLoader.list_directory(PARTS):
		if f.ends_with(".gd"): ids.append(StringName(f.get_basename()))
	for id in ids:
		if not only.is_empty() and not only.has(id): continue
		var script := await _read_part(PARTS + id + ".gd")
		if script == null or not script.can_instantiate():
			push_error("The part %s of the Depot cannot be read" % id)
			continue
		var p: Node = script.new()
		p.name = String(id).to_pascal_case()
		_parts[id] = p
		_order.append(id)
		place.add_child(p)
		if p.has_method(&"at_home"): p.call(&"at_home", self)
	_order.sort_custom(func(a: StringName, b: StringName) -> bool:
		var x := _rank(a)
		var y := _rank(b)
		return x < y or x == y and String(a) < String(b))
	_listed = true
	_all_known.emit()
signal _all_known()


func _rank(id: StringName) -> int: return int((_parts[id].get_script() as GDScript).get_script_constant_map().get("ORDER", 50))


## Builds the place, a little in each picture. hurry: the screen is dark or a test waits, so take larger bites.
func build(hurry := false) -> void:
	if is_built: return
	_in_a_hurry = _in_a_hurry or hurry
	if _building:
		await _all_built
		return
	_building = true
	_since = Time.get_ticks_usec()
	if not _known: await know_parts()
	elif not _listed: await _all_known
	_frame_start = Time.get_ticks_usec()
	await _let_the_under_go_first()
	await _build_one(&"light", light)
	shell = _extra("shell", place)
	await _build_one(&"shell", shell)
	await _build_one(&"way_out", way_out)
	for id in _order: await _build_one(id, _parts[id])
	is_built = true
	_building = false
	_in_a_hurry = false
	_now_builds = &""
	_all_built.emit()
signal _all_built()


func _build_one(id: StringName, n: Node) -> void:
	if n == null or not n.has_method(&"build"): return
	_worked = 0
	_now_builds = id
	_since = Time.get_ticks_usec()
	await n.call(&"build", self)
	if not inside: things.put_away()
	_account()
	build_ms[id] = _worked / 1000.0
	await breath()


func _account() -> void:
	if _now_builds == &"": return
	var now_usec := Time.get_ticks_usec()
	var spent := now_usec - _since
	_worked += spent
	bites[_now_builds] = maxf(bites.get(_now_builds, 0.0), spent / 1000.0)
	_since = now_usec


## Milliseconds of building in this picture.
func _share() -> float:
	if _away.is_away and not inside: return SHARE_BOX
	return SHARE_DARK if _in_a_hurry or inside else SHARE


## Two builders at once would take twice their share of a picture, and two places at once would steal the light and the clock from each other.
func _let_the_under_go_first() -> void:
	while is_instance_valid(Under.now) and (Under.now.inside or Under.now.is_travelling or Under.now._building): await get_tree().process_frame
	_since = Time.get_ticks_usec()
	_frame_start = _since


## In every long building loop: goes on at once, or waits for the next picture when this one has had its share.
func breath() -> void:
	_account()
	if _since - _frame_start < _share() * 1000.0: return
	if not inside: things.put_away()          # nobody in the house may find a thing that lies down here
	await get_tree().process_frame
	await _let_the_under_go_first()


## One large piece of work beside the game, on another core: await depot.aside(func() -> void: mesh = kit.mesh()). For everything that takes more than 5 ms in one go and cannot be cut.
## In there only arithmetic and meshes: no node of the tree, no Props, no names of materials (Mats.of keeps lists that the game writes too: ask for the materials before).
func aside(work: Callable) -> void:
	_account()
	var start := Time.get_ticks_usec()
	var frame := Engine.get_process_frames()
	_job = WorkerThreadPool.add_task(work, false, "The Depot builds")
	while not WorkerThreadPool.is_task_completed(_job): await get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(_job)
	_job = -1
	_since = Time.get_ticks_usec()
	if _now_builds != &"":
		waits_ms[_now_builds] = waits_ms.get(_now_builds, 0.0) + (_since - start) / 1000.0
	if Engine.get_process_frames() != frame: _frame_start = _since


## A file beside this one. Null when somebody is just writing it and it does not load.
func _extra(file: String, under: Node) -> Node:
	var path := "res://src/depot/%s.gd" % file
	if not ResourceLoader.exists(path): return null
	var script := load(path) as GDScript
	if script == null or not script.can_instantiate(): return null
	var n: Node = script.new()
	n.name = file.to_pascal_case()
	under.add_child(n)
	return n


# --- coming and going ---

## The cat comes here. how: &"box" with the ride in the dark, &"test" is there at once.
func enter(how: StringName = &"box") -> void:
	if inside or is_travelling or World.cat == null or is_instance_valid(Under.now) and (Under.now.inside or Under.now.is_travelling): return
	is_travelling = true
	_trip += 1
	var trip := _trip
	var show_it := how == &"box"
	if show_it:
		var stays: bool = await way_in.call(&"shut")          # two seconds in which it can still jump out
		if trip != _trip: return
		if not stays:
			is_travelling = false
			return
		_away.go()
		await way_in.call(&"ride")
	else: await build(true)
	if trip != _trip: return
	_wake_up()
	if show_it: await way_in.call(&"come_out")
	else: way_out.call(&"receive", way_in.call(&"make_hall_box"))
	if trip != _trip: return
	is_travelling = false
	entered.emit()


## The cat goes home. how: &"van" with the ride, everything else is over within this call.
func leave(how: StringName = &"van") -> void:
	if not inside:
		if is_travelling and how != &"van":          # on its way here, the hall is not awake yet
			_break_off()
			_put_cat(Things.BESIDE, 0.0)
			if light: light.call(&"off")
			_away.back()
		return
	var show_it := how == &"van"
	if show_it:
		if is_travelling: return
		is_travelling = true
		_trip += 1
		var trip := _trip
		var label: StringName = await way_out.call(&"drive")
		if trip != _trip: return
		_fall_asleep()
		await way_in.call(&"arrive")
		if trip != _trip: return
		is_travelling = false
		left.emit(how)
		var cat := World.cat as Cat
		arrived.emit(label, cat.holding as Prop if is_instance_valid(cat.holding) else null)
	else:
		_break_off()
		_fall_asleep()
		left.emit(how)


func _break_off() -> void:
	_trip += 1
	_in_a_hurry = false
	is_travelling = false
	for w: Node in [way_in, way_out]: w.call(&"stop")


func _wake_up() -> void:
	_away.go()          # after the ride in the box the house sleeps already
	inside = true
	visits += 1
	_in_a_hurry = false
	disguise = &""
	place.visible = true
	place.process_mode = Node.PROCESS_MODE_INHERIT
	if light: light.call(&"on")
	things.take_out()
	for id in _order: if _parts[id].has_method(&"wake"): _parts[id].call(&"wake")
	_put_cat(HERE, 0.0)


## The needs rest here, but cardboard makes sparks: the zoomies are ready again after half a minute.
func _physics_process(dt: float) -> void:
	if inside and World.sim and World.state == &"playing": (World.cat as Cat).energy_burst = minf((World.cat as Cat).energy_burst + dt / 30.0, 1.0)


## Everything in the other order. The cat stands beside the box at the front door afterwards.
func _fall_asleep() -> void:
	Bus.spells_end.emit(&"depot")
	if Tricks.me: Tricks.me.run.finish()          # it belongs to this place as long as inside is true
	for i in range(_order.size() - 1, -1, -1): if _parts[_order[i]].has_method(&"sleep"): _parts[_order[i]].call(&"sleep")
	for n: Node in [tags, pulse, _voice]: n.call(&"sleep")
	things.send_home()
	inside = false
	disguise = &""
	_put_cat(Things.BESIDE, 0.0)
	things.put_away()
	if light: light.call(&"off")
	place.visible = false
	place.process_mode = Node.PROCESS_MODE_DISABLED
	way_in.call(&"put_away")
	_away.back()


## The cat, with what it has in its mouth. The list of safe places of the cat is written anew, or it would be carried back into the other world.
func _put_cat(to: Vector3, to_yaw: float) -> void:
	var cat := World.cat as Cat
	var thing := cat.holding as Prop if is_instance_valid(cat.holding) else null
	cat.teleport(to, to_yaw)
	cat._safe.assign([cat.global_transform])
	things.follow(thing)
