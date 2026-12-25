class_name Props
extends Node3D
## All loose things of the house (World.props). Makes them, listens to their hits, and decides what a hit means: a sound, a fall, a break, a puddle.
##   var mug := Props.make(&"mug", Kit.put(0, 0.9, 0), {"holds": "tea", "title": "favourite mug"})
##   Props.all is the list of everything that is still whole. A prop tells who moved it: mug.by_cat()

const SOFT := {&"carpet": 0.45, &"fabric": 0.35, &"skin": 0.45, &"plant": 0.6, &"paper": 0.75, &"snow": 0.3}      ## how much of a hit is left on soft ground
const SOAP_KINDS: Array[StringName] = [&"soap"]
const SUDS_BOTTLES: Array[StringName] = [&"shampoo", &"detergent_bottle"]

static var all: Array[Prop] = []
static var hits: Array = []                ## [prop, other body, speed, place, normal, height that it fell]
static var tipped: Array[Prop] = []
static var fell_count := 0
static var found := 0                      ## lost things that came back, for the tests
const INSIDE := AABB(Vector3(-6.85, -0.06, -5.25), Vector3(13.7, 8.66, 10.5))       ## the house up to the outside of its walls. Lower than that something heavy has pressed a thing into the floor
static var also := AABB()                  ## a second place where things may lie, set by whoever has built it (Porch)

static var _turn := 0
static var _later: Array[Callable] = []    ## one of these is done in every tick, so that one tick does not carry a whole accident


static func now() -> float:
	return Engine.get_physics_frames() / 60.0          # one tick is 1/60 s for the game, also when a test runs at double speed


## at: middle of the underside. quiet: it sleeps at once, for things that stand well.
static func make(kind: StringName, at: Transform3D, o := {}, quiet := true) -> Prop:
	var p := Prop.new()
	p.setup(kind, o)
	p.transform = at.orthonormalized()
	p.home = p.transform
	p.sleeping = quiet
	if o.get("hanging", false):
		p.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
		p.freeze = true
	World.props.add_child(p)
	p.room = room_of(at.origin)
	if World.house and World.house.view: World.house.view.attach(p.room, p)
	p.sleeping_state_changed.connect(func() -> void: _rested(p))
	all.append(p)
	# Siblings under World.props have the same order as all. The tree drops them from the groups on exit.
	if kind == &"cucumber": p.add_to_group(&"prop_cucumber")
	elif kind in SOAP_KINDS: p.add_to_group(&"prop_soap")
	elif kind in SUDS_BOTTLES: p.add_to_group(&"prop_suds_bottle")
	if Uses.DRINKS.has(StringName(p.holds)) and p.kind != &"egg":          # nobody drinks from a whole egg
		Uses.Sip.new(p)
	if World.is_booted and p.breaks_at > 0.0: PropShards.prepare([p])
	return p


## Things on a window sill stand in the wall, they belong to the room in front of it.
static func room_of(at: Vector3) -> StringName:
	return Plan.room_at(Vector3(clampf(at.x, -6.4, 6.4), at.y, clampf(at.z, -4.8, 4.8)))


static func _rested(p: Prop) -> void:
	if p.sleeping: follow_room(p)


## The room where it is now shows and hides it. Whoever carries a thing calls this while it is on its way.
static func follow_room(p: Prop) -> void:
	if p.is_broken: return
	var r := room_of(p.global_position)
	if r == p.room: return
	if World.house and World.house.view: World.house.view.move(p, p.room, r)
	p.room = r


## No room shows or hides it any more.
static func leave_room(p: Prop) -> void:
	if is_instance_valid(World.house) and is_instance_valid(World.house.view) and World.house.view.has_method(&"detach"): World.house.view.call(&"detach", p, p.room)


## The things around a place, nearest first.
static func near(at: Vector3, reach: float) -> Array[Prop]:
	var list: Array[Prop] = []
	for p in all:
		if is_instance_valid(p) and p.center().distance_squared_to(at) < reach * reach: list.append(p)
	list.sort_custom(func(a: Prop, b: Prop) -> bool: return a.center().distance_squared_to(at) < b.center().distance_squared_to(at))
	return list


func _init() -> void:
	name = "Props"
	_later.clear()
	all.clear()
	hits.clear()
	tipped.clear()


func _exit_tree() -> void:
	PropShards.stop()
	Grains.forget()


## Dust, puddles and heaps may come a tick later than the bang.
static func later(work: Callable) -> void:
	_later.append(work)


## The house is ready: where a thing lies now is where it belongs.
func calm() -> void:
	hits.clear()
	tipped.clear()
	for p in all:
		if not is_instance_valid(p): continue
		var soft := p.kind == &"cushion"
		if p.global_position.distance_to(p.home.origin) > (0.006 if soft else 0.03) or p.global_basis.y.dot(p.home.basis.y) < (0.998 if soft else 0.96):
			# a leaning cushion slides down as soon as it can. It stays as the room wants it until somebody touches it
			p.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
			p.freeze = true
			p.global_transform = p.home
			p.reset_physics_interpolation()
			continue
		p.home = p.global_transform
		p.linear_velocity = Vector3.ZERO
		p.angular_velocity = Vector3.ZERO
		p.sleeping = true
	PropShards.prepare(all)


func _physics_process(_delta: float) -> void:
	if not World.is_booted:              # things settle while the house is built, nobody hears that
		hits.clear()
		tipped.clear()
		return
	_find_lost()
	if not _later.is_empty():
		var work: Callable = _later.pop_front()
		if work.is_valid(): work.call()
	if not hits.is_empty():
		var list := hits
		hits = []
		for h: Array in list:
			if is_instance_valid(h[0]) and not (h[0] as Prop).is_broken: _hit(h[0], h[1], h[2], h[3], h[4], h[5])
	if not tipped.is_empty():
		var list := tipped
		tipped = []
		for p in list:
			if is_instance_valid(p) and not p.is_broken and p.holds != "": pour(p)


## A thing that was pressed through a wall or fell out of the world comes back to its place, one that never had a place in the house to the room beside it.
## One thing and one shard in every tick, so all of them are seen within some seconds.
func _find_lost() -> void:
	PropShards.forget_lost()
	if all.is_empty(): return
	_turn = (_turn + 1) % all.size()
	var p: Variant = all[_turn]
	if not is_instance_valid(p) or (p as Prop).carried or INSIDE.has_point((p as Prop).global_position) or also.has_point((p as Prop).global_position): return
	var thing := p as Prop
	if thing.global_position.y > -0.4 and not INSIDE.has_point(thing.home.origin): return             # it belongs outside
	var to := thing.home
	var here := thing.global_position
	if here.y < 0.0 and INSIDE.has_point(Vector3(here.x, 0.1, here.z)): to = Transform3D(thing.global_basis, Vector3(here.x, 0.06, here.z))       # it fell through the floor: back up where it vanished, not onto its shelf
	to.origin = Vector3(clampf(to.origin.x, -6.3, 6.3), maxf(to.origin.y, 0.0) + 0.01, clampf(to.origin.z, -4.7, 4.7))
	thing.global_transform = to
	thing.linear_velocity = Vector3.ZERO
	thing.angular_velocity = Vector3.ZERO
	thing.reset_physics_interpolation()
	thing.start_again()
	found += 1
	follow_room(thing)


func _hit(p: Prop, other: Variant, speed: float, at: Vector3, normal: Vector3, fell: float) -> void:
	var ground := World.surface(other if is_instance_valid(other) else null)
	var hard := speed * float(SOFT.get(ground, 1.0))
	var size := p.look.box.get_longest_axis_size()
	Sfx.impact(p.surf, ground, speed, at, clampf(size * 1.6, 0.05, 1.0))
	var loud := clampf(hard * sqrt(p.mass) * 0.16, 0.0, 0.6)
	if loud > 0.06: World.noise(at, loud, &"fall", p)
	if fell > 0.14:
		fell_count += 1
		Bus.prop_fell.emit(p, speed, p.by_cat())
		if p.by_cat() and not p.is_toy: Bus.mischief.emit(&"fell", p, maxi(1, roundi(p.worth * clampf(fell, 0.3, 1.2) * 0.5)), at)
	if p.breaks_at > 0.0 and hard > p.breaks_at: smash(p, at, normal, speed)


## It breaks here and now.
func smash(p: Prop, at: Vector3, _normal := Vector3.UP, speed := 4.0) -> void:
	if p.is_broken: return
	p.is_broken = true
	all.erase(p)
	var by_cat := p.by_cat()
	Sfx.play({&"glass": &"break_drink", &"wine_glass": &"break_drink", &"plant_pot": &"break_pot", &"egg": &"break_egg", &"snow_globe": &"break_ball", &"bauble": &"break_ball"}.get(p.kind, &"break_glass" if p.surf == &"glass" or p.kind == &"picture_frame" else &"break_ceramic"), at)
	World.noise(at, 0.25 if p.kind == &"egg" else 0.75, &"break", p)
	PropShards.burst(p, at, speed)
	if p.holds != "": later(pour.bind(p))
	leave_room(p)          # or it comes back with its room
	p.collision_layer = 0
	p.collision_mask = 0
	p.set_deferred(&"freeze", true)
	Bus.prop_broke.emit(p, at, by_cat)
	if by_cat: Bus.mischief.emit(&"broke", p, p.worth, at)
	get_tree().create_timer(6.0).timeout.connect(p.queue_free)          # others may still look at it for a moment


## Everything runs out of it.
func pour(p: Prop) -> void:
	var what: Array = PropKinds.HOLDS.get(p.holds, [])
	var inside := p.holds
	p.empty()
	var b := p.look.box
	var mouth := p.global_transform * Vector3(b.get_center().x, b.end.y * 0.9, b.get_center().z)
	if not what.is_empty(): Spills.pour(what[0], mouth, what[1], p.linear_velocity, p.by_cat(), p)
	if p.kind == &"plant_pot": make(&"plant", p.global_transform.translated_local(Vector3.UP * 0.01), {"plant": p.options.get("plant", "leaves"), "size": p.options.get("size", 0.05), "spread": p.options.get("spread", 0.15), "height": p.options.get("height", 0.25)}, false).touch(p.who)
	elif p.kind == &"vase":
		for i in 5:
			var stand := Transform3D(Basis(Vector3.UP, i * TAU / 5.0) * Basis(Vector3.RIGHT, PI * 0.5 - 0.22), Vector3.UP * 0.26 + Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 5.0) * 0.065)
			var t := make(&"twig", p.global_transform * stand, {"nr": i, "holds": inside}, false)
			t.linear_velocity = p.linear_velocity * 0.3 + Vector3(randf_range(-0.3, 0.3), 0.0, randf_range(-0.3, 0.3))
			t.touch(p.who)
