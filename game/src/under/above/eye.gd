extends Node3D
## A face pressed onto a crack of the sky: one eye, as wide as six cats are long, its lids, its lashes, and a torch beside it. It only looks and moves here, look.gd says when.
##   come(crack, x)   leave()   here: 0 .. 1        look_to(world place)   lids_to(1.0)   blink(true) slowly   squeeze_shut(2.0)

const SKY := 24.0
const BALL := 1.75
const FRONT := 24.20             ## y of the ball's lowest point
const GAPE := 0.62               ## so far the boards give way to each side
const TORCH := 2.75              ## metres beside the middle of the eye
const SPREAD := 6.5              ## degrees from the middle of the beam to its edge
const SHADERS: Array[String] = ["eye_ball", "eye_skin", "eye_lash"]

var here := 0.0
var wide := 1.0                  ## how far the lids want to be open
var pupil := 0.55
var red := 0.0
var aim := Vector3(30, 0.5, 0)   ## where the torch shines
var is_lit := false
var crack := 0
var shut := 0.0                  ## 0 .. 1 of the blink that goes on, for the tests

var _part: Node3D
var _mats: Array[ShaderMaterial] = []
var _want := 0.0
var _lids := 0.0
var _gaze := Vector2.ZERO
var _to := Vector3.ZERO
var _blink := 9.0
var _blink_long := 0.2
var _next_blink := 3.0
var _hurts := 0.0
var _torch: Node3D
var _lens: StandardMaterial3D
var _lamp: SpotLight3D
var _jump := Vector2.ZERO
var _jump_in := 0.0
var _glare := 2.2               ## how much of the beam stands in the dust. Whoever stands in it would see nothing but white


func build(part: Node3D, under: Node3D) -> void:
	_part = part
	name = "Eye"
	basis = Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP)          # -z looks down
	for file in SHADERS:
		var path := "res://shaders/under/%s.gdshader" % file
		ResourceLoader.load_threaded_request(path)
		while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS: await under.get_tree().process_frame
		var m := ShaderMaterial.new()
		m.shader = ResourceLoader.load_threaded_get(path)
		_mats.append(m)
	await under.call(&"aside", func() -> void: for m in _mats: m.shader.get_rid())
	var made: Array[ArrayMesh] = []
	await under.call(&"aside", func() -> void: made.append_array([_ball(), _skin(), _lashes()]))
	for i in 3:
		var n := MeshInstance3D.new()
		n.name = ["Ball", "Lids", "Lashes"][i]
		n.mesh = made[i]
		n.material_override = _mats[i]
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		n.custom_aabb = AABB(Vector3(-5, -4, -3), Vector3(10, 8, 6))
		n.layers = _part.air.NO_SUN          # the sun shines from behind
		add_child(n)
	await _make_torch(under)
	visible = false


# --- what others say ---

func come(on_crack: int, x: float) -> void:
	crack = on_crack
	var c: Dictionary = _part.air.cracks[crack]
	position = Vector3(x, FRONT + BALL, c.a.z)
	visible = true
	here = 0.0
	_want = 1.0
	_lids = 0.0
	wide = 0.0
	red = 0.0
	_hurts = 0.0
	pupil = 0.8
	_to = Vector3(x, 0.5, c.a.z)
	_part.boards.gape(x, c.a.z, GAPE)


func leave() -> void:
	_want = 0.0
	wide = 0.0
	light(false)
	_part.boards.gape(position.x, position.z, 0.0)


func gone() -> void:
	here = 0.0
	_want = 0.0
	visible = false
	light(false)
	if _lamp: _lamp.visible = false


## The middle of the eye as one sees it from below.
func place() -> Vector3: return Vector3(global_position.x, SKY, global_position.z)


func look_to(at: Vector3) -> void: _to = at


func blink(slowly := false) -> void:
	if _blink < _blink_long: return
	_blink = 0.0
	_blink_long = 2.0 if slowly else 0.24
	_next_blink = randf_range(2.6, 5.5)


func is_blinking() -> bool: return _blink < _blink_long


func squeeze_shut(seconds: float) -> void:
	_hurts = seconds
	red = 1.0


func light(on: bool) -> void:
	if is_lit != on: Sfx.play(&"switch", lamp_at(), 22.0, 0.55)
	is_lit = on
	if _lens: _lens.emission_energy_multiplier = 9.0 if on else 0.0


func lamp_at() -> Vector3: return Vector3(global_position.x + TORCH, SKY - 0.25, global_position.z)


## Is this place inside of the beam? cone: 1 = up to its edge.
func lights(at: Vector3, cone := 0.85) -> bool:
	if not is_lit or here < 0.9: return false
	var from := lamp_at()
	return rad_to_deg((aim - from).angle_to(at - from)) < SPREAD * cone


# --- every picture ---

func tick(dt: float) -> void:
	if not visible: return
	here = move_toward(here, _want, dt / (0.9 if _want > 0.0 else 0.7))
	if here <= 0.0 and _want <= 0.0:
		gone()
		_part.air.shade(crack, 0.0)
		return
	var c: Dictionary = _part.air.cracks[crack]
	position.y = FRONT + BALL + (1.0 - smoothstep(0.0, 1.0, here)) * 1.6
	position.z = c.a.z + (1.0 - smoothstep(0.0, 1.0, here)) * 1.3
	_part.air.shade(crack, 0.80 * here)
	_lids_tick(dt)
	_gaze_tick(dt)
	_beam()


func _lids_tick(dt: float) -> void:
	_blink += dt
	_next_blink -= dt
	_hurts -= dt
	if _next_blink < 0.0 and wide > 0.3: blink()
	var u := _blink / _blink_long
	shut = smoothstep(0.0, 0.36, u) * (1.0 - smoothstep(0.55, 1.0, u)) if u < 1.0 else 0.0
	var want := wide
	if _hurts > 0.0: want = 0.10 + 0.10 * maxf(sin(_hurts * 21.0), 0.0)
	_lids = lerpf(_lids, want, 1.0 - exp(-dt * (16.0 if _hurts > 0.0 else 7.0)))
	red = maxf(red - dt * 0.05, 0.0) if _hurts <= 0.0 else red
	var open := _lids * (1.0 - shut)
	var press := clampf(_hurts * 2.0, 0.0, 1.0)
	for m in _mats: m.set_shader_parameter("lids", Vector2(open, clampf(lerpf(1.0, open * 1.05, 0.75), 0.0, 1.2)))
	_mats[1].set_shader_parameter("squeeze", press)
	_mats[0].set_shader_parameter("red", red)


## Eyes never stand still: small jumps all the time, and a large one to what is new.
func _gaze_tick(dt: float) -> void:
	_jump_in -= dt
	if _jump_in < 0.0:
		_jump_in = randf_range(0.25, 1.1)
		_jump = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 0.022
	var way := (global_transform.affine_inverse() * _to).normalized()
	var want := Vector2(clampf(atan2(-way.x, -way.z), -0.62, 0.62), clampf(asin(way.y), -0.32, 0.30)) + _jump
	_gaze = _gaze.lerp(want, 1.0 - exp(-dt * (26.0 if _gaze.distance_to(want) > 0.05 else 12.0)))
	for m in _mats: m.set_shader_parameter("gaze", _gaze)
	var now: float = _mats[0].get_shader_parameter("pupil") if _mats[0].get_shader_parameter("pupil") != null else pupil
	_mats[0].set_shader_parameter("pupil", lerpf(now, pupil, 1.0 - exp(-dt * 3.0)))


func _beam() -> void:
	var from := lamp_at()
	var on := 1.0 if is_lit else 0.0
	_lamp = _part.air.spot(&"above_torch", from, aim, Color(1.0, 0.965, 0.88), 62.0 * on, 40.0, SPREAD)
	_lamp.visible = is_lit
	_glare = lerpf(_glare, 0.35 if lights((World.cat as Node3D).global_position, 1.6) else 2.2, 0.08)
	_lamp.light_volumetric_fog_energy = _glare
	_lamp.spot_angle_attenuation = 0.55
	_lamp.spot_attenuation = 0.9
	_torch.global_transform = Transform3D(Basis.looking_at(from.direction_to(aim), Vector3.RIGHT), from + Vector3.UP * (1.0 - here) * 1.5)
	var back := Color(1.0, 0.90, 0.72) * (0.20 * on)
	for m in _mats: m.set_shader_parameter("back_light", Vector3(back.r, back.g, back.b))
	_mats[0].set_shader_parameter("patch_at", aim)
	_mats[0].set_shader_parameter("patch_on", on)
	_mats[0].set_shader_parameter("cat_in_it", 1.0 if lights((World.cat as Node3D).global_position, 1.0) else 0.0)


# --- the meshes ---

static func _ball() -> ArrayMesh: return _grid(72, 48, func(u: float, v: float) -> Vector3:
	var a := lerpf(-1.45, 1.45, u)
	var b := lerpf(-1.1, 1.1, v)
	return Vector3(sin(a) * cos(b), sin(b), -cos(a) * cos(b)) * BALL, 0.0)


static func _skin() -> ArrayMesh:
	var m := _grid(96, 44, func(u: float, v: float) -> Vector3: return Vector3(u, v, 0), 1.0)
	return _grid(96, 44, func(u: float, v: float) -> Vector3: return Vector3(u, v, 0), -1.0, m)


## side: 0 = the ball, else the numbers for the lids go into UV and UV2.
static func _grid(nu: int, nv: int, f: Callable, side: float, into: ArrayMesh = null) -> ArrayMesh:
	var p := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var id := PackedInt32Array()
	for j in nv + 1:
		for i in nu + 1:
			var u := i / float(nu)
			var v := pow(j / float(nv), 1.35)
			if side == 0.0: v = j / float(nv)
			var q: Vector3 = f.call(u, v)
			p.append(q)
			n.append(q.normalized() if q.length() > 0.01 else Vector3.FORWARD)
			uv.append(Vector2(u * 2.0 - 1.0, v) if side != 0.0 else Vector2(u, v))
			uv2.append(Vector2(side, 0.0))
			if i < nu and j < nv:
				var k := j * (nu + 1) + i
				if side >= 0.0: id.append_array([k, k + 1, k + nu + 1, k + 1, k + nu + 2, k + nu + 1])
				else: id.append_array([k, k + nu + 1, k + 1, k + 1, k + nu + 1, k + nu + 2])
	return _mesh(p, n, uv, uv2, PackedColorArray(), id, into)


static func _lashes() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var p := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var c := PackedColorArray()
	var id := PackedInt32Array()
	const RINGS := 8
	for i in 178:
		var upper := i < 112
		var x := (i + rng.randf() * 0.8) / 112.0 if upper else (i - 112 + rng.randf() * 0.8) / 66.0
		var clump := sin(x * 71.0) * 0.004          # they stick together in small bunches
		var some := Color(clampf(x + clump, 0.0, 1.0), 1.0 if upper else 0.0, rng.randf(), clampf(0.5 + sin(x * 71.0 + 1.4) * 0.35 + rng.randf_range(-0.15, 0.15), 0.0, 1.0))
		var from := p.size()
		for r in RINGS:
			for s in 4:
				p.append(Vector3.ZERO)
				n.append(Vector3.UP)
				uv.append(Vector2(r / float(RINGS - 1), s / 4.0))
				c.append(some)
		for r in RINGS - 1:
			for s in 4:
				var a := from + r * 4 + s
				var b := from + r * 4 + (s + 1) % 4
				id.append_array([a, b, a + 4, b, b + 4, a + 4])
	return _mesh(p, n, uv, PackedVector2Array(), c, id)


static func _mesh(p: PackedVector3Array, n: PackedVector3Array, uv: PackedVector2Array, uv2: PackedVector2Array, c: PackedColorArray, id: PackedInt32Array, into: ArrayMesh = null) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = p
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_TEX_UV] = uv
	if not uv2.is_empty(): a[Mesh.ARRAY_TEX_UV2] = uv2
	if not c.is_empty(): a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_INDEX] = id
	var m := into if into else ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


## The head of a torch, as big as a barrel, beside the eye.
func _make_torch(under: Node3D) -> void:
	var Giant := load("res://src/under/giant.gd")
	var iron: Material = Giant.old("black_metal", Color(1.0, 1.0, 1.05), 4.0, {"dust": 0.1, "worn": 0.7, "grime": 0.3})
	await under.call(&"breath")
	_lens = StandardMaterial3D.new()
	_lens.albedo_color = Color(0.85, 0.85, 0.8)
	_lens.emission_enabled = true
	_lens.emission = Color(1.0, 0.95, 0.84)
	_lens.emission_energy_multiplier = 0.0
	var k := Kit.new()
	var ahead := Transform3D(Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN), Vector3.ZERO)          # the axis of the lathe is y, the torch shines along -z
	k.lathe([[0.30, -0.02], [0.42, -0.02], [0.44, 0.06], [0.44, 0.24], [0.40, 0.30], [0.26, 0.62], [0.25, 2.2], [0, 2.2]], ahead, iron, 0.02, 40)
	k.lathe([[0, 0.03], [0.34, 0.03], [0.34, 0.06], [0, 0.06]], ahead, _lens, 0.0, 40)
	_torch = Node3D.new()
	_torch.name = "Torch"
	_torch.top_level = true
	add_child(_torch)
	k.build(_torch, "Torch", Kit.HERE, false)
