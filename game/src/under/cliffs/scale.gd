extends Node3D
## The great brass scale below the porcelain cliffs. What lands on one pan throws what lies on the other: weight times speed counts, so heavy or high means far.
## The beam is a real pendulum with stops. The pans only carry, the throw itself is given to the cat with Cat.launch and to loose things as a push.
##   scale.hit(1, 40.0)                        something has landed on the south pan with 40 newton seconds (a cat from 9 m has 46)
##   scale.seat(0, me)                         me lies in the north pan. When the pan is thrown, me.thrown(v: Vector3) is called, and me has left it
##   scale.spot(1)                             the middle of the south pan, now
##   scale.threw                               signal: from which pan, how fast, and who flew (nodes)
## Pan 0 is the north one (z -3.2), pan 1 the south one (z 3.2).

signal threw(pan: int, speed: float, who: Array)
signal landed(pan: int, push: float, by: Node3D)          ## something has come down on a pan. by: null for wind and for what broke at once
signal flattened(pan: int)

const Look := preload("res://src/under/cliffs/scale_look.gd")

const AT := Vector3(42.5, 1.8, 0.0)            ## between the pans, at the height of their floor
const ARM := 3.2
const WIDE := 0.95                             ## radius of a pan with its rim
const FLAT := 0.74                             ## and of its floor
const RIM := 0.11
const STEEPEST := 0.236                        ## radians. A pan goes 0.75 m up and down
const SPRING := 30.0                           ## the beam swings once in 1.15 s
const CALM := 2.1
const BOUNCE := 0.32                           ## of the beam at its stops
const FASTEST := 10.8                          ## metres per second, a little below what Cat.launch allows
const ROOM := 0.9                              ## what is lower than this above a pan belongs to it
const HARD := 1.2                              ## metres per second: slower than that nothing "lands"
const THROWS := 3.4                            ## a slower throw is only a nudge
const GOOD := 8.0                              ## and from here on it is worth slow motion
const LEAN := deg_to_rad(17.0)                 ## the way up leans that much towards the middle of the hall
const TURN := deg_to_rad(25.0)                 ## and the stick turns it by so much
const SOFT_UP := 5.6                           ## metres per second²: a thrown cat hangs in the dusty air for longer
const SOFT_DOWN := 8.6
const FORGETS := 6.0                           ## seconds without a throw until the scale is nearly level, whatever lies on it

var throws := 0
var tilt := 0.0                                ## radians, + = the south pan is low
var spin := 0.0

var _crooked := 0.03
var _kick := 0.0                               ## the beam starts two ticks after the cat: a floor that rises adds its own speed to whoever leaves it
var _kick_in := 0
var _quiet := 99.0                             ## seconds since the last throw
var _beam: AnimatableBody3D
var _needle: Node3D
var _chains: Array[Node3D] = []
var _pans: Array[AnimatableBody3D] = []
var _rooms: Array[Area3D] = []
var _seated: Array[Array] = [[], []]
var _falls := {}                               ## body -> metres per second downwards in the last tick, and its weight then
var _free := {}                                ## body -> seconds: it has just been thrown or counted
var _flies := false                            ## the cat is on its way because of us
var _rng := RandomNumberGenerator.new()


func build(under: Node3D) -> void:
	name = "Scale"
	add_to_group(&"under_blow")
	_rng.seed = 42
	await Look.prepare(under)
	await Look.stand(self, under)
	_beam = _carrier("Beam", Vector3(AT.x, Look.PIVOT, 0.0))
	_shape(_beam, _box(Vector3(0.18, 0.20, 5.6)), Transform3D.IDENTITY)
	await Look.beam(_beam, under)
	for i in 2:
		var p := _carrier("Pan%d" % i, _place(i))
		_shape(p, _drum(FLAT + 0.04, 0.07), Transform3D(Basis.IDENTITY, Vector3(0, -0.035, 0)))
		for j in 18:
			var a := TAU * j / 18.0
			_shape(p, _box(Vector3(0.26, 0.035, 0.36)), Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.BACK, 0.48), Vector3(cos(a) * 0.835, 0.035, sin(a) * 0.835)))
		await Look.pan(p, under)
		_pans.append(p)
		_rooms.append(_room(i))
	_needle = await Look.needle(self, under)
	for i in 2: _chains.append(await Look.chain(self, under))
	_move()
	Bus.spilled.connect(_keep)


## What runs out of a jar in a pan belongs to the pan and goes up and down with it. The spill itself only knows the height that the pan had in this moment.
func _keep(_kind: StringName, at: Vector3, _liters: float, _by_cat: bool) -> void:
	for p in _pans:
		if not _is_over(p, at): continue
		for n: Node in get_tree().get_nodes_in_group(&"mess"):
			if n.get_parent() == World.props and n is Node3D and _is_over(p, (n as Node3D).global_position): n.reparent(p)


static func _is_over(pan: Node3D, at: Vector3) -> bool:
	var off := at - pan.global_position
	return Vector2(off.x, off.z).length() < WIDE and off.y > -0.1 and off.y < ROOM


## Nothing of the last visit is left.
func calm() -> void:
	tilt = _crooked
	spin = 0.0
	_kick_in = 0
	_quiet = 99.0
	_falls.clear()
	_free.clear()
	_flies = false
	if _pans.size() == 2:
		_move()
		for n: Node3D in [_beam, _pans[0], _pans[1]]: n.reset_physics_interpolation()


func spot(pan: int) -> Vector3: return _pans[pan].global_position


func seat(pan: int, who: Node3D) -> void:
	if not _seated[pan].has(who): _seated[pan].append(who)


func leave_seat(who: Node3D) -> void:
	for s in _seated: s.erase(who)


# --- the bodies ---

func _carrier(called: String, at: Vector3) -> AnimatableBody3D:
	var b := AnimatableBody3D.new()
	b.name = called
	b.position = at
	b.collision_layer = World.L_FURNITURE
	b.collision_mask = 0
	Kit.mark(b, &"metal")
	b.set_meta(&"dust", 0.0)
	add_child(b)
	return b


static func _box(size: Vector3) -> BoxShape3D:
	var s := BoxShape3D.new()
	s.size = size
	return s


static func _drum(radius: float, high: float) -> CylinderShape3D:
	var s := CylinderShape3D.new()
	s.radius = radius
	s.height = high
	return s


static func _shape(b: CollisionObject3D, s: Shape3D, at: Transform3D) -> void:
	var c := CollisionShape3D.new()
	c.shape = s
	c.transform = at
	b.add_child(c)


## The room above a pan, over its whole way. It feels the cat and loose things.
func _room(pan: int) -> Area3D:
	var a := Area3D.new()
	a.name = "Room%d" % pan
	a.collision_layer = 0
	a.collision_mask = World.L_PROPS | World.L_CAT
	a.monitorable = false
	a.position = Vector3(AT.x, AT.y + 0.45, _side(pan) * ARM)
	_shape(a, _drum(WIDE + 0.05, 3.0), Transform3D.IDENTITY)
	add_child(a)
	return a


static func _side(pan: int) -> float: return -1.0 if pan == 0 else 1.0


func _place(pan: int) -> Vector3:
	return Vector3(AT.x, AT.y - _side(pan) * sin(tilt) * ARM, _side(pan) * cos(tilt) * ARM)


# --- in every tick ---

func _physics_process(dt: float) -> void:
	if _pans.size() < 2: return
	_quiet += dt
	for b: Variant in _free.keys():
		_free[b] -= dt
		if _free[b] <= 0.0 or not is_instance_valid(b): _free.erase(b)
	var load := [0.0, 0.0]
	for i in 2: load[i] = _feel(i)
	_swing(dt, load)
	_carry_cat(dt)


## Who is above this pan, who has just landed on it. Returns the weight that lies there.
func _feel(pan: int) -> float:
	var top := _pans[pan].global_position
	var here := {}
	var lies := 0.0
	for b in _rooms[pan].get_overlapping_bodies():
		var down := -_speed(b).y
		here[b] = [down, _weight(b), pan]
		if down < HARD and _low(b) < top.y + ROOM: lies += _weight(b)
	for b: Variant in _falls.keys():
		var was: Array = _falls[b]
		if was[2] != pan: continue
		_falls.erase(b)
		if was[0] < HARD or _free.has(b): continue
		var gone: bool = not is_instance_valid(b) or b is Prop and (b as Prop).is_broken
		if gone or here.has(b) and here[b][0] < was[0] * 0.5 and _low(b) < top.y + ROOM:
			if is_instance_valid(b): _free[b] = 0.4
			hit(pan, was[0] * was[1], b if is_instance_valid(b) else null)
	_falls.merge(here, true)
	for s: Variant in _seated[pan]: if is_instance_valid(s): lies += float((s as Node).get_meta(&"kg", 4.0))
	return lies


static func _speed(b: Node3D) -> Vector3:
	return (b as RigidBody3D).linear_velocity if b is RigidBody3D else (b as Cat).velocity if b is Cat else Vector3.ZERO


static func _weight(b: Node3D) -> float:
	return (World.cat as Cat).weight if b is Cat or b is CatFlop else (b as RigidBody3D).mass if b is RigidBody3D else 0.0


## The height of its lowest point.
static func _low(b: Node3D) -> float:
	if b is Prop: return ((b as Prop).global_transform * (b as Prop).look.box).position.y
	return b.global_position.y - (CatFlop.THICK if b is CatFlop else 0.0)


func _swing(dt: float, load: Array) -> void:
	var forgets := lerpf(1.0, 0.25, smoothstep(FORGETS - 2.0, FORGETS, _quiet))
	var goal := _crooked + clampf((load[1] - load[0]) / 8.0, -0.8, 0.8) * STEEPEST * forgets
	if _kick_in > 0:
		_kick_in -= 1
		if _kick_in == 0: spin += _kick
	spin += (-SPRING * (tilt - goal) - CALM * spin) * dt
	tilt += spin * dt
	if absf(tilt) > STEEPEST:
		tilt = signf(tilt) * STEEPEST
		if absf(spin) > 0.5: _clang(absf(spin))
		spin *= -BOUNCE
	_move()


func _move() -> void:
	_beam.transform = Transform3D(Basis(Vector3.RIGHT, tilt), Vector3(AT.x, Look.PIVOT, 0.0))
	for i in 2: _pans[i].position = _place(i)
	if _needle: _needle.rotation.x = -tilt * 3.4
	for i in _chains.size(): Look.hang(_chains[i], _side(i), tilt)


func _clang(speed: float) -> void:
	var at := spot(1 if tilt > 0.0 else 0)
	Sfx.impact(&"metal", &"metal", 1.0 + speed * 2.4, at, 1.3)
	if speed > 1.4: Sfx.play(&"gong", at, linear_to_db(clampf(speed * 0.16, 0.05, 0.5)), 1.5)


# --- the throw ---

## How fast a weight flies when this push arrives on the other side. Much more push gives only a little more speed: the beam bends and the stops ring.
static func speed_for(push: float, kg: float) -> float:
	var felt := push * 6.2 / (2.0 + maxf(kg, 0.1))
	return FASTEST * (1.0 - exp(-pow(maxf(felt, 0.0) / 22.0, 1.3)))


## push: weight times speed. by: who has landed there, null for wind.
func hit(pan: int, push: float, by: Node3D = null) -> void:
	var cat := World.cat as Cat
	var ours: bool = by == null or by is Cat or by is CatFlop or by is Prop and (by as Prop).by_cat()
	var speed := speed_for(push, 4.2)
	landed.emit(pan, push, by)
	World.noise(spot(pan), clampf(push / 45.0, 0.05, 1.0), &"scale", cat)
	if by != null and speed > THROWS and not (by is Cat or by is CatFlop) and _riders(pan).has(cat) and cat.mode == Cat.Mode.GROUND:
		_flatten(pan, speed)
		return
	_kick = _side(pan) * minf(speed * 0.85, 8.5) / ARM
	_kick_in = 2
	if speed < THROWS: return
	_quiet = 0.0
	throws += 1
	_crooked = _rng.randf_range(0.02, 0.05) * (1.0 if _rng.randf() < 0.5 else -1.0)
	Sfx.play(&"creak", AT, -4.0, 0.7)
	_throw(1 - pan, push, ours)


## The cat sits where the jar comes down. Nobody flies, and the other side goes up like a lift.
func _flatten(pan: int, speed: float) -> void:
	var cat := World.cat as Cat
	_quiet = 0.0
	spin += _side(pan) * 0.45
	cat.flop()
	if cat.camera: cat.camera.kick(clampf(speed * 0.04, 0.1, 0.4))
	Bus.trick.emit(&"scale_flat", "Heavy evidence", 20, cat.global_position)
	flattened.emit(pan)


## Everybody that lies in this pan now.
func _riders(pan: int) -> Array[Node3D]:
	var list: Array[Node3D] = []
	var top := _pans[pan].global_position.y
	for b in _rooms[pan].get_overlapping_bodies():
		if _free.has(b) or b is Prop and ((b as Prop).is_broken or (b as Prop).carried) or b is Cat and (b as Cat).mode == Cat.Mode.CARRIED: continue
		if absf(_speed(b).y) < 3.0 and _low(b) < top + ROOM and _low(b) > top - 0.3: list.append(b)
	for s: Variant in _seated[pan]: if is_instance_valid(s): list.append(s)
	return list


func _throw(pan: int, push: float, ours: bool) -> void:
	var cat := World.cat as Cat
	var flew: Array = []
	var best := 0.0
	var friend := false
	for b in _riders(pan):
		var is_cat := b is Cat or b is CatFlop
		var kg := float(b.get_meta(&"kg", 4.0)) if b in _seated[pan] else _weight(b)
		var v := speed_for(push, kg)
		if v < THROWS: continue
		best = maxf(best, v)
		flew.append(b)
		_free[b] = 0.6
		if is_cat:
			_throw_cat(cat, pan, v)
			continue
		var out := _way(_rng.randf_range(-0.12, 0.12)) * v
		friend = friend or b in _seated[pan] or b.has_meta(&"sleeps")
		if b in _seated[pan]:
			_seated[pan].erase(b)
			if b.has_method(&"thrown"): b.call(&"thrown", out)
		else: _throw_thing(b as RigidBody3D, out, ours)
	if flew.is_empty(): return
	threw.emit(pan, best, flew)
	if flew.any(func(b: Node3D) -> bool: return b is Cat or b is CatFlop):
		if friend: Bus.trick.emit(&"scale_fly", "Double launch", 85, cat.global_position)
		else: Bus.trick.emit(&"scale_fly", "Fair weight", 55, cat.global_position)
		if best >= GOOD: Bus.moment.emit(0.75, cat.global_position)


## Up, and a little towards the middle of the hall. turned: radians to the side.
static func _way(turned: float) -> Vector3:
	return Vector3.UP * cos(LEAN) + Vector3.LEFT.rotated(Vector3.UP, turned) * sin(LEAN)


func _throw_cat(cat: Cat, pan: int, v: float) -> void:
	var turned := 0.0
	if cat.wish.length() > 0.2: turned = clampf(Vector3.LEFT.signed_angle_to(cat.wish, Vector3.UP), -TURN, TURN)
	_pans[pan].add_collision_exception_with(cat)          # the pan comes up as fast as the cat, and must not hold its paws
	get_tree().create_timer(0.5, false, true).timeout.connect(func() -> void: if is_instance_valid(cat) and _pans.size() > pan: _pans[pan].remove_collision_exception_with(cat))
	cat.launch(_way(turned) * v, &"scale", Vector2(-3.0 if v > GOOD else 0.0, _rng.randf_range(-2.0, 2.0)))
	_flies = true
	cat.set_meta(&"taste", Vector2(0.9, 0.30))


func _throw_thing(b: RigidBody3D, v: Vector3, ours: bool) -> void:
	if b is Prop: (b as Prop).touch(&"cat" if ours else &"")
	b.sleeping = false
	b.linear_velocity = v
	b.angular_velocity = Vector3(_rng.randf_range(-4, 4), _rng.randf_range(-3, 3), _rng.randf_range(-4, 4))


## The dusty air carries a thrown cat for a while.
func _carry_cat(dt: float) -> void:
	if not _flies: return
	var cat := World.cat as Cat
	if cat.stunt.by != &"scale" or not cat.mode in [Cat.Mode.FALL, Cat.Mode.FLOP]:
		_flies = false
		cat.remove_meta(&"taste")
		return
	if cat.mode == Cat.Mode.FALL: cat.leap.push(Vector3.UP * maxf(cat.leap.pull() - (SOFT_UP if cat.velocity.y > 0.0 else SOFT_DOWN), 0.0) * dt)


## The cat goes home in the middle of a flight.
func let_go() -> void:
	if _flies and World.cat: World.cat.remove_meta(&"taste")
	calm()


# --- wind ---

func blown(from: Vector3, _way_of_wind: Vector3, power: float) -> void:
	var pan := 0 if from.distance_to(spot(0)) < from.distance_to(spot(1)) else 1
	if from.distance_to(spot(pan)) < 7.0: hit(pan, 48.0 * clampf(power, 0.0, 1.0))
