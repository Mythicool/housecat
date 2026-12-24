class_name Curtain
extends Node3D
## One half of a pair of curtains, gathered at the end of its rod. It moves when somebody runs past or walks through, can be climbed, and keeps the marks of the claws.
## Eight rings hold it. A cat that hangs on it tears them off one after the other, and at the end the whole thing comes down, on top of the cat.
##   Curtain.all    is_down()    hang_up() puts it back    scratches (marks so far)
## Origin: middle of the upper edge, z looks into the room. Bus.mischief: curtain_ring 3, curtain_claws 4, curtain_down 40.

const COLUMNS := 8
const SWING := 17.0              ## 1/s²: a hem of 2.2 m goes back and forth in 1.5 s
const DAMP := 1.9
const LINK := 26.0               ## how the columns pull each other along
const PULLED := 0.42            ## metres that teeth can pull it out
const NEAR := 2.6                ## it sleeps when the cat is farther away

static var all: Array[Curtain] = []

var wide := 0.45
var high := 2.2
var room: StringName
var scratches := 0
var rings_off := 0

var _x: Array[Vector2] = []      ## x and z of the hem of each column
var _v: Array[Vector2] = []
var _slip := PackedFloat32Array()          ## how far the top hangs down where a ring is off
var _off := PackedByteArray()
var _col := PackedVector4Array()
var _marks := PackedVector4Array()
var _mat := ShaderMaterial.new()
var _area := Area3D.new()
var _box := BoxShape3D.new()
var _shape := CollisionShape3D.new()
var _claw := Vector4.ZERO
var _stress := 0.0
var _down := 0.0
var _falls := false
var _awake := true
var _calm := 0.0
var _rustle := 0.0
var _slow := randi() % 8
var _was := Vector3.INF
var _bodies := PackedVector4Array([Vector4.ZERO, Vector4.ZERO])
var _cat_way := Vector3.ZERO

static var _grid: ArrayMesh
static var _connected: Cat


## Both halves at a rod. from, to: its ends. low: height of the hem. inside: direction into the room.
static func pair(parent: Node3D, from: Vector3, to: Vector3, low: float, inside: Vector3, tint: Color, in_room: StringName) -> void:
	var along := (to - from).normalized()
	if along.cross(Vector3.UP).dot(inside) < 0.0:          # x to the right as seen from the window, z into the room
		var end := from
		from = to
		to = end
		along = -along
	along = Vector3.UP.cross(inside)
	var far := from.distance_to(to)
	var w := clampf(far * 0.20, 0.34, 0.52)
	var mid := (from + to) * 0.5
	for s: float in [-1.0, 1.0]:
		var c := Curtain.new()
		c.wide = w
		c.high = from.y - 0.022 - low
		c.room = in_room
		c.name = "Curtain"
		c.transform = Transform3D(Basis(along, Vector3.UP, inside), mid + along * s * (far * 0.5 - w * 0.5 - 0.02) + Vector3.DOWN * 0.022)
		c._mat.set_shader_parameter("tint", tint)
		c._mat.set_shader_parameter("seed", mid.x * 1.7 + mid.z + s * 2.0)
		parent.add_child(c, true)


func _ready() -> void:
	all.append(self)
	for i in COLUMNS:
		_x.append(Vector2.ZERO)
		_v.append(Vector2.ZERO)
	_slip.resize(COLUMNS)
	_off.resize(COLUMNS)
	_col.resize(COLUMNS)
	_marks.resize(14)
	_mat.shader = load("res://shaders/props/set_curtain.gdshader")
	var linen := Mats.of("linen") as ShaderMaterial
	for p: String in ["tex_col", "tex_relief", "tile", "gain"]: _mat.set_shader_parameter(p, linen.get_shader_parameter(p))
	_mat.set_shader_parameter("wide", wide)
	_mat.set_shader_parameter("high", high)
	_mat.set_shader_parameter("folds", roundf(wide / 0.076))
	_mat.set_shader_parameter("cloth", wide * 2.6)
	var m := MeshInstance3D.new()
	m.mesh = _sheet()
	m.material_override = _mat
	m.custom_aabb = AABB(Vector3(-wide - 0.3, -high - 0.05, -0.5), Vector3(wide * 2.0 + 0.6, high + 0.15, 1.4))
	add_child(m)
	# the rings
	var k := Kit.new()
	var ring: Array[Vector3] = []
	for j in 17: ring.append(Vector3(0.0, sin(TAU * j / 16.0) * 0.0165, cos(TAU * j / 16.0) * 0.0165))
	k.tube(ring, 0.0019, Kit.HERE, "brass", false, 0, 6)
	var places := []
	for i in COLUMNS: places.append(Transform3D(Basis(Vector3.UP, 0.25 * sin(i * 2.7)), Vector3((i / 7.0 - 0.5) * wide, 0.018, 0)))
	FirMake.many(self, "Rings", k.mesh(), places).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# what the claws hold on to
	_area.collision_layer = World.L_INTERACT
	_area.collision_mask = 0
	_area.monitoring = false
	_area.set_meta("surf", &"fabric")
	_area.add_to_group(&"climbable")
	_shape.shape = _box
	_area.add_child(_shape)
	add_child(_area)
	_fit_area()
	_send()


func _exit_tree() -> void:
	all.erase(self)


static func _sheet() -> ArrayMesh:
	if _grid: return _grid
	var nu := 84
	var nv := 34
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var n := PackedVector3Array()
	var id := PackedInt32Array()
	for j in nv + 1:
		for i in nu + 1:
			uv.append(Vector2(i / float(nu), j / float(nv)))
			v.append(Vector3(i / float(nu) - 0.5, -j / float(nv), 0))
			n.append(Vector3.BACK)
			if i < nu and j < nv:
				var a := j * (nu + 1) + i
				id.append_array([a, a + 1, a + nu + 1, a + 1, a + nu + 2, a + nu + 1])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_INDEX] = id
	_grid = ArrayMesh.new()
	_grid.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return _grid


func _fit_area() -> void:
	var top := 0.03
	for s in _slip: top = maxf(top, 0.03 + s * 0.5)
	_box.size = Vector3(wide * 1.04, high - top, 0.05)
	_shape.position = Vector3(0, -(high + top) * 0.5, 0)


func is_down() -> bool:
	return _falls


## Something pulls or pushes the cloth. at: place in the world.
func shove(at: Vector3, impulse: Vector3) -> void:
	var p := global_transform.affine_inverse() * at
	var d := global_basis.inverse() * impulse
	var c := (p.x / wide + 0.5) * (COLUMNS - 1)
	for i in COLUMNS:
		var near := exp(-pow((i - c) * 0.6, 2.0))
		_v[i] += Vector2(d.x, d.z) * near * 2.2
	_wake()


## Where a place of the cloth is now. p: in the space of the curtain, at rest.
func cloth_at(p: Vector3) -> Vector3:
	var i := clampi(roundi((p.x / wide + 0.5) * (COLUMNS - 1)), 0, COLUMNS - 1)
	var low := clampf(-p.y / high, 0.0, 1.0)
	return global_transform * (p + Vector3(_x[i].x * low, -_slip[i], _x[i].y * low))


func cloth_v(p: Vector3) -> Vector3:
	var i := clampi(roundi((p.x / wide + 0.5) * (COLUMNS - 1)), 0, COLUMNS - 1)
	return global_basis * (Vector3(_v[i].x, 0.0, _v[i].y) * clampf(-p.y / high, 0.0, 1.0))


## Teeth hold it at p (space of the curtain) and pull with force (newtons, world). The rings go off one after the other.
func pull(at: Vector3, force: Vector3, dt: float, p: Vector3) -> void:
	if _falls: return
	_wake()
	var d := global_basis.inverse() * force
	var c := (p.x / wide + 0.5) * (COLUMNS - 1)
	var low := maxf(clampf(-p.y / high, 0.0, 1.0), 0.3)
	for i in COLUMNS:
		_v[i] = (_v[i] + Vector2(d.x, d.z) * exp(-pow((i - c) * 0.45, 2.0)) * 1.6 / low * dt).limit_length(5.0)
		var out := _x[i].length()                    # cloth does not get longer: here the rings hold it
		if out > PULLED / low:
			var way := _x[i] / out
			_x[i] = way * PULLED / low
			_v[i] -= way * maxf(_v[i].dot(way), 0.0)
	_claw = Vector4(clampf(p.x / wide + 0.5, 0.0, 1.0), clampf(-p.y / high, 0.0, 1.0), move_toward(_claw.z, 1.0, dt * 7.0), 0)
	_stress += dt * clampf(force.length() / 28.0, 0.0, 2.0) * 2.3
	if _stress > 1.0:
		_stress = 0.0
		_pop(c)
		Sfx.play(&"tear_cloth", at, -12.0, 1.4)


func _wake() -> void:
	_awake = true
	_calm = 0.0


func climber() -> Cat:
	var cat := World.cat as Cat
	return cat if cat and cat.mode == Cat.Mode.CLIMB and cat.climbing.get("body") == _area else null


func _physics_process(dt: float) -> void:
	var cat := World.cat as Cat
	if cat == null: return
	_slow += 1
	if not _awake and _slow % 8: return
	var close := cat.global_position.distance_squared_to(global_position + Vector3.DOWN * high) < NEAR * NEAR or cat.mode == Cat.Mode.CLIMB
	if not _awake:
		if not close: return
		if _connected != cat:
			_connected = cat
			cat.clawed.connect(_on_clawed)
	var inv := global_transform.affine_inverse()
	var hangs := climber()
	if hangs: _wake()
	_feel(cat, inv, dt, hangs != null)
	if not _awake: return
	if hangs: _carry(hangs, inv, dt)
	else:
		_claw.z = move_toward(_claw.z, 0.0, dt * 4.0)
		_stress = maxf(_stress - dt * 0.05, 0.0)
	_swing(dt)
	if _falls: _down = minf(_down + dt * 1.15, 1.0)
	_send()


## Bodies that press against the cloth, and the wind of a cat that runs past.
func _feel(cat: Cat, inv: Transform3D, dt: float, hangs: bool) -> void:
	var here := cat.global_transform
	var v := (here.origin - _was) / (dt if _awake else dt * 8.0) if _was != Vector3.INF else Vector3.ZERO
	_was = here.origin
	if v.length() > 9.0: v = Vector3.ZERO
	var touches := false
	for i in 2:
		var p := inv * (here * Vector3(0, 0.145, -0.13 if i == 0 else 0.13))
		var near := absf(p.x) < wide * 0.5 + 0.28 and p.y < 0.1 and p.y > -high - 0.1 and absf(p.z) < (0.32 if not _falls else 0.9)
		_bodies[i] = Vector4(p.x, p.y, p.z, 0.105 if near and not hangs else 0.0)
		touches = touches or near
	var flat := inv.basis * v
	var p := inv * here.origin
	if v.length() > 0.25 and absf(p.x) < wide * 0.5 + 0.45 and absf(p.z) < 0.55 and p.y > -high - 0.1 and not _falls:
		_wake()
		var c := (p.x / wide + 0.5) * (COLUMNS - 1)
		var how := (1.0 - absf(p.z) / 0.55) * clampf(v.length() / 3.0, 0.1, 1.6)
		for i in COLUMNS: _v[i] += Vector2(flat.x, flat.z).limit_length(4.0) * exp(-pow((i - c) * 0.55, 2.0)) * how * 4.5 * dt
		_rustle -= dt
		if _rustle < 0.0 and how > 0.25:
			_rustle = 0.55
			Sfx.play(&"curtain", global_position + Vector3.DOWN * high * 0.7, linear_to_db(clampf(how, 0.2, 1.0)))
	elif touches and v.length() > 0.02: _wake()


func _carry(cat: Cat, inv: Transform3D, dt: float) -> void:
	_wake()
	var p := inv * (cat.global_transform * Vector3(0, 0, -0.12))
	var u := clampf(p.x / wide + 0.5, 0.0, 1.0)
	var c := u * (COLUMNS - 1)
	_claw = Vector4(u, clampf(-p.y / high, 0.0, 1.0), move_toward(_claw.z, 1.0, dt * 7.0), 0)
	var move := Vector2(cat.side, cat.speed)
	for i in COLUMNS:
		var near := exp(-pow((i - c) * 0.5, 2.0))
		_v[i] += Vector2(move.x * 2.5 + sin(Props.now() * 7.0 + i) * absf(move.y) * 2.2, absf(move.y) * 1.6 * cos(Props.now() * 5.0)) * near * dt
	var up := 1.0 - _claw.y
	_stress += dt * (0.10 + 0.30 * smoothstep(0.35, 0.95, up) + 0.45 * absf(move.y)) * (1.3 if cat.running or cat.zooming else 1.0)
	if _stress > 1.0:
		_stress -= 1.0
		_pop(c)


## The ring that carries the most goes off.
func _pop(c: float) -> void:
	var best := -1
	for i in COLUMNS:
		if _off[i] == 0 and (best < 0 or absf(i - c) < absf(best - c)): best = i
	if best < 0: return
	_off[best] = 1
	rings_off += 1
	var at := global_transform * Vector3((best / 7.0 - 0.5) * wide, 0, 0)
	Sfx.play(&"spring", at)
	Sfx.play(&"curtain", at)
	World.noise(at, 0.25, &"curtain", self)
	Bus.mischief.emit(&"curtain_ring", self, 3, at)
	for i in COLUMNS: _v[i] += Vector2(randf_range(-0.5, 0.5), randf_range(-0.2, 0.9)) * exp(-absf(i - best) * 0.5)
	if rings_off >= 6: _come_down()


func _come_down() -> void:
	_falls = true
	_area.remove_from_group(&"climbable")
	_area.collision_layer = 0
	var cat := climber()
	if cat: cat.climb._fall_off()
	Sfx.play(&"tear_cloth", global_position)
	Sfx.play(&"curtain", global_position + Vector3.DOWN)
	Sfx.impact(&"fabric", &"wood", 3.0, global_position + Vector3.DOWN * high, 0.8)
	World.noise(global_position + Vector3.DOWN, 0.6, &"curtain", self)
	Bus.mischief.emit(&"curtain_down", self, 40, global_position + Vector3.DOWN * high * 0.6)


## All rings on again. The marks of the claws stay.
func hang_up() -> void:
	_falls = false
	_down = 0.0
	rings_off = 0
	_stress = 0.0
	_off.fill(0)
	_slip.fill(0.0)
	_area.collision_layer = World.L_INTERACT
	if not _area.is_in_group(&"climbable"): _area.add_to_group(&"climbable")
	_wake()


func _swing(dt: float) -> void:
	var most := 0.0
	for i in COLUMNS:
		var side := (_x[maxi(i - 1, 0)] + _x[mini(i + 1, COLUMNS - 1)]) * 0.5 - _x[i]
		_v[i] += (side * LINK - _x[i] * SWING - _v[i] * DAMP) * dt
	for i in COLUMNS:
		_x[i] += _v[i] * dt
		_x[i].y = maxf(_x[i].y, -0.05)             # the wall is behind it
		if _off[i]: _slip[i] = move_toward(_slip[i], 0.10 + 0.05 * sin(i * 2.0), dt * 1.2)
		most = maxf(most, _v[i].length_squared() + _x[i].length_squared())
	if rings_off > 0 and _slow % 10 == 0: _fit_area()
	_calm = 0.0 if most > 0.00005 or _claw.z > 0.0 or (_falls and _down < 1.0) else _calm + dt
	if _calm > 0.6: _awake = false


func _send() -> void:
	var top := PackedFloat32Array(_slip)
	for i in COLUMNS:                              # beside a lost ring the cloth hangs through between its neighbours
		if _off[i] == 0: top[i] = 0.0
		_col[i] = Vector4(_x[i].x, top[i], _x[i].y, 0)
	_mat.set_shader_parameter("col", _col)
	_mat.set_shader_parameter("claw", _claw)
	_mat.set_shader_parameter("body", _bodies)
	_mat.set_shader_parameter("down", _down)


static func _on_clawed(what: Node3D, at: Vector3, strength: float) -> void:
	var c := what.get_parent() as Curtain if is_instance_valid(what) else null
	if c == null: return
	var p := c.global_transform.affine_inverse() * at
	var m := Vector4(clampf(p.x / c.wide + 0.5 + randf_range(-0.1, 0.1), 0.05, 0.95), clampf(-p.y / c.high, 0.02, 0.95), randf_range(0.05, 0.14) * (0.5 + strength), randf_range(0.7, 1.0))
	c._marks[c.scratches % 14] = m
	c.scratches += 1
	c._mat.set_shader_parameter("mark", c._marks)
	c._mat.set_shader_parameter("marks", mini(c.scratches, 14))
	if c.scratches % 6 == 1: Bus.mischief.emit(&"curtain_claws", c, 4, at)
