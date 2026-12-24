class_name Leaf
extends AnimatableBody3D
## A part of a piece of furniture that moves: a door, a drawer, a lid. It has weight and friction, so it starts and stops softly. People use open() and close(), the cat pushes it
## with head and shoulders (CatGround calls shove), a paw can shove() or pry() it. It carries what lies on it, pushes loose things along, and is gentle with a cat or a person in its way:
## it slows down, waits, and gives up after a while.
##
##   var door := Leaf.hinge(root, "FridgeDoor", at * Kit.put(-0.30, 0.70, -0.33), Vector3.UP, 115.0, 14.0)   # stands on the hinge line, opens by 115 degrees around +y (minus = other way), 14 kg
##   var k := Kit.new()                                                                                     # its looks, built around the hinge as if it was closed
##   k.box(Vector3(0.60, 1.10, 0.05), Vector3(0.30, 0.55, 0), "gloss")
##   k.build(door, "Looks")
##   door.solid(Vector3(0.60, 1.10, 0.05), Vector3(0.30, 0.55, 0), &"metal", Color(0.9, 0.9, 0.9))           # what the cat touches. Call it again for more boxes (sides and bottom of a drawer)
##   door.handle = Vector3(0.56, 0.50, -0.06)                                                               # where a hand or a paw takes hold
##   door.sound = &"fridge"                                                                                 # Sfx plays fridge_open, fridge_shut, fridge_stop
##   door.latch = 0.6                                                                                       # a magnet: small pushes do not open it
##
##   var drawer := Leaf.slide(root, "Drawer", at, Vector3(0, 0, -1), 0.38, 3.0)                              # opens by 0.38 m along this direction, 3 kg
##
##   door.open()   door.open(0.3)   door.close()   door.place(0.2) (at once, for the start)   door.amount (0 shut .. 1 open)   await door.arrived

signal opened                    ## it has left the shut position
signal shut
signal arrived                   ## open() or close() is done, or something was in the way for too long
signal moved(amount: float)      ## in every tick while it moves

var amount: float: get = _get_amount      ## 0 shut .. 1 fully open
var value := 0.0                 ## the same in radians or metres
var speed := 0.0                 ## radians or metres per second, positive = opening
var travel := 1.0                ## how far it opens, in radians or metres
var slides := false              ## a drawer, not a hinge
var locked := false              ## it does not move when pushed. open() still works
var mass := 3.0
var latch := 0.0                 ## speed that a push must give before a shut leaf comes loose (magnet, catch)
var falls := 0.0                 ## pull towards shut in radians or metres per second², for a lid that falls or a spring. open() holds it until close(), let_go() or a shove
var friction := 0.6
var handle := Vector3.ZERO       ## in the space of the leaf
var sound := &"cupboard"
var loud := 0.25                 ## how loud a slam is for the human
var last_touch := &""            ## who moved it last: cat or human
var _axis := Vector3.UP          ## turning axis or direction of sliding, in the space of the leaf
var _rest := Transform3D.IDENTITY
var _reach := 0.05               ## from the axis to the far edge
var _goal := -1.0
var _pace := 1.0
var _held := false
var _press := 0.0                ## seconds that somebody has been in the way
var _wait := 0.0
var _tries := 0
var _shapes: Array[CollisionShape3D] = []
var _q := PhysicsShapeQueryParameters3D.new()


static func hinge(parent: Node, title: String, at: Variant, axis: Vector3, degrees: float, weight := 3.0) -> Leaf:
	var l := _make(parent, title, at, weight)
	l._axis = axis.normalized() * signf(degrees)
	l.travel = deg_to_rad(absf(degrees))
	return l


static func slide(parent: Node, title: String, at: Variant, way: Vector3, metres: float, weight := 3.0) -> Leaf:
	var l := _make(parent, title, at, weight)
	l.slides = true
	l._axis = way.normalized()
	l.travel = metres
	l.friction = 0.9
	l.sound = &"drawer"
	return l


static func _make(parent: Node, title: String, at: Variant, weight: float) -> Leaf:
	var l := Leaf.new()
	l.name = title
	l._rest = at if at is Transform3D else Transform3D(Basis.IDENTITY, at as Vector3)
	l.transform = l._rest
	l.mass = weight
	l.collision_layer = World.L_FURNITURE
	l.collision_mask = 0
	l.sync_to_physics = true
	l.set_physics_process(false)
	parent.add_child(l)
	return l


## Adds a solid box around `at` (in the space of the leaf). gi: average colour when it is big enough to throw light back into the room.
func solid(size: Vector3, at: Variant, surf: StringName, gi: Variant = null) -> void:
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	c.shape = s
	c.transform = at if at is Transform3D else Transform3D(Basis.IDENTITY, at as Vector3)
	add_child(c)
	_shapes.append(c)
	set_meta("surf", surf)
	for i in 8:
		var p := c.transform * (size * (Vector3(i & 1, (i >> 1) & 1, i >> 2) - Vector3.ONE * 0.5))
		_reach = maxf(_reach, (p - _axis * p.dot(_axis)).length())
	if gi is Color:
		var b := Node3D.new()                # the box for the bounce light is not centred on the hinge
		b.transform = c.transform
		Kit.mark(b, surf, gi, size)
		add_child(b)


func _get_amount() -> float:
	return value / travel


# =====================================================================  for others
## Somebody moves it by hand. pace: radians or metres per second, 0 = a calm hand.
func open(to := 1.0, pace := 0.0) -> void:
	_goal = clampf(to, 0.0, 1.0) * travel
	_pace = pace if pace > 0.0 else (0.55 if slides else 1.9)
	_held = false
	_press = 0.0
	_wait = 0.0
	_tries = 0
	last_touch = &"human"
	set_physics_process(true)


func close(pace := 0.0) -> void:
	open(0.0, pace)


## Puts it there at once and without a sound.
func place(to: float) -> void:
	_goal = -1.0
	speed = 0.0
	value = clampf(to, 0.0, 1.0) * travel
	transform = _pose(value)


## A lid that was held open may fall now.
func let_go() -> void:
	_goal = -1.0
	_held = false
	set_physics_process(true)


func is_moving() -> bool:
	return speed != 0.0 or _goal >= 0.0


## Where it is in the world when it is open by this much, radians or metres.
func pose_at(v: float) -> Transform3D:
	var parent := get_parent_node_3d()
	return (parent.global_transform if parent else Transform3D.IDENTITY) * _pose(v)


## A push at a place, impulse in kg m/s. A paw is about 0.3, a running cat 6, a person 20.
func shove(at: Vector3, impulse: Vector3) -> void:
	if locked: return
	var way := global_basis * _axis
	var more := impulse.dot(way) / mass if slides else (at - global_position).cross(impulse).dot(way) / maxf(mass * _reach * _reach / 3.0, 0.004)
	_give(more)


## A paw hooks behind the edge and pulls. strength 1 opens a kitchen cupboard by a third.
func pry(strength := 1.0) -> void:
	if not locked: _give(strength * (0.65 if slides else 1.6))


## Teeth pull at it (CatBite), a little in every tick. more: radians or metres per second. No latch: the teeth have their own way to get it open.
func pull(more: float) -> void:
	if locked: return
	if _goal >= 0.0: more *= 0.25
	speed = clampf(speed + more, -1.6 if slides else -4.5, 1.6 if slides else 4.5)
	_held = false
	last_touch = &"cat"
	set_physics_process(true)


func _give(more: float) -> void:
	if _goal >= 0.0: more *= 0.25                       # a hand holds it
	elif value == 0.0 and (more <= 0.0 or more < latch): return
	var top := 1.6 if slides else 4.5
	speed = clampf(speed + more, -top, top)
	_held = false
	last_touch = &"cat"
	set_physics_process(true)


# =====================================================================  motion
func _pose(v: float) -> Transform3D:
	return _rest * (Transform3D(Basis.IDENTITY, _axis * v) if slides else Transform3D(Basis(_axis, v), Vector3.ZERO))


func _physics_process(dt: float) -> void:
	var before := value
	if _goal >= 0.0: _follow_hand(dt)
	else:
		if falls > 0.0 and not _held and value > 0.0: speed -= falls * dt
		speed = move_toward(speed, 0.0, (friction + absf(speed) * (2.2 if slides else 0.9)) * dt * (0.25 if falls > 0.0 and not _held else 1.0))
	if speed != 0.0 and (_goal >= 0.0 or falls > 0.0) and _meets_somebody(clampf(value + speed * dt, 0.0, travel)): _be_gentle(dt)
	else: _press = maxf(_press - dt, 0.0)
	value += speed * dt
	if value <= 0.0:
		value = 0.0
		if before > 0.0: _slam()
	elif value >= travel:
		value = travel
		if speed > (0.5 if slides else 1.5):
			Sfx.play(StringName(sound + "_stop"), _middle(), -6.0)
			World.noise(_middle(), loud * 0.5, &"door", self)
		speed *= -0.18 if _goal < 0.0 and speed > 0.4 else 0.0
	if before == 0.0 and value > 0.0:
		Sfx.play(StringName(sound + "_open"), _middle(), -4.0)
		opened.emit()
	if value != before:
		transform = _pose(value)
		moved.emit(value / travel)
	elif speed == 0.0 and _goal < 0.0 and (falls == 0.0 or _held or value == 0.0): set_physics_process(false)


func _follow_hand(dt: float) -> void:
	if _wait > 0.0:
		_wait -= dt
		speed = move_toward(speed, 0.0, _pace * 6.0 * dt)
		return
	var left := _goal - value
	speed = move_toward(speed, clampf(left * 7.0, -_pace, _pace), _pace * 7.0 * dt)
	if absf(left) < 0.004 * travel and absf(speed) < _pace * 0.2:
		speed = left / dt
		_finish()


func _finish() -> void:
	_held = _goal > 0.0
	_goal = -1.0
	arrived.emit.call_deferred()


## A cat or a person in the way feels a soft push. Whoever does not move stops the leaf: it goes back a little, tries again, and stays there after the third time.
func _be_gentle(dt: float) -> void:
	_press += dt
	var most := 0.22 if slides else 0.35 / _reach
	speed = clampf(speed, -most, most)
	if _press < 0.4: return
	_press = 0.0
	if _goal < 0.0:
		speed = 0.0                     # a lid rests on the back of the cat
		return
	speed = -signf(speed) * most
	_wait = 1.1
	_tries += 1
	if _tries >= 3:
		speed = 0.0
		_finish()


func _meets_somebody(next: float) -> bool:
	var parent := get_parent_node_3d()
	var at := (parent.global_transform if parent else Transform3D.IDENTITY) * _pose(next)
	_q.collision_mask = World.L_CAT | World.L_HUMAN
	for c in _shapes:
		_q.shape = c.shape
		_q.transform = at * c.transform
		for hit: Dictionary in get_world_3d().direct_space_state.intersect_shape(_q, 4):
			if hit.collider == World.cat and World.cat.get("floor_body") == self: continue      # it sits in the drawer and rides along
			return true
	return false


func _slam() -> void:
	var hard := clampf(-speed / (0.8 if slides else 2.6), 0.0, 1.0)
	speed = 0.0
	Sfx.play(StringName(sound + "_shut"), _middle(), lerpf(-16.0, 0.0, hard))
	if hard > 0.15: World.noise(_middle(), loud * hard, &"door", self)
	if _goal >= 0.0: _finish()
	shut.emit()


func _middle() -> Vector3:
	return global_transform * (_shapes[0].position if not _shapes.is_empty() else Vector3.ZERO)
