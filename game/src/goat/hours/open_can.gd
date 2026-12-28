class_name OpenCan
extends Node
## A cat is always there when a can opens. For four seconds after the sound a tap on meow or jump brings it there, from any room, with everything that it has in its mouth and in its fur.
##   Hours.me.can.opened(thing, by)       a can opens or was hit. by: human or cat
##   Hours.me.can.warps                   how often it was there
## Jump counts for a can of Robin only while the cat stands or walks, because nobody wants to vanish in the middle of a leap that he has planned. A can that something of yours has hit far away
## takes it in every flight. Who has hit it with his own paw and runs away is brought back by a meow only.

signal arrived(can: Node3D, from: Vector3)

const WINDOW := 4.0
const REST := 15.0
const GONE := 0.20               ## seconds that the tuft of fur hangs in an empty picture before the cut
const NEAR := 1.5                ## who is that near is there already

var ghost := FurGhost.new()
var warps := 0
var left := 0.0                  ## seconds that the offer still stands
var rest := 0.0                  ## seconds until the next one counts
var what: Node3D                 ## the can
var by: StringName
var _far := false                ## the cat was somewhere else when it opened
var going := -1.0                ## seconds since the cat has vanished, -1 = it is there
var last_from := &""             ## the room that it has left, for Robin
var _to := Transform3D.IDENTITY
var _rang := -10.0
var _time := 0.0
var _stare := 0.0
var _ball := PhysicsShapeQueryParameters3D.new()
var _scary: Array = []
var _asked := {}                 ## hours of the day at which Robin has opened one already


func _init() -> void:
	name = "OpenCan"
	process_mode = Node.PROCESS_MODE_PAUSABLE
	process_physics_priority = -20                 # before the cat
	add_child(ghost)
	_ball.shape = SphereShape3D.new()


func _ready() -> void:
	Bus.noise.connect(_on_noise)
	Bus.spells_end.connect(func(_why: StringName) -> void: stop())
	Bus.morning.connect(func(_d: int) -> void: _asked.clear())
	var paw := World.cat.get_node_or_null(^"Paw") as CatPaw
	if paw: paw.swatted.connect(func(n: Node, _at: Vector3) -> void: _hit(n))


func cat() -> Cat: return World.cat as Cat


## Nothing is offered any more. A cat that was on its way stays where it was.
func stop() -> void:
	left = 0.0
	if is_instance_valid(cat()):
		cat().look(&"can", {})
		if _stare > 0.0: _look_away()
	if going >= 0.0:
		going = -1.0
		_show(true)


func _on_noise(_pos: Vector3, _loud: float, kind: StringName, source: Node) -> void:
	if kind == &"fall": _hit(source)


func _hit(n: Node) -> void:
	var p := n as Prop
	if p and p.kind == &"tin_can" and not p.is_broken and (p.by_cat() or p.who == &"cat"): opened(p, &"cat")


## A can opens. Nothing happens while the last warp is too fresh.
func opened(can: Node3D, who: StringName) -> void:
	if not is_instance_valid(can) or World.state != &"playing" or going >= 0.0: return
	if who == &"human" or _time - _rang > 1.2:
		_rang = _time
		var far := cat().global_position.distance_to(can.global_position)
		Sfx.play(&"can_open", can.global_position, 6.0 if who == &"human" else 0.0)
		if far > 3.0: Sfx.play(&"can_open", cat().global_position.move_toward(can.global_position, 0.9) + Vector3.UP * 0.4, -5.0, 0.94)          # these ears hear it through every wall
	if rest > 0.0 or cat().mode == Cat.Mode.CARRIED or cat().acts.pose() == &"sleep": return
	# Contest keys must never offer a journey away from the other cats.
	if _contested(): return
	var near := cat().global_position.distance_to(can.global_position) < NEAR
	if near or left <= 0.0: _far = not near
	what = can
	by = who
	left = WINDOW
	if near: return
	cat().look(&"can", {"pupil": 1.0})
	if Hours.me.still_new("can", 4): Bus.thought.emit("A can. Somewhere a CAN. One meow, and you are there.", 3.5)


## Will this key bring the cat to the can?
func takes(key: StringName) -> bool:
	var c := cat()
	if left <= 0.0 or going >= 0.0 or not is_instance_valid(what) or not c.listening() or c.mode == Cat.Mode.CARRIED or c.acts.pose() == &"sleep": return false
	if _contested(): return false
	if key == &"jump" and not _far: return false
	if key == &"jump" and by == &"human" and (c.mode != Cat.Mode.GROUND or absf(c.speed) > 1.4): return false
	return c.global_position.distance_to(what.global_position) > NEAR


func _contested() -> bool:
	var d := WindowDuel.now
	var g := WindowDuel.lawn()
	return (is_instance_valid(d) and d.phase in [WindowDuel.CONTEST, WindowDuel.RACE]) or (is_instance_valid(Choir.now) and Choir.now.is_on()) or (is_instance_valid(g) and g._playing())


func _input(e: InputEvent) -> void:
	if not e.is_pressed() or e.is_echo(): return
	if going >= 0.0:                             # a cat that is nowhere has no keys
		for a: StringName in [&"jump", &"flop", &"meow", &"rest", &"groom", &"zoomies", &"charm"]:
			if e.is_action_pressed(a): get_viewport().set_input_as_handled()
		return
	if left <= 0.0: return
	for a: StringName in [&"meow", &"jump"]:
		if e.is_action_pressed(a) and takes(a) and go():
			get_viewport().set_input_as_handled()
			return


## The cat is not here any more. False: there is no room for a cat beside that can.
func go() -> bool:
	var at: Variant = place_by(what)
	if at == null: return false
	_to = at
	var c := cat()
	last_from = Plan.room_at(c.global_position)
	going = 0.0
	left = 0.0
	rest = REST
	ghost.show_at(c.get_global_transform_interpolated(), 0.9)
	Toys.sound(&"warp", &"whoosh_flip", c.global_position + Vector3.UP * 0.15, 0.0, 1.0)
	_show(false)
	return true


func _show(yes: bool) -> void:
	var c := cat()
	if not is_instance_valid(c): return
	c.set_physics_process(yes)
	var b := c.get_meta("body") as Node3D if c.has_meta("body") else null
	if b and not (c.camera and c.camera.eyes): b.visible = yes


func _physics_process(dt: float) -> void:
	_time += dt
	rest = maxf(rest - dt, 0.0)
	if left > 0.0:
		left -= dt
		if left <= 0.0 or not is_instance_valid(what) or _contested(): stop()
	if _stare > 0.0:
		_stare -= dt
		if _stare <= 0.0 or cat().stick.length() > 0.3: _look_away()
	if going >= 0.0:
		going += dt
		if cat().mode == Cat.Mode.CARRIED: stop()
		elif going >= GONE: _arrive()
	elif Engine.get_physics_frames() % 15 == 0: _watch_robin()


func _look_away() -> void:
	_stare = 0.0
	if is_same(cat().attention, what): cat().attention = null


## Once for each meal that Robin cooks a can is opened on the counter.
func _watch_robin() -> void:
	var h := World.human as Human
	if h == null or h.mind == null or h.mind.scene == null or h.mind.scene.level != HumanMind.DAY: return
	var id := h.mind.scene.id
	if not id in [&"chop", &"cook"] or _asked.has(id) or h.mind.scene.age() < 3.0 or not h.still(): return
	_asked[id] = true
	h.mind.want(&"hours_can", HumanMind.SMALL, null, 8.0)


func _arrive() -> void:
	var c := cat()
	going = -1.0
	_show(true)
	if not is_instance_valid(what):
		c.look(&"can", {})
		return
	var fresh: Variant = place_by(what)          # a door, a hand or Robin may stand there by now
	if fresh == null:
		c.look(&"can", {})
		return
	_to = fresh
	var from := c.global_transform
	if c.mode == Cat.Mode.RIDE:
		if is_instance_valid(c.stunt.on) and c.stunt.on.has_method(&"get_off"): c.stunt.on.call(&"get_off", c)
		c.get_off()
	c.float_off()
	c.teleport(_to.origin, _to.basis.get_euler().y)
	c.jump_is_used()
	_bring(from, c.global_transform)
	c.attention = what
	_stare = 2.6
	c.look(&"can", {})
	if c.camera: c.camera.yaw = _view(c)
	_make_room(c)
	if Cucumber.now:                             # it has eyes only for the can. Whoever turns round later still finds a cucumber
		for p: Variant in _scary: if is_instance_valid(p): Cucumber.now._seen[(p as Prop).get_instance_id()] = Props.now() + _stare
	Grains.burst(&"fluff", c.global_position + Vector3.UP * 0.12, 12, 0.5, Color(0.52, 0.52, 0.54))
	Toys.sound(&"flop", &"land_soft", c.global_position, -9.0, 1.5)
	warps += 1
	Bus.trick.emit(&"quantum", "Quantum appetite", 70, c.global_position)
	Bus.cat_did.emit(&"warp", what)
	arrived.emit(what, from.origin)
	var h := World.human as Human
	if h and h.mind and h.global_position.distance_to(c.global_position) < 4.0 and not h.motion.face.asleep: h.mind.want(&"hours_there", HumanMind.REACT, what, 4.0)


## What is in the mouth and in the fur is there in the same moment, in its new room.
func _bring(from: Transform3D, to: Transform3D) -> void:
	var by_way := to * from.affine_inverse()
	var list: Array[Prop] = []
	if cat().holding is Prop: list.append(cat().holding)
	if Charms.me and Charms.me.all.has(&"static"):
		var fur: Variant = Charms.me.all[&"static"]
		fur._grace = maxf(fur._grace, 0.9)        # the counter is full of metal. First one sees what has come along, then it goes off
		for s: Variant in fur.stuck:
			if not is_instance_valid(s.p) or s.p.claimed_by != &"static": continue
			s.from = by_way * (s.from as Transform3D)
			list.append(s.p)
	for p in list:
		p.global_transform = (by_way * p.global_transform).orthonormalized()
		p.reset_physics_interpolation()
		Props.follow_room(p)


## Small things that stand where the cat is now find out about it.
func _make_room(c: Cat) -> void:
	for p in Props.near(c.global_position + Vector3.UP * 0.1, 0.22):
		if p == what or p.carried or p.freeze or p.mass > 1.5: continue
		var out := p.center() - c.global_position
		out.y = 0.0
		p.shove(p.center(), (out.normalized() * 0.9 + Vector3.UP * 0.5) * p.mass)


# =====================================================================  where

func _free(at: Vector3, radius: float, mask := World.SOLID) -> bool:
	(_ball.shape as SphereShape3D).radius = radius
	_ball.collision_mask = mask
	_ball.transform.origin = at
	return cat().space.intersect_shape(_ball, 1).is_empty()


## The floor under a point, or null when it is not flat or not there.
func _floor(p: Vector3, up: float, down: float) -> Variant:
	var h := cat().ray(p + Vector3.UP * up, p + Vector3.DOWN * down)
	return h.position if not h.is_empty() and (h.normal as Vector3).y > 0.92 else null


## A place for four paws beside a thing, with the nose towards it: first on the same board, else on the floor in front. Null: there is none.
func place_by(thing: Node3D) -> Variant:
	var c: Vector3 = (thing as Prop).center() if thing is Prop else thing.global_position
	var best: Variant = null
	var most := -100.0
	_scary = Props.near(c, 1.3).filter(func(p: Prop) -> bool: return p.kind == &"cucumber")          # it would leave again at once
	for on_board: bool in [true, false]:
		for far: float in ([0.27, 0.33, 0.40, 0.50] if on_board else [0.35, 0.5, 0.7, 0.95, 1.25]):
			for i in 16:
				var a := TAU * i / 16.0
				var out := Vector3(cos(a), 0, sin(a))
				var at: Variant = _floor(c + out * far, 0.10, 0.12 if on_board else 2.6)
				if at == null: continue
				var p: Vector3 = at
				var good := _judge(p, out, c) - far * 1.5
				if good > most:
					most = good
					best = Transform3D(Basis(Vector3.UP, atan2(out.x, out.z)), p + Vector3.UP * 0.005)
		if best != null: return best
	return null


func _judge(p: Vector3, out: Vector3, can: Vector3) -> float:
	if not Props.INSIDE.has_point(p + Vector3.UP * 0.1) or not _free(p + Vector3.UP * 0.115, 0.085) or not _free(p + Vector3.UP * 0.21, 0.07): return -1000.0
	for along: float in [-0.12, 0.12]:           # the board must be long enough for the hind legs
		var q: Variant = _floor(p + out * along, 0.10, 0.05)
		if q == null or not _free(p + out * along + Vector3.UP * 0.13, 0.055): return -1000.0
	if not cat().ray(p + Vector3.UP * 0.16, Vector3(can.x, can.y + 0.04, can.z)).is_empty(): return -1000.0
	var good := 0.0
	if not _free(p + Vector3.UP * 0.12, 0.10, World.L_PROPS): good -= 0.5
	if not _free(p + Vector3.UP * 0.6, 0.45, World.L_HUMAN): good -= 0.8
	for l: Prop in _scary: if is_instance_valid(l) and l.center().distance_to(p) < 0.62: good -= 1.0
	if Toaster.now and Vector2(Toaster.now.global_position.x - p.x, Toaster.now.global_position.z - p.z).length() < 0.34: good -= 0.6
	for side: float in [-0.9, 0.9]: good += 0.4 * _way(p + Vector3.UP * 0.25, atan2(out.x, out.z) + side)
	return good


## How much of the place for the camera is free, 0 .. 1, when it looks into this direction.
func _way(from: Vector3, yaw: float) -> float:
	var back := Vector3(sin(yaw), 0.38, cos(yaw)).normalized() * 1.2
	var h := cat().ray(from, from + back)
	return 1.0 if h.is_empty() else from.distance_to(h.position) / 1.2


## From the side, so that one sees the cat, the can, and Robin when Robin is there.
func _view(c: Cat) -> float:
	if c.camera.eyes: return c.yaw
	var best := c.yaw
	var most := -1.0
	var h := World.human
	for off: float in [0.9, -0.9, 0.5, -0.5, 1.4, -1.4, 0.0, 2.2, -2.2]:
		var y := c.yaw + off
		var good := _way(c.global_position + Vector3.UP * 0.22, y) - absf(absf(off) - 0.9) * 0.12
		if h and h.global_position.distance_to(c.global_position) < 3.0:
			var to := h.global_position - c.global_position
			good += 0.35 * Vector2(-sin(y), -cos(y)).dot(Vector2(to.x, to.z).normalized())
		if good > most:
			most = good
			best = y
	return wrapf(best, -PI, PI)
