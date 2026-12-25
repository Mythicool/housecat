class_name Visits
extends Node
## Somebody rings the bell: the plumber (Plumber) or the guest who is no cat person (Guest). One at a time. They come through the front door, Robin opens and says hello, coat or cap goes on the hook,
## then they do what they came for, and after a while they go again, whatever has happened. Nobody has a mind of the day here: orders and reactions only.
##   Visits.now.begin(&"plumber" or &"guest")   (kind, &"stay") without the way from the door, for tests, and (kind, &"there") already at work   leave()  soon, on their own feet    go_away(why)  at once, nothing is left behind    is_on()    who()
##   stage: "" nobody is there, bell, door, hook, stay, leave.      stay_left: seconds until they want to go home
## A day has one special event (Director): "plumber" or "guest" begins the visit. While somebody is there, Robin smiles and whispers (VisitRobin), and a crime that the visitor sees counts double (Mischief.witnesses).
## It costs nothing while nobody is there: no body, no tick.

signal beat                      ## every tick of a visit, for all that wait

const LAYER := 1 << 13           ## a picture layer of its own, see MoverLamps
const BELL := Vector3(1.40, 1.80, 4.90)
const OUTSIDE := Vector3(1.40, 0.0, 6.35)
const STEP := Vector3(1.40, 0.0, 5.62)          ## before the shut door
const INSIDE := Vector3(1.30, 0.0, 3.30)
const TO_GO := Vector3(1.46, 0.0, 4.02)         ## where one stands to open the door from inside
const HOOK := Vector3(2.205, 1.745, 2.10)       ## the middle hook in the hall (HallCoats)
const HOOK_SPOT := Vector3(1.70, 0.0, 2.10)
const OPEN := 87.0

static var now: Visits

var stage: StringName = &""
var kind: StringName = &""       ## plumber or guest
var he: Caller
var job: RefCounted              ## Plumber or Guest
var door: Door
var on_hook: MeshInstance3D      ## coat or cap
var time := 0.0                  ## seconds of this visit
var stay_left := 0.0
var greeted := false             ## Robin has opened
var visits := {}                 ## kind -> how many times in this life
var last_day := {}               ## kind -> day of the last visit
var hairs := 0                   ## tufts that Alex has found on the trousers in this life
var cost_usec := 0
var _run := 0
var _wall: StaticBody3D          ## the cat stays inside
var _shutting := false
var _next_shut := 0.0
var _smiles := 0


static func steps() -> Array:
	return [{"at": 753, "name": "Somebody is on the way", "run": func() -> void:
		if World.cat == null or World.props == null or World.house == null: return
		CallerBody.meshes()
		HumanMind.add_scene(&"caller_in", VisitRobin.let_in)
		HumanMind.add_scene(&"caller_bye", VisitRobin.bye)
		HumanMind.add_scene(&"caller_tea", VisitRobin.tea)
		World.stage.add_child(Visits.new())}]


func _init() -> void:
	name = "Visits"
	now = self


func _ready() -> void:
	process_physics_priority = 27
	set_physics_process(false)
	if World.sim:
		(World.sim as Sim).keepers["visits"] = self
		for k: StringName in [&"plumber", &"guest"]: (World.sim as Sim).director.can[k] = true
	Bus.event_started.connect(func(id: StringName) -> void: if id == &"plumber" or id == &"guest": begin(id))
	Bus.state_changed.connect(func(s: StringName) -> void: if s == &"title": go_away(&"title"))
	Bus.day_started.connect(func(_d: int) -> void: if is_on(): go_away(&"night"))


func _exit_tree() -> void:
	_finish()
	if now == self: now = null


func is_on() -> bool: return stage != &""
func who() -> StringName: return kind if is_on() else &""


## What the life of the cat remembers. Who is there in the middle of a visit is not kept: that day has had its visit.
func pack() -> Dictionary: return {"visits": visits.duplicate(), "last": last_day.duplicate(), "hairs": hairs}


func unpack(d: Dictionary) -> void:
	go_away(&"unpack")
	visits = {}
	last_day = {}
	for k: String in (d.get("visits", {}) as Dictionary): visits[StringName(k)] = int(d.visits[k])
	for k: String in (d.get("last", {}) as Dictionary): last_day[StringName(k)] = int(d.last[k])
	hairs = int(d.get("hairs", 0))


# =====================================================================  coming

func begin(what: StringName, from: StringName = &"bell") -> bool:
	if is_on() or World.house == null or not what in [&"plumber", &"guest"]: return false
	if door == null or not is_instance_valid(door): door = _find_door()
	_run += 1
	kind = what
	time = 0.0
	greeted = false
	visits[what] = int(visits.get(what, 0)) + 1
	last_day[what] = World.clock.day if World.clock else 0
	he = Caller.new()
	he.who = &"pat" if what == &"plumber" else &"alex"
	he.position = OUTSIDE
	World.stage.add_child(he)
	var r := World.human as Human
	if r and r.map: he.map = r.map
	else: he.learn_house()
	MoverLamps.add(he.body, LAYER, 0.9)
	job = Plumber.new(self) if what == &"plumber" else Guest.new(self)
	stay_left = float(job.STAY)
	Mischief.witnesses.append(_saw)
	if r and r.mind: r.mind.company = VisitRobin.before_guest
	stage = &"bell"
	set_physics_process(true)
	_visit(_run, from)
	return true


func _find_door() -> Door:
	var r := World.human as Human
	if r and r.doors.get(&"front"): return r.doors[&"front"]
	for d: Node in World.house.find_children("*", "Door", true, false): if (d as Door).title == &"front": return d as Door
	return null


## The whole visit, one step after the other. Every step looks whether this visit still goes on.
func _visit(r: int, from: StringName) -> void:
	job.prepare()
	if from == &"bell": await _come_in(r)
	else:
		greeted = true
		he.teleport(job.NEAR, 0.0)
		_hang()
		if from == &"there": job.at_once = true
	if r != _run: return
	stage = &"stay"
	await job.run(r)
	if r != _run: return
	stage = &"leave"
	await _go_home(r)
	if r == _run: _finish()


func _come_in(r: int) -> void:
	await walk(r, [STEP])
	if r != _run: return
	_ring()
	var mind := _mind()
	if mind: mind.want(&"caller_in", mind.STERN, self, 60.0)
	await until(r, func() -> bool: return greeted, 26.0 if mind else 1.2)
	if r != _run: return
	if not greeted:                              # nobody comes. Once more, and then: "It is open!"
		_ring()
		await until(r, func() -> bool: return greeted, 14.0 if mind else 0.6)
		if r != _run: return
		if not greeted:
			he.say(job.LINES.nobody, &"calm")
			await wait(r, 1.0)
			if r != _run: return
			open_door()
	stage = &"door"
	await until(r, func() -> bool: return door == null or door.angle > deg_to_rad(OPEN - 14.0), 5.0)
	if r != _run: return
	he.look(_eyes_of_robin())
	he.mood(&"happy" if kind == &"plumber" else &"rest")
	he.say(_one(job.LINES.hello), &"happy" if kind == &"plumber" else &"calm")
	await walk(r, [Vector3(STEP.x - 0.04, 0.0, 4.5), INSIDE])
	if r != _run: return
	shut_door()
	stage = &"hook"
	he.look(null)
	await _to_hook(r, true)


func _ring() -> void:
	Sfx.play(&"doorbell", BELL)
	World.noise(BELL, 0.45, &"doorbell", he)


# =====================================================================  the door

func open_door() -> void:
	greeted = true
	_shutting = false
	if door:
		door.open_to(OPEN, 1.7)
		Sfx.play(&"door_latch", door.global_position)
		Sfx.play(&"wind_gust", Vector3(1.4, 1.0, 5.0), -6.0)
	if _wall: return
	_wall = Kit.solid(self, Vector3(1.2, 2.2, 0.06), Vector3(1.4, 1.1, 5.10), &"glass", null, World.L_FURNITURE)


func shut_door() -> void:
	_shutting = true
	_next_shut = 0.0


func _tend_door(dt: float) -> void:
	if not _shutting: return
	_next_shut -= dt
	if _next_shut <= 0.0:                        # a cat in the way: again and again, gently
		_next_shut = 2.0
		if door: door.close()
	if door and door.angle > 0.03: return
	_shutting = false
	if _wall: _wall.queue_free()
	_wall = null


# =====================================================================  coat and cap

func _to_hook(r: int, up: bool) -> void:
	await order(r, he.go_to.bind(Transform3D(Basis(Vector3.UP, -PI * 0.5), HOOK_SPOT)), 16.0)
	if r != _run: return
	he.look(HOOK)
	he.reach("r", HOOK + Vector3(-0.05, 0.0, 0.0), &"ahead")
	await wait(r, 0.75)
	if r != _run: return
	Sfx.play(&"cloth", HOOK, 2.0)
	if up: _hang()
	else: _unhang()
	await wait(r, 0.35)
	if r != _run: return
	he.let_go("r")
	he.look(null)


func _hang() -> void:
	var b := he.looks()
	on_hook = MeshInstance3D.new()
	on_hook.name = "OnTheHook"
	if he.who == &"pat":
		b.capped = false
		on_hook.mesh = CallerBody.meshes().pat_cap
		# the middle of the cap in the rest pose lies at (0, 1.68, -0.02): it hangs by its lining, the peak down
		var turn := Basis(Vector3.UP, -PI * 0.5) * Basis(Vector3.RIGHT, -1.15)
		on_hook.transform = Transform3D(turn, HOOK + Vector3(-0.065, -0.030, 0.0)) * Transform3D(Basis.IDENTITY, -Vector3(0.0, 1.685, -0.010))
		on_hook.material_override = CallerBody.cloth_mat()
		(on_hook.material_override as ShaderMaterial).set_shader_parameter("still", true)
	else:
		b.coated = false
		on_hook.mesh = _coat_mesh()
		on_hook.position = HOOK
	World.stage.add_child(on_hook)


func _unhang() -> void:
	if is_instance_valid(on_hook): on_hook.queue_free()
	on_hook = null
	if is_instance_valid(he):
		if he.who == &"pat": he.looks().capped = true
		else: he.looks().coated = true


static var _coat: ArrayMesh

## A long coat of camel wool that hangs by its loop. Its origin is the hook, it hangs in front of what hangs there already.
static func _coat_mesh() -> ArrayMesh:
	if _coat: return _coat
	var k := Kit.new()
	var mat := Mats.of("cotton", Color(0.60, 0.405, 0.235))
	var dark := Mats.of("cotton", Color(0.46, 0.300, 0.170))
	var long := 1.02
	var turn := Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-0.125, 0.0, 0.0))
	k.sheet(44, 24, func(u: float, v: float) -> Vector3:
		var a := TAU * u
		var wide := lerpf(0.165, 0.195, v) * lerpf(0.70, 1.0, minf(v * 8.0, 1.0))
		var fold := (0.005 + 0.011 * v) * sin(a * 6.0 + v * 1.1)
		return Vector3(cos(a) * (wide + fold), -0.055 - v * long - 0.030 * absf(cos(a)) + 0.010 * v * sin(a * 2.0), sin(a) * (0.050 + fold)), turn, mat, Vector2(0.8, long), 0.004)
	for s: float in [-1.0, 1.0]:
		k.tube([Vector3(s * 0.115, -0.085, 0.0), Vector3(s * 0.195, -0.235, -0.012), Vector3(s * 0.215, -0.500, 0.012), Vector3(s * 0.190, -0.675, 0.026)], [0.050, 0.060, 0.052, 0.050], turn, mat, true, 0, 14)
		k.sheet(6, 12, func(u: float, v: float) -> Vector3:         # lapels
			return Vector3(s * (0.012 + u * lerpf(0.085, 0.018, v)), -0.060 - v * 0.42, -0.056 - 0.010 * sin(u * PI)), turn, dark, Vector2(0.09, 0.42), 0.004)
	k.tube([Vector3(-0.020, -0.052, 0.0), Vector3(0.0, 0.004, 0.0), Vector3(0.020, -0.052, 0.0)], 0.0030, turn, dark, false, 1, 6)
	for i in 3: k.sphere(Vector3(0.011, 0.011, 0.004), turn * Vector3(0.022, -0.50 - i * 0.13, -0.060), Mats.plain(Color(0.16, 0.10, 0.06), 0.4), 12)
	_coat = k.mesh()
	return _coat


# =====================================================================  going

func leave() -> void: stay_left = 0.0


func _go_home(r: int) -> void:
	he.look(null)
	he.moves().stiff = 0.0
	await _to_hook(r, false)
	if r != _run: return
	var mind := _mind()
	if mind and not mind.acts.asleep(): mind.want(&"caller_bye", mind.REACT, self, 12.0)
	await order(r, he.go_to.bind(Transform3D(Basis(Vector3.UP, PI), TO_GO)), 18.0)
	if r != _run: return
	he.say(_one(job.LINES.bye), &"happy" if kind == &"plumber" else &"calm")
	he.reach("r", Vector3(1.80, 1.0, 4.90), &"ahead")
	await wait(r, 0.9)
	if r != _run: return
	open_door()
	he.let_go("r")
	await walk(r, [Vector3(1.62, 0.0, 3.85)])    # the leaf needs room
	if r != _run: return
	await until(r, func() -> bool: return door == null or door.angle > deg_to_rad(OPEN - 16.0), 4.0)
	if r != _run: return
	await walk(r, [Vector3(1.42, 0.0, 4.6), STEP])
	if r != _run: return
	shut_door()
	await walk(r, [OUTSIDE])
	await until(r, func() -> bool: return not _shutting, 12.0)


## Broken off: a new life, the title, midnight. Nothing is left behind but what the cat has done.
func go_away(_why: StringName = &"") -> void:
	if is_on(): _finish()


func _finish() -> void:
	if stage == &"": return
	_run += 1
	stage = &""
	if job and job.has_method(&"clean"): job.clean()
	job = null
	if is_instance_valid(he):
		for i in 2: if he.hands.held[i]: he.drop_now(i)
		he.hush_up()
		he._cat_off_lap()
		he.queue_free()
	he = null
	if is_instance_valid(on_hook): on_hook.queue_free()
	on_hook = null
	if door: door.close()                        # it may have begun to open in this moment
	_shutting = false
	if _wall: _wall.queue_free()
	_wall = null
	Mischief.witnesses.erase(_saw)
	var m := _mind()
	if m: m.company = Callable()
	set_physics_process(false)
	beat.emit()                                  # everything that waits comes to its end now


# =====================================================================  every tick

func _physics_process(dt: float) -> void:
	var t0 := Time.get_ticks_usec()
	time += dt
	_tend_door(dt)
	if stage == &"stay":
		stay_left -= dt
		job.tick(dt)
	beat.emit()
	cost_usec = Time.get_ticks_usec() - t0


## Would the visitor have seen that?
func _saw(what: Node3D) -> bool:
	if not is_instance_valid(he) or what == null or stage in [&"bell", &""]: return false
	if job is Plumber and (job as Plumber).under: return what.global_position.distance_to(he.global_position) < 1.6 and what.global_position.y < 0.7
	return Plan.room_at(what.global_position) == Plan.room_at(he.global_position) or he.sees(what, 8.0) or he.sees(World.cat, 8.0)          # who looks away hears it all the same


# =====================================================================  helpers for this and for the jobs

func alive(r: int) -> bool: return r == _run


func wait(r: int, seconds: float) -> bool:
	var end := time + seconds
	while r == _run and time < end: await beat
	return r == _run


## True as soon as the test is true. False: too late, or the visit is over.
func until(r: int, test: Callable, longest: float) -> bool:
	var end := time + longest
	while r == _run and time < end:
		if test.call(): return true
		await beat
	return false


## Gives an order to the body and waits until it is done. False: there was no way, it took too long, or the visit is over.
func order(r: int, give: Callable, longest := 30.0) -> bool:
	if r != _run: return false
	var state := [0]
	var body := he
	var good := func(_o: StringName) -> void: state[0] = 1
	var bad := func(_o: StringName) -> void: state[0] = 2
	body.finished.connect(good)
	body.lost.connect(bad)
	give.call()
	var end := time + longest
	while r == _run and state[0] == 0 and time < end: await beat
	if is_instance_valid(body):
		body.finished.disconnect(good)
		body.lost.disconnect(bad)
	return r == _run and state[0] == 1


func walk(r: int, points: Array, how: StringName = &"walk", longest := 14.0) -> bool: return await order(r, he.walk.bind(points, how), longest)


## Says a line and waits until it is said.
func talk(r: int, line: String, how: StringName = &"calm", after := 0.25) -> bool: return await wait(r, he.say(line, how) + after)


func _mind() -> HumanMind:
	var h := World.human as Human
	return h.mind if h else null


func _eyes_of_robin() -> Variant:
	var h := World.human as Human
	return h.motion.head_at() if h and h.global_position.distance_to(he.global_position) < 4.0 else null


## One of a list, never the same twice in a row.
var _said := ""
func _one(list: Array) -> String:
	var free := list.filter(func(l: String) -> bool: return l != _said)
	_said = free.pick_random() if not free.is_empty() else list[0]
	return _said


func trick(id: StringName, words: String, points: int, at: Vector3) -> void:
	Bus.trick.emit(id, words, points, at)
