class_name MindEvents
extends RefCounted
## The special days that Robin acts: bath day, the box of the vet, baking. Director sends Bus.event_started, HumanMind plays the scene of that name from here.
##   bath_day   Robin runs the tub, looks for the cat and washes it. A wet cat drips, and dries in two minutes
##   vet        the box with the door stands in the hall. Robin hunts the cat until the hour is over. A cat that is not found has won
##   baking     bread to cool and a bowl of dough on the counter, and one very clear look

const TUB := Vector3(0.86, 0.22, -4.20)
const BESIDE_TUB := Vector3(1.52, 0.0, -4.0)
const BOX := Vector3(1.95, 0.0, 1.55)
const ALL: Array[StringName] = [&"bath_day", &"vet", &"baking"]

var mind: HumanMind
var human: Human
var wet := 0.0                   ## of the cat, 0 .. 1
var carrier: Node3D
var caught := {}                 ## event -> true: the cat did not get away, for the diary and the tests
var _drip := 0.0
var _baked: Array = []


func _init(of: HumanMind) -> void:
	mind = of
	human = of.human
	if World.sim: for id in ALL: World.sim.director.can[id] = true
	Bus.event_started.connect(_begins)
	Bus.event_ended.connect(_ends)


func cat() -> Cat: return World.cat as Cat


func _begins(id: StringName) -> void:
	if not id in ALL: return
	caught.erase(id)
	if id == &"vet": _place_carrier()
	var c := cat()
	if id != &"baking" and c and c.pose == &"sleep":            # nobody sleeps through this
		if c.acts.verb != &"": c.acts.stop()
		c.acts.rest = &"loaf"
	mind.want(id, mind.STERN, id, 60.0)


func _ends(id: StringName) -> void:
	if id != &"vet" or carrier == null: return
	if not caught.has(&"vet"):
		Bus.mischief.emit(&"vet_escape", cat(), 45, cat().global_position)
		if mind.scene and mind.scene.id == &"vet":
			mind._cancel()
			human.stop()
			human.hands.free_cat()                       # the cat was already on the arm
		mind.speak(&"vet_off")
	carrier.queue_free()
	carrier = null


## A wet cat drips on everything that is dry, and dries slowly. Five times a second.
func tick(dt: float) -> void:
	if wet <= 0.0: return
	var c := cat()
	if c == null: return
	var in_tub := _in_tub(c)
	if not in_tub: wet = maxf(wet - dt / 110.0, 0.0)
	var b := c.get_meta("body") as CatBody if c.has_meta("body") else null
	if b: b.wet = wet
	_drip -= dt
	if in_tub or _drip > 0.0 or wet < 0.35 or absf(c.speed) < 0.2: return
	_drip = 1.6
	Spills.pour(&"water", c.global_position + Vector3.UP * 0.05, 0.012, Vector3.ZERO, true)


func _in_tub(c: Cat) -> bool: return absf(c.global_position.x - TUB.x) < 0.36 and absf(c.global_position.z + 4.11) < 0.82 and c.global_position.y > 0.12 and c.global_position.y < 0.55


# =====================================================================  bath day

func bath_day(s: MindScene) -> void:
	s.most = 130.0
	await s.empty_hands()
	await s.go(BESIDE_TUB)
	s.look(TUB)
	s.sound(&"tap_run", TUB + Vector3.UP * 0.4)
	await s.say(&"bath_fill", false)
	await s.wait(3.5)
	if not await _catch(s, 3):
		if not s.over: await s.say(&"bath_off")
		return
	caught[&"bath_day"] = true
	await s.go(BESIDE_TUB)
	s.tell(&"put_down")
	await s.order(human.put_cat.bind(TUB), 14.0)
	if s.over or not _in_tub(cat()): return
	Bus.thought.emit("WET. It is WET. The betrayal is complete.", 4.0)
	Sfx.play(&"splash", TUB)
	s.say(&"bath_wash", false)
	human.play(&"wipe", TUB + Vector3.UP * 0.12)
	var end := mind.time + 9.0
	while not s.over and mind.time < end and _in_tub(cat()):
		wet = minf(wet + 0.2, 1.0)
		if randf() < 0.4: s.sound(&"splash", TUB, -6.0)
		if World.sim: World.sim.needs.add(&"coat", -0.12)
		await s.wait(0.6)
	wet = maxf(wet, 0.6)
	if s.over: return
	human.stop_play()
	if not _in_tub(cat()):
		Bus.mischief.emit(&"wet_escape", cat(), 20, cat().global_position)
		s.tell(&"laugh")
		await s.play(&"laugh", 2.2)
		await s.say(&"bath_run")
	else:
		mind.gain(0.08)
		await s.say(&"bath_done")


## Robin goes after the cat and picks it up. False: it was faster, too often.
func _catch(s: MindScene, tries: int) -> bool:
	for i in tries:
		if s.over: return false
		var c := cat()
		s.look(c)
		s.say(&"catch", false)
		await s.near(c.global_position, 0.8)
		if s.over: return false
		if c.is_hidden() or c.global_position.y > 1.5 or c.global_position.distance_to(human.global_position) > 2.6 and not mind.senses.seen:
			await mind.acts._look_round(s, human.global_position + human.global_basis * Vector3(0, 0.2, -1.2))
			await s.say(&"catch_lost")
			continue
		if await s.order(human.take_cat, 11.0) and human.hands.cat_on_arm:
			s.tell(&"pick_up")
			return true
		await s.wait(0.4)
	return false


# =====================================================================  the vet

func _place_carrier() -> void:
	if carrier: return
	var k := Kit.new()
	var shell := Mats.of(&"plastic", Color(0.42, 0.50, 0.55))
	var pale := Mats.of(&"plastic", Color(0.80, 0.80, 0.77))
	var wire := Mats.of(&"brushed_metal")
	k.box(Vector3(0.34, 0.025, 0.50), Kit.put(0, 0.0125, 0), shell, 0.006)
	k.box(Vector3(0.34, 0.025, 0.50), Kit.put(0, 0.3375, 0), pale, 0.010)
	for x: float in [-1.0, 1.0]:
		k.box(Vector3(0.022, 0.17, 0.50), Kit.put(x * 0.159, 0.11, 0), shell, 0.005)
		k.box(Vector3(0.022, 0.05, 0.50), Kit.put(x * 0.159, 0.305, 0), pale, 0.005)
		for i in 7: k.box(Vector3(0.016, 0.09, 0.022), Kit.put(x * 0.159, 0.238, -0.225 + i * 0.075), pale, 0.003)
	k.box(Vector3(0.30, 0.31, 0.022), Kit.put(0, 0.175, 0.239), shell, 0.005)
	k.tube([Vector3(0, 0.35, -0.09), Vector3(0, 0.385, -0.06), Vector3(0, 0.385, 0.06), Vector3(0, 0.35, 0.09)], 0.011, Kit.HERE, shell)
	# the door stands open. It knows what it is for
	var hinge := Transform3D(Basis(Vector3.UP, 1.9), Vector3(-0.15, 0.175, -0.25))
	for i in 7: k.tube([Vector3(0.02 + i * 0.043, -0.135, 0), Vector3(0.02 + i * 0.043, 0.135, 0)], 0.0025, hinge, wire)
	for y: float in [-0.135, 0.0, 0.135]: k.tube([Vector3(0.02, y, 0), Vector3(0.278, y, 0)], 0.0032, hinge, wire)
	carrier = Node3D.new()
	carrier.name = "Carrier"
	World.stage.add_child(carrier)
	carrier.global_transform = Transform3D(Basis(Vector3.UP, PI * 0.5), BOX)
	k.build(carrier, "Look")
	for y: float in [0.0125, 0.3375]: Kit.solid(carrier, Vector3(0.34, 0.025, 0.50), Kit.put(0, y, 0), &"plastic")
	for x: float in [-1.0, 1.0]: Kit.solid(carrier, Vector3(0.022, 0.30, 0.50), Kit.put(x * 0.159, 0.175, 0), &"plastic")
	Kit.solid(carrier, Vector3(0.30, 0.30, 0.022), Kit.put(0, 0.175, 0.239), &"plastic")


func vet(s: MindScene) -> void:
	s.most = 150.0
	await s.empty_hands()
	await s.go(BOX + Vector3(-0.85, 0.0, 0.0))
	s.look(BOX)
	await s.say(&"vet")
	await s.wait(0.8)
	if not await _catch(s, 5):
		if not s.over:
			await s.play(&"hips", 2.5)
			await s.say(&"vet_off")
		return
	await s.go(BOX + Vector3(-0.85, 0.0, 0.0))
	if s.over or carrier == null: return
	caught[&"vet"] = true
	await _away()
	mind.gain(0.10)
	if not s.over: await s.say(&"vet_back")


## The rest is dark, and nobody talks about it.
func _away() -> void:
	var c := cat()
	var eyes: Eyelids = World.ui.eyes if World.ui else null
	c.locked = true
	if eyes: await eyes.shut(0.9)
	while World.state == &"paused": await human.get_tree().process_frame       # nobody goes away while the game rests
	Sfx.play(&"front_door", BOX)
	await human.get_tree().create_timer(1.6, false).timeout
	human.hands.free_cat()
	c.teleport(BOX + Vector3(-0.62, 0.01, 0.0), PI * 0.5)
	World.clock.set_time(World.clock.hour + 1.5)
	if World.sim: for n: StringName in [&"coat", &"claws"]: World.sim.needs.add(n, -0.6)
	c.locked = false
	if eyes: eyes.open(1.6)
	Bus.thought.emit("You do not talk about what happened there. The hands were cold.", 6.0)


# =====================================================================  baking

func baking(s: MindScene) -> void:
	s.most = 120.0
	await s.empty_hands()
	await s.use(&"counter")
	await s.say(&"bake", false)
	for i in 4:
		human.play(&"stir", human.global_transform * Vector3(0.05, 0.98, -0.42))
		s.sound(&"stir", human.global_transform * Vector3(0, 0.95, -0.4))
		await s.wait(2.2)
	if s.over: return
	human.stop_play()
	_lay_out()
	s.sound(&"oven_shut", human.global_transform * Vector3(0, 0.6, -0.5))
	Bus.thought.emit("Butter. The whole counter breathes butter.", 5.0)
	await s.wait(1.0)
	s.look(cat())
	human.reach("r", human.global_transform * Vector3(0.25, 1.35, -0.45), &"ahead")
	await s.say(&"bake_warn")
	if not s.over: human.let_go("r")


## Slices to cool in a row at the edge, and what is left of the dough.
func _lay_out() -> void:
	for p: Variant in _baked:
		if not is_instance_valid(p) or p.carried: continue
		Props.all.erase(p)
		p.queue_free()
	_baked.clear()
	var ahead := human.global_transform
	for i in 5:
		var at := ahead * Vector3(-0.42 + i * 0.13, 1.2, -0.38)
		var top := World.ray(at, at + Vector3.DOWN * 0.6, World.L_WORLD | World.L_FURNITURE | World.L_PROPS)
		if top.is_empty() or top.collider is Prop: continue
		if i < 4: _baked.append(Props.make(&"bread", Transform3D(Basis(Vector3.UP, i * 0.7), top.position + Vector3.UP * 0.004), {"title": "fresh bread"}))
		else: _baked.append(Props.make(&"bowl", Transform3D(Basis.IDENTITY, top.position + Vector3.UP * 0.004), {"holds": "egg", "title": "bowl of dough"}))
