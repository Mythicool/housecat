class_name OrderGoods
extends Node
## What comes out of a parcel that the cat has ordered (shop.gd), and what becomes of it. Everything flies out one after the other, never all in one picture.
##   OrderGoods.now.pour(&"ducks", box, at)     things: all that lies around     tidy(): the next morning everything is gone but the trampoline and one duck
##   Wrap: hangs on a closed parcel. Jumped on, clawed twice, or thrown down hard it opens.

const GRABS := 4                 ## so many things Robin takes at once
const LEAST := 7                 ## fewer things than this are no work for Robin
const LINES := [["sigh", "Thirty-nine. Who needs thirty-nine?"], ["busy", "One for the bath. The others for the bin."], ["laugh", "Okay. That was funny. Once."], ["sigh", "I have a degree. In history."]]

const DUCK := {"title": "rubber duck", "size": Vector3(0.088, 0.092, 0.104), "color": Color(1.0, 0.90, 0.24)}

static var now: OrderGoods

var things: Array[Prop] = []     ## of all orders
var keeps: Array[Node3D] = []    ## trampolines
var bunches: Array[BalloonBunch] = []
var squeaks := 0
var fired := 0
var _queue: Array = []           ## [seconds to wait after the one before, Callable]
var _wait := 0.0
var _late: Array[Prop] = []      ## goes as soon as nobody looks
var _heaps: Array = []            ## places of packing foam
var _look := 0.0
var _calm := 0.0                 ## seconds since the last parcel was opened
var _said := 0
var _last_squeak := 0.0
var _chips: BoneAttachment3D
var _guns: Array = []


static func steps() -> Array:
	return [
		{"at": 406, "name": "Packing 39 ducks", "run": func() -> void:                # drawn now, so that no picture waits for them later
			for k: StringName in [&"open_parcel", &"roast_chicken", &"chicken_bones", &"catnip_tin", &"catnip_bag"]: PropLooks.of(k, {})
			for i in 3: PropLooks.of(&"party_cannon", {"nr": i})
			for i in 6: PropLooks.of(&"bouncy_ball", {"nr": i})
			PropLooks.of(&"rubber_duck", DUCK)
			PropLooks.of(&"parcel", {"size": Vector3(0.36, 0.26, 0.30)})},
		{"at": 740, "name": "Counting the ducks", "run": func() -> void:
			if World.props and World.cat and Secrets.me:
				HumanMind.add_scene(&"order_tidy", tidy_scene)
				Secrets.me.add_child(OrderGoods.new())},
	]


# =====================================================================  the closed parcel

class Wrap extends Node:
	var prop: Prop
	var what: StringName
	var rips := 0
	var _open := false

	func _init(p: Prop, inside: StringName) -> void:
		name = "Wrap"
		prop = p
		what = inside

	func _ready() -> void:
		Bus.cat_did.connect(_on_cat)
		var paw := World.cat.get_node_or_null(^"Paw") as CatPaw if World.cat else null
		if paw: paw.swatted.connect(_on_paw)

	func _on_cat(verb: StringName, on: Node) -> void:
		if on == prop and verb in [&"land", &"pounce"]: open()

	func _on_paw(on: Node, at: Vector3) -> void:
		if on != prop or prop.carried: return
		rips += 1
		Sfx.play(&"tear_paper", at, 2.0)
		Sfx.play(&"crinkle_box", at)
		if rips >= 2: open()

	func _physics_process(_dt: float) -> void:
		if prop.worst_hit > 3.0 and not prop.carried: open()          # it fell out of somebody's hands
		var c := World.cat as Cat
		if c and c.mode == Cat.Mode.FLOP and not prop.carried and c.velocity.length() > 2.0 and c.global_position.distance_to(prop.center()) < 0.30: open()

	func open() -> void:
		if _open or prop.carried or prop.is_queued_for_deletion(): return
		_open = true
		var at := prop.global_transform
		if at.basis.y.y < 0.75: at.basis = Basis(Vector3.UP, at.basis.get_euler().y)
		var by_robin := prop.who == &"human"
		Sfx.play(&"tear_paper", at.origin, 4.0, 0.85)
		Sfx.play(&"unpack", at.origin)
		prop.collision_layer = 0
		prop.collision_mask = 0
		prop.visible = false
		prop.queue_free()
		if OrderGoods.now: OrderGoods.now.unpack_here(what, at, by_robin)


func unpack_here(what: StringName, at: Transform3D, by_robin := false) -> void:
	var box := Props.make(&"open_parcel", at, {"title": "empty parcel"}, false)
	_mine(box)
	_calm = 0.0
	var cat := World.cat as Cat
	if cat and not by_robin:
		Secrets.find("order", at.origin)
		Toys.trick(&"order", "Express delivery", 40, at.origin)
		var off := cat.global_position - at.origin
		if Vector2(off.x, off.z).length() < 0.30 and off.y > 0.03 and cat.mode != Cat.Mode.CARRIED:          # jack in the box
			cat.global_position.y += 0.05
			cat.launch(Vector3(off.x, 0.0, off.z) * 1.5 + Vector3.UP * 4.4, &"parcel")
	pour(what, box, at)


func pour(what: StringName, box: Prop, at: Transform3D) -> void:
	_wait = 0.12
	match what:
		&"ducks": for i in 39: _then(0.085, _fly.bind(&"rubber_duck", box, at, DUCK, 3.1, 0.75, i))
		&"balls": for i in 60: _then(0.05, _fly.bind(&"bouncy_ball", box, at, {"title": "bouncy ball", "nr": i % 6}, 3.6, 1.9, i))
		&"cucumbers": for i in 12: _then(0.13, _fly.bind(&"cucumber", box, at, {}, 2.9, 0.9, i))
		&"confetti": for i in 3: _then(0.25, _cannon.bind(i, at))
		&"chips": _then(0.05, _foam.bind(at))
		&"balloons": _then(0.05, _balloons.bind(at))
		&"trampoline": _then(0.05, _trampoline.bind(at))


func _then(seconds: float, what: Callable) -> void: _queue.append([seconds, what])


func _mine(p: Prop) -> void:
	p.set_meta("order", true)
	p.touch(&"cat")
	things.append(p)


## One thing out of the box, like out of a fountain.
func _fly(kind: StringName, box: Variant, at: Transform3D, o: Dictionary, up: float, out: float, i: int) -> Prop:
	if is_instance_valid(box) and not (box as Prop).carried and (box as Prop).global_basis.y.y > 0.6: at = (box as Prop).global_transform
	var a := i * 2.39996 + randf() * 0.4
	var way := Vector3(cos(a), 0.0, sin(a))
	var p := Props.make(kind, Transform3D(Basis(Vector3.UP, a), at.origin + way * 0.05 + Vector3.UP * 0.17), o, false)
	p.linear_velocity = Vector3.UP * up * randf_range(0.85, 1.15) + way * out * randf_range(0.5, 1.3)
	p.angular_velocity = Vector3(randf_range(-6, 6), randf_range(-6, 6), randf_range(-6, 6))
	_mine(p)
	if is_instance_valid(box):                       # it comes from inside
		p.add_collision_exception_with(box)
		p.get_tree().create_timer(0.6, false, true).timeout.connect(_solid.bind(p.get_instance_id(), (box as Prop).get_instance_id()))
	if kind == &"rubber_duck":
		p.body_entered.connect(_squeak.bind(p))
		if i % 3 == 0: Sfx.play(&"squeak", at.origin, -8.0, randf_range(0.9, 1.4))
	elif kind == &"bouncy_ball": p.linear_damp = 0.0
	if i % 4 == 0: Sfx.play(&"crinkle_box", at.origin, -10.0)
	return p


static func _solid(a: int, b: int) -> void:
	var p := instance_from_id(a) as Prop
	var q := instance_from_id(b) as Prop
	if p and q: p.remove_collision_exception_with(q)


func _squeak(on: Node, duck: Prop) -> void:
	var t := Props.now()
	if t - _last_squeak < 0.07: return
	var by_foot := on is Cat or on.get_parent() is Human if on else false
	if not by_foot and duck.linear_velocity.length() < 1.6: return
	_last_squeak = t
	squeaks += 1
	Sfx.play(&"squeak", duck.global_position, 0.0 if by_foot else -9.0, randf_range(0.85, 1.35))


# =====================================================================  confetti

func _cannon(i: int, at: Transform3D) -> void:
	var a := i * TAU / 3.0 + 0.5
	var p := Props.make(&"party_cannon", Transform3D(Basis.IDENTITY, at.origin + Vector3(cos(a), 0, sin(a)) * 0.34 + Vector3.UP * 0.02), {"nr": i, "title": "confetti cannon"}, false)
	_mine(p)
	_guns.append(p)
	Sfx.play(&"crinkle_box", at.origin, -4.0)


## Is somebody on one of them, against it, or has it just been hit?
func _watch_guns() -> void:
	var cat := World.cat as Cat
	var r := World.human as Human
	for i in range(_guns.size() - 1, -1, -1):
		var p: Variant = _guns[i]
		if not is_instance_valid(p) or (p as Prop).has_meta("empty"):
			_guns.remove_at(i)
			continue
		var g := p as Prop
		if g.carried or _calm < 1.2: continue
		var off := cat.global_position - g.global_position
		var on := cat.mode == Cat.Mode.GROUND and cat.floor_body == g or Vector2(off.x, off.z).length() < 0.14 and off.y > -0.05 and off.y < 0.30
		if not on and r: on = r.speed > 0.3 and Vector2(r.global_position.x - g.global_position.x, r.global_position.z - g.global_position.z).length() < 0.24
		if on or g.linear_velocity.length() > 1.7: _bang(g.get_instance_id())


func _bang(id: int) -> void:
	var p := instance_from_id(id) as Prop
	if p == null or p.has_meta("empty") or p.carried or p.is_queued_for_deletion(): return
	p.set_meta("empty", true)
	fired += 1
	var up := p.global_basis.y
	var mouth := p.global_transform * Vector3(0, 0.17, 0)
	Sfx.play(&"party_bang" if Sfx.find(&"party_bang") != &"" else &"door_shut", mouth, 6.0, 1.5)
	Sfx.play(&"break_ball", mouth, -6.0, 0.7)
	World.noise(mouth, 0.8, &"bang", p)
	for c: Color in [Color(0.93, 0.20, 0.22), Color(0.98, 0.76, 0.15), Color(0.20, 0.55, 0.92), Color(0.30, 0.78, 0.36), Color(0.95, 0.45, 0.72), Color(0.96, 0.94, 0.88)]:
		Grains.toss(&"confetti", mouth, up * 4.6, 26, 1.7, c)
	p.apply_impulse(-up * 0.4)
	var cat := World.cat as Cat
	Toys.trick(&"confetti", "Surprise party", 25, mouth)
	if cat == null or cat.mode == Cat.Mode.CARRIED: return
	var off := cat.global_position - p.global_position
	if off.y > 0.10 and Vector2(off.x, off.z).length() < 0.16: cat.launch(Vector3.UP * 5.6 + Vector3(randf_range(-0.6, 0.6), 0, randf_range(-0.6, 0.6)), &"confetti")


# =====================================================================  packing foam: a heap to dive into, and it sticks

func _foam(at: Transform3D) -> void:
	var place := Vector3(at.origin.x, at.origin.y, at.origin.z)
	for i in 3:
		var a := i * TAU / 3.0
		Grains.heap(&"foam", place + Vector3(cos(a) * 0.16, 0.42, sin(a) * 0.16), 210, 0.34, 0.8)
	var area := Area3D.new()
	area.collision_layer = 0
	area.collision_mask = World.L_CAT
	var c := CollisionShape3D.new()
	var s := CylinderShape3D.new()
	s.radius = 0.45
	s.height = 0.4
	c.shape = s
	area.add_child(c)
	add_child(area)
	_heaps.append(area)
	area.global_position = place + Vector3.UP * 0.1
	area.body_entered.connect(func(on: Node) -> void: if on is Cat: _stick(on, place))
	get_tree().create_timer(150.0, false).timeout.connect(area.queue_free)
	Sfx.play(&"crinkle_bag", place, 3.0)


func _stick(cat: Cat, place: Vector3) -> void:
	var hard := cat.velocity.length()
	Sfx.play(&"crinkle_bag", cat.global_position, 0.0, 1.2)
	if hard > 0.8: Grains.toss(&"foam", cat.global_position + Vector3.UP * 0.12, Vector3(cat.velocity.x * 0.4, 1.0 + hard * 0.35, cat.velocity.z * 0.4), 34, 0.9)
	if is_instance_valid(_chips) or not cat.has_meta("body"): return
	var body := cat.get_meta("body") as CatBody
	_chips = BoneAttachment3D.new()
	body.skel.add_child(_chips)
	_chips.bone_name = "spine2"
	var k := Kit.new()
	var white := Mats.of("plastic", Color(0.98, 0.99, 0.97))
	var rnd := RandomNumberGenerator.new()
	rnd.seed = randi()
	for i in 14:                                    # on the back and the sides
		var a := rnd.randf_range(-1.35, 1.35)
		var z := rnd.randf_range(-0.10, 0.12)
		k.sphere(Vector3(0.013, 0.007, 0.009), Transform3D(Basis(Vector3(0, 0, 1), -a) * Basis(Vector3.UP, rnd.randf() * TAU), Vector3(sin(a) * 0.070, -0.040 + cos(a) * 0.082, z)), white, 8)
	k.build(_chips, "Chips", Kit.HERE, false)
	Toys.trick(&"foam", "Into the foam", 20, place)
	var chips := _chips
	get_tree().create_timer(45.0, false).timeout.connect(func() -> void: if is_instance_valid(chips): chips.queue_free())


# =====================================================================  a trampoline, for ever

class Trampoline extends StaticBody3D:
	const R := 0.44
	const HIGH := 0.20
	var _cloth: Node3D
	var _y := 0.0
	var _v := 0.0

	func _init() -> void:
		name = "Trampoline"
		collision_layer = World.L_FURNITURE
		collision_mask = 0
		set_meta("bounce", 1.3)
		var c := CollisionShape3D.new()
		var s := CylinderShape3D.new()
		s.radius = R
		s.height = 0.03
		c.shape = s
		c.position.y = HIGH - 0.015
		add_child(c)
		Kit.mark(self, &"fabric")

	func _ready() -> void:
		var k := Kit.new()
		var ring := []
		var rim := []
		for i in 33:
			var a := i * TAU / 32.0
			ring.append(Vector3(cos(a) * R, HIGH - 0.010, sin(a) * R))
		k.tube(ring, 0.011, Kit.HERE, Mats.of("chrome"), true, 0, 10)
		k.lathe([[R - 0.085, HIGH - 0.004], [R - 0.080, HIGH + 0.008], [R + 0.010, HIGH + 0.006], [R + 0.018, HIGH - 0.014], [R + 0.010, HIGH - 0.012], [R - 0.080, HIGH - 0.004]], Kit.HERE, Mats.of("leather", Color(0.13, 0.36, 0.72)), 0.003, 48)
		for i in 6:
			var a := i * TAU / 6.0
			var foot := Vector3(cos(a) * (R - 0.005), 0.008, sin(a) * (R - 0.005))
			k.tube([Vector3(foot.x, HIGH - 0.014, foot.z), foot], 0.010, Kit.HERE, Mats.of("chrome"), false, 1, 10)
			k.cylinder(0.014, 0.018, Vector3(foot.x, 0, foot.z), Mats.of("rubber", Color(0.10, 0.10, 0.11)))
		k.build(self, "Frame")
		var m := Kit.new()
		m.lathe([[0.0, -0.002], [R - 0.07, -0.002], [R - 0.07, 0.0], [0.0, 0.0015]], Kit.HERE, Mats.of("cotton", Color(0.10, 0.10, 0.115)), 0.0005, 40)
		_cloth = Node3D.new()
		add_child(_cloth)
		_cloth.position.y = HIGH
		m.build(_cloth, "Cloth")
		Bus.cat_did.connect(func(verb: StringName, on: Node) -> void: if on == self and verb == &"land": dip(2.0))
		Bus.cat_launched.connect(func(_by: StringName, v: Vector3) -> void: if World.cat.global_position.distance_to(global_position) < 0.6: dip(v.length() * 0.5))
		set_process(false)

	func dip(hard: float) -> void:
		_v = -clampf(hard, 0.5, 3.0)
		Sfx.play(&"spring", global_position, 0.0, 0.7)
		set_process(true)

	func _process(dt: float) -> void:
		_v += (-_y * 900.0 - _v * 9.0) * minf(dt, 0.02)
		_y += _v * minf(dt, 0.02)
		_cloth.position.y = HIGH + _y
		if absf(_y) < 0.0005 and absf(_v) < 0.02: set_process(false)


func _trampoline(at: Transform3D) -> void:
	Sfx.play(&"spring", at.origin, 6.0, 0.6)
	var place := _free(at.origin, 0.50)
	if keeps.size() >= 2: (keeps.pop_front() as Node3D).queue_free()
	put_trampoline(place)


func put_trampoline(place: Vector3) -> Trampoline:
	var t := Trampoline.new()
	World.stage.add_child(t)
	t.global_position = place
	if World.house and World.house.get("view"): World.house.view.attach(Plan.room_at(place), t)
	keeps.append(t)
	if World.human and World.human.has_method(&"learn_house"): World.human.call(&"learn_house")
	return t


## The nearest free round place on the floor, not in a doorway.
static func _free(p: Vector3, r: float) -> Vector3:
	var s := CylinderShape3D.new()
	s.radius = r
	s.height = 0.5
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = s
	q.collision_mask = World.SOLID
	for ring in 16:
		for k in 1 if ring == 0 else 12:
			var a := k * TAU / 12.0
			var at := Vector3(p.x + cos(a) * ring * 0.15, 0.0, p.z + sin(a) * ring * 0.15)
			if Plan.room_at(at) == &"outside" or ToyBody.way_out(at, r) != Vector3.ZERO: continue
			q.transform.origin = at + Vector3.UP * 0.30
			if World.stage.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty(): return at
	return Vector3(p.x, 0.0, p.z)


func _balloons(at: Transform3D) -> void:
	var b := BalloonBunch.new()
	World.stage.add_child(b)
	b.begin(Vector3(at.origin.x, at.origin.y + 0.10, at.origin.z))
	bunches.append(b)


# =====================================================================  afterwards

func _physics_process(dt: float) -> void:
	_calm += dt
	if not _guns.is_empty(): _watch_guns()
	if not _queue.is_empty():
		_wait -= dt
		if _wait <= 0.0:
			var next: Array = _queue.pop_front()
			_wait = next[0]
			(next[1] as Callable).call()
	_look -= dt
	if _look > 0.0: return
	_look = 0.4
	_whole()
	if not _late.is_empty(): _put_away()
	elif _calm > 100.0 and things.size() >= LEAST and World.human:
		var r := World.human as Human
		if r.mind and r.mind.scene and r.mind.scene.level == HumanMind.DAY and not r.motion.face.asleep and r.mind.cool(&"order_tidy", 70.0): r.mind.want(&"order_tidy", HumanMind.CHORE, null, 4.0)


func _no_heaps() -> void:
	for a: Variant in _heaps: if is_instance_valid(a): (a as Node).queue_free()
	_heaps.clear()


## The new day: whoever looks away from the ducks finds one duck.
func tidy() -> void:
	_queue.clear()
	_no_heaps()
	var duck := false
	for p in things:
		if not is_instance_valid(p): continue
		if p.kind == &"rubber_duck" and not duck:
			duck = true
			continue
		if not _late.has(p): _late.append(p)
	for b in bunches: if is_instance_valid(b) and not b.is_held(): b.queue_free()
	bunches = bunches.filter(func(b: Variant) -> bool: return is_instance_valid(b) and not (b as Node).is_queued_for_deletion())
	for g: Node in get_tree().get_nodes_in_group(&"mess"): if g is Grains and (g as Grains).kind in [&"foam", &"confetti"]: g.queue_free()


func _put_away() -> void:
	var seen := {}
	var rest: Array[Prop] = []
	for p: Variant in _late:
		if not is_instance_valid(p): continue
		var q := p as Prop
		if q.carried: continue                       # somebody wants to keep it
		var cell := Vector3i(q.global_position * 1.5)
		if not seen.has(cell): seen[cell] = Toys.is_seen(q.global_position + Vector3.UP * 0.05, 0.1)
		if seen[cell]: rest.append(q)
		else: q.queue_free()
	_late = rest


func _whole() -> void: things = things.filter(func(p: Variant) -> bool: return is_instance_valid(p) and not (p as Node).is_queued_for_deletion())


func on_floor(near: Vector3, reach: float) -> Array[Prop]:
	_whole()                                     # the morning may have taken some of them a moment ago
	var list: Array[Prop] = []
	var ducks := things.filter(func(p: Prop) -> bool: return p.kind == &"rubber_duck").size()
	for p in things:
		if p.carried or p.global_position.y > 0.5 or p.global_position.distance_to(near) > reach: continue
		if p.kind == &"rubber_duck":
			ducks -= 1
			if ducks < 1: continue
		list.append(p)
	list.sort_custom(func(a: Prop, b: Prop) -> bool: return a.global_position.distance_squared_to(near) < b.global_position.distance_squared_to(near))
	return list


## Robin on the knees, with both hands full of ducks.
static func tidy_scene(s: MindScene) -> void:
	s.most = 75.0
	var g := now
	if g == null: return
	await s.empty_hands()
	var said := false
	for spot in 5:
		if s.over or not is_instance_valid(g): return
		var list := g.on_floor(s.human.global_position, 7.0)
		if list.is_empty(): break
		var at := list[0].global_position
		if not await s.near(at, 0.55) or s.over: continue
		await s.order(s.human.crouch.bind(30.0, 0.85), 3.0)
		if s.over: return
		if not said:
			said = true
			var line: Array = LINES[g._said % LINES.size()]
			g._said += 1
			s.human.say(line[1], StringName(line[0]))
			s.tell(&"clean")
		for round_ in 6:
			if s.over or not is_instance_valid(g): return
			var grab := g.on_floor(at, 1.15).slice(0, GRABS)
			if grab.is_empty(): break
			var first: Prop = grab[0]
			s.human.reach("r", first.global_position + Vector3.UP * 0.04, &"down")
			await s.wait(0.55)
			if s.over: return
			for p: Variant in grab: if is_instance_valid(p): g._into_hand(p, s.human.motion.hand_at(1))
			await s.wait(0.30)
		if s.over: return
		s.human.let_go("r")
		await s.order(s.human.crouch.bind(0.0, 0.0), 3.0)


func _into_hand(p: Prop, hand: Vector3) -> void:
	if not p.claim(&"robin"): return
	things.erase(p)
	p.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	p.freeze = true
	p.collision_layer = 0
	p.collision_mask = 0
	var t := p.create_tween()
	t.tween_property(p, ^"global_position", hand, 0.22)
	t.tween_callback(p.queue_free)
	Sfx.play(&"squeak" if p.kind == &"rubber_duck" else &"paw", p.global_position, -10.0)


func _init() -> void:
	name = "Goods"
	now = self


func _ready() -> void:
	process_physics_priority = 21
	Bus.morning.connect(func(_d: int) -> void: tidy())
	Secrets.keep("goods", self)


func _exit_tree() -> void:
	if now == self: now = null


func pack() -> Dictionary:
	var duck: Variant = null
	for p in things: if is_instance_valid(p) and p.kind == &"rubber_duck": duck = [p.global_position.x, p.global_position.y, p.global_position.z]
	return {"trampolines": keeps.filter(func(t: Variant) -> bool: return is_instance_valid(t)).map(func(t: Node3D) -> Array: return [t.global_position.x, t.global_position.z]), "duck": duck}


## Another life: what lay around belongs to the old one.
func unpack(d: Dictionary) -> void:
	_queue.clear()
	_late.clear()
	_no_heaps()
	for p in things: Secrets.away(p)
	things.clear()
	for b in bunches: if is_instance_valid(b): b.end()
	bunches.clear()
	for t in keeps: if is_instance_valid(t): t.queue_free()
	keeps.clear()
	if is_instance_valid(_chips): _chips.queue_free()
	for t: Array in d.get("trampolines", []): put_trampoline(Vector3(float(t[0]), 0.0, float(t[1])))
	var at: Variant = d.get("duck")
	if at is Array and (at as Array).size() == 3: _mine(Props.make(&"rubber_duck", Transform3D(Basis.IDENTITY, Vector3(at[0], float(at[1]) + 0.01, at[2])), DUCK, false))
