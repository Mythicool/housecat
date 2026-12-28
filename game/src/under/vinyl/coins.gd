extends Node3D
## The sea of coins around the records. Some thousand coins lie on a bed of older ones: real forms, one draw for each visible patch. A cat walks on it.
## Two hundred at its shore are loose. They are pictures too, until the cat comes near: then one of a few bodies takes the place of the coin, it slides and rings, and when it lies still it is a picture again.

const Giant := preload("res://src/under/giant.gd")
const Looks := preload("res://src/under/vinyl/looks.gd")
const Work := preload("res://src/under/shell_work.gd")

const FROM := Vector2(21.6, 8.0)
const SIZE := Vector2(24.6, 19.0)
const CELL := 0.5
const STEP := 0.285                    ## metres between two coins
const PATCHES := Vector2i(5, 4)        ## roughly five metres across, culled by the renderer
const R := 0.17
const THIN := 0.022
const LOOSE := 210
const STRIDE := 20                   ## transform, colour and custom data in a MultiMesh buffer
const POOL := 22
const NEAR := 0.62
const FAR := 1.4

var lying := 0
var places: Array[Transform3D] = []    ## of the loose ones
var _first: Array[Transform3D] = []
var _show: MultiMesh
var _bodies: Array[RigidBody3D] = []
var _who := PackedInt32Array()         ## which coin a body is now, -1 none
var _still := PackedFloat32Array()
var _rest := PackedFloat32Array()      ## seconds until the paw can kick it again
var _tick := 0
var _ring := 0.0
var _noise := FastNoiseLite.new()
var _big := Vector2.ZERO
var _second := Vector2.ZERO


func build(under: Node3D, big: Vector3, second: Vector3) -> void:
	name = "Coins"
	process_physics_priority = 14
	_big = Vector2(big.x, big.z)
	_second = Vector2(second.x, second.z)
	_noise.seed = 21
	_noise.frequency = 0.17
	_noise.fractal_octaves = 3
	var bed_mat := Looks._own("coin_sea_bed")
	var coin_mat := Looks._own("coin_sea")
	var made := {}
	await under.call(&"aside", func() -> void:
		made.bed = _bed(bed_mat, made)
		made.coin = _coin(coin_mat)
		_scatter(made))
	Work.show(self, "Bed", made.bed, false)
	var body := StaticBody3D.new()
	body.name = "BedBody"
	body.collision_layer = World.L_WORLD
	body.collision_mask = 0
	Kit.mark(body, &"metal")
	body.set_meta(&"dust", 0.15)
	add_child(body)
	var faces: PackedVector3Array = made.faces
	var share := ceili(faces.size() / 18.0) * 3          # in six pieces, because the engine sorts all triangles of a shape in one go
	for i in range(0, faces.size(), share):
		await under.call(&"breath")
		var c := CollisionShape3D.new()
		var s := ConcavePolygonShape3D.new()
		s.set_faces(faces.slice(i, i + share))
		c.shape = s
		body.add_child(c)
	await under.call(&"breath")
	for i in made.buffers.size():
		if made.buffers[i].is_empty(): continue
		_many("Coins%d" % i, made.coin, made.buffers[i])
		lying += (made.buffers[i] as PackedFloat32Array).size() / STRIDE
		if (i + 1) % PATCHES.x == 0: await under.call(&"breath")
	_show = _many("LooseCoins", made.coin, made.loose)
	lying += places.size()
	_first = places.duplicate()
	_who.resize(POOL)
	_who.fill(-1)
	_still.resize(POOL)
	_rest.resize(POOL)
	for i in POOL:
		_bodies.append(_body())
		if i % 5 == 0: await under.call(&"breath")


func _many(title: String, coin: Mesh, buffer: PackedFloat32Array) -> MultiMesh:
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = true
	m.use_custom_data = true
	m.mesh = coin
	m.instance_count = buffer.size() / STRIDE
	var moves := title.begins_with("Loose")
	if moves and m.instance_count > 0: m.set_instance_transform(0, Transform3D.IDENTITY)          # so the engine has a copy of its own. Later it would read the coins back from the card, at the first one that a paw kicks
	m.buffer = buffer
	var i := MultiMeshInstance3D.new()
	i.name = title
	# The rigid bodies already supply interpolated transforms in _process.
	# Interpolating those a second time trails the paw by a physics tick.
	# The coins that lie still need it even less: for the smoothing the engine reads each field back from the card, and the picture waits.
	i.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if moves: i.custom_aabb = AABB(Vector3(18, -0.5, -28), Vector3(36, 10, 56))
	i.multimesh = m
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	i.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(i)
	return m


# --- the ground ---

## 1 in the sea, 0 on the dry floor, with bays and tongues.
func _share(p: Vector2) -> float:
	var mid := FROM + SIZE * 0.5
	var q := (p - mid).abs() - SIZE * 0.5 + Vector2(3.2, 3.2)
	var far := Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0) - 3.2
	return smoothstep(0.0, 1.6, -far - 1.1 + 2.0 * _noise.get_noise_2dv(p))


## Height of the coins above the floor.
func deep(p: Vector2) -> float:
	var s := _share(p)
	var h := 0.10 + 0.20 * (0.5 + _noise.get_noise_2dv(p * 1.7 + Vector2(70, 0))) + 0.05 * _noise.get_noise_2dv(p * 6.0)
	h += 0.22 * smoothstep(2.2, 0.0, absf(p.distance_to(_second) - 2.4)) + 0.16 * smoothstep(1.4, 0.0, absf(p.distance_to(_big) - 5.3))
	h = lerpf(h, 0.07, smoothstep(4.7, 4.0, p.distance_to(_big)))          # low below the large one, and where the first cord runs
	h = lerpf(h, 0.07, smoothstep(1.5, 0.9, p.distance_to(Geometry2D.get_closest_point_to_segment(p, _big, _second))))
	return h * s


func _at(p: Vector2) -> Vector3: return Vector3(p.x, 0.46 + deep(p) * 1.0, p.y)


func _bed(mat: Material, made: Dictionary) -> ArrayMesh:
	var n := Vector2i(int(SIZE.x / CELL) + 1, int(SIZE.y / CELL) + 1)
	var v := PackedVector3Array()
	var nn := PackedVector3Array()
	var t := PackedFloat32Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var faces := PackedVector3Array()
	for j in n.y:
		for i in n.x:
			var p := FROM + Vector2(i, j) * CELL
			v.append(_at(p))
			nn.append(Vector3(deep(p - Vector2(0.2, 0)) - deep(p + Vector2(0.2, 0)), 0.4, deep(p - Vector2(0, 0.2)) - deep(p + Vector2(0, 0.2))).normalized())
			t.append_array([1.0, 0.0, 0.0, 1.0])
			uv.append(p)
			if i == 0 or j == 0: continue
			var a := j * n.x + i
			var q := [a - n.x - 1, a - n.x, a, a - n.x - 1, a, a - 1]
			idx.append_array(q)
			if maxf(v[a].y, maxf(v[a - 1].y, maxf(v[a - n.x].y, v[a - n.x - 1].y))) < 0.49: continue
			for k: int in q: faces.append(v[k] + Vector3.UP * 0.025)
	made.faces = faces
	return Looks._mesh(v, nn, t, uv, idx, mat)


## One coin around its middle: two faces, a bevel, an edge.
static func _coin(mat: Material) -> ArrayMesh:
	var h := THIN * 0.5
	return Looks.lathe([[0.0, h - 0.002], [R * 0.90, h - 0.002], [R * 0.93, h], [R * 0.975, h], [R, h - 0.004], [R, 0.004 - h], [R * 0.975, -h], [0.0, -h]], 18, mat)


# --- the coins ---

func _scatter(made: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	# Give each static batch its own tight bounds. Keep the seeded traversal
	# and all material rolls in the same order, including the loose shore.
	var patches: Array[PackedFloat32Array] = []
	for i in PATCHES.x * PATCHES.y: patches.append(PackedFloat32Array())
	var shore: Array[Vector2] = []
	var n := Vector2i(int(SIZE.x / STEP), int(SIZE.y / STEP))
	for j in n.y:
		for i in n.x:
			var p := FROM + (Vector2(i + 0.5 * (j % 2), j) + Vector2(rng.randf_range(-0.42, 0.42), rng.randf_range(-0.42, 0.42))) * STEP
			var s := _share(p)
			if s > 0.03 and s < 0.6 and p.distance_to(_big) > 4.9 and rng.randf() < 0.55: shore.append(p)
			if p.distance_to(_big) < 3.3 or rng.randf() > smoothstep(0.02, 0.35, s): continue
			var tip := rng.randf_range(0.03, 0.12) if rng.randf() < 0.55 else rng.randf_range(0.12, 0.55)
			tip *= smoothstep(0.0, 0.5, s)
			var size := rng.randf_range(0.78, 1.14)
			var way := rng.randf() * TAU
			var b := Basis(Vector3(cos(way), 0, sin(way)), tip) * Basis(Vector3.UP, rng.randf() * TAU)
			if rng.randf() < 0.5: b = b * Basis(Vector3.RIGHT, PI)
			var at := _at(p) + Vector3.UP * (0.012 + rng.randf() * 0.030 + sin(tip) * R * 0.45)
			var patch := (i * PATCHES.x / n.x) + PATCHES.x * (j * PATCHES.y / n.y)
			_put(patches[patch], Transform3D(b.scaled_local(Vector3.ONE * size), at), rng)
	var loose := PackedFloat32Array()
	var moving := {}
	places.clear()
	for i in LOOSE:
		if shore.is_empty(): break
		var k := rng.randi() % shore.size()
		var p := shore[k]
		shore.remove_at(k)
		var at := Transform3D(Basis(Vector3.UP, rng.randf() * TAU), _at(p) + Vector3.UP * (0.045 + rng.randf() * 0.02))
		places.append(at)
		moving[p] = true
		_put(loose, at, rng)
	# Loose coins are picked from the same grid after all the material rolls.
	# Replace the fixed one there, otherwise a paw reveals an identical second
	# coin and a tilted fixed face can cut right through the moving one.
	for b in patches: _lift_loose(b, moving)
	made.buffers = patches
	made.loose = loose


static func _lift_loose(b: PackedFloat32Array, moving: Dictionary) -> void:
	var dst := 0
	for src in range(0, b.size(), STRIDE):
		if moving.has(Vector2(b[src + 3], b[src + 11])): continue
		if dst != src:
			for k in STRIDE: b[dst + k] = b[src + k]
		dst += STRIDE
	b.resize(dst)


static func _put(b: PackedFloat32Array, x: Transform3D, rng: RandomNumberGenerator) -> void:
	var g := rng.randf_range(0.72, 1.1)
	var kind := rng.randf()
	b.append_array([x.basis.x.x, x.basis.y.x, x.basis.z.x, x.origin.x, x.basis.x.y, x.basis.y.y, x.basis.z.y, x.origin.y, x.basis.x.z, x.basis.y.z, x.basis.z.z, x.origin.z,
		g, g, g, 1.0, kind, rng.randf(), rng.randf(), rng.randf()])


# --- the loose ones ---

func _body() -> RigidBody3D:
	var b := RigidBody3D.new()
	b.collision_layer = 0
	b.collision_mask = World.SOLID | World.L_PROPS
	b.mass = 0.22
	b.gravity_scale = 0.75
	b.angular_damp = 0.7
	b.freeze = true
	b.contact_monitor = true
	b.max_contacts_reported = 2
	var skin := PhysicsMaterial.new()
	skin.friction = 0.32
	skin.bounce = 0.28
	b.physics_material_override = skin
	var c := CollisionShape3D.new()
	var s := CylinderShape3D.new()
	s.radius = R
	s.height = THIN * 1.3
	c.shape = s
	b.add_child(c)
	Kit.mark(b, &"metal")
	b.body_entered.connect(func(_o: Node) -> void: _sing(b))
	add_child(b)
	return b


func awake() -> Array[RigidBody3D]:
	var r: Array[RigidBody3D] = []
	for i in _bodies.size(): if _who[i] >= 0: r.append(_bodies[i])
	return r


func _sing(b: RigidBody3D) -> void:
	var v := b.linear_velocity.length() + b.angular_velocity.length() * 0.08
	if _ring > 0.0 or v < 0.35: return
	_ring = 0.035
	Sfx.impact(&"metal", &"metal", v, b.global_position, 0.07)


func _physics_process(dt: float) -> void:
	_ring -= dt
	_tick += 1
	var cat := World.cat as Cat
	if cat == null or _show == null: return
	var p := cat.global_position
	var v := cat.velocity
	var fast := Vector2(v.x, v.z).length()
	for k in _bodies.size(): if _who[k] >= 0: _run_one(k, p, v, fast, dt)
	if _tick % 3 == 0 and fast > 0.3 and p.y < 1.6: _wake_near(p + Vector3(v.x, 0.0, v.z) * 0.06)


func _wake_near(p: Vector3) -> void:
	for i in places.size():
		var at := places[i].origin
		if absf(at.x - p.x) > NEAR or absf(at.z - p.z) > NEAR or absf(at.y - p.y) > 0.4 or _who.has(i): continue
		var k := _who.find(-1)
		if k < 0: return
		_who[k] = i
		_still[k] = 0.0
		_rest[k] = 0.0
		var b := _bodies[k]
		b.global_transform = places[i]
		b.collision_layer = 1 << 7          # debris: paws and noses leave it alone
		b.freeze = false
		b.linear_velocity = Vector3.ZERO
		b.angular_velocity = Vector3.ZERO
		b.reset_physics_interpolation()


func _run_one(k: int, p: Vector3, v: Vector3, fast: float, dt: float) -> void:
	var b := _bodies[k]
	var at := b.global_position
	var off := Vector3(at.x - p.x, 0.0, at.z - p.z)
	_rest[k] -= dt
	if off.length() < R + 0.13 and absf(at.y - p.y) < 0.25 and fast > 0.5 and _rest[k] <= 0.0:
		_rest[k] = 0.22          # a paw has kicked it: ahead and to its side, and it spins
		var out := off.normalized()
		b.sleeping = false
		b.linear_velocity = Vector3(v.x, 0.0, v.z) * randf_range(0.45, 0.85) + out * randf_range(0.3, 0.9) + Vector3.UP * minf(0.25 + fast * randf_range(0.10, 0.30), 1.9)
		b.angular_velocity = Vector3(randf_range(-1, 1), randf_range(-1.5, 1.5), randf_range(-1, 1)) * (2.0 + fast * 1.6)
		_sing(b)
	_still[k] = _still[k] + dt if b.linear_velocity.length_squared() + b.angular_velocity.length_squared() * 0.02 < 0.004 else 0.0
	if at.y < 0.3: b.global_position.y = 0.9
	if (_still[k] > 0.4 or b.sleeping) and off.length() > (NEAR + 0.15 if _still[k] > 1.5 else FAR): _lay(k)


## Lies still: a picture again, and the body is free for the next one.
func _lay(k: int) -> void:
	var i := _who[k]
	places[i] = _bodies[k].global_transform
	_show.set_instance_transform(i, places[i])
	_bodies[k].freeze = true
	_bodies[k].collision_layer = 0
	_who[k] = -1


func _process(_dt: float) -> void:
	for k in _who.size(): if _who[k] >= 0: _show.set_instance_transform(_who[k], _bodies[k].get_global_transform_interpolated())


func rest() -> void:
	for k in _who.size(): if _who[k] >= 0: _lay(k)
	for i in places.size():
		places[i] = _first[i]
		_show.set_instance_transform(i, places[i])
