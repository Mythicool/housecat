class_name Sled
extends ToyBody
## An open box or a basket with a cat in it. Get in with the key "use", then the stick ahead: the front paws paddle over the rim, and it goes. The stick turns it, Robin's shins stop it.
## A cat that jumps in at a run slides on with it. At more than 3 m/s into something hard the cat goes on alone. The jump key leaves it, and it slides on empty.
##   Sled.box(parent, at, size)          a cardboard box with open flaps
##   Sled.of(parent, at, title)          an empty one: call solid() and core() and give it its looks, then set `half`, `deck`, `ways`

const PULL := 15.0               ## metres per second², at the best moment of a stroke
const STROKE := 2.7              ## strokes per second
const FAST := 4.0                ## metres per second on a smooth floor, SLOW on a carpet
const SLOW := 1.6
const ON_SNOW := 5.5
const TURN := 3.2                ## radians per second
const THROWS := 3.0              ## a hit harder than this throws the cat over the rim
const WITH_CAT := 5.6            ## kilograms

static var all: Array[Sled] = []
static var _places := {}         ## title -> place in the saved life, also for boxes that come later
static var _told := false

var half := Vector2(0.28, 0.26)  ## of the floor
var deck := 0.012                ## height of its floor
var rim := 0.36
var ways: Array[float] = [0.0, PI * 0.5, PI, -PI * 0.5]          ## how a cat may sit in it
var words := "Get in the box"
var light := 1.0                 ## kilograms without the cat
var rider: Cat
var gone := 0.0                  ## metres of this ride
var way := 0.0                   ## the way ahead, in the space of the box
var tilt := Vector3.UP           ## the way up of the ground below it, on a hill of snow (SnowSled)
var _phase := 0.0
var _slide := Vector3.ZERO       ## the cat in the box goes on when it stops
var _calm := 0.0
var _paddle := 0.0
var _lean := 0.0
var _out := -9.0                ## when a cat has jumped out: it does not get in again by landing in it at once
var _rowing := false
var _look_for_door := 0.0
var _guide := Vector3.ZERO
var _away := -1.0                ## when it flew over the rail of the porch
var _jam := 0.0                 ## seconds of paddling without getting anywhere
var nest: Nest


## The key "use" sits down in it, ready to paddle. Held "rest" sleeps in it (_nap).
class Nest extends Uses.Nest:
	var sled: Sled
	var naps := false
	func can(cat: Cat) -> bool:
		if sled.rider or sled.global_basis.y.y < 0.95: return false
		if sled.awake:                             # whoever runs at it gives it a push: it has not to wait until the box lies still
			var p := sled.global_position
			if sled.linear_velocity.length() > 0.35 or cat.ray(p + Vector3.UP * 0.02, p + Vector3.DOWN * 0.04, World.SOLID).is_empty(): return false
			sled._good = sled.global_transform         # here it lies from now on, also in the saved life
			sled._sleep()
			sled._rested()
		spot = sled.seat(cat)
		return super(cat)
	func begin(cat: Cat) -> void:
		super(cat)
		if not Sled._told and sled.deck < 0.05:
			Sled._told = true
			Bus.thought.emit("Fits. And it slides.", 3.0)
	func tick(cat: Cat, dt: float) -> bool:
		if naps: time = maxf(time, 2.2)                  # the key was held long enough already
		if naps or time < 0.10: return super(cat, dt)
		_in.call_deferred(cat)
		return false
	func _in(cat: Cat) -> void: if is_instance_valid(cat) and cat.mode == Cat.Mode.GROUND: sled.mount(cat)          # whoever has jumped in the meantime wants to jump
	func end(cat: Cat) -> void:
		naps = false
		if cat.mode == Cat.Mode.GROUND and cat.wish.length() > 0.4 and not Input.is_action_pressed(&"jump"): _in.call_deferred(cat)


class Places extends RefCounted:
	func pack() -> Dictionary:
		var d := {}
		for s in Sled.all: if is_instance_valid(s): d[s.title] = s.pack()
		return d
	func unpack(d: Dictionary) -> void:
		Sled._places = d
		for s in Sled.all: if is_instance_valid(s): s.unpack(d.get(s.title, {}))


static var _said_at := -9.0


static func steps() -> Array:
	return [
		{"at": 582, "name": "Waxing the boxes", "run": func() -> void:
			for s in all: if is_instance_valid(s): s.move_in()},
		{"at": 726, "name": "Fitting into boxes", "run": func() -> void:
			if World.sim: (World.sim as Sim).keepers["sleds"] = Places.new()
			HumanMind.add_scene(&"box_heels", _heels)
			for s in all: if is_instance_valid(s): s.begin()},
	]


static func of(parent: Node3D, at: Transform3D, named: String) -> Sled:
	var s := Sled.new()
	s.name = named.capitalize().replace(" ", "")
	s.title = named
	s.transform = at
	parent.add_child(s)
	return s


## The moving box of cardboard, s: width, height, depth. named: its name in the saved life.
static func box(parent: Node3D, at: Transform3D, s: Vector3, named: String) -> Sled:
	var b := of(parent, at, named)
	var k := Kit.new()
	var paper := KitchenParts.m(k, &"cardboard")
	var tone := Mats.color(&"cardboard")
	var wall := func(size: Vector3, place: Transform3D) -> void:
		k.box(size, place, paper, 0.003)
		b.solid(size, place, &"paper", tone)
	wall.call(Vector3(s.x, 0.008, s.z), Kit.put(0, 0.004, 0))
	for side: float in [-1.0, 1.0]:
		wall.call(Vector3(0.008, s.y, s.z), Kit.put(side * (s.x * 0.5 - 0.004), s.y * 0.5, 0))
		wall.call(Vector3(s.x - 0.016, s.y, 0.008), Kit.put(0, s.y * 0.5, side * (s.z * 0.5 - 0.004)))
		# the flaps hang out and down
		wall.call(Vector3(0.15, 0.006, s.z - 0.012), Kit.put(side * (s.x * 0.5 + 0.053), s.y - 0.052, 0, 0, 0, -side * 35.0))
		wall.call(Vector3(s.x - 0.012, 0.006, 0.15), Kit.put(0, s.y - 0.052, side * (s.z * 0.5 + 0.053), 0, side * 35.0))
	for i in 4: k.box(Vector3(0.065 + (i % 2) * 0.022, 0.003, 0.0005), Vector3(-0.04, 0.16 + i * 0.018, s.z * 0.5 + 0.0004), KitchenParts.m(k, &"cardboard", Color("5d503f")), 0.0)
	k.build(b, "OpenMovingBox")
	b.hollow(Vector2(s.x, s.z) * 0.5, s.y)
	b.half = Vector2(s.x, s.z) * 0.5
	b.rim = s.y
	b.solids.set_meta("scratch", true)
	return b


## Floor and four walls of the moving body, thicker than they look.
func hollow(h: Vector2, high: float, thick := 0.02) -> void:
	var plate := BoxShape3D.new()
	plate.size = Vector3(h.x * 2.0 - 0.02, 0.016, h.y * 2.0 - 0.02)
	core(plate, Kit.put(0, LIFT + 0.008, 0))
	for side: float in [-1.0, 1.0]:
		var a := BoxShape3D.new()
		a.size = Vector3(thick, high - LIFT, h.y * 2.0)
		core(a, Kit.put(side * (h.x - thick * 0.5), (high + LIFT) * 0.5, 0))
		var b := BoxShape3D.new()
		b.size = Vector3(h.x * 2.0, high - LIFT, thick)
		core(b, Kit.put(0, (high + LIFT) * 0.5, side * (h.y - thick * 0.5)))
	for x: float in [-0.8, 0.8]:
		for z: float in [-0.8, 0.8]: feet.append(Vector3(h.x * x, 0.0, h.y * z))
	wide = h.length() * 0.9


func _init() -> void:
	super()
	mass = light
	gravity_scale = 1.45
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, 0.10, 0)
	all.append(self)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE: all.erase(self)


func begin() -> void:
	solids.set_meta("warm", has_meta("warm"))
	if not has_meta("warm"): solids.remove_meta("warm")
	if nest: return
	if World.sim: Bus.day_started.connect(func(_day: int) -> void: go_home())
	if _places.has(title): unpack(_places[title])
	var cat := World.cat as Cat
	if cat == null: return
	Toys.on_landing(_landed)
	nest = Nest.new()
	nest.sled = self
	nest.prompt = words
	nest.rank = 2.4
	nest.put_on(self, Vector3(0, deck + 0.05, 0), 0.42 if rim > 0.3 else 0.30)


## Where a cat sits that comes from here, in the world.
func seat(cat: Cat) -> Transform3D:
	var best := ways[0]
	var mine := global_basis.get_euler().y
	for w in ways: if absf(angle_difference(mine + w, cat.yaw)) < absf(angle_difference(mine + best, cat.yaw)): best = w
	return global_transform * Transform3D(Basis(Vector3.UP, best), Vector3(0, deck + 0.004, 0))


func holds(cat: Cat) -> bool:
	var p := global_transform.affine_inverse() * cat.global_position
	return absf(p.x) < half.x + 0.04 and absf(p.z) < half.y + 0.04 and p.y > -0.05 and p.y < rim


# =====================================================================  the cat

## In at a run: the box slides on with it.
func _landed(on: Node, v: Vector3) -> void:
	var cat := World.cat as Cat
	if rider or Props.now() < _out + 0.9 or on != solids and on != self or not holds(cat) or v.length() < 1.2 and linear_velocity.length() < 0.8 or cat.acts.is_busy(): return
	mount(cat)
	linear_velocity += Vector3(v.x, 0, v.z) * 0.8


func mount(cat: Cat) -> void:
	if rider or cat.mode == Cat.Mode.CARRIED or not holds(cat): return
	var at := global_transform.affine_inverse() * seat(cat)
	wake()
	if not cat.ride(self, at, &"loaf"): return
	rider = cat
	_away = -1.0
	way = at.basis.get_euler().y
	gone = 0.0
	_slide = Vector3.ZERO
	_calm = 0.0
	mass = WITH_CAT
	add_collision_exception_with(cat)
	cat.add_collision_exception_with(solids)


func ride_words() -> String: return "Jump out"


func steer(cat: Cat, _stick: Vector2, dt: float) -> void:
	var rows := cat.wish.length() > 0.25
	_rowing = rows
	if rows and not awake: wake()
	_look_for_door -= dt
	if not rows: _guide = Vector3.ZERO
	elif _look_for_door <= 0.0:
		_through_door()
		_guide = _to_middle(cat.wish)
	_calm = 0.0 if rows or linear_velocity.length() > 0.25 else _calm + dt
	_paddle = 0.45 if rows else _paddle - dt
	var up := _paddle > 0.0                                                    # on its hind legs, both front paws over the rim
	cat.stunt.how = (&"scratch" if rim > 0.3 else &"dig") if up else &"loaf"
	_lean = move_toward(_lean, 1.0 if up else 0.0, dt * 5.0)
	# the cat in the box slides ahead when the box stops
	_slide = _slide.lerp(Vector3.ZERO, 1.0 - exp(-4.0 * dt))
	cat.stunt.at.origin = Vector3(0, deck + 0.004, 0) + _slide + Basis(Vector3.UP, way) * Vector3.FORWARD * _lean * maxf(minf(half.x, half.y) - 0.185, 0.0)
	gone += linear_velocity.length() * dt
	var m := Toys.motion()
	if m:
		m.mood_playful = 0.8
		m.mood_scared = move_toward(m.mood_scared, 0.5 if grounded == 0 else 0.0, dt * 4.0)
	if global_basis.y.y < 0.45: _throw(cat, linear_velocity * 0.5 + Vector3.UP * 1.5, &"")                 # it has tipped over
	elif _calm > 0.8 and (not awake or _calm > 2.5) and Input.is_action_pressed(&"rest"): _nap(cat)


## A leaf that stands half open is in the way of the box: the bow pushes it wide open.
func _through_door() -> void:
	_look_for_door = 0.2
	if World.house == null: return
	for d: Door in (World.house.get("doors") as Dictionary).values():
		if d.locked or d.speed > 0.5 or d.angle < 0.2 or d.angle > 1.5 or d._goal >= 0.0: continue              # a hand moves it already
		var robin := World.human as Human
		if robin and robin.trip and robin.trip.holds_door(d): continue
		var at := d.pose_at(0.0) * Vector3(d.wide * 0.5, 0.0, 0.0)
		if Vector2(at.x - global_position.x, at.z - global_position.z).length() > 1.25: continue
		d.open_to(100.0, 4.0)
		Sfx.play(&"door_bump", d.global_position + Vector3.UP, -6.0)


## A box is nearly as wide as a door. Whoever steers it through one gets a little help to the middle of the opening, metres per second².
func _to_middle(wish: Vector3) -> Vector3:
	for o: Dictionary in Plan.OPENINGS.values():
		if o.kind == "window" or float(o.to - o.from) > 1.6: continue
		var p := global_position
		var off := (p.z if o.run == "x" else p.x) - float(o.at)
		var aside := (p.x if o.run == "x" else p.z) - float(o.from + o.to) * 0.5
		var on := wish.z if o.run == "x" else wish.x
		if absf(off) > 0.75 or absf(aside) > 0.6 or absf(on) < 0.4 or absf(off) > 0.3 and off * on > 0.0: continue
		var help := -clampf(aside * 5.0, -1.0, 1.0) * 11.0
		return Vector3(help, 0, 0) if o.run == "x" else Vector3(0, 0, help)
	return Vector3.ZERO


## The key "rest": asleep in it, as before.
func _nap(cat: Cat) -> void:
	_part(cat)
	cat.get_off()
	await get_tree().create_timer(0.25, true, true).timeout
	if is_instance_valid(nest) and cat.mode == Cat.Mode.GROUND and not awake and nest.can(cat):
		nest.naps = true
		cat.do_verb(nest.verb, nest)


## The jump key.
func get_off(cat: Cat) -> Vector3:
	var v := linear_velocity
	_out = Props.now()
	var ahead := _free_side(cat, cat.wish.normalized() if cat.wish.length() > 0.3 else cat.ahead())
	_throw(cat, Vector3(v.x, 0, v.z) + ahead * 1.3 + Vector3.UP * 4.1, &"")           # faster than the box, or it lands in it again
	linear_velocity = v * 0.8
	return Vector3.ZERO


## The side nearest to this one where no chair and no wall throws the cat back into the box.
static func _free_side(cat: Cat, want: Vector3) -> Vector3:
	for a: float in [0.0, 0.6, -0.6, 1.2, -1.2, 1.9, -1.9, 2.6, -2.6]:
		var d := want.rotated(Vector3.UP, a)
		var free := true
		for y: float in [0.25, 0.48]: free = free and cat.ray(cat.global_position + Vector3.UP * y, cat.global_position + Vector3.UP * y + d * 0.95).is_empty()
		if free: return d
	return want


func _throw(cat: Cat, v: Vector3, by: StringName) -> void:
	_part(cat)
	cat.launch(v, by)


func _part(cat: Cat) -> void:
	rider = null
	_rowing = false
	mass = light
	var m := Toys.motion()
	if m:
		m.mood_playful = 0.0
		m.mood_scared = 0.0
	if gone > 1.0: Toys.trick(&"sled", _trick_words(), mini(int(gone) * 10, 80), global_position)
	gone = 0.0
	get_tree().create_timer(0.4, true, true).timeout.connect(func() -> void:
		if not is_instance_valid(cat) or rider: return
		remove_collision_exception_with(cat)
		cat.remove_collision_exception_with(solids))


func _trick_words() -> String: return "%s sled %d m" % ["Basket" if has_meta("warm") else "Box", int(gone)]


func _throw_off() -> void:
	if rider: _throw(rider, Vector3.UP * 2.5, &"")


## Over the rail of the porch: it lies in the snow of the garden for a while, then somebody has brought it back.
func _lose() -> void:
	if Porch.now and global_position.z > Porch.Z0 and Porch.beyond(global_position.x, global_position.z) < 9.0:
		if _away < 0.0: _away = Props.now()
		if Props.now() - _away < 5.0: return
	_away = -1.0
	super()


# =====================================================================  the box

func _is_watched() -> bool: return rider != null


func _look_after() -> void:
	if rider and rider.mode != Cat.Mode.RIDE: _part(rider)


func _may_rest() -> bool: return _away < 0.0 and not _rowing and (rider == null or _calm > 0.6)


func _roll(s: PhysicsDirectBodyState3D, dt: float) -> void:
	if rider and rider.mode != Cat.Mode.RIDE: _part(rider)                     # a hand has taken it
	var up := s.transform.basis.y
	var w := s.angular_velocity
	# it wants to stand upright: the cat holds it in balance. Over an edge that is not enough
	var hold := 60.0 * grounded / maxf(feet.size(), 1.0) if up.y > 0.5 else (22.0 if s.linear_velocity.length() < 0.6 else 6.0)
	var lean := tilt
	if grounded > 0 and rider:                       # it leans into the curve, and every stroke lifts the bow
		var bow := s.transform.basis * (Basis(Vector3.UP, way) * Vector3.FORWARD)
		lean = (tilt + bow.cross(Vector3.UP) * w.y * 0.03 - bow * (0.13 * maxf(sin(_phase * TAU), 0.0) if _rowing else 0.0)).normalized()
	w += up.cross(lean) * hold * dt
	var flat_w := Vector3(w.x, 0, w.z) * exp(-(7.0 if grounded > 0 else 0.6) * dt)
	w = Vector3(flat_w.x, w.y, flat_w.z)
	if grounded > 0:
		var v := s.linear_velocity
		var flat := Vector3(v.x, 0, v.z)
		var was := flat.length()                 # what is left of the last stroke. After the next one a wedged box would look fast
		var soft := floor_surf == &"carpet" or floor_surf == &"fabric"
		var snow := floor_surf == &"snow"        # the porch: nothing holds it there (SnowSled)
		var most := SLOW if soft else (ON_SNOW if snow else FAST)
		var ahead := s.transform.basis * (Basis(Vector3.UP, way) * Vector3.FORWARD)
		ahead.y = 0.0
		ahead = ahead.normalized()
		if rider and _rowing:
			var wish := rider.wish
			var off := ahead.signed_angle_to(wish, Vector3.UP)
			w.y = move_toward(w.y, clampf(off * 5.0, -TURN, TURN), 16.0 * dt)
			_phase += STROKE * dt
			if _phase >= 1.0:
				_phase -= 1.0
				_stroke()
			var pull := maxf(sin(_phase * TAU), 0.0) * PULL * maxf(cos(off), 0.0) * minf(wish.length(), 1.0)
			if flat.dot(ahead) < most: flat += ahead * pull * dt
			flat += _guide * dt
			# wedged between two things: a jerk of the whole cat, whichever way it wants to go
			_jam = _jam + dt if was < 0.22 and absf(s.angular_velocity.y) < 0.6 else 0.0
			if _jam > 0.5:
				_jam = 0.0
				flat = wish.normalized() * 1.9
				v.y = 1.7
				w.y = signf(off if absf(off) > 0.1 else randf() - 0.5) * 3.5
				_stroke()
		else: w.y = move_toward(w.y, 0.0, 3.0 * dt)
		var along := ahead * flat.dot(ahead)
		var side := (flat - along).move_toward(Vector3.ZERO, (1.6 if snow else (5.0 if rider else 1.5)) * dt)
		var drag := (3.4 if soft else (0.30 if snow else 0.75)) if rider else (4.5 if soft else (0.6 if snow else 1.9))
		if flat.length() > most: drag += (flat.length() - most) * 3.0
		flat = (along + side).move_toward(Vector3.ZERO, drag * dt)
		s.linear_velocity = Vector3(flat.x, v.y, flat.z)
	s.angular_velocity = w.limit_length(9.0)


## One stroke of the paws over the rim.
func _stroke() -> void:
	Toys.sound(&"sled_scrape", &"skid_soft" if floor_surf == &"carpet" else (&"skid_tile" if floor_surf == &"tile" else &"skid_wood"), global_position, -5.0, 0.8 + linear_velocity.length() * 0.08)
	World.noise(global_position, 0.22, &"sled", self)


## Into the heels of Robin: they look down and say something, and from 1.1 metres per second on it takes their feet away.
func _bumps(h: Human, speed: float) -> void:
	if speed >= 1.1 and h.slip(&"sled", _was): return
	if speed < 0.45 or h.mind == null or h.motion.posture != &"stand" or World._time - _said_at < 3.0: return
	_said_at = World._time
	h.mind.want(&"box_heels", HumanMind.REACT, self, 1.5)


static func _heels(s: MindScene) -> void:
	s.most = 5.0
	s.human.stop()
	s.look(s.thing())
	s.human.crouch(24.0, 0.0)
	await s.wait(maxf(s.human.say(["Oh! A box.", "Ow, my HEELS.", "The box is ALIVE.", "Excuse me?"].pick_random(), &"surprised") * 0.8, 1.1))
	if s.over: return
	s.look(World.cat)
	await s.wait(0.7)


func _hit(what: Object, at: Vector3, speed: float, _normal: Vector3) -> void:
	Sfx.impact(solids.get_meta("surf", &"paper"), World.surface(what), speed, at, 0.5)
	World.noise(at, clampf(speed * 0.13, 0.1, 0.6), &"bump", self)
	var little := what is Prop and (what as Prop).mass < 2.5
	if what is Prop: (what as Prop).touch(&"cat")
	elif what is CollisionObject3D and (what as CollisionObject3D).collision_layer & World.L_HUMAN:
		var who := what as Node                             # the solid shape is a child of the person, and there are visitors too
		while who and not who is Human: who = who.get_parent()
		if who and who == World.human: _bumps(who as Human, speed)
		elif who and speed > 1.8: (who as Human).slip(&"sled", _was)
	elif what.has_method(&"shove"): what.call(&"shove", at, _was * mass * 0.5)
	if rider == null or little: return
	if rider.camera: rider.camera.kick(clampf(speed * 0.09, 0.05, 0.4))
	if speed > THROWS:
		var v := Vector3(_was.x, 0, _was.z) * 0.8 + Vector3.UP * 3.9
		_throw.call_deferred(rider, v, &"sled")
		Bus.moment.emit(0.4, at)
	else: _slide += (global_basis.inverse() * _was).limit_length(1.0) * minf(speed * 0.045, 0.10) * Vector3(1, 0, 1)
