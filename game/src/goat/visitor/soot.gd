class_name Soot
extends Node3D
## Everything black: clouds, the prints of big boots, and a cat that has stood below a chimney.
##   Soot.puff(at, 1.0, push)     a cloud, 1.0 is a whole chimney
##   Soot.me.step(at, way)        the print of a boot, as long as "dirty" lasts
##   Soot.me.cat = 1.0            black as coal. It wears off in a minute, and most of it at once with shake()

const MOST := 90
const TIME := 60.0               ## seconds until the cat is gray again

static var me: Soot
static var _ball: ArrayMesh
static var _clouds: Array[MeshInstance3D] = []

var cat := 0.0:
	set(v):
		cat = v
		if v > 0.0: set_physics_process(true)
var dirty := 0                   ## steps until the soles are clean
var laid: Array = []             ## [[x, y, z, yaw, dirt], ...] for the saved life
var _prints: MultiMeshInstance3D
var _next := 0
var _shown := -1.0
var _shake := 0.0
var _itch := 0.0                 ## seconds in which it stood still with soot in its fur
var _old := Vector3.ZERO


func _init() -> void:
	name = "Soot"
	me = self


func _exit_tree() -> void: if me == self: me = null


func _ready() -> void:
	var q := PlaneMesh.new()
	q.size = Vector2(0.125, 0.325)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = q
	mm.instance_count = MOST
	mm.custom_aabb = AABB(Vector3(-7, -0.2, -5.3), Vector3(14, 2.6, 10.6))
	_prints = MultiMeshInstance3D.new()
	_prints.multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/goat/boot_print.gdshader")
	_prints.material_override = m
	_prints.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_prints)
	clean_floor()
	set_physics_process(false)


# =====================================================================  clouds

static func puff(at: Vector3, big := 1.0, push := Vector3.ZERO, long := 3.4) -> MeshInstance3D:
	if _ball == null: _ball = _make_ball()
	var c := MeshInstance3D.new()
	c.mesh = _ball
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.custom_aabb = AABB(Vector3(-3, -3, -3), Vector3(6, 6, 6))
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/goat/soot_cloud.gdshader")
	m.set_shader_parameter("big", big)
	m.set_shader_parameter("push", push)
	c.material_override = m
	World.stage.add_child(c)
	c.global_position = at
	_clouds.append(c)
	var t := c.create_tween()
	t.tween_method(func(s: float) -> void: m.set_shader_parameter("age", s), 0.0, long, long)
	t.tween_callback(func() -> void:
		_clouds.erase(c)
		c.queue_free())
	return c


static func no_clouds() -> void:
	for c in _clouds: if is_instance_valid(c): c.queue_free()
	_clouds.clear()


static func _make_ball() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 24
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var c := PackedColorArray()
	var id := PackedInt32Array()
	for i in 64:
		var d := Vector3(rng.randfn(), rng.randfn() * 0.8 + 0.25, rng.randfn()).normalized() * rng.randf_range(0.4, 3.0)
		var k := Color(rng.randf(), rng.randf(), rng.randf(), rng.randf())
		var a := v.size()
		for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			v.append(d)
			uv.append(q)
			c.append(k)
		id.append_array([a, a + 1, a + 2, a, a + 2, a + 3])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_INDEX] = id
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


# =====================================================================  boots

func step(at: Vector3, yaw: float) -> void:
	if dirty <= 0: return
	var d := clampf(dirty / 26.0, 0.12, 1.0)
	dirty -= 1
	_put([at.x, at.y, at.z, yaw, d])


## A black mark of something small and round, for example a lump of coal.
func smudge(at: Vector3, how: float) -> void: _put([at.x, at.y, at.z, randf() * TAU, -clampf(how, 0.1, 1.0)])


func _put(row: Array) -> void:
	var n := _next % MOST
	_next += 1
	if laid.size() >= MOST: laid.pop_front()
	laid.append(row)
	_prints.multimesh.set_instance_transform(n, Transform3D(Basis(Vector3.UP, row[3]).scaled_local(Vector3(0.45, 1.0, 0.17) if float(row[4]) < 0.0 else Vector3.ONE), Vector3(row[0], float(row[1]) + 0.0035, row[2])))
	_prints.multimesh.set_instance_color(n, Color(0.0 if float(row[4]) < 0.0 else 1.0, 1, 1, absf(row[4])))


func clean_floor() -> void:
	laid.clear()
	_next = 0
	for i in MOST: _prints.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3.DOWN))


func lay_again(rows: Array) -> void:
	clean_floor()
	for r: Variant in rows: if r is Array and r.size() == 5: _put(r)


# =====================================================================  the cat

## A cloud comes out of the fur, and what is under it is gray.
func shake() -> void: if cat > 0.05 and _shake <= 0.0: _shake = 0.9


func _physics_process(dt: float) -> void:
	var c := World.cat as Cat
	if c == null or not c.has_meta("body"): return
	cat = maxf(cat - dt / TIME, 0.0)
	_itch = _itch + dt if cat > 0.3 and c.mode == Cat.Mode.GROUND and c.speed < 0.15 and not c.bite.on else maxf(_itch - dt, 0.0)
	if _itch > 5.0:                              # nobody has to tell a cat
		_itch = 0.0
		shake()
	if _shake > 0.0:
		var before := _shake
		_shake -= dt
		var b := c.get_meta("body") as CatBody
		b.rotation.z = sin(_shake * 46.0) * 0.24 * smoothstep(0.0, 0.25, _shake)
		if before > 0.55 and _shake <= 0.55 or before > 0.2 and _shake <= 0.2:
			puff(c.global_position + Vector3.UP * 0.14, 0.42, c.velocity * 0.5, 2.4)
			Sfx.play(&"soot_puff", c.global_position, -9.0, 1.7)
			cat = minf(cat, 0.5 if before > 0.55 else 0.22)
		if _shake <= 0.0: b.rotation.z = 0.0
	var p := World.props.get_node_or_null(^"Prints") as Prints if World.props else null
	if p and cat > 0.08:
		for i in 4:
			p._kind[i] = &"soot"
			p._dirt[i] = maxi(p._dirt[i], int(Prints.STEPS * clampf(cat * 1.6, 0.2, 1.0)))
	if absf(cat - _shown) > 0.02 or cat == 0.0: _dye(c.get_meta("body") as CatBody)
	if cat == 0.0 and _shake <= 0.0: set_physics_process(false)


func _dye(b: CatBody) -> void:
	_shown = cat
	var how := smoothstep(0.0, 0.75, cat) * 0.93
	var coat: Dictionary = CatBody.COATS[b.coat_name]
	for k: String in ["fur_color", "fur_dark", "fur_pale", "fur_under"]:
		var to: Color = (coat[k] as Color).lerp(Color(0.055, 0.052, 0.050), how)
		for m in b._mats: m.set_shader_parameter(k, to)
	b._give(b.nose, {"color": (coat.nose as Color).lerp(Color(0.05, 0.05, 0.05), how * 0.8)})


## At once, for a new life and at the end.
func clean_cat() -> void:
	cat = 0.0
	_shake = 0.0
	var c := World.cat as Cat
	if c and c.has_meta("body"):
		(c.get_meta("body") as CatBody).rotation.z = 0.0
		if _shown > 0.0: _dye(c.get_meta("body") as CatBody)
