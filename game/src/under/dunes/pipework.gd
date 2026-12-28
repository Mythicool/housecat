extends RefCounted
## The copper itself: manifold, seven pipes, taps with their levers and scales, the horn, the pipes that run through the wool and their nozzles. One mesh, one more for what glows, four small ones for the levers.

const Letters := preload("res://src/under/spire/letters.gd")
const Giant := preload("res://src/under/giant.gd")
const Work := preload("res://src/under/shell_work.gd")
const Land := preload("res://src/under/dunes/land.gd")

const BACK := -24.3                            ## z of the pipes
const FACE := -23.36                           ## z of the levers
const TAPS_X := [30.0, 33.2, 36.4, 39.6]
const NOZZLES := Land.VENTS
const SOCKET_RADIUS := Land.SOCKET_RADIUS
const SOCKET_BOTTOM := -0.50
const LAMP_Y := -0.015
const WAYS := [
	[Vector2(30.0, -23.5), Vector2(29.3, -20.8), Vector2(28.6, -18.6), Vector2(28.1, -16.8), Vector2(26.6, -15.6), Vector2(25.3, -13.2), Vector2(24.4, -11.4)],
	[Vector2(33.2, -23.5), Vector2(33.3, -21.6)],
	[Vector2(36.4, -23.5), Vector2(36.6, -21.0), Vector2(37.2, -18.4), Vector2(36.4, -15.6), Vector2(35.2, -12.8), Vector2(34.6, -9.9)],
	[Vector2(39.6, -23.5), Vector2(40.0, -21.4), Vector2(42.7, -19.0), Vector2(43.1, -16.2), Vector2(42.9, -12.6), Vector2(42.2, -10.4)]]
const HORN := Vector3(41.35, 0.60, -22.85)     ## the middle of its mouth, y above the wool

var land: Land
var base := 0.0                                ## the wool before the organ
var taps: Array[Vector3] = []                  ## the axis of each tap
var levers: Array[Node3D] = []
var nozzles: Array[Vector3] = []
var mouths: Array[Vector3] = []                ## where the four voices come from
var horn := Vector3.ZERO
var _m := {}


func _init(on: Land) -> void: land = on


static func pipe_x(i: int) -> float: return 29.2 + 1.6 * i
static func pipe_wide(i: int) -> float: return 0.17 + 0.020 * i


func build(root: Node3D, under: Node3D, glow: Material) -> void:
	base = land.at(34.0, -23.2)
	horn = Vector3(HORN.x, base + HORN.y, HORN.z)
	for i in 4:
		taps.append(Vector3(TAPS_X[i], base + 0.20, FACE))
		var n: Vector2 = NOZZLES[i]
		nozzles.append(Vector3(n.x, land.at(n.x, n.y) + 0.10, n.y))
		mouths.append(Vector3(pipe_x([0, 2, 4, 6][i]), base + 1.6, BACK + 0.3))
	for row: Array in [["copper", "copper", Color.WHITE, {"dust": 0.25, "worn": 0.7, "grime": 0.75}], ["old", "copper", Color(0.62, 0.60, 0.56), {"dust": 0.45, "worn": 0.6, "grime": 1.0}],
			["brass", "brass", Color.WHITE, {"dust": 0.2, "worn": 0.9, "grime": 0.6}], ["iron", "black_metal", Color(1.2, 1.15, 1.1), {"dust": 0.5, "worn": 0.7, "grime": 0.6}]]:
		_m[row[0]] = Giant.old(row[1], row[2], 2.0, row[3])
		await under.call(&"breath")
	Work.show(root, "Copper", await Work.mesh(under, _draw))
	Work.show(root, "Glow", await Work.mesh(under, func(k: Kit) -> void: _glows(k, glow)), false)
	var lever := await Work.mesh(under, _lever)
	for i in 4:
		var l := Work.show(root, "Tap%d" % (i + 1), lever)
		l.position = taps[i]
		l.rotation.z = PI * 0.5
		levers.append(l)
	await under.call(&"breath")
	_bodies(root)


func _draw(k: Kit) -> void:
	var copper: Material = _m.copper
	var y := base + 0.42
	k.rod(Vector3(28.4, y, BACK), Vector3(40.2, y, BACK), 0.26, copper, 1)
	k.lathe([[0, 0], [0.30, 0], [0.30, 0.10], [0.20, 0.16], [0.0, 0.18]], Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(28.42, y, BACK)), _m.brass, 0.01, 40)
	for x: float in [28.9, 31.6, 34.8, 38.0]:          # saddles that hold it
		k.box(Vector3(0.16, y - base + 0.4, 0.42), Vector3(x, base + (y - base) * 0.5 - 0.3, BACK - 0.06), _m.iron, 0.02)
		k.tube(_arc(x, y, 0.285), 0.03, Kit.HERE, _m.iron, false, 1, 8)
	for i in 7: _pipe(k, i, y)
	for level: float in [3.6, 4.9]:          # flat iron that keeps them upright
		var from := 0 if level < 4.0 else 2
		k.box(Vector3(pipe_x(6) - pipe_x(from) + 0.9, 0.16, 0.05), Vector3((pipe_x(6) + pipe_x(from)) * 0.5, base + level - 0.5, BACK - 0.34), _m.iron, 0.01)
	for x: float in [30.0, 34.8, 38.0]: k.box(Vector3(0.14, 5.2, 0.12), Vector3(x, base + 2.0, BACK - 0.42), _m.iron, 0.02)
	_draw_horn(k, y)
	for i in 4: _tap(k, i, y)
	for i in 4: _way(k, i)


static func _arc(x: float, y: float, r: float) -> Array:
	var p := []
	for i in 13: p.append(Vector3(x, y + sin(PI * i / 12.0) * r, BACK + cos(PI * i / 12.0) * r))
	return p


func _flange(k: Kit, at: Transform3D, r: float) -> void:
	k.lathe([[r, -0.05], [r + 0.10, -0.05], [r + 0.10, 0.05], [r, 0.05]], at, _m.brass, 0.012, 40)
	for i in 6:
		var a := TAU * i / 6.0
		k.lathe([[0, 0], [0.026, 0], [0.026, 0.022], [0, 0.022]], at * Kit.put(cos(a) * (r + 0.055), 0.05, sin(a) * (r + 0.055)), _m.iron, 0.003, 6)


## One organ pipe: foot, mouth with two lips, body, and a rim that has been soldered twice.
func _pipe(k: Kit, i: int, y: float) -> void:
	var x := pipe_x(i)
	var r := pipe_wide(i)
	var high := base + 3.6 + i * 1.15
	var mouth := base + 1.35
	var c: Material = _m.copper
	k.lathe([[r * 0.55, y + 0.15], [r * 0.55, y + 0.40], [r, mouth - 0.12], [r * 1.03, mouth - 0.10], [r * 1.03, mouth - 0.02], [r * 0.2, mouth - 0.01]], Vector3(x, 0, BACK), c, 0.01, 40)
	_flange(k, Kit.put(x, y + 0.30, BACK), r * 0.55)
	# the mouth is open to the front, so the ring above it has a gap there
	var gap := 0.62
	var ring := []
	for q in 25:
		var a := gap + (TAU - gap * 2.0) * q / 24.0
		ring.append(Vector2(sin(a) * r, cos(a) * r))
	k.sheet(24, 1, func(u: float, v: float) -> Vector3:
		var p: Vector2 = ring[clampi(int(round(u * 24.0)), 0, 24)]
		return Vector3(x + p.x, mouth + 0.26 - v * 0.30, BACK + p.y), Kit.HERE, c, Vector2(r * 5.0, 0.3), 0.012)
	k.lathe([[r - 0.02, mouth + 0.24], [r, mouth + 0.24], [r, high], [r - 0.02, high], [r - 0.02, mouth + 0.24]], Vector3(x, 0, BACK), c, 0.0, 44)
	k.lathe([[r, high - 0.10], [r + 0.03, high - 0.08], [r + 0.045, high], [r + 0.03, high + 0.03], [r - 0.03, high + 0.03], [r - 0.03, high - 0.3]], Vector3(x, 0, BACK), c, 0.006, 44)
	k.box(Vector3(r * 1.25, 0.18, 0.02), Transform3D(Basis(Vector3.RIGHT, 0.22), Vector3(x, mouth + 0.33, BACK + r * 0.97)), c, 0.004)          # upper lip
	for s: float in [-1.0, 1.0]: k.box(Vector3(0.022, 0.42, r * 0.45), Vector3(x + s * r * 0.62, mouth + 0.12, BACK + r * 0.95), c, 0.004)      # ears
	for q: float in [0.36, 0.71]: k.lathe([[r, -0.03], [r + 0.012, -0.02], [r + 0.012, 0.02], [r, 0.03]], Vector3(x, lerpf(mouth, high, q), BACK), _m.old, 0.004, 44)


## The deepest pipe bends down to the wool and opens like the horn of an old gramophone.
func _draw_horn(k: Kit, y: float) -> void:
	k.tube([Vector3(40.1, y, BACK), Vector3(40.75, y + 0.04, BACK - 0.02), Vector3(41.20, y + 0.12, BACK + 0.18), Vector3(41.35, horn.y, BACK + 0.62)], [0.26, 0.24, 0.22, 0.20], Kit.HERE, _m.copper, true, 0, 36)
	var turn := Basis(Vector3.RIGHT, PI * 0.5)          # +y of the lathe looks south
	var line := []
	for i in 13:
		var u := i / 12.0
		line.append([0.20 + 0.46 * pow(u, 2.4), -0.85 + 0.85 * u])
	line.append_array([[0.70, 0.0], [0.71, 0.03], [0.67, 0.035]])
	for i in range(12, -1, -1):
		var u := i / 12.0
		line.append([0.185 + 0.46 * pow(u, 2.4), -0.83 + 0.85 * u])
	k.lathe(line, Transform3D(turn, horn), _m.copper, 0.0, 56)
	_flange(k, Transform3D(turn, horn + Vector3(0, 0, -0.85)), 0.205)
	# Rolled brass lip and the turned throat where the two metals meet.
	k.lathe([[0.681, -0.008], [0.709, -0.007], [0.722, 0.012], [0.72, 0.034],
		[0.698, 0.048], [0.673, 0.042], [0.660, 0.025]], Transform3D(turn, horn), _m.brass, 0.003, 64)
	k.lathe([[0.197, -0.59], [0.191, -0.615], [0.182, -0.64], [0.18, -0.71], [0.17, -0.725]],
		Transform3D(turn, horn), _m.brass, 0.003, 40)
	# A shallow bronze grille is visible at the glowing throat.
	var screen := Transform3D(turn, horn + Vector3(0, 0, -0.648))
	k.lathe([[0.190, -0.006], [0.190, 0.008], [0.161, 0.010], [0.157, -0.004]], screen, _m.old, 0.003, 40)
	for j in range(-3, 4):
		var x := j * 0.048
		var span := sqrt(0.167 * 0.167 - x * x)
		k.box(Vector3(0.013, 0.016, 2.0 * span), screen * Kit.put(x, 0, 0), _m.old, 0.002)
	# The old square post poked through the inside of the bell.
	var post := Vector3(horn.x, base, horn.z - 0.58)
	k.lathe([[0.103, -0.40], [0.103, 0.018], [0.071, 0.04], [0.055, 0.29],
		[0.080, 0.319], [0.080, 0.354], [0.050, 0.365], [0, 0.365]], post, _m.iron, 0.004, 20)
	k.lathe([[0.094, 0.305], [0.094, 0.323], [0.075, 0.346], [0.061, 0.374], [0.035, 0.374]],
		post, _m.brass, 0.003, 28)


func _tap(k: Kit, i: int, y: float) -> void:
	var at := taps[i]
	var brass: Material = _m.brass
	k.tube([Vector3(at.x, y, BACK + 0.2), Vector3(at.x, y, BACK + 0.42), Vector3(at.x, at.y + 0.02, BACK + 0.62), Vector3(at.x, at.y, FACE - 0.10)], 0.11, Kit.HERE, _m.copper, true, 1, 28)
	k.lathe([[0, -0.20], [0.17, -0.20], [0.17, -0.06], [0.12, -0.03], [0.12, 0.0], [0, 0.0]], Transform3D(Basis(Vector3.RIGHT, PI * 0.5), at - Vector3(0, 0, 0.03)), brass, 0.008, 6)
	# the scale: half a disc with five marks, each longer than the one before
	var o := [Vector2(0.52, -0.02)]
	for q in 25: o.append(Vector2(cos(PI * q / 24.0), sin(PI * q / 24.0)) * 0.52)
	o.append(Vector2(-0.52, -0.02))
	k.extrude(o, 0.02, Transform3D(Basis.IDENTITY, at + Vector3(0, 0, -0.10)), _m.old, 0.004)
	# A fine arc joins the five detents. Keep the end numbers clear
	# of the handle even when it lies flat against a stop.
	var arc := []
	for j in 41:
		var a := PI * j / 40.0
		arc.append(at + Vector3(cos(a) * 0.502, sin(a) * 0.502, -0.089))
	k.tube(arc, 0.005, Kit.HERE, brass, false, 1, 5)
	for q in 5:
		var a := PI - PI * 0.25 * q
		var direction := Vector3(cos(a), sin(a), 0)
		var length := 0.033 + 0.009 * q
		var tick := Transform3D(Basis(Vector3.BACK, a - PI * 0.5),
			at + direction * (0.478 - length * 0.5) + Vector3(0, 0, -0.086))
		k.box(Vector3(0.014 + 0.003 * q, length, 0.012), tick, brass, 0.002)
		var mark := at + direction * 0.338 + Vector3(0, 0, -0.087)
		if q == 0 or q == 4: mark.y += 0.096
		Letters.stamp(k, str(q), 0.082, brass, Transform3D(Basis.IDENTITY, mark), 0.15)
	for side: float in [-1.0, 1.0]:
		var bolt := at + Vector3(0.414 * side, 0.15, -0.090)
		k.lathe([[0.023, -0.004], [0.023, 0.006], [0.019, 0.011], [0, 0.012]],
			Transform3D(Basis(Vector3.RIGHT, PI * 0.5), bolt), brass, 0.001, 14)
		k.box(Vector3(0.032, 0.006, 0.004), Transform3D(Basis(Vector3.BACK, side * 0.8), bolt + Vector3.BACK * 0.012), _m.iron, 0.0)


func _lever(k: Kit) -> void:
	var brass: Material = _m.brass
	k.lathe([[0, -0.05], [0.10, -0.05], [0.10, 0.02], [0.06, 0.05], [0, 0.05]], Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), brass, 0.008, 32)
	k.tube([Vector3(0, -0.10, 0.0), Vector3(0, 0.10, 0.02), Vector3(0, 0.28, 0.05), Vector3(0, 0.40, 0.05)], [0.030, 0.040, 0.030, 0.044], Kit.HERE, brass, true, 2, 20)
	k.lathe([[0.048, 0.042], [0.052, 0.052], [0.045, 0.066], [0, 0.066]],
		Kit.put(0, 0, 0, 0, 90), _m.iron, 0.003, 6)
	k.lathe([[0.033, 0.065], [0.028, 0.073], [0, 0.073]], Kit.put(0, 0, 0, 0, 90), brass, 0.002, 20)
	k.box(Vector3(0.042, 0.008, 0.005), Kit.put(0, 0, 0.073, 0, 0, 33), _m.iron, 0.0)
	k.lathe([[0.044, 0.302], [0.049, 0.325], [0.055, 0.366], [0.071, 0.390],
		[0.071, 0.448], [0.058, 0.47], [0.033, 0.48], [0, 0.48]], Vector3(0, 0, 0.05), _m.iron, 0.005, 24)
	for y: float in [0.326, 0.348]:
		k.lathe([[0.046, y - 0.006], [0.056, y - 0.005], [0.055, y + 0.006], [0.048, y + 0.006]],
			Vector3(0, 0, 0.05), brass, 0.001, 20)


## Half sunk in the wool, straight through everything that lies there, to its nozzle.
func _way(k: Kit, i: int) -> void:
	var p: Array[Vector3] = []
	for q: Vector2 in WAYS[i]: p.append(Vector3(q.x, 0, q.y))
	var n := nozzles[i]
	var line := preload("res://src/under/dunes/wear.gd").smooth(p, 0.22)
	for j in line.size():
		var q := Vector2(line[j].x, line[j].z)
		line[j].y = land.at(q.x, q.y) + 0.035 - (0.22 if float(land._jumper(q)[0]) > -0.1 else 0.0)
		# The supply enters the underside of the bowl. The last bend must
		# stay below the glowing disc even on the downhill side of a dune.
		var radius := q.distance_to(Vector2(n.x, n.z))
		line[j].y = lerpf(n.y - 0.214, line[j].y, smoothstep(0.44, 0.86, radius))
	line[0] = taps[i] + Vector3(0, -0.02, -0.12)
	k.tube(line, 0.085, Kit.HERE, _m.copper, true, 1, 14)
	for j in range(6, line.size() - 4, 11):
		var way := (line[j + 1] - line[j - 1]).normalized()
		k.lathe([[0.084, -0.07], [0.105, -0.07], [0.105, 0.07], [0.084, 0.07]], Transform3D(Basis(Quaternion(Vector3.UP, way)), line[j]), _m.old, 0.006, 20)
	_socket(k, n)
	k.lathe([[0.30, -0.35], [0.36, -0.10], [0.58, 0.04], [0.62, 0.05], [0.62, 0.085],
		[0.56, 0.085], [0.30, 0.002], [0.30, -0.06]], n, _m.brass, 0.008, 48)
	for a: float in [0.0, PI / 3.0, PI / 1.5]:
		var out := Vector3(cos(a), 0, sin(a)) * 0.54
		k.rod(n + out + Vector3.UP * 0.055, n - out + Vector3.UP * 0.055, 0.022, _m.brass)
	k.trim([[0.0, -0.02], [0.03, -0.02], [0.03, 0.02], [0.0, 0.02]], _circle(n + Vector3.UP * 0.06, 0.27), Vector3.UP, _m.brass, true)
	# The overlaid bars are pinned at the hub. A recessed screen makes
	# the steam read as rising through slots rather than a solid lamp.
	k.lathe([[0.087, 0.029], [0.087, 0.075], [0.066, 0.093], [0, 0.093]], n, _m.old, 0.004, 24)
	k.lathe([[0.044, 0.090], [0.044, 0.106], [0.036, 0.112], [0, 0.112]], n, _m.brass, 0.002, 6)
	k.box(Vector3(0.057, 0.005, 0.009), Kit.put(n.x, n.y + 0.112, n.z, 17.0 + i * 38.0), _m.iron, 0.0)
	for j in range(-4, 5):
		var d := j * 0.066
		var span := sqrt(0.32 * 0.32 - d * d)
		k.box(Vector3(2.0 * span, 0.017, 0.018), n + Vector3(0, LAMP_Y + 0.020, d), _m.old, 0.003)
	k.lathe([[0.609, 0.084], [0.604, 0.089], [0.594, 0.089], [0.589, 0.084]], n, _m.old, 0.001, 48)
	for j in 6:
		var a := (j + 0.5) * TAU / 6.0
		var at := n + Vector3(0.578 * cos(a), 0.083, 0.578 * sin(a))
		k.lathe([[0.013, -0.002], [0.013, 0.005], [0.010, 0.010], [0, 0.011]], at, _m.iron, 0.0, 10)


## The bowl sits on a spun copper socket. The downhill side exposes
## more of the barrel below its brass bead and black packing ring.
func _socket(k: Kit, n: Vector3) -> void:
	k.lathe([[SOCKET_RADIUS, SOCKET_BOTTOM], [SOCKET_RADIUS, -0.090], [0.527, -0.074],
		[0.527, -0.043], [SOCKET_RADIUS, -0.032], [SOCKET_RADIUS, -0.015],
		[0.535, -0.005], [0.572, 0.024], [0.576, 0.046]], n, _m.old, 0.0, 48)
	k.lathe([[0.522, -0.084], [0.536, -0.074], [0.536, -0.065], [0.526, -0.060]], n, _m.brass, 0.0, 48)
	k.lathe([[0.561, 0.015], [0.583, 0.023], [0.594, 0.037], [0.592, 0.051]], n, _m.iron, 0.0, 48)


static func _circle(at: Vector3, r: float) -> Array:
	var p := []
	for i in 32: p.append(at + Vector3(cos(TAU * i / 32.0), 0, sin(TAU * i / 32.0)) * r)
	return p


func _glows(k: Kit, glow: Material) -> void:
	for i in 7:
		k.tint = Color(i / 16.0, 0, 0)
		var at := Vector3(pipe_x(i), base + 1.46, BACK + pipe_wide(i) * 0.45)
		_light(k, glow, Transform3D(Basis.IDENTITY, at), Vector2(pipe_wide(i) * 0.65, 0.15), 4)
	for i in 4:
		k.tint = Color((7 + i) / 16.0, 0, 0)
		var seat := Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), nozzles[i] + Vector3.UP * LAMP_Y)
		_light(k, glow, seat, Vector2.ONE * 0.33, 36)
	k.tint = Color(6.0 / 16.0, 0, 0)
	_light(k, glow, Transform3D(Basis.IDENTITY, horn - Vector3.BACK * 0.72), Vector2.ONE * 0.19, 36)


## Looking into the bell or down through the grate, the lit face must
## point out of the pipe. Map its centre to the hottest part of the glow.
func _light(k: Kit, mat: Material, at: Transform3D, half_size: Vector2, sides: int) -> void:
	var v := PackedVector3Array([Vector3.ZERO])
	var uv := PackedVector2Array([Vector2(0.5, 0.5)])
	var n := PackedVector3Array()
	var t := PackedVector4Array()
	var tri := PackedVector3Array()
	n.resize(sides + 1)
	n.fill(Vector3.BACK)
	t.resize(sides + 1)
	var right := at.basis.x
	t.fill(Vector4(right.x, right.y, right.z, 1.0))
	for i in sides:
		var point := Vector2.from_angle(-TAU * i / sides)
		if sides == 4: point = [Vector2(-1, 1), Vector2.ONE, Vector2(1, -1), -Vector2.ONE][i]
		v.append(Vector3(point.x * half_size.x, point.y * half_size.y, 0))
		uv.append((point + Vector2.ONE) * 0.5)
		tri.append(Vector3(0, i + 1, (i + 1) % sides + 1))
	k.raw(mat, k.frame * at, v, n, t, uv, tri)


func _bodies(root: Node3D) -> void:
	var list := [[Vector3(11.8, 0.52, 0.44), Vector3(34.3, base + 0.42, BACK)], [Vector3(1.0, 1.0, 0.8), horn + Vector3(0, 0, -0.75)], [Vector3(1.3, 0.05, 0.5), horn + Vector3(0, -0.60, -0.25)],
		[Vector3(1.3, 0.05, 0.5), horn + Vector3(0, 0.60, -0.25)]]
	for i in 7: list.append([Vector3(pipe_wide(i) * 1.8, 3.0 + i * 1.15, pipe_wide(i) * 1.8), Vector3(pipe_x(i), base + 0.62 + 1.5 + i * 0.575, BACK)])
	for t in taps: list.append([Vector3(0.62, 0.40, 0.10), t + Vector3(0, 0.12, -0.10)])
	for t in taps: list.append([Vector3(0.26, 0.42, 0.8), t + Vector3(0, 0.02, -0.5)])
	for row: Array in list:
		var b := Giant.block(root, row[0], row[1], &"metal")
		b.set_meta(&"warm", true)
		b.set_meta(&"dust", 0.1)
	for n in nozzles:
		var b := Giant.block(root, Vector3(1.0, 0.10, 1.0), n + Vector3(0, 0.03, 0), &"metal")
		b.set_meta(&"warm", true)
