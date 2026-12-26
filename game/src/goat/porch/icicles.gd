class_name Icicles
extends Node3D
## Ice that hangs. Under the front edge of the bench there is a row that somebody could have built as an instrument: every length has its own note, long is low, and all notes fit together. A paw plays one of them, a cat
## that runs along plays them all, and the fifth stroke breaks one. It grows again, slowly, and begins high. The big ones at the gutter come down with a thunder meow and stick in the snow all round the cat, never in it.
##   Porch.now.ice   row (Ice), all_down(), back()

const NOTES := [0, 2, 4, 7, 9, 12, 14, 16, 19]  ## half tones above the lowest one: five notes that never quarrel
const LONG := [0.300, 0.272, 0.246, 0.216, 0.198, 0.178, 0.162, 0.148, 0.132]
const STEP := 0.128
# Meltwater gathers in pairs along the board. Only the visible ice shifts
# along Z, well inside the 54 mm each side of its paw target.
const DRIFT := [-0.008, 0.024, -0.030, -0.015, 0.029, -0.027, 0.016, 0.030, -0.013]
const BREAKS := 5                ## strokes
const WAITS := 40.0              ## seconds until the first drop hangs there again
const GROWS := 110.0
const JINGLE := [2, 2, 2, 2, 2, 2, 2, 3, 0, 1, 2]
const FALLS := 9.8
const SIDE := 0.30               ## so near they come to a cat
const REACH := 0.24              ## a cat that rubs along the front edge of the bench. The legs of the bench keep its middle 13 cm away, the rest is fur, ears and whiskers

var row: Array[Ice] = []
var played := 0                  ## for the tests
var broken := 0
var stuck := 0                   ## big ones that stand in the snow round the cat
var _mat := ShaderMaterial.new()
var _bits: Array = []            ## [node, speed, turn, seconds]
var _down: Array = []            ## [multimesh, number, where it hung, speed, seconds until it lets go, where it is now, height of the snow]
var _hung := {}                  ## [multimesh, number] -> where it hung
var _tune: Array[int] = []
var _heard: Array = []           ## [note, time]
var _t := 0.0
var _near := -1


class Ice extends StaticBody3D:
	var of: Icicles
	var nr := 0
	var grown := 1.0             ## 0 nothing .. 1 whole
	var hits := 0
	var looks := MeshInstance3D.new()
	var _wait := 0.0
	var _shake := 9.0
	func long() -> float: return LONG[nr] * grown
	func shove(at: Vector3, impulse: Vector3) -> void: of.strike(self, impulse.length() * 2.0, at)

	## Only a broken icicle counts time. The wait can end partway through a tick.
	func _physics_process(dt: float) -> void:
		if World.state != &"playing": return
		var waiting := minf(_wait, dt)
		_wait -= waiting
		if waiting == dt: return
		grown = minf(grown + (dt - waiting) / GROWS, 1.0)
		if grown == 1.0: set_physics_process(false)
		if Porch.now._awake and (grown == 1.0 or Engine.get_physics_frames() % 20 == nr): of._size(self)


## Flatten the root against the slat. Ridges from successive freezes
## run out at different heights, a few tips still carry a bead of water.
func _drop(i: int) -> ArrayMesh:
	var k := Kit.new()
	var phase := i * 2.4
	var width := 0.79 + 0.13 * cos(phase)
	var p := [[0.0, 0.0], [width * 0.64, 0.0], [width, -0.018]]
	for j in range(1, 17):
		var v := j / 17.0
		var ridge := 0.07 * sin(v * 24.0 + phase) + 0.04 * sin(v * 43.0 - phase)
		p.append([width * pow(1.0 - v, 0.80 + 0.14 * sin(phase)) * (1.0 + ridge), -v])
	if i in [0, 3, 7]:
		p.append_array([[0.08, -0.968], [0.12, -0.985], [0.09, -0.996]])
	else:
		p.append([0.045, -0.990])
	p.append([0.0, -1.0])
	p.reverse()
	var axis := Vector3(-0.18, 1.0, 0.42 * sin(phase + 0.7))
	var shape := Basis(Vector3.RIGHT * 0.72, axis, Vector3.BACK)
	k.lathe(p, Transform3D(shape, Vector3.ZERO), _mat, 0.0, 10)
	return k.mesh()


func _ready() -> void:
	name = "Icicles"
	_mat.shader = load("res://shaders/goat/snow_ice.gdshader")
	for i in LONG.size():
		var ice := Ice.new()
		ice.of = self
		ice.nr = i
		ice.collision_layer = World.L_INTERACT          # for a paw, nobody stumbles over it
		ice.collision_mask = 0
		ice.set_meta("surf", &"glass")
		var c := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(0.05, 0.42, STEP - 0.02)
		c.shape = b
		c.position.y = -0.21
		ice.add_child(c)
		ice.looks.mesh = _drop(i)
		ice.looks.position = Vector3(-0.009, 0.0, DRIFT[i])  # front slat ends at 0.443 m
		ice.looks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ice.add_child(ice.looks)
		add_child(ice)
		ice.set_physics_process(false)
		ice.position = Vector3(Porch.X0 + 0.14 + 0.452, Porch.DECK + 0.420, 7.02 + (i - (LONG.size() - 1) * 0.5) * STEP)
		row.append(ice)
		_size(ice)


func _size(i: Ice) -> void:
	i.looks.visible = i.grown > 0.02
	var wide := 0.0115 + 0.040 * i.long()
	i.looks.scale = Vector3(wide, maxf(i.long(), 0.002), wide)


## Show all growth since the cat left, including icicles that finished while away.
func refresh() -> void:
	for i in row: _size(i)


# =====================================================================  the instrument

## hard: 0.1 a whisker, 0.7 a paw, 3 a flying cat.
func strike(i: Ice, hard: float, at := Vector3.INF) -> void:
	if i.grown < 0.12: return
	var p := i.global_position + Vector3.DOWN * i.long() * 0.6
	i._shake = 0.0
	played += 1
	var pitch := pow(2.0, NOTES[i.nr] / 12.0) * lerpf(1.6, 1.0, i.grown)
	Toys.sound(&"ice_note", &"ice_ring", p, clampf(linear_to_db(hard) + 3.0, -14.0, 5.0), pitch)
	World.noise(p, 0.14, &"bells", i)
	if hard > 0.4: i.hits += 1
	_listen(i.nr, p)
	if i.hits >= BREAKS or hard > 2.4: snap(i, Vector3(randf_range(-0.2, 0.2), 0.0, randf_range(-0.2, 0.2)) if at == Vector3.INF else (p - at).limit_length(0.2) * 3.0)


## Whoever plays gets something for it.
func _listen(nr: int, at: Vector3) -> void:
	_heard.append([nr, _t])
	while _heard.size() > 0 and _t - float(_heard[0][1]) > 5.0: _heard.pop_front()
	var kinds := {}
	for h: Array in _heard: kinds[h[0]] = true
	if kinds.size() >= 6:
		_heard.clear()
		Toys.trick(&"ice_play", "Glockenspiel", 35, at)
	_tune.append(nr)
	if _tune.size() > JINGLE.size(): _tune.pop_front()
	if _tune == Array(JINGLE, TYPE_INT, &"", null):
		_tune.clear()
		Toys.trick(&"jingle", "Jingle bells", 150, at)
		Bus.thought.emit("Everybody knows this one.", 3.0)


func snap(i: Ice, way: Vector3) -> void:
	if i.grown < 0.12: return
	broken += 1
	var p := i.global_position
	var long := i.long()
	var wide := i.looks.scale.x
	for k in 3:
		var n := MeshInstance3D.new()
		n.mesh = i.looks.mesh
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.top_level = true
		add_child(n)
		var part := 1.0 - k * 0.30
		n.global_transform = Transform3D(Basis.from_scale(Vector3(wide * part, long * 0.36, wide * part)), p + Vector3.DOWN * long * (0.05 + 0.32 * k))
		_bits.append([n, way + Vector3(randf_range(-0.5, 0.5), randf_range(0.2, 1.0), randf_range(-0.5, 0.5)), Vector3(randf_range(-9, 9), 0.0, randf_range(-9, 9)), 0.0])
	Grains.burst(&"glass_dust", p + Vector3.DOWN * long * 0.5, 16, 0.5)
	Sfx.play(&"ice_break", p, 1.0, lerpf(1.25, 0.9, long / 0.3))
	World.noise(p, 0.3, &"glass", self)
	Bus.cat_did.emit(&"ice_break", i)
	i.grown = 0.0
	i.hits = 0
	i._wait = WAITS * randf_range(0.8, 1.3)
	i.set_physics_process(true)
	_size(i)


func tick(cat: Cat, dt: float) -> void:
	_t += dt
	var p := cat.global_position + cat.ahead() * 0.06
	var fast := Vector2(cat.velocity.x, cat.velocity.z).length()
	var now := -1
	var beside := p.x - row[0].position.x
	if beside > -0.17 and beside < REACH and p.y < 0.45 and fast > 0.25:
		var nr := roundi((p.z - row[0].position.z) / STEP)
		if nr >= 0 and nr < row.size() and absf(p.z - row[nr].position.z) < STEP * 0.4: now = nr
	if now != _near:
		_near = now
		if now >= 0: strike(row[now], 3.0 if fast > 3.6 and cat.mode != Cat.Mode.GROUND else clampf(fast * 0.14, 0.05, 0.38))
	for i in row:
		if i._shake < 1.0:
			i._shake += dt
			i.looks.rotation = Vector3(0.0, 0.0, 0.10 * sin(i._shake * 75.0) * exp(-i._shake * 6.0))
	_fall(dt)


## Bits and big ones on their way. No physics: they fall, and the snow takes them.
func _fall(dt: float) -> void:
	for k in range(_bits.size() - 1, -1, -1):
		var b: Array = _bits[k]
		var n := b[0] as MeshInstance3D
		b[3] += dt
		var ground := Porch.now.field.top_at(n.global_position) - 0.004
		if n.global_position.y > ground:
			b[1].y -= FALLS * dt
			n.global_position += (b[1] as Vector3) * dt
			n.rotate(Vector3.RIGHT, b[2].x * dt)
			n.rotate(Vector3.BACK, b[2].z * dt)
		if b[3] > 24.0:
			n.queue_free()
			_bits.remove_at(k)
	for k in range(_down.size() - 1, -1, -1):
		var d: Array = _down[k]
		d[4] -= dt
		if d[4] > 0.0: continue
		d[3] += FALLS * dt
		var x: Transform3D = d[5]
		x.origin.y -= float(d[3]) * dt
		var long := x.basis.y.length()
		var ends: bool = x.origin.y - long < float(d[6]) - minf(long * 0.45, 0.14)
		d[5] = x
		if ends: _lands(d)
		(d[0] as MultiMesh).set_instance_transform(d[1], d[5])
		if ends: _down.remove_at(k)


## The long ones stay there like arrows, the short ones burst.
func _lands(d: Array) -> void:
	var x: Transform3D = d[5]
	var long := x.basis.y.length()
	var p := Vector3(x.origin.x, d[6], x.origin.z)
	if long > 0.13:
		x.origin.y = float(d[6]) + long * 0.62
		x.basis = Basis.from_euler(Vector3(randf_range(-0.16, 0.16), 0.0, randf_range(-0.16, 0.16))) * x.basis
		SnowCat.puff(p, 5, 0.5)
		if randf() < 0.6: Sfx.play(&"ice_ring", p, 1.0, lerpf(1.3, 0.75, minf(long / 0.4, 1.0)))
		if World.cat and Vector2(World.cat.global_position.x - p.x, World.cat.global_position.z - p.z).length() < 0.75: stuck += 1
	else:
		x.basis = Basis.from_scale(Vector3.ONE * 0.0001)
		Grains.burst(&"glass_dust", p, 10, 0.5)
		if randf() < 0.4: Sfx.play(&"ice_break", p, -3.0, 1.2)
	d[5] = x


# =====================================================================  the big ones at the gutter

## They let go one after the other. A cat below is framed, as in the circus.
func all_down() -> void:
	stuck = 0
	var cat := World.cat as Cat
	var c := cat.global_position if cat else Vector3.INF
	for i in 3:
		var n := World.house.garden.find_child("Icicles%d" % i, true, false) as MultiMeshInstance3D
		if n == null: continue
		for k in n.multimesh.instance_count:
			var key := [n.multimesh, k]
			var x := n.multimesh.get_instance_transform(k)
			if _hung.has(key) or x.origin.z < 5.0 or x.origin.x < RoofFall.X0 or x.origin.x > RoofFall.X1: continue
			_hung[key] = x
			var y := x
			if absf(c.z - x.origin.z) < 0.6 and absf(c.x - x.origin.x) < SIDE and c.y < 1.0:            # not on the cat: beside it
				var a := randf() * TAU
				y.origin.x = c.x + cos(a) * SIDE * randf_range(1.0, 1.3)
				y.origin.z = c.z + sin(a) * SIDE * randf_range(1.0, 1.3)
			else: y.origin.z += randf_range(0.0, 0.16)
			var g := Porch.now.field.top_at(y.origin) if Porch.now.field.has(y.origin) else Garden.height(y.origin.x, y.origin.z)
			_down.append([n.multimesh, k, x, 0.0, 0.05 + absf(x.origin.x - c.x) * 0.10 + randf() * 0.12, y, g])
	for i in row: if i.grown > 0.12: get_tree().create_timer(0.05 * i.nr, false, true).timeout.connect(func() -> void: if is_instance_valid(i): strike(i, 0.35))
	get_tree().create_timer(1.3, false, true).timeout.connect(func() -> void:
		if stuck >= 4: Toys.trick(&"knife_thrower", "Knife thrower", 40, World.cat.global_position))


## A frosty night.
func back() -> void:
	for key: Array in _hung: (key[0] as MultiMesh).set_instance_transform(key[1], _hung[key])
	_hung.clear()
	_down.clear()
	for b: Array in _bits: if is_instance_valid(b[0]): (b[0] as Node).queue_free()
	_bits.clear()
	_tune.clear()
	for i in row:
		i.set_physics_process(false)
		i.grown = 1.0
		i.hits = 0
		i._wait = 0.0
		i.looks.rotation = Vector3.ZERO
		_size(i)
