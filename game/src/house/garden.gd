class_name Garden
extends Node3D
## What stands outside of the windows: snow, fence, bare trees, firs, bushes, a bird feeder, neighbour houses, a street lamp, falling snow. World.house.garden.
## The back lawn is walkable from the porch. Snowfall 0..1 controls the flakes and clouds.

const GROUND := -0.38            ## the garden lies lower than the floor of the house
const FEEDER := Vector3(-1.9, GROUND, 8.6)      ## the bird feeder, in front of the big window
const SNOW_CELLS := 90
const FENCE := Rect2(-13, -13, 26.5, 28.5)
const PICKET_PITCH := 0.16
const POST_SPAN := 2.4
const WING_SIZE := Vector3(4.2, 2.8, 5.6)
const GATE_POST := 0.86
const GATE_RAIL := Vector2(1.6, -0.55)
# Root position, tree form and scale. The same placements shape the drifts.
const BARE_SPOTS := [
	[Vector3(-8.6, 0, 10.6), 0, 1.05],
	[Vector3(2.9, 0, 11.8), 1, 1.15],
	[Vector3(9.8, 0, 3.2), 0, 0.95],
	[Vector3(-10.4, 0, -1.6), 1, 1.0],
	[Vector3(-3.0, 0, -10.2), 0, 1.1],
	[Vector3(7.4, 0, 12.9), 0, 0.85],
	[Vector3(-16.5, 0, 18.5), 1, 1.4],
	[Vector3(-3.5, 0, 24.0), 0, 1.5],
	[Vector3(11.5, 0, 22.0), 1, 1.35],
	[Vector3(19.0, 0, -4.0), 0, 1.4],
	[Vector3(-20.0, 0, 3.0), 1, 1.3],
]

var snowfall := 0.10: set = set_snowfall       ## 0 none, 0.1 a few flakes from a clear sky, 0.5 soft snow, 1 thick
var _flakes: Array[GPUParticles3D] = []
var _window_mat: ShaderMaterial
var _rng := RandomNumberGenerator.new()
var snow_axis := PackedFloat32Array()


func _ready() -> void:
	name = "Garden"
	_outside_view()
	_rng.seed = 2112
	for n in SNOW_CELLS + 1:
		snow_axis.append(_snow_axis((n / float(SNOW_CELLS) - 0.5) * 2.0))
	var ground := _snow_cover(snow_axis)
	_fence(snow_axis)
	_trees()
	_bushes()
	_feeder()
	_roof()
	_neighbours(ground, snow_axis)
	_far_woods()
	_street_lamp()
	_snow_in_the_air()
	set_snowfall(snowfall)
	Bus.hour_passed.connect(func(_h: int, _d: int) -> void: _evening())
	_evening()


## Almost every room lies inside the camera frustum when looking back at
## the house. Reuse Shell's inset wall boxes before they join RoomShadows.
## Leave every opening clear, including the glazing in the front door.
## VisibleRooms enables the viewport once for both sides of the wall.
func _outside_view() -> void:
	var shell := get_node_or_null(^"../Shade") as MeshInstance3D
	if not shell or not shell.mesh or DisplayServer.get_name() == "headless": return
	var faces := shell.mesh.surface_get_arrays(0)
	var walls := ArrayOccluder3D.new()
	walls.set_arrays(faces[Mesh.ARRAY_VERTEX], faces[Mesh.ARRAY_INDEX])
	var blocker := OccluderInstance3D.new()
	blocker.occluder = walls
	add_child(blocker)
	# From a cat's height the bottom panel blocks most of the entry.
	# Stay inside the timber below Door's lock rail and follow its hinge.
	var door := World.house.doors.get(&"front") as Door
	if door:
		var panel := QuadOccluder3D.new()
		panel.size = Vector2(door.wide - 0.02, 0.92)
		var leaf := OccluderInstance3D.new()
		leaf.occluder = panel
		leaf.position = door.pose_at(0.0).affine_inverse() * door.place(door.wide * 0.5, 0.0)
		leaf.position.y = Door.GAP + 0.48
		door.add_child(leaf)


enum Foliage { NONE, FIR, SHRUB }


static func mat(tex: StringName, tint := Color.WHITE, snow := 1.0, scale := 1.0, two_sided := false, foliage := Foliage.NONE) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/house/outdoor.gdshader")
	if two_sided or foliage != Foliage.NONE:
		var s := Shader.new()
		# Only the fir material cuts notches out of its silhouette. Keep
		# early depth testing for the rest of the garden, including far woods.
		var define := ""
		if foliage == Foliage.FIR: define = "#define FIR_NEEDLES\n"
		if foliage == Foliage.SHRUB: define = "#define SHRUB_LEAVES\n"
		s.code = m.shader.code.replace("render_mode diffuse_lambert", define + "render_mode cull_disabled, diffuse_lambert")
		m.shader = s
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("snow", snow)
	if tex != &"":
		var t := TexBaker.get_set(tex)
		m.set_shader_parameter("tex_col", t.albedo)
		m.set_shader_parameter("tex_relief", t.relief)
		m.set_shader_parameter("tile", t.tile * scale)
		m.set_shader_parameter("gain", t.gain)
	return m


## Height of the snow at a place.
static func height(x: float, z: float) -> float:
	var b := Plan.BOUNDS.grow(Plan.OUTER)
	var d := maxf(maxf(b.position.x - x, x - b.end.x), maxf(b.position.y - z, z - b.end.y))
	var roll := 0.16 * sin(x * 0.31 + 1.3) * cos(z * 0.27) + 0.07 * sin(x * 0.9 + z * 0.7) + 0.03 * sin(x * 2.3 - z * 1.9)
	return GROUND + roll * smoothstep(0.5, 5.0, d) + 0.10 * exp(-maxf(d, 0.0) * 1.6) + 0.02 * maxf(d - 14.0, 0.0)


static func _snow_axis(a: float) -> float:
	return signf(a) * (absf(a) * 14.0 + pow(absf(a), 5.0) * 76.0)


static func _wing_centre(s: Vector3, end: float) -> Vector3:
	return Vector3(end * (s.x + WING_SIZE.x) * 0.5, 0, 0.6)


func _snow_cover(axis: PackedFloat32Array) -> ShaderMaterial:
	var k := Kit.new()
	k.shift = false
	var m := mat(&"snow", Color.WHITE, 1.0)
	m.set_shader_parameter("ground", 1.0)
	var centre := FENCE.get_center()
	var half := FENCE.size * 0.5
	m.set_shader_parameter("fence_bounds", Vector4(centre.x, centre.y, half.x, half.y))
	m.set_shader_parameter("fence_counts", Vector4(floorf(FENCE.size.x / PICKET_PITCH), floorf(FENCE.size.y / PICKET_PITCH),
			floorf(FENCE.size.x / POST_SPAN), floorf(FENCE.size.y / POST_SPAN)))
	# fine near the house, coarse far away: the grid is stretched with the distance
	var f := func(u: float, v: float) -> Vector3:
		var x := axis[roundi(u * SNOW_CELLS)]
		var z := axis[roundi(v * SNOW_CELLS)]
		return Vector3(x, height(x, z), z)
	k.sheet(SNOW_CELLS, SNOW_CELLS, f, Kit.HERE, m, Vector2(180, 180))
	for spot: Array in BARE_SPOTS:
		_root_drift(k, m, axis, spot[0], spot[2])
	var n := k.build(self, "Snow")
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


## A small bank to leeward, with a shallow shaded hollow against the bark.
## Its outer rim turns below the actual snow triangles, including on slopes.
static func _root_drift(k: Kit, m: Material, axis: PackedFloat32Array, root: Vector3, size: float) -> void:
	var buf: Kit.Buf = k._bufs[m]
	var first := buf.v.size()
	var drift := func(u: float, v: float) -> Vector3:
		var a := -TAU * u
		var side := cos(a)
		var lump := sin(3.0 * a + root.x) * 0.08 + cos(5.0 * a - root.z) * 0.045
		var r := (0.08 + v * 0.64 * (1.0 + 0.26 * side + lump)) * size
		var p := root + Vector3(side * r, 0, sin(a) * r)
		var crest := 0.078 + side * 0.032 + lump * 0.17
		var h := lerpf(0.014, crest, smoothstep(0.0, 0.32, v))
		p.y = _snow_level(axis, p) + lerpf(h, -0.012, smoothstep(0.32, 0.96, v)) * size
		return p
	k.sheet(24, 8, drift, Kit.HERE, m, Vector2(2.2, 0.64) * size)
	for i in range(first, buf.v.size()):
		var d := buf.v[i] - root
		var r := Vector2(d.x, d.z).length() / size
		buf.c[i] = Color(0.59, 0.65, 0.72).lerp(Color.WHITE, smoothstep(0.12, 0.37, r))
		# Match the underlying sheet's lighting where the two surfaces meet.
		var blend := smoothstep(0.46, 0.80, buf.uv[i].y / (size * 0.64))
		if blend <= 0.0: continue
		var p := buf.v[i]
		var x := axis.bsearch(p.x)
		var z := axis.bsearch(p.z)
		var u := inverse_lerp(axis[x - 1], axis[x], p.x)
		var v := inverse_lerp(axis[z - 1], axis[z], p.z)
		var j := (z - 1) * (SNOW_CELLS + 1) + x - 1
		var a := buf.n[j].lerp(buf.n[j + 1], u)
		j += SNOW_CELLS + 1
		var b := buf.n[j].lerp(buf.n[j + 1], u)
		buf.n[i] = buf.n[i].lerp(a.lerp(b, v), blend).normalized()


func _fence(axis: PackedFloat32Array) -> void:
	var k := Kit.new()
	var oak := mat(&"oak", Color(0.65, 0.68, 0.73), 0.16)
	oak.set_shader_parameter("fence_oak", true)
	# Set out the two cut nails from the rail line. The extra buried wood
	# takes up the uneven snow between posts without moving the nail holes.
	k.extrude([[-0.045, -0.079], [0.045, -0.079], [0.045, 1.02], [0.0, 1.10], [-0.045, 1.02]], 0.024, Kit.HERE, oak, 0.003, true)
	var stock: Kit.Buf = k._bufs[oak]
	var faces := PackedVector3Array()
	for t in stock.tri:
		if stock.v[int(t.x)].y > 0.0 or stock.v[int(t.y)].y > 0.0 or stock.v[int(t.z)].y > 0.0:
			faces.append(t)
	stock.tri = faces
	for i in stock.v.size():
		var v := stock.v[i]
		if v.y < 0.05: stock.c[i] = Color("9ba4b0")
		elif absf(v.x) > 0.043: stock.c[i] = Color("f0f2ff")
		else: stock.c[i] = Color("e2e6ed")
	# Fence oak uses vertex alpha to distinguish cut nails (00), forged
	# hardware (66) and timber (ff) without an extra surface.
	k.tint = Color("444d6300")
	for y: float in [0.344, 0.862]:
		var x := 0.005 if y > 0.5 else -0.003
		k.quad(Vector3(x - 0.005, y + 0.004, 0.0123), Vector3(x + 0.004, y + 0.006, 0.0123),
				Vector3(x + 0.006, y - 0.004, 0.0131), Vector3(x - 0.004, y - 0.005, 0.0131), oak)
	# Separate the two instanced surfaces so the wind can strip some caps
	# entirely. The boards, caps and rail assembly still take three draws.
	var boards := Kit.spread(self, "Fence", k.mesh(), []).multimesh
	boards.use_colors = true
	boards.instance_count = 2 * (int(FENCE.size.x / PICKET_PITCH) + int(FENCE.size.y / PICKET_PITCH))
	var caps := []
	var rails := Kit.new()
	var wood := mat(&"oak", Color(0.54, 0.57, 0.62), 1.0)
	wood.set_shader_parameter("fence_oak", true)
	var wear := RandomNumberGenerator.new()
	wear.seed = 614
	var nw := Vector3(FENCE.position.x, 0, FENCE.position.y)
	var ne := Vector3(FENCE.end.x, 0, FENCE.position.y)
	var sw := Vector3(FENCE.position.x, 0, FENCE.end.y)
	var se := Vector3(FENCE.end.x, 0, FENCE.end.y)
	var index := 0
	for side: Array in [[sw, se], [nw, sw], [se, ne], [ne, nw]]:
		var a: Vector3 = side[0]
		var b: Vector3 = side[1]
		var facing := Basis(Vector3.UP, atan2(a.z - b.z, b.x - a.x))
		var n := int(a.distance_to(b) / PICKET_PITCH)
		var m := int(a.distance_to(b) / POST_SPAN)
		for j in m:
			var p := a.lerp(b, j / float(m))
			var q := a.lerp(b, (j + 1.0) / m)
			p.y = _snow_level(axis, p)
			q.y = _snow_level(axis, q)
			rails.frame = Transform3D(facing, p)
			_fence_bay(rails, wood, p.distance_to(q), q.y - p.y, -0.009)
			# Distribute the original board count between posts, leaving
			# clearance on each end even when the stock leans a little.
			var count := roundi(n * (j + 1.0) / m) - roundi(n * j / float(m))
			for i in count:
				var base := p.lerp(q, (i + 1.0) / (count + 1.0))
				var top := base.y + 1.04 + wear.randf_range(-0.016, 0.016)
				base.y -= 0.065
				# One draw from the shared stream per picket, as before.
				var lean := _rng.randf_range(-0.03, 0.03) * 0.53
				var size := Vector3(wear.randf_range(0.96, 1.04), (top - base.y) / 1.10, 1.0)
				var basis := facing * Basis(Vector3.BACK, lean)
				var reverse := wear.randf() < 0.5
				var board := Transform3D(basis.scaled_local(size), base)
				boards.set_instance_transform(index, board)
				var tone := Color("dadadd").lerp(Color.WHITE, wear.randf())
				boards.set_instance_color(index, tone * (Color("e7edf9") if reverse else Color("fff7ea")))
				var cover := clampf(0.54 + sin(index * 0.61) * 0.29 + wear.randf_range(-0.45, 0.45), 0.0, 1.0)
				if cover > 0.22:
					var extent := 0.52 + cover * 0.54
					var pad := Basis.from_scale(Vector3(extent, extent, 0.73 + 0.36 * cover))
					if reverse: pad = Basis(Vector3.UP, PI) * pad
					caps.append(board * Transform3D(pad, Vector3.UP * 1.10))
				index += 1
	Kit.spread(self, "PicketSnow", _picket_snow(), caps)
	rails.build(self, "Rails")


## A shallow ridge over the point, trailing farther down one shoulder.
## Each section gives the position across the tip, height and half depth.
static func _picket_snow() -> Mesh:
	var k := Kit.new()
	var ridge := [
		Vector3(-0.029, -0.072, 0.006), Vector3(-0.034, -0.044, 0.015),
		Vector3(-0.014, -0.001, 0.017), Vector3(0.003, 0.015, 0.019),
		Vector3(0.017, -0.005, 0.018), Vector3(0.042, -0.058, 0.015),
		Vector3(0.035, -0.086, 0.006),
	]
	var cap := func(u: float, v: float) -> Vector3:
		var i := roundi(u * 6)
		var p: Vector3 = ridge[i]
		var z := 2.0 * v - 1.0
		if i == 0 or i == 6: return Vector3(p.x, p.y, z * p.z)
		if absf(z) > 0.9:
			# Tuck both edges inside the two sloping faces, even at the smallest scale.
			var x := p.x * 0.75
			return Vector3(x, -0.012 - absf(x) * 0.08 / 0.045, z * 0.007)
		return Vector3(p.x + 0.002 * z, p.y - 0.018 * absf(z), 2.0 * z * p.z)
	k.sheet(6, 4, cap, Kit.HERE, mat(&"", Color("d9e1ed"), 1.0))
	return k.mesh()


## Keep the arrises continuous past the rails. A damp band at the snow
## line fades into the finish at the shoulder of the post.
static func _post_stock(k: Kit, wood: Material, base: Vector3, radius: float, top: float, foot: float, colour: Color) -> void:
	var r := radius
	var a := r - 0.005
	var outline := PackedVector2Array([Vector2(0, -r), Vector2(a, -r), Vector2(r, -a),
			Vector2(r, a), Vector2(a, r), Vector2(-a, r), Vector2(-r, a), Vector2(-r, -a),
			Vector2(-a, -r), Vector2(0, -r)])
	k.tint = colour
	k.sheet(2, 9, func(u: float, v: float) -> Vector3:
		var p := outline[roundi(v * 9)]
		var y := top if u == 0.0 else (foot if u == 1.0 else 0.18)
		return Vector3(p.x, y, p.y), base, wood, Vector2(top - foot, 8.0 * r))
	var buf: Kit.Buf = k._bufs[wood]
	for i in range(buf.c.size() - 30, buf.c.size(), 3):
		buf.uv[i + 1].x += (top + foot) * 0.5 - 0.18
		buf.c[i + 1] = colour * Color("e6e7e9")
		buf.c[i + 2] = colour * Color("798393")


## Each bay owns its starting post, including at the four corners. Side
## fences beside the porch have their pickets offset outwards by 12 mm.
static func _fence_bay(k: Kit, wood: Material, length: float, rise: float, back := 0.002) -> void:
	var phase := k.frame.origin.x * 3.73 + k.frame.origin.z * 5.43
	_post_stock(k, wood, Vector3.ZERO, 0.064, 1.053, -0.135, Color.WHITE)
	# The cap is rebated into a narrow neck. Water drips off the skirt.
	var rim := [Vector3(-0.064, 0, 0.064), Vector3(0.064, 0, 0.064),
			Vector3(0.064, 0, -0.064), Vector3(-0.064, 0, -0.064)]
	k.tint = Color("f1ebe6")
	k.trim([[-0.006, 1.042], [0.005, 1.047], [0.005, 1.061], [0.013, 1.066],
			[0.013, 1.101], [0.007, 1.107]], rim, Vector3.UP, wood, true, 0.0)
	var buf: Kit.Buf = k._bufs[wood]
	for j in range(buf.v.size() - 48, buf.v.size(), 12):
		for i in 6: buf.c[j + i] = Color("aa9f9a")
	k.tint = Color.WHITE
	k.quad(Vector3(-0.071, 1.107, -0.071), Vector3(0.071, 1.107, -0.071),
			Vector3(0.071, 1.107, 0.071), Vector3(-0.071, 1.107, 0.071), wood)
	k.sheet(4, 4, func(u: float, v: float) -> Vector3:
		var x := u * 2.0 - 1.0
		var z := v * 2.0 - 1.0
		var drift := pow((1.0 - x * x) * (1.0 - z * z), 0.64)
		drift *= 1.0 + 0.38 * x * sin(phase) + 0.22 * z * cos(phase * 0.7)
		return Vector3(x * (0.071 - 0.004 * z * z), 1.102 + (0.036 + 0.007 * cos(phase)) * drift,
				z * (0.071 - 0.004 * x * x)), Kit.HERE, wood)
	var pitch := Basis(Vector3.BACK, asin(rise / length))
	for h: float in [0.28, 0.80]:
		var at := Transform3D(pitch, pitch.x * length * 0.5 + Vector3(0, h, (back - 0.056) * 0.5))
		k.box(Vector3(length, 0.082, 0.056 + back), at, wood, 0.0)
		k.sheet(4, 2, func(u: float, v: float) -> Vector3:
			var dust := 0.014 + 0.007 * sin(phase + 11.0 * u + h * 7.0)
			return Vector3((u - 0.5) * length, 0.038 + dust * sin(PI * v), (v - 0.5) * (0.055 + back)),
			at, wood)
		# Folded iron strap and a square washer behind the through bolt.
		k.tint = Color("6a748466")
		k.trim([[-0.002, -0.021], [0.004, -0.021], [0.004, 0.021], [-0.002, 0.021]],
				[Vector3(0.064, h, -0.034), Vector3(0.064, h, -0.064),
				Vector3(-0.064, h, -0.064), Vector3(-0.064, h, -0.034)], Vector3.UP, wood, false, 0.0)
		k.tint = Color("3a3c4566")
		k.quad(Vector3(0, h + 0.019, -0.069), Vector3(-0.019, h, -0.069),
				Vector3(0, h - 0.019, -0.069), Vector3(0.019, h, -0.069), wood)
		k.tint = Color("96908766")
		k.lathe([[0.011, -0.002], [0.011, 0.005], [0, 0.006]],
				Kit.put(0, h, -0.068, 0, -90), wood, 0.0, 6)
		k.tint = Color.WHITE


# =====================================================================  trees
func _trees() -> void:
	# Finer plates, with less relief on the narrow stems.
	var bark := mat(&"bark", Color(0.82, 0.81, 0.80), 0.82, 0.42)
	bark.set_shader_parameter("tree_bark", true)
	bark.set_shader_parameter("gain", float(bark.get_shader_parameter("gain")) * 2.4)
	# New wood must not change the placement of trees or the rest of the yard.
	var shoots := RandomNumberGenerator.new()
	shoots.seed = 1739
	var kinds: Array[Mesh] = []
	var shadows: Array[Mesh] = []
	for i in 2:
		var k := Kit.new()
		var shade := Kit.new()
		var leader := Vector3(_rng.randf_range(-0.08, 0.08), 1, _rng.randf_range(-0.08, 0.08)).normalized()
		_branch(k, bark, Vector3.ZERO, leader, 2.1, 0.125 + 0.02 * i, 0, [], [], shoots, shade)
		kinds.append(k.mesh())
		shadows.append(shade.mesh())
	var spots := [[], []]
	for s: Array in BARE_SPOTS:
		var p: Vector3 = s[0]
		p.y = height(p.x, p.z) - 0.05
		spots[s[1]].append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * float(s[2])), p))
	for i in 2:
		Kit.spread(self, "BareTree%d" % i, kinds[i], spots[i], false)
		var caster := Kit.spread(self, "BoughShade%d" % i, shadows[i], spots[i])
		caster.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	# firs, with snow on their arms: two for the garden, a simpler one for the distance
	var fir: Array[Mesh] = []
	for detail: Array in [[150, 6], [135, 6], [78, 4]]:
		var k := Kit.new()
		_fir(k, detail[0], detail[1])
		fir.append(k.mesh())
	var firs := [[], [], []]
	for s: Array in [[Vector3(-11.4, 0, 13.4), 1.0], [Vector3(11.6, 0, 8.6), 1.15], [Vector3(-7.6, 0, 19.5), 1.5], [Vector3(6.0, 0, 20.5), 1.7], [Vector3(-12.6, 0, -8.6), 1.2], [Vector3(10.8, 0, -8.0), 1.3], [Vector3(-1.0, 0, -17.0), 1.5],
			# The outer crowns must clear the rotated walls, wings and overhanging snow.
			[Vector3(-22.0, 0, 25.0), 2.0], [Vector3(-25.5, 0, 31.2), 2.3], [Vector3(1.1, 0, 29.8), 2.1], [Vector3(15.0, 0, 29.0), 2.4], [Vector3(24.5, 0, 16.1), 2.2], [Vector3(-21.6, 0, 11.2), 2.3], [Vector3(22.0, 0, -10.2), 2.0], [Vector3(-24.0, 0, -12.0), 2.2], [Vector3(8.0, 0, -22.0), 2.1], [Vector3(-12.0, 0, -22.0), 1.9]]:
		var p: Vector3 = s[0]
		p.y = height(p.x, p.z) - 0.1
		# Only the two trees on the playable side of the house need
		# three-way shoots. Use the lighter mesh beyond the fence.
		var batch := 2
		if p.z > Plan.BOUNDS.end.y and FENCE.has_point(Vector2(p.x, p.z)):
			batch = 0 if p.x < 0.0 else 1
		firs[batch].append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU)
				.scaled(Vector3(1, _rng.randf_range(0.95, 1.2), 1) * float(s[1])), p))
	for i in 2: Kit.spread(self, "Firs%d" % i, fir[i], firs[i])
	# The distant firs surround the whole property. Keep one colour batch,
	# but give the sun tight bounds so the nearest cascades can skip trees
	# beyond their reach. Use exactly the same needles, branches and snow.
	var distant := Kit.spread(self, "Firs2", fir[2], firs[2], false)
	var corners := {}
	for tree: Transform3D in firs[2]:
		var key := Vector2i(int(tree.origin.x > 0.0), int(tree.origin.z > 0.0))
		corners.get_or_add(key, []).append(tree)
	for group: Array in corners.values():
		var shadow := Kit.spread(distant, "FirShade", fir[2], group)
		shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY


func _branch(k: Kit, m: ShaderMaterial, from: Vector3, dir: Vector3, length: float, r: float, depth: int,
		spine: Array, widths: Array, shoots: RandomNumberGenerator, shade: Kit, parent_axis := Vector3.ZERO) -> void:
	var pts := [from]
	var rad := [r]
	var d := dir
	var p := from
	var steps := 4 if depth == 0 else 3
	for i in steps:
		var up := 0.05 if depth > 0 else 0.0
		d = (d + Vector3(_rng.randf_range(-0.16, 0.16), _rng.randf_range(-0.05, 0.10) + up, _rng.randf_range(-0.16, 0.16)) * (1.0 if depth > 0 else 0.5)).normalized()
		p += d * length / steps
		pts.append(p)
		rad.append(r * lerpf(1.0, 0.62 if depth < 4 else 0.3, (i + 1.0) / steps))
	if depth > 0:
		_crown(k, m, pts, length, r, depth, shoots)
	# The leader continues through each fork as one unbroken tube. Side
	# branches start inside the parent, swelling into a collar as they emerge.
	var new_stem := spine.is_empty()
	if depth == 0:
		spine.append_array([from - dir * 0.16, from + dir * 0.06, from + dir * 0.24])
		widths.append_array([r * 1.62, r * 1.32, r * 1.04])
		_bole(k, m, pts, dir, r)
	elif new_stem:
		if depth <= 2:
			var axis := from.direction_to(pts[1])
			spine.append_array([from - parent_axis * r, from + axis * r * 1.25])
			widths.append_array([r * 0.68, r * 1.17])
			if depth == 1:
				spine.append(from + axis * r * 2.7)
				widths.append(r * 0.98)
		else:
			spine.append(from)
			widths.append(r * 0.90)
	# The last segment must stay intact for the lateral shoot.
	for j in range(2 if depth >= 3 else 1, pts.size()):
		spine.append(pts[j])
		widths.append(rad[j])
	if depth < 5 and r >= 0.004:
		var n := 3 if depth < 2 else 2 + _rng.randi() % 2
		var turn := _rng.randf() * TAU
		for i in n:
			var at := p if i < 2 else (pts[pts.size() - 2] as Vector3).lerp(p, _rng.randf())
			var side := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized().rotated(d, turn + TAU * i / n)
			var open := _rng.randf_range(0.42, 0.85) if i > 0 else _rng.randf_range(0.15, 0.4)
			_branch(k, m, at, (d * cos(open) + side * sin(open)).normalized(), length * _rng.randf_range(0.58, 0.82),
					rad[-1] * (0.95 if i == 0 else _rng.randf_range(0.55, 0.8)), depth + 1,
					spine if i == 0 else [], widths if i == 0 else [], shoots, shade, d)
	else:
		widths[-1] = 0.0
	if new_stem:
		var sides := 10 if depth == 0 else (7 - depth if depth < 3 else 3)
		k.tube(spine, widths, Kit.HERE, m, false, 0, sides)
		if depth < 2: _bark_rings(k, m, spine, sides, r, depth == 0)
		# Twig tips are narrower than a moon shadow texel and leave rows of
		# dots across the bank. Trace only solid limbs on the same centreline.
		const CAST_RADIUS := 0.022
		if r >= CAST_RADIUS:
			var count := widths.size()
			while count > 0 and widths[count - 1] < CAST_RADIUS: count -= 1
			if count >= 2:
				shade.tube(spine.slice(0, count), widths.slice(0, count), Kit.HERE, m, false, 1, sides)


## The older wood bows out under its weight. Keep both ends of the limb
## fixed and let the younger shoots turn up towards the light at the bends.
static func _crown(k: Kit, m: Material, pts: Array, length: float, r: float, depth: int, rng: RandomNumberGenerator) -> void:
	var end: Vector3 = pts[3]
	var out := Vector3(end.x, 0, end.z).normalized()
	var side := out.cross(Vector3.UP)
	if rng.randf() < 0.5: side = -side
	var bow := (out - Vector3.UP) * rng.randf_range(0.02, 0.055)
	pts[2] += length * (bow + side * rng.randf_range(-0.035, 0.055))
	if depth < 3:
		pts[1] += length * (bow + side * rng.randf_range(0.035, 0.080))
	elif depth > 3 or rng.randf() < 0.55:
		return
	# Fine branches omit the first ring. Grow from the actual tube.
	var a: Vector3 = pts[1] if depth < 3 else (pts[0] as Vector3).lerp(pts[2], 0.50)
	var along := a.direction_to(pts[2])
	for i in (2 if depth == 1 else 1):
		var base := a.lerp(pts[2], rng.randf_range(0.64, 1.0) if i else rng.randf_range(0.0, 0.30))
		var reach := length * rng.randf_range(0.59, 1.03)
		var w := minf(0.021, r * 0.46)
		var run := (side + out * rng.randf_range(0.32, 1.30) + along * rng.randf_range(0.32, 0.86)).normalized()
		# Ease into the upward turn. The offshoot initially follows the limb.
		var fan := run.cross(Vector3.UP).normalized() * rng.randf_range(0.10, 0.19)
		var fork := base + reach * (run * 0.31 + Vector3.UP * rng.randf_range(0.02, 0.13))
		var bend := fork + reach * (run * 0.27 - fan * 0.27 + Vector3.UP * rng.randf_range(0.12, 0.20))
		var tip := bend + reach * (run * 0.19 - fan * 0.10 + Vector3.UP * rng.randf_range(0.19, 0.34))
		k.tube([base, fork, bend, tip], [w, w * 0.63, w * 0.29, 0.0], Kit.HERE, m, false, 0, 3)
		var bud := fork + reach * (run * 0.19 + fan + Vector3.UP * rng.randf_range(0.10, 0.21))
		var split := bud + reach * (run * 0.13 + fan * 0.67 + Vector3.UP * rng.randf_range(0.12, 0.23))
		k.tube([fork, bud, split], [w * 0.57, w * 0.31, 0.0], Kit.HERE, m, false, 0, 3)
		side = -side


## Two old branch scars follow the actual centreline, with different
## heights and bearings on either tree.
static func _bole(k: Kit, m: Material, pts: Array, dir: Vector3, r: float) -> void:
	var phase := atan2(dir.z, dir.x)
	for j in 2:
		var at := (pts[j + 1] as Vector3).lerp(pts[j + 2], 0.48 + 0.21 * cos(phase + j))
		var a := phase + j * 2.38
		var out := Vector3(cos(a), 0.43, sin(a)).normalized() * r
		var tip := at + out * (1.34 - j * 0.22)
		k.tube([at + out * 0.38, at + out * 0.90, tip, tip + out * 0.045],
				[r * 0.25, r * 0.32, r * 0.19, 0.0], Kit.HERE, m, false, 0, 7)


## Wrap whole bark tiles around the visible stems so the grain meets across
## the seam, with darker damp wood low down and grey-green patches higher up.
static func _bark_rings(k: Kit, m: ShaderMaterial, spine: Array, sides: int, r: float, trunk: bool) -> void:
	var b: Kit.Buf = k._bufs[m]
	var start := b.v.size() - spine.size() * (sides + 1)
	var tile: Vector2 = m.get_shader_parameter("tile")
	var span := tile.y * maxf(1.0, roundf(TAU * r / tile.y))
	if trunk:
		# Form the root flares in the trunk itself. Alternate ridges run
		# below the snowline and taper smoothly out over the first rings.
		for j in 3:
			var row := start + j * (sides + 1)
			var centre: Vector3 = spine[j]
			var flare := r * (1.0 - smoothstep(-0.12, 0.36, centre.y))
			for i in range(0, sides + 1, 2):
				var reach := flare * (0.34 + 0.085 * cos(TAU * 2.0 * i / sides))
				b.v[row + i] += centre.direction_to(b.v[row + i]) * reach
	for j in spine.size():
		var row := start + j * (sides + 1)
		var offset := b.uv[row].y + 0.009 * sin(j * 1.8)
		for i in sides + 1:
			var f := i / float(sides)
			var p := b.v[row + i]
			if trunk and j < 4:
				# Smooth across the UV seam and keep the steep flutes clear of snow.
				var across := b.v[row + (i + 1) % sides] - b.v[row + (i + sides - 1) % sides]
				var along := b.v[row + i + sides + 1] - b.v[row + i - (sides + 1 if j > 0 else 0)]
				var normal := across.cross(along).normalized()
				normal.y = minf(normal.y, 0.20)
				b.n[row + i] = normal.normalized()
				var tangent := along.slide(b.n[row + i]).normalized()
				b.t[row + i] = Vector4(tangent.x, tangent.y, tangent.z, 1.0)
			b.uv[row + i] = Vector2(b.uv[row + i].x, offset + f * span)
			var lichen := smoothstep(0.25, 1.0, sin(f * TAU * 2.0 + p.y * 1.8) * cos(p.y * 5.1))
			var tone := Color.WHITE.lerp(Color("b2bf9e"), lichen * 0.74)
			b.c[row + i] = Color("e3dbd0").lerp(tone, smoothstep(0.0, 0.5, p.y))


## A fir of 3.4 m with about `arms` boughs in a spiral, so no floors can be seen. Every bough hangs down, has twigs on both sides, and most of them carry a pad of snow.
## Lengths are uneven and some boughs are missing, because no real fir is a perfect cone.
func _fir(k: Kit, arms: int, twigs: int) -> void:
	# Snow is already modelled in clumps. Keep the undersides of the sprays
	# dark green instead of bleaching the entire tree with the ground shader.
	var needles := mat(&"", Color(0.160, 0.265, 0.202), 0.045, 1.0, true, Foliage.FIR)
	var wood := mat(&"bark", Color(0.6, 0.55, 0.5), 0.3)
	# The caps already carry their own snow and rolled-edge shadow.
	# A second layer of shader snow would bleach out the side facing up.
	var white := mat(&"", Color(0.91, 0.94, 0.97), 0.0)
	k.tube([Vector3(0, 0, 0), Vector3(0.02, 1.7, 0.01), Vector3(0, 3.40, 0)], [0.075, 0.045, 0.006], Kit.HERE, wood, false, 0, 6)
	var shift := k.shift
	k.shift = false
	var steps := 5 if twigs == 6 else 4
	var bulge := FastNoiseLite.new()
	bulge.seed = _rng.randi()
	bulge.frequency = 0.9
	for i in arms:
		if _rng.randf() < 0.07: continue
		var f := i / float(arms - 1)
		var y := lerpf(0.40, 3.30, pow(f, 0.86)) + _rng.randf_range(-0.07, 0.07)
		var yaw := i * 2.39996 + _rng.randf_range(-0.35, 0.35)
		var full := 1.0 + 0.30 * bulge.get_noise_2d(cos(yaw) * 1.3, y * 1.2 + sin(yaw) * 1.3)
		var len := (1.10 * pow(1.0 - f, 0.95) + 0.09) * _rng.randf_range(0.62, 1.15) * full
		var upper := smoothstep(0.16, 0.77, f)
		var low := 1.0 - smoothstep(0.24, 0.49, f) if twigs == 6 else 0.0
		var lift := lerpf(0.02, 0.80, f * f * f) + 0.13 * upper * sin(yaw * 4.7)
		var droop := lerpf(0.62, 0.28, f) * _rng.randf_range(0.8, 1.35)
		var root := Transform3D(Basis(Vector3.UP, yaw), Vector3(0, y, 0))
		# Trace one sagging centreline. The wood, side shoots and snow all
		# sample these same straight segments so nothing floats at a bend.
		var spine := PackedVector3Array()
		for j in steps + 1:
			var q := j / float(steps)
			var bend := droop * q * q * (1.0 - 0.16 * q)
			var lift_tip := 0.055 * smoothstep(0.76, 1.0, q)
			# The weight sits behind the fresh tip, which turns back
			# up, sometimes just clear of the snow at ground level.
			bend += low * 0.044 * smoothstep(0.22, 0.78, q)
			lift_tip += low * (0.107 + 0.045 * sin(yaw * 1.7)) * smoothstep(0.78, 1.0, q)
			spine.append(len * Vector3(0.054 * sin(yaw) * q * q, lift * q - bend + lift_tip, -q * (1.0 - 0.18 * droop * q)))
		var line := func(q: float) -> Vector3:
			var j := mini(steps - 1, int(q * steps))
			return spine[j].lerp(spine[j + 1], q * steps - j)
		var thick := 0.003 + 0.011 * len
		k.tube([spine[0], spine[1], spine[2]], [thick, thick * 0.64, 0.001], root, wood, false, 0, 3)
		var tone := Color("c5d1c0").lerp(Color.WHITE, clampf(f * 0.64 + 0.22 + 0.21 * sin(yaw * 3.0), 0, 1))
		k.tint = tone
		var id := _rng.randf() * 9.0
		# The short upper branches still carry full-length needles. Let
		# these sprays hang across the gaps between successive whorls.
		var breadth := len * 0.13 + 0.023 + 0.023 * upper
		var fold := 0.44 + 0.14 * upper + 0.10 * low
		var spread := func(v: float) -> float:
			var taper := 1.0 - low * (0.10 + 0.29 * smoothstep(0.48, 0.93, v))
			return breadth * taper * pow(sin(PI * (0.21 + v * 0.789)), 0.72)
		var centre := func(u: float, v: float) -> Vector3:
			var s := 1.0 - 2.0 * u
			var w := float(spread.call(v)) * (0.95 + 0.11 * sin(v * 13.0 + id + s))
			return spine[roundi(v * steps)] + Vector3(s * w, -absf(s) * fold * w, 0)
		k.sheet(2, steps, centre, root, needles)
		for t in twigs:
			var v0 := 0.20 + 0.58 * (t / 2) / maxf(twigs / 2 - 1, 1) + _rng.randf_range(-0.06, 0.06)
			var from: Vector3 = line.call(v0)
			var side := -1.0 if t % 2 == 0 else 1.0
			var size := len * (0.56 - 0.34 * v0) * _rng.randf_range(0.8, 1.25)
			var open := side * _rng.randf_range(0.65, 0.95)
			var curl := 0.076 + 0.064 * sin(id + 2.3 * t)
			curl += low * (0.08 + 0.07 * cos(id + 3.5 * t))
			var tilt := lift * 0.28 + upper * 0.16 * cos(id + 2.8 * t)
			var way := func(v: float) -> Vector3:
				var arch := tilt - droop * (0.55 + 0.55 * v) + curl * v * v
				return from + Vector3(sin(open), arch, -cos(open)) * (size * v)
			k.tint = tone.lerp(Color("a4c8bb"), 0.17 + 0.16 * sin(id + 4.2 * t))
			var phase := _rng.randf() * 9.0
			var width := size * 0.19 + 0.013 + upper * 0.015
			if low > 0.0:
				_fir_fan(k._bufs[needles], root, way, width, k.tint, phase)
			else:
				_needles(k, root, way, width, needles, phase, open)
		k.tint = Color.WHITE
		if _rng.randf() < 0.72:
			var a := _rng.randf_range(0.18, 0.42)
			var b := _rng.randf_range(0.72, 1.0)
			var wide := len * _rng.randf_range(0.10, 0.17) + 0.02
			if twigs == 6 and low > 0.0:
				# Two tufts can hold separate clumps. Leave needles showing
				# between them, or let the tips meet over the bend.
				var tip := lerpf(0.72, b, 0.58)
				# The lowest twigs brush the ground. End the clump on the
				# first downward bend, before it can bridge to the lawn.
				var limit := 0.225 + 0.028 * sin(3.71 * yaw)
				for j in steps:
					var h := y + spine[j + 1].y
					if h >= limit: continue
					var fraction := inverse_lerp(y + spine[j].y, h, limit)
					tip = minf(tip, (j + fraction) / steps)
					break
				if (tip - a) * len < 0.075: continue
				var end_point: Vector3 = line.call(tip)
				var low_tip := 1.0 - smoothstep(0.22, 0.68, y + end_point.y)
				wide *= 0.94 - 0.25 * low_tip
				if (tip - a) * len > 0.28 and sin(yaw * 1.73) > -0.55:
					var seam := lerpf(a, tip, 0.54 + 0.087 * sin(yaw * 3.7))
					var gap := (tip - a) * (0.014 + 0.060 * cos(yaw * 2.36))
					_fir_snow(k, white, root, line, spread, a, seam - gap, wide, fold, yaw, 4)
					_fir_snow(k, white, root, line, spread, seam + gap, tip, wide * 0.76, fold, yaw + 2.3, 4)
				else:
					_fir_snow(k, white, root, line, spread, a, tip, wide, fold, yaw, 6)
				continue
			var pad := func(u: float, v: float) -> Vector3:
				# Round the corners in both directions, then roll the rim
				# into the needles along the same bends as the branch.
				var s := 2.0 * u - 1.0
				var t := 2.0 * v - 1.0
				var across := s * sqrt(1.0 - 0.5 * t * t)
				var along := t * sqrt(1.0 - 0.5 * s * s)
				var q := lerpf(b, a, 0.5 + 0.5 * along)
				var p: Vector3 = line.call(q)
				var waist := minf(wide + upper * 0.015, spread.call(q))
				var w := waist * (0.80 + 0.10 * sin(yaw + 9.0 * v + s))
				var x := w * (across + 0.09 * sin(yaw + 5.0 * v))
				var rim := (1.0 - s * s) * (1.0 - t * t)
				var crown := (0.016 + 0.41 * w) * sqrt(rim)
				return p + Vector3(x, crown - (fold + 0.05) * absf(x) - 0.009, 0)
			var rows := 4 if twigs == 6 and len > 0.5 else 3
			k.sheet(4, rows, pad, root, white)
	# A narrow leader with three ascending shoots breaks up the silhouette
	# against the sky. Attach the shoots below the tip of the trunk.
	var top := func(v: float) -> Vector3: return Vector3(0.012 * v * v, 3.24 + 0.29 * v, 0.0)
	_needles(k, Kit.HERE, top, 0.030, needles, 1.2, 0.0)
	_needles(k, Kit.HERE, top, 0.025, needles, 2.7, PI * 0.5)
	if twigs == 6:
		for i in 3:
			var start := Transform3D(Basis(Vector3.UP, 2.40 * i), Vector3(0, 3.26 + 0.039 * i, 0))
			var shoot := func(v: float) -> Vector3:
				return Vector3(0, (0.15 - 0.016 * i) * v, -(0.13 - 0.021 * i) * v * (1.3 - 0.3 * v))
			_needles(k, start, shoot, 0.034 - 0.003 * i, needles, 1.4 * i, 0.0)
	k.shift = shift


## Snow tucked around the folded spray. The broad crown rounds off into a
## hanging lip. Use fewer rings for the two shorter clumps on a long bough.
static func _fir_snow(k: Kit, white: Material, root: Transform3D, line: Callable, spread: Callable,
		a: float, b: float, wide: float, fold: float, phase: float, rings: int) -> void:
	const SECTION := [Vector2(0, -0.32), Vector2(-0.78, -0.56), Vector2(-1, 0.08),
			Vector2(-0.70, 0.87), Vector2(0, 1), Vector2(0.70, 0.87),
			Vector2(1, 0.08), Vector2(0.78, -0.56), Vector2(0, -0.32)]
	var pad := func(u: float, v: float) -> Vector3:
		var s: Vector2 = SECTION[roundi(8.0 * u)]
		var angle := PI * (0.13 + 0.74 * v)
		var t := 0.5 - 0.5 * cos(angle)
		var q := lerpf(b, a, t)
		var p: Vector3 = line.call(q)
		# Follow the midrib, with a little snow spilling to either side
		# over the twigs. Vary width and depth together along each lobe.
		var waist := minf(wide, spread.call(lerpf((a + b) * 0.5, q, 0.76)))
		var radius := pow(sin(angle), 0.83)
		var swell := sin(phase + 8.2 * t + 1.4 * s.x)
		var x := waist * radius * (s.x * (0.78 + 0.17 * swell) + 0.13 * sin(phase + 5.0 * t))
		var depth := (0.013 + 0.52 * waist) * radius * (0.95 + 0.19 * swell)
		var roll := fold * absf(x) * absf(s.x) * 0.76
		return p + Vector3(x, depth * s.y - roll - 0.004, 0)
	k.sheet(8, rings - 1, pad, root, white)
	var buf: Kit.Buf = k._bufs[white]
	var first := buf.v.size() - rings * 9
	# The spruce shades the undersides even in blue skylight. Carry a
	# little of the rim colour across the rounded ends of the crown.
	const SHADE := [Color("768da5"), Color("91a9bd"), Color("aec4d6"), Color("d7e5f0"), Color.WHITE]
	for j in rings:
		var end_shade := 0.30 if j == 0 or j == rings - 1 else 0.0
		for i in 9:
			var side := mini(i, 8 - i)
			buf.c[first + j * 9 + i] = SHADE[side].lerp(SHADE[maxi(side - 1, 0)], end_shade)
	# Continue the sag of the bough through both ends of the cap.
	for end in 2:
		var row := first + end * (rings - 1) * 9
		var pole := buf.v.size()
		var q := b if end == 0 else a
		var p: Vector3 = line.call(q)
		var inner: Vector3 = line.call(lerpf(q, (a + b) * 0.5, 0.2))
		var out := root.basis * (p - inner).normalized()
		var across := root.basis.x
		buf.v.append(root * (p - Vector3.UP * 0.004))
		buf.n.append(out)
		buf.t.append(Vector4(across.x, across.y, across.z, 1.0))
		buf.uv.append(Vector2(0.5, end))
		buf.c.append(SHADE[2])
		for i in 9:
			buf.n[row + i] = (buf.n[row + i] + out * 0.65).normalized()
		for i in 8:
			buf.tri.append(Vector3(pole, row + i + 1 - end, row + i + end))


## At cat height the flat sides of a single broad spray show through the
## gaps. Split it into three narrow shoots, six more triangles per twig.
static func _fir_fan(buf: Kit.Buf, root: Transform3D, line: Callable, width: float, tint: Color, phase: float) -> void:
	var base: Vector3 = root * line.call(0.0)
	var elbow: Vector3 = root * line.call(0.5)
	var tip: Vector3 = root * line.call(1.0)
	var across := (tip - base).cross(Vector3.UP).normalized()
	elbow += across * (width * 0.21 * sin(phase))
	_fir_shoot(buf, base, elbow, tip, width * 0.58, tint, phase)
	# Stagger the two side shoots along the actual first segment.
	# The lower of the pair hangs further out below its neighbours.
	for side: float in [-1.0, 1.0]:
		var wave := sin(phase + side * 1.37)
		var start := base.lerp(elbow, 0.66 + 0.28 * wave)
		var reach := elbow.lerp(tip, 0.51 + 0.19 * cos(phase * 2.1 + side))
		var out := across * side * width
		var end := reach + out * (1.02 - 0.19 * wave) - Vector3.UP * width * (0.62 - 0.45 * wave)
		var mid := start.lerp(end, 0.52) + out * 0.13 - Vector3.UP * width * (0.10 + 0.16 * wave)
		_fir_shoot(buf, start, mid, end, width * (0.45 - 0.06 * wave), tint, phase + side * 2.3)


## A folded, twisting spray around a bent midrib. Each shoot has its own
## complete needle pattern with the stem at u=0.5 from base to tip.
static func _fir_shoot(buf: Kit.Buf, base: Vector3, elbow: Vector3, tip: Vector3, width: float, tint: Color, phase: float) -> void:
	var first := buf.v.size()
	var axis := base.direction_to(tip)
	var across := axis.cross(Vector3.UP).normalized().rotated(axis, 0.48 * sin(phase))
	var up := across.cross(axis)
	var twist := across.rotated(axis, 0.46 * cos(phase * 1.7))
	var face := twist.cross(axis)
	var lower := base.lerp(elbow, 0.68) - up * (width * 0.42)
	var upper := elbow.lerp(tip, 0.47) - face * (width * 0.36)
	var wing := across * width
	var end := twist * (width * (0.72 + 0.14 * sin(phase)))
	buf.v.append(elbow)
	buf.v.append(base)
	buf.v.append(lower - wing)
	buf.v.append(upper - end)
	buf.v.append(tip)
	buf.v.append(upper + end)
	buf.v.append(lower + wing)
	buf.uv.append(Vector2(0.5, 0.5))
	buf.uv.append(Vector2(0.5, 0.0))
	buf.uv.append(Vector2(0.0, 0.34))
	buf.uv.append(Vector2(0.0, 0.735))
	buf.uv.append(Vector2(0.5, 1.0))
	buf.uv.append(Vector2(1.0, 0.735))
	buf.uv.append(Vector2(1.0, 0.34))
	for normal: Vector3 in [up + face, up, up - across * 0.52, face - twist * 0.52, face, face + twist * 0.52, up + across * 0.52]:
		var n := normal.normalized()
		var t := axis.cross(n)
		buf.n.append(n)
		buf.t.append(Vector4(t.x, t.y, t.z, 1.0))
		buf.c.append(tint)
	for j in 6:
		buf.tri.append(Vector3(first, first + 1 + j, first + 1 + (j + 1) % 6))


## One continuous strip on either side of the stem. The margin dips inward
## after the first point, with both UV edges always advancing towards the tip.
static func _needles(k: Kit, root: Transform3D, line: Callable, wide: float, m: Material, id: float, angle: float) -> void:
	var across := Vector3(cos(angle), 0, sin(angle))
	var p := PackedVector3Array()
	var n := PackedVector3Array()
	var tangents := PackedVector4Array()
	var uv := PackedVector2Array()
	var tri := PackedVector3Array()
	for j in 4:
		var v := j / 3.0
		p.append(line.call(v))
		uv.append(Vector2(0.5, v))
	var up := across.cross(p[-1] - p[0]).normalized()
	var tangent := root.basis * across
	for j in 4:
		n.append(up)
		tangents.append(Vector4(tangent.x, tangent.y, tangent.z, 1.0))
	# Distance along the twig, fraction of the spray width.
	var edge := [Vector2(0.18, 0.63), Vector2(0.49, 1.0), Vector2(0.56, 0.56), Vector2(0.84, 0.71)]
	for side: float in [-1.0, 1.0]:
		var first := p.size()
		var wave := sin(id + side * 1.3)
		var roll := 0.49 + 0.16 * cos(id + side)
		var reach := (across * side - up * roll) * wide * (0.96 + 0.12 * wave)
		var flank := (up + across * side * roll).normalized()
		var td := root.basis * (across - up * side * roll).normalized()
		for station: Vector2 in edge:
			var q := station.x + 0.026 * wave
			var base: Vector3 = line.call(q)
			p.append(base + reach * station.y)
			uv.append(Vector2(0.5 + side * 0.5, q))
			n.append(flank)
			tangents.append(Vector4(td.x, td.y, td.z, 1.0))
		for j in 3:
			var a := first + j
			if side > 0.0:
				tri.append(Vector3(j, j + 1, a + 1))
				tri.append(Vector3(j, a + 1, a))
			else:
				tri.append(Vector3(j, a + 1, j + 1))
				tri.append(Vector3(j, a, a + 1))
	k.raw(m, root, p, n, tangents, uv, tri)


func _bushes() -> void:
	var k := Kit.new()
	var leaf := mat(&"", Color(0.207, 0.327, 0.214), 0.022, 1.0, true, Foliage.SHRUB)
	# Four unequal lobes break up the crown. The skirt runs below the
	# snow even where the ground falls away from a short plant.
	var shrub := func(u: float, v: float) -> Vector3:
		var a := TAU * u
		var q := PI * 0.71 * v
		var lobe := cos(4.0 * a + 0.55)
		var r := 0.46 + 0.061 * lobe + 0.044 * sin(3.0 * a - 0.4) + 0.027 * sin(7.0 * a + v * 7.0)
		# The branches turn back in below the last leaves. A vertical
		# wall here shows as a hard dark skirt where the snow is low.
		r *= 1.0 - 0.47 * smoothstep(0.70, 0.92, v)
		var shoulder := 0.049 * lobe + 0.038 * sin(2.0 * a + 2.5 * v)
		var h := 0.38 * cos(q) + shoulder * sin(PI * v) - 0.40 * smoothstep(0.72, 1.0, v)
		return Vector3(r * sin(q) * cos(a) - 0.06 * (1.0 - v), h, -0.89 * r * sin(q) * sin(a))
	k.sheet(14, 7, shrub, Kit.HERE, leaf, Vector2(3.0, 1.2))
	var body: Kit.Buf = k._bufs[leaf]
	var hull := body.v.duplicate()
	for i in hull.size():
		var light := smoothstep(-0.30, 0.45, hull[i].y)
		body.c[i] = Color("8b9b8a").lerp(Color("d3decb"), light)
		# The negative UV range marks the sheltered leaves under the sprays.
		body.uv[i] = Vector2(3.0 * (i % 15) / 14.0 - 8.0, 1.2 * (i / 15) / 7.0)
	_shrub_leaves(body, hull)
	var places := []
	for s: Vector3 in [Vector3(-7.6, 0, 6.6), Vector3(0.2, 0, 6.4), Vector3(2.7, 0, 6.3), Vector3(3.6, 0, 6.6), Vector3(6.0, 0, 6.8), Vector3(8.0, 0, 4.4), Vector3(8.1, 0, 0.6), Vector3(8.2, 0, -1.6), Vector3(-8.1, 0, 2.8), Vector3(-8.0, 0, -4.0), Vector3(-5.8, 0, -6.6), Vector3(-2.6, 0, -6.5), Vector3(4.6, 0, -6.8), Vector3(9.4, 0, 14.2), Vector3(-4.8, 0, 14.4)]:
		places.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(1, _rng.randf_range(0.8, 1.15), 1) * _rng.randf_range(0.75, 1.15)), Vector3(s.x, height(s.x, s.z) + 0.18, s.z)))
	Kit.spread(self, "Bushes", k.mesh(), places)
	_winterberry(places, hull)


## Sample the two actual triangles of a cell on the 14 by 7 canopy.
## The angular coordinate wraps at the seam, including under a drift.
static func _shrub_skin(hull: PackedVector3Array, u: float, v: float) -> Vector3:
	var x := fposmod(u, 1.0) * 14.0
	var y := v * 7.0
	var j := floori(y) * 15 + floori(x)
	x -= floorf(x)
	y -= floorf(y)
	var third := hull[j + 1] if x > y else hull[j + 15]
	return hull[j] * (1.0 - maxf(x, y)) + hull[j + 16] * minf(x, y) + third * absf(x - y)


## The outer shoots spread in fans of four. A whole shoot leans to one
## side, then each leaf turns on its stem and finds its own patch of light.
static func _shrub_leaves(body: Kit.Buf, hull: PackedVector3Array) -> void:
	const COUNTS := [8, 14, 17, 22]
	for row in COUNTS.size():
		var count: int = COUNTS[row]
		for i in count:
			var phase := 4.72 * i + 2.13 * row + 0.29 * i * row
			# Low sprays droop into the snow. Stagger them more evenly
			# around the perimeter so the shaded core stays behind them.
			var low := smoothstep(1.35, 3.0, row)
			var a := TAU * i / count + row * 2.4 + (0.066 - 0.034 * low) * sin(phase)
			var radial := Vector3(cos(a), 0, -sin(a))
			var tier := 0.31 + 0.134 * row + (0.039 - 0.014 * low) * cos(phase)
			var lean := (0.34 - 0.14 * low) * sin(1.37 * phase)
			var drop := 0.028 + 0.132 * tier + 0.032 * cos(2.42 * phase) + 0.071 * low
			for j in 4:
				var turn := phase + 2.28 * j
				var wave := sin(turn)
				var fan := (j - 1.5) * 0.53 + 0.12 * wave
				var at := _shrub_skin(hull, a / TAU + 0.023 * fan, tier + 0.022 * wave)
				var base := at - radial * 0.013 - Vector3.UP * 0.009
				var ray := radial.rotated(Vector3.UP, fan + lean)
				var reach := 0.117 - 0.023 * absf(fan) + 0.024 * cos(turn * 1.71)
				var tip := base + ray * reach + radial * 0.022 - Vector3.UP * (drop + 0.035 * wave)
				var width := 0.036 + 0.007 * sin(1.34 * turn) + 0.004 * cos(phase) + 0.006 * low
				_shrub_blade(body, base, tip, width, wave, phase + j * 1.83)


## A high rib runs from the buried heel to a rounded, rolled tip.
## Offset the two shoulders along the rib so they catch light in turn.
static func _shrub_blade(body: Kit.Buf, base: Vector3, tip: Vector3, width: float, wave: float, phase: float) -> void:
	# Rib centre, then the outline from heel to tip and back.
	const PROFILE := [Vector2(0, 0.51), Vector2.ZERO, Vector2(-0.70, 0.25),
		Vector2(-1, 0.59), Vector2(-0.58, 0.91), Vector2(0, 1),
		Vector2(0.58, 0.91), Vector2(1, 0.59), Vector2(0.70, 0.25)]
	var first := body.v.size()
	var along := base.direction_to(tip)
	var side := along.cross(Vector3.UP).normalized().rotated(along, 0.67 * sin(phase))
	var camber := 0.137 + 0.048 * cos(phase)
	var lift := base.distance_to(tip) * camber
	var bend := 0.23 * sin(phase * 1.31)
	var tint := Color("aec9bb").lerp(Color("ecefc4"), 0.5 + 0.42 * cos(phase))
	for p: Vector2 in PROFILE:
		var x := p.x
		var t := p.y + 0.045 * wave * x * (1.0 - p.y * p.y)
		var bow := 4.0 * t * (1.0 - t)
		var across := side.rotated(along, wave * (t - 0.36) * 0.84)
		var up := across.cross(along)
		var ridge := base.lerp(tip, t) + side * (width * bend * bow)
		var edge := width * x * (1.0 + 0.12 * wave * x)
		body.v.append(ridge + up * (lift * bow - 0.18 * absf(edge)) + across * edge)
		body.uv.append(Vector2(0.5 + 0.5 * x, t))
		var n := (up + along * (camber * (8.0 * t - 4.0)) + across * (0.36 * x)).normalized()
		var tangent := across.slide(n).normalized()
		body.n.append(n)
		body.t.append(Vector4(tangent.x, tangent.y, tangent.z, 1.0))
		var shade := 0.33 * (1.0 - smoothstep(0.0, 0.68, t)) + 0.07 * x * wave
		body.c.append(tint.darkened(shade))
	for i in 8:
		body.tri.append(Vector3(first, first + i + 1, first + (i + 1) % 8 + 1))


## One drift fills the centre. Four smaller pockets sit over the high
## shoulders of the shrub, leaving foliage in the clefts between them.
static func _shrub_snow(k: Kit, m: Material, hull: PackedVector3Array) -> void:
	# Angle around the shrub, centre and reach down the canopy, half arc.
	const DRIFTS := [Vector4(0, 0, 0.273, 0),
			Vector4(-0.19, 0.334, 0.148, 0.63), Vector4(1.55, 0.364, 0.139, 0.47),
			Vector4(2.91, 0.305, 0.155, 0.72), Vector4(4.43, 0.369, 0.130, 0.51)]
	# Roll the outside back under the leaves. The last ring is buried.
	const ROLL := [Vector2(0, 1), Vector2(0.58, 0.92), Vector2(0.88, 0.67),
			Vector2(1, 0.32), Vector2(0.96, -0.06), Vector2(0.80, -0.80)]
	const TINT := [Color("eef3fa"), Color("ecf1f8"), Color("e7edf6"),
			Color("d1dfed"), Color("abc0d6"), Color("8299b2")]
	k.tint = Color.WHITE
	for patch: Vector4 in DRIFTS:
		var centre := patch.y == 0.0
		var segments := 20 if centre else 17
		var pocket := func(u: float, v: float) -> Vector3:
			var t := TAU * u
			var rim: Vector2 = ROLL[roundi(v * (ROLL.size() - 1))]
			var swell := 0.078 * sin(3.0 * t + patch.x) + 0.042 * cos(5.0 * t - patch.x)
			var radius := rim.x * (1.0 + swell)
			var a := t if centre else patch.x + sin(t) * radius * patch.w
			var q := patch.z * radius if centre else patch.y + cos(t) * radius * patch.z
			# Bridge angular creases and let the drift sag beyond the crown.
			var s := a / TAU
			var skin := 0.50 * _shrub_skin(hull, s, q)
			skin += 0.25 * (_shrub_skin(hull, s - 0.027, q) + _shrub_skin(hull, s + 0.027, q))
			var out := Vector3(cos(a), 0, -sin(a))
			var rise := 0.074 + 0.015 * cos(3.0 * patch.x) + 0.049 * q * sin(5.0 * a + q)
			var lean := smoothstep(0.23, 0.51, q)
			var ledge := (q * 0.19 + 0.020 * lean) * (1.0 - smoothstep(0.75, 1.0, v))
			return skin + out * ledge + Vector3.UP * (rim.y * rise - 0.053 * lean)
		k.sheet(segments, ROLL.size() - 1, pocket, Kit.HERE, m)
		var snow: Kit.Buf = k._bufs[m]
		var stride := segments + 1
		var first := snow.v.size() - stride * ROLL.size()
		# The first row collapses to one point. Continue the average slope
		# of the surrounding ring through it, even over a sloping bough.
		var axis := Vector3.ZERO
		for i in segments: axis += snow.n[first + stride + i]
		axis = axis.normalized()
		var across := Vector3.RIGHT.slide(axis).normalized()
		for i in stride:
			snow.n[first + i] = axis
			snow.t[first + i] = Vector4(across.x, across.y, across.z, 1.0)
			for j in ROLL.size(): snow.c[first + j * stride + i] = TINT[j]


## The old wood bows out of the snow. A few of the younger shoots
## carry fruit on the leader itself, the rest on short side branches.
func _winterberry(places: Array, hull: PackedVector3Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2784
	var k := Kit.new()
	var bark := mat(&"", Color.WHITE, 0.045)
	var fruit := mat(&"", Color.WHITE, 0.018)
	_shrub_snow(k, fruit, hull)
	# Fruit left on each pair of shoots after the birds have visited.
	const CROP := [4, 1, 2, 3, 2, 4, 3, 2, 2, 3, 3, 2, 1, 4, 3, 2, 3, 2]
	for i in 9:
		var angle := 2.4 * i + 0.22 * sin(7.3 * i)
		var along := Vector3(cos(angle), 0.0, sin(angle))
		var side := along.cross(Vector3.UP)
		var base := along * 0.11 - Vector3.UP * 0.04
		var crown := along * rng.randf_range(0.33, 0.63) + Vector3.UP * rng.randf_range(0.64, 0.85)
		crown += side * 0.08 * cos(i * 1.72)
		var bow := along * rng.randf_range(0.036, 0.09) + side * rng.randf_range(-0.079, 0.079)
		var turn := side * (0.047 * sin(angle)) - along * (0.021 * cos(angle * 1.7))
		var shoulder := base.lerp(crown, 0.31) + bow * 0.72
		var fork := base.lerp(crown, 0.53 + 0.045 * sin(i * 1.6)) + bow
		var joint := base.lerp(crown, 0.71 + 0.026 * cos(i * 3.2)) + bow * 0.6 + turn * 0.48
		var heel := base.lerp(crown, 0.87) + turn * 0.74
		k.tint = Color("4e2c21").lerp(Color("75432b"), rng.randf())
		k.tube([base, shoulder, fork, joint, heel, crown],
			[0.010, 0.0084, 0.0057, 0.0043, 0.0027, 0.0011], Kit.HERE, bark, false, 0, 5)
		for arm in 2:
			var end := crown
			var spur := heel
			if arm == 0 or i % 3 != 1:
				var start := fork if arm == 0 else joint
				var hand := -1.0 if arm == 0 else 1.0
				var lean := (side * hand + along * rng.randf_range(0.16, 0.77)).normalized()
				var span := lean * rng.randf_range(0.094, 0.168)
				var rise := Vector3.UP * rng.randf_range(0.095, 0.185)
				var bend := start + span * 0.28 + rise * 0.46
				spur = start + span * 0.65 + rise * 0.85 + along * (hand * 0.011)
				end = start + span + rise
				k.tint = Color("723e29")
				k.tube([start, bend, spur, end], [0.0039, 0.0031, 0.0022, 0.0011], Kit.HERE, bark, false, 0, 4)
			# Spiral each bunch around the last few centimetres. The
			# stalks start on the straight segment and enter the fruit.
			var axis := spur.direction_to(end)
			var radial := along.slide(axis).normalized()
			var phase := rng.randf() * TAU
			var count: int = CROP[i * 2 + arm]
			for j in count:
				var stem := end - axis * (0.003 + 0.009 * j)
				var out := (radial.rotated(axis, phase + j * 2.4) + axis * (0.55 - 0.24 * j)).normalized()
				var radius := rng.randf_range(0.0096, 0.0126)
				var berry := stem + out * (radius + rng.randf_range(0.008, 0.014))
				k.tint = Color("643021")
				k.tube([stem, berry], [0.0019, 0.0010], Kit.HERE, bark, false, 0, 3)
				k.tint = Color("92152a").lerp(Color("da301b"), rng.randf())
				var pose := Transform3D(Basis(Quaternion(Vector3.UP, out)).scaled(Vector3.ONE * radius), berry)
				k.lathe([[0, -0.92], [0.77, -0.60], [1.0, 0.02], [0.70, 0.73], [0, 0.84]], pose, fruit, 0.0, 7)
				# Dark at the stalk, bright around the dried blossom pit.
				var buf: Kit.Buf = k._bufs[fruit]
				var first := buf.c.size() - 5 * 8
				for n in 8:
					buf.c[first + n] = Color("541622")
					buf.c[first + 8 + n] = k.tint.darkened(0.14)
					buf.c[first + 24 + n] = k.tint.lerp(Color("e45331"), 0.22)
					buf.c[first + 32 + n] = Color("511520")
	Kit.spread(self, "Winterberry", k.mesh(), places, false)


## Keep the landing dowel at the height of the robin's feet and the tray collider.
func _feeder() -> void:
	var k := Kit.new()
	var wood := mat(&"oak", Color(0.79, 0.68, 0.56), 0.0)
	var finish := mat(&"", Color.WHITE, 0.0)
	k.frame = Transform3D(Basis(Vector3.UP, 0.4), Vector3(FEEDER.x, height(FEEDER.x, FEEDER.z), FEEDER.z))
	preload("res://src/house/bird_table.gd").frame(k, wood, finish)
	for s: float in [-1.0, 1.0]:
		_feeder_gable(k, s, wood, finish)
	_seed_tray(k, finish)
	for s: float in [-1.0, 1.0]:
		var roof := Transform3D(Basis(Vector3.BACK, -FEEDER_PITCH * s), Vector3(0.105 * s, 1.70, 0))
		k.extrude(Kit.round_rect(0.27, 0.016, 0.0), 0.40, roof, wood, 0.0015)
		var fascia := roof * Kit.put(s * 0.128, -0.017, 0, 90)
		k.tint = Color("8d3929")
		k.extrude(Kit.round_rect(0.382, 0.021, 0.0), 0.015, fascia, finish, 0.001)
		k.tint = Color.WHITE
	_feeder_drift(k, finish)
	var feeder := k.build(self, "Feeder", Kit.HERE, false)
	_feeder_shadow(feeder, k.frame, wood)


const FEEDER_PITCH := 0.62


## House the tie between the columns. A pair of short corbels carries
## the roof out to the weatherboards on the gable ends.
static func _feeder_gable(k: Kit, s: float, wood: Material, finish: Material) -> void:
	k.extrude(Kit.round_rect(0.312, 0.024, 0.0), 0.026, Vector3(0, 1.659, 0.11 * s), wood, 0.002)
	for side: float in [-1.0, 1.0]:
		k.extrude([[-0.009, -0.048], [0.003, -0.042], [0.014, -0.021], [0.042, -0.005],
				[0.069, -0.002], [0.069, 0.012], [-0.009, 0.012]], 0.016,
				Kit.put(0.13 * side, 1.648, 0.12 * s, -90 * s), wood, 0.001)
		k.tint = Color("9c412e")
		var beam := Transform3D(Basis(Vector3.BACK, -FEEDER_PITCH * side), Vector3(0.103 * side, 1.681, s * 0.194))
		k.extrude(Kit.round_rect(0.258, 0.034, 0.0), 0.023, beam, finish, 0.0018)
		k.tint = Color("e4bc80")
		k.box(Vector3(0.239, 0.005, 0.004), beam * Kit.put(side * 0.006, -0.006, s * 0.0115), finish, 0.0)
		k.tint = Color.WHITE
	# A small pierced truss, open all the way through to the back.
	k.extrude(Kit.round_rect(0.244, 0.014, 0.0), 0.015, Vector3(0, 1.655, s * 0.19), wood, 0.001)
	k.tint = Color("863728")
	k.extrude([[0.0, 1.703], [0.030, 1.734], [0.0, 1.775], [-0.030, 1.734]],
			0.012, Vector3(0, 0, s * 0.208), finish, 0.001)
	k.tint = Color("daa753")
	k.lathe([[0.009, 0], [0.009, 0.002], [0.006, 0.004], [0, 0.005]],
			Kit.put(0, 1.742, s * 0.213, 0, s * 90), finish, 0.0, 8)
	k.tint = Color.WHITE


## A thin, uneven scatter of cracked grain with little pockets of husks.
## The birds' two landing rails and the shared garden seed stay clear.
static func _seed_tray(k: Kit, finish: Material) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6703
	var buf: Kit.Buf = k._bufs[finish]
	var first := buf.v.size()
	# The meal settles between the rails, with shallow hollows where
	# the birds have fed. Leave the high spots well below the red lip.
	k.sheet(25, 19, func(u: float, v: float) -> Vector3:
		var pocket := sin(12.0 * u + 3.0 * v) * cos(10.0 * v - 8.0 * u)
		var h := 1.445 + 0.002 * pocket + rng.randf_range(-0.0005, 0.0005)
		return Vector3((u - 0.5) * 0.366, h, (v - 0.5) * 0.286), Kit.HERE, finish)
	for i in range(first, buf.v.size()):
		buf.c[i] = Color("986331").lerp(Color("cca061"), rng.randf())

	# A sunflower seed and a smaller grain per patch. Only the exposed
	# half of each shell needs faces. Its buried rim follows the bed.
	for row in 16:
		for pair in 10:
			var big := rng.randi_range(0, 1)
			for slot in 2:
				var large := slot == big
				var x := (pair * 2 + slot + rng.randf_range(0.12, 0.88)) * 0.0173 - 0.173
				var z := (row + rng.randf_range(0.07, 0.93)) * 0.016625 - 0.133
				if Vector2(absf(x) - 0.13, absf(z) - 0.11).length() < 0.025: continue
				var u := (x / 0.366 + 0.5) * 25.0
				var v := (z / 0.286 + 0.5) * 19.0
				var cell := first + floori(u) + floori(v) * 26
				u -= floorf(u)
				v -= floorf(v)
				var a := buf.v[cell]
				var b := buf.v[cell + 27]
				var c := buf.v[cell + 1 if u > v else cell + 26]
				var p := a * (1.0 - maxf(u, v)) + b * minf(u, v) + c * absf(u - v)
				var up := (buf.n[cell] + buf.n[cell + 27]).normalized()
				_kernel(buf, p, up, large, rng)
	k.tint = Color.WHITE


## Form a tapered, domed top. The rim sinks into the bed of grain.
static func _kernel(buf: Kit.Buf, p: Vector3, up: Vector3, large: bool, rng: RandomNumberGenerator) -> void:
	var along := Vector3.RIGHT.rotated(Vector3.UP, rng.randf() * TAU).slide(up).normalized()
	var across := along.cross(up)
	var shell := large and rng.randf() < 0.65
	var colour := Color("bf8033").lerp(Color("ebc579"), rng.randf())
	if large: colour = Color("dfad65").lerp(Color("fae3ad"), rng.randf())
	if shell: colour = Color("241b1a").lerp(Color("624335"), rng.randf())
	var stripe := rng.randf_range(0.45, 0.88) if shell and rng.randf() < 0.76 else 0.0
	var length := rng.randf_range(0.0053, 0.0080) if large else rng.randf_range(0.0020, 0.0034)
	var w := length * (rng.randf_range(0.40, 0.56) if large else 0.83)
	var height := w * (0.73 if large else 0.90)
	var cols := 5 if large else 4
	var rows := 3 if large else 2
	var start := buf.v.size()
	for j in rows + 2:
		var tip := j == 0 or j == rows + 1
		var t := 2.0 * j / (rows + 1.0) - 1.0
		var radius := sqrt(1.0 - t * t) * (1.0 - t * 0.36 if large else 1.0)
		for i in (1 if tip else cols):
			var angle := 0.0 if tip else PI * (i / (cols - 1.0) - 0.5)
			var lateral := sin(angle) * radius
			var arch := cos(angle) * radius
			var n := (along * t + across * lateral + up * (arch + 0.18)).normalized()
			var tan := along.slide(n).normalized()
			var shade := colour.lerp(Color("ddd1a9"), stripe if i == 3 else 0.0)
			buf.v.append(p + along * (length * t) + across * (w * lateral) + up * (height * arch - 0.00043))
			buf.n.append(n)
			buf.t.append(Vector4(tan.x, tan.y, tan.z, 1.0))
			buf.uv.append(Vector2(t, lateral))
			buf.c.append(shade.darkened(0.27 * (1.0 - arch)))
	for i in cols - 1:
		var edge := start + 1 + i
		buf.tri.append(Vector3(start, edge, edge + 1))
		for j in rows - 1:
			buf.tri.append(Vector3(edge, edge + cols, edge + cols + 1))
			buf.tri.append(Vector3(edge, edge + cols + 1, edge + 1))
			edge += cols
		buf.tri.append(Vector3(edge, buf.v.size() - 1, edge + 1))


## The last strip rolls under the snow into the pitched boards, giving
## the gables a rounded, slightly uneven overhang without a second skin.
static func _feeder_drift(k: Kit, finish: Material) -> void:
	var cover := func(u: float, v: float) -> Vector3:
		var i := absf(u * 24.0 - 12.0)
		var j := absf(v * 14.0 - 7.0)
		var corner := smoothstep(9.0, 11.0, i) * smoothstep(4.0, 6.0, j)
		var x := signf(u - 0.5) * (i * 0.0204 - corner * 0.009)
		var z := signf(v - 0.5) * (j * 0.0357 - corner * 0.010)
		x += 0.003 * sin(17.0 * v + 2.0 * u) * i / 12.0
		z += 0.003 * sin(11.0 * u - 5.0 * v) * j / 7.0
		# Each corner rolls underneath both boards. Neither return
		# projects beyond the other where the two edges meet.
		if i > 11.5 or j > 6.5:
			x = signf(x) * (i / 12.0) * 0.207
			z = signf(z) * (j / 7.0) * 0.193
		var board := 1.70 + (0.105 - absf(x)) * tan(FEEDER_PITCH)
		if i > 11.5 or j > 6.5: return Vector3(x, board - 0.002, z)
		var rim := maxf(i / 11.0, j / 6.0)
		var ridge := 1.70 + (0.105 - sqrt(x * x + 0.0006)) * tan(FEEDER_PITCH)
		var ripple := 0.004 * sin(10.0 * u + 7.0 * v) + 0.003 * cos(27.0 * u - 11.0 * v)
		var depth := 0.027 + 0.024 * (1.0 - rim * rim) + ripple
		return Vector3(x, ridge + depth, z)
	k.tint = Color("e9edf4")
	k.sheet(24, 14, cover, Kit.HERE, finish, Vector2(0.455, 0.42))
	k.tint = Color.WHITE


## Only the post, knees, table, uprights and roof cast into the garden.
static func _feeder_shadow(feeder: MeshInstance3D, at: Transform3D, wood: Material) -> void:
	var k := Kit.new()
	k.frame = at
	k.box(Vector3(0.07, 1.45, 0.07), Vector3(0, 0.70, 0), wood, 0.0)
	k.box(Vector3(0.40, 0.018, 0.32), Vector3(0, 1.419, 0), wood, 0.0)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.014, 0.028, 0.32), Vector3(s * 0.19, 1.44, 0), wood, 0.0)
		k.box(Vector3(0.366, 0.030, 0.014), Vector3(0, 1.442, s * 0.15), wood, 0.0)
		k.box(Vector3(0.032, 0.19, 0.030), Kit.put(0.096 * s, 1.334, 0, 0, 0, -40 * s), wood, 0.0)
		k.box(Vector3(0.27, 0.019, 0.40), Transform3D(Basis(Vector3.BACK, -FEEDER_PITCH * s),
				Vector3(0.105 * s, 1.700, 0)), wood, 0.0)
		for x: float in [-0.13, 0.13]:
			k.box(Vector3(0.021, 0.24, 0.021), Vector3(x, 1.555, s * 0.11), wood, 0.0)
	k.build(feeder, "Shade").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY


## The roof of the own house. Nobody in the rooms sees it, but whoever stands on the porch looks up: white boards below the eaves, a gutter, snow that hangs over its edge, icicles.
## World.house.garden.eaves   the lower edge of the gutter above the porch: height and z
const EAVES := Vector2(2.50, 5.93)
var roof_snow: MeshInstance3D    ## of the south side

func _roof() -> void:
	var b := Plan.BOUNDS.grow(Plan.OUTER)
	const OVER := 0.55                                   # how far it reaches over the walls
	const RISE := 0.42                                   # metres up for each metre in
	const Y := 2.62
	var w := b.size.x + OVER * 2.0
	var half := b.size.y * 0.5 + OVER
	var slope := atan(RISE)
	var long := half / cos(slope)
	var white := mat(&"", Color(0.80, 0.79, 0.76), 0.25)
	var tiles := mat(&"", Color(0.17, 0.16, 0.165), 0.0)
	var zinc := mat(&"", Color(0.33, 0.34, 0.35), 0.35)
	var k := Kit.new()
	for s: float in [-1.0, 1.0]:
		for i in 4: k.box(Vector3(w, 0.014, 0.143), Vector3(0, Y + 0.007, s * (half - 0.075 - i * 0.150)), white, 0.003)
		k.box(Vector3(w, 0.17, 0.024), Vector3(0, Y + 0.080, s * (half + 0.010)), white, 0.003)
		var on := Transform3D(Basis(Vector3.RIGHT, slope * s), Vector3(0, Y + 0.16 + half * RISE * 0.5, s * half * 0.5))
		k.box(Vector3(w, 0.05, long + 0.03), on, tiles, 0.0)
		k.trim([[0.0, 0.0], [0.052, 0.020], [0.078, 0.066], [0.082, 0.108], [0.074, 0.108], [0.064, 0.060], [0.046, 0.030], [0.0, 0.012]], [Vector3(-w * 0.5 * s, Y + 0.012, s * (half + 0.022)), Vector3(w * 0.5 * s, Y + 0.012, s * (half + 0.022))], Vector3.UP, zinc)
	for x: float in [-1.0, 1.0]:
		k.extrude([[-half, 0.0], [half, 0.0], [0.0, half * RISE]], 0.05, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x * (b.size.x * 0.5 - 0.02), Y + 0.13, 0)), mat(&"brick", Color.WHITE, 0.0), 0.0)
		k.box(Vector3(OVER, 0.014, half * 2.0), Vector3(x * (w - OVER) * 0.5, Y + 0.004, 0), white, 0.0)
	# a drain pipe at the corner, with a bend at the top
	k.tube([Vector3(-6.98, Y + 0.02, half + 0.05), Vector3(-6.98, Y - 0.08, half + 0.02), Vector3(-6.98, Y - 0.32, b.end.y + 0.07), Vector3(-6.98, Y - 0.48, b.end.y + 0.05), Vector3(-6.98, 0.8, b.end.y + 0.05), Vector3(-6.98, GROUND, b.end.y + 0.05)], 0.037, Kit.HERE, zinc, false, 0, 10)
	k.build(self, "Roof")
	var n := FastNoiseLite.new()
	n.seed = 31
	n.frequency = 1.0
	for part: Array in [[-1.0, -w * 0.5 - 0.03, w * 0.5 + 0.03], [1.0, -w * 0.5 - 0.03, -6.95], [1.0, -6.95, -2.10], [1.0, -2.10, w * 0.5 + 0.03]]:
		var s: float = part[0]
		var x0: float = part[1]
		var x1: float = part[2]
		var c := Kit.new()
		var at := func(x: float, v: float) -> Vector3:
			var wave := n.get_noise_2d(x * 0.8, s * 7.0) * 0.5 + n.get_noise_2d(x * 2.6, s * 3.0) * 0.28 + n.get_noise_2d(x * 7.0, 1.0) * 0.10
			var thick := (0.24 + 0.07 * wave) * sqrt(clampf((w * 0.5 + 0.03 - absf(x)) * 2.6, 0.0, 1.0))
			var run := minf(v / 0.62, 1.0)                    # most of the grid is needed at the edge
			var z := lerpf(0.0, half - 0.02, run)
			var y := Y + 0.19 + (half - z) * RISE + thick
			if v > 0.62:                                       # round over the edge and down, and a little back below
				var q := (v - 0.62) / 0.38
				var out := 0.105 + 0.075 * wave
				z += sin(minf(q * 1.25, 1.0) * PI * 0.62) * out - maxf(q - 0.80, 0.0) * 0.30
				y -= (thick + 0.045 + 0.055 * maxf(wave + 0.35, 0.0)) * pow(q, 1.45)
			return Vector3(x, y, z * s)
		var white_ := mat(&"", Color.WHITE, 1.0)
		c.sheet(maxi(ceili((x1 - x0) * 11.4), 8), 16, func(u: float, v: float) -> Vector3: return at.call(lerpf(x0, x1, u if s > 0.0 else 1.0 - u), v), Kit.HERE, white_, Vector2(x1 - x0, 6.0))
		if s > 0.0:                                            # the broken edges beside the piece that has gone
			for cut: Array in [[x0, 1.0], [x1, -1.0]]:
				if absf(cut[0]) < w * 0.5: c.sheet(16, 2, func(u: float, v: float) -> Vector3:
					var top: Vector3 = at.call(cut[0], u if cut[1] < 0.0 else 1.0 - u)
					return top.lerp(Vector3(top.x, Y + 0.17 + maxf(half - top.z, -0.02) * RISE, top.z), v), Kit.HERE, white_, Vector2(6.0, 0.3))
		var m := c.build(self, "RoofSnow" + ("North" if s < 0.0 else "South"))
		if s > 0.0 and x0 > -7.0 and x1 < -2.0: roof_snow = m
	_icicles(w, half, Y)


## Longer where the warm air of the door comes out. Three kinds, one draw call for each.
func _icicles(w: float, half: float, y: float) -> void:
	var ice := ShaderMaterial.new()
	ice.shader = load("res://shaders/house/icicle.gdshader")
	var spots := [[], [], []]
	var x := -w * 0.5 + 0.2
	while x < w * 0.5 - 0.2:
		var group := 0.5 + 0.5 * sin(x * 2.3) * sin(x * 0.9 + 1.0)
		var warm := exp(-pow((x + 4.2) / 1.6, 2.0))
		var long := (0.05 + 0.24 * group * _rng.randf() + 0.20 * warm * _rng.randf()) * _rng.randf_range(0.6, 1.25)
		var wide := clampf(0.010 + long * 0.045, 0.008, 0.030)
		if _rng.randf() < 0.82: spots[_rng.randi() % 3].append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU) * Basis(Vector3.RIGHT, _rng.randf_range(-0.05, 0.05)) * Basis.from_scale(Vector3(wide, long, wide)), Vector3(x, y + 0.018, half + 0.085 + _rng.randf_range(-0.012, 0.012))))
		x += _rng.randf_range(0.035, 0.16) * lerpf(1.5, 0.8, group)
	for i in 3:
		var k := Kit.new()
		var p := []
		for j in 15:
			var v := j / 14.0
			p.append([maxf((1.0 - pow(v, 0.80)) * (1.0 + 0.13 * sin(v * 19.0 + i * 2.1)) * (1.0 + 0.5 * smoothstep(0.12, 0.0, v)), 0.02), -v])
		p.reverse()
		k.lathe(p, Kit.HERE, ice, 0.0, 9)
		if not spots[i].is_empty(): Kit.spread(self, "Icicles%d" % i, k.mesh(), spots[i], false)


# =====================================================================  beyond the fence
# Centre, yaw, body size, wall colour, board height (zero for brick)
# and gate position measured across and out from the front door.
const NEIGHBOURS := [
	[Vector3(-15.0, 0, 34.0), 0.15, Vector3(11, 5.4, 8), Color(0.74, 0.69, 0.60), 0.17, Vector2(-1.1, 4.8)],
	[Vector3(9.0, 0, 38.0), -0.2, Vector3(9.5, 5.6, 8), Color(0.80, 0.62, 0.56), 0.0, Vector2(1.2, 4.4)],
	[Vector3(27.0, 0, 26.0), -0.8, Vector3(10, 5.0, 8), Color(0.55, 0.62, 0.67), 0.20, Vector2(0.75, 4.6)],
	[Vector3(-30.0, 0, 10.0), 1.4, Vector3(10, 5.2, 8), Color(0.80, 0.76, 0.66), 0.18, Vector2(-1.55, 3.4)],
	[Vector3(30.0, 0, -4.0), -1.5, Vector3(9, 5.0, 8), Color(0.86, 0.72, 0.62), 0.0, Vector2(1.2, 4.1)],
	[Vector3(-4.0, 0, -31.0), 3.1, Vector3(11, 5.4, 8), Color(0.60, 0.64, 0.58), 0.17, Vector2(-0.8, 4.4)],
]


## The actual triangular surface. Farther from the house a cell is wider than a cat.
func snow_level(x: float, z: float) -> float:
	return _snow_level(snow_axis, Vector3(x, 0, z))


# Follow the same diagonal as Kit._grid, interpolating only its three corners.
static func _snow_level(axis: PackedFloat32Array, p: Vector3) -> float:
	var i := axis.bsearch(p.x)
	var j := axis.bsearch(p.z)
	var x := inverse_lerp(axis[i - 1], axis[i], p.x)
	var z := inverse_lerp(axis[j - 1], axis[j], p.z)
	var third := height(axis[i], axis[j - 1]) if x > z else height(axis[i - 1], axis[j])
	return height(axis[i - 1], axis[j - 1]) * (1.0 - maxf(x, z)) + height(axis[i], axis[j]) * minf(x, z) + third * absf(x - z)


func _neighbours(ground: ShaderMaterial, axis: PackedFloat32Array) -> void:
	_window_mat = ShaderMaterial.new()
	_window_mat.shader = load("res://shaders/house/far_window.gdshader")
	# All the painted parts of a house share one surface. A separate,
	# snow-free finish lets the dark trim show below the projecting caps.
	var white := mat(&"", Color(0.86, 0.85, 0.82), 1.0)
	var snow := mat(&"", Color.WHITE, 1.0)
	var paint := mat(&"", Color.WHITE, 0.0)
	var brick := mat(&"brick", Color.WHITE, 1.0)
	# Far snow cells span several metres. Shade the footprints using the
	# actual local axes, foundation bounds and gate positions instead.
	var lots := PackedVector4Array()
	var walls := PackedVector4Array()
	var gates := PackedVector4Array()
	var i := 0
	for h: Array in NEIGHBOURS:
		i += 1
		var k := Kit.new()
		var s: Vector3 = h[2]
		var base := Transform3D(Basis(Vector3.UP, h[1]), h[0])
		var end := -1.0 if i % 2 == 0 else 1.0                # a lower wing on one side
		var wing := _wing_centre(s, end)
		lots.append(Vector4(base.origin.x, base.origin.z, base.basis.x.x, base.basis.x.z))
		walls.append(Vector4(s.x * 0.5, s.z * 0.5, wing.x, wing.z))
		# Set one level for both buildings just below the highest drift
		# at step depth. The downhill stoops need extra treads.
		var high := -INF
		for x: float in [-0.5, 0.5]:
			for z: float in [-0.5, 0.5]:
				high = maxf(high, _snow_level(axis, base * Vector3(x * s.x, 0, z * (s.z + 2.6))))
				high = maxf(high, _snow_level(axis, base * (wing + Vector3(x * WING_SIZE.x, 0, z * (WING_SIZE.z + 2.6)))))
		base.origin.y = high - 0.15
		k.frame = base
		# painted boards or brick
		var wall := mat(&"brick" if h[4] == 0.0 else &"", h[3], 0.6)
		wall.set_shader_parameter("boards", h[4])
		var accent: Color = [Color("354e49"), Color("535d66"), Color("704439")][i % 3]
		var street_side := 1.0 if base.basis.z.dot(-base.origin) > 0.0 else -1.0
		_body(k, s, Vector3.ZERO, wall, white, snow, paint, street_side)
		_body(k, WING_SIZE, wing, wall, white, snow, paint, street_side)
		_chimney(k, s, brick, snow, paint)
		for f: float in [-1.0, 1.0]:
			var face := base * Kit.put(0, 0, f * s.z * 0.5, 180 if f < 0 else 0)
			var street := face.basis.z.dot(-base.origin) > 0.0
			# Keep the original order of the fourteen randomly lit rooms.
			# Additional panes use stable colours so the forest stays put.
			for y: float in [1.55, 4.15]:
				for w in 4:
					var x := (w - 1.5) * s.x / 4.4 * f
					if y < 2.0 and w == 1:
						k.frame = face * Kit.put(x, 0, 0)
						_entry(k, accent, white, snow, paint, true, axis, street)
						if street:
							var gate: Vector2 = h[5]
							var door_x := f * x
							gates.append(Vector4(door_x + f * gate.x, f * (s.z * 0.5 + gate.y), door_x, f))
							_front_walk(k, axis, h[5], accent, white, snow, paint)
						continue
					k.frame = face * Kit.put(x, minf(y, s.y - 1.1), 0)
					var id := Color(_rng.randf(), _rng.randf(), _rng.randf())
					_casement(k, id, white, snow, paint, street and y < 2.0)
					if w in [0, 3] and i % 2 == 1:
						_shutters(k, accent, paint, street and y < 2.0)
			# A boot-room door and a window look out over the fence.
			var low := base * Kit.put(wing.x, 0, wing.z + f * WING_SIZE.z * 0.5, 180 if f < 0 else 0)
			k.frame = low * Kit.put(0.94 * end, 0, 0)
			_entry(k, accent, white, snow, paint, false, axis)
			k.frame = low * Kit.put(-0.94 * end, 1.46, 0)
			_casement(k, Color(i * 0.14, 0.56 + f * 0.3, 0.63), white, snow, paint, street)
			# On the extension side its roof abuts the main gable. Only the
			# high vent is clear there. The opposite end has two storeys.
			var gable := base * Kit.put(f * s.x * 0.5, 0, 0, f * 90)
			k.frame = gable * Kit.put(0, s.y + 0.92, 0)
			_louvres(k, white, paint)
			if f == end:
				gable = base * Kit.put(wing.x + f * WING_SIZE.x * 0.5, 0, wing.z, f * 90)
				k.frame = gable * Kit.put(0, 3.45, 0)
				_louvres(k, white, paint)
			for side: float in [-1.0, 1.0]:
				k.frame = gable * Kit.put(side * 1.25, 1.45, 0)
				_casement(k, Color(0.5 + side * 0.3, 0.37 + f * 0.1, 0.15 * i), white, snow, paint)
				if f != end:
					k.frame = gable * Kit.put(side * 1.25, s.y - 1.26, 0)
					_casement(k, Color(0.5 + side * 0.3, 0.71, 0.13 * i), white, snow, paint)
		k.frame = base
		k.build(self, "Neighbour%d" % i, Kit.HERE, false)
	ground.set_shader_parameter("lots", lots)
	ground.set_shader_parameter("walls", walls)
	ground.set_shader_parameter("gates", gates)
	ground.set_shader_parameter("wing_half", Vector2(WING_SIZE.x, WING_SIZE.z) * 0.5)
	ground.set_shader_parameter("gate_size", Vector3(GATE_POST, GATE_RAIL.x, GATE_RAIL.y))


## One planar patch with a full 0..1 pane coordinate system, regardless
## of the actual opening size. Black identifies the first lights at dusk.
func _glazing(k: Kit, at: Vector3, w: float, h: float, id: Color) -> void:
	var was := k.shift
	k.shift = false
	k.tint = id
	k.sheet(1, 1, func(u: float, v: float) -> Vector3:
		return Vector3((u - 0.5) * w, (0.5 - v) * h, 0), at, _window_mat)
	k.tint = Color.WHITE
	k.shift = was


func _casement(k: Kit, id: Color, white: Material, snow: Material, paint: Material, street := false) -> void:
	_glazing(k, Vector3(0, 0, 0.027), 1.08, 1.40, id)
	# One folded section from the clapboards to the glazing putty. The
	# narrow darker return keeps a readable shadow line in overcast light.
	k.tint = Color("e1ded5")
	var surround := [Vector3(0.54, -0.75, 0), Vector3(0.54, 0.70, 0),
			Vector3(-0.54, 0.70, 0), Vector3(-0.54, -0.75, 0)]
	k.trim([[0.120, -0.009], [0.120, 0.118], [0.107, 0.133], [0.046, 0.133],
			[0.032, 0.073], [-0.007, 0.063], [-0.007, 0.022]], surround, Vector3.BACK, paint, false, 0.0)
	var buf: Kit.Buf = k._bufs[paint]
	var first := buf.c.size() - 56
	for j in range(first, first + 42, 14):
		for i in range(8, 12): buf.c[j + i] = Color("bcbcb2")
		for i in range(12, 14): buf.c[j + i] = Color("565e5d")
	k.tint = Color("bbbdb5")
	k.quad(Vector3(-0.54, -0.690, 0.020), Vector3(0.54, -0.690, 0.020),
			Vector3(0.54, -0.693, 0.061), Vector3(-0.54, -0.693, 0.061), paint)
	k.quad(Vector3(-0.54, -0.693, 0.061), Vector3(0.54, -0.693, 0.061),
			Vector3(0.54, -0.750, 0.085), Vector3(-0.54, -0.750, 0.085), paint)
	k.tint = Color.WHITE
	if not street:
		k.box(Vector3(1.43, 0.11, 0.26), Vector3(0, -0.80, 0.11), white, 0.0)
		k.box(Vector3(1.39, 0.065, 0.14), Vector3(0, -0.718, 0.18), snow, 0.0)
		return
	# Raised bars on the near windows register with the painted bars at
	# u = 0.50 and v = 0.44 on the rest of the house.
	k.tint = Color("92958b")
	k.box(Vector3(0.043, 1.39, 0.027), Vector3(0, 0, 0.040), paint, 0.0)
	k.box(Vector3(1.08, 0.045, 0.033), Vector3(0, 0.084, 0.042), paint, 0.0)
	k.tint = Color("d2ccc0")
	k.trim([[-0.010, -0.852], [0.171, -0.852], [0.187, -0.825], [0.234, -0.818],
			[0.241, -0.771], [0.230, -0.760], [-0.008, -0.732]],
			[Vector3(-0.716, 0, 0), Vector3(0.716, 0, 0)], Vector3.UP, paint, false, 0.0)
	k.tint = Color.WHITE
	var phase := k.frame.origin.x * 8.7 + k.frame.origin.z
	# Let the drift end on the sloping top before the bevel. A stray
	# vertex on the bevel leaves a bright notch in the leading edge.
	k.sheet(7, 4, func(u: float, v: float) -> Vector3:
		var x := 2.0 * u - 1.0
		var z := 0.041 + v * (0.169 - 0.025 * x * x + 0.012 * sin(x * 7.0 + phase))
		var depth := 0.073 + 0.012 * sin(x * 4.0 + phase) + 0.007 * cos(x * 13.0)
		var drift := depth * sin(v * PI) * pow(1.0 - x * x, 0.52)
		return Vector3(0.701 * x, -0.742 - 0.114 * z + drift, z), Kit.HERE, snow)


static func _shutters(k: Kit, accent: Color, paint: Material, street: bool) -> void:
	for side: float in [-1.0, 1.0]:
		var x := side * 0.82
		k.tint = accent
		k.box(Vector3(0.25, 1.48, 0.08), Vector3(x, 0, 0.039), paint, 0.0)
		if not street: continue
		# Sawtooth section of the louvres, set into the outer stiles.
		var slats := [[0.076, -0.655]]
		for j in 10:
			var y := j * 0.13 - 0.65
			slats.append([0.108, y])
			slats.append([0.084, y + 0.122])
		slats.append([0.076, 0.65])
		k.tint = accent.lightened(0.052)
		k.trim(slats, [Vector3(x - 0.084, 0, 0), Vector3(x + 0.084, 0, 0)], Vector3.UP, paint, false, 0.0)
		var buf: Kit.Buf = k._bufs[paint]
		# Shade the small returns between slats on these shadowless houses.
		for j in range(buf.c.size() - 84, buf.c.size() - 44, 4):
			buf.c[j] = accent.darkened(0.29)
			buf.c[j + 1] = buf.c[j]
		for y: float in [-0.56, 0.56]:
			k.tint = Color("343937")
			k.box(Vector3(0.138, 0.035, 0.041), Vector3(side * 0.698, y, 0.097), paint, 0.0)
			k.tint = Color("9d855e")
			k.lathe([[0, -0.019], [0.014, -0.019], [0.014, 0.019], [0, 0.023]],
					Vector3(side * 0.684, y, 0.119), paint, 0.0, 6)
	k.tint = Color.WHITE


## Mortised panel frames, with their perimeter running anticlockwise.
static func _surround(k: Kit, centre: Vector3, size: Vector2, paint: Material) -> void:
	var x := Vector3.RIGHT * size.x * 0.5
	var y := Vector3.UP * size.y * 0.5
	k.trim([[0.020, -0.003], [0.020, 0.011], [0.013, 0.020], [0.004, 0.020], [-0.007, 0.004]],
			[centre - x - y, centre + x - y, centre + x + y, centre - x + y], Vector3.BACK, paint, true, 0.0)


static func _door_lock(k: Kit, paint: Material, lever: bool) -> void:
	# Backplate and escutcheon. The top boss carries either a turned
	# brass knob or the brownstone's downturned lever.
	var x := 0.423
	k.tint = Color("916b3e")
	k.extrude([[-0.034, -0.083], [0, -0.103], [0.034, -0.083], [0.034, 0.089],
			[0, 0.110], [-0.034, 0.089]], 0.013, Vector3(x, 1.050, 0.145), paint, 0.002)
	k.tint = Color("d4ad70")
	k.lathe([[0.019, -0.002], [0.018, 0.004], [0, 0.005]], Kit.put(x, 1.007, 0.151, 0, 90), paint, 0.0, 12)
	k.tint = Color("322925")
	k.lathe([[0.005, 0], [0, 0.001]], Kit.put(x, 1.011, 0.156, 0, 90), paint, 0.0, 7)
	k.quad(Vector3(x - 0.002, 1.010, 0.157), Vector3(x + 0.002, 1.010, 0.157),
			Vector3(x + 0.004, 0.997, 0.157), Vector3(x - 0.004, 0.997, 0.157), paint)
	k.tint = Color("cda566")
	var at := Kit.put(x, 1.093, 0.151, 0, 90)
	k.lathe([[0.031, -0.002], [0.030, 0.007], [0.017, 0.012], [0.013, 0.040]], at, paint, 0.0, 10)
	if lever:
		k.extrude([[-0.134, -0.027], [-0.124, -0.038], [-0.100, -0.017], [0.013, -0.013],
				[0.013, 0.014], [-0.107, 0.010]], 0.026, Vector3(x, 1.093, 0.198), paint, 0.004)
	else:
		k.lathe([[0.011, 0.033], [0.031, 0.045], [0.036, 0.060], [0.031, 0.075],
				[0.019, 0.082], [0, 0.086]], at, paint, 0.0, 18)
	for y: float in [0.964, 1.142]:
		k.lathe([[0.004, -0.001], [0, 0.002]], Kit.put(x, y, 0.151, 0, 90), paint, 0.0, 6)


static func _street_door(k: Kit, accent: Color, paint: Material) -> void:
	# A stepped stop wraps the head and both jambs. The leaf and
	# weatherboard sit just above the snowy top step.
	k.tint = Color("403b35")
	k.quad(Vector3(-0.507, 2.14, 0.133), Vector3(0.507, 2.14, 0.133),
			Vector3(0.507, 0.244, 0.133), Vector3(-0.507, 0.244, 0.133), paint)
	k.tint = Color("d5cfc3")
	k.trim([[0.086, 0.119], [0.086, 0.152], [0.067, 0.161], [0.018, 0.161],
			[0, 0.149], [0, 0.127]], [Vector3(0.502, 0.248, 0), Vector3(0.502, 2.137, 0),
			Vector3(-0.502, 2.137, 0), Vector3(-0.502, 0.248, 0)], Vector3.BACK, paint, false, 0.0)
	k.tint = accent.darkened(0.25)
	k.trim([[0.135, 0.260], [0.186, 0.260], [0.186, 0.286], [0.135, 0.319]],
			[Vector3(-0.486, 0, 0), Vector3(0.486, 0, 0)], Vector3.UP, paint, false, 0.0)
	var lever := accent.r > accent.g
	for x: float in [-0.200, 0.200]:
		k.tint = accent.lightened(0.050)
		k.quad(Vector3(x - 0.151, 1.104, 0.146), Vector3(x + 0.151, 1.104, 0.146),
				Vector3(x + 0.151, 0.360, 0.146), Vector3(x - 0.151, 0.360, 0.146), paint)
		k.tint = accent.lightened(0.13)
		_surround(k, Vector3(x, 0.732, 0.140), Vector2(0.30, 0.74), paint)
	k.tint = accent.lightened(0.15)
	_surround(k, Vector3(0, 1.64, 0.14), Vector2(0.71, 0.71), paint)
	k.tint = accent.lightened(0.04)
	k.box(Vector3(0.029, 0.70, 0.016), Vector3(0, 1.64, 0.156), paint, 0.0)
	k.box(Vector3(0.70, 0.023, 0.019), Vector3(0, 1.6826, 0.158), paint, 0.0)
	k.tint = Color("4b3d2c")
	k.box(Vector3(0.355, 0.075, 0.021), Vector3(0, 1.210, 0.149), paint, 0.0)
	k.tint = Color("c5a06b")
	k.trim([[0.157, 1.184], [0.181, 1.184], [0.164, 1.235], [0.156, 1.235]],
			[Vector3(-0.167, 0, 0), Vector3(0.167, 0, 0)], Vector3.UP, paint, false, 0.0)
	_door_lock(k, paint, lever)


static func _lantern(k: Kit, paint: Material) -> void:
	# Folded canopy with an overhanging lip, a brass sill and corner posts.
	var path := [Vector3(0.64, 0, 0.210), Vector3(0.88, 0, 0.210),
			Vector3(0.88, 0, 0.005), Vector3(0.64, 0, 0.005)]
	k.tint = Color("3b4342")
	k.trim([[-0.009, 1.978], [0.024, 1.978], [0.024, 1.992], [-0.055, 2.059],
			[-0.055, 2.067]], path, Vector3.UP, paint, true, 0.0)
	k.box(Vector3(0.138, 0.015, 0.103), Vector3(0.76, 2.066, 0.1075), paint, 0.0)
	k.tint = Color("a7895d")
	k.trim([[-0.010, 1.657], [0.009, 1.673], [0.009, 1.690], [-0.011, 1.690]],
			path, Vector3.UP, paint, true, 0.0)
	for x: float in [0.657, 0.863]:
		k.box(Vector3(0.017, 0.300, 0.019), Vector3(x, 1.834, 0.214), paint, 0.0)
	k.tint = Color("303a39")
	k.box(Vector3(0.203, 0.009, 0.011), Vector3(0.76, 1.91, 0.219), paint, 0.0)
	k.tint = Color.WHITE


func _entry(k: Kit, accent: Color, white: Material, snow: Material, paint: Material, porch: bool, axis: PackedFloat32Array, street := false) -> void:
	k.box(Vector3(1.22, 2.24, 0.16), Vector3(0, 1.12, 0.05), white, 0.0)
	k.tint = accent
	k.box(Vector3(0.99, 2.13, 0.12), Vector3(0, 1.065, 0.08), paint, 0.0)
	if street:
		_street_door(k, accent, paint)
	else:
		k.tint = accent.lightened(0.09)
		for x: float in [-0.21, 0.21]:
			k.box(Vector3(0.32, 0.78, 0.04), Vector3(x, 0.73, 0.15), paint, 0.0)
		k.tint = Color("bc9358")
		k.lathe([[0.029, 0], [0.036, 0.050], [0, 0.069]], Kit.put(0.42, 1.05, 0.138, 0, 90), paint, 0.0, 6)
		if porch: k.box(Vector3(0.36, 0.063, 0.052), Vector3(0, 1.21, 0.15), paint, 0.0)
	# Alpha identifies pressed door glass. RGB still picks the room's light.
	_glazing(k, Vector3(0, 1.64, 0.15), 0.71, 0.71, Color(accent.r, accent.g, 0.12 if porch else 0.73, 0.5))
	k.tint = Color("283236")
	k.box(Vector3(0.245, 0.34, 0.22), Vector3(0.76, 1.83, 0.10), paint, 0.0)
	_glazing(k, Vector3(0.76, 1.83, 0.217), 0.18, 0.245, Color.BLACK)
	if street: _lantern(k, paint)
	# Stone courses are keyed into the ground, with a projecting snowy nose.
	var level := _snow_level(axis, k.frame * Vector3(0, 0, 1.35)) - k.frame.origin.y
	var drop := 0.25 - level
	var count := clampi(ceili(drop / 0.21), 1, 3)
	for step in count:
		var top := 0.25 - step * drop / count
		var w := 1.86 if step == 0 else 1.40 + 0.14 * step
		var d := 1.0 if step == 0 else 0.32
		var z := 1.0 + step * 0.32 - d * 0.5
		var h := top - 0.06 - level + 0.20
		k.tint = Color("777370")
		k.box(Vector3(w, h, d), Vector3(0, top - 0.06 - h * 0.5, z - 0.02), paint, 0.0)
		k.tint = Color.WHITE
		k.box(Vector3(w + 0.065, 0.06, d + 0.045), Vector3(0, top - 0.03, z), snow, 0.0)
	if not porch: return
	for x: float in [-0.72, 0.72]:
		k.box(Vector3(0.12, 2.15, 0.12), Vector3(x, 1.31, 0.82), white, 0.0)
		k.box(Vector3(0.21, 0.36, 0.21), Vector3(x, 0.41, 0.82), white, 0.0)
	k.box(Vector3(1.80, 0.14, 1.05), Vector3(0, 2.43, 0.50), white, 0.0)
	k.box(Vector3(1.84, 0.15, 1.09), Vector3(0, 2.56, 0.50), snow, 0.045)


## A shovelled track with two irregular banks. Its sides tuck under the
## banks and the far end disappears into the drift beyond the gate.
static func _front_walk(k: Kit, axis: PackedFloat32Array, gate: Vector2, accent: Color, white: Material, snow: Material, paint: Material) -> void:
	var door := k.frame
	for side: float in [0.0, -1.0, 1.0]:
		var track := side == 0.0
		var colours := PackedColorArray()
		var strip := func(u: float, v: float) -> Vector3:
			var z := 0.93 + (gate.y + 0.35) * v
			var centre := gate.x * smoothstep(1.2, gate.y, z) + 0.036 * sin(z * 5.0 + gate.x)
			var half := (0.49 + 0.029 * sin(z * 8.0) + 0.04 * sin(z * 3.0)) * (1.0 - 0.58 * smoothstep(0.72, 1.0, v))
			var lane := 2.0 * u - 1.0
			var x := centre + lane * half
			var lift: float
			if track:
				# Alternating heel marks break up the packed centre. Fresh snow
				# feathers across it from one side just beyond the gate.
				var grain := sin(z * 13.0 + lane * 8.0) * cos(z * 4.0 - lane * 11.0)
				var stride := cos(z * 5.9 + 0.31 * sin(z * 3.0) + gate.x)
				var boot := smoothstep(0.40, 1.0, stride * signf(lane)) * (1.0 - smoothstep(0.2, 0.6, absf(lane)))
				var drift := v + 0.048 * lane * signf(gate.x) + 0.016 * grain
				var wear := (1.0 - smoothstep(0.31, 1.0, absf(lane))) * (1.0 - smoothstep(0.69, 0.91, drift))
				var packed := Color("c9d4df").lerp(Color("a29787"), 0.16 + 0.15 * grain + 0.48 * boot)
				colours.append(Color("e7ecf3").lerp(packed, wear))
				var fade := maxf(smoothstep(0.6, 1.0, absf(lane)), smoothstep(0.84, 0.99, drift))
				lift = lerpf(0.018 + 0.004 * grain - 0.004 * boot, -0.02, fade)
			else:
				var out := u if side > 0.0 else 1.0 - u
				x = centre + side * (half - 0.085 + 0.25 * out)
				var bank := (0.10 + 0.024 * sin(z * 6.0 + side)) * (1.0 - smoothstep(0.68, 0.97, v + side * 0.035))
				lift = -0.025 + sin(PI * out) * bank
			var q := Vector3(x, 0, z)
			q.y = _snow_level(axis, door * q) - door.origin.y + lift
			return q
		k.tint = Color.WHITE
		k.sheet(5 if track else 2, 28, strip, Kit.HERE, paint if track else snow)
		if track:
			# Only recolour the vertices appended by this sheet.
			var buf: Kit.Buf = k._bufs[paint]
			var first := buf.c.size() - colours.size()
			for j in colours.size(): buf.c[first + j] = colours[j]
	var receiver := Vector3.ZERO
	var latch_y := 0.0
	for side: float in [-1.0, 1.0]:
		var a := Vector3(gate.x + side * GATE_POST, 0, gate.y)
		var b := a + Vector3(side * GATE_RAIL.x, 0, GATE_RAIL.y)
		a.y = _snow_level(axis, door * a) - door.origin.y
		b.y = _snow_level(axis, door * b) - door.origin.y
		_gate_wing(k, a, b, side, accent, white, snow, paint)
		if side == signf(gate.x):
			_letterbox(k, a, gate.x, snow, paint)
			latch_y = _open_gate(k, axis, a, side, accent, white, paint)
		else:
			receiver = a
	_gate_catch(k, receiver, signf(gate.x), latch_y, paint)


## An enamel door in a rolled frame with a hinged brass rain flap.
static func _letterbox(k: Kit, a: Vector3, offset: float, snow: Material, paint: Material) -> void:
	var enamel := Color("913c32") if offset < 0.0 else Color("345857")
	if absf(offset) < 1.0: enamel = enamel.lerp(Color("373e50"), 0.40)
	k.tint = enamel.darkened(0.25)
	k.extrude(Kit.round_rect(0.40, 0.34, 0.034, 2), 0.20, a + Vector3(0, 0.83, 0.18), paint, 0.010)
	k.tint = enamel
	k.extrude(Kit.round_rect(0.367, 0.297, 0.018, 1), 0.024, a + Vector3(0, 0.829, 0.287), paint, 0.006)
	k.tint = Color("342925")
	k.box(Vector3(0.292, 0.058, 0.016), a + Vector3(0, 0.89, 0.301), paint, 0.0)
	k.tint = Color("c39962")
	k.extrude(Kit.round_rect(0.318, 0.049, 0.0), 0.016, Kit.put(a.x, a.y + 0.916, a.z + 0.320, 0, -47), paint, 0.004)
	k.tint = Color("82633c")
	k.tube([a + Vector3(-0.149, 0.931, 0.301), a + Vector3(0.149, 0.931, 0.301)],
			0.0075, Kit.HERE, paint, false, 0, 7)
	k.tint = Color("bc965a")
	k.box(Vector3(0.302, 0.006, 0.017), a + Vector3(0, 0.860, 0.301), paint, 0.0)
	if offset < -1.0: _holiday_post(k, a, paint)
	k.tint = Color("bb935d")
	k.box(Vector3(0.151, 0.069, 0.010), a + Vector3(0, 0.773, 0.303), paint, 0.0)
	k.tint = Color("eee1c5")
	k.box(Vector3(0.128, 0.048, 0.004), a + Vector3(0, 0.773, 0.309), paint, 0.0)
	k.tint = Color("926739")
	var tab := a + Vector3(0, 0.773, 0.312)
	k.quad(tab + Vector3(-0.061, 0.022, 0), tab + Vector3(0, -0.005, 0),
			tab + Vector3(0, -0.010, 0), tab + Vector3(-0.061, 0.017, 0), paint)
	k.quad(tab + Vector3(0, -0.005, 0), tab + Vector3(0.061, 0.022, 0),
			tab + Vector3(0.061, 0.017, 0), tab + Vector3(0, -0.010, 0), paint)
	for side: float in [-1.0, 1.0]:
		k.box(Vector3(0.045, 0.003, 0.002), Kit.put(a.x + side * 0.041, a.y + 0.762, a.z + 0.3115, 0, 0, -side * 25.0), paint, 0.0)
		k.lathe([[0.0035, 0.0], [0, 0.0015]], Kit.put(a.x + side * 0.070, a.y + 0.773, a.z + 0.308, 0, 90), paint, 0.0, 6)
	# Brass lock barrel, dark key slot and rolled hinge knuckles.
	var lock := Kit.put(a.x + 0.136, a.y + 0.777, a.z + 0.297, 0, 90)
	k.tint = Color("443831")
	k.lathe([[0.022, 0], [0.022, 0.006], [0.017, 0.008]], lock, paint, 0.0, 12)
	k.tint = Color("bd995f")
	k.lathe([[0.018, 0.004], [0.018, 0.012], [0.015, 0.014], [0, 0.014]], lock, paint, 0.0, 12)
	k.tint = Color("312721")
	k.box(Vector3(0.004, 0.018, 0.002), lock * Kit.put(0, 0.014, 0, 0, 90, -8), paint, 0.0)
	for y: float in [0.729, 0.902]:
		k.tint = Color("574537")
		k.lathe([[0, -0.032], [0.012, -0.032], [0.012, 0.032], [0, 0.032]],
				a + Vector3(-0.179, y, 0.294), paint, 0.0, 7)
		k.tint = Color("af8753")
		k.box(Vector3(0.029, 0.019, 0.010), a + Vector3(-0.164, y, 0.300), paint, 0.0)
	k.tint = enamel
	k.extrude(Kit.round_rect(0.438, 0.280, 0.012, 1), 0.035, Kit.put(a.x, a.y + 0.997, a.z + 0.202, 0, -90), paint, 0.005)
	k.tint = Color.WHITE
	_gate_drift(k, a + Vector3(0, 1.014, 0.202), 0.438, 0.280, snow)


## A cream card with a red stamp slips under the flap at two houses.
static func _holiday_post(k: Kit, a: Vector3, paint: Material) -> void:
	var f := k.frame
	k.frame = f * Kit.put(a.x - 0.024, a.y + 0.852, a.z + 0.316, 0, -23, -3)
	k.tint = Color("f2e7d2")
	k.box(Vector3(0.186, 0.063, 0.002), Vector3.ZERO, paint, 0.0)
	k.tint = Color("a0322a")
	k.quad(Vector3(-0.082, 0.009, 0.0015), Vector3(-0.057, 0.009, 0.0015),
			Vector3(-0.057, -0.018, 0.0015), Vector3(-0.082, -0.018, 0.0015), paint)
	k.tint = Color("52715f")
	for i in 2:
		var y := 0.002 - i * 0.012
		k.quad(Vector3(-0.019, y, 0.0015), Vector3(0.062 - i * 0.021, y, 0.0015),
				Vector3(0.062 - i * 0.021, y - 0.003, 0.0015), Vector3(-0.019, y - 0.003, 0.0015), paint)
	k.frame = f


## Hang the gate folded back into its own lot, clear of the approach
## and its snow banks. Choose the higher end to clear the slope.
static func _open_gate(k: Kit, axis: PackedFloat32Array, a: Vector3, side: float, accent: Color, white: Material, paint: Material) -> float:
	var f := k.frame
	var hinge := a + Vector3(-side * 0.093, 0, -0.110)
	var yaw := Basis(Vector3.UP, PI * 0.5 - side * (0.58 + 0.09 * sin(a.z * 3.9)))
	var tip := hinge + yaw.x * 1.49
	var lift := maxf(0.0, _snow_level(axis, f * tip) - f.origin.y - a.y)
	var swung := f * Transform3D(yaw, hinge + Vector3.UP * lift)
	for y: float in [0.23, 0.71]:
		# The fixed leaf hugs the arris of the post. Both leaves wrap
		# the same pin, even where the gate has to clear an uphill bank.
		k.frame = f
		k.tint = Color("363c40")
		k.box(Vector3(0.013, 0.135, 0.136), a + Vector3(-side * 0.099, y + lift, -0.035), paint, 0.0)
		k.tint = Color("85755e")
		for dy: float in [-0.039, 0.039]:
			k.lathe([[0.009, -0.001], [0.007, 0.003], [0, 0.0035]],
					Kit.put(a.x - side * 0.105, a.y + lift + y + dy, a.z + 0.010, 0, 0, 90 * side), paint, 0.0, 6)
		k.frame = swung
		k.tint = accent
		k.box(Vector3(1.47, 0.10, 0.060), Vector3(0.765, y, 0), paint, 0.0)
		k.tint = Color("31383b")
		var heel := Vector3(0, y, -side * 0.025)
		k.trim([[0.009, -0.029], [0.176, -0.019], [0.225, -0.019], [0.246, 0],
				[0.225, 0.019], [0.176, 0.019], [0.009, 0.029]],
				[heel + Vector3.BACK * 0.016, heel - Vector3.BACK * 0.016], Vector3.UP, paint, false, 0.0)
		k.tint = Color("505659")
		k.lathe([[0, -0.069], [0.023, -0.069], [0.023, -0.034], [0.027, -0.030],
				[0.027, 0.030], [0.023, 0.034], [0.023, 0.067], [0, 0.071]],
				Vector3(0, y, 0), paint, 0.0, 7)
		k.tint = Color("837663")
		for x: float in [0.067, 0.212]:
			k.lathe([[0.008, -0.001], [0.006, 0.003], [0, 0.0035]],
					Kit.put(x, y, -side * 0.041, 0, -90 * side), paint, 0.0, 6)
		k.lathe([[0.011, 0], [0.011, 0.009], [0, 0.012]], Vector3(0, y + 0.068, 0), paint, 0.0, 7)
	k.tint = accent
	k.box(Vector3(1.47, 0.070, 0.04), Kit.put(0.768, 0.470, 0, 0, 0, 18.2), paint, 0.0)
	k.tint = Color.WHITE
	for j in 9:
		var h := 0.74 + 0.083 * sin(PI * j / 8.0)
		k.box(Vector3(0.115, h, 0.044), Vector3(0.095 + j * 0.168, 0.114 + h * 0.5, side * 0.050), white, 0.0)
	k.tint = Color("383939")
	k.box(Vector3(0.173, 0.037, 0.034), Vector3(1.44, 0.704, side * 0.083), paint, 0.0)
	k.tint = Color.WHITE
	k.frame = f
	return a.y + lift + 0.704


## Fit the keeper to the height of the bar on the open leaf. The two
## ends of the path often sit on different levels.
static func _gate_catch(k: Kit, a: Vector3, side: float, y: float, paint: Material) -> void:
	var f := k.frame
	k.frame = f * Transform3D(Basis.from_scale(Vector3(side, 1, 1)), Vector3(a.x, y, a.z))
	k.tint = Color("424744")
	k.box(Vector3(0.015, 0.183, 0.079), Vector3(0.100, 0, -0.053), paint, 0.0)
	k.tint = Color("30383b")
	k.extrude([[0.048, -0.041], [0.206, -0.041], [0.226, -0.020], [0.226, 0.016],
			[0.212, 0.004], [0.208, -0.019], [0.109, -0.019], [0.098, 0.037], [0.048, 0.037]],
			0.030, Kit.put(0.117, 0, 0, 90), paint, 0.002)
	# The brass tongue falls onto the sloping end of the keeper.
	k.tint = Color("906e45")
	k.extrude([[0.083, 0.030], [0.173, 0.021], [0.199, 0.017], [0.215, 0.006],
			[0.223, 0.014], [0.199, 0.034], [0.098, 0.050], [0.084, 0.047]],
			0.016, Kit.put(0.122, 0, 0, 90), paint, 0.0018)
	k.tint = Color("be9b65")
	for dy: float in [-0.063, 0.063]:
		k.lathe([[0.009, -0.001], [0.007, 0.003], [0, 0.004]],
				Kit.put(0.107, dy, -0.051, 0, 0, -90), paint, 0.0, 6)
	k.lathe([[0.012, -0.006], [0.012, 0.004], [0, 0.006]],
			Kit.put(0.131, 0.039, -0.093, 0, 0, -90), paint, 0.0, 8)
	k.tint = Color.WHITE
	k.frame = f


## The rim of the snow feathers into the cap instead of overhanging it.
static func _gate_drift(k: Kit, at: Vector3, width: float, depth: float, snow: Material) -> void:
	var crown := width < 0.25
	k.sheet(6 if crown else 4, 4, func(u: float, v: float) -> Vector3:
		var x := u * 2.0 - 1.0
		var z := v * 2.0 - 1.0
		var h := pow((1.0 - x * x) * (1.0 - z * z), 0.68) * (1.0 + 0.19 * x - 0.13 * z)
		if crown:
			h *= 0.86 + 0.22 * x * sin(at.x * 4.1) + 0.10 * sin(z * 4.8 + x)
			x *= 1.0 - z * z * 0.18
			z *= 1.0 - x * x * 0.20
		return Vector3(x * width * 0.47, -0.004 + 0.054 * h, z * depth * 0.47), at, snow)


static func _gate_post(k: Kit, a: Vector3, accent: Color, paint: Material) -> void:
	_post_stock(k, paint, a, 0.095, 1.040, -0.18, accent)
	var corners := [a + Vector3(-0.095, 0, 0.095), a + Vector3(0.095, 0, 0.095),
			a + Vector3(0.095, 0, -0.095), a + Vector3(-0.095, 0, -0.095)]
	# Wide drip shoulder over the tarred foot, just below the lower hinge.
	k.tint = accent.darkened(0.23)
	k.trim([[0.010, -0.110], [0.010, 0.133], [0.018, 0.141], [0.018, 0.165],
			[0.014, 0.174], [-0.006, 0.191]], corners, Vector3.UP, paint, true, 0.0)
	# One turned profile for the painted neck and the overhanging white cap.
	k.tint = Color("eee9db")
	k.trim([[-0.006, 1.010], [0.010, 1.020], [0.010, 1.040], [0.022, 1.047],
			[0.028, 1.054], [0.028, 1.068], [0.022, 1.074], [0.028, 1.080],
			[0.028, 1.105], [0.015, 1.125]], corners, Vector3.UP, paint, true, 0.0)
	var buf: Kit.Buf = k._bufs[paint]
	for j in range(buf.c.size() - 80, buf.c.size(), 20):
		for i in 6: buf.c[j + i] = accent.darkened(0.16)
		for i in range(12, 14): buf.c[j + i] = Color("bab6a9")
	k.quad(a + Vector3(-0.110, 1.125, -0.110), a + Vector3(0.110, 1.125, -0.110),
			a + Vector3(0.110, 1.125, 0.110), a + Vector3(-0.110, 1.125, 0.110), paint)


static func _gate_wing(k: Kit, a: Vector3, b: Vector3, side: float, accent: Color, white: Material, snow: Material, paint: Material) -> void:
	# Rails follow the grade back into the garden. Pickets stay plumb.
	var d := (b - a) * side
	var yaw := Basis(Vector3.UP, atan2(-d.z, d.x))
	var slope := yaw * Basis(Vector3.BACK, asin(d.y / d.length()))
	_gate_post(k, a, accent, paint)
	_post_stock(k, paint, b, 0.075, 0.86, -0.18, accent)
	for y: float in [0.24, 0.66]:
		k.box(Vector3(d.length(), 0.095, 0.085), Transform3D(slope, (a + b) * 0.5 + Vector3.UP * y), paint, 0.0)
	k.tint = Color.WHITE
	k.box(Vector3(0.195, 0.054, 0.195), b + Vector3.UP * 0.869, white, 0.0)
	_gate_drift(k, a + Vector3.UP * 1.125, 0.23, 0.23, snow)
	_gate_drift(k, b + Vector3.UP * 0.896, 0.19, 0.19, snow)
	for j in range(1, 8):
		var t := j / 8.0
		var h := 0.82 - 0.105 * sin(PI * t)
		var at := a.lerp(b, t) + yaw * Vector3(0, 0.10, 0.06)
		k.tint = Color("ebe8df").lerp(Color.WHITE, 0.5 + 0.45 * sin(j * 7.9))
		# Plain sawn pale with a narrow flat on its point. Reserve the
		# small radii and extra facets for hardware at the gate opening.
		var front := at + yaw.z * 0.0275
		var rear := at - yaw.z * 0.0275
		var across := yaw.x * 0.0625
		k.trim([[0.0625, 0], [0.0625, h - 0.070], [0.004, h - 0.004],
				[-0.004, h - 0.004], [-0.0625, h - 0.070], [-0.0625, 0]],
				[front, rear], Vector3.UP, white, false, 0.0)
		k.quad(front - across, front + across, rear + across, rear - across, white)
	k.tint = Color.WHITE


static func _louvres(k: Kit, white: Material, paint: Material) -> void:
	k.box(Vector3(1.04, 0.78, 0.10), Vector3(0, 0, 0.036), white, 0.0)
	k.tint = Color("39474a")
	k.box(Vector3(0.84, 0.60, 0.08), Vector3(0, 0, 0.06), paint, 0.0)
	k.tint = Color.WHITE
	for y: float in [-0.15, 0.0, 0.15]:
		k.box(Vector3(0.86, 0.06, 0.095), Kit.put(0, y, 0.11, 0, 25), white, 0.0)


## Walls with a gable, corner boards, and a roof with an overhang, a white edge and thick snow.
static func _body(k: Kit, s: Vector3, at: Vector3, wall: Material, white: Material, snow: Material, paint: Material, street_side: float) -> void:
	# Brick courses stay horizontal even on a wing deeper than it is wide.
	k.grain = Vector3.AXIS_X
	k.box(s + Vector3.UP * 0.55, at + Vector3.UP * (s.y - 0.55) * 0.5, wall, 0.0)
	k.grain = -1
	var peak := s.z * 0.36
	k.extrude([[-s.z * 0.5, 0.0], [s.z * 0.5, 0.0], [0.0, peak]], s.x, Transform3D(Basis(Vector3.UP, PI * 0.5), at + Vector3(0, s.y, 0)), wall, 0.0)
	for x: float in [-1.0, 1.0]: for z: float in [-1.0, 1.0]: k.box(Vector3(0.18, s.y, 0.18), at + Vector3(x * (s.x * 0.5 - 0.05), s.y * 0.5, z * (s.z * 0.5 - 0.05)), white, 0.0)
	for x: float in [-1.0, 1.0]:
		k.box(Vector3(0.16, 0.17, s.z + 0.14), at + Vector3(x * s.x * 0.5, s.y - 0.025, 0), white, 0.0)
	var slope := atan2(peak, s.z * 0.5)
	var run := s.z * 0.5 + 0.42
	var len := run / cos(slope)
	var ridge := s.y + peak + 0.025
	var eaves := ridge - run * 0.72
	var base := k.frame
	var half := s.x * 0.5
	for e: float in [-1.0, 1.0]:
		var on := Transform3D(Basis(Vector3.RIGHT, slope * e), at + Vector3(0, (ridge + eaves) * 0.5, e * run * 0.5))
		k.frame = base
		k.tint = Color("403c39")
		k.box(Vector3(s.x + 0.86, 0.14, len - 0.02), on * Kit.put(0, -0.025, -e * 0.04), paint, 0.0)
		k.frame = base * Transform3D(Basis(Vector3.UP, PI if e < 0.0 else 0.0), at + Vector3(0, eaves, e * run))
		_rainwater(k, half, eaves, e == street_side, white, paint)
		# One mitred bargeboard from eave to eave. The inboard end of
		# the low roof dies inside the main house.
		if at.x * e < 0.0: continue
		k.frame = base * Transform3D(Basis(Vector3.UP, PI * 0.5 * e), at + Vector3(e * (half + 0.422), ridge, 0))
		var tip := run - 0.019
		var fall := -0.72 * tip
		# A level cut meets the fascia instead of leaving a projecting point.
		var toe := fall - 0.169
		k.tint = Color.WHITE
		k.extrude([[-tip, toe], [-tip + 0.032, toe], [0, -0.192], [tip - 0.032, toe], [tip, toe],
				[tip, fall + 0.075], [0, 0.075], [-tip, fall + 0.075]], 0.080, Kit.HERE, white, 0.003)
		var pitch := [Vector3(-tip, fall, 0), Vector3.ZERO, Vector3(tip, fall, 0)]
		k.tint = Color("d4c7ad")
		k.trim([[0.143, 0.034], [0.140, 0.048], [0.114, 0.048], [0.104, 0.033]],
				pitch, Vector3.BACK, paint, false, 0.0)
		k.tint = Color("6875775c")
		k.trim([[-0.013, 0.033], [-0.015, 0.050], [-0.083, 0.050], [-0.090, 0.036],
				[-0.090, -0.046], [-0.044, -0.053]], pitch, Vector3.BACK, paint, false, 0.0)
	k.frame = base
	k.tint = Color("505b5e5c")
	var crest := at + Vector3.UP * ridge
	var reach := Vector3.RIGHT * (half + 0.474)
	k.trim([[0.23, -0.10], [0.23, -0.062], [0.105, 0.034], [0.073, 0.113], [0.0, 0.146],
			[-0.073, 0.113], [-0.105, 0.034], [-0.23, -0.062], [-0.23, -0.10], [0, 0.015]],
			[crest - reach, crest + reach], Vector3.UP, paint, false, 0.0)
	k.tint = Color.WHITE
	# Reserve two rows for the snow's rolled edge. The last one turns
	# back under the drip edge, remaining seated even at the gables.
	var steps := 22 if s.x > 5.0 else 12
	var cover := func(u: float, v: float) -> Vector3:
		var col := roundi(u * steps)
		var rim := col == 0 or col == steps
		var x := (u - 0.5) * (s.x + 0.82) if rim else ((col - 1.0) / (steps - 2.0) - 0.5) * (s.x + 0.61)
		var row := roundi(v * 16.0) - 8
		var z := row * (run - 0.16) / 6.0
		var ripple := sin(x * 2.1 + z + base.origin.x)
		if rim: x += signf(x) * 0.012 * ripple
		if absi(row) == 8:
			return Vector3(x, eaves + 0.004, signf(z) * (run - 0.046 + 0.011 * ripple))
		if absi(row) == 7:
			return Vector3(x, eaves + (0.081 if rim else 0.187 + 0.024 * ripple), signf(z) * (run + (-0.012 if rim else 0.013 + 0.028 * ripple)))
		var drift := 0.16 + 0.09 * absf(z) / run + 0.025 * ripple
		return Vector3(x, ridge - 0.72 * absf(z) + 0.065 + (0.021 * ripple if rim else drift), z)
	k.sheet(steps, 16, cover, at, snow)


## Coordinates are measured from the eave, +Z towards the street or the
## back garden. Keep the rolled zinc edge inside the old fascia outline.
static func _rainwater(k: Kit, half: float, eaves: float, street: bool, white: Material, paint: Material) -> void:
	k.tint = Color.WHITE
	k.box(Vector3(half * 2.0 + 0.83, 0.232, 0.086), Vector3(0, -0.037, -0.068), white, 0.0)
	var reach := Vector3.RIGHT * (half + 0.431)
	k.tint = Color("7984855c")
	k.trim([[-0.036, -0.062], [-0.007, -0.090], [0.030, -0.101], [0.072, -0.090],
			[0.098, -0.053], [0.098, -0.011], [0.108, -0.007], [0.110, 0.004],
			[0.101, 0.011], [0.090, 0.007], [0.089, -0.046], [0.067, -0.082],
			[0.030, -0.092], [-0.004, -0.078], [-0.032, -0.025]],
			[-reach, reach], Vector3.UP, paint, false, 0.0)
	# A folded zinc stop at each end and a drip flashing behind the snow.
	k.tint = Color("57666b5c")
	for side: float in [-1.0, 1.0]:
		var x := side * (half + 0.431)
		k.trim([[-0.037, -0.063], [-0.011, -0.095], [0.031, -0.107], [0.074, -0.095],
				[0.103, -0.054], [0.106, 0.011], [0.067, 0.014], [0.012, 0.063], [-0.033, 0.063]],
				[Vector3(x - 0.009, 0, 0), Vector3(x + 0.009, 0, 0)], Vector3.UP, paint, false, 0.0)
	k.trim([[-0.034, 0.035], [0.009, 0.007], [0.018, 0.013], [0.014, 0.055], [-0.046, 0.091]],
			[-reach, reach], Vector3.UP, paint, false, 0.0)
	var down := half - 0.185
	if not street:
		k.tint = Color("6e77795c")
		k.tube([Vector3(down, -0.066, 0.031), Vector3(down, -0.25, 0.031),
				Vector3(down, -0.52, -0.345), Vector3(down, -eaves - 0.45, -0.345)], 0.052, Kit.HERE, paint, false, 0, 6)
		k.tint = Color.WHITE
		return
	# The strap irons curl around the pan, disappearing behind the bead.
	var count := 8 if half > 3.0 else 3
	var span := minf(1.60, (half * 2.0 + 0.56) / (count - 1))
	k.tint = Color("474d4e5c")
	for i in count:
		var x := (i - 0.5 * (count - 1)) * span
		k.trim([[-0.039, -0.081], [-0.014, -0.101], [0.030, -0.113], [0.079, -0.098],
				[0.106, -0.057], [0.106, -0.006], [0.094, -0.004], [0.087, -0.053],
				[0.064, -0.086], [0.028, -0.096], [-0.030, -0.065]],
				[Vector3(x - 0.019, 0, 0), Vector3(x + 0.019, 0, 0)], Vector3.UP, paint, false, 0.0)
	# Double bend, outlet ferrule, then a stand-off from the corner board.
	k.tint = Color("8290925c")
	k.tube([Vector3(down, -0.138, 0.031), Vector3(down, -0.221, 0.031), Vector3(down, -0.285, -0.008),
			Vector3(down, -0.481, -0.305), Vector3(down, -0.549, -0.345), Vector3(down, -0.618, -0.345),
			Vector3(down, -eaves - 0.45, -0.345)], 0.052, Kit.HERE, paint, false, 0, 8)
	k.tint = Color("5a696e5c")
	k.lathe([[0.048, -0.184], [0.061, -0.178], [0.061, -0.145], [0.055, -0.136],
			[0.066, -0.081], [0.064, -0.067]], Vector3(down, 0, 0.031), paint, 0.0, 8)
	var clips := [1.5 - eaves, -0.77] if eaves > 3.0 else [1.5 - eaves]
	for y: float in clips:
		var p := Vector3(down, y, -0.345)
		k.tint = Color("434a4b5c")
		k.box(Vector3(0.095, 0.095, 0.051), p - Vector3.BACK * 0.054, paint, 0.0)
		k.lathe([[0.050, -0.025], [0.061, -0.019], [0.061, 0.019], [0.050, 0.025]], p, paint, 0.0, 8)
		k.tint = Color("aaada75c")
		k.lathe([[0.010, 0.054], [0.010, 0.064], [0, 0.066]], Kit.put(p.x, p.y, p.z, 0, 90), paint, 0.0, 5)
	k.tint = Color.WHITE


## Fold the flashing to the same pitch as the blanket of snow. A darker
## throat under the rolled clay rim closes each flue when seen from above.
static func _chimney(k: Kit, s: Vector3, brick: Material, snow: Material, paint: Material) -> void:
	var base := k.frame
	var stack := Vector3(s.x * 0.28, s.y + s.z * 0.36 * 0.92, 0.5)
	k.frame = base * Transform3D(Basis.IDENTITY, stack)
	k.grain = Vector3.AXIS_X
	k.box(Vector3(0.7, 1.9, 0.6), Kit.HERE, brick, 0.0)
	k.box(Vector3(0.760, 0.090, 0.66), Vector3.UP * 0.782, brick, 0.0)
	k.grain = -1
	var line := s.y + s.z * 0.36 + 0.25 - stack.y - 0.72 * stack.z
	k.tint = Color("6671745c")
	k.trim([[0.088, -0.110], [0.042, 0.008], [0.018, 0.036], [0.018, 0.159],
			[0.034, 0.168], [0.034, 0.194], [-0.012, 0.202]],
			[Vector3(-0.35, line - 0.216, 0.30), Vector3(0.35, line - 0.216, 0.30),
			Vector3(0.35, line + 0.216, -0.30), Vector3(-0.35, line + 0.216, -0.30)],
			Vector3.UP, paint, true, 0.0)
	k.tint = Color("584a42")
	k.box(Vector3(0.84, 0.14, 0.74), Vector3.UP * 0.91, paint, 0.0)
	k.tint = Color.WHITE
	var drift := func(u: float, v: float) -> Vector3:
		var x := (u - 0.5) * 0.88
		var z := (v - 0.5) * 0.77
		var rim := absf(x) > 0.4 or absf(z) > 0.36
		var h := 1.097 - 0.19 * z * z - 0.10 * x * x + 0.018 * sin(x * 12.0 + z * 5.0)
		if absf(x) > 0.32 or absf(z) > 0.28: h -= 0.024
		if rim: h = 0.964
		return Vector3(clampf(x, -0.398, 0.398), h, clampf(z, -0.353, 0.353))
	k.sheet(8, 8, drift, Kit.HERE, snow)
	var shift := k.shift
	k.shift = false
	for x: float in [-0.17, 0.17]:
		var pot := Vector3.RIGHT * x
		k.tint = Color("91554247") if x > 0 else Color("9b5c4447")
		k.lathe([[0.121, 1.024], [0.118, 1.135], [0.102, 1.154], [0.092, 1.368],
				[0.116, 1.389], [0.116, 1.464], [0.108, 1.490], [0.074, 1.490]],
				pot, paint, 0.0, 16)
		k.tint = Color("211c1b")
		k.lathe([[0.074, 1.490], [0.071, 1.329], [0.0, 1.329]], pot, paint, 0.0, 16)
	k.shift = shift
	k.tint = Color.WHITE
	k.frame = base


## The ground between neighbouring crowns remains visible through an
## upstairs window. Knit the lower growth together, then stagger individual
## spruce and pine in front of it. Both ranks still cost one draw each.
func _far_woods() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 9
	noise.frequency = 1.0
	for layer in 2:
		# Keep the original 1,501 samples per rank in the garden sequence.
		var toss := PackedFloat32Array()
		toss.resize(1501)
		for i in toss.size(): toss[i] = _rng.randf_range(0.0, 1.0)
		var woods := ShaderMaterial.new()
		woods.shader = preload("res://shaders/house/woodland.gdshader")
		woods.set_shader_parameter("far_rank", float(layer))
		var r := 78.0 + 22.0 * layer
		var stride := 5 - layer
		var count := 1500 / stride
		var dark := Color("2d433e") if layer == 0 else Color("414f54")
		var frost := Color("51645d") if layer == 0 else Color("647274")
		var verge := PackedVector3Array()
		var heights := PackedFloat32Array()
		var clumps := PackedFloat32Array()
		for i in count:
			var j := i * stride
			var a := TAU * (i + 0.71 * (toss[j] - 0.5)) / count
			var c := Vector2(cos(a), sin(a))
			var land := Vector2(-c.x, c.y)
			var shift := Vector2(layer * 5.0, 0)
			var hill := 2.45 * noise.get_noise_2dv(land * 2.2 + shift) + 1.38 * noise.get_noise_2dv(land * 8.0)
			var grove := smoothstep(-0.32, 0.32, noise.get_noise_2dv(land * 14.0 + shift))
			# The continuous edge is buried in most snowbanks. Knee-high at
			# most, it closes only the gaps at the far edge of the terrain.
			var low := 0.44 + 0.21 * toss[j + 2] + 0.067 * grove
			var seedling := toss[j + 1]
			var h := 3.45 + 1.92 * layer + hill + 2.34 * grove + 0.80 * (seedling - 0.5) + 1.90 * pow(seedling, 4.0)
			verge.append(Vector3(c.x * r, low, c.y * r))
			heights.append(maxf(2.28 + 0.79 * layer, h))
			clumps.append(grove)
		var edge := func(u: float, v: float) -> Vector3:
			var p := verge[roundi(u * count) % count]
			p.y = lerpf(p.y, -1.5, v)
			return p
		var k := Kit.new()
		k.shift = false
		k.sheet(count, 1, edge, Kit.HERE, woods)
		var buf: Kit.Buf = k._bufs[woods]
		for i in buf.v.size():
			var u := (i % (count + 1)) % count
			var top := 1.0 - buf.uv[i].y
			var shade := dark.lerp(frost, 0.12 + 0.34 * toss[u * stride] + 0.16 * top)
			buf.c[i] = Color(shade, 0.0)
			buf.uv[i] = Vector2(-1.0, top)
		for i in count:
			var j := i * stride
			var turn := TAU * toss[j + 3] + 0.71 * i
			var bulk := toss[j + 4] if layer == 0 else toss[(j + 83) % 1500]
			var width := clampf(heights[i] * (0.156 + 0.10 * bulk + 0.025 * clumps[i]), 0.70, 1.86)
			var depth := toss[j + 2]
			var p := Vector3(verge[i].x, 0, verge[i].z) * (1.0 - (0.62 + 3.18 * depth) / r)
			var hue := dark.lerp(frost, 0.42 * clumps[i] + 0.5 * (1.0 - depth) + 0.08 * toss[j + 3])
			var ice := smoothstep(-0.76, 0.84, sin(turn + toss[1500] * TAU))
			# Each tier moved to a taller leader comes off its neighbour.
			# The pair of ranks always averages five tiers, 22,275 triangles
			# including the verge and the smaller trees between the leaders.
			var next := (i + 1) % count
			var tiers := 5 + int(toss[j + 1] > 0.5) - int(toss[next * stride + 1] > 0.5)
			_wood_crown(buf, p, heights[i], width, turn, hue, ice, tiers)
			var growth := toss[(j + 61) % 1500]
			var foot := verge[i].lerp(verge[next], 0.29 + 0.42 * toss[(j + 37) % 1500])
			foot.y = 0.0
			foot *= 1.0 - (0.79 + 5.54 * toss[(j + 26) % 1500]) / r
			var high := 0.87 + 0.29 * layer + 0.61 * clumps[i] + 1.86 * pow(growth, 1.6)
			_wood_sapling(buf, foot, high, turn, hue, 0.63 * (1.0 - ice))
		k.build(self, "Woods%d" % layer, Kit.HERE, false)


## A bowed stem carries staggered pairs of drooping boughs. A shared
## central spine gives each crown a light and a dark side at low sun.
static func _wood_crown(buf: Kit.Buf, foot: Vector3, h: float, width: float, turn: float, hue: Color, ice: float, tiers: int) -> void:
	var front := -foot.normalized()
	var along := Vector3.UP.cross(front)
	var lean := width * 0.42 * sin(turn * 3.07)
	var spine := buf.v.size()
	_wood_point(buf, foot + along * lean + Vector3.UP * h, front + Vector3.UP * 0.45,
			0.5, 1.0, hue.lightened(0.045), ice * 0.73)
	for level in range(1, tiers + 1):
		var down := level / float(tiers)
		var y := 1.0 - down * 0.89 + 0.027 * sin(turn + level) * sin(PI * down)
		var span := pow(down, 0.78 + 0.28 * cos(turn))
		var centre := foot + along * (lean * y + width * 0.047 * sin(level + turn))
		var fork := buf.v.size()
		var v := 0.0 if level == tiers else y
		_wood_point(buf, centre + front * (width * span * 0.24) + Vector3.UP * (v * h),
				front + Vector3.UP * 0.15, 0.5, v, hue.darkened(0.12 * down), 0.0)
		for side: float in [-1.0, 1.0]:
			var wave := sin(turn + 2.38 * level + side * 1.3)
			var sway := sin(turn * 2.13 + side * 1.38 * level)
			var reach := side * span * (0.77 + 0.12 * wave + 0.11 * sway)
			var spread := along * (width * reach)
			var drop := y - (0.17 + 0.124 * sway) / tiers if level < tiers else 0.0
			var outer := buf.v.size()
			var bough := front + along * (side * 0.65)
			_wood_point(buf, centre + spread + Vector3.UP * (drop * h), bough + Vector3.UP * 0.46,
					0.5 + 0.5 * reach, drop, hue.lightened(0.024 + 0.014 * wave), ice * (0.65 + 0.35 * wave))
			if level > 1:
				if side < 0.0: buf.tri.append(Vector3(spine, outer, spine + 2))
				else: buf.tri.append(Vector3(spine, spine + 4, outer))
			# The last shelf disappears straight into the snow.
			if level == tiers:
				if side < 0.0: buf.tri.append(Vector3(spine, fork, outer))
				else: buf.tri.append(Vector3(spine, outer, fork))
				continue
			var notch := y + 0.045 * wave / tiers
			var tuck := 0.50 + 0.10 * cos(turn - side * level * 2.3)
			_wood_point(buf, centre + spread * tuck + Vector3.UP * (notch * h), bough + Vector3.UP * 0.11,
					0.5 + 0.50 * tuck * reach, notch, hue.darkened(0.08), 0.0)
			if side < 0.0:
				buf.tri.append(Vector3(spine, outer + 1, outer))
				buf.tri.append(Vector3(spine, fork, outer + 1))
			else:
				buf.tri.append(Vector3(spine, outer, outer + 1))
				buf.tri.append(Vector3(spine, outer + 1, fork))
		spine = fork


## A young fir needs only two whorls to break up a clearing. The lower
## skirt reaches the ground even where the snow thins out.
static func _wood_sapling(buf: Kit.Buf, foot: Vector3, h: float, turn: float, hue: Color, ice: float) -> void:
	var front := -foot.normalized()
	var along := Vector3.UP.cross(front)
	var width := 0.24 + h * (0.29 + 0.067 * sin(turn))
	var start := buf.v.size()
	var tip := foot + along * (0.21 * width * cos(turn)) + Vector3.UP * h
	_wood_point(buf, tip, front + Vector3.UP * 0.45, 0.5, 1.0, hue, ice)
	for side: float in [-1.0, 1.0]:
		var wave := sin(turn * 2.3 + side)
		var spread := along * (width * side)
		var out := front + along * (side * 0.63)
		var shelf := 0.41 + wave * 0.09
		_wood_point(buf, foot + spread * (0.72 + 0.08 * wave) + Vector3.UP * (h * shelf),
				out + Vector3.UP * 0.42, 0.5 + 0.36 * side, shelf, hue, ice)
		_wood_point(buf, foot + spread * 0.36 + Vector3.UP * (h * (shelf + 0.10)),
				out + Vector3.UP * 0.12, 0.5 + 0.18 * side, shelf + 0.10, hue.darkened(0.09), 0.0)
		_wood_point(buf, foot + spread * (0.91 - 0.09 * wave), out, 0.5 + 0.5 * side, 0.0, hue.darkened(0.12), 0.0)
	buf.tri.append(Vector3(start, start + 2, start + 1))
	buf.tri.append(Vector3(start, start + 5, start + 2))
	buf.tri.append(Vector3(start, start + 4, start + 5))
	buf.tri.append(Vector3(start + 2, start + 5, start + 6))
	buf.tri.append(Vector3(start + 2, start + 6, start + 3))


## UVs run from the skirt to the tip. Alpha is accumulated snow, with
## bare notches between shelves, on an entirely opaque material.
static func _wood_point(buf: Kit.Buf, p: Vector3, facing: Vector3, u: float, v: float, hue: Color, ice: float) -> void:
	var tangent := Vector3.UP.cross(facing).normalized()
	buf.v.append(p)
	buf.n.append(facing.normalized())
	buf.t.append(Vector4(tangent.x, tangent.y, tangent.z, -1.0))
	buf.uv.append(Vector2(u, v))
	buf.c.append(Color(hue, ice))


func _street_lamp() -> void:
	var k := Kit.new()
	# The white glass, ironwork and small patches of settled snow use
	# two surfaces. Keep the light at the centre of the original lantern.
	var iron := mat(&"", Color.WHITE, 0.0)
	var p := Vector3(-3.1, 0, 17.4)
	p.y = height(p.x, p.z)
	k.frame = Transform3D(Basis.IDENTITY, p)
	_lamp_standard(k, iron)
	_lamp_lantern(k, iron)
	var n := Node3D.new()
	n.name = "StreetLamp"
	add_child(n)
	k.build(n, "Body", Kit.HERE, false)
	# Only the post and hood cast. The small stays and the glass must
	# never obstruct the spotlight shining from inside the lantern.
	var shade := Kit.new()
	shade.frame = k.frame
	shade.tube([Vector3(0, -0.08, 0), Vector3(0, 0.65, 0), Vector3(0, 0.90, 0), Vector3(0, 4.68, 0)],
			[0.134, 0.092, 0.058, 0.043], Kit.HERE, iron, false, 0, 8)
	shade.lathe([[0, 5.067], [0.29, 5.067], [0.23, 5.130], [0.0, 5.25]], Kit.HERE, iron, 0.0, 8)
	shade.build(n, "Shade").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	if World.light: World.light.add_street(&"street", n, p + Vector3(0, 4.9, 0))


## A tapered cast standard with a stepped foot buried below the snow.
static func _lamp_standard(k: Kit, iron: Material) -> void:
	k.tint = Color("283437")
	k.lathe([[0.156, -0.13], [0.156, 0.087], [0.147, 0.103], [0.133, 0.107],
			[0.133, 0.130], [0.143, 0.139], [0.143, 0.158], [0.124, 0.176],
			[0.109, 0.181], [0.099, 0.239], [0.092, 0.559], [0.109, 0.568],
			[0.109, 0.589], [0.090, 0.621], [0.087, 0.703], [0.063, 0.788],
			[0.056, 0.842], [0.042, 4.584]], Kit.HERE, iron, 0.0, 12)
	k.tint = Color("445152")
	k.lathe([[0.059, 0.784], [0.079, 0.794], [0.080, 0.813], [0.067, 0.826],
			[0.067, 0.848], [0.055, 0.852]], Kit.HERE, iron, 0.0, 12)
	# A service hatch faces the street, with a pair of bronze studs.
	k.tint = Color("1e282b")
	k.extrude(Kit.round_rect(0.119, 0.264, 0.024, 2), 0.036, Vector3(0, 0.388, -0.088), iron, 0.005, true)
	k.tint = Color("394344")
	k.extrude(Kit.round_rect(0.100, 0.242, 0.020, 2), 0.013, Vector3(0, 0.388, -0.105), iron, 0.003, true)
	k.tint = Color("a48357")
	for y: float in [0.291, 0.485]:
		k.lathe([[0.010, 0], [0.010, 0.006], [0, 0.007]], Kit.put(0, y, -0.110, 0, -90), iron, 0.0, 6)
	k.tint = Color("263133")
	k.lathe([[0.038, 4.490], [0.065, 4.495], [0.065, 4.520], [0.052, 4.531],
			[0.053, 4.563], [0.088, 4.610], [0.094, 4.649], [0.145, 4.700],
			[0.179, 4.708], [0.181, 4.744], [0.153, 4.757], [0, 4.757]], Kit.HERE, iron, 0.0, 12)
	k.tint = Color("ae8751")
	k.lathe([[0.077, 4.605], [0.098, 4.614], [0.098, 4.627], [0.086, 4.630]], Kit.HERE, iron, 0.0, 12)
	k.tint = Color.WHITE


## Six flat panes are captured by the corner stays and the two galleries.
static func _lamp_lantern(k: Kit, iron: Material) -> void:
	var glow := Fixtures.glow_mat(Color(1.0, 0.63, 0.28)) as ShaderMaterial
	glow.set_shader_parameter("strength", 0.18)
	for i in 6:
		var a := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 6.0)
		var b := Vector3.RIGHT.rotated(Vector3.UP, (i + 1) * TAU / 6.0)
		var foot := Vector3.UP * 4.75
		var crown := Vector3.UP * 5.05
		k.tint = Color.WHITE
		k.quad(crown + a * 0.20, crown + b * 0.20, foot + b * 0.16, foot + a * 0.16, glow)
		k.tint = Color("2a3739")
		k.tube([foot + a * 0.162 - Vector3.UP * 0.012, crown + a * 0.203],
				[0.013, 0.016], Kit.HERE, iron, false, 0, 6)
		k.box(Vector3(0.208, 0.014, 0.014), Kit.put(0, 4.979, 0, i * 60.0)
				* Kit.put(0, 0, 0.166), iron, 0.0)
	k.tint = Color("2c393d")
	k.lathe([[0.0, 5.034], [0.203, 5.034], [0.222, 5.044], [0.224, 5.064],
			[0.291, 5.064], [0.300, 5.077], [0.300, 5.096], [0.257, 5.104],
			[0.216, 5.143], [0.096, 5.218], [0.061, 5.227], [0, 5.228]], Kit.HERE, iron, 0.0, 12)
	k.tint = Color("e5ebf1")
	k.lathe([[0.279, 5.089], [0.299, 5.098], [0.287, 5.119], [0.237, 5.156],
			[0.158, 5.218], [0.100, 5.246], [0.054, 5.254], [0.034, 5.231]], Kit.HERE, iron, 0.0, 12)
	k.tint = Color("263334")
	k.lathe([[0.046, 5.218], [0.046, 5.257], [0.057, 5.263], [0.056, 5.276],
			[0.032, 5.287], [0.029, 5.303], [0.040, 5.331], [0.036, 5.351],
			[0.019, 5.371], [0.0, 5.380]], Kit.HERE, iron, 0.0, 10)
	k.tint = Color.WHITE


## How many neighbours have light: many in the evening, one at night.
func _evening() -> void:
	var h := World.clock.hour if World.clock else 12.0
	var share := 0.0
	if h > 16.2: share = 0.62
	if h > 22.0: share = 0.25
	if h > 23.5 or h < 5.5: share = 0.05
	elif h < 8.0: share = 0.4
	_window_mat.set_shader_parameter("lights", share)


# =====================================================================  falling snow
func _snow_in_the_air() -> void:
	var out := GPUParticlesCollisionBox3D.new()       # no flakes inside of the house
	out.size = Vector3(Plan.BOUNDS.size.x + Plan.OUTER * 2.0, 4.0, Plan.BOUNDS.size.y + Plan.OUTER * 2.0)
	out.position.y = 1.4
	add_child(out)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/house/flake.gdshader")
	var q := QuadMesh.new()
	q.size = Vector2(0.022, 0.022)
	q.material = m
	for b: Array in [[Vector3(-1.0, 2.6, 10.4), Vector3(13, 3.2, 4.8), 2600], [Vector3(-10.4, 2.6, 0), Vector3(3.3, 3.2, 6), 1100], [Vector3(10.4, 2.6, 0), Vector3(3.3, 3.2, 6), 1100], [Vector3(0, 2.6, -8.8), Vector3(9, 3.2, 3.2), 1100]]:
		var g := GPUParticles3D.new()
		g.name = "Flakes"
		g.position = b[0]
		g.amount = b[2]
		g.lifetime = 7.0
		g.preprocess = 7.0
		g.fixed_fps = 0
		g.interpolate = false
		g.visibility_aabb = AABB(-b[1] - Vector3.ONE * 2.0, (b[1] + Vector3.ONE * 2.0) * 2.0)
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var p := ParticleProcessMaterial.new()
		p.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		p.emission_box_extents = b[1]
		p.direction = Vector3(0.3, -1, 0.1)
		p.spread = 12.0
		p.initial_velocity_min = 0.45
		p.initial_velocity_max = 0.85
		p.gravity = Vector3.ZERO
		p.scale_min = 0.5
		p.scale_max = 1.3
		p.collision_mode = ParticleProcessMaterial.COLLISION_HIDE_ON_CONTACT
		p.turbulence_enabled = true
		p.turbulence_noise_strength = 0.35
		p.turbulence_noise_scale = 3.0
		p.turbulence_influence_min = 0.03
		p.turbulence_influence_max = 0.08
		g.process_material = p
		g.draw_pass_1 = q
		add_child(g)
		_flakes.append(g)


func set_snowfall(v: float) -> void:
	snowfall = clampf(v, 0.0, 1.0)
	if World.light: World.light.overcast = smoothstep(0.2, 0.7, snowfall)
	for g in _flakes:
		g.amount_ratio = snowfall
		g.emitting = snowfall > 0.01
