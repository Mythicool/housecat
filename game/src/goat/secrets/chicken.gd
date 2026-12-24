class_name RoastChicken
extends Node
## A whole golden roast chicken, nearly as big as the cat. By day it lies in the refrigerator, on two of three evenings in its dish on the counter. Whoever runs off with it in the mouth is slow, holds the head high,
## loses fat every 1.2 metres, and has Robin behind. Under a sofa or in a box it is won, and the bones are found the next day. Let go, and Robin saves it, blows on it, and puts it back into the dish.
##   RoastChicken.now.bird   stage: fridge counter taken eaten   pull() out of the refrigerator   won, slips

const SHELF := Vector3(0.03, 0.4760, 0.315)               ## in the refrigerator, see KitchenMachines
const DISH := Vector3(-3.58, 0.0, -4.63)                  ## on the counter
const SLOW := 0.6
const FAT := 1.2                 ## metres from one spot to the next
const SPOTS := 14
const HIDE := 0.7                ## seconds under something, and it is won
const WORDS := ["The CHICKEN!", "Not the CHICKEN!", "My CHICKEN! Smokey!"]
const SAVED := [["worried", "Five seconds. That was five seconds."], ["calm", "Nobody saw that. It is fine. It is fine."], ["busy", "A little hair. That is... seasoning."]]
const SANDWICH := [["sad", "So. A sandwich, then."], ["sad", "Bread with bread. My favourite."], ["sigh", "Somebody in this house had a very good dinner."]]
const BONES := [["surprised", "So this is where it went."], ["sigh", "All of it. You ate all of it."]]

static var now: RoastChicken

var bird: Prop
var stage: StringName = &"none"
var won := 0
var slips := 0
var held := false                ## the cat has it in its mouth
var _dish: Node3D
var _held_for := 0.0
var _hidden := 0.0
var _gone := Vector3.ZERO
var _way := 0.0
var _spots: Array = []           ## [Puddle, is it slippery for Robin]
var _count := 0
var _shout := -1.0               ## seconds until the chase begins, -1: nobody has shouted
var _rest := 0.0                 ## seconds until Robin shouts again
var _lying := 0.0
var _eaten_day := 0
var _bones: Prop
var _bones_day := 0
var _fast := false
var _blow := 0
var _fresh := 0.0                ## seconds until somebody looks if a new bird can be put there
var _slip_wait := 0.0
var _drag := -1.0                ## seconds since the paw pulls at it


static func steps() -> Array:
	return [{"at": 744, "name": "Roasting a chicken", "run": func() -> void:
		if World.cat == null or World.props == null or Secrets.me == null or World.house == null or World.house.get_node_or_null(^"Kitchen") == null: return
		HumanMind.add_scene(&"chicken_saved", saved_scene)
		HumanMind.add_scene(&"chicken_sandwich", sandwich_scene)
		HumanMind.add_scene(&"chicken_bones", bones_scene)
		Secrets.me.add_child(RoastChicken.new())}]


func _init() -> void:
	name = "Chicken"
	now = self


func _ready() -> void:
	process_physics_priority = 22
	_dish = Node3D.new()
	World.house.get_node(^"Kitchen").add_child(_dish)
	_dish.global_position = Vector3(DISH.x, KitchenParts.TOP, DISH.z)
	var k := Kit.new()
	var enamel := Mats.of("gloss", Color(0.13, 0.22, 0.34))
	for r: Array in [[0.0, 0.0]]: k.slab(Vector3(0.40, 0.006, 0.27), 0.05, Vector3(0, 0.004, 0), enamel)
	var rim := Kit.round_rect(0.41, 0.28, 0.055, 6)
	var ring := []
	for p: Vector2 in rim: ring.append(Vector3(p.x, 0.045, p.y))
	ring.append(ring[0])
	k.tube(ring, 0.0045, Kit.HERE, Mats.of("gloss", Color(0.93, 0.92, 0.88)), false, 0, 8)
	var low := Kit.round_rect(0.385, 0.255, 0.05, 6)
	k.sheet(low.size(), 1, func(u: float, v: float) -> Vector3:
		var i := int(roundf(u * low.size())) % low.size()
		var a: Vector2 = (low[i] as Vector2).lerp(rim[i], 1.0 - v)
		return Vector3(a.x, lerpf(0.045, 0.004, v), a.y), Kit.HERE, enamel, Vector2(1.2, 0.05), 0.003)
	k.build(_dish, "Dish")
	_dish.visible = false
	var door := World.house.find_child("FridgeDoor", true, false) as Leaf
	var use := PawUse.add(World.house, World.house.global_transform.affine_inverse() * (KitchenMachines.FRIDGE * Vector3(SHELF.x, SHELF.y + 0.03, 0.54)), 0.24, func() -> String:
		return "Pull out the chicken" if stage == &"fridge" and is_instance_valid(bird) and (door == null or door.amount > 0.35) else "", func(_at: Vector3) -> void: pull())
	use.far = 0.62
	use.low = 0.05
	use.high = 0.75
	use.rank = 1.8
	Bus.hour_passed.connect(func(h: int, _d: int) -> void:
		if h == 17 and World.clock.day % 3 != 0: _move(&"counter")
		elif h == 21: _move(&"fridge"))
	Bus.morning.connect(func(_d: int) -> void: _dish_empty(false))
	Bus.event_started.connect(func(id: StringName) -> void: if id == &"dinner" and _eaten_day == World.clock.day: _want(&"chicken_sandwich", HumanMind.REACT))
	Secrets.keep("chicken", self)
	cook(&"fridge")


func _exit_tree() -> void:
	if now == self: now = null
	if _fast: Music.wild = -1.0


func _day() -> int: return World.clock.day if World.clock else 1


# =====================================================================  where it is

func cook(where: StringName) -> void:
	_drag = -1.0
	if is_instance_valid(bird): bird.queue_free()
	bird = Props.make(&"roast_chicken", _place(where), {"title": "roast chicken", "hanging": true})
	bird.home = _place(&"counter")
	stage = where
	_dish.visible = where == &"counter"


func _place(where: StringName) -> Transform3D:
	if where == &"counter": return Transform3D(Basis(Vector3.UP, 0.12) * Basis(Vector3.UP, PI * 0.5), Vector3(DISH.x, KitchenParts.TOP + 0.010, DISH.z))
	return KitchenMachines.FRIDGE * Transform3D(Basis(Vector3.UP, PI + 0.1), SHELF)


func _dish_empty(yes: bool) -> void: _dish.visible = yes or stage == &"counter"


## Robin takes it out, or puts it back. Only when nobody looks and nobody has touched it.
func _move(to: StringName) -> void:
	if not stage in [&"fridge", &"counter"] or stage == to or not is_instance_valid(bird) or not bird.freeze or bird.carried: return
	if Toys.is_seen(bird.global_position) or Toys.is_seen(_place(to).origin): return
	cook(to)


## The paw drags it over the edge of the shelf.
func pull() -> void:
	if stage != &"fridge" or not is_instance_valid(bird): return
	stage = &"taken"
	bird.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	if bird.claim(&"chicken"): _drag = 0.0
	Sfx.play(&"paw", bird.global_position, 6.0)
	Sfx.play(&"spill", bird.global_position, -6.0)
	World.noise(bird.global_position, 0.3, &"rattle", bird)


## One jerk, and it hangs over the edge. Then it falls.
func _pull_on(dt: float) -> void:
	_drag += dt
	var from := _place(&"fridge")
	var out := KitchenMachines.FRIDGE.basis.z
	var share := smoothstep(0.0, 0.24, _drag)
	bird.global_transform = Transform3D(from.basis, from.origin + out * 0.31 * share + Vector3.UP * (0.012 * share))
	if _drag < 0.24: return
	_drag = -1.0
	bird.unclaim(&"chicken")
	bird.freeze = false
	bird.touch(&"cat")
	bird.linear_velocity = out * 0.9 + Vector3.UP * 0.3
	bird.angular_velocity = KitchenMachines.FRIDGE.basis.x * 2.0


# =====================================================================  the run

func _physics_process(dt: float) -> void:
	var cat := World.cat as Cat
	_rest -= dt
	_slip_wait -= dt
	if not is_instance_valid(bird) or bird.is_broken:
		if held: _let_go(cat)
		_new_one(dt)
		_see_bones(dt)
		return
	if _drag >= 0.0:
		_pull_on(dt)
		return
	var has := cat.holding == bird
	if has and not held: _run_off(cat)
	elif not has and held: _let_go(cat)
	if held: _run(cat, dt)
	elif stage == &"taken" or stage == &"counter" and not bird.freeze: _lies(dt)
	_robin_slips()


func _run_off(cat: Cat) -> void:
	held = true
	_held_for = 0.0
	_hidden = 0.0
	_way = 0.0
	_gone = cat.global_position
	if stage == &"counter": _dish_empty(true)
	stage = &"taken"
	cat.pace_by(&"chicken", SLOW)
	Sfx.play(&"meow_growl", cat.global_position, 4.0, 1.2)
	World.noise(cat.global_position, 0.4, &"rattle", bird)


func _let_go(cat: Cat) -> void:
	held = false
	_shout = -1.0
	_lying = 0.0
	if cat:
		cat.pace_by(&"chicken", 1.0)
		if cat.attention is Vector3: cat.attention = null
	_music(false)


func _music(on: bool) -> void:
	if on == _fast: return
	_fast = on
	Music.wild = 1.0 if on else -1.0


func _run(cat: Cat, dt: float) -> void:
	_held_for += dt
	cat.attention = cat.global_position + cat.ahead() * 1.2 + Vector3.UP * 0.62          # the head high, or it drags along the ground
	var step := Vector2(cat.global_position.x - _gone.x, cat.global_position.z - _gone.z).length()
	_gone = cat.global_position
	if cat.mode == Cat.Mode.GROUND and step < 0.3: _way += step
	if _way > FAT:
		_way = 0.0
		_drip(cat)
	# Robin
	var r := World.human as Human
	if r and r.mind and not r.motion.face.asleep:
		var chases: bool = r.mind.scene != null and r.mind.scene.id == &"chase"
		_music(chases)
		if _shout > 0.0:
			_shout -= dt
			if _shout <= 0.0:
				_rest = 32.0
				r.mind.want(&"chase", HumanMind.STERN, bird, 6.0)
		elif not chases and _rest <= 0.0 and r.mind.slapstick.chased == null and (_held_for > 2.4 or r.sees(cat)):
			_shout = 0.8
			_rest = 32.0
			Sfx.play(&"gasp", r.motion.head_at())
			r.look(cat)
			r.say(String(WORDS[_count % WORDS.size()]).replace("Smokey", str(Cfg.v("game/cat_name"))), &"surprised")
			_count += 1
	# under the sofa, or in a box
	var safe := cat.is_hidden() or _in_box(cat)
	_hidden = _hidden + dt if safe and absf(cat.speed) < 0.5 else maxf(_hidden - dt, 0.0)
	if _hidden > HIDE and not cat.is_busy(): _win(cat)


func _in_box(cat: Cat) -> bool:
	for s in Sled.all: if is_instance_valid(s) and s.holds(cat): return true
	return cat.floor_body is Prop and (cat.floor_body as Prop).kind == &"open_parcel"


## A spot of fat on the floor. Every second one is really slippery.
func _drip(cat: Cat) -> void:
	var at := cat.global_transform * Vector3(0.05, 0.0, -0.16)
	var h := World.ray(at + Vector3.UP * 0.15, at + Vector3.DOWN * 0.3)
	if h.is_empty(): return
	var p := Puddle.new()
	p.kind = &"honey"
	World.props.add_child(p)
	p.begin(h.position, World.surface(h.collider))
	p._mat.set_shader_parameter("liquid", Color(0.74, 0.46, 0.09))
	p._mat.set_shader_parameter("murk", 0.35)
	p.wet(0.01)
	p.add(h.position, 0.055, 0.0)
	for i in 3: p.add((h.position as Vector3) + Vector3(randf_range(-0.07, 0.07), 0, randf_range(-0.07, 0.07)), randf_range(0.014, 0.030), randf() * 0.2)
	_spots.append([p, _spots.size() % 2 == 1])
	Sfx.play(&"drop", h.position, -2.0)
	if _spots.size() > SPOTS:
		var old: Variant = (_spots.pop_front() as Array)[0]
		if is_instance_valid(old): (old as Node).queue_free()


func _robin_slips() -> void:
	var r := World.human as Human
	if r == null or _spots.is_empty() or r.speed < 0.6 or _slip_wait > 0.0: return
	for s: Array in _spots:
		if not s[1] or not is_instance_valid(s[0]): continue
		var off: Vector3 = (s[0] as Node3D).global_position - r.global_position
		if absf(off.y) > 0.2 or Vector2(off.x, off.z).length() > 0.34: continue
		r.fall._last_at = minf(r.fall._last_at, r.fall.time - HumanFall.PAUSE - 1.0)          # a real floor does not wait twelve seconds
		_slip_wait = 1.0
		if r.slip(&"puddle"):
			slips += 1
			s[1] = false
			_slip_wait = 5.0
		return


# =====================================================================  how it ends

class Dinner extends Interact:
	var of: RoastChicken
	var _crunch := 0.0
	var _over := false

	func _init(c: RoastChicken, cat: Cat) -> void:
		super()
		of = c
		verb = &"eat"
		spot = cat.global_transform
		mouth = cat.global_transform * Vector3(0, 0.06, -0.26)

	func tick(cat: Cat, dt: float) -> bool:
		time += dt
		_crunch -= dt
		if _crunch < 0.0:
			_crunch = randf_range(0.16, 0.30)
			Sfx.play([&"crunch", &"chew", &"chew"].pick_random(), cat.global_position, 5.0, 0.9)
		of.shrink(time / 3.2)
		return time < 3.2

	func end(_cat: Cat) -> void: finish()
	func cancel(_cat: Cat) -> void: finish()

	func finish() -> void:
		if _over: return
		_over = true
		if is_instance_valid(of): of.eaten()
		queue_free()


func _win(cat: Cat) -> void:
	won += 1
	var at := cat.global_transform * Vector3(0, 0.0, -0.25)
	(cat.get_node(^"Mouth") as CatMouth).drop()
	_let_go(cat)
	stage = &"eaten"
	_eaten_day = _day()
	if bird.claim(&"chicken"):
		bird.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
		bird.freeze = true
		bird.collision_layer = 0
		bird.collision_mask = 0
		bird.global_transform = Transform3D(Basis(Vector3.UP, cat.yaw + 0.6), at + Vector3.UP * 0.004)
	Secrets.find("chicken", at)
	Toys.trick(&"chicken", "Dinner for one", 150, at)
	Bus.mischief.emit(&"chicken", bird, 60, at)
	if World.sim and World.sim.has_method(&"take"): World.sim.call(&"take", &"food", 1.0)
	var d := Dinner.new(self, cat)
	World.stage.add_child(d)
	d.global_position = at
	if not cat.do_verb(&"eat", d): d.finish()


func shrink(share: float) -> void:
	if not is_instance_valid(bird): return
	for c in bird.get_children(): if c is MeshInstance3D: (c as MeshInstance3D).scale = bird.look.fit * lerpf(1.0, 0.45, clampf(share, 0.0, 1.0))


## Only bones are left. Robin still looks at the place for a moment, so the thing goes a little later.
func eaten() -> void:
	if not is_instance_valid(bird) or bird.is_broken: return
	var at := bird.global_position
	var old := bird
	bird = null
	old.unclaim(&"chicken")
	old.is_broken = true
	Props.all.erase(old)
	Props.leave_room(old)
	old.collision_layer = 0
	old.collision_mask = 0
	old.set_deferred(&"freeze", true)
	old.vanish()
	get_tree().create_timer(5.0, false).timeout.connect(old.queue_free)
	if is_instance_valid(_bones): _bones.queue_free()
	_bones = Props.make(&"chicken_bones", Transform3D(Basis(Vector3.UP, randf() * TAU), at + Vector3.UP * 0.01), {"title": "chicken bones"}, false)
	_bones.touch(&"cat")
	_bones_day = _day()
	_fresh = 20.0


## It lies on the floor. Robin wants it back, whatever it looks like.
func _lies(dt: float) -> void:
	_lying += dt
	if not bird.carried and bird.global_position.distance_to(bird.home.origin) < 0.22 and bird.linear_velocity.length() < 0.1:
		stage = &"counter"
		bird.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
		bird.freeze = true
		_dish.visible = true
		return
	if bird.carried or _lying < 1.5: return
	_lying = 0.6
	var r := World.human as Human
	if r and r.mind and not r.motion.face.asleep and bird.global_position.y < 0.6 and r.mind.slapstick.chased == null and (r.mind.scene == null or r.mind.scene.level < HumanMind.REACT) \
		and r.sees_point(bird.global_position + Vector3.UP * 0.1, 7.0): r.mind.want(&"chicken_saved", HumanMind.REACT, bird, 3.0)


## A new one for the next day.
func _new_one(dt: float) -> void:
	_fresh -= dt
	if _fresh > 0.0: return
	_fresh = 3.0
	if _eaten_day == _day() or World.clock and World.clock.hour < 6.0: return
	if not Toys.is_seen(_place(&"fridge").origin): cook(&"fridge")


func _see_bones(_dt: float) -> void:
	if not is_instance_valid(_bones) or _bones_day == _day(): return
	var r := World.human as Human
	if r == null or r.mind == null or r.mind.scene == null or r.mind.scene.level != HumanMind.DAY or r.motion.face.asleep: return
	if r.global_position.distance_to(_bones.global_position) < 3.5 and r.mind.cool(&"chicken_bones", 60.0): r.mind.want(&"chicken_bones", HumanMind.SMALL, _bones, 4.0)


# =====================================================================  Robin

func _want(what: StringName, level: int) -> void:
	var r := World.human as Human
	if r and r.mind and not r.motion.face.asleep: r.mind.want(what, level, null, 20.0)


static func _say(s: MindScene, list: Array) -> void:
	if now == null: return
	now._blow += 1
	var line: Array = list[now._blow % list.size()]
	await s.wait(s.human.say(line[1], StringName(line[0])) + 0.2)


## Picks it up, blows on it, looks left and right, and into the dish with it.
static func saved_scene(s: MindScene) -> void:
	s.most = 60.0
	var p := s.thing() as Prop
	if p == null or p.carried: return
	s.sound(&"gasp")
	s.mood(&"oh")
	s.look(p)
	await s.empty_hands()
	if s.over or not is_instance_valid(p) or p.carried: return
	if not await s.order(s.human.pick_up.bind(p, "r"), 18.0) or s.human.held("r") != p: return
	s.tell(&"pick_up")
	await s.wait(0.4)
	for i in 2:
		s.sound(&"sigh", null, 4.0)
		await s.wait(0.7)
	for side: float in [-1.0, 1.0]:                  # did anybody see that?
		if not s.over: s.look(s.human.global_transform * Vector3(side * 2.5, 1.4, -0.8))
		await s.wait(0.65)
	s.look(null)
	await _say(s, SAVED)
	if s.over or not is_instance_valid(p) or s.human.held("r") != p: return
	if not await s.order(s.human.put_back.bind("r"), 40.0) and not s.over and s.human.held("r") == p: s.human.drop("r")


static func sandwich_scene(s: MindScene) -> void:
	s.most = 40.0
	if not await s.use(&"counter") or s.over: return
	s.look(DISH + Vector3.UP * KitchenParts.TOP)
	s.mood(&"sad")
	s.sound(&"sigh")
	await s.wait(1.6)
	await _say(s, SANDWICH)
	s.play(&"hips")
	await s.wait(2.5)
	if not s.over: s.human.stop_play()
	if now: now._dish_empty(false)


static func bones_scene(s: MindScene) -> void:
	s.most = 40.0
	var p := s.thing() as Prop
	if p == null: return
	s.look(p)
	await _say(s, BONES)
	await s.empty_hands()
	if s.over or not is_instance_valid(p): return
	if not await s.order(s.human.pick_up.bind(p, "r"), 16.0) or not is_instance_valid(p) or s.human.held("r") != p: return
	await s.use(&"trash")
	if s.over or not is_instance_valid(p): return
	s.human.drop("r")
	p.queue_free()
	s.sound(&"trash_shut")


# =====================================================================  the save

func pack() -> Dictionary:
	return {"eaten": _eaten_day, "bones": [_bones.global_position.x, _bones.global_position.y, _bones.global_position.z] if is_instance_valid(_bones) else [], "bones_day": _bones_day}


func unpack(d: Dictionary) -> void:
	if held:
		(World.cat.get_node(^"Mouth") as CatMouth).drop()
		_let_go(World.cat)
	for s: Array in _spots: if is_instance_valid(s[0]): (s[0] as Node).queue_free()
	_spots.clear()
	if is_instance_valid(_bones): _bones.queue_free()
	_bones = null
	_eaten_day = int(d.get("eaten", 0))
	_bones_day = int(d.get("bones_day", 0))
	var b: Array = d.get("bones", [])
	if b.size() == 3: _bones = Props.make(&"chicken_bones", Transform3D(Basis.IDENTITY, Vector3(b[0], float(b[1]) + 0.01, b[2])), {"title": "chicken bones"}, false)
	if _eaten_day == _day():
		if is_instance_valid(bird): bird.queue_free()
		bird = null
		stage = &"eaten"
		_dish.visible = false
	else: cook(&"fridge")
