extends AnimatableBody3D
## The arm of a record: walnut and brass, long enough to walk on. Its head hangs beside the rim. A swat, or a cat that jumps onto the head, puts the needle down: SKRRT.
## Then it is drawn inwards while the record turns, and its tail swings out over the next record: a bridge. After a while it lifts itself and goes back.
## Its own space: the pin is the origin, -Z points to the needle, +Z to the tail.

const Giant := preload("res://src/under/giant.gd")
const Work := preload("res://src/under/shell_work.gd")

enum State { REST, DROPS, PLAYS, ENDS, RETURNS }
const LIFT := 0.10                     ## metres that the needle hangs above the record
const WIDE := 0.34
const THICK := 0.10
const HEAD := 0.60                     ## length of the brass head
const INWARD := 0.008                  ## metres for each turn a minute, in a second
const BRIDGE := 25.0                   ## seconds that the bridge stays
const AGAIN := 0.45                    ## seconds between two swats that count

var of: Node
var record: Node3D
var state := State.REST
var from_middle := 0.0                 ## where the needle is, metres from the middle of the record
var _pin := Vector3.ZERO
var _front := 4.35
var _tail := 2.4
var _side := -1.0
var _base := 0.0                       ## direction from the pin to the middle of the record
var _far := 0.0
var _slope := 0.0
var _rest := 4.7
var _first := 4.1
var _last := 1.75
var _up := 1.0                         ## 0 the needle is down .. 1 lifted
var _time := 0.0
var _quiet := 0.0
var _kick := 0.0                       ## metres that the paw has pushed it, still to go
var _way := -1.0


## o: pin (x, z), front, tail (metres), top (height of the board above the needle), end (height of the board at the tail), rest first last (needle, metres from the middle), side (1 or -1)
func setup(part: Node, rec: Node3D, o: Dictionary) -> void:
	of = part
	record = rec
	_front = o.front
	_tail = o.tail
	_side = o.side
	_rest = o.rest
	_first = o.first
	_last = o.last
	var from: Vector3 = rec.position
	var to := Vector2(from.x - (o.pin as Vector2).x, from.z - (o.pin as Vector2).y)
	_far = to.length()
	_base = to.angle()
	_slope = atan2(float(o.end) - float(o.top), _front + _tail)
	_pin = Vector3(o.pin.x, float(o.top) + sin(_slope) * _front, o.pin.y)
	name = "Arm" + String(rec.name)
	sync_to_physics = false
	collision_layer = World.L_FURNITURE
	collision_mask = 0
	_box(Vector3(WIDE, THICK, _front + _tail - HEAD * 0.5), Vector3(0, -THICK * 0.5, (_tail - _front + HEAD * 0.5) * 0.5))
	_box(Vector3(0.40, 0.37, HEAD), Vector3(0, -0.185, -_front))          # deep enough for a paw that strikes 14 cm above the record while the needle is lifted
	Kit.mark(self, &"wood")
	set_meta(&"dust", 0.3)
	rest()


func _box(size: Vector3, at: Vector3) -> void:
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	c.shape = s
	c.position = at
	add_child(c)


func rest() -> void:
	state = State.REST
	from_middle = _rest
	_up = 1.0
	_kick = 0.0
	_quiet = 0.0
	_place()
	reset_physics_interpolation()


func long_front() -> float: return _front


func is_down() -> bool: return _up < 0.05


func _place() -> void:
	var c := (_far * _far + _front * _front - from_middle * from_middle) / (2.0 * _far * _front)
	var a := _base + _side * acos(clampf(c, -1.0, 1.0))
	var pitch := -_slope + _up * LIFT / _front
	transform = Transform3D(Basis(Vector3.UP, atan2(-cos(a), -sin(a))) * Basis(Vector3.RIGHT, pitch), _pin)


## Where the needle touches, in the hall.
func needle() -> Vector3: return global_transform * Vector3(0, -0.30, -_front)


## A paw, or somebody who runs into it.
func shove(at: Vector3, _impulse: Vector3) -> void:
	if _quiet > 0.0 or global_transform.affine_inverse().basis.z.dot(at - global_position) > -_front * 0.35 and state != State.REST: return
	_touch()


func _touch() -> void:
	_quiet = AGAIN
	match state:
		State.REST, State.RETURNS:
			state = State.DROPS
			_time = 0.0
		State.PLAYS, State.ENDS:
			_way = -_way
			_kick = 0.32 * _way
			state = State.PLAYS
			of.call(&"scratch", self, needle())


func tick(dt: float) -> void:
	_quiet -= dt
	_time += dt
	var cat := World.cat as Cat
	var on_it := cat != null and cat.mode == Cat.Mode.GROUND and cat.floor_body == self
	match state:
		State.REST:
			if on_it and to_local(cat.global_position).z < -_front + 0.9: _touch()
			return
		State.DROPS:
			from_middle = move_toward(from_middle, _first, 3.2 * dt)
			if from_middle <= _first + 0.02:
				_up = move_toward(_up, 0.0, 9.0 * dt)
				if _up <= 0.0:
					state = State.PLAYS
					of.call(&"scratch", self, needle())
		State.PLAYS:
			var go := signf(_kick) * minf(absf(_kick), 2.4 * dt)
			_kick -= go
			from_middle = clampf(from_middle + go - INWARD * float(record.call(&"rpm")) * dt, _last, _first)
			if from_middle <= _last + 0.001 and _kick == 0.0:
				state = State.ENDS
				_time = 0.0
		State.ENDS:
			if on_it: _time = minf(_time, BRIDGE - 4.0)
			if _time > BRIDGE: state = State.RETURNS
		State.RETURNS:
			if _up < 1.0: _up = move_toward(_up, 1.0, 1.5 * dt)
			else: from_middle = move_toward(from_middle, _rest, 0.75 * dt)
			if from_middle >= _rest: state = State.REST
	_place()


# --- looks ---

func dress(under: Node3D) -> void:
	var walnut: Material = Giant.old("walnut", Color(1.25, 1.12, 1.0), 1.0, {"dust": 0.45, "worn": 0.7, "grime": 0.4})
	var brass: Material = Giant.old("brass", Color(0.70, 0.64, 0.56), 1.0, {"dust": 0.6, "worn": 0.35, "grime": 1.0})
	var black: Material = Giant.old("rubber", Color(0.07, 0.07, 0.075), 1.0, {"dust": 0.5})
	var red: Material = Giant.old("gloss", Color(0.62, 0.09, 0.06), 1.0, {"dust": 0.3})
	await under.call(&"breath")
	Work.show(self, "Looks", await Work.mesh(under, func(k: Kit) -> void: _draw(k, walnut, brass, black, red)))
	var low := _pin.y - 0.5
	Work.show(get_parent(), String(name) + "Post", await Work.mesh(under, func(k: Kit) -> void: _post(k, brass, black, low))).position = Vector3(_pin.x, 0.42, _pin.z)
	await under.call(&"breath")
	var b := StaticBody3D.new()
	b.collision_layer = World.L_FURNITURE
	b.collision_mask = 0
	var c := CollisionShape3D.new()
	var s := CylinderShape3D.new()
	s.radius = 0.24
	s.height = _pin.y - THICK - 0.10 - 0.42
	c.shape = s
	b.add_child(c)
	b.position = Vector3(_pin.x, 0.42 + s.height * 0.5, _pin.z)
	Kit.mark(b, &"metal")
	get_parent().add_child(b)


func _draw(k: Kit, walnut: Material, brass: Material, black: Material, red: Material) -> void:
	# Follow the collision box right up to the headshell. The retaining band
	# clamps the brass socket around the end of the wood.
	var long := _front + _tail - HEAD * 0.5
	var mid := (_tail - _front + HEAD * 0.5) * 0.5
	k.box(Vector3(WIDE, THICK, long), Vector3(0, -THICK * 0.5, mid), walnut, 0.035)
	k.box(Vector3(WIDE * 0.62, 0.07, long * 0.96), Vector3(0, -THICK - 0.025, mid), walnut, 0.03)          # a keel, so that it looks as if it could carry somebody
	k.box(Vector3(WIDE + 0.008, THICK + 0.008, 0.16), Vector3(0, -THICK * 0.5, -_front + 0.345), brass, 0.012)
	for x: float in [-0.12, 0.12]:
		k.box(Vector3(0.009, 0.004, long - 0.24), Vector3(x, 0.0, mid + 0.025), brass, 0.001)
	for z: float in [-_front + HEAD * 0.62 + 0.05, -_front * 0.5, -0.36, 0.36, _tail - 0.10]:
		k.box(Vector3(WIDE + 0.014, THICK + 0.014, 0.055), Vector3(0, -THICK * 0.5, z), brass, 0.012)
		for x: float in [-1.0, 1.0]: k.sphere(Vector3(0.016, 0.007, 0.016), Vector3(x * WIDE * 0.33, 0.008, z), brass, 12)
	# head: a brass tray, a red cartridge below it, the needle, and the small hook for a finger
	k.box(Vector3(0.38, 0.05, HEAD), Vector3(0, -0.025, -_front), brass, 0.02)
	for x: float in [-1.0, 1.0]: k.box(Vector3(0.022, 0.09, HEAD - 0.06), Vector3(x * 0.178, -0.075, -_front), brass, 0.008)
	k.box(Vector3(0.24, 0.13, 0.40), Vector3(0, -0.115, -_front - 0.02), red, 0.022)
	# The tip lines up with needle() and reaches the disc 34 cm below the arm.
	k.box(Vector3(0.17, 0.05, 0.12), Vector3(0, -0.20, -_front + 0.11), black, 0.015)
	k.rod(Vector3(0, -0.20, -_front + 0.13), Vector3(0, -0.282, -_front), 0.012, brass)
	k.lathe([[0.0, -0.348], [0.004, -0.344], [0.017, -0.29], [0.017, -0.27], [0.0, -0.27]], Vector3(0, 0, -_front), brass, 0.001, 12)
	k.tube([Vector3(0.18, -0.03, -_front - 0.16), Vector3(0.30, -0.02, -_front - 0.17), Vector3(0.40, 0.03, -_front - 0.18), Vector3(0.44, 0.10, -_front - 0.18)], [0.017, 0.013], Kit.HERE, brass)
	for z: float in [-0.18, -0.12, -0.06, 0.0, 0.06, 0.12, 0.18]:
		k.box(Vector3(0.08, 0.003, 0.025), Vector3(0, 0.0, -_front + z), black, 0.001)
	for x: float in [-1.0, 1.0]:
		for z: float in [-0.13, 0.13]:
			var bolt := Vector3(x * 0.103, 0.0, -_front + z)
			k.lathe([[0.026, 0.0], [0.026, 0.004], [0.0, 0.004]], bolt, black, 0.001, 16)
			k.lathe([[0.022, 0.004], [0.022, 0.010], [0.018, 0.013], [0.0, 0.013]], bolt, brass, 0.002, 16)
			k.box(Vector3(0.033, 0.002, 0.005), Transform3D(Basis(Vector3.UP, x + z * 9.0), bolt + Vector3.UP * 0.013), black, 0.0007)
	# the weight hangs below the tail, so the way over it is free
	k.lathe([[0.0, -0.20], [0.17, -0.20], [0.185, -0.185], [0.185, -0.07], [0.175, -0.06], [0.175, -0.04], [0.185, -0.03], [0.185, 0.185], [0.17, 0.20], [0.0, 0.20]], Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, -THICK - 0.21, minf(_tail * 0.45, 1.1))), brass, 0.004, 40)
	k.box(Vector3(0.05, 0.10, 0.20), Vector3(0, -THICK - 0.04, minf(_tail * 0.45, 1.1)), brass, 0.01)
	k.box(Vector3(WIDE - 0.02, THICK * 0.7, 0.05), Vector3(0, -THICK * 0.5, _tail), black, 0.02)
	# the pin goes through a ring
	k.lathe([[0.21, -THICK - 0.09], [0.24, -THICK - 0.08], [0.24, -THICK - 0.03], [0.21, -THICK - 0.02]], Kit.HERE, brass, 0.004, 40)


static func _post(k: Kit, brass: Material, black: Material, high: float) -> void:
	k.lathe([[0.0, 0.0], [0.52, 0.0], [0.52, 0.06], [0.47, 0.11], [0.30, 0.15], [0.20, 0.24], [0.155, 0.42], [0.145, high - 0.30], [0.17, high - 0.24], [0.17, high - 0.20], [0.12, high - 0.16], [0.12, high - 0.06]], Kit.HERE, brass, 0.012, 48)
	k.lathe([[0.158, high * 0.55], [0.175, high * 0.55 + 0.01], [0.175, high * 0.55 + 0.09], [0.158, high * 0.55 + 0.10]], Kit.HERE, black, 0.004, 40)
	for i in 6:
		var a := TAU * i / 6.0
		k.sphere(Vector3(0.035, 0.018, 0.035), Vector3(cos(a) * 0.40, 0.128, sin(a) * 0.40), brass, 14)
