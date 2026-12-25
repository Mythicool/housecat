class_name SoapSlide
extends Node
## Soap. Who steps on a piece of it with some speed sends it off like a shot: it bounces off three walls, and the paws are slick for five seconds. Then the cat turns when it wants to go straight, and a belly slide goes round the corner of the hall.
## A piece that hits Robin's feet takes them away. Shampoo and washing-up liquid can be thrown over now, and what runs out is as slick as the soap.
##   SoapSlide.now   shoot(prop, v)   slick(seconds)   on: every kind in SOAPS is soap, wherever it lies

const SOAPS := Props.SOAP_KINDS
const BOTTLES := Props.SUDS_BOTTLES
const SUDS: StringName = &"suds"
const SHOT := 8.0                ## metres per second
const LONG := 5.0                ## seconds until the paws are dry again
const WALLS := 3
const NEAR := 0.19
const WHIRL := 11.0              ## radians per second of a pirouette

static var now: SoapSlide

var left := 0.0                  ## seconds of slick paws
var bounces := 0                 ## walls of the last shot, for the tests
var shots := 0
var _flying: Prop
var _v := Vector3.ZERO
var _t := 0.0
var _skin: PhysicsMaterial
var _was_skin: PhysicsMaterial
var _turned := 0.0               ## radians that the cat has turned on slick paws
var _turns := 0
var _yaw := 0.0
var _whirl := 0.0                ## radians of the pirouette that are left
var _way := 1.0
var _rest := 0.0
var _hum := -1
var _look := 0
var _hit := {}
var _soaps: Array[Prop] = []
var _suds := false               ## some has run out in this life


static func steps() -> Array:
	return [{"at": 729, "name": "Losing the soap", "run": func() -> void:
		if World.cat: World.main.add_child(SoapSlide.new())}]


func _init() -> void:
	name = "SoapSlide"
	now = self


func _ready() -> void:
	_fill()
	Bus.spells_end.connect(func(_why: StringName) -> void: dry())
	Bus.spilled.connect(func(kind: StringName, _p: Vector3, _l: float, _c: bool) -> void: if kind == SUDS: _suds = true)


func _exit_tree() -> void:
	dry()
	if now == self: now = null


## Bottles with something in them that pours.
func _fill() -> void:
	for p: Prop in get_tree().get_nodes_in_group(&"prop_suds_bottle"):
		if not p.is_broken and not p.is_queued_for_deletion() and p.holds in ["", String(SUDS)] and not p.has_meta("suds"):
			p.set_meta("suds", true)
			p.holds = String(SUDS)
			p._opens = true


## The paws hold nothing for this long, less and less.
func slick(seconds := LONG) -> void:
	if left <= 0.0:
		_turned = 0.0
		_turns = 0
		_yaw = (World.cat as Cat).yaw
	left = maxf(left, seconds)
	(World.cat as Cat).slick = 1.0


func dry() -> void:
	left = 0.0
	_whirl = 0.0
	if World.cat: (World.cat as Cat).slick = 0.0
	_land()


var _foam := 0.0                 ## metres until the next suds


func _physics_process(dt: float) -> void:
	var cat := World.cat as Cat
	if cat == null: return
	_rest -= dt
	if left > 0.0: _be_slick(cat, dt)
	if _flying: _fly(cat, dt)
	if cat.mode != Cat.Mode.GROUND and not (cat.mode == Cat.Mode.FLOP and cat.stunt.limp.on_floor): return
	_look += 1
	if cat.velocity.length_squared() < 0.3: return
	if _rest <= 0.0:
		if _look % 15 == 0 or _soaps.is_empty():
			_soaps.clear()
			for p: Prop in get_tree().get_nodes_in_group(&"prop_soap"):
				if not p.is_broken and not p.is_queued_for_deletion(): _soaps.append(p)
		for p in _soaps:
			if not is_instance_valid(p) or p.is_queued_for_deletion(): continue
			if p != _flying and not p.carried and not p.is_broken and _steps_on(cat, p):
				_step(cat, p)
				break
	if _suds and left < LONG - 1.0 and Spills.at_paw(cat.global_position) == SUDS:
		slick()
		if cat.velocity.length() > 2.0: Sfx.play(&"skid_tile", cat.global_position, -2.0, 1.3)


func _steps_on(cat: Cat, p: Prop) -> bool:
	var to := p.global_position - cat.global_position
	return absf(to.y) < 0.09 and Vector2(to.x, to.z).length() < NEAR


func _step(cat: Cat, p: Prop) -> void:
	_rest = 0.5
	var way := cat.velocity
	way.y = 0.0
	if way.length() < 0.2: way = cat.ahead()
	way = way.normalized().rotated(Vector3.UP, randf_range(-0.35, 0.35))
	slick()
	p.touch(&"cat")
	shoot(p, way * SHOT)
	if cat.velocity.length() > 2.2 and cat.mode == Cat.Mode.GROUND: _spin(1.0 if randf() < 0.5 else -1.0)
	World.noise(p.global_position, 0.25, &"soap", p)
	Toys.trick(&"soap", "Soap", 20, cat.global_position)


## Off it goes, close to the floor, off three walls.
func shoot(p: Prop, v: Vector3) -> void:
	_land()
	_flying = p
	_v = Vector3(v.x, 0.0, v.z)
	_t = 0.0
	bounces = 0
	shots += 1
	_hit.clear()
	_was_skin = p.physics_material_override
	_skin = PhysicsMaterial.new()
	_skin.friction = 0.0
	_skin.bounce = 0.2
	p.physics_material_override = _skin
	p.freeze = false
	p.sleeping = false
	p.linear_velocity = _v + Vector3.UP * 0.5
	p.angular_velocity = Vector3(0, randf_range(12.0, 22.0), 0)
	Sfx.play(&"soap_zing", p.global_position)


## An ordinary piece of soap again.
func _land() -> void:
	if is_instance_valid(_flying): _flying.physics_material_override = _was_skin
	_flying = null


func _fly(cat: Cat, dt: float) -> void:
	if not is_instance_valid(_flying) or _flying.carried or _flying.is_broken or _flying.is_queued_for_deletion():
		_land()                                    # a hand has it: it is ordinary soap again when it is let go
		return
	_t += dt
	var p := _flying
	var at := p.center() + Vector3.UP * 0.02
	_v = _v.move_toward(Vector3.ZERO, (1.2 + 0.7 * bounces) * dt)
	var way := _v.normalized()
	var h := World.ray(at, at + way * (_v.length() * dt * 1.5 + 0.07), World.SOLID, [p.get_rid()])
	if not h.is_empty() and absf(h.normal.y) < 0.5:
		bounces += 1
		var b := h.collider as Node
		if b and b.has_method(&"shove"): b.call(&"shove", h.position, _v * 0.12)
		Sfx.play(&"soap_zing", p.global_position, -5.0, 1.0 + bounces * 0.12)
		Sfx.impact(&"plastic", World.surface(b), _v.length() * 0.5, h.position, 0.1)
		if bounces > WALLS:
			_land()
			return
		_v = _v.bounce(Vector3(h.normal.x, 0, h.normal.z).normalized()) * 0.92
	p.linear_velocity = Vector3(_v.x, minf(p.linear_velocity.y, 0.6), _v.z)
	if p.linear_velocity.y > -0.5 and _t > 0.05: Suds.drop(Vector3(at.x, p.global_position.y, at.z) - way * 0.05, 1, 0.025)
	var r := World.human
	if r and r.has_method(&"slip") and not _hit.has(r):
		var to := r.global_position - p.global_position
		if Vector2(to.x, to.z).length() < 0.24 and absf(to.y) < 0.3:
			_hit[r] = true
			if r.call(&"slip", &"soap", _v): Bus.moment.emit(0.85, r.global_position + Vector3.UP * 0.6)
	for q in Props.near(at, 0.16):                 # small things on its way hop aside
		if q == p or q.carried or _hit.has(q) or q.mass > 1.5: continue
		_hit[q] = true
		q.shove(q.global_position, (_v * 0.4 + Vector3.UP * 1.2) * q.mass)
	if _t > 4.0 or _v.length() < 1.2 or p.global_position.y > 1.2 and _t > 1.0 or cat.global_position.distance_to(p.global_position) > 12.0: _land()


## Once round, whatever the legs want. way: 1 to the left, -1 to the right.
func _spin(way: float) -> void:
	_whirl = TAU * 1.04
	_way = way


## Pirouettes.
func _be_slick(cat: Cat, dt: float) -> void:
	left -= dt
	if left <= 0.0:
		left = 0.0
		cat.slick = 0.0
		return
	cat.slick = maxf(smoothstep(0.0, 1.0, left / LONG * 1.4), 0.0)
	var on_paws := cat.mode == Cat.Mode.GROUND and not cat.ground_move.slides
	_foam -= dt * cat.velocity.length()
	if _foam <= 0.0 and cat.mode == Cat.Mode.GROUND:                 # suds under the paws, so that everybody sees why it slides
		_foam = 0.07
		Suds.drop(cat.global_position + cat.basis * Vector3(randf_range(-0.05, 0.05), 0.0, [-0.13, 0.13].pick_random()), 4, 0.045)
	_turned = _turned + angle_difference(_yaw, cat.yaw) if on_paws else 0.0
	_yaw = cat.yaw
	if on_paws and cat.ground_move.vel.length() > 1.6 and _whirl <= 0.0 and cat.wish.length() > 0.2:          # the hind paws overtake the front ones
		var off := angle_difference(atan2(-cat.ground_move.vel.x, -cat.ground_move.vel.z), atan2(-cat.wish.x, -cat.wish.z))
		if absf(off) > 0.6: _spin(signf(off))
	if _whirl > 0.0:
		if not on_paws: _whirl = 0.0               # a wall does not stop it, it goes on turning on the spot
		else:
			var step := minf(WHIRL * dt, _whirl)
			_whirl -= step
			cat.yaw = wrapf(cat.yaw + _way * step - cat.turn * dt, -PI, PI)          # its legs want to go straight on, and cannot
			cat.basis = Basis(Vector3.UP, cat.yaw)
			cat.skid = 1.0
	if absf(_turned) > TAU * (_turns + 1):
		_turns += 1
		Toys.trick(&"soap", "Pirouette" if _turns == 1 else "%d pirouettes" % _turns, 20 + 15 * _turns, cat.global_position)
		Sfx.play(&"whoosh_flip", cat.global_position, -3.0, 1.1)
