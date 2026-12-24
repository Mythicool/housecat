class_name CatBite
extends Node
## The teeth (node "Bite" of the cat). Key "mouth", held longer than HOLD: the cat bites into whatever is before its nose and does not let go until the key is up, whatever happens to it.
## A tap still picks up a small thing (CatMouth). The bite holds while the cat walks backwards, runs, jumps, lies limp, hangs in the air or is thrown.
##
## No joint of the engine: in every tick mouth and bitten place are pulled together by one impulse. The lighter side moves, and each side feels what it feels in nature (friction, walls, people).
## What can be bitten is a Grip, see cat_grips.gd: loose things, doors and drawers, toys, robot, curtain, fir tree, toilet paper, Robin's sock, what Robin holds, and whatever others register:
##   CatBite.finders.append(func(bite: CatBite, nose: Vector3, reach: float) -> Array: return [[grip, distance], ...])     smaller distance wins
##
##   cat.bite.on   what (Node3D)   grip   strain (0 .. 1, how hard it pulls)   spinning   towed (metres)   seize(grip)   let_go(why)
## Signals: bit(what), freed(what, why). why: key, torn, gone, spell, busy, thrown

signal bit(what: Node3D)
signal freed(what: Node3D, why: StringName)

const HOLD := 0.2                ## seconds until the key bites
const REACH := 0.35              ## from the nose to the thing
const TUG := 28.0                ## newtons: what the legs of a cat can pull (CatGround._tug). At this strain is 1
const JAW := 65.0                ## what the teeth hold then. It has to be more than the legs, or a running start would tear the cat off
const HANG := 190.0              ## what the teeth hold when the cat hangs on them: more than its weight and a jerk
const TOW := 70.0                 ## and when something tows it over the floor
const WHIRL := 85.0              ## and while it turns round like a hammer thrower
const TEAR := 0.9                ## metres between mouth and thing
const RATE := 13.0               ## how fast mouth and thing come together, 1/s
const HEAVY := 0.6               ## kilograms. More than that is dragged backwards, with the face to it
const FASTEST := 9.0             ## of a thrown thing, metres per second
const SPIN := 10.5               ## radians per second of the hammer throw

static var finders: Array[Callable] = []

var cat: Cat
var on := false
var what: Node3D
var grip: CatGrips.Grip
var strain := 0.0
var spinning := 0.0              ## 0 .. 1: how far the hammer throw has got
var towed := 0.0                 ## metres that something else has moved the cat
var held := 0.0                  ## seconds of this bite
var sack := false                ## thrown without bones by somebody else: it gets up by itself when it lies still
var hangs := false               ## the cat has lost its bones because it hangs on its teeth. Letting go gives them back
var cost_usec := 0
var _key := -1.0
var _tow_said := 0
var _anchor := Vector3.ZERO
var _was := Vector3.INF
var _air := 0.0
var _blocked := 0.0
var _growl := 0.0
var _spin_time := 0.0
var _mates: Array[PhysicsBody3D] = []


func _init(of: Cat) -> void:
	cat = of
	name = "Bite"
	Bus.spells_end.connect(func(_why: StringName) -> void: let_go(&"spell"))
	Bus.morning.connect(func(_d: int) -> void: CatGrips.new_socks())


# =====================================================================  for others

## The place of the teeth, as the physics knows it. The drawn head is put on the thing afterwards.
func mouth_at() -> Vector3:
	match cat.mode:
		Cat.Mode.GROUND:
			var y := cat.global_position.y
			var h := 0.135 if on and is_instance_valid(what) and grip.is_carried() and not braces() else (clampf(_anchor.y - y, 0.03, 0.31) if on else 0.12)
			return cat.global_transform * Vector3(0.0, h, -0.245)
		Cat.Mode.FLOP: return cat.stunt.limp.global_transform * Vector3(0.0, 0.01, -0.27)
	return cat.global_transform * Vector3(0.0, 0.165, -0.26)


## The bitten place in the world, smooth between two ticks. For the head.
func anchor_now() -> Vector3:
	return grip.at_now() if on and is_instance_valid(what) else (_anchor if on else mouth_at())


## The same as the last tick knew it.
func anchor() -> Vector3: return _anchor


## The cat faces the thing and pulls with all four paws. CatGround asks this.
func braces() -> bool:
	if not on or cat.mode != Cat.Mode.GROUND or grip == null or not is_instance_valid(what): return false
	return spinning > 0.0 or grip.is_heavy() and not (grip.can_trail() and cat.running and cat.wish.length() > 0.3)


## Bites into this now. False when the cat cannot.
func seize(g: CatGrips.Grip) -> bool:
	if on: let_go(&"other")
	if g == null or not g.is_there() or not _can(): return false
	grip = g
	what = g.body
	on = true
	held = 0.0
	towed = 0.0
	_tow_said = 0
	strain = 0.0
	spinning = 0.0
	_spin_time = 0.0
	_blocked = 0.0
	_air = 0.0
	_was = Vector3.INF
	hangs = false
	_growl = 0.35
	_anchor = g.at()
	g.begin(self)
	cat.acts.stop()
	Sfx.impact(&"skin", g.surf(), 1.0, _anchor, 0.2)
	Sfx.play(&"crunch", _anchor, -10.0, 1.3)
	Bus.cat_did.emit(&"bite", what)
	bit.emit(what)
	return true


func let_go(why: StringName = &"key") -> void:
	if not on: return
	on = false
	var g := grip
	var w := what
	var whirl := spinning
	grip = null
	what = null
	strain = 0.0
	spinning = 0.0
	cat.pace_by(&"teeth", 1.0)
	if held > 0.6 and World.sim and World.sim.get(&"hints") is Dictionary: World.sim.hints["bite"] = int(World.sim.hints.get("bite", 0)) + 1          # the screen needs not say it for ever
	if g and g.is_there(): _throw(g, why, whirl)
	if g: g.end(why)
	if hangs and cat.mode == Cat.Mode.FLOP: cat.stunt.rise()
	hangs = false
	if why == &"torn": Sfx.play(&"spring", mouth_at(), -8.0, 1.5)
	freed.emit(w if is_instance_valid(w) else null, why)


# =====================================================================  the key

func _can() -> bool:
	return cat.listening() and cat.mode != Cat.Mode.CARRIED and cat.mode != Cat.Mode.RIDE and cat.mode != Cat.Mode.FLOAT and not cat.stalking


func _physics_process(dt: float) -> void:
	var t0 := Time.get_ticks_usec()
	var down := cat.listening() and Input.is_action_pressed(&"mouth")
	if sack and (cat.mode != Cat.Mode.FLOP or cat.stunt.limp.lies > 0.4):
		sack = false
		if cat.mode == Cat.Mode.FLOP: cat.stunt.rise()
	if on:
		if not down: let_go(&"key")
		else: _hold(dt)
	elif down:
		_key = 0.0 if _key < 0.0 else _key + dt
		var hold := HOLD if cat.mode == Cat.Mode.GROUND and absf(cat.speed) < 2.5 else 0.04          # who runs or flies past has no time
		if _key >= hold and _key < 900.0 and cat.holding == null:
			# in the air and limp it snaps at everything that comes by, on its paws it goes on trying for a moment: a hand that is early
			var g := find() if _key < hold + 0.05 or Engine.get_physics_frames() & 1 == 0 else null
			if g:
				_key = 1000.0
				seize(g)
			elif cat.mode == Cat.Mode.GROUND and _key > 1.6 and absf(cat.speed) < 1.2: _key = 1000.0
	else: _key = -1.0
	cost_usec = Time.get_ticks_usec() - t0


## The best thing to bite into, or null.
func find(reach := REACH) -> CatGrips.Grip:
	if not _can() or cat.acts.is_busy(): return null
	var nose := mouth_at()
	if cat.mode == Cat.Mode.GROUND: nose = cat.global_transform * Vector3(0.0, 0.13, -0.20)
	var best: CatGrips.Grip = null
	var least := reach
	for f in finders:
		if not f.is_valid(): continue
		for e: Array in f.call(self, nose, reach):
			if e[1] < least:
				least = e[1]
				best = e[0]
	for e: Array in CatGrips.around(self, nose, reach):
		if e[1] < least:
			least = e[1]
			best = e[0]
	return best


# =====================================================================  the hold

func _hold(dt: float) -> void:
	held += dt
	if not is_instance_valid(what) or not grip.is_there():
		let_go(&"gone")
		return
	if cat.acts.is_busy() or cat.acts.rest != &"" or not (cat.mode in [Cat.Mode.GROUND, Cat.Mode.LEAP, Cat.Mode.FALL, Cat.Mode.FLOP, Cat.Mode.GLIDE]):
		let_go(&"busy")
		return
	grip.tick(dt)
	if not on: return                                # the grip itself has ended it
	_anchor = grip.at()
	var m := mouth_at()
	var off := _anchor - m
	if off.length() > grip.far() or not _is_free(m, dt):
		let_go(&"torn")
		return
	_whirl(dt)
	_pull(m, off, dt)
	if not on: return
	_weigh()
	_dangle(dt)
	_count_way(dt)
	_growl -= dt
	if strain > 0.45 and _growl < 0.0:
		_growl = randf_range(1.6, 3.0)
		Sfx.play(&"growl", cat.global_position + Vector3.UP * 0.2, -5.0, randf_range(0.95, 1.1))
		World.noise(cat.global_position, 0.15, &"growl", cat)


## Not through a shut door.
func _is_free(m: Vector3, dt: float) -> bool:
	if not grip.minds_walls() or m.distance_to(_anchor) < 0.45: return true       # round a corner it scrapes along, that is no wall in between
	var from := cat.stunt.limp.global_position if cat.mode == Cat.Mode.FLOP else cat.global_position + Vector3.UP * 0.12
	var h := cat.ray(from, m.lerp(_anchor, 0.85), World.SOLID)
	if h.is_empty() or grip.owns(h.collider): _blocked = maxf(_blocked - dt, 0.0)
	else: _blocked += dt
	return _blocked < 0.35


## One impulse between mouth and thing.
func _pull(m: Vector3, off: Vector3, dt: float) -> void:
	var ground := cat.mode == Cat.Mode.GROUND
	var fixed := cat.mode == Cat.Mode.LEAP or cat.mode == Cat.Mode.GLIDE
	var v := grip.v() - _my_v(m)
	var want := -off * RATE - v
	var n := want.normalized()
	if n == Vector3.ZERO: return
	var wc := 0.0 if fixed else 1.0 / cat.weight
	if ground: wc *= Vector2(n.x, n.z).length_squared()
	var wt := grip.give(n)
	if wc + wt < 0.0001: return
	var most := HANG
	if ground: most = maxf(WHIRL * spinning, JAW * minf(cat.heaviness(), 5.0))
	elif grip.is_carried(): most = 60.0
	elif cat.mode == Cat.Mode.FLOP and cat.stunt.limp.on_floor and grip.goes_alone(): most = TOW          # it lies on the floor: hard enough to come along, too weak to be pressed into a door frame
	var j := want.length() / (wc + wt)
	strain = lerpf(strain, clampf(j / dt / (HANG * 0.6 if not ground else TUG), 0.0, 1.0), 1.0 - exp(-10.0 * dt))
	j = minf(j, most * dt)
	grip.pull(n * j, dt)
	if not on: return
	var dv := -n * j * wc
	match cat.mode:
		Cat.Mode.GROUND: if spinning <= 0.0: cat.ground_move.vel += Vector3(dv.x, 0.0, dv.z)
		Cat.Mode.FALL: cat.leap.tug(dv)
		Cat.Mode.FLOP:
			cat.stunt.limp.sleeping = false
			cat.stunt.limp.apply_impulse(-n * j, m - cat.stunt.limp.global_position)


func _my_v(m: Vector3) -> Vector3:
	match cat.mode:
		Cat.Mode.GROUND: return cat.ground_move.vel + Vector3.UP.cross(m - cat.global_position) * cat.turn
		Cat.Mode.FLOP:
			var l := cat.stunt.limp
			return l.linear_velocity + l.angular_velocity.cross(m - l.global_position)
	return cat.velocity


## What it drags makes the cat slow, a running one too.
func _weigh() -> void:
	cat.pace_by(&"teeth", grip.slows() if not braces() else 1.0)


## Too high for the paws, or in the air with something that holds: the cat hangs on its teeth, and so it has no bones.
func _dangle(dt: float) -> void:
	if grip.is_soft(): return
	var up := _anchor.y - cat.global_position.y
	if cat.mode == Cat.Mode.GROUND:
		if up > 0.40 and not grip.is_carried() and held > 0.1: _go_limp(Vector3.UP * 0.4)
	elif cat.mode == Cat.Mode.FALL and not grip.is_carried():
		_air += dt
		if _air > 0.10: _go_limp(cat.velocity)
	else: _air = 0.0


func _go_limp(v: Vector3) -> void:
	hangs = true
	cat.stunt.hang_on(v)


# =====================================================================  the hammer throw

## Left or right alone, without the run key, on something that can fly: the cat turns on the spot, faster and faster.
func _whirl(dt: float) -> void:
	var may := cat.mode == Cat.Mode.GROUND and grip.can_fly() and not cat.running and absf(cat.stick.x) > 0.6 and absf(cat.stick.y) < 0.35
	_spin_time = _spin_time + dt if may else 0.0
	spinning = move_toward(spinning, 1.0 if _spin_time > 0.10 else 0.0, dt * (1.15 if may else 5.0))


## Turn of the body that the hammer throw wants, radians per second. For CatGround.
func whirl_speed() -> float:
	return -signf(cat.stick.x) * lerpf(2.5, SPIN, spinning) if spinning > 0.0 else 0.0


## Letting go of something that moves fast. The player gets a little help: it flies where the eye looks when it goes there anyway.
func _throw(g: CatGrips.Grip, why: StringName, whirl: float) -> void:
	if why != &"key" or not g.can_fly(): return
	var v := g.speed()
	var flat := Vector3(v.x, 0.0, v.z)
	if flat.length() < 2.4 or whirl < 0.25 and flat.length() < 3.4: return
	flat = flat.limit_length(FASTEST) * lerpf(1.15, 1.6, whirl)
	var aim := cat.view_dir()
	aim = Vector3(aim.x, 0.0, aim.z).normalized()
	var a := flat.normalized().signed_angle_to(aim, Vector3.UP)
	if absf(a) < deg_to_rad(75.0): flat = flat.rotated(Vector3.UP, clampf(a, -0.7, 0.7))
	flat = flat.normalized() * clampf(flat.length(), 5.8 if whirl > 0.6 else 0.0, FASTEST)          # a whirl is worth something with a heavy carton too
	g.fly(flat + Vector3.UP * (1.0 + flat.length() * 0.28))
	Sfx.play(&"whoosh_flip", _anchor)
	if cat.camera: cat.camera.kick(0.08)
	Bus.trick.emit(&"throw", "Hammer throw" if whirl > 0.5 else "%s, thrown" % g.words(), 40 if whirl > 0.5 else 20, _anchor)
	Bus.moment.emit(0.35, _anchor)


# =====================================================================  towed

## Metres that the thing itself has made while the cat only holds on.
func _count_way(dt: float) -> void:
	var before := _was
	_was = cat.global_position
	if before == Vector3.INF or not grip.goes_alone() or cat.mode != Cat.Mode.FLOP and cat.wish.length() > 0.2: return
	var step := before.distance_to(_was)
	if step > 0.5 or grip.v().length() < 0.08: return
	towed += minf(step, 12.0 * dt)
	const MARKS := [2, 5, 9, 14, 20, 27, 35]
	if _tow_said < MARKS.size() and towed >= MARKS[_tow_said]:
		var old: int = MARKS[_tow_said - 1] if _tow_said > 0 else 0
		_tow_said += 1
		Bus.trick.emit(&"tow", "Towed %d m" % MARKS[_tow_said - 1], 10 * (int(MARKS[_tow_said - 1]) - old), cat.global_position)
