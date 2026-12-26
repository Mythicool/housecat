extends Node3D
## The bridge from the cushion to the plinth: sixteen clothes-pegs on two cords. Each peg gives way under the paws and takes its neighbours along, and the whole thing swings sideways.
## Three of the pegs have lost their bite. They hang lower, turn away and squeal, and whoever comes down hard on one of them, or sneezes at the bridge, sets it swinging.
## Asleep it costs one comparison. The place of a peg is worked out here, its body and its looks are the same node, so the paws stand on what one sees.

const Shapes := preload("res://src/under/spire/shapes.gd")
const Work := preload("res://src/under/shell_work.gd")

const FROM := Vector3(25.52, 2.40, 0.0)
const TO := Vector3(30.80, 3.20, 0.0)
const MIDDLE := Vector3(28.16, 2.80, 0.0)          ## the origin of this node. A number, because the nails are drawn on another core
const SAG := 0.42
const PEGS := 16
const PEG := Vector3(0.262, 0.20, 1.56)
const LOOSE: Array[int] = [4, 8, 12]
const CORD := 0.535              ## the cords lie this far beside the middle
const STIFF := 70.0              ## of one peg
const PULL := 260.0              ## between two pegs
const CALM := 3.2
const SWAY := 2.6                ## radians in a second: the swing of the whole bridge
const WIDEST := 0.62             ## metres, to each side

var swing := 0.0                 ## metres that the middle is beside its place now

var _swing_v := 0.0
var _pegs: Array[AnimatableBody3D] = []
var _y := PackedFloat32Array()
var _v := PackedFloat32Array()
var _roll := PackedFloat32Array()
var _roll_v := PackedFloat32Array()
var _cord: Array[MeshInstance3D] = []
var _awake := false
var _on := -1
var _hush := 0.0


func _init() -> void:
	position = MIDDLE
	add_to_group(&"under_blow")


func build(m: Dictionary, under: Node3D) -> void:
	for a: PackedFloat32Array in [_y, _v, _roll, _roll_v]: a.resize(PEGS)
	var looks: Array[ArrayMesh] = []
	for c: Color in [Color(0.66, 0.55, 0.45), Color(0.54, 0.46, 0.39), Color(0.44, 0.34, 0.27)]:
		looks.append(await Work.mesh(under, func(k: Kit) -> void: Shapes.peg(k, m, PEG, c)))
	var form := BoxShape3D.new()
	form.size = Vector3(PEG.x + 0.05, PEG.y, PEG.z)
	for i in PEGS:
		var b := AnimatableBody3D.new()
		b.name = "Peg%d" % i
		b.sync_to_physics = false
		b.collision_layer = World.L_FURNITURE
		b.collision_mask = 0
		b.set_meta(&"surf", &"wood")
		b.set_meta(&"dust", 0.3)
		b.set_meta(&"peg", i)
		var c := CollisionShape3D.new()
		c.shape = form
		c.position.y = -PEG.y * 0.5
		b.add_child(c)
		var see := Work.show(b, "Looks", looks[2 if i in LOOSE else i * 7 % 2])
		if i * 5 % 3 == 1: see.rotation.y = PI          # nobody has put them all the same way round
		add_child(b)
		_pegs.append(b)
	var piece: ArrayMesh = await Work.mesh(under, func(k: Kit) -> void:
		k.tint = Color(0.86, 0.74, 0.52)
		for s in 3:          # three strands
			var line := []
			for i in 13: line.append(Vector3(cos(TAU * (i / 12.0 + s / 3.0)) * 0.021, sin(TAU * (i / 12.0 + s / 3.0)) * 0.021, -i / 12.0))
			k.tube(line, 0.027, Kit.HERE, m.sisal, false, 1, 7))
	for i in (PEGS + 1) * 2: _cord.append(Work.show(self, "Cord", piece))
	Work.show(self, "Nails", await Work.mesh(under, func(k: Kit) -> void: _nails(k, m)))
	(World.cat as Cat).landed.connect(_landed)
	_lay()


## Four old nails hold it, bent by the pull, with the cord wound around them.
func _nails(k: Kit, m: Dictionary) -> void:
	for e in 2:
		for s: float in [-1.0, 1.0]:
			var foot := _knot(e, s) - Vector3(0, 0.14, 0)
			var away := -0.10 if e == 0 else 0.10
			k.tint = Color(0.50, 0.42, 0.36)
			k.tube([foot - Vector3(0, 0.25, 0), foot + Vector3(away * 0.3, 0.15, 0), foot + Vector3(away, 0.46, 0)], 0.040, Kit.HERE, m.gilt, true, 1, 12)
			k.lathe([[0, 0], [0.085, 0.0], [0.095, 0.012], [0.09, 0.030], [0, 0.036]], Transform3D(Basis(Vector3.BACK, -away * 2.0), foot + Vector3(away, 0.45, 0)), m.gilt, 0.005, 20)
			k.tint = Color(0.86, 0.74, 0.52)
			var coil := []
			for i in 29: coil.append(foot + Vector3(cos(i * TAU / 8.0) * 0.062 + away * 0.25, 0.10 + 0.032 * i / 8.0, sin(i * TAU / 8.0) * 0.062))
			k.tube(coil, 0.019, Kit.HERE, m.sisal, false, 1, 7)
			k.tube([coil[-1], coil[-1] + Vector3(away * 1.4, -0.05, s * 0.05), coil[-1] + Vector3(away * 2.2, -0.17, s * 0.10)], [0.019, 0.016, 0.022], Kit.HERE, m.sisal, true, 1, 7)
	k.tint = Color.WHITE


## Where a cord is tied. e: 0 in the west, 1 in the east.
func _knot(e: int, s: float) -> Vector3:
	return (Vector3(25.24, 2.50, 0) if e == 0 else Vector3(31.06, 3.32, 0)) + Vector3(0, 0, s * CORD) - MIDDLE


# --- what moves it ---

func blown(from: Vector3, way: Vector3, power: float) -> void:
	rock(way.z * power * 4.2 if absf(way.z) > 0.25 else signf(way.z + 0.01) * power * 1.6)
	for i in PEGS:
		var near := 1.0 - clampf(_pegs[i].global_position.distance_to(from) / 6.0, 0.0, 1.0)
		_v[i] += power * near * 1.4 * (1.0 if i % 2 == 0 else -0.6)
		_roll_v[i] += power * near * 5.0 * (1.0 if i % 3 == 0 else -1.0)


## The whole bridge swings. v: metres per second in its middle, + = to the south.
func rock(v: float) -> void:
	_swing_v += v
	_awake = true


func _landed(speed: float, _height: float) -> void:
	var cat := World.cat as Cat
	var i := _under(cat)
	if i < 0: return
	_awake = true
	var hard := clampf(speed - 1.0, 0.0, 6.0)
	_v[i] -= hard * 0.42
	_roll_v[i] += (cat.global_position.z - position.z) * hard * 2.0
	if hard < 1.0: return
	_squeal(i, hard * 2.0 - 8.0)
	if i in LOOSE and hard > 1.6: rock((1.0 if cat.global_position.z <= _pegs[i].global_position.z else -1.0) * hard * 0.24)


func _under(cat: Cat) -> int:
	return int(cat.floor_body.get_meta(&"peg")) if cat.floor_body and cat.floor_body.get_parent() == self and cat.floor_body.has_meta(&"peg") else -1


func still() -> void:
	for a: PackedFloat32Array in [_y, _v, _roll, _roll_v]: a.fill(0.0)
	swing = 0.0
	_swing_v = 0.0
	_awake = false
	_on = -1
	if not _pegs.is_empty(): _lay()


func _physics_process(dt: float) -> void:
	var cat := World.cat as Cat
	var on := _under(cat) if cat.is_on_floor() else -1
	if on < 0 and not _awake:
		_on = -1
		return
	_awake = true
	_hush -= dt
	if on >= 0 and on != _on:
		_v[on] -= 0.10 + 0.05 * absf(cat.speed)
		_squeal(on, -13.0 + minf(absf(cat.speed) * 2.0, 8.0))
	_on = on
	var moves := absf(swing) + absf(_swing_v)
	var beside := cat.global_position.z - (position.z + swing) if on >= 0 else 0.0
	for i in PEGS:
		var soft := 0.45 if i in LOOSE else 1.0
		var left := _y[i - 1] if i > 0 else 0.0
		var right := _y[i + 1] if i < PEGS - 1 else 0.0
		var load := -7.5 * cat.heaviness() if i == on else 0.0
		_v[i] += (load - _y[i] * STIFF * soft + (left + right - 2.0 * _y[i]) * PULL - _v[i] * CALM) * dt
		var turned := clampf(beside, -0.7, 0.7) * (0.42 if i in LOOSE else 0.16) if i == on else 0.0
		_roll_v[i] += ((turned - _roll[i]) * 120.0 * soft - _roll_v[i] * 4.0) * dt
		moves += absf(_v[i]) + absf(_y[i]) + absf(_roll_v[i]) * 0.2
	for i in PEGS:
		_y[i] = clampf(_y[i] + _v[i] * dt, -0.45, 0.25)
		_roll[i] = clampf(_roll[i] + _roll_v[i] * dt, -0.42, 0.42)
	_swing_v += (-swing * SWAY * SWAY - _swing_v * 0.42 + (beside * 0.9 if on >= 0 else 0.0)) * dt
	swing = clampf(swing + _swing_v * dt, -WIDEST, WIDEST)
	if absf(swing) >= WIDEST: _swing_v *= 0.5
	if on < 0 and moves < 0.02:
		still()
		return
	_lay()


## Puts every peg and every piece of cord to its place.
func _lay() -> void:
	var before: Array[Vector3] = [_knot(0, -1.0), _knot(0, 1.0)]
	for i in PEGS:
		var u := (i + 0.5) / PEGS
		var bow := sin(u * PI)
		var at := FROM.lerp(TO, u) - position + Vector3(0, _y[i] - SAG * 4.0 * u * (1.0 - u) + swing * swing * 0.35 * bow, swing * bow)
		var steep := atan2((TO.y - FROM.y) - SAG * 4.0 * (1.0 - 2.0 * u), TO.x - FROM.x)
		if i > 0 and i < PEGS - 1: steep += atan2(_y[i + 1] - _y[i - 1], 0.66) * 0.7
		if i in LOOSE: at.y -= 0.035
		var tilt := _roll[i] - swing * bow * 0.75 + (0.10 if i in LOOSE else 0.0) * (1.0 if i % 8 == 4 else -1.0)
		var t := Transform3D(Basis(Vector3.BACK, steep) * Basis(Vector3.RIGHT, tilt), at)
		_pegs[i].transform = t
		for s in 2:
			var p := t * Vector3(0, -PEG.y * 0.5 + 0.004, (s * 2 - 1) * CORD)
			_cord[i * 2 + s].transform = _between(before[s], p)
			before[s] = p
	for s in 2: _cord[PEGS * 2 + s].transform = _between(before[s], _knot(1, s * 2.0 - 1.0))


static func _between(a: Vector3, b: Vector3) -> Transform3D:
	var way := b - a
	var turn := Basis.looking_at(way)
	return Transform3D(Basis(turn.x, turn.y, turn.z * way.length()), a)


func _squeal(i: int, db: float) -> void:
	if _hush > 0.0: return
	_hush = 0.16
	Sfx.play(&"lamp_creak" if i in LOOSE else &"floor_creak", _pegs[i].global_position, db + (6.0 if i in LOOSE else 2.0), 1.5 + 0.05 * (i % 5) if i in LOOSE else 1.15 + 0.04 * (i % 7))
	if db > -4.0: World.noise(_pegs[i].global_position, 0.18, &"creak", self)
