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
const TWINE := [Color(0.61, 0.435, 0.27), Color(0.79, 0.62, 0.408), Color(0.70, 0.525, 0.34)]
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
var _cord: MultiMesh
var _wood: Array[MultiMesh] = []
var _slot := PackedInt32Array()
var _awake := false
var _on := -1
var _hush := 0.0


func _init() -> void:
	position = MIDDLE
	set_process(false)
	add_to_group(&"under_blow")


func build(m: Dictionary, under: Node3D) -> void:
	for a: PackedFloat32Array in [_y, _v, _roll, _roll_v]: a.resize(PEGS)
	var timber := [Color(0.66, 0.55, 0.45), Color(0.54, 0.46, 0.39), Color(0.44, 0.34, 0.27)]
	# Each peg keeps its own moving body. Draw the three finishes in batches,
	# with stable slots so interpolation always follows the same peg.
	var counts := PackedInt32Array([0, 0, 0])
	for i in PEGS:
		var kind := _finish(i)
		_slot.append(counts[kind])
		counts[kind] += 1
	for n in timber.size():
		var peg := await Work.mesh(under, func(k: Kit) -> void: Shapes.peg(k, m, PEG, timber[n], n == 2))
		_wood.append(_batch("Timber%d" % n, peg, counts[n]))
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
		add_child(b)
		_pegs.append(b)
	var piece: ArrayMesh = await Work.mesh(under, func(k: Kit) -> void:
		for s in 3:
			k.tint = TWINE[s]
			var line := []
			for i in 13: line.append(Vector3(cos(TAU * (i / 12.0 + s / 3.0)) * 0.021, sin(TAU * (i / 12.0 + s / 3.0)) * 0.021, -i / 12.0))
			k.tube(line, 0.027, Kit.HERE, m.cotton, false, 1, 7))
	_cord = _batch("Cords", piece, (PEGS + 1) * 2)
	Work.show(self, "Nails", await Work.mesh(under, func(k: Kit) -> void: _nails(k, m)))
	(World.cat as Cat).landed.connect(_landed)
	_lay()


static func _finish(i: int) -> int:
	return 2 if i in LOOSE else i % 2


func _batch(title: String, mesh: ArrayMesh, count: int) -> MultiMesh:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = count
	var node := MultiMeshInstance3D.new()
	node.name = title
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	node.multimesh = batch
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(node)
	return batch


## Four old nails hold it, bent by the pull, with the cord wound around them.
func _nails(k: Kit, m: Dictionary) -> void:
	for e in 2:
		for s: float in [-1.0, 1.0]:
			var foot := _knot(e, s) - Vector3(0, 0.14, 0)
			var away := -0.10 if e == 0 else 0.10
			k.tint = Color(0.50, 0.42, 0.36)
			k.tube([foot - Vector3(0, 0.25, 0), foot + Vector3(away * 0.3, 0.15, 0), foot + Vector3(away, 0.46, 0)], 0.040, Kit.HERE, m.gilt, true, 1, 12)
			k.lathe([[0, 0], [0.085, 0.0], [0.095, 0.012], [0.09, 0.030], [0, 0.036]], Transform3D(Basis(Vector3.BACK, -away * 2.0), foot + Vector3(away, 0.45, 0)), m.gilt, 0.005, 20)
			# The head has a peened rim. A dark ring seats the shank in the cover.
			var head := Transform3D(Basis(Vector3.BACK, -away * 2.0), foot + Vector3(away, 0.45, 0))
			k.tint = Color(0.75, 0.64, 0.54)
			k.lathe([[0.09, 0.023], [0.093, 0.028], [0.086, 0.032], [0.079, 0.030]], head, m.gilt, 0.0, 24)
			if e == 1:          # a washer on the book, no flat plate on the velvet
				k.tint = Color(0.24, 0.13, 0.08)
				k.lathe([[0.060, -0.01], [0.063, 0.0], [0.042, 0.005], [0.032, 0.0]],
					foot + Vector3(away * 0.06, 0.027, 0), m.gilt, 0.0, 16)
			_hitch(k, m, foot, away, s)
	k.tint = Color.WHITE


## The last turn crosses both lower ones, then lies on the leather. Each
## ply is modelled so a side view can see the twist even in deep shade.
func _hitch(k: Kit, m: Dictionary, foot: Vector3, away: float, side: float) -> void:
	var sign_x := signf(away)
	# The cord lies across the cover before turning down to the first peg.
	var lip := _lip(0 if away < 0 else 1, side)
	_whip(k, m, lip, sign_x)
	var path := [lip, lip + Vector3(away * 0.27, 0.012, 0),
		foot + Vector3(-away * 2.12, 0.105, 0), foot + Vector3(-away * 1.40, 0.111, 0),
		foot + Vector3(-sign_x * 0.075, 0.117, 0)]
	for i in 41:
		var a := TAU * i / 18.0 - PI * 0.5
		var y := 0.132 + i * 0.0046
		path.append(foot + Vector3(away * y * 2.1 + sign_x * 0.082 * sin(a), y, side * 0.082 * cos(a)))
	path.append_array([foot + Vector3(away * 1.46, 0.31, -side * 0.045),
		foot + Vector3(away * 1.35, 0.28, -side * 0.104), foot + Vector3(away * 0.96, 0.225, -side * 0.134),
		foot + Vector3(away * 0.91, 0.146, -side * 0.127), foot + Vector3(away * 1.11, 0.088, -side * 0.094),
		foot + Vector3(away * 1.66, 0.067, -side * 0.064), foot + Vector3(away * 2.24, 0.062, -side * 0.043)])
	# Divide the long spans before winding, especially on the loose end.
	var fine := []
	for i in path.size() - 1:
		var a: Vector3 = path[i]
		var b: Vector3 = path[i + 1]
		var c: Vector3 = path[maxi(0, i - 1)]
		var d: Vector3 = path[mini(path.size() - 1, i + 2)]
		var steps := maxi(2, ceili(a.distance_to(b) / 0.020))
		for j in steps: fine.append(a.cubic_interpolate(b, c, d, j / float(steps)))
	fine.append(path[-1])
	path = fine
	var across := Vector3.UP
	var dist := 0.0
	var cords := [[], [], []]
	for i in path.size():
		var along: Vector3 = (path[mini(path.size() - 1, i + 1)] - path[maxi(0, i - 1)]).normalized()
		if i > 0: dist += path[i].distance_to(path[i - 1])
		var normal := along.cross(across).normalized()
		across = normal.cross(along)
		for j in 3:
			var a := TAU * (dist / 0.193 + j / 3.0)
			cords[j].append(path[i] + (across * cos(a) + normal * sin(a)) * 0.019)
	for j in 3:
		k.tint = TWINE[j]
		k.tube(cords[j], 0.022, Kit.HERE, m.cotton, false, 1, 9)
		# Fine loose fibres catch the light along the outside of each ply.
		for f in 2:
			var strand := []
			for i in range(2 + f, path.size() - 2):
				var out: Vector3 = (cords[j][i] - path[i]).normalized()
				var run: Vector3 = (path[i + 1] - path[i - 1]).normalized()
				var a := 0.68 * sin(i * 0.13 + j) + (f - 0.5) * 1.21
				var lift := 0.021 + 0.003 * sin(i * 0.21 + 2.7 * j)
				strand.append(cords[j][i] + lift * (cos(a) * out + sin(a) * run.cross(out)))
			k.tint = TWINE[j].lightened(0.18) if f == 0 else TWINE[j].darkened(0.25)
			k.tube(strand, 0.0017, Kit.HERE, m.cotton, false, 0, 4)
		k.tint = TWINE[j]
		var tip: Vector3 = cords[j][-1]
		for f in 3:
			var s := (j * 3 + f - 4) * 0.013
			var tail := tip + Vector3(away * (0.44 + 0.16 * j + f * 0.095), 0, s)
			tail.y = foot.y + 0.032 + 0.016 * absf(sin(7.0 * j + f))
			k.tube([tip, tip.lerp(tail, 0.5) + Vector3(0, f * 0.009, -s * 0.20), tail],
				[0.012, 0.007, 0.002], Kit.HERE, m.cotton, false, 1, 5)
	# Two turns of faded red whipping keep the end from unravelling.
	k.tint = Color(0.51, 0.115, 0.068)
	var whipping := []
	var last: Vector3 = path[-1]
	var axis: Vector3 = (last - path[-4]).normalized()
	var around := axis.cross(Vector3.UP).normalized()
	for i in 31:
		var a := TAU * i / 12.0
		whipping.append(last - axis * (0.012 + i * 0.0011) + 0.041 * (cos(a) * around + sin(a) * around.cross(axis)))
	k.tube(whipping, 0.008, Kit.HERE, m.cotton, false, 1, 6)


## The moving rope meets the fixed turns at the lip. Cotton whipping
## rounds the bend, covering the changing angle of the free end.
func _whip(k: Kit, m: Dictionary, lip: Vector3, side: float) -> void:
	var line := []
	var thread := []
	var width := []
	var start := 0.91 if side < 0 else 1.06
	for i in 65:
		var u := i / 64.0
		var angle := lerpf(start, 0.18, u)
		var radial := Vector3(-side * sin(angle), cos(angle), 0)
		var centre := lip + (radial - Vector3(-side * sin(start * 0.5), cos(start * 0.5), 0)) * 0.114
		var r := 0.048 + 0.002 * sin(u * PI)
		if i % 8 == 0:
			line.append(centre)
			width.append(r)
		var a := TAU * 6.0 * u
		var wind := r + 0.002 - 0.011 * pow(absf(2 * u - 1.0), 15)
		thread.append(centre + (radial * cos(a) + Vector3.BACK * sin(a)) * wind)
	k.tint = Color(0.39, 0.085, 0.056)
	k.tube(line, width, Kit.HERE, m.cotton, false, 1, 12)
	k.tint = Color(0.62, 0.17, 0.095)
	k.tube(thread, 0.008, Kit.HERE, m.cotton, false, 0, 6)


## Fixed bends at the two lips. The free lengths swing with the pegs.
func _lip(e: int, s: float) -> Vector3:
	var p := Vector3(25.54, 2.449, 0) if e == 0 else Vector3(30.758, 3.251, 0)
	return p + Vector3(0, 0, s * CORD) - MIDDLE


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
	set_process(_awake)
	if not _awake: _draw_bridge(false)


func _process(_delta: float) -> void:
	_draw_bridge(true)


## Derive both ends from the rendered peg poses. Independently blending
## the direction and length of a cord can pull it out of a turning jaw.
func _draw_bridge(moving: bool) -> void:
	var before: Array[Vector3] = [_lip(0, -1.0), _lip(0, 1.0)]
	var local := global_transform.affine_inverse()
	for i in PEGS:
		var t := local * _pegs[i].get_global_transform_interpolated() if moving else _pegs[i].transform
		var wood := t
		if i * 5 % 3 == 1: wood.basis = wood.basis * Basis(Vector3.UP, PI)
		_wood[_finish(i)].set_instance_transform(_slot[i], wood)
		for s in 2:
			var p := t * Vector3(0, -PEG.y * 0.5 + 0.004, (s * 2 - 1) * CORD)
			_cord.set_instance_transform(i * 2 + s, _between(before[s], p))
			before[s] = p
	for s in 2: _cord.set_instance_transform(PEGS * 2 + s, _between(before[s], _lip(1, s * 2.0 - 1.0)))


static func _between(a: Vector3, b: Vector3) -> Transform3D:
	var way := b - a
	var turn := Basis.looking_at(way)
	return Transform3D(Basis(turn.x, turn.y, turn.z * way.length()), a)


func _squeal(i: int, db: float) -> void:
	if _hush > 0.0: return
	_hush = 0.16
	Sfx.play(&"lamp_creak" if i in LOOSE else &"floor_creak", _pegs[i].global_position, db + (6.0 if i in LOOSE else 2.0), 1.5 + 0.05 * (i % 5) if i in LOOSE else 1.15 + 0.04 * (i % 7))
	if db > -4.0: World.noise(_pegs[i].global_position, 0.18, &"creak", self)
