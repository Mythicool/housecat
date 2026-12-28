class_name PorchDoor
extends Node
## The glass door, and the two who will never agree about it. The cat asks (two meows, the bells on the handle, or the key "use" at the glass), Robin comes and opens it a hand wide: "In or out?"
## Then somebody has to decide. Behind the cat it is shut again, because "WE ARE NOT HEATING THE STREET". A cat that pulls or pushes at the edge opens it as wide as it likes.
## Nobody is ever locked out: when Robin sleeps or cannot come, the latch gives way by itself. It has never worked.
##   Porch.now.door   ask(cat), open(share), shut_now(), is_shut(), gap() (x from, x to), leaf

const HAND := 0.34               ## metres, a hand wide
const LATCH := 7.5               ## seconds until the latch gives way
const PATIENCE := 40.0           ## and as long as this when Robin is on the way
const STAYS := 13.0              ## seconds that it stays open with nobody in it
const COLD := 34.0               ## then Robin feels it
const ASK_NEAR := 1.7

## On the screen only words in capitals can be read, the rest is "blah" (MindWords.heard)
const IN_OR_OUT := [["IN or OUT?", &"calm"], ["IN. Or. OUT.", &"sigh"], ["You wanted OUT. Go on. OUT.", &"calm"], ["It is MINUS SIX. IN or OUT?", &"sigh"], ["OUT? In THIS? Really?", &"surprised"]]
const DECIDE := [["SMOKEY. A door has TWO sides. Pick ONE.", &"scold"], ["I am growing OLD here.", &"sigh"], ["My feet. My FEET are COLD.", &"scold"]]
const STREET := [["We are NOT heating the STREET!", &"scold"], ["Close the door, they said. Get a CAT, they said.", &"sigh"], ["That was a HUNDRED degrees. GONE.", &"scold"], ["BYE. Write to me.", &"calm"]]
const BACK := [["That was QUICK.", &"laugh"], ["And? HOW was it?", &"calm"], ["Oh, NOW it is COLD.", &"laugh"], ["PAWS. WIPE. No? NO.", &"sigh"], ["You were out there for ONE MINUTE.", &"laugh"]]
const YES := [["ONE moment!", &"calm"], ["Yes, yes. I am COMING.", &"sigh"], ["AGAIN?", &"surprised"], ["You were out there an HOUR ago!", &"calm"], ["I can HEAR you. The whole STREET can hear you.", &"sigh"]]
const WHO := [["Why is it SNOWING in here?", &"surprised"], ["Who... Of course. YOU.", &"sigh"], ["Is that a DRAUGHT?", &"scold"]]

var leaf: Leaf
var bells: Bells
var asks := 0                    ## for the tests
var opened_by := &""
var passes := 0                  ## how often the cat has gone through
var _meows := PackedFloat32Array()
var _t := 0.0
var _asked := -99.0
var _open_for := 0.0
var _was_out := false
var _gust := 0.0
var _drift := GPUParticles3D.new()
var _curtains: Array[Curtain] = []


## A leather strap with sleigh bells on the handle. It was meant for the door in the street. The cat has understood at once what it is for.
class Bells extends StaticBody3D:
	var door: PorchDoor
	var _swing := Vector2.ZERO
	var _v := Vector2.ZERO
	var _looks := Node3D.new()
	var _rest := 0.0

	func _init() -> void:
		name = "Bells"
		collision_layer = World.L_INTERACT          # a paw finds it there, nobody stumbles over it
		collision_mask = 0
		set_meta("surf", &"metal")
		var c := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(0.075, 0.56, 0.06)
		c.shape = b
		c.position.y = -0.60
		add_child(c)
		add_child(_looks)
		set_process(false)

	func _ready() -> void:
		var k := Kit.new()
		var hide_ := Mats.of("leather", Color(0.40, 0.16, 0.10))
		var brass := Mats.of("brass")
		k.trim([[0.0, 0.0], [0.024, 0.0], [0.024, 0.003], [0.0, 0.003]], [Vector3(-0.012, 0.0, 0.012), Vector3(-0.012, -0.79, 0.004)], Vector3(0, 0, 1), hide_)
		for i in 7:
			var y := -0.24 - i * 0.084
			var r := 0.0125 + 0.0012 * i
			for s: float in ([-1.0, 1.0] if i % 2 == 0 else [0.0]):
				k.sphere(Vector3(r, r * 0.94, r), Vector3(s * 0.017, y, 0.012 + r), brass, 14)
				k.lathe([[r * 0.98, -0.0012], [r * 1.09, 0.0], [r * 0.98, 0.0012]], Kit.put(s * 0.017, y, 0.012 + r), brass, 0.0004, 14)
		k.build(_looks, "Strap")

	func shove(at: Vector3, impulse: Vector3) -> void:
		var p := global_basis.inverse() * impulse
		_v += Vector2(p.x, p.z).limit_length(1.2) * 6.0 + Vector2(randf_range(-0.6, 0.6), 0.6)
		set_process(true)
		if _rest > 0.0: return
		_rest = 0.35
		Sfx.play(&"sleigh_bells", at, 0.0)
		World.noise(at, 0.5, &"bells", self)
		door.rung()

	func _process(dt: float) -> void:
		_rest -= dt
		_v += (-_swing * 46.0 - _v * 2.2) * dt
		_swing += _v * dt
		_swing.y = maxf(_swing.y, -0.02)
		_looks.rotation = Vector3(-_swing.y * 0.6, 0.0, _swing.x * 0.6)
		if _rest <= 0.0 and _swing.length() < 0.004 and _v.length() < 0.02: set_process(false)


## The key "use" at the glass, from inside and from outside.
class Ask extends Interact:
	var door: PorchDoor
	var _done := false

	func can(cat: Cat) -> bool:
		if not door.is_shut() or door.leaf.is_moving() or cat.mode != Cat.Mode.GROUND: return false
		var p := cat.global_position
		var out := Porch.is_out(p)
		if absf(p.z - (5.55 if out else 4.80)) > 0.75 or p.x < -4.95 or p.x > -2.95: return false
		prompt = "In, please" if out else "Out to the garden"
		rank = 1.1
		pose = &"scratch" if out else &"sit"
		spot = Transform3D(Basis(Vector3.UP, 0.0 if out else PI), Vector3(clampf(p.x, -4.3, -3.4), p.y, 5.56 if out else 4.74))
		return true

	func begin(cat: Cat) -> void:
		super(cat)
		_done = false

	func tick(cat: Cat, dt: float) -> bool:
		time += dt
		if time > 0.35 and not _done:
			_done = true
			cat.meow(&"lost" if Porch.is_out(cat.global_position) else &"demand")
			if Porch.is_out(cat.global_position): Sfx.play(&"claw_glass", cat.global_position + Vector3.UP * 0.2)
			door.ask(cat)
		return time < 1.5


func _ready() -> void:
	name = "PorchDoor"
	leaf = Openings.leaves[&"porch"]
	leaf.locked = false
	leaf.latch = 0.9
	leaf.opened.connect(func() -> void:
		_open_for = 0.0
		_asked = -99.0)                                  # answered. Else the latch gives way right behind Robin, who has just shut the door
	bells = Bells.new()
	bells.door = self
	leaf.add_child(bells)
	bells.position = leaf.handle + Vector3(0.0, -0.045, 0.0)
	var a := Ask.new()
	a.door = self
	a.verb = &"sit"
	a.put_on(Porch.now, Vector3(-3.85, 0.12, 5.12), 0.62)
	Bus.cat_meowed.connect(_heard)
	HumanMind.add_scene(&"porch_ask", _ask_scene)
	HumanMind.add_scene(&"porch_shut", _shut_scene)
	_make_drift()
	_move_curtain.call_deferred()


## Powder that blows in through the gap.
func _make_drift() -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/house/flake.gdshader")
	var q := QuadMesh.new()
	q.size = Vector2(0.014, 0.014)
	q.material = m
	var p := ParticleProcessMaterial.new()
	p.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.10, 0.7, 0.03)
	p.direction = Vector3(0.05, -0.05, -1)
	p.spread = 24.0
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 1.5
	p.gravity = Vector3(0, -0.42, 0)
	p.damping_min = 0.3
	p.damping_max = 0.7
	p.scale_min = 0.25
	p.scale_max = 0.7
	p.turbulence_enabled = true
	p.turbulence_noise_strength = 0.8
	p.turbulence_noise_scale = 2.0
	p.turbulence_influence_min = 0.05
	p.turbulence_influence_max = 0.14
	_drift.name = "Drift"
	_drift.process_material = p
	_drift.draw_pass_1 = q
	_drift.amount = 90
	_drift.lifetime = 2.6
	_drift.emitting = false
	_drift.visibility_aabb = AABB(Vector3(-2, -1.5, -3.5), Vector3(4, 3, 4))
	_drift.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_drift)


## The half of the curtain that would hang in the gap is pushed to the wall, so that one sees where it is open.
func _move_curtain() -> void:
	for c in Curtain.all:
		if not is_instance_valid(c) or absf(c.global_position.z - 4.92) > 0.12: continue
		if c.global_position.x > -3.5 and c.global_position.x < -2.95: c.global_position.x += 0.20
		if c.global_position.x > -6.0 and c.global_position.x < -2.6: _curtains.append(c)


# =====================================================================  for others

func is_shut() -> bool: return leaf.value < 0.02


## From where to where it is open, along x. The right edge stands still.
func gap() -> Vector2: return Vector2(-3.25 - leaf.value, -3.25)


func open(metres := HAND, by := &"") -> void:
	opened_by = by
	leaf.open(metres / leaf.travel)


func shut_now() -> void:
	leaf.place(0.0)
	_drift.emitting = false
	_open_for = 0.0
	_asked = -99.0
	_meows.clear()


## The cat wants the other side.
func ask(_cat: Cat) -> void:
	asks += 1
	_asked = _t
	var h := World.human as Human
	if h == null or h.mind == null or h.motion.face.asleep: return
	h.mind.want(&"porch_ask", HumanMind.REACT, {"what": leaf}, 15.0)
	if h.global_position.distance_to(leaf.global_position) > 3.0 and randf() < 0.7:
		var l := _one(YES)
		h.say(l[0], l[1])


func rung() -> void:
	var cat := World.cat as Cat
	if cat and is_shut() and _t - _asked > 1.0: ask(cat)


## Two meows near the glass.
func _heard(_kind: StringName, pos: Vector3) -> void:
	if not is_shut() or Vector2(pos.x + 3.8, pos.z - 5.1).length() > ASK_NEAR: return
	# Calls from the window seat belong to Maple and the choir.
	if is_instance_valid(World.cat):
		var feet := (World.cat as Cat).global_position
		var window := RivalWay.at_any(feet)
		if window != &"" and feet.y >= RivalWay.sill(window) - 0.10: return
	_meows.append(_t)
	while _meows.size() > 0 and _t - _meows[0] > 6.0: _meows.remove_at(0)
	if _meows.size() < 2 or _t - _asked < 2.0: return
	_meows.clear()
	ask(World.cat as Cat)


# =====================================================================  the tick, only while somebody is near or it is open

func tick(cat: Cat, dt: float) -> void:
	_t += dt
	var out := Porch.is_out(cat.global_position)
	if out != _was_out:
		_was_out = out
		if cat.mode != Cat.Mode.CARRIED and absf(cat.global_position.x + 3.8) < 0.9:
			passes += 1
			if passes == 1 and out: Bus.thought.emit("Tiny tracks down the ramp to my left.", 3.5)
			Bus.cat_did.emit(&"porch_out" if out else &"porch_in", leaf)
	# nobody comes: the latch gives way
	if _asked > -50.0 and _t - _asked > LATCH and (not _is_coming() or _t - _asked > PATIENCE):
		_asked = -99.0
		if is_shut():
			open(HAND, &"latch")
			if absf(cat.global_position.x + 3.8) < 2.0: Bus.thought.emit("The latch has never worked. Humans do not know.", 3.0)
	var wide := leaf.value
	var blows := wide > 0.04
	if _drift.emitting != blows: _drift.emitting = blows
	if not blows:
		_open_for = 0.0
		return
	_drift.global_position = Vector3(-3.25 - wide * 0.5, 0.75, 5.22)
	(_drift.process_material as ParticleProcessMaterial).emission_box_extents.x = maxf(wide * 0.5, 0.03)
	_drift.amount_ratio = clampf(wide / 0.8, 0.25, 1.0)
	_gust -= dt
	if _gust <= 0.0:
		_gust = randf_range(0.7, 1.9)
		for c in _curtains:
			if is_instance_valid(c) and not c.is_down(): c.shove(c.global_position + Vector3(randf_range(-0.2, 0.2), -1.6, 0), Vector3(randf_range(-0.05, 0.05), 0, -0.35 * clampf(wide * 2.0, 0.3, 1.0)))
	_open_for = 0.0 if _in_the_way(cat) or Porch.now.ball.on or out else _open_for + dt
	var h := World.human as Human
	if _open_for > COLD and h and h.mind and not h.motion.face.asleep:
		_open_for = STAYS
		h.mind.want(&"porch_shut", HumanMind.SMALL, {"what": leaf}, 12.0)
	elif _open_for > COLD + 60.0 or h == null and _open_for > COLD:
		leaf.close()                                     # the wind does it
		_open_for = 0.0


func _is_coming() -> bool:
	var h := World.human as Human
	if h == null or h.mind == null: return false
	return h.mind.scene and h.mind.scene.id == &"porch_ask" or h.mind._wants.any(func(w: Dictionary) -> bool: return w.id == &"porch_ask")


## The cat stands in the gap, or is just about to.
func _in_the_way(cat: Cat) -> bool:
	var p := cat.global_position
	return absf(p.z - 5.12) < 0.42 and p.x > gap().x - 0.2 and p.x < gap().y + 0.15


static func _one(of: Array) -> Array: return of[randi() % of.size()]


# =====================================================================  Robin

func _ask_scene(s: MindScene) -> void:
	s.most = 55.0
	var cat := World.cat as Cat
	if cat == null or not await s.empty_hands() or s.over: return
	var began_out := Porch.is_out(cat.global_position)
	if is_shut():
		opened_by = &"human"
		if not await s.order(s.human.open.bind(leaf, HAND / leaf.travel), 32.0) or s.over: return
	s.look(cat)
	await s.wait(0.35)
	if s.over: return
	var line := _one(BACK if began_out else IN_OR_OUT)
	await s.wait(s.human.say(line[0], line[1]) + 0.2)
	var gone := func() -> bool: return Porch.is_out(cat.global_position) != began_out and not _in_the_way(cat)
	var went: bool = await s.until(gone, 7.0)
	for i in 2:
		if went or s.over: break
		line = DECIDE[i] if not _in_the_way(cat) else _one(DECIDE)
		s.look(cat)
		await s.wait(s.human.say(line[0], line[1]) + 0.2)
		went = await s.until(gone, 6.0)
	if s.over: return
	if not went and _in_the_way(cat):                    # it sits in the gap and thinks. That is a victory
		Toys.trick(&"doorstep", "On the doorstep", 25, cat.global_position)
		s.mood(&"tired")
		await s.wait(s.human.say("FINE. I will put on a SWEATER.", &"sigh"))
		return
	if went: await s.wait(0.8)
	if s.over: return
	line = _one(STREET) if not began_out or not went else ["There. SHUT. For EVER.", &"calm"]
	s.human.say(line[0], line[1])
	await s.order(s.human.close.bind(leaf), 14.0)
	s.tell(&"scold" if not began_out else &"pet")


func _shut_scene(s: MindScene) -> void:
	s.most = 40.0
	if is_shut() or not await s.empty_hands() or s.over: return
	if not await s.near(Vector3(-4.3, 0.0, 5.0), 0.75) or s.over: return
	s.look(leaf.global_transform * leaf.handle)
	var line := _one(WHO)
	await s.wait(s.human.say(line[0], line[1]))
	if s.over: return
	await s.order(s.human.close.bind(leaf), 14.0)
