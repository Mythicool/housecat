class_name Garden
extends Node3D
## What stands outside of the windows: snow, fence, bare trees, firs, bushes, a bird feeder, neighbour houses, a street lamp, falling snow. World.house.garden.
## It is only seen through glass, so it is simple. snowfall 0..1 changes how much snow is in the air, and how thick the clouds are.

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


func _ready() -> void:
	name = "Garden"
	_rng.seed = 2112
	var axis := PackedFloat32Array()
	for n in SNOW_CELLS + 1:
		axis.append(_snow_axis((n / float(SNOW_CELLS) - 0.5) * 2.0))
	var ground := _snow_cover(axis)
	_fence(axis)
	_trees()
	_bushes()
	_feeder()
	_roof()
	_neighbours(ground, axis)
	_far_woods()
	_street_lamp()
	_snow_in_the_air()
	set_snowfall(snowfall)
	Bus.hour_passed.connect(func(_h: int, _d: int) -> void: _evening())
	_evening()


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
	var oak := mat(&"oak", Color(0.67, 0.67, 0.66), 0.16)
	k.extrude([[-0.045, 0.0], [0.045, 0.0], [0.045, 1.02], [0.0, 1.10], [-0.045, 1.02]], 0.024, Kit.HERE, oak, 0.003, true)
	var stock: Kit.Buf = k._bufs[oak]
	for i in stock.v.size():
		if stock.v[i].y < 0.05: stock.c[i] = Color("c8c5c0")
	# Separate the two instanced surfaces so the wind can strip some caps
	# entirely. The boards, caps and rail assembly still take three draws.
	var boards := Kit.spread(self, "Fence", k.mesh(), []).multimesh
	boards.use_colors = true
	boards.instance_count = 2 * (int(FENCE.size.x / PICKET_PITCH) + int(FENCE.size.y / PICKET_PITCH))
	var caps := []
	var rails := Kit.new()
	var wood := mat(&"oak", Color(0.56, 0.56, 0.56), 1.0)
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
			_fence_bay(rails, wood, p.distance_to(q), q.y - p.y)
			# Distribute the original board count between posts, leaving
			# clearance on each end even when the stock leans a little.
			var count := roundi(n * (j + 1.0) / m) - roundi(n * j / float(m))
			for i in count:
				var base := p.lerp(q, (i + 1.0) / (count + 1.0))
				var top := base.y + 1.04 + wear.randf_range(-0.016, 0.016)
				base.y = _snow_level(axis, base) - 0.065
				# One draw from the shared stream per picket, as before.
				var lean := _rng.randf_range(-0.03, 0.03) * 0.53
				var size := Vector3(wear.randf_range(0.96, 1.04), (top - base.y) / 1.10, 1.0)
				var basis := facing * Basis(Vector3.BACK, lean)
				if wear.randf() < 0.5: basis *= Basis(Vector3.UP, PI)
				var board := Transform3D(basis.scaled_local(size), base)
				boards.set_instance_transform(index, board)
				boards.set_instance_color(index, Color("d8d6cf").lerp(Color.WHITE, wear.randf()))
				var cover := clampf(0.54 + sin(index * 0.61) * 0.29 + wear.randf_range(-0.45, 0.45), 0.0, 1.0)
				if cover > 0.22:
					var extent := 0.52 + cover * 0.54
					var pad := Basis.from_scale(Vector3(extent, extent, 0.73 + 0.36 * cover))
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


## Each bay owns its starting post, including at the four corners. The rails
## meet the inside faces of the pickets and run into both post mortises.
static func _fence_bay(k: Kit, wood: Material, length: float, rise: float) -> void:
	k.box(Vector3(0.128, 1.19, 0.128), Vector3(0, 0.46, 0), wood, 0.0)
	# A narrow collar casts a dark line under the chamfered cap.
	k.tint = Color("ad9f91")
	k.box(Vector3(0.138, 0.018, 0.138), Vector3(0, 1.056, 0), wood, 0.0)
	k.tint = Color.WHITE
	var crown := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 1.085, 0))
	k.extrude(Kit.round_rect(0.154, 0.154, 0.008, 1), 0.044, crown, wood, 0.005)
	k.sheet(4, 4, func(u: float, v: float) -> Vector3:
		var x := u * 2.0 - 1.0
		var z := v * 2.0 - 1.0
		var drift := (1.0 - x * x) * (1.0 - z * z) * (1.0 + 0.32 * x - 0.17 * z)
		return Vector3(x * 0.072, 1.102 + 0.034 * drift, z * 0.072), Kit.HERE, wood)
	var pitch := Basis(Vector3.BACK, asin(rise / length))
	for h: float in [0.28, 0.80]:
		var at := Transform3D(pitch, pitch.x * length * 0.5 + Vector3(0, h, -0.032))
		k.box(Vector3(length, 0.082, 0.048), at, wood, 0.0)
		k.sheet(5, 2, func(u: float, v: float) -> Vector3:
			var dust := 0.012 + 0.005 * sin(11.0 * u + h * 7.0)
			return Vector3((u - 0.5) * length, 0.039 + dust * sin(PI * v), (v - 0.5) * 0.047),
			at, wood)
		k.tint = Color("55555b")
		k.tube([Vector3(0, h, -0.060), Vector3(0, h, -0.068), Vector3(0, h, -0.070)],
				[0.015, 0.014, 0.0], Kit.HERE, wood, false, 0, 6)
		k.tint = Color.WHITE


# =====================================================================  trees
func _trees() -> void:
	# Finer plates, with less relief on the narrow stems.
	var bark := mat(&"bark", Color(0.82, 0.81, 0.80), 0.82, 0.42)
	bark.set_shader_parameter("tree_bark", true)
	bark.set_shader_parameter("gain", float(bark.get_shader_parameter("gain")) * 2.4)
	var kinds: Array[Mesh] = []
	for i in 2:
		var k := Kit.new()
		_branch(k, bark, Vector3.ZERO, Vector3(_rng.randf_range(-0.08, 0.08), 1, _rng.randf_range(-0.08, 0.08)).normalized(), 2.1, 0.125 + 0.02 * i, 0, [], [])
		kinds.append(k.mesh())
	var spots := [[], []]
	for s: Array in BARE_SPOTS:
		var p: Vector3 = s[0]
		p.y = height(p.x, p.z) - 0.05
		spots[s[1]].append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * float(s[2])), p))
	for i in 2: Kit.spread(self, "BareTree%d" % i, kinds[i], spots[i])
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
		firs[2 if Vector2(p.x, p.z).length() > 24.0 else firs[0].size() % 2 if firs[0].size() <= firs[1].size() else 1].append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(1, _rng.randf_range(0.95, 1.2), 1) * float(s[1])), p))
	for i in 3: Kit.spread(self, "Firs%d" % i, fir[i], firs[i])


func _branch(k: Kit, m: ShaderMaterial, from: Vector3, dir: Vector3, length: float, r: float, depth: int,
		spine: Array, widths: Array, parent_axis := Vector3.ZERO) -> void:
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
			widths.append(r * 0.65)
	# Skip a ring on fine twigs but keep the last segment intact for
	# the lateral shoot. Growth and the shared random stream are unchanged.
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
					spine if i == 0 else [], widths if i == 0 else [], d)
	else:
		widths[-1] = 0.0
	if new_stem:
		var sides := 10 if depth == 0 else (7 - depth if depth < 3 else 3)
		k.tube(spine, widths, Kit.HERE, m, false, 0, sides)
		if depth < 2: _bark_rings(k, m, spine, sides, r, depth == 0)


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
	var white := mat(&"", Color.WHITE, 1.0)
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
		var fold := 0.44 + 0.14 * upper
		var spread := func(v: float) -> float:
			return breadth * pow(sin(PI * (0.21 + v * 0.789)), 0.72)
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
			var tilt := lift * 0.28 + upper * 0.16 * cos(id + 2.8 * t)
			var way := func(v: float) -> Vector3:
				var arch := tilt - droop * (0.55 + 0.55 * v) + curl * v * v
				return from + Vector3(sin(open), arch, -cos(open)) * (size * v)
			k.tint = tone.lerp(Color("a4c8bb"), 0.17 + 0.16 * sin(id + 4.2 * t))
			_needles(k, root, way, size * 0.19 + 0.013 + upper * 0.015, needles, _rng.randf() * 9.0, open)
		k.tint = Color.WHITE
		if _rng.randf() < 0.72:
			var a := _rng.randf_range(0.18, 0.42)
			var b := _rng.randf_range(0.72, 1.0)
			var wide := len * _rng.randf_range(0.10, 0.17) + 0.02
			var pad := func(u: float, v: float) -> Vector3:
				var s := 2.0 * u - 1.0
				# Pull the corners inward. The rim sinks just beneath the
				# folded needles, even on a short twig near the crown.
				var t := 2.0 * v - 1.0
				var q := lerpf(b, a, 0.5 + 0.5 * t * (1.0 - 0.42 * s * s))
				var p: Vector3 = line.call(q)
				var waist := minf(wide + upper * 0.015, spread.call(q))
				var w := waist * (1.0 - 0.45 * t * t) * (0.89 + 0.09 * sin(yaw + 9.0 * v + s))
				var crown := (0.018 + 0.41 * w) * (1.0 - s * s) * (1.0 - t * t)
				var x := (s + 0.07 * sin(yaw + v * 5.0)) * w
				return p + Vector3(x, crown - (fold + 0.05) * absf(x) - 0.008, 0)
			k.sheet(4, 4 if twigs == 6 and len > 0.5 else 3, pad, root, white)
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


## Five staggered tiers of four-leaf sprays. Each blade starts just
## inside the canopy, arches away from its neighbours and bends back down.
static func _shrub_leaves(body: Kit.Buf, hull: PackedVector3Array) -> void:
	var counts := [10, 13, 14, 16, 19]
	for row in counts.size():
		var count: int = counts[row]
		for i in count:
			var phase := 7.3 * i + 2.1 * row
			var a := TAU * i / count + row * 2.4 + 0.066 * sin(phase)
			var radial := Vector3(cos(a), 0, -sin(a))
			var tier := 0.29 + 0.106 * row + 0.034 * cos(phase)
			for j in 4:
				var wave := sin(phase + 2.28 * j)
				var fan := (j - 1.5) * 0.51 + 0.13 * wave
				var at := _shrub_skin(hull, a / TAU + 0.026 * fan, tier + 0.027 * wave)
				var base := at - radial * 0.012 - Vector3.UP * 0.010
				var ray := radial.rotated(Vector3.UP, fan)
				var reach := 0.175 - 0.045 * tier + 0.033 * cos(phase * 1.7 + 3.6 * j)
				var fall := 0.040 + 0.17 * tier + 0.045 * wave
				var tip := base + ray * reach + radial * 0.018 - Vector3.UP * fall
				var width := 0.049 + 0.011 * cos(phase + j * 1.32)
				_shrub_blade(body, base, tip, width, wave, phase + j * 1.83)


## The two sides share a raised midrib. Four triangles per leaf, with
## smooth edge normals and a full 0..1 blade coordinate system.
static func _shrub_blade(body: Kit.Buf, base: Vector3, tip: Vector3, width: float, wave: float, phase: float) -> void:
	var a := body.v.size()
	var along := base.direction_to(tip)
	var side := along.cross(Vector3.UP).normalized().rotated(along, 0.46 * sin(phase))
	var normal := side.cross(along)
	var v := 0.46 + 0.08 * wave
	var mid := base.lerp(tip, v) + normal * (0.026 + 0.009 * cos(phase))
	var edge := side * width + along * (wave * 0.014)
	var tint := Color("acc7ad").lerp(Color("f7f4cb"), 0.5 + 0.43 * cos(phase))
	body.v.append(base)
	body.v.append(mid + normal * 0.013)
	body.v.append(tip)
	body.v.append(mid + edge)
	body.v.append(mid - edge)
	body.uv.append(Vector2(0.5, 0.0))
	body.uv.append(Vector2(0.5, v))
	body.uv.append(Vector2(0.5, 1.0))
	body.uv.append(Vector2(1.0, v + wave * 0.06))
	body.uv.append(Vector2(0.0, v - wave * 0.06))
	body.c.append(tint.darkened(0.32))
	body.c.append(tint)
	body.c.append(tint.lightened(0.11))
	body.c.append(tint.darkened(0.10))
	body.c.append(tint.darkened(0.07))
	for dir: Vector3 in [normal - along * 0.44, normal, normal + along * 0.48, normal + side * 0.34, normal - side * 0.34]:
		var n := dir.normalized()
		var t := side.slide(n).normalized()
		body.n.append(n)
		body.t.append(Vector4(t.x, t.y, t.z, 1.0))
	body.tri.append(Vector3(a, a + 1, a + 3))
	body.tri.append(Vector3(a + 1, a + 2, a + 3))
	body.tri.append(Vector3(a, a + 4, a + 1))
	body.tri.append(Vector3(a + 1, a + 4, a + 2))


## A single blanket spans the crown. It bulges over the outer leaves
## at unequal heights before rolling under into the sampled canopy.
static func _shrub_snow(k: Kit, m: Material, hull: PackedVector3Array) -> void:
	k.tint = Color("e7ecf3")
	# Fraction of reach, horizontal overhang, depth above the foliage.
	const SEGMENTS := 36
	var section := [Vector3(0, 0, 0.083), Vector3(0.30, 0.030, 0.094), Vector3(0.60, 0.067, 0.108),
			Vector3(0.82, 0.097, 0.106), Vector3(0.94, 0.113, 0.083), Vector3(1.0, 0.119, 0.042),
			Vector3(1.0, 0.092, 0.010), Vector3(1.0, -0.045, -0.064)]
	var blanket := func(u: float, v: float) -> Vector3:
		var a := TAU * u
		var lip := 0.398 + 0.076 * sin(3.0 * a + 0.55) + 0.050 * cos(5.0 * a) - 0.031 * sin(7.0 * a)
		var p: Vector3 = section[roundi(v * 7.0)]
		# Snow bridges the creases between the angular folds of the leaves.
		var q := lip * p.x
		var skin := _shrub_skin(hull, u, q) * 0.50
		skin += 0.25 * (_shrub_skin(hull, u - 0.030, q) + _shrub_skin(hull, u + 0.030, q))
		var out := Vector3(cos(a), 0, -sin(a))
		var drift := p.z + p.x * (0.024 * sin(2.0 * a + 3.0 * v) + 0.012 * sin(9.0 * a))
		return skin + out * p.y * (1.0 + 0.18 * cos(6.0 * a)) + Vector3.UP * drift
	k.sheet(SEGMENTS, 7, blanket, Kit.HERE, m)
	var snow: Kit.Buf = k._bufs[m]
	for i in SEGMENTS + 1:
		snow.n[i] = Vector3.UP
		snow.t[i] = Vector4(1, 0, 0, 1)
		snow.c[5 * (SEGMENTS + 1) + i] = Color("d1dfea")
		snow.c[6 * (SEGMENTS + 1) + i] = Color("94adc1")


## Slender forked shoots carry small clusters, each fruit touching its twig.
## Keep this seed and its draws independent of the rest of the garden.
func _winterberry(places: Array, hull: PackedVector3Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2784
	var k := Kit.new()
	var bark := mat(&"", Color.WHITE, 0.12)
	var fruit := mat(&"", Color.WHITE, 0.14)
	_shrub_snow(k, fruit, hull)
	for i in 9:
		var angle := 2.4 * i + 0.22 * sin(7.3 * i)
		var along := Vector3(cos(angle), 0.0, sin(angle))
		var side := along.cross(Vector3.UP)
		var reach := rng.randf_range(0.33, 0.69)
		var base := along * 0.11 - Vector3.UP * 0.04
		var crown := along * reach + Vector3.UP * rng.randf_range(0.64, 0.89) + side * 0.068 * cos(i * 1.72)
		var fork := base.lerp(crown, 0.57 + 0.09 * sin(i * 1.6)) + along * 0.076 + side * rng.randf_range(-0.07, 0.07)
		k.tint = Color("5c3121")
		k.tube([base, fork, crown], [0.014, 0.0065, 0.0006], Kit.HERE, bark, false, 0, 5)
		for sign_x: float in [-1.0, 1.0]:
			var joint := fork.lerp(crown, rng.randf_range(0.0, 0.48))
			var lean := 0.35 + 0.36 * sin(angle + sign_x)
			var dir := (side * sign_x + along * lean + Vector3.UP * rng.randf_range(0.45, 1.7)).normalized()
			var end := joint + dir * rng.randf_range(0.12, 0.23)
			k.tint = Color("703e25")
			k.tube([joint, end], [0.0045, 0.0015], Kit.HERE, bark, false, 0, 4)
			for j in rng.randi_range(2, 5):
				var stem := joint.lerp(end, 1.0 - j * (0.155 + 0.018 * sin(angle + j)))
				k.tint = Color("a82219").lerp(Color("ef512b"), rng.randf())
				var radius := rng.randf_range(0.011, 0.015)
				var bearing := j * 2.4 + angle
				var berry := stem + along.rotated(dir, bearing) * (radius * 0.52)
				var pose := Transform3D(Basis(side, bearing) * Basis.from_scale(Vector3.ONE * radius), berry)
				k.lathe([[0, -0.94], [0.73, -0.65], [1.0, -0.04], [0.77, 0.61], [0, 0.94]], pose, fruit, 0.0, 8)
	Kit.spread(self, "Winterberry", k.mesh(), places, false)


## A little house on a post. The birds of a later task land on it.
func _feeder() -> void:
	var k := Kit.new()
	var wood := mat(&"oak", Color(0.62, 0.50, 0.40), 1.0)
	k.frame = Transform3D(Basis(Vector3.UP, 0.4), Vector3(FEEDER.x, height(FEEDER.x, FEEDER.z), FEEDER.z))
	k.box(Vector3(0.07, 1.45, 0.07), Vector3(0, 0.70, 0), wood)
	k.box(Vector3(0.40, 0.02, 0.32), Vector3(0, 1.42, 0), wood)
	for x: float in [-0.19, 0.19]: k.box(Vector3(0.016, 0.03, 0.32), Vector3(x, 1.44, 0), wood)
	# A bracket under the tray and two perches just outside its grain lip.
	k.box(Vector3(0.108, 0.048, 0.099), Vector3(0, 1.38, 0), wood, 0.005)
	for s: float in [-1.0, 1.0]:
		k.rod(Vector3(0.026 * s, 1.26, 0), Vector3(0.158 * s, 1.413, 0), 0.015, wood)
		k.tint = Color("cf8262")
		k.box(Vector3(0.366, 0.035, 0.016), Vector3(0, 1.442, s * 0.15), wood, 0.002)
		k.rod(Vector3(-0.172, 1.428, 0.202 * s), Vector3(0.172, 1.428, 0.202 * s), 0.007, wood)
		k.tint = Color.WHITE
		for x: float in [-0.13, 0.13]:
			k.box(Vector3(0.018, 0.262, 0.018), Vector3(x, 1.55, 0.11 * s), wood)
			k.box(Vector3(0.014, 0.012, 0.072), Vector3(x, 1.418, s * 0.18), wood)
		k.box(Vector3(0.312, 0.022, 0.019), Vector3(0, 1.659, 0.11 * s), wood)
		# Pierced, painted gables leave a small opening below the ridge.
		k.tint = Color("cc6048")
		for side: float in [-1.0, 1.0]:
			var beam := Transform3D(Basis(Vector3.BACK, -0.62 * side), Vector3(0.103 * side, 1.681, s * 0.194))
			k.box(Vector3(0.258, 0.034, 0.023), beam, wood, 0.003)
		k.tint = Color.WHITE
	const PITCH := 0.62
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.27, 0.016, 0.40), Transform3D(Basis(Vector3.BACK, -PITCH * s), Vector3(0.105 * s, 1.70, 0)), wood)
	# A solid lip curls down over the eaves. The base follows the actual
	# roof pitch so that no daylight shows between the snow and the boards.
	k.sheet(18, 10, func(u: float, v: float) -> Vector3:
		var x := (u - 0.5) * 0.455
		var board := 1.70 + (0.105 - absf(x)) * tan(PITCH) + 0.008 / cos(PITCH)
		var rim := maxf(absf(2.0 * u - 1.0), absf(2.0 * v - 1.0))
		var depth := 0.016 + 0.017 * (1.0 - rim * rim) + 0.003 * sin(10.0 * u + 7.0 * v)
		return Vector3(x, board + depth, (v - 0.5) * 0.416),
		Kit.HERE, mat(&"", Color.WHITE, 1.0), Vector2(0.455, 0.416), 0.021)
	k.build(self, "Feeder")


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


# The snow sheet spans several metres per cell this far from the house.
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
		_body(k, s, Vector3.ZERO, wall, white, snow, paint)
		_body(k, WING_SIZE, wing, wall, white, snow, paint)
		var stack := Vector3(s.x * 0.28, s.y + s.z * 0.36 * 0.92, 0.5)
		k.grain = Vector3.AXIS_X
		k.box(Vector3(0.7, 1.9, 0.6), stack, brick, 0.0)
		k.grain = -1
		k.tint = Color("584a42")
		k.box(Vector3(0.84, 0.14, 0.74), stack + Vector3.UP * 0.91, paint, 0.0)
		k.tint = Color.WHITE
		k.box(Vector3(0.80, 0.15, 0.70), stack + Vector3.UP * 1.04, snow, 0.04)
		for x: float in [-0.17, 0.17]:
			k.tint = Color("8c503d")
			k.lathe([[0.107, 0.0], [0.093, 0.31], [0.12, 0.33], [0.12, 0.40], [0.074, 0.40]],
					stack + Vector3(x, 1.09, 0), paint, 0.0, 8)
		k.tint = Color.WHITE
		for f: float in [-1.0, 1.0]:
			var face := base * Kit.put(0, 0, f * s.z * 0.5, 180 if f < 0 else 0)
			# Keep the original order of the fourteen randomly lit rooms.
			# Additional panes use stable colours so the forest stays put.
			for y: float in [1.55, 4.15]:
				for w in 4:
					var x := (w - 1.5) * s.x / 4.4 * f
					if y < 2.0 and w == 1:
						k.frame = face * Kit.put(x, 0, 0)
						_entry(k, accent, white, snow, paint, true, axis)
						if face.basis.z.dot(-base.origin) > 0.0:
							var gate: Vector2 = h[5]
							var door_x := f * x
							gates.append(Vector4(door_x + f * gate.x, f * (s.z * 0.5 + gate.y), door_x, f))
							_front_walk(k, axis, h[5], accent, white, snow, paint)
						continue
					k.frame = face * Kit.put(x, minf(y, s.y - 1.1), 0)
					var id := Color(_rng.randf(), _rng.randf(), _rng.randf())
					_casement(k, id, white, snow, paint)
					if w in [0, 3] and i % 2 == 1:
						k.tint = accent
						for side: float in [-1.0, 1.0]:
							k.box(Vector3(0.25, 1.51, 0.08), Vector3(side * 0.82, 0, 0.04), paint, 0.0)
						k.tint = Color.WHITE
			# A boot-room door and a window look out over the fence.
			var low := base * Kit.put(wing.x, 0, wing.z + f * WING_SIZE.z * 0.5, 180 if f < 0 else 0)
			k.frame = low * Kit.put(0.94 * end, 0, 0)
			_entry(k, accent, white, snow, paint, false, axis)
			k.frame = low * Kit.put(-0.94 * end, 1.46, 0)
			_casement(k, Color(i * 0.14, 0.56 + f * 0.3, 0.63), white, snow, paint)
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


func _casement(k: Kit, id: Color, white: Material, snow: Material, paint: Material) -> void:
	k.tint = Color("4b5151")
	k.box(Vector3(1.20, 1.52, 0.04), Vector3.ZERO, paint, 0.0)
	_glazing(k, Vector3(0, 0, 0.027), 1.08, 1.40, id)
	for x: float in [-0.61, 0.61]:
		k.box(Vector3(0.096, 1.51, 0.15), Vector3(x, 0, 0.056), white, 0.0)
	k.box(Vector3(1.36, 0.12, 0.17), Vector3(0, 0.80, 0.065), white, 0.0)
	k.box(Vector3(1.43, 0.11, 0.26), Vector3(0, -0.80, 0.11), white, 0.0)
	k.box(Vector3(1.39, 0.065, 0.14), Vector3(0, -0.718, 0.18), snow, 0.0)


func _entry(k: Kit, accent: Color, white: Material, snow: Material, paint: Material, porch: bool, axis: PackedFloat32Array) -> void:
	k.box(Vector3(1.22, 2.24, 0.16), Vector3(0, 1.12, 0.05), white, 0.0)
	k.tint = accent
	k.box(Vector3(0.99, 2.13, 0.12), Vector3(0, 1.065, 0.08), paint, 0.0)
	k.tint = accent.lightened(0.09)
	for x: float in [-0.21, 0.21]:
		k.box(Vector3(0.32, 0.78, 0.04), Vector3(x, 0.73, 0.15), paint, 0.0)
	k.tint = Color("bc9358")
	k.box(Vector3(0.08, 0.15, 0.105), Vector3(0.42, 1.05, 0.18), paint, 0.0)
	if porch: k.box(Vector3(0.36, 0.063, 0.052), Vector3(0, 1.21, 0.15), paint, 0.0)
	_glazing(k, Vector3(0, 1.64, 0.15), 0.71, 0.71, Color(accent.r, accent.g, 0.12 if porch else 0.73))
	k.tint = Color("283236")
	k.box(Vector3(0.245, 0.34, 0.22), Vector3(0.76, 1.83, 0.10), paint, 0.0)
	_glazing(k, Vector3(0.76, 1.83, 0.217), 0.18, 0.245, Color.BLACK)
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
	for side: float in [-1.0, 1.0]:
		var a := Vector3(gate.x + side * GATE_POST, 0, gate.y)
		var b := a + Vector3(side * GATE_RAIL.x, 0, GATE_RAIL.y)
		a.y = _snow_level(axis, door * a) - door.origin.y
		b.y = _snow_level(axis, door * b) - door.origin.y
		_gate_wing(k, a, b, side, accent, white, snow, paint)
		if side == signf(gate.x):
			# Enamel postbox with a folded lid, letter slot and brass flap.
			k.tint = Color("913c32") if gate.x < 0.0 else Color("345857")
			k.extrude(Kit.round_rect(0.40, 0.34, 0.04, 1), 0.20, a + Vector3(0, 0.83, 0.18), paint, 0.012)
			k.tint = Color("392e2b")
			k.box(Vector3(0.30, 0.066, 0.02), a + Vector3(0, 0.89, 0.29), paint, 0.0)
			k.tint = Color("c59a60")
			k.box(Vector3(0.32, 0.035, 0.05), a + Vector3(0, 0.93, 0.30), paint, 0.0)
			k.tint = Color.WHITE
			k.extrude([[-0.22, 0.98], [0.22, 0.98], [0.22, 1.02], [0.16, 1.055], [-0.16, 1.055], [-0.22, 1.02]],
					0.26, a + Vector3(0, 0, 0.20), snow, 0.009)


static func _gate_wing(k: Kit, a: Vector3, b: Vector3, side: float, accent: Color, white: Material, snow: Material, paint: Material) -> void:
	# Rails follow the grade back into the garden. Pickets stay plumb.
	var d := (b - a) * side
	var yaw := Basis(Vector3.UP, atan2(-d.z, d.x))
	var slope := yaw * Basis(Vector3.BACK, asin(d.y / d.length()))
	k.tint = accent
	k.box(Vector3(0.19, 1.30, 0.19), a + Vector3.UP * 0.47, paint, 0.0)
	k.box(Vector3(0.15, 1.04, 0.15), b + Vector3.UP * 0.34, paint, 0.0)
	for y: float in [0.24, 0.66]:
		k.box(Vector3(d.length(), 0.095, 0.085), Transform3D(slope, (a + b) * 0.5 + Vector3.UP * y), paint, 0.0)
	k.tint = Color.WHITE
	k.box(Vector3(0.245, 0.07, 0.245), a + Vector3.UP * 1.09, white, 0.0)
	k.box(Vector3(0.26, 0.075, 0.26), a + Vector3.UP * 1.16, snow, 0.0)
	k.box(Vector3(0.205, 0.072, 0.205), b + Vector3.UP * 0.89, snow, 0.0)
	for j in range(1, 8):
		var t := j / 8.0
		var h := 0.78 - 0.105 * sin(PI * t)
		var at := a.lerp(b, t) + yaw * Vector3(0, h * 0.5 + 0.10, 0.06)
		k.box(Vector3(0.125, h, 0.055), Transform3D(yaw, at), white, 0.0)


static func _louvres(k: Kit, white: Material, paint: Material) -> void:
	k.box(Vector3(1.04, 0.78, 0.10), Vector3(0, 0, 0.036), white, 0.0)
	k.tint = Color("39474a")
	k.box(Vector3(0.84, 0.60, 0.08), Vector3(0, 0, 0.06), paint, 0.0)
	k.tint = Color.WHITE
	for y: float in [-0.15, 0.0, 0.15]:
		k.box(Vector3(0.86, 0.06, 0.095), Kit.put(0, y, 0.11, 0, 25), white, 0.0)


## Walls with a gable, corner boards, and a roof with an overhang, a white edge and thick snow.
static func _body(k: Kit, s: Vector3, at: Vector3, wall: Material, white: Material, snow: Material, paint: Material) -> void:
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
	for e: float in [-1.0, 1.0]:
		var on := Transform3D(Basis(Vector3.RIGHT, slope * e), at + Vector3(0, (ridge + eaves) * 0.5, e * run * 0.5))
		k.tint = Color("403c39")
		k.box(Vector3(s.x + 0.86, 0.14, len + 0.06), on * Kit.put(0, -0.025, 0), paint, 0.0)
		k.tint = Color.WHITE
		k.box(Vector3(s.x + 0.94, 0.235, 0.20), at + Vector3(0, eaves - 0.03, e * (run + 0.015)), white, 0.0)
		for x: float in [-1.0, 1.0]:
			k.box(Vector3(0.09, 0.26, len + 0.09), on * Kit.put(x * (s.x * 0.5 + 0.43), -0.044, 0), white, 0.0)
		var down := e * (s.x * 0.5 - 0.185)
		k.tint = Color("6e7271")
		k.tube([Vector3(down, eaves, e * run), Vector3(down, eaves - 0.23, e * run),
				Vector3(down, eaves - 0.49, e * (s.z * 0.5 + 0.075)),
				Vector3(down, -0.45, e * (s.z * 0.5 + 0.075))], 0.052, at, paint, false, 0, 6)
		k.tint = Color.WHITE
	# A single mantle across the ridge prevents the opposing slopes from
	# poking through. The outermost row folds into the white fascia.
	var steps := 26 if s.x > 5.0 else 14
	var cover := func(u: float, v: float) -> Vector3:
		var x := (u - 0.5) * (s.x + 0.84)
		var row := roundi(v * 14.0) - 7
		var z := row * (run - 0.065) / 6.0
		var rim := clampf(minf(u, 1.0 - u) * steps, 0.0, 1.0)
		if absi(row) == 7:
			z = signf(z) * (run + 0.03 + 0.044 * sin(x * 1.7 + s.x))
			rim = 0.0
		var drift := 0.16 + 0.09 * absf(z) / run + 0.025 * sin(2.1 * x + z)
		return Vector3(x, ridge - 0.72 * absf(z) + 0.065 + rim * drift, z)
	k.sheet(steps, 14, cover, at, snow)


## Two strips of forest in the haze. The nearer treeline has broken tiers
## of branches, still visible in the gaps between houses through the glass.
func _far_woods() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 9
	noise.frequency = 1.0
	for layer in 2:
		var r := 78.0 + 22.0 * layer
		var k := Kit.new()
		var n := 1500
		var tops := PackedFloat32Array()
		for i in n + 1:
			var a := TAU * i / n
			var c := Vector2(cos(a), sin(a))
			var hill := 3.8 + 2.0 * layer + 2.6 * noise.get_noise_2dv(c * 2.2 + Vector2(layer * 5.0, 0)) + 1.6 * noise.get_noise_2dv(c * 11.0)
			tops.append(hill + (_rng.randf_range(0.8, 2.6) if i % 2 == 0 else _rng.randf_range(-0.6, 0.2)))
		tops[n] = tops[0]
		# Reuse the hill and crown samples above. Vary width and lean without
		# consuming any more numbers from the shared garden generator.
		var boughs := PackedFloat32Array([0.0, 0.33, 0.27, 0.64, 0.58, 1.0, 0.52, 0.57, 0.20, 0.28])
		var stride := 4 if layer == 0 else 2
		var count := n / stride
		var steps := count * boughs.size()
		var f := func(u: float, v: float) -> Vector3:
			var column := roundi(u * steps) % steps
			var i := column / boughs.size()
			var j := column % boughs.size()
			var base := i * stride
			var t := float(j) / boughs.size()
			var peak := tops[base]
			var low := lerpf(tops[base + 1], tops[(base + 1 + stride) % n], t)
			var rank := boughs[j]
			var lean := 0.085 * sin(7.91 * i) * rank
			var spread := lerpf(sin(2.7 * i), sin(2.7 * ((i + 1) % count)), t) * 0.17
			var a := TAU * (i + t + spread + lean) / count
			var y := lerpf(low, peak, rank)
			return Vector3(-cos(a) * r, lerpf(y, -1.5, v), sin(a) * r)
		k.sheet(steps, 1, f, Kit.HERE, mat(&"", Color(0.17, 0.215, 0.215) if layer == 0 else Color(0.27, 0.32, 0.345), 0.35, 1.0, true))
		k.build(self, "Woods%d" % layer, Kit.HERE, false)


func _street_lamp() -> void:
	var k := Kit.new()
	var iron := mat(&"", Color(0.10, 0.11, 0.11), 1.0)
	var p := Vector3(-3.1, 0, 17.4)
	p.y = height(p.x, p.z)
	k.frame = Transform3D(Basis.IDENTITY, p)
	k.tube([Vector3(0, 0, 0), Vector3(0, 0.5, 0), Vector3(0, 4.7, 0)], [0.09, 0.055, 0.04], Kit.HERE, iron, false, 1, 8)
	k.lathe([[0.02, 4.62], [0.16, 4.75], [0.20, 5.05], [0.0, 5.05]], Kit.HERE, Fixtures.glow_mat(Color(1.0, 0.70, 0.38)), 0.0, 12)
	k.lathe([[0.30, 5.05], [0.20, 5.16], [0.0, 5.24]], Kit.HERE, iron, 0.0, 12)
	var n := Node3D.new()
	n.name = "StreetLamp"
	add_child(n)
	k.build(n, "Body")
	if World.light: World.light.add_street(&"street", n, p + Vector3(0, 4.9, 0))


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
