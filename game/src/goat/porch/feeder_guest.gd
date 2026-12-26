extends Node3D
## A European robin on the outer landing rail. The origin is the top of
## the dowel between the toes, with the bird facing the grain along -Z.

const RAIL := 0.202
const FEEDER_YAW := 0.4
const CROSSING := 1.43
const NECK := Vector3(0, 0.026, -0.029)
# Height, half-width, front and back of the same section, in millimetres.
# The changing centreline blends the puffed throat into the curved nape.
const CONTOUR := [
	Vector4(-34, 0.1, -2, -1.8), Vector4(-33, 9, -16, 10), Vector4(-30, 17, -29, 21),
	Vector4(-26, 22, -37, 29), Vector4(-20, 27, -44, 36), Vector4(-13, 31, -48, 43),
	Vector4(-6, 33, -50, 47), Vector4(2, 33, -51, 48), Vector4(9, 32, -51, 43),
	Vector4(15, 30, -50, 33), Vector4(20, 27, -50.5, 20), Vector4(24, 25.5, -51, 9),
	Vector4(28, 24, -51.5, 2), Vector4(32, 22.5, -51, -2), Vector4(36, 21, -50, -6),
	Vector4(40, 18, -47, -11), Vector4(44, 14, -43, -15), Vector4(47, 9, -38, -20),
	Vector4(48.5, 5, -34, -24), Vector4(49, 0.1, -29.1, -28.9),
]
enum Place { TRAY, LEAVING, POST, RETURNING }

var _rail: Transform3D
var _post: Vector3
var _place := Place.TRAY
var _time := 0.0
var _age := 0.0
var _hop := 0.0
var _legs: MeshInstance3D
var _body := Node3D.new()
var _neck := Skeleton3D.new()
var _wings: Array[MeshInstance3D] = []
var _fold: Array[Basis] = []
var _plume := Garden.mat(&"", Color.WHITE, 0.0)


func _ready() -> void:
	name = "FeederGuest"
	var p := Garden.FEEDER
	p.y = Garden.height(p.x, p.z)
	_rail = Transform3D(Basis(Vector3.UP, FEEDER_YAW), p) * Kit.put(0, 1.435, RAIL)
	# Fifth bay along the rear fence, clear of both trees. The claws
	# settle a little way into the snow on the cap.
	var f := Garden.FENCE
	var x := f.position.x + 5.0 * f.size.x / int(f.size.x / Garden.POST_SPAN)
	_post = Vector3(x, World.house.garden.snow_level(x, f.end.y) + 1.134, f.end.y)
	_down()
	_make_body()
	for side: float in [-1.0, 1.0]:
		_make_wing(side)
	_physics_process(0.0)
	reset_physics_interpolation()


## A tiny repeating comb of overlapping barbs follows the direction of the
## feather tracts. Mipmaps soften it into a single tone from the ground.
func _down() -> void:
	var tone := Image.create(96, 96, false, Image.FORMAT_RGB8)
	var relief := Image.create(96, 96, false, Image.FORMAT_RGB8)
	tone.fill(Color("f1f1f1"))
	relief.fill(Color(0.5, 0.5, 0.84))
	var rng := RandomNumberGenerator.new()
	rng.seed = 3514
	for j in 1450:
		var x := rng.randi_range(0, 95)
		var y := rng.randi_range(0, 95)
		var value := rng.randf_range(0.72, 1.0)
		var bend := sin(TAU * (x + 2.0 * y) / 96.0) * 2.8
		var run := rng.randi_range(4, 13)
		for i in run:
			var t := i / float(run)
			var u := posmod(x + roundi(t * t * bend), 96)
			var v := (y + i) % 96
			var g := lerpf(value, 1.0, t)
			tone.set_pixel(u, v, Color(g, g, g))
			relief.set_pixel(u, v, Color(0.5 + 0.29 * (g - 0.90), 0.49 + 0.02 * t, 0.84))
	tone.generate_mipmaps()
	relief.generate_mipmaps()
	_plume.set_shader_parameter("tex_col", ImageTexture.create_from_image(tone))
	_plume.set_shader_parameter("tex_relief", ImageTexture.create_from_image(relief))
	_plume.set_shader_parameter("tile", Vector2(0.04, 0.04))
	_plume.set_shader_parameter("gain", 1.0)


func _make_body() -> void:
	var k := Kit.new()
	k.tint = Color("65412e")
	for side: float in [-1.0, 1.0]:
		var x := 0.011 * side
		k.tube([Vector3(x, 0.001, 0), Vector3(x, 0.021, 0.009), Vector3(x, 0.035, 0)],
				[0.0011, 0.0016, 0.0021], Kit.HERE, _plume, false, 0, 6)
		for i in range(-1, 3):
			var z := 0.008 if i == 2 else -0.008
			var spread := 0.0 if i == 2 else i * 0.004
			k.tube([Vector3(x, 0.001, 0), Vector3(x + spread, -0.001, z * 0.7),
					Vector3(x + spread, -0.006, z), Vector3(x + spread, -0.010, z * 0.8)],
					[0.0011, 0.00095, 0.00068, 0.00016], Kit.HERE, _plume, false, 0, 5)
	_legs = k.build(self, "Claws")
	k = Kit.new()
	k.sheet(44, CONTOUR.size() - 1, func(u: float, v: float) -> Vector3:
		var s: Vector4 = CONTOUR[roundi(v * (CONTOUR.size() - 1))]
		return Vector3(s.y * cos(TAU * u), s.x, lerpf(s.z, s.w, 0.5 + 0.5 * sin(TAU * u))) * 0.001,
		Kit.HERE, _plume, Vector2(0.16, 0.112))
	var plumage: Kit.Buf = k._bufs[_plume]
	_plumage(plumage)
	var throat := plumage.v.size()
	for i in range(-3, 4):
		k.tint = Color("4f423d").lerp(Color("8d7454"), absf(i) * 0.22)
		k.sphere(Vector3(0.0046, 0.0015, 0.036), Kit.put(i * 0.0039, -0.001 - absf(i) * 0.0007, 0.059, i * 2.1, 6), _plume, 10)
	var face := plumage.v.size()
	k.frame = Transform3D(Basis.IDENTITY, NECK)
	_make_face(k)
	# A single skin turns and extends with the head. Keep both eyes and
	# mandibles rigid, and progressively let the cheeks move the throat.
	_body.name = "Robin"
	add_child(_body)
	_body.add_child(_neck)
	_neck.add_bone("breast")
	_neck.add_bone("head")
	_neck.set_bone_parent(1, 0)
	_neck.set_bone_rest(1, k.frame)
	_neck.reset_bone_poses()
	var bind := Skin.new()
	bind.add_bind(0, Kit.HERE)
	bind.add_bind(1, k.frame.affine_inverse())
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	bones.resize(plumage.v.size() * 4)
	weights.resize(bones.size())
	for i in plumage.v.size():
		var w := 1.0 if i >= face else 0.0
		if i < throat:
			var p := plumage.v[i]
			w = smoothstep(0.0, 0.026, p.y - 0.32 * (p.z + 0.029))
		bones[4 * i + 1] = 1
		weights[4 * i] = 1.0 - w
		weights[4 * i + 1] = w
	var a := k.mesh().surface_get_arrays(0)
	a[Mesh.ARRAY_BONES] = bones
	a[Mesh.ARRAY_WEIGHTS] = weights
	var skin := ArrayMesh.new()
	skin.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	skin.surface_set_material(0, _plume)
	var bird := MeshInstance3D.new()
	bird.name = "Bib"
	bird.mesh = skin
	bird.skin = bind
	bird.extra_cull_margin = 0.03
	bird.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_neck.add_child(bird)


## Carry the orange bib over the throat and around the eyes. The slate
## margin separates it from the olive mantle and pale down of the belly.
func _plumage(b: Kit.Buf) -> void:
	for i in b.v.size():
		var p := b.v[i]
		var tuft := sin(752.0 * absf(p.x) + 485.0 * p.z + 957.0 * p.y)
		var bib := -p.z - 0.026 + 0.0017 * tuft - 0.15 * p.y
		bib -= 1.65 * maxf(0, p.y - 0.032) + 0.98 * maxf(0, -p.y - 0.011)
		var back := Color("534332").lerp(Color("80694a"), smoothstep(-0.006, 0.027, p.y))
		back = Color("e9ddbf").lerp(back, smoothstep(-0.018, 0.005, p.y))
		var border := Color("797776").lerp(Color("a49684"), 0.5 + 0.45 * tuft)
		var fire := Color("b73d12").lerp(Color("ef7b20"), smoothstep(-0.021, 0.024, p.y))
		back = back.lerp(border, smoothstep(-0.011, -0.004, bib))
		b.c[i] = back.lerp(fire, smoothstep(-0.003, 0.005, bib)) * Color.WHITE.lerp(Color("dfd2c9"), 0.4 + 0.4 * tuft)


func _make_face(k: Kit) -> void:
	for side: float in [-1.0, 1.0]:
		var eye := Vector3(side * 0.0198, 0.004, -0.009)
		var out := Vector3(0.86 * side, 0.11, -0.50)
		# A fine, warm lid sits behind the dark bead of the eye.
		k.tint = Color("79411e")
		k.sphere(0.0049, eye, _plume, 18)
		k.tint = Color("17110e")
		k.sphere(0.0043, eye + out * 0.0014, _plume, 22)
		k.tint = Color("fffaf3")
		k.sphere(0.00076, eye + out * 0.0049 + Vector3(0, 0.0015, -0.0008), _plume, 10)
	k.tint = Color("221f19")
	k.tube([Vector3(0, -0.003, -0.019), Vector3(0, -0.0025, -0.026),
			Vector3(0, -0.003, -0.035), Vector3(0, -0.005, -0.043)],
			[0.0047, 0.0032, 0.0019, 0.00015], Kit.HERE, _plume, false, 0, 12)
	k.tint = Color("362a22")
	k.tube([Vector3(0, -0.006, -0.019), Vector3(0, -0.0058, -0.027),
			Vector3(0, -0.005, -0.042)], [0.003, 0.0019, 0.00022], Kit.HERE, _plume, false, 0, 10)


func _make_wing(side: float) -> void:
	var k := Kit.new()
	k.frame = Transform3D(Basis.from_scale(Vector3(side, 1, 1)), Vector3.ZERO)
	# The shoulder rolls out of the mantle. In the folded pose local Y
	# faces outwards and the long axis draws in towards the tail.
	k.tint = Color("776149")
	k.sheet(16, 11, func(u: float, v: float) -> Vector3:
		var bow := maxf(0.001, sin(PI * v))
		var span := 0.5 - 0.5 * cos(PI * v)
		var crown := 0.018 * bow * (1.27 - 0.54 * span)
		return Vector3(-0.012 + 0.071 * span, -0.001 + cos(TAU * u) * crown,
				0.002 * span - 0.018 * bow * sin(TAU * u)), Kit.HERE, _plume, Vector2(0.11, 0.071))
	# Rounded fan, with the longest primaries just behind the leading edge.
	for i in 8:
		var t := i / 7.0
		var reach := 0.084 - 0.036 * (t - 0.22) * (t - 0.22) - 0.009 * t
		var root := Vector3(0.014, 0.002, -0.009 + 0.017 * t)
		var tip := Vector3(reach, 0.003 + 0.004 * sin(PI * t), -0.009 + 0.023 * t)
		_feather(k, root, tip, 0.0049, 0.006, Color("43392f").lerp(Color("735b43"), t))
	# Staggered coverts start under the shoulder and arc over the quills.
	for row in 2:
		for i in 6:
			var t := (i + 0.42 * row) / 5.42
			var arch := sin(PI * t)
			var root := Vector3(0.009 - 0.009 * row, 0.003, -0.008 + 0.016 * t)
			var reach := 0.047 + 0.009 * arch - 0.016 * row - 0.006 * t
			var tip := Vector3(reach, 0.006 + 0.005 * arch + 0.004 * row, -0.011 + 0.025 * t)
			var tone := Color("644e37").lerp(Color("887252"), 0.45 + 0.28 * cos(13.0 * t + row))
			_feather(k, root, tip, 0.0055, 0.005 + 0.004 * arch, tone)
	_wings.append(k.build(_body, "Left" if side < 0 else "Right", Kit.put(side * 0.021, 0.006, -0.014)))
	var tuck := Basis(Vector3.UP, -side * 0.155) * Basis(Vector3.RIGHT, 0.14)
	_fold.append(tuck * Basis(Vector3.BACK, -side * PI * 0.5) * Basis(Vector3.UP, -side * PI * 0.5))


func _feather(k: Kit, root: Vector3, tip: Vector3, width: float, arch: float, colour: Color) -> void:
	# Spend the final three sections on the short curved end of the vane.
	const SECTIONS := [0.0, 0.12, 0.34, 0.60, 0.80, 0.94, 0.99, 1.0]
	k.tint = colour
	k.sheet(6, 7, func(u: float, v: float) -> Vector3:
		var s: float = SECTIONS[roundi(7.0 * v)]
		var p := root.lerp(tip, s)
		var a := TAU * u
		var cap := maxf(0.0, (s - 0.86) / 0.14)
		var taper := (1.0 - 0.18 * s) * sqrt(maxf(0.0001, 1.0 - cap * cap))
		p.z += 0.002 * sin(PI * s) - width * taper * sin(a)
		p.y += arch * sin(PI * s) + 0.00145 * taper * cos(a)
		return p, Kit.HERE, _plume, Vector2(width * 4, root.distance_to(tip)))
	var buf: Kit.Buf = k._bufs[_plume]
	var start := buf.c.size() - 7 * SECTIONS.size()
	for i in range(start, buf.c.size()):
		var q := i - start
		var edge := 0.13 if q % 7 == 2 else 0.0
		buf.c[i] = colour.lerp(Color("dbb988"), edge + 0.13 * smoothstep(29, 54, q))


func _physics_process(dt: float) -> void:
	var day := World.clock.hour >= 6.5 and World.clock.hour < 17.0
	if day != visible:
		visible = day
		_place = Place.TRAY
		_time = 0.0
	if not day: return
	_age += dt
	_time += dt
	var d := World.cat.global_position - _rail.origin if World.cat else Vector3.INF
	var near := d.x * d.x + d.z * d.z
	if _place == Place.TRAY and near < 1.38 * 1.38:
		_place = Place.LEAVING
		_time = 0.0
	elif _place == Place.POST and near > 2.0 * 2.0 and _time > 2.3:
		_place = Place.RETURNING
		_hop = -0.034
		_time = 0.0
	if _place == Place.LEAVING or _place == Place.RETURNING:
		_fly()
		return
	var peck := 0.0
	var height := 0.0
	if _place == Place.TRAY:
		var cycle := fmod(_time, 6.2)
		var beat := fmod(cycle, 3.1)
		var leap := clampf((beat - 2.82) / 0.16, 0.0, 1.0)
		_hop = (0.034 if cycle < 3.1 else -0.034) * (2.0 * leap - 1.0)
		height = 0.112 * leap * (1.0 - leap)
		transform = _rail * Kit.put(_hop, height, 0)
		peck = 1.0 - smoothstep(0.022, 0.18, absf(beat - 1.47))
		if cycle > 3.1: peck += 1.0 - smoothstep(0.01, 0.15, absf(beat - 1.85))
	else:
		transform = Transform3D(Basis(Vector3.UP, 0.12), _post)
	var turn := clampf(4.0 * sin(4.8 * _age) + 2.0 * cos(6.5 * _age), -1.0, 1.0) * (1.0 - peck)
	_legs.transform = Kit.HERE
	_body.position = Vector3(0, 0.055 + 0.0013 * sin(8.2 * _age) - 0.006 * peck, -0.010 * peck)
	_body.rotation.x = -0.55 * peck + 0.055 * turn
	_neck.set_bone_pose_position(1, NECK + Vector3.FORWARD * 0.018 * peck)
	_neck.set_bone_pose_rotation(1, Quaternion.from_euler(Vector3(-0.49 * peck, 0.73 * turn, 0.13 * turn)))
	for i in 2: _wings[i].basis = _fold[i]


## Pivot under the eave before opening the wings. The shallow first
## stretch of the same curve lets the returning bird slip under it.
func _fly() -> void:
	var out := _place == Place.LEAVING
	var progress := minf(_time / CROSSING, 1.0)
	var t := progress if out else 1.0 - progress
	var span := smoothstep(0.0, 1.0, t)
	var p := (_rail * Vector3(_hop, 0, 0)).lerp(_post, span)
	var lift := smoothstep(0.06, 0.50, t) * (1.0 - smoothstep(0.52, 1.0, t))
	var open := smoothstep(0.045, 0.116, t) * (1.0 - smoothstep(0.892, 0.982, t))
	var flap := sin(75.0 * _time)
	p.y += 1.24 * lift + 0.021 * flap * open + 0.035 * sin(PI * minf(progress * 10.0, 1.0))
	var yaw := lerpf(FEEDER_YAW, 0.12, smoothstep(0.0, 0.20, t))
	if out: yaw += PI * (smoothstep(0.0, 0.092, t) - smoothstep(0.91, 1.0, t))
	transform = Transform3D(Basis(Vector3.UP, yaw), p)
	# Rotate about the tops of the legs so the feet fold back under the belly.
	var hip := Vector3.UP * 0.035
	var tuck := Basis(Vector3.RIGHT, -1.18 * open)
	_legs.transform = Transform3D(tuck, hip - tuck * hip)
	_body.position = Vector3(0, 0.055, 0)
	_body.rotation.x = open * (-0.36 + 0.31 * cos(PI * progress))
	_neck.set_bone_pose_position(1, NECK + Vector3.FORWARD * 0.004)
	_neck.set_bone_pose_rotation(1, Quaternion(Vector3.RIGHT, -_body.rotation.x * 0.45))
	for i in 2:
		var side := 1.0 if i == 1 else -1.0
		var angle := side * (0.11 + 0.82 * flap)
		var sweep := -side * (0.24 + 0.14 * cos(75.0 * _time))
		_wings[i].basis = _fold[i].slerp(Basis(Vector3.BACK, angle) * Basis(Vector3.UP, sweep), open)
	if progress >= 1.0:
		_place = Place.POST if out else Place.TRAY
		_time = 0.0
