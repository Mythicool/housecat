class_name LivingFire
extends Node3D
## The brick chimney with a log fire that lives: it burns high in the evening, low by day, and only glows in the night. `at` is the floor at the wall, below the middle, it looks towards -z.
## fire.strength is 0 (cold) .. 1 (a good fire). It follows FIRE as long as `automatic` is true. The light of the flames flickers with them.

const WIDE := 1.433                        ## six bricks, half a brick and the joints between them
const DEEP := 0.42
const OPEN := Vector2(0.74, 0.65)          ## the opening, its top lies on a joint
const ROW := Plan.CEIL / 36.0
const JOINT := 0.010
const BRICK := Vector3(0.212, ROW - JOINT, 0.101)
const HEARTH := 0.05                       ## height of the stone in front of the fire
const SHELF := 1.275                       ## top of the oak beam
const SHELF_WIDE := 1.56
const SHELF_DEEP := 0.25                   ## how far the beam stands out of the wall of bricks
## hour -> strength, straight lines between
const FIRE := [[0.0, 0.10], [4.5, 0.05], [6.8, 0.05], [7.3, 0.75], [9.5, 0.55], [12.0, 0.35], [15.5, 0.40], [16.6, 1.0], [22.6, 0.85], [23.4, 0.22], [24.0, 0.10]]

static var _soot: ShaderMaterial
static var _log_bark: ShaderMaterial

var strength := 0.0
var automatic := true
var _flames: ShaderMaterial
var _coal: ShaderMaterial
var _tongues: MeshInstance3D
var _hearth: Node3D
var _sound := 0
var _t := 0.0


static func make(root: Node3D, at: Transform3D) -> LivingFire:
	var f := LivingFire.new()
	f.name = "Fireplace"
	f.transform = at
	root.add_child(f)
	f._chimney()
	f._fire()
	f._tools()
	f._wood()
	return f


# =====================================================================  bricks and beam
func _chimney() -> void:
	var k := LivingKit.start("Chimney")
	var clay := Mats.of("terracotta", Color(0.84, 0.80, 0.82))
	var mortar := Mats.of("plaster", Color(0.52, 0.485, 0.44))
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	# the wall behind the bricks, 7 mm deeper than their faces
	var x := WIDE * 0.5 - 0.007
	var z := -DEEP + 0.007
	var o := OPEN * Vector2(0.5, 1.0)
	k.shift = false
	for s: float in [-1.0, 1.0]:
		var a := Vector3(minf(s * x, s * o.x), 0, z)
		var b := Vector3(maxf(s * x, s * o.x), 0, z)
		_face(k, b, a, Plan.CEIL, mortar)
		_face(k, Vector3(s * x, 0, 0 if s > 0.0 else z), Vector3(s * x, 0, z if s > 0.0 else 0.0), Plan.CEIL, mortar)
	_face(k, Vector3(o.x, o.y, z), Vector3(-o.x, o.y, z), Plan.CEIL, mortar)
	k.shift = true
	k.quiet = true                             # the mortar behind them throws the same shadow
	for row in 36:
		var y := (row + 0.5) * ROW
		var even := row % 2 == 0
		# front: six long bricks and one end, turned around in every second row. The end belongs to a brick that runs along the side
		var at := -WIDE * 0.5
		for i in 7:
			var short := i == (6 if even else 0)
			var long := BRICK.z if short else BRICK.x
			_lay(k, rng, clay, at, minf(at + long, WIDE * 0.5), y, BRICK.x if short else BRICK.z, row)
			at += long + JOINT
		for s: float in [-1.0, 1.0]:
			var end := (even and s > 0.0) or (not even and s < 0.0)        # here lies a turned brick, 0.212 deep
			var from := -DEEP + (BRICK.x if end else BRICK.z) + JOINT
			while from < -0.03:
				var to := minf(from + BRICK.x, 0.0)
				k.tint = _clay_color(rng, s * 0.7, y)
				k.box(Vector3(BRICK.z, BRICK.y, to - from), Vector3(s * (WIDE * 0.5 - BRICK.z * 0.5) + rng.randf_range(-0.0015, 0.0015), y, (from + to) * 0.5), clay, 0.005)
				from = to + JOINT
	# bricks standing over the opening, on a flat iron
	for i in 10:
		k.tint = _clay_color(rng, (i - 4.5) * 0.074, 0.75)
		k.box(Vector3(BRICK.y, ROW * 3.0 - JOINT, BRICK.z), Transform3D(Basis(Vector3(0, 0, 1), rng.randf_range(-0.006, 0.006)), Vector3((i - 4.5) * 0.074, o.y + ROW * 1.5, -DEEP + BRICK.z * 0.5 - 0.004 + rng.randf_range(-0.001, 0.001))), clay, 0.005)
	if not k.known: _firing(k._bufs[clay])
	k.quiet = false
	k.tint = Color.WHITE
	k.box(Vector3(OPEN.x + 0.12, 0.006, 0.09), Vector3(0, o.y + 0.002, -DEEP + 0.055), "black_metal", 0.001)
	_firebox(k)
	# hearth of three dark stones
	var slate := Mats.of("stone_counter", Color(1.0, 0.98, 0.96))
	for i in 3: k.box(Vector3(0.527, HEARTH, 0.44), Vector3((i - 1) * 0.530, HEARTH * 0.5 + [0.0, 0.0008, -0.0006][i], -DEEP - 0.215), slate, 0.006)
	# the beam is an old one: hewn, with cracks and softened edges
	var oak := Mats.of("oak", Color(0.60, 0.50, 0.42))
	LivingSoft.block(k, Vector3(SHELF_WIDE, 0.115, SHELF_DEEP + 0.05), Vector3(0, SHELF - 0.0575, -DEEP - SHELF_DEEP * 0.5 + 0.02), oak, {"radius": 0.012, "bulge": Vector3.ZERO, "fold": 0.0045, "grain": 0, "step": 0.03, "seed": 44, "level_top": true})
	for s: float in [-1.0, 1.0]:
		_corbel(k, s * 0.56, oak)
	k.place(self)
	_stockings()
	var red := Color(0.47, 0.32, 0.27)
	for s: float in [-1.0, 1.0]: Kit.solid(self, Vector3((WIDE - OPEN.x) * 0.5, Plan.CEIL, DEEP), Vector3(s * (WIDE + OPEN.x) * 0.25, Plan.CEIL * 0.5, -DEEP * 0.5), &"stone", red)
	Kit.solid(self, Vector3(OPEN.x, Plan.CEIL - OPEN.y, DEEP), Vector3(0, (Plan.CEIL + OPEN.y) * 0.5, -DEEP * 0.5), &"stone", red)
	Kit.solid(self, Vector3(OPEN.x, OPEN.y, DEEP - 0.24), Vector3(0, OPEN.y * 0.5, -(DEEP - 0.24) * 0.5), &"stone", Color(0.06, 0.05, 0.05))
	Kit.solid(self, Vector3(OPEN.x, OPEN.y, 0.20), Vector3(0, OPEN.y * 0.5, -DEEP + 0.12), &"stone").name = "TooHot"        # no cat walks into a fire
	var h := Kit.solid(self, Vector3(1.59, HEARTH, 0.44), Vector3(0, HEARTH * 0.5, -DEEP - 0.215), &"stone", Color(0.2, 0.2, 0.2))
	h.name = "Hearth"
	_hearth = h
	Kit.solid(self, Vector3(SHELF_WIDE, 0.11, SHELF_DEEP), Vector3(0, SHELF - 0.055, -DEEP - SHELF_DEEP * 0.5), &"wood", Mats.color("oak", Color(0.60, 0.50, 0.42))).name = "Mantel"


## Darker clay at the arrises, a soft smoke stain above the opening, and a
## little irregularity in the bottom courses. Use the existing bevel vertices.
func _firing(buf: Kit.Buf) -> void:
	for i in buf.v.size():
		var p := buf.v[i]
		if p.y <= HEARTH or p.y > 1.35 or p.z > -DEEP + 0.009: continue
		var edge := 1.0 - absf(buf.n[i].z)
		var speckle := sin(73.0 * p.x + 53.0 * p.y) * cos(29.0 * p.x - 123.0 * p.y)
		var plume := 1.0 - smoothstep(0.22, 0.52, absf(p.x) + 0.029 * speckle)
		plume *= smoothstep(0.35, 0.65, p.y) * (1.0 - smoothstep(0.68, 1.16, p.y))
		var patina := 0.11 * edge + 0.035 * speckle
		buf.c[i] *= Color(1.0 - patina, 1.0 - patina, 1.0 - patina).lerp(Color(0.54, 0.60, 0.64), plume)
		p.y += 0.00125 * speckle * (1.0 - smoothstep(1.05, 1.35, p.y))
		buf.v[i] = p


## A shouldered oak knee, bedded on a wall plate and pinned through the beam.
func _corbel(k: LivingKit, x: float, oak: Material) -> void:
	var base := SHELF - 0.115 - 0.174
	var side := Kit.put(x, base, -DEEP - 0.010, 90)
	k.box(Vector3(0.099, 0.192, 0.020), Vector3(x, base + 0.078, -DEEP - 0.006), oak, 0.003)
	k.extrude([[0, 0], [0.031, 0], [0.034, 0.010], [0.032, 0.014], [0.044, 0.019],
		[0.054, 0.029], [0.061, 0.047], [0.068, 0.077], [0.079, 0.099],
		[0.096, 0.118], [0.118, 0.133], [0.147, 0.141], [0.165, 0.142],
		[0.169, 0.154], [0, 0.154]], 0.075, side, oak, 0.0025)
	k.box(Vector3(0.195, 0.024, 0.098), side * Kit.put(0.095, 0.164, 0), oak, 0.002)
	k.quiet = true
	k.tint = Color(0.64, 0.55, 0.48)
	k.box(Vector3(0.177, 0.007, 0.088), side * Kit.put(0.087, 0.151, 0), oak, 0.001)
	for s: float in [-1.0, 1.0]:
		k.lathe([[0.008, 0], [0.007, 0.001], [0, 0.001]], side * Kit.put(0.035, 0.115, s * 0.0375, 0, s * 90.0), oak, 0, 12)
	k.lathe([[0.011, 0], [0.011, 0.008], [0.009, 0.010], [0, 0.010]],
		Kit.put(x, SHELF - 0.061, -DEEP - SHELF_DEEP + 0.001, 0, -90), oak, 0, 14)
	k.tint = Color.WHITE
	k.quiet = false


## An upright face seen from the front, from the left lower to the right lower corner.
func _face(k: Kit, a: Vector3, b: Vector3, top: float, mat: Material) -> void:
	k.quad(Vector3(a.x, top, a.z), Vector3(b.x, top, b.z), b, a, mat)


func _lay(k: Kit, rng: RandomNumberGenerator, clay: Material, x0: float, x1: float, y: float, deep: float, row: int) -> void:
	var gaps := [[x0, x1]]
	if y < OPEN.y: gaps = [[x0, minf(x1, -OPEN.x * 0.5)], [maxf(x0, OPEN.x * 0.5), x1]]
	elif y < OPEN.y + ROW * 3.0: gaps = [[x0, minf(x1, -OPEN.x * 0.5 - JOINT)], [maxf(x0, OPEN.x * 0.5 + JOINT), x1]]
	for g: Array in gaps:
		if g[1] - g[0] < 0.02: continue
		var mid: float = (g[0] + g[1]) * 0.5
		k.tint = _clay_color(rng, mid, y)
		var t := Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.012, 0.012), rng.randf_range(-0.006, 0.006), rng.randf_range(-0.005, 0.005))), Vector3(mid, y + rng.randf_range(-0.0008, 0.0008), -DEEP + deep * 0.5 + rng.randf_range(-0.0022, 0.0022)))
		k.box(Vector3(g[1] - g[0], BRICK.y, deep), t, clay, 0.005)


## Every brick was burnt differently, and smoke has blackened the ones above the fire.
func _clay_color(rng: RandomNumberGenerator, x: float, y: float) -> Color:
	var c := Color(0.72, 0.55, 0.47).lerp(Color(0.55, 0.45, 0.42), rng.randf())
	var r := rng.randf()
	if r < 0.13: c = Color(0.40, 0.36, 0.36)
	elif r < 0.26: c = Color(0.88, 0.77, 0.67)
	var soot := smoothstep(1.25, 0.70, y) * smoothstep(0.62, 0.15, absf(x)) * smoothstep(0.55, 0.70, y)
	var v := (1.0 - 0.38 * soot) * rng.randf_range(0.88, 1.10)
	return Color(c.r * v, c.g * v, c.b * v)


## Black with soot, narrower at the back, and its back wall leans forward.
func _firebox(k: Kit) -> void:
	if _soot == null:
		_soot = ShaderMaterial.new()
		_soot.shader = load("res://shaders/house/living_soot.gdshader")
		var t := TexBaker.get_set(&"brick")
		_soot.set_shader_parameter("tex_col", t.albedo)
		_soot.set_shader_parameter("tex_relief", t.relief)
		_soot.set_shader_parameter("tile", t.tile)
		_soot.set_shader_parameter("gain", t.gain)
	var soot := _soot
	var o := OPEN * Vector2(0.5, 1.0)
	var f := -DEEP + 0.004
	var b := -0.05
	var a0 := Vector3(-o.x, HEARTH, f)
	var a1 := Vector3(o.x, HEARTH, f)
	var c0 := Vector3(-0.27, HEARTH, b)
	var c1 := Vector3(0.27, HEARTH, b)
	var up := Vector3(0, 0.80, 0)
	var lean := Vector3(0, 0, -0.10)
	k.quad(c1 + up + lean, c0 + up + lean, c0, c1, soot)
	k.quad(a1 + up, c1 + up + lean, c1, a1, soot)
	k.quad(c0 + up + lean, a0 + up, a0, c0, soot)
	k.quad(c1, c0, a0, a1, soot)
	for s: float in [-1.0, 1.0]: k.quad(Vector3(s * o.x, o.y + 0.15, f if s > 0 else f + 0.10), Vector3(s * o.x, o.y + 0.15, f + 0.10 if s > 0 else f), Vector3(s * o.x, 0, f + 0.10 if s > 0 else f), Vector3(s * o.x, 0, f if s > 0 else f + 0.10), soot)


# =====================================================================  the fire
func _fire() -> void:
	_coal = ShaderMaterial.new()
	_coal.shader = load("res://shaders/house/living_ember.gdshader")
	_flames = ShaderMaterial.new()
	_flames.shader = load("res://shaders/house/living_flame.gdshader")
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var z := -0.235
	var iron := Kit.new()
	var black := Mats.of("black_metal")
	for i in 7: iron.box(Vector3(0.014, 0.014, 0.25), Vector3((i - 3) * 0.066, HEARTH + 0.075, z), black, 0.002)
	for s: float in [-1.0, 1.0]:
		iron.box(Vector3(0.42, 0.014, 0.014), Vector3(0, HEARTH + 0.062, z + s * 0.095), black, 0.002)
		for t: float in [-1.0, 1.0]: iron.rod(Vector3(s * 0.185, HEARTH + 0.062, z + t * 0.095), Vector3(s * 0.195, HEARTH, z + t * 0.105), 0.008, black)
		# fire dogs with round heads
		iron.tube([Vector3(s * 0.215, HEARTH, z - 0.13), Vector3(s * 0.215, HEARTH + 0.05, z - 0.125), Vector3(s * 0.215, HEARTH + 0.17, z - 0.125)], [0.012, 0.008, 0.008], Kit.HERE, black)
		iron.sphere(0.019, Vector3(s * 0.215, HEARTH + 0.185, z - 0.125), black, 14)
	iron.build(self, "Grate")
	var k := Kit.new()
	# a heap of ash that runs out flat, and broken coals on it, hot in the middle
	var bend := FastNoiseLite.new()
	bend.frequency = 2.0
	k.tint = Color(0.55, 1.0, 0)
	k.sheet(40, 24, func(u: float, v: float) -> Vector3:
		var p := Vector2((u - 0.5) * 0.62, (v - 0.5) * 0.36)
		var far := Vector2(p.x / 0.29, p.y / 0.165).length() + 0.22 * bend.get_noise_2d(p.x * 9.0, p.y * 9.0)
		return Vector3(p.x, HEARTH - 0.004 + 0.040 * smoothstep(1.0, 0.1, far) * (0.8 + 0.5 * bend.get_noise_2d(p.x * 24.0, p.y * 24.0 + 7.0)), z + p.y), Kit.HERE, _coal, Vector2(0.62, 0.36))
	for i in 95:
		var p := Vector2(rng.randfn(0.0, 0.095), rng.randfn(0.0, 0.052))
		var near := exp(-p.length_squared() / 0.012)
		k.tint = Color(clampf(0.25 + 1.0 * near, 0, 1), rng.randf_range(0.2, 0.9), 0)
		var s := rng.randf_range(0.007, 0.019) * (0.7 + 0.5 * near)
		k.box(Vector3(s * 2.2, s * rng.randf_range(1.1, 1.6), s * rng.randf_range(1.3, 1.9)), Kit.put(p.x, HEARTH + 0.006 + 0.034 * near + rng.randf_range(0.0, 0.014) * near, z + p.y, rng.randf() * 360.0, rng.randf_range(-35, 35), rng.randf_range(-30, 30)), _coal, s * 0.42)
	# logs, one on top of the two others
	for l: Array in [[Vector3(-0.20, 0.118, 0.055), Vector3(0.205, 0.126, 0.040), 0.040, 0.85], [Vector3(-0.195, 0.124, -0.045), Vector3(0.21, 0.116, -0.060), 0.036, 0.95], [Vector3(-0.155, 0.190, 0.045), Vector3(0.17, 0.200, -0.040), 0.038, 0.62], [Vector3(0.02, 0.235, 0.055), Vector3(0.145, 0.262, -0.075), 0.023, 0.45]]:
		var pts := []
		var rad := []
		for i in 12:
			var f := i / 11.0
			var p: Vector3 = (l[0] as Vector3).lerp(l[1], f)
			pts.append(p + Vector3(0, HEARTH - 0.05 + 0.008 * bend.get_noise_2d(f * 1.5, l[2] * 90.0), z + 0.010 * bend.get_noise_2d(f * 1.5, l[2] * 50.0)))
			rad.append(l[2] * (1.0 + 0.16 * bend.get_noise_2d(f * 5.0, l[2] * 300.0)) * (0.94 if i in [0, 11] else 1.0))
		k.tint = Color(l[3], 0.80, 0)
		k.tube(pts, rad, Kit.HERE, _coal, false, 1, 20)
	k.build(self, "Logs")
	_tongues = _cards(rng, z)
	add_child(_tongues)
	World.light.add_lamp(&"fire", self, Color(1.0, 0.60, 0.29), 1.15, 6.0, Vector3(0, 0.33, -0.31))
	World.light.switch(&"fire", true)
	(World.light.lamps[&"fire"].light as Light3D).shadow_blur = 3.2          # flames are wide


## Upright cards for the flames. The shader turns them to the eye.
func _cards(rng: RandomNumberGenerator, z: float) -> MeshInstance3D:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var mid := PackedFloat32Array()
	var tri := PackedInt32Array()
	var id := 0.0
	for c: Array in [[-0.115, 0.115, 0.040, 0.42], [0.045, 0.110, 0.055, 0.52], [0.140, 0.125, 0.030, 0.36], [-0.045, 0.165, -0.005, 0.50], [0.085, 0.175, -0.020, 0.40],
		[-0.135, 0.10, -0.050, 0.27], [0.010, 0.085, -0.085, 0.30], [0.120, 0.080, -0.080, 0.22], [-0.070, 0.085, -0.080, 0.20]]:
		var base := v.size()
		for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			v.append(Vector3(c[0] + (q.x - 0.5) * 0.3, HEARTH + c[1] + (1.0 - q.y) * 0.4, z + c[2]))
			uv.append(q)
			uv2.append(Vector2(id, 0))
			mid.append_array([c[0], HEARTH + c[1] - 0.05, z + c[2], c[3]])
		tri.append_array([base, base + 1, base + 2, base, base + 2, base + 3])
		id += 1.0
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = uv2
	a[Mesh.ARRAY_CUSTOM0] = mid
	a[Mesh.ARRAY_INDEX] = tri
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	m.surface_set_material(0, _flames)
	var n := MeshInstance3D.new()
	n.name = "Flames"
	n.mesh = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	return n


func _ready() -> void:
	_sound = Sfx.loop(&"fire", self)


func _process(dt: float) -> void:
	_t += dt
	if automatic and World.clock:
		var h := World.clock.hour
		for i in range(1, FIRE.size()):
			if h <= FIRE[i][0]:
				strength = remap(h, FIRE[i - 1][0], FIRE[i][0], FIRE[i - 1][1], FIRE[i][1])
				break
	# the light: slow breathing, quick flutter, and now and then a gust
	var flutter := 0.80 + 0.11 * sin(_t * 9.7 + 2.0 * sin(_t * 3.1)) + 0.07 * sin(_t * 17.3 + 1.7 * sin(_t * 5.3)) + 0.10 * sin(_t * 2.3) * sin(_t * 0.71)
	_flames.set_shader_parameter("strength", clampf(strength * 1.05 - 0.05, 0.0, 1.0))
	_tongues.visible = strength > 0.16
	_coal.set_shader_parameter("glow", 0.24 + 1.1 * strength)
	var lamp: Dictionary = World.light.lamps.get(&"fire", {})
	if not lamp.is_empty():
		var l: Light3D = lamp.light
		l.light_energy = lamp.full * maxf(strength * flutter, 0.055 + 0.012 * sin(_t * 1.3))
		var low := strength < 0.2                      # only embers: their light comes from below and in front of the logs
		var to := Vector3(0, 0.15, -0.415) if low else Vector3(0, 0.33, -0.31)
		if l.position != to: l.position = to           # not a little in every frame: every step draws its shadows again
	if strength > 0.2: _hearth.set_meta("warm", strength)
	elif _hearth.has_meta("warm"): _hearth.remove_meta("warm")
	Sfx.tune(_sound, lerpf(-30.0, -6.0, strength))


# =====================================================================  things around it
## Three knitted stockings hang from the beam.
func _stockings() -> void:
	var k := LivingKit.start("Stockings")
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	var knit := Mats.of("knit", Color.WHITE, 0.62)
	var fleece := Mats.of("terry", Color.WHITE)
	var brass := Mats.of("brass")
	k.only(knit)
	k.only(fleece)
	k.only(brass)
	var designs := [
		["....x....", ".x..x..x.", "..x.x.x..", "...xxx...", "xxxxxxxxx", "...xxx...", "..x.x.x..", ".x..x..x.", "....x...."],
		["....x....", "...xxx...", "..xxxxx..", "...xxx...", "..xxxxx..", ".xxxxxxx.", "..xxxxx..", "xxxxxxxxx", "....x...."],
		["....x....", "...xxx...", ".x..x..x.", "..x.x.x..", "xxx...xxx", "..x.x.x..", ".x..x..x.", "...xxx...", "....x...."]]
	var index := -1
	for s: Array in [[-0.36, Color(0.70, 0.12, 0.10), Color(0.95, 0.92, 0.86)], [-0.08, Color(0.90, 0.87, 0.79), Color(0.62, 0.11, 0.10)], [0.21, Color(0.20, 0.33, 0.24), Color(0.95, 0.92, 0.86)]]:
		var hang := Vector3(s[0], SHELF - 0.075, -DEEP - SHELF_DEEP - 0.030)
		k.frame = Transform3D(Basis.from_euler(Vector3(0.02, rng.randf_range(-0.25, 0.25), rng.randf_range(-0.05, 0.05))), hang)
		if k.known: continue
		index += 1
		var pull := sin(float(s[0]) * 7.0)
		# a tube of cloth along a bent line: leg, heel, foot, toe
		var line := [Vector2(0.0, -0.016), Vector2(0.001, -0.10), Vector2(0.002, -0.20), Vector2(0.006, -0.275),
			Vector2(0.030, -0.335), Vector2(0.080, -0.360), Vector2(0.130, -0.368),
			Vector2(0.160, -0.366 + pull * 0.004), Vector2(0.172, -0.365 + pull * 0.005)]
		var wide := [0.068, 0.066, 0.063, 0.063, 0.059, 0.057, 0.048, 0.031, 0.0]
		var thick := [0.024, 0.026, 0.026, 0.030, 0.031, 0.028, 0.025, 0.016, 0.0]
		k.tint = s[1]
		var body := func(u: float, v: float) -> Vector3:
			var f := v * (line.size() - 1)
			var i := mini(int(f), line.size() - 2)
			var t := f - i
			var p: Vector2 = (line[i] as Vector2).cubic_interpolate(line[i + 1], line[maxi(i - 1, 0)], line[mini(i + 2, line.size() - 1)], t)
			var d := ((line[mini(i + 1, line.size() - 1)] as Vector2) - (line[maxi(i - 1, 0)] as Vector2)).normalized().lerp(((line[mini(i + 2, line.size() - 1)] as Vector2) - (line[i] as Vector2)).normalized(), t).normalized()
			var side := Vector2(-d.y, d.x)
			var a := -TAU * u
			var w := side * cos(a) * lerpf(wide[i], wide[i + 1], t)
			var gather := 0.004 * sin(p.y * 40.0 + a * 2.0 + pull) * (1.0 - smoothstep(0.72, 1.0, v))
			return Vector3(p.x + w.x + pull * 0.009 * sin(PI * v), (p.y + w.y) * (1.0 + 0.041 * pull),
				sin(a) * lerpf(thick[i], thick[i + 1], t) + gather)
		k.sheet(22, 32, body, Kit.HERE, knit, Vector2(0.27, 0.52))
		# The heels and toes are worked in the same wool as the snow motifs.
		var buf: Kit.Buf = k._bufs[knit]
		var inverse := k.frame.affine_inverse()
		var first := buf.v.size() - 23 * 33
		for j in range(first, buf.v.size()):
			var p := inverse * buf.v[j]
			# Count across and down the knitted rows. Picking a circle in space
			# made the patch jump between triangles where the ankle bends.
			var stitch := Vector2((j - first) % 23, floorf((j - first) / 23.0))
			var heel := 1.0 - smoothstep(0.67, 1.23, ((stitch - Vector2(11, 16)) / Vector2(6.3, 2.9)).length())
			var toe := smoothstep(0.103, 0.117, p.x - (p.y + 0.37) * 0.12)
			buf.c[j] = buf.c[j].lerp(s[2], maxf(toe, heel))
		k.tint = s[2]
		k.quiet = true
		_stitches(k, body, designs[index], knit)
		k.quiet = false
		# Fold the fleece back inside the opening and round off its bottom edge.
		k.lathe([[0.066, -0.060], [0.070, -0.066], [0.076, -0.066], [0.079, -0.060],
			[0.080, -0.049], [0.078, -0.006], [0.076, 0.003], [0.073, 0.007],
			[0.065, 0.007], [0.060, 0.001], [0.060, -0.018], [0, -0.035]],
			Transform3D(Basis.from_scale(Vector3(1, 1, 0.40)), Vector3.ZERO), fleece, 0, 22)
		k.tube([Vector3(-0.060, -0.004, 0), Vector3(-0.066, 0.030, 0.004), Vector3(-0.058, 0.044, 0.010), Vector3(-0.050, 0.030, 0.004), Vector3(-0.056, -0.004, 0)], 0.0028, Kit.HERE, fleece, true, 0, 6)
		k.tint = Color.WHITE
		var eye := k.frame * Vector3(-0.058, 0.036, 0.006)
		var plate := inverse * Kit.put(eye.x, eye.y, -DEEP - SHELF_DEEP + 0.001, 0, -90)
		k.lathe([[0.011, 0], [0.011, 0.008], [0.009, 0.010], [0.005, 0.010],
			[0.004, 0.013], [0, 0.013]], plate, brass, 0, 14)
		k.tube([plate * (Vector3.UP * 0.012), Vector3(-0.058, 0.036, 0.006),
			Vector3(-0.058, 0.044, -0.006)], 0.0022, Kit.HERE, brass, true, 2, 7)
	k.place(self)


## A short run of contrasting stitches wraps the front of each stocking.
func _stitches(k: LivingKit, body: Callable, design: Array, knit: Material) -> void:
	var at := func(u: float, v: float) -> Vector3:
		return (body.call(0.25 + (u - 4.5) * 0.022, 0.191 + (v - 4.5) * 0.011) as Vector3) + Vector3.FORWARD * 0.001
	for y in design.size():
		for x in 9:
			if design[y][x] == ".": continue
			k.quad(at.call(x + 0.02, y), at.call(x + 0.98, y), at.call(x + 0.85, y + 1), at.call(x + 0.15, y + 1), knit)


## Poker, shovel and brush on an iron stand.
func _tools() -> void:
	var k := LivingKit.start("FireTools")
	k.frame = Kit.put(-0.585, HEARTH, -DEEP - 0.20)
	var iron := Mats.of("black_metal")
	var brass := Mats.of("brass", Color(0.92, 0.88, 0.80))
	k.lathe([[0.0, 0.0], [0.090, 0.0], [0.092, 0.003], [0.092, 0.007], [0.088, 0.009],
		[0.084, 0.009], [0.081, 0.007], [0.028, 0.014], [0.018, 0.018],
		[0.014, 0.023], [0.014, 0.029], [0.006, 0.031]], Kit.HERE, iron, 0, 36)
	k.rod(Vector3(0, 0.015, 0), Vector3(0, 0.60, 0), 0.0065, iron, 0)
	k.lathe([[0.0, 0.595], [0.011, 0.597], [0.008, 0.612], [0.017, 0.630], [0.010, 0.650], [0.0, 0.655]], Kit.HERE, brass, 0.001)
	for i in 3:
		var a := TAU * i / 3.0 + 0.5
		var d := Vector3(cos(a), 0, sin(a))
		k.tube([Vector3(0, 0.555, 0), d * 0.035 + Vector3(0, 0.560, 0), d * 0.056 + Vector3(0, 0.552, 0), d * 0.060 + Vector3(0, 0.566, 0)], 0.0035, Kit.HERE, iron)
		var h := d * 0.056
		k.rod(h + Vector3(0, 0.10, 0), h + Vector3(0, 0.50, 0), 0.0046, iron)
		k.lathe([[0, 0], [0.008, 0], [0.008, 0.006], [0.006, 0.008], [0.0095, 0.030],
			[0.010, 0.044], [0.008, 0.056], [0.006, 0.061], [0.006, 0.071],
			[0.0105, 0.074], [0.0105, 0.079], [0.008, 0.084], [0, 0.089]],
			h + Vector3(0, 0.485, 0), brass, 0, 12)
		match i:
			0: k.tube([h + Vector3(0, 0.12, 0), h + Vector3(0, 0.055, 0), h + d.cross(Vector3.UP) * 0.022 + Vector3(0, 0.050, 0)], [0.0046, 0.0044, 0.002], Kit.HERE, iron)
			1:
				k.sheet(8, 6, func(u: float, v: float) -> Vector3:
					return h + d.cross(Vector3.UP) * (u - 0.5) * (0.083 + 0.022 * v) + Vector3.UP * (0.135 - v * 0.105) + d * (0.021 * pow(absf(u - 0.5) * 2.0, 3.0) - 0.008),
					Kit.HERE, iron, Vector2(0.1, 0.1), 0.0018)
				k.rod(h + Vector3.UP * 0.144, h - d * 0.008 + Vector3.UP * 0.104, [0.005, 0.008], iron)
			2:
				_brush(k, h, iron, brass)
	k.place(self)
	Kit.solid(self, Vector3(0.15, 0.62, 0.15), k.frame * Kit.put(0, 0.31, 0), &"metal")


## The brass band gathers the bristles. The outer tufts spread at the ends.
func _brush(k: LivingKit, h: Vector3, iron: Material, brass: Material) -> void:
	var fibre := Mats.of("sisal", Color(0.45, 0.34, 0.24))
	k.tint = Color(0.55, 0.52, 0.49)
	k.tube([h + Vector3.UP * 0.038, h + Vector3.UP * 0.130], [0.027, 0.021], Kit.HERE, fibre, false, 1, 16)
	k.quiet = true
	for j in 22:
		var a := TAU * j / 22.0
		var d := Vector3(cos(a), 0, sin(a))
		var tip := h + d * (0.029 + 0.003 * sin(j * 1.63)) + Vector3.UP * (0.035 + 0.004 * cos(j * 2.7))
		k.tint = Color(0.75, 0.68, 0.59).lerp(Color.WHITE, 0.5 + 0.5 * sin(j * 4.5))
		k.tube([tip, tip + Vector3.UP * 0.004, h + d * 0.020 + Vector3.UP * 0.131],
			[0.0002, 0.0056, 0.0038], Kit.HERE, fibre, false, 0, 4)
	k.quiet = false
	k.tint = Color.WHITE
	k.lathe([[0.022, 0.120], [0.026, 0.120], [0.026, 0.136], [0.022, 0.140],
		[0.010, 0.143], [0.008, 0.154], [0.004, 0.154]], h, iron, 0.0, 20)
	k.lathe([[0.026, 0.124], [0.027, 0.125], [0.027, 0.130], [0.026, 0.131]], h, brass, 0, 20)


## A basket of birch wood beside the fire.
func _wood() -> void:
	var k := LivingKit.start("LogBasket")
	k.frame = Kit.put(0.585, HEARTH, -DEEP - 0.215)
	k.lathe([[0.0, 0.0], [0.135, 0.0], [0.150, 0.02], [0.168, 0.11], [0.174, 0.200], [0.166, 0.200], [0.160, 0.11], [0.142, 0.025], [0.0, 0.012]], Kit.HERE, "wicker", 0.002, 44)
	for y: float in [0.200, 0.010]:
		var ring := []
		for i in 33: ring.append(Vector3(cos(TAU * i / 32.0), 0, sin(TAU * i / 32.0)) * (0.170 if y > 0.1 else 0.140) + Vector3(0, y, 0))
		k.tube(ring, 0.0095, Kit.HERE, "wicker", false, 0, 8)
	for s: float in [-1.0, 1.0]: k.tube([Vector3(s * 0.168, 0.195, -0.045), Vector3(s * 0.185, 0.255, -0.030), Vector3(s * 0.185, 0.255, 0.030), Vector3(s * 0.168, 0.195, 0.045)], 0.0075, Kit.HERE, "wicker", true, 0, 8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 13
	for l: Array in [[-0.055, -0.050, 0.042, 5.0, -3.0], [0.030, -0.062, 0.038, -4.0, -5.0], [0.062, 0.020, 0.044, -8.0, 3.0], [-0.020, 0.040, 0.046, 3.0, 6.0], [-0.075, 0.025, 0.032, 9.0, 4.0], [0.015, -0.010, 0.030, -2.0, -4.0]]:
		log_(k, rng, Kit.put(l[0], 0.030, l[1], rng.randf() * 360.0, l[4], l[3]), l[2], rng.randf_range(0.30, 0.37), rng.randf() < 0.25)
	k.place(self)
	Kit.solid(self, Vector3(0.29, 0.23, 0.29), k.frame * Kit.put(0, 0.115, 0), &"wood", Color(0.40, 0.29, 0.18))


## A piece of firewood standing on `at`: a round one, or a split one with two flat faces.
static func log_(k: Kit, rng: RandomNumberGenerator, at: Transform3D, r: float, long: float, split: bool) -> void:
	var pale := rng.randf() < 0.5
	if not _log_bark:
		_log_bark = ShaderMaterial.new()
		_log_bark.shader = load("res://shaders/house/living_bark.gdshader")
	var bark := Mats.of("birch", Color(0.93, 0.91, 0.88), 0.76) if pale else _log_bark
	var wood := Mats.of("birch", Color(0.95, 0.83, 0.66))
	var up := Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, long * 0.5, 0))           # an outline in xy stands upright
	var arc := []
	var inner := []
	var a0 := 0.0 if not split else -0.95
	var a1 := TAU if not split else 0.95
	var n := 18 if not split else 10
	for i in n + (0 if not split else 1):
		var a := lerpf(a0, a1, i / float(n))
		var q := r * (1.0 + 0.05 * sin(a * 3.0 + r * 200.0) + 0.03 * sin(a * 7.0))
		arc.append(Vector2(cos(a), sin(a)) * q * (1.0 if not split else 1.5))
		inner.append(Vector2(cos(a), sin(a)) * (q * (1.0 if not split else 1.5) - 0.0035))
	if split:
		arc.append(Vector2(-r * 0.25, 0))
		inner.append(Vector2(-r * 0.25 - 0.004, 0))
	k.extrude(arc, long - 0.0016, at * up, bark, 0.001, true)
	k.extrude(inner, long, at * up, wood, 0.001, true)
	if k is LivingKit and not (k as LivingKit).known:
		_sawn_end(k as LivingKit, at, r, long, split, wood)


## The cut face has a small off-centre heart and drying checks across the rings.
static func _sawn_end(k: LivingKit, at: Transform3D, r: float, length: float, split: bool, wood: Material) -> void:
	var end := at * Kit.put((0.57 if split else 0.035) * r, length + 0.00035, -0.045 * r, length * 920.0)
	var scale := 0.50 if split else 0.78
	k.quiet = true
	k.tint = Color(0.61, 0.52, 0.41)
	k.lathe([[r * 0.070, 0], [0, 0]], end, wood, 0, 9)
	for f: float in [0.24, 0.48, 0.63, 0.92]:
		var radius := f * scale * r
		k.tint = Color(0.69, 0.60, 0.48).lerp(Color(0.86, 0.78, 0.64), f)
		var ring := end * Kit.put(f * r * 0.045, 0, 0)
		ring.basis = ring.basis * Basis.from_scale(Vector3(1, 1, 0.86 + f * 0.042))
		k.lathe([[radius, 0], [radius - 0.001, 0]], ring, wood, 0, 15)
	k.tint = Color(0.34, 0.25, 0.20)
	for a: float in [r * 200.0, r * 200.0 + 2.65]:
		var d := Vector3(cos(a), 0, sin(a))
		var side := d.cross(Vector3.UP)
		var start := d * (scale * r * 0.35) + Vector3.UP * 0.0003
		var tip := d * (scale * r * 1.03) + Vector3.UP * 0.0003
		k.quad(end * start, end * (tip - side * 0.0009), end * (tip + side * 0.0009), end * (start + side * 0.0002), wood)
	k.tint = Color.WHITE
	k.quiet = false
