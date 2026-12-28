class_name HumanHands
extends Node
## What Robin has in the hands: loose things (Prop), the handle of a door or drawer (Leaf), a broom, the cat. It is a part of Human, others use the orders of Human:
##   pick_up(thing)  put_down(side, place)  drop(side)  open(leaf, amount)  close(leaf)  take_cat()  put_cat(place)  stroke(on)  take_broom()  put_broom()
##
## A thing in a hand is no physical body (carried = true, frozen, no layers). A cup or a bowl is carried in front of the chest and stays level, whatever the wrist does. A book hangs from
## the hand along the thigh, small things disappear in the fist. The cat sits on the left arm with its back to the chest of Robin, the right hand is under its chest,
## strokes it, or opens a door.

const CARRY := Vector3(0.215, 0.175, -0.335)     ## where a cup is carried, from the middle of the hips, for the right hand
const CAT_AT := Vector3(-0.055, -0.285, -0.232)  ## the cat on the arm, from the chest of Robin. Its origin is below its hind paws
const CAT_TURN := Vector3(0.0, 0.42, 0.0)
const CAT_GRAB := [Vector3(0.0, 0.10, 0.10), Vector3(0.0, 0.10, -0.09)]          ## hands at a cat that stands: below the hips, below the chest
const CAT_HOLD := [Vector3(0.035, 0.035, 0.015), Vector3(0.075, 0.205, -0.085)]  ## and at the cat on the arm
const HIPS := 0.905
const LEVEL := ["o", "round", "hollow"]

signal cat_left                  ## the cat has jumped off the arm

var human: Human
var held: Array = [null, null]   ## Prop or null: left, right
var cat_on_arm := false
var broom: Node3D                ## null, or in both hands
var strokes := false

var _from: Array[Transform3D] = [Transform3D.IDENTITY, Transform3D.IDENTITY]     ## the thing in the frame of the hand when it was grabbed
var _t := PackedFloat32Array([0.0, 0.0])
var _layers: Array = [[0, 0], [0, 0]]
var _place: Array = [null, null]                 ## [from, to, t] of a thing that is just being put down
var _mark: Array[Node3D] = []    ## where a hand goes. They hang on Human, so they are as smooth as the body
var _follow: Array = [null, null]                ## [body, place in its space] or null
var _cat_from := Transform3D.IDENTITY
var _cat_to := Transform3D.IDENTITY
var _cat_t := 1.0
var _cat_long := 1.0
var _cat_low := false            ## it is on the way down
var _stroke := 0.0


func _init(h: Human) -> void:
	human = h
	name = "Hands"
	process_priority = -3                        # after the motion, so a thing hangs on the hand of this picture
	for i in 2:
		var m := Node3D.new()
		m.name = "HandGoal%d" % i
		h.add_child(m)
		_mark.append(m)


# --- to read ---

func holds(i: int) -> bool: return held[i] != null or broom != null or cat_on_arm and i == 0


func side_of(thing: Node) -> int: return held.find(thing)


## A cup, a bowl, a glass: it stays level.
static func is_level(p: Prop) -> bool:
	var row := PropKinds.of(p.kind)
	return PropKinds.has_flag(p.kind, "o") or LEVEL.has(row[2]) and p.look.box.size.y > 0.04 or row[2] == "box" and p.look.box.size[p.look.box.size.min_axis_index()] > 0.055


## Half of the thickness between palm and fingers.
static func _thick(p: Prop) -> float:
	var s := p.look.box.size
	return minf(s.x, s.z) * 0.5 if is_level(p) else s[s.min_axis_index()] * 0.5


# --- where to stand ---

## [place, angle, hand] from which a hand gets to a point, or [] when there is none. leaf: Robin has to stay out of its way. both: with two hands.
func spot(p: Vector3, wanted := "", leaf: Leaf = null, to := 1.0, both := false) -> Array:
	var h := human
	var list := []
	var room := Plan.room_at(p)
	if room == &"outside":                               # a handle in the thickness of the outer wall (the glass door): the room before it counts
		var b := Plan.BOUNDS.grow(-0.35)
		room = Plan.room_at(Vector3(clampf(p.x, b.position.x, b.end.x), 0.0, clampf(p.z, b.position.y, b.end.y)))
	var best := 0.30 if both else lerpf(0.35, 0.46, smoothstep(0.10, 0.60, p.y))             # the hand gets to the floor from 0.40 m at most
	for ring in 5 if both else 9:
		for k in 24:
			var far := (0.26 if both else 0.32) + 0.075 * ring
			var q := Vector3(p.x, h.global_position.y, p.z) + Vector3(far, 0.0, 0.0).rotated(Vector3.UP, TAU * k / 24.0)
			if h.map == null or not h.map.can_stand(q) or Plan.room_at(q) != room and Plan.room_at(q) != &"hall" and room != &"hall": continue
			var score := absf(far - best) * 2.2 + q.distance_to(h.global_position) * 0.16 + maxf(0.28 - h.map.room(q), 0.0) * 2.0
			list.append([score, q])
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var tries := 0
	for one: Array in list:
		var q: Vector3 = one[1]
		if leaf and _in_leaf(leaf, q, to): continue
		var from := q + Vector3.UP * 1.30
		var hit := World.ray(from, p + (from - p).normalized() * 0.07, World.L_WORLD | World.L_FURNITURE)
		if not hit.is_empty() and hit.collider != leaf: continue
		tries += 1
		if tries > 14: break
		var yaw := atan2(q.x - p.x, q.z - p.z)
		var inv := Transform3D(Basis(Vector3.UP, yaw), q).affine_inverse()
		for s: String in (["r", "l"] if wanted == "" else [wanted]):
			var i := Human._side(s)
			if holds(i) and wanted == "": continue
			if h.motion.arms.can(i, inv * p): return [q, yaw, s]
	return []


## Would the leaf hit somebody who stands there, on its way to this opening?
func _in_leaf(leaf: Leaf, q: Vector3, to: float) -> bool:
	var a := leaf.value
	var b := to * leaf.travel
	for k in 7:
		var at := leaf.pose_at(lerpf(a, b, k / 6.0))
		for c in leaf._shapes:
			var x := at * c.transform
			var l := x.affine_inverse() * Vector3(q.x, clampf(x.origin.y, 0.1, 1.7), q.z)
			var half := (c.shape as BoxShape3D).size * 0.5
			var out := (l.abs() - half).max(Vector3.ZERO)
			if out.length() < 0.19: return true
	return false


# --- a loose thing ---

## Where the hand goes to take a thing, and how the palm lies.
func grab_point(i: int, p: Prop, at: Transform3D) -> Array:
	var c := at * p.look.box.get_center()
	if is_level(p):
		var aside := human.global_basis.x * HumanMotionRig.SIDE[i] * minf(_thick(p) - 0.006, 0.055)
		return [c + aside + Vector3.UP * minf(p.look.box.size.y * 0.08, 0.02), &"side"]
	return [Vector3(c.x, c.y + maxf(p.look.box.size.y * 0.5, 0.0) + 0.012, c.z), &"down"]


func grab(i: int, p: Prop) -> void:
	p.touch(&"human")
	_layers[i] = [p.collision_layer, p.collision_mask]
	p.carried = true
	p.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	p.freeze = true
	p.collision_layer = 0
	p.collision_mask = 0
	p.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	held[i] = p
	_place[i] = null
	_from[i] = human.motion.palm(i).affine_inverse() * p.global_transform
	_t[i] = 0.0


func grip_of(p: Prop) -> float:
	if is_level(p): return clampf(0.62 - _thick(p) * 5.0, 0.22, 0.60)
	return clampf(0.80 - _thick(p) * 9.0, 0.35, 0.80)


## The arm goes back to its work: it carries what it has.
func take_up(i: int, seconds := 0.7) -> void:
	_follow[i] = null
	var arms := human.motion.arms
	if cat_on_arm or broom or held[i] and is_level(held[i]):
		arms.reach(i, _mark[i], &"side", false)
		if cat_on_arm: arms.palm[i] = Vector3(-52.0, 0.0, 0.0) if i == 0 else Vector3(-14.0, 8.0, 0.0)
		arms.grip[i] = 0.30 if cat_on_arm else 0.86 if broom else grip_of(held[i])
		_set_marks(1.0)
	elif held[i]:
		arms.give(i, HumanMotionArms.HANG, seconds)
		arms.grip[i] = grip_of(held[i])
	else: arms.grip[i] = -1.0


## Lets the thing stand at a place, softly.
func set_down(i: int, at: Transform3D) -> void:
	if held[i]: _place[i] = [(held[i] as Prop).global_transform, at, 0.0]


func let_fall(i: int, push := Vector3.ZERO) -> void:
	var p := held[i] as Prop
	held[i] = null
	_place[i] = null
	human.motion.arms.grip[i] = -1.0
	if p == null or not is_instance_valid(p): return
	p.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
	p.collision_layer = _layers[i][0]
	p.collision_mask = _layers[i][1]
	p.carried = false
	p.freeze = false
	p.reset_physics_interpolation()
	p.linear_velocity = push
	p.angular_velocity = Vector3.ZERO
	p.touch(&"human")
	p.add_collision_exception_with(human.solid)
	var a := p.get_instance_id()                     # both may be gone by then
	var b := human.solid.get_instance_id()
	get_tree().create_timer(0.8).timeout.connect(func() -> void:
		var q := instance_from_id(a) as Prop
		var s := instance_from_id(b) as PhysicsBody3D
		if q and s and not q.has_meta(&"no_kick"): q.remove_collision_exception_with(s))


## A thing that was just being put down stays in the hand.
func cancel_down() -> void:
	for i in 2: _place[i] = null


## The broom flies out of both hands, falls over somewhere, and lies there until a broom is taken again.
func throw_broom(push: Vector3) -> RigidBody3D:
	if broom == null: return null
	var from := broom.global_transform
	take_broom(false)
	_end_loose()
	var b := RigidBody3D.new()
	b.name = "BroomThatFell"
	b.mass = 0.7
	b.collision_layer = World.L_PROPS
	b.collision_mask = World.SOLID | World.L_PROPS
	b.set_meta("surf", &"wood")
	var looks := make_broom()
	b.add_child(looks)
	for one: Array in [[Vector3(0.026, 1.18, 0.026), Vector3(0.0, 0.70, 0.0)], [Vector3(0.24, 0.10, 0.06), Vector3(0.0, 0.05, 0.0)]]:
		var c := CollisionShape3D.new()
		c.shape = BoxShape3D.new()
		(c.shape as BoxShape3D).size = one[0]
		c.position = one[1]
		b.add_child(c)
	World.stage.add_child(b)
	b.global_transform = from
	b.reset_physics_interpolation()
	b.add_collision_exception_with(human.solid)
	b.linear_velocity = push
	b.angular_velocity = human.global_basis * Vector3(-2.6, 0.5, 1.2)
	b.contact_monitor = true
	b.max_contacts_reported = 2
	b.body_entered.connect(func(_o: Node) -> void:
		if b.linear_velocity.length() > 0.5 or b.angular_velocity.length() > 1.5: Sfx.play(&"thud_wood", b.global_position, -4.0, 1.5))
	_loose = b
	return b


var _loose: RigidBody3D          ## a broom that lies somewhere

func _end_loose() -> void:
	if is_instance_valid(_loose): _loose.queue_free()
	_loose = null


## The hand follows a place on something that moves.
func follow(i: int, body: Node3D, at: Vector3, palm: StringName, how: float) -> void:
	_follow[i] = [body, at]
	_mark[i].global_position = body.global_transform * at
	_mark[i].reset_physics_interpolation()
	human.motion.arms.reach(i, _mark[i], palm, false)
	human.motion.arms.grip[i] = how


func unfollow(i: int) -> void:
	if _follow[i] == null: return
	_follow[i] = null
	human.let_go("l" if i == 0 else "r")
	if not holds(i): human.motion.arms.grip[i] = -1.0


# --- the cat ---

## A place of the cat in the space of Robin.
func _cat_home() -> Transform3D:
	return Transform3D(Basis.from_euler(CAT_TURN), human.motion.rig.chest_at + CAT_AT)


func _hips() -> float: return human.motion.rig.hips_at.y if human.motion.posture == &"sit" else HIPS


## Which hand takes the hips of the cat: the one that is nearer.
func cat_points(cat: Cat) -> Array:
	var inv := human.global_transform.affine_inverse() * cat.global_transform
	return CAT_GRAB if (inv * (CAT_GRAB[0] as Vector3)).x <= (inv * (CAT_GRAB[1] as Vector3)).x else [CAT_GRAB[1], CAT_GRAB[0]]


func lift_cat() -> void:
	var cat := World.cat as Cat
	_grab_at = cat_points(cat)
	_cat_from = human.global_transform.affine_inverse() * cat.global_transform
	_cat_to = _cat_home()
	_cat_t = 0.0
	_cat_long = 1.45
	_cat_low = false
	cat.carry(human, _cat_from)
	cat_on_arm = true
	for i in 2: take_up(i)


var _grab_at: Array = CAT_GRAB


## Down to a place in the world.
func lower_cat(to: Transform3D) -> void:
	if not cat_on_arm: return
	strokes = false
	_grab_at = CAT_GRAB
	_cat_from = _cat_home()
	_cat_to = human.global_transform.affine_inverse() * to
	_cat_t = 0.0
	_cat_long = 1.65
	_cat_low = true
	for i in 2: take_up(i)


func cat_moves() -> bool: return cat_on_arm and _cat_t < 1.0


func free_cat(push := Vector3.ZERO) -> void:
	if not cat_on_arm: return
	cat_on_arm = false
	strokes = false
	(World.cat as Cat).release(push)
	for i in 2:
		human.let_go("l" if i == 0 else "r")
		human.motion.arms.grip[i] = -1.0


func _tick_cat(dt: float) -> void:
	var cat := World.cat as Cat
	if cat == null or cat.mode != Cat.Mode.CARRIED:
		cat_on_arm = false
		strokes = false
		for i in 2: human.let_go("l" if i == 0 else "r")
		for i in 2: human.motion.arms.grip[i] = -1.0
		cat_left.emit()
		return
	_cat_t = minf(_cat_t + dt / _cat_long, 1.0)
	if not _cat_low: _cat_to = _cat_home()                   # it comes up with the chest, and goes with every step
	var e := smoothstep(0.0, 1.0, _cat_t)
	var at := _cat_from.interpolate_with(_cat_to, e)
	# first to the chest and then up, never through the legs of Robin
	at.origin.z -= (0.03 if _cat_low else 0.08) * sin(PI * e)
	cat.set_meta("carry_at", at)
	var hold := 1.0 - e if _cat_low else e
	for i in 2:
		if _follow[i]: continue
		_mark[i].position = at * (_grab_at[i] as Vector3).lerp(CAT_HOLD[i], hold)
	if strokes and _follow[1] == null:           # along the head and down the back, then through the air to the head again
		_stroke = fposmod(_stroke + dt / 1.7, 1.0)
		var k := smoothstep(0.0, 0.72, _stroke) - smoothstep(0.72, 1.0, _stroke)
		var off := 0.045 * sin(PI * clampf((_stroke - 0.72) / 0.28, 0.0, 1.0))
		_mark[1].position = at * (Vector3(0.050, 0.385, -0.055).lerp(Vector3(0.090, 0.165, 0.020), k) + Vector3(off, 0.0, -off))


# --- the broom ---

## Bristles at the origin, the stick along +y.
static func make_broom() -> Node3D:
	var n := Node3D.new()
	n.name = "BroomInHand"
	var k := Kit.new()
	var birch := Mats.of("birch")
	k.rod(Vector3(0.0, 0.085, 0.0), Vector3(0.0, 1.30, 0.0), 0.0115, birch)
	k.box(Vector3(0.24, 0.036, 0.052), Vector3(0.0, 0.085, 0.0), birch, 0.006)
	var straw := Mats.of("sisal", Color(0.75, 0.67, 0.45))
	for i in 34:
		for z: float in [-0.013, 0.013]:
			var x := -0.112 + i * 0.0068
			k.rod(Vector3(x, 0.070, z), Vector3(x + 0.008 * sin(i * 5.0 + z * 90.0), 0.004 * sin(i * 3.0) + 0.002, z * 1.6 + 0.004 * sin(i * 7.0)), 0.0024, straw)
	k.build(n, "Looks")
	return n


func take_broom(on: bool) -> void:
	if on == (broom != null): return
	if on:
		_end_loose()
		broom = make_broom()
		broom.top_level = true
		MoverLamps.join(broom, World.SEE_HUMAN)
		World.stage.add_child(broom)
		for i in 2: take_up(i)
	else:
		broom.queue_free()
		broom = null
		for i in 2:
			human.let_go("l" if i == 0 else "r")
			human.motion.arms.grip[i] = -1.0


func _hold_broom() -> void:
	var a := human.motion.hand_at(0)
	var b := human.motion.hand_at(1)
	var up := (a - b).normalized()
	if up.y < 0.2: up = Vector3.UP
	var ahead := -human.global_basis.z
	var x := up.cross(ahead).normalized()
	var down := (b.y - 0.012) / maxf(up.y, 0.2)              # so far below the lower hand the stick meets the floor
	broom.global_transform = Transform3D(Basis(x, up, x.cross(up)), b - up * minf(down, 1.15))


# --- every tick, every picture ---

func _set_marks(e: float) -> void:
	var y := _hips()
	for i in 2:
		if _follow[i]: continue
		var s: float = HumanMotionRig.SIDE[i]
		var to := Vector3(CARRY.x * s, y + CARRY.y, CARRY.z)
		if broom: to = [Vector3(0.05, y + 0.36, -0.26), Vector3(0.16, y + 0.02, -0.34)][i]
		elif cat_on_arm: continue
		_mark[i].position = to if e >= 1.0 else _mark[i].position.lerp(to, e)
		if e >= 1.0: _mark[i].reset_physics_interpolation()


## Called by Human in every tick.
func tick(dt: float) -> void:
	for i in 2:
		if held[i] and not is_instance_valid(held[i]): held[i] = null
		var f: Variant = _follow[i]
		if f and is_instance_valid(f[0]): _mark[i].global_position = (f[0] as Node3D).global_transform * (f[1] as Vector3)
	if held[0] or held[1] or broom: _set_marks(minf(dt * 9.0, 0.99))
	if cat_on_arm: _tick_cat(dt)


func _process(dt: float) -> void:
	if broom: _hold_broom()
	for i in 2:
		if not is_instance_valid(held[i]): continue          # first this: a thing that is gone cannot even be cast
		var p := held[i] as Prop
		if p == null: continue
		if _place[i]:
			var l: Array = _place[i]
			l[2] = minf(l[2] + dt / 0.22, 1.0)
			p.global_transform = (l[0] as Transform3D).interpolate_with(l[1], smoothstep(0.0, 1.0, l[2]))
			if l[2] >= 1.0: let_fall(i)
			continue
		_t[i] += dt
		var hand := human.motion.palm(i)
		var goal := _in_hand(i, p, hand)
		var e := smoothstep(0.0, 0.35, _t[i])
		p.global_transform = goal if e >= 1.0 else (hand * _from[i]).interpolate_with(goal, e)


func _in_hand(i: int, p: Prop, hand: Transform3D) -> Transform3D:
	var box := p.look.box
	var out := -hand.basis.x * HumanMotionRig.SIDE[i]        # out of the palm
	if is_level(p):
		var yaw := human.motion._x.basis.get_euler().y
		var b := Basis(Vector3.UP, yaw + (PI if i == 0 else 0.0))              # the handle of a mug points outwards
		if human.motion.plays.title == &"drink" and i == 1: b = Basis(human.motion._x.basis.x, human.motion.plays.sip * 0.95) * b
		var flat := Vector3(out.x, 0.0, out.z).normalized() if absf(out.y) < 0.9 else out
		return Transform3D(b, hand.origin + flat * minf(_thick(p) - 0.006, 0.055) - b * (box.get_center() + Vector3.UP * minf(box.size.y * 0.08, 0.02)))
	var long := box.size.max_axis_index()
	var thin := box.size.min_axis_index()
	if thin == long: thin = (long + 1) % 3
	var ax := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	ax[long] = -hand.basis.y
	ax[thin] = out
	var third := 3 - long - thin
	ax[third] = (ax[(third + 1) % 3] as Vector3).cross(ax[(third + 2) % 3])
	var turn := Basis(ax[0], ax[1], ax[2]).orthonormalized()
	var below := maxf(box.size[long] * 0.5 - 0.055, 0.0) if box.size[long] > 0.16 else 0.02
	return Transform3D(turn, hand.origin + out * (box.size[thin] * 0.5 - 0.010) - hand.basis.y * below - turn * box.get_center())
