extends Node3D
## The Under: the hall below the floor boards under the sofa, where all lost things go. The node World.stage/Under.
## It knows if the cat is here, finds and builds the parts in src/under/parts/, and lets the place sleep while the cat is in the house. docs/under/CONTRACTS.md says what it promises.
##   Under          this node, always awake and cheap. It holds the two ways (way_in.gd, way_out.gd)
##   Under/Place    everything else: air, shell, zones, parts. Hidden and without a body while the cat is in the house

signal entered()                               ## everything is awake, the cat has landed
signal restored()                              ## keepers have been replaced with a new or resumed life
signal left(how: StringName)                   ## the cat is in the house again, and the house is awake
@warning_ignore("unused_signal")
signal storm(on: bool, nozzle: Node3D)         ## only the part "storm" sends it: things fall up from now on

const FLOOR := 0.5                             ## the top of the floor
const SKY := 24.0                              ## the under side of the boards of the house
const LAND := AABB(Vector3(18.0, FLOOR, -28.0), Vector3(36.0, SKY - FLOOR, 56.0))
const BOX := AABB(Vector3(14.5, -0.5, -30.0), Vector3(43.5, 29.5, 60.0))       ## everything that belongs to the place. Beyond it Cat._stay_safe takes the cat home
const HERE := Vector3(23.0, 2.4, 0.0)          ## where the cat arrives, and it looks east
const EAST := -PI * 0.5
const ZONES: Array[StringName] = [&"overlook", &"spire", &"dunes", &"vinyl", &"cliffs", &"sky"]
const PARTS := "res://src/under/parts/"
const ENDS: Array[StringName] = [&"title", &"quit", &"vet", &"bath_day"]       ## these bring the cat home at once
const SHARE := 3.0                             ## milliseconds of building in one picture while somebody plays
const SHARE_DARK := 60.0                       ## and while the screen is dark
const SOFT_AIR := 0.35                         ## light bones of the cat down here: falls are long, slow and never hurt. away.gd gives the old value back

const Away := preload("res://src/under/away.gd")
const Things := preload("res://src/under/things.gd")
const Reader := preload("res://src/under/reader.gd")
const Giant := preload("res://src/under/giant.gd")

static var now: Node3D

var inside := false
var is_built := false
var is_travelling := false
var only: Array[StringName] = []               ## a test wants only these parts, [] = all
var place: Node3D
var air: Node                                  ## src/under/air.gd
var shell: Node                                ## src/under/shell.gd
var way_in: Node
var way_out: Node
var things := Things.new()                     ## the loose things of the place, see things.gd
var visits := 0
var build_ms := {}                             ## part -> milliseconds of work, for the tests
var bites := {}                                ## part -> its longest bite between two breaths, in milliseconds
var bitten := {}                               ## part -> where that was, only in a test
var doing := ""                                ## what works on another core now and who asked for it, only in a test
var waits_ms := {}                             ## time waiting for background work, excluded from build_ms
var _frame_start := 0

var _away := Away.new()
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
var _jobs: Array[int] = []                     ## what works for us on other cores now. Each has to be waited for, see _exit_tree
var _now_builds: StringName = &""


func _init() -> void:
	name = "Under"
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
	if World.sim: World.sim.get("keepers")["under"] = self
	Away.name_the_runs(func() -> bool: return inside)
	way_in = _extra("way_in", self)
	way_out = _extra("way_out", place)
	if not World.is_booted: await World.booted
	know_parts()


## The game ends, or a test takes the place away. No job may be left behind: the pool would keep it, and with it the last hold on its script, until after the script language is gone. Then the program crashes at its very end.
func _exit_tree() -> void:
	for job in _jobs:
		# A builder on another core waits for the renderer, and that one waits for this core. Only waiting here would never end.
		while not WorkerThreadPool.is_task_completed(job):
			RenderingServer.force_sync()
			OS.delay_msec(1)
		WorkerThreadPool.wait_for_task_completion(job)
	_jobs.clear()
	Reader.end()
	if now == self: now = null


static func is_in(p: Vector3) -> bool: return BOX.has_point(p)


func zone(id: StringName) -> Node3D: return _zones.get(id)


## Another part, or null. It may not be built yet when you ask while the place is being built.
func part(id: StringName) -> Node: return _parts.get(id)


# --- what is kept in the life of the cat ---

## A dictionary of your own that is saved with the life of the cat. Ask for it each time, and put only what JSON knows into it: numbers, words, lists, dictionaries with words as keys.
func kept(id: StringName) -> Dictionary:
	return _kept.get_or_add(String(id), {})


## A keepsake in the mouth counts as brought home: who saves and leaves the game down here would lose it.
func pack() -> Dictionary:
	var d := _kept.duplicate(true)
	var p := World.cat.holding as Prop if World.cat and is_instance_valid(World.cat.holding) else null
	if p and p.has_meta(&"lost"): (d.get_or_add("lost", {}) as Dictionary).get_or_add(String(p.get_meta(&"lost")), "home")
	return d


## {} is a new life, or an old one that has never been down here.
func unpack(d: Dictionary) -> void:
	_kept.clear()
	for k: Variant in d: if d[k] is Dictionary: _kept[String(k)] = (d[k] as Dictionary).duplicate(true)
	restored.emit()


# --- building ---

## Finds the parts and tells them that the game has begun. They are read on another core, one after the other: read here they were seven stops of 0.1 to 1 s, right when the game begins.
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
		var script := (await read(PARTS + id + ".gd")) as GDScript
		if script == null or not script.can_instantiate():
			push_error("The part %s of the Under cannot be read" % id)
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
	Giant.building = true
	_now_builds = &"shaders"
	_since = Time.get_ticks_usec()
	await Reader.done(self)
	air = await _read_extra("feet", place)
	if air: air.name = "Air"
	await _build_one(&"air", air)
	shell = await _read_extra("shell", place)
	if shell == null: shell = _plain_floor()
	await _build_one(&"shell", shell)
	await _build_one(&"way_out", way_out)
	for id in _order: await _build_one(id, _parts[id])
	is_built = true
	_building = false
	_in_a_hurry = false
	_now_builds = &""
	Giant.building = false
	_all_built.emit()
	if air and air.has_method(&"learn_feet"): air.call(&"learn_feet")          # nobody has to wait for that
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
	if spent / 1000.0 > bites.get(_now_builds, 0.0):
		bites[_now_builds] = spent / 1000.0
		if World.is_test: bitten[_now_builds] = _where()
	_since = now_usec


## Who has called, for a test: "case.gd:51 < cliffs.gd:24".
func _where() -> String: return " < ".join(get_stack().slice(3, 6).map(func(at: Dictionary) -> String: return "%s:%d" % [String(at.source).get_file(), at.line]))


## In every long building loop: goes on at once, or waits for the next picture when this one has had its share.
func breath() -> void:
	_account()
	if _since - _frame_start < (SHARE_DARK if _in_a_hurry or inside else SHARE) * 1000.0: return
	if not inside: things.put_away()          # nobody in the house may find a thing that lies down here
	await get_tree().process_frame
	_since = Time.get_ticks_usec()
	_frame_start = _since


## One large piece of work beside the game, on another core: await under.aside(func() -> void: mesh = kit.mesh()). For everything that takes more than 5 ms in one go and cannot be cut.
## In there only arithmetic and meshes: no node of the tree, no Props, no names of materials (Mats.of keeps lists that the game writes too: ask for the materials before).
## Several may run at once. Never call WorkerThreadPool yourself: whoever only waits with await is not there any more when the game ends, and then nobody collects the job.
## No load() in there either, see read().
func aside(work: Callable) -> void:
	var job := WorkerThreadPool.add_task(work, false, "The Under builds")
	_jobs.append(job)
	await _until(func() -> bool: return not _jobs.has(job) or WorkerThreadPool.is_task_completed(job))
	if not _jobs.has(job): return          # the game has ended meanwhile
	WorkerThreadPool.wait_for_task_completion(job)
	_jobs.erase(job)


## A script or a shader, read on another core with everything that it needs: await under.read("res://src/under/shell.gd"). The engine's own readers do it, because they know how to stop. load() inside a job waits for this core when the file includes others, and whoever closed the window at that moment left a program that never ended (reader.gd).
func read(path: String) -> Resource:
	ResourceLoader.load_threaded_request(path)
	await _until(func() -> bool: return ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_IN_PROGRESS)
	return ResourceLoader.load_threaded_get(path)


## Waits for another core, picture by picture, and keeps the books for the builder that asked.
func _until(is_done: Callable) -> void:
	_account()
	if not inside: things.put_away()          # the wait lasts many ticks, and the floors of this place are switched off meanwhile: a jar would fall through its shelf
	var start := Time.get_ticks_usec()
	var frame := Engine.get_process_frames()
	if World.is_test: doing = _where()
	while not is_done.call(): await get_tree().process_frame
	doing = ""
	_since = Time.get_ticks_usec()
	if _now_builds != &"":
		waits_ms[_now_builds] = waits_ms.get(_now_builds, 0.0) + (_since - start) / 1000.0
	if Engine.get_process_frames() != frame: _frame_start = _since


## A file beside this one that may still be missing.
func _extra(file: String, under: Node) -> Node:
	var path := "res://src/under/%s.gd" % file
	if not ResourceLoader.exists(path): return null
	var script := load(path) as GDScript
	if script == null or not script.can_instantiate(): return null
	var n: Node = script.new()
	n.name = file.to_pascal_case()
	under.add_child(n)
	return n


## The same while somebody plays: another core reads the script and all scripts that it needs. For the shell that takes half a second, and the picture stood still for as long.
func _read_extra(file: String, under: Node) -> Node:
	var _held := await read("res://src/under/%s.gd" % file)
	return _extra(file, under)


## Until shell.gd is there: something to stand on, and one lamp.
func _plain_floor() -> Node:
	var root := Node3D.new()
	root.name = "PlainFloor"
	place.add_child(root)
	for b: Array in [[Vector3(36.0, 1.0, 56.0), Vector3(36.0, 0.0, 0.0)], [Vector3(6.0, 1.9, 10.0), Vector3(22.0, 1.45, 0.0)]]:
		var body := StaticBody3D.new()
		body.collision_layer = World.L_WORLD
		body.set_meta(&"surf", &"fabric")
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		(shape.shape as BoxShape3D).size = b[0]
		var look := MeshInstance3D.new()
		look.mesh = BoxMesh.new()
		(look.mesh as BoxMesh).size = b[0]
		body.add_child(shape)
		body.add_child(look)
		body.position = b[1]
		root.add_child(body)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(25.0, 9.0, 3.0)
	lamp.omni_range = 40.0
	lamp.light_energy = 6.0
	root.add_child(lamp)
	return root


# --- coming and going ---

## The cat comes down here. how: &"sofa" with the crack and the slide, &"test" is there at once.
func enter(how: StringName = &"sofa") -> void:
	if inside or is_travelling or World.cat == null: return
	is_travelling = true
	_trip += 1
	var trip := _trip
	var show_it := how == &"sofa" and way_in != null and way_in.has_method(&"go_down")
	if show_it: await way_in.call(&"go_down")
	if trip != _trip: return
	await build(true)
	if trip != _trip: return
	_wake_up()
	if show_it: await way_in.call(&"come_out")
	if trip != _trip: return
	is_travelling = false
	entered.emit()


## The cat goes home. how: &"bellows" flies, everything else is over within this call.
func leave(how: StringName = &"bellows") -> void:
	if not inside:
		if is_travelling and how != &"bellows":          # on its way down, the house has not slept yet
			_break_off()
			_put_cat(Away.DOOR, 0.0)
		return
	var show_it := how == &"bellows" and way_out != null and way_out.has_method(&"fly")
	if show_it:
		if is_travelling: return
		is_travelling = true
		_trip += 1
		var trip := _trip
		await way_out.call(&"fly")
		if trip != _trip: return
		_fall_asleep()
		await way_out.call(&"slide_out")
		if trip != _trip: return
		is_travelling = false
	else:
		_break_off()
		_fall_asleep()
	left.emit(how)


func _break_off() -> void:
	_trip += 1
	_in_a_hurry = false
	is_travelling = false
	for w: Node in [way_in, way_out]: if w and w.has_method(&"stop"): w.call(&"stop")


func _wake_up() -> void:
	# The visitor of the night leaves when the cat goes down, and then nobody writes the page of this day. It opens when the cat is back and sees again.
	var visitor := VisitorNight.now
	if visitor and visitor.is_on():
		var page := func(_how: StringName) -> void:
			if is_instance_valid(visitor) and visitor.night >= 0: visitor._write_diary()
		left.connect(page, CONNECT_ONE_SHOT)
	_away.go()          # bank the last house run while the room is still the house
	inside = true
	visits += 1
	_in_a_hurry = false
	(World.cat as Cat).light_bones = maxf((World.cat as Cat).light_bones, SOFT_AIR)
	place.visible = true
	place.process_mode = Node.PROCESS_MODE_INHERIT
	if air and air.has_method(&"on"): air.call(&"on")
	things.take_out()
	for id in _order: if _parts[id].has_method(&"wake"): _parts[id].call(&"wake")
	_put_cat(HERE, EAST)


## The needs rest down here, but wool makes sparks: the zoomies are ready again after half a minute.
func _physics_process(dt: float) -> void:
	if inside and World.sim and World.state == &"playing": (World.cat as Cat).energy_burst = minf((World.cat as Cat).energy_burst + dt / 30.0, 1.0)


## Everything in the other order. The cat stands before the sofa afterwards.
func _fall_asleep() -> void:
	Bus.spells_end.emit(&"under")          # release Static Fur on this side of the door
	if Tricks.me: Tricks.me.run.finish()          # it belongs to this place as long as inside is true
	for i in range(_order.size() - 1, -1, -1): if _parts[_order[i]].has_method(&"sleep"): _parts[_order[i]].call(&"sleep")
	things.sweep()
	things.send_home()
	inside = false
	_put_cat(Away.DOOR, 0.0)
	things.put_away()
	if air and air.has_method(&"off"): air.call(&"off")
	place.visible = false
	place.process_mode = Node.PROCESS_MODE_DISABLED
	_away.back()


## The cat, with what it has in its mouth. The list of safe places of the cat is written anew, or it would be carried back into the other world.
func _put_cat(at: Vector3, to_yaw: float) -> void:
	var cat := World.cat as Cat
	var thing := cat.holding as Prop if is_instance_valid(cat.holding) else null
	cat.teleport(at, to_yaw)
	cat._safe.assign([cat.global_transform])
	things.follow(thing)
