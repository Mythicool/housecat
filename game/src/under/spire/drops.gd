extends Node3D
## Twenty-four things that stand too near to an edge, and what waits below them: a desk bell, a frying pan, a pyramid of tins.
## The trick "Down you go" is paid once for each thing in each visit, by the height of its fall. still() puts everything back, also what is broken.

const Giant := preload("res://src/under/giant.gd")
const Work := preload("res://src/under/shell_work.gd")
const Pile := preload("res://src/under/spire/pile.gd")

const LEAST := 1.5               ## metres of a fall that is worth a word
const BELL := Vector3(40.62, 3.20, -0.48)          ## below the end of the ruler
const PAN := Vector3(35.0, 3.20, 3.98)             ## below the last step, if one pushes well
const TINS := Vector3(36.6, 0.5, -6.75)            ## on the floor, below the edge in the north

## kind, place, turn, options. Each stands about ten centimetres from its edge.
const LIST: Array[Array] = [
	[&"rubber_duck", Vector3(37.35, 3.20, -4.98), 160, {"times": 2.4}], [&"ball", Vector3(38.9, 3.04, 3.62), 0, {"times": 2.2}], [&"figure", Vector3(35.42, 4.86, -3.98), 200, {}], [&"coin", Vector3(34.85, 4.86, -3.80), 0, {"times": 2.5}],
	[&"tin_can", Vector3(35.08, 3.98, 2.94), 30, {"times": 1.6}], [&"mug", Vector3(39.48, 4.99, 2.92), 120, {"times": 1.9}], [&"alarm_clock", Vector3(39.82, 5.90, 0.42), 75, {"times": 1.7}], [&"bottle", Vector3(38.55, 7.19, -3.92), 0, {"times": 1.5}],
	[&"plate", Vector3(37.55, 7.19, -4.02), 0, {"times": 1.3}], [&"jar", Vector3(36.25, 8.10, -3.00), 20, {"times": 1.6}], [&"yarn_ball", Vector3(34.86, 8.10, -2.92), 0, {}], [&"bowl", Vector3(35.02, 8.10, 2.62), 0, {"times": 1.2}],
	[&"bell", Vector3(36.55, 8.10, 2.64), 10, {"times": 2.5}], [&"egg", Vector3(37.70, 8.10, 2.64), 90, {"times": 2.2, "holds": ""}], [&"spring", Vector3(40.72, 10.32, -0.42), 0, {"times": 2.5}], [&"wine_glass", Vector3(38.06, 12.66, -1.32), 0, {"times": 1.7}],
	[&"dice", Vector3(38.05, 12.66, 0.52), 25, {"times": 2.5}], [&"mug", Vector3(37.35, 12.66, 0.76), 200, {"times": 1.6}], [&"snow_globe", Vector3(36.45, 12.94, -3.05), 180, {"times": 1.5, "holds": ""}], [&"vase", Vector3(33.92, 13.88, -1.18), 0, {"times": 1.7}],
	[&"keys", Vector3(33.95, 13.88, 0.12), 40, {"times": 2.5}], [&"bottle", Vector3(34.78, 14.40, 2.16), 0, {"times": 1.8}], [&"tin_can", Vector3(35.75, 14.40, 2.22), 60, {"times": 2.2}], [&"bauble", Vector3(36.98, 17.81, 0.55), 0, {"size": 0.062}]]


class Rung extends Area3D:
	## It answers when something comes down on it: a bell or a pan. The body below it stops the thing.
	var size := 2.0
	var db := 0.0
	var is_bell := false
	var looks: Node3D
	var _swings := 0.0
	var _time := 0.0
	var _hush := 0.0

	func _init() -> void:
		collision_layer = 0
		collision_mask = World.L_PROPS | World.L_CAT
		monitorable = false
		body_entered.connect(_struck)

	func _struck(b: Node3D) -> void:
		var v := (b as RigidBody3D).linear_velocity if b is RigidBody3D else (b as CharacterBody3D).velocity if b is CharacterBody3D else Vector3.ZERO
		if v.y < -0.8 and _hush <= 0.0: ring(-v.y)

	func ring(speed: float) -> void:
		_hush = 0.25
		_swings = clampf(speed * 0.012, 0.02, 0.09)
		_time = 0.0
		if is_bell: Sfx.play(&"bell_found", global_position, clampf(speed * 1.5 - 8.0, -6.0, 5.0), 1.18)
		else: Sfx.impact(&"metal", &"metal", speed * 1.4, global_position, 1.0)
		World.noise(global_position, clampf(0.25 + speed * 0.05, 0.3, 0.7), &"bell" if is_bell else &"pan", self)

	func _physics_process(dt: float) -> void:
		_hush -= dt
		if _swings <= 0.0: return
		_time += dt
		var a := _swings * exp(-_time * 2.2)
		if a < 0.0015:
			a = 0.0
			_swings = 0.0
		looks.rotation = Vector3(a * sin(_time * 31.0), 0.0, a * cos(_time * 27.0))


var things: Array[Dictionary] = []          ## {prop, kind, at, o, paid}
var cans: Array[RigidBody3D] = []
var rungs: Array[Rung] = []

var _under: Node3D
var _cans_at: Array[Transform3D] = []


func build(m: Dictionary, under: Node3D) -> void:
	_under = under
	await _make_rungs(m, under)
	for a: Array in LIST: things.append({"kind": a[0], "at": Transform3D(Basis(Vector3.UP, deg_to_rad(a[2])), a[1]), "o": a[3], "prop": null, "paid": false})
	for d in things:
		PropLooks.of(d.kind, {})          # first as in the house, then in its own size: two bites
		await under.call(&"breath")
		_stand(d)
		await under.call(&"breath")
	# a pyramid of six, as at the fair
	await Giant.prepare(under, &"tin_can", 7.0, {"dust": 0.5})
	var box: AABB = Giant.look(&"tin_can", 7.0, {"dust": 0.5}).box
	for i in 6:
		var row := 0 if i < 3 else (1 if i < 5 else 2)
		var x: float = (i - [1.0, 3.5, 5.0][row]) * (box.size.x + 0.03)
		_cans_at.append(Transform3D(Basis(Vector3.UP, i * 1.9), TINS + Vector3(x, row * (box.size.y + 0.002), 0.0)))
		cans.append(Giant.loose(self, &"tin_can", 7.0, _cans_at[i], {"dust": 0.5, "kg": 0.35}))
		await under.call(&"breath")
	Bus.prop_fell.connect(func(p: Node, _speed: float, _by: bool) -> void: _told(p))
	Bus.prop_broke.connect(func(p: Node, _at: Vector3, _by: bool) -> void: _told(p))


func _stand(d: Dictionary) -> void:
	d.prop = Giant.thing(d.kind, d.at, d.o)


# --- the fall ---

func _told(p: Node) -> void:
	for d in things:
		if d.prop != p: continue
		var thing := p as Prop
		var deep: float = (d.at as Transform3D).origin.y - thing.global_position.y
		if d.paid or deep < LEAST or not (thing.by_cat() or thing.who == &"cat"): return
		d.paid = true
		Bus.trick.emit(&"under_drop", "Down you go", points(deep), thing.global_position)
		return


static func points(deep: float) -> int: return clampi(roundi(10.0 + (deep - LEAST) * 15.0 / 9.5), 10, 25)


# --- back to its place ---

## Before the cat goes home. What it takes along in its mouth is gone, and its place stays empty until the next visit.
func still() -> void:
	for d in things:
		d.paid = false
		var p := d.prop as Prop if is_instance_valid(d.prop) else null
		if p and (p.carried or not _under.call(&"is_in", p.global_position)):
			d.prop = null
			continue
		if p and not p.is_broken and not p.is_queued_for_deletion(): _put(p, d.at)
		else: _stand(d)
	for i in cans.size(): if is_instance_valid(cans[i]): _put(cans[i], _cans_at[i])


static func _put(p: RigidBody3D, at: Transform3D) -> void:
	p.global_transform = at
	p.linear_velocity = Vector3.ZERO
	p.angular_velocity = Vector3.ZERO
	p.reset_physics_interpolation()
	if p is Prop: (p as Prop).start_again()
	p.sleeping = true


# --- what waits below ---

func _make_rungs(m: Dictionary, under: Node3D) -> void:
	var bell := await Work.mesh(under, func(k: Kit) -> void:
		k.lathe([[0, 0.12], [0.50, 0.12], [0.56, 0.13], [0.55, 0.17], [0.50, 0.28], [0.36, 0.45], [0.16, 0.54], [0.0, 0.56]], Kit.HERE, m.gilt, 0.01, 64)
		k.lathe([[0, 0.55], [0.030, 0.55], [0.030, 0.66], [0.085, 0.665], [0.095, 0.69], [0.080, 0.715], [0.0, 0.725]], Kit.HERE, m.gilt, 0.006, 28))
	var foot := await Work.mesh(under, func(k: Kit) -> void:
		k.tint = Color(0.28, 0.17, 0.12)
		k.lathe([[0, 0], [0.62, 0.0], [0.64, 0.02], [0.60, 0.07], [0.50, 0.085], [0.12, 0.09], [0.10, 0.14], [0, 0.14]], Kit.HERE, m.wood, 0.012, 64))
	_rung("Bell", BELL, bell, foot, Vector2(0.50, 0.50), true)
	var pan := await Work.mesh(under, func(k: Kit) -> void:
		k.tint = Color(0.13, 0.12, 0.12)
		k.lathe([[0, 0.0], [0.62, 0.0], [0.68, 0.03], [0.82, 0.24], [0.85, 0.25], [0.84, 0.27], [0.80, 0.255], [0.655, 0.055], [0.61, 0.035], [0, 0.035]], Kit.HERE, m.paint, 0.008, 72)
		k.tube([Vector3(-0.78, 0.20, 0), Vector3(-1.05, 0.27, 0), Vector3(-1.75, 0.36, 0.02)], [0.060, 0.052, 0.075], Kit.HERE, m.paint, true, 2, 16)
		k.tint = Color.WHITE
		for s: float in [-1.0, 1.0]: k.sphere(0.022, Vector3(-0.70, 0.17, s * 0.05), m.gilt, 10))
	_rung("Pan", PAN, pan, null, Vector2(0.62, 0.035), false)


## size: radius and height of its body.
func _rung(what: String, at: Vector3, mesh: ArrayMesh, foot: ArrayMesh, size: Vector2, is_bell: bool) -> void:
	var body := StaticBody3D.new()
	body.name = what
	body.position = at
	body.rotation.y = 0.6
	body.collision_layer = World.L_FURNITURE
	body.collision_mask = 0
	body.set_meta(&"surf", &"metal")
	body.set_meta(&"dust", 0.3)
	var c := CollisionShape3D.new()
	var can := CylinderShape3D.new()
	can.radius = size.x
	can.height = size.y
	c.shape = can
	c.position.y = size.y * 0.5
	body.add_child(c)
	if not is_bell:          # the rim of the pan, so that things stay in it
		for i in 12:
			var edge := CollisionShape3D.new()
			var plank := BoxShape3D.new()
			plank.size = Vector3(0.44, 0.03, 0.27)
			edge.shape = plank
			edge.transform = Transform3D(Basis(Vector3.UP, i * TAU / 12.0) * Basis(Vector3.RIGHT, -0.98), Basis(Vector3.UP, i * TAU / 12.0) * Vector3(0, 0.135, 0.755))
			body.add_child(edge)
	if foot: Work.show(body, "Foot", foot)
	add_child(body)
	var r := Rung.new()
	r.is_bell = is_bell
	r.looks = Work.show(body, "Looks", mesh)
	var feel := CollisionShape3D.new()
	var wide := CylinderShape3D.new()
	wide.radius = size.x + 0.05
	wide.height = 0.26
	feel.shape = wide
	feel.position.y = size.y + 0.13
	r.add_child(feel)
	body.add_child(r)
	rungs.append(r)
