class_name Baguette
extends Node
## A baguette of 92 cm and doors of 85. It comes in the paper bag. In the mouth it hangs across, so it sweeps tables and shelves clean when the cat turns, meets Robin's shins, and does not fit through a door:
## BONK, the cat stands still, tries again, BONK, turns its head, is through.
##   Baguette.now.bread   bonks  tries  swing (radians that the head is turned)      pack_in(bag)  falls_out(bag)

const WHO := &"in_bag"
const HALF := PropShapesGadgets.LONG * 0.5
const TURNED := 1.20             ## radians, then it is 35 cm wide
const AGAIN := 2                 ## at the second bonk the cat has understood
const SOLID_LOW := 0.10          ## metres that a tip may be in something before it counts

static var now: Baguette

var bread: Prop
var bonks := 0
var tries := 0
var swing := 0.0
var swept := 0
var fits := 0                    ## how often it went through a door in the end
var _in: Variant                 ## the bag in which it stands
var _packed: bool:
	get: return typeof(_in) == TYPE_OBJECT
var _side := 1.0
var _turn_for := 0.0
var _hold := Transform3D.IDENTITY
var _held := false
var _stun := 0.0
var _tried := 0.0
var _hit := {}
var _tips := [Vector3.INF, Vector3.INF]
var _shin := 0.0
var _q := PhysicsShapeQueryParameters3D.new()


static func steps() -> Array:
	return [{"at": 745, "name": "Baking something too long", "run": func() -> void:
		if World.cat == null or World.props == null or Gadgets.me == null: return
		Gadgets.me.add_child(Baguette.new())}]


func _init() -> void:
	name = "Bread"
	now = self
	process_physics_priority = 6
	var c := CapsuleShape3D.new()
	c.radius = 0.05
	c.height = HALF * 2.0
	_q.shape = c
	_q.collision_mask = World.L_PROPS


func _ready() -> void: Gadgets.keep("baguette", self)


func _exit_tree() -> void:
	if now == self: now = null


## Stands in the bag on the counter and leans out of it.
func pack_in(bag: Prop) -> void:
	if is_instance_valid(bread) and (bread.carried or Toys.is_seen(bread.global_position)): return
	Secrets.away(bread)
	bread = Props.make(&"baguette", bag.global_transform, {"title": "baguette"})
	_in = bag
	bread.claim(WHO)
	bread.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	bread.freeze = true
	bread.collision_layer = 0
	bread.collision_mask = 0
	_stand()


func _stand() -> void:
	bread.global_transform = (_in as Prop).global_transform * Transform3D(Basis(Vector3(0, 0, 1), PI * 0.5 + 0.20), Vector3(-0.045, HALF + 0.004, 0.0))


func falls_out(bag: Prop) -> void:
	if not _packed or not is_same(_in, bag) or not is_instance_valid(bread): return
	_in = null
	var x := bread.global_transform
	bread.unclaim(WHO)
	bread.global_transform = x
	bread.freeze = false
	bread.sleeping = false
	bread.linear_velocity = bag.linear_velocity + Vector3(0.3, 0.2, 0.5)
	bread.angular_velocity = Vector3(0.4, 1.0, 2.2)
	bread.start_again()


## The bag is gone, and the bread is still there.
func falls_out_of_nothing() -> void:
	_in = null
	bread.unclaim(WHO)
	bread.freeze = false


## One for the tests.
func bring(at: Vector3) -> Prop:
	_in = null
	Secrets.away(bread)
	bread = Props.make(&"baguette", Transform3D(Basis(), at), {"title": "baguette"}, false)
	return bread


func _physics_process(dt: float) -> void:
	if not is_instance_valid(bread): return
	if _packed:
		if is_instance_valid(_in): _stand()
		else:
			falls_out_of_nothing()
		return
	var cat := World.cat as Cat
	if cat.holding != bread:
		_held = false
		return
	var mouth := cat.get_node(^"Mouth") as CatMouth
	if not _held:
		_held = true
		_hold = mouth._hold
		swing = 0.0
		tries = 0
		_turn_for = 0.0
		_stun = 0.0
		_tips = [Vector3.INF, Vector3.INF]
	_carry(cat, mouth, dt)


func _carry(cat: Cat, mouth: CatMouth, dt: float) -> void:
	_stun -= dt
	_tried -= dt
	_turn_for -= dt
	_shin -= dt
	if _tried <= 0.0: tries = 0
	var at := mouth._at_mouth()
	var v := cat.velocity
	v.y = 0.0
	var ends := [_free(cat, at, -1.0, v * dt * 2.0), _free(cat, at, 1.0, v * dt * 2.0)]
	var stuck: bool = ends[0] < 1.0 or ends[1] < 1.0
	var walks := cat.mode == Cat.Mode.GROUND and v.length() > 0.45
	if stuck and walks and _stun <= 0.0 and swing < 0.35 and _turn_for <= 0.0:
		var nose := v.normalized()
		if _meets(cat, at, ends, nose): _bonk(cat, nose, ends)
	elif stuck and not walks and _stun <= 0.0 and _turn_for <= 0.0 and cat.wish.length() < 0.2 and absf(cat.turn) < 0.5: _turn_for = 0.25      # it stands beside a wall: the head gives way
	if _turn_for > 0.0 and stuck: _turn_for = maxf(_turn_for, 0.25)           # not through yet
	var was := swing
	swing = move_toward(swing, TURNED if _turn_for > 0.0 else 0.0, dt * (9.0 if _turn_for > 0.0 else 4.0))
	if was > 0.0 and swing == 0.0 and tries >= AGAIN: fits += 1
	if _stun > 0.0: cat.ground_move.vel *= exp(-14.0 * dt)
	mouth._hold = Transform3D(Basis(Vector3.UP, swing * _side), Vector3.ZERO) * Transform3D(Basis(Vector3.BACK, 0.10 * sin(cat.stride * TAU) * clampf(absf(cat.speed) / 3.0, 0.0, 1.0)), Vector3.ZERO) * _hold
	_sweep(cat, at, dt)


## 1 = there is room for this half of the bread, as it would hang straight. ahead: where it will be soon.
func _free(cat: Cat, at: Transform3D, side: float, ahead: Vector3) -> float:
	var from := at.origin + ahead
	from.y = maxf(from.y, cat.global_position.y + 0.09)
	var way := at.basis.x * side
	way.y = 0.0
	way = way.normalized()
	var h := cat.ray(from, from + way * HALF, World.SOLID)
	if h.is_empty(): return 1.0
	var share := from.distance_to(h.position) / HALF
	return share if share < 1.0 - SOLID_LOW / HALF else 1.0


## Only what comes against the bread from the front stops it, not a wall that the cat walks along: there the head turns away without a sound.
func _meets(cat: Cat, at: Transform3D, ends: Array, nose: Vector3) -> bool:
	for i in 2:
		if ends[i] >= 1.0: continue
		var way := at.basis.x * (-1.0 if i == 0 else 1.0)
		way.y = 0.0
		var tip := at.origin + way.normalized() * (HALF - 0.05)
		tip.y = maxf(tip.y, cat.global_position.y + 0.09)
		var h := cat.ray(tip - nose * 0.30, tip + nose * 0.14, World.SOLID)
		if not h.is_empty() and absf((h.normal as Vector3).dot(nose)) > 0.5: return true
	_side = -1.0 if ends[0] < ends[1] else 1.0
	_turn_for = 0.2
	return false


func _bonk(cat: Cat, nose: Vector3, ends: Array) -> void:
	bonks += 1
	tries += 1
	_tried = 6.0
	_stun = 0.42
	var hard := clampf(cat.velocity.length() / 5.0, 0.2, 1.0)
	cat.ground_move.start_with(nose * -(0.9 + hard * 1.2), true)
	if cat.camera: cat.camera.kick(0.10 + 0.22 * hard)
	Sfx.play(&"bonk", bread.global_position, lerpf(-2.0, 5.0, hard), 0.85 + 0.12 * tries)
	World.noise(bread.global_position, 0.4 + 0.3 * hard, &"bump", bread)
	var tip := bread.global_position + cat.global_basis.x * (HALF * 0.94 * (-1.0 if ends[0] < ends[1] else 1.0))
	Grains.burst(&"crumbs", tip, 14, 0.9)
	cat.look(WHO, {"pupil": 1.0})
	get_tree().create_timer(0.8).timeout.connect(func() -> void: if World.cat: (World.cat as Cat).look(WHO, {}))
	if tries == 1: Toys.trick(&"baguette", "It does not fit", 20, bread.global_position)
	Bus.moment.emit(0.35, bread.global_position)
	if tries >= AGAIN:
		_side = -1.0 if ends[0] < ends[1] else 1.0
		_turn_for = 1.1
		_stun = 0.25


## What stands on the table is no reason to turn round slowly.
func _sweep(cat: Cat, at: Transform3D, dt: float) -> void:
	var axis := bread.global_basis.x.normalized()
	var a := [bread.global_transform * Vector3(-HALF, 0.03, 0), bread.global_transform * Vector3(HALF, 0.03, 0)]
	var va: Vector3 = (a[0] - _tips[0]) / dt if _tips[0] != Vector3.INF else Vector3.ZERO
	var vb: Vector3 = (a[1] - _tips[1]) / dt if _tips[1] != Vector3.INF else Vector3.ZERO
	_tips = a
	if va.length() > 14.0 or vb.length() > 14.0 or maxf(va.length(), vb.length()) < 0.5: return
	_q.transform = Transform3D(Basis(Quaternion(Vector3.UP, axis)), at.origin.lerp((a[0] + a[1]) * 0.5, 0.9))
	_q.exclude = [bread.get_rid()]
	var t := Props.now()
	for h: Dictionary in cat.space.intersect_shape(_q, 12):
		var p := h.collider as Prop
		if p == null or p.carried or p.is_broken or p.mass > 4.0 or t - float(_hit.get(p.get_instance_id(), -9.0)) < 0.35: continue
		var along := clampf((p.center() - (a[0] as Vector3)).dot(axis) / (HALF * 2.0), 0.0, 1.0)
		var v := va.lerp(vb, along)
		if v.length() < 0.5: continue
		_hit[p.get_instance_id()] = t
		p.shove(p.center(), (v * 0.9 + Vector3.UP * 0.4) * p.mass / (1.0 + p.mass / 1.5))
		swept += 1
		Sfx.impact(&"wood", p.surf, minf(v.length(), 4.0), p.center(), 0.2)
	if _hit.size() > 60: _hit.clear()
	var r := World.human as Human
	if r == null or _shin > 0.0: return
	for i in 9:
		var q: Vector3 = (a[0] as Vector3).lerp(a[1], i / 8.0)
		if Vector2(q.x - r.global_position.x, q.z - r.global_position.z).length() > 0.17 or absf(q.y - r.global_position.y) > 0.7: continue
		var v := va.lerp(vb, i / 8.0)
		if v.length() < 2.0: return
		_shin = 5.0
		Sfx.play(&"bonk", q, 2.0, 1.2)
		if r.slip(&"cat", v): Toys.trick(&"baguette", "Shin high", 40, q)
		return


func pack() -> Dictionary: return {"at": Gadgets.place(bread) if is_instance_valid(bread) and not _packed and not bread.carried else []}


func unpack(d: Dictionary) -> void:
	_in = null
	_held = false
	Secrets.away(bread)
	bread = null
	var at: Array = d.get("at", [])
	if at.size() == 7: bread = Props.make(&"baguette", Gadgets.to_place(at), {"title": "baguette"})
