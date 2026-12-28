extends RefCounted
## How the scale looks: turned and polished brass that has stood in a cellar, on a walnut foot. A dial with engraved numbers, two dishes that thousands of weights have scratched, chains, and green where two parts meet.

const Letters := preload("res://src/under/spire/letters.gd")
const Giant := preload("res://src/under/giant.gd")
const Work := preload("res://src/under/shell_work.gd")

const X := 42.5
const FLOOR := 0.5
const PIVOT := 1.35                            ## height of the axis of the beam
const CROWN := 5.0                             ## where the chains begin
const CHAIN_END := 2.05                        ## and where they meet the beam, metres from the axis
const DIAL := Vector3(X - 0.30, 4.05, 0.0)
const DIGITS := {          # strokes of an engraver, in a box of 0.6 x 1
	"0": [[0.0, 0.2, 0.0, 0.8, 0.12, 1.0, 0.48, 1.0, 0.6, 0.8, 0.6, 0.2, 0.48, 0.0, 0.12, 0.0, 0.0, 0.2]],
	"1": [[0.12, 0.78, 0.34, 1.0, 0.34, 0.0], [0.14, 0.0, 0.54, 0.0]],
	"2": [[0.0, 0.8, 0.12, 1.0, 0.48, 1.0, 0.6, 0.8, 0.58, 0.6, 0.0, 0.0, 0.6, 0.0]],
	"5": [[0.55, 1.0, 0.08, 1.0, 0.04, 0.56, 0.4, 0.6, 0.6, 0.42, 0.6, 0.16, 0.44, 0.0, 0.14, 0.0, 0.0, 0.14]]}

static var _mats := {}


static func prepare(under: Node3D) -> void:
	for n: Array in [["brass", "brass", Color(0.84, 0.90, 1.0), 2.0, {"dust": 0.40, "worn": 0.7, "grime": 0.8}], ["dish", "brass", Color(0.94, 0.99, 1.08), 3.0, {"dust": 0.15, "worn": 1.0, "grime": 0.6}],
			["green", "plaster", Color(0.30, 0.42, 0.35), 2.0, {"dust": 0.3, "worn": 0.0, "grime": 0.8}], ["wood", "walnut", Color(0.86, 0.78, 0.72), 1.6, {"dust": 0.55, "worn": 0.8, "grime": 0.6}],
			["iron", "black_metal", Color.WHITE, 2.0, {"dust": 0.3, "worn": 0.5, "grime": 0.6}], ["enamel", "porcelain", Color(0.94, 0.90, 0.78), 1.0, {"dust": 0.25, "worn": 0.2, "grime": 0.5}]]:
		_mats[n[0]] = Giant.old(n[1], n[2], n[3], n[4])
		await under.call(&"breath")
	_mats["ink"] = Mats.plain(Color(0.05, 0.04, 0.035), 0.7)
	_mats["blue"] = Mats.plain(Color(0.05, 0.07, 0.16), 0.35, 0.7)


## Foot, column, arms and dial. They never move.
static func stand(parent: Node3D, under: Node3D) -> void:
	Work.show(parent, "Stand", await Work.mesh(under, func(k: Kit) -> void:
		_foot(k)
		_column(k)
		_dial(k)
		_age(k)))
	for b: Array in [[Vector3(2.3, 0.34, 3.0), Vector3(X, FLOOR + 0.17, 0), &"wood"], [Vector3(1.7, 0.16, 2.3), Vector3(X, FLOOR + 0.42, 0), &"wood"], [Vector3(0.44, 4.9, 0.44), Vector3(X, 2.95, 0), &"metal"],
			[Vector3(0.12, 1.5, 1.5), DIAL + Vector3(0.05, 0, 0), &"metal"]]: Giant.block(parent, b[0], b[1], b[2]).set_meta(&"dust", 0.3)


static func _foot(k: Kit) -> void:
	var wood: Material = _mats.wood
	k.box(Vector3(2.3, 0.26, 3.0), Vector3(X, FLOOR + 0.21, 0), wood, 0.05)
	k.box(Vector3(2.12, 0.06, 2.82), Vector3(X, FLOOR + 0.35, 0), wood, 0.028)
	k.box(Vector3(1.7, 0.14, 2.3), Vector3(X, FLOOR + 0.43, 0), wood, 0.05)
	_drawer(k)
	for x: float in [-0.98, 0.98]:
		for z: float in [-1.32, 1.32]:
			k.lathe([[0, 0], [0.13, 0], [0.16, 0.03], [0.15, 0.07], [0.10, 0.10], [0, 0.10]], Vector3(X + x, FLOOR, z), _mats.brass)
			k.lathe([[0, 0.0], [0.055, 0.0], [0.045, 0.018], [0, 0.024]], Vector3(X + x, FLOOR + 0.38, z), _mats.brass)          # the screw


## The weights drawer faces the hall. In this frame +z points out along
## the pull and zero is the face of the walnut, just proud of the plinth.
static func _drawer(k: Kit) -> void:
	var save := k.frame
	var tint := k.tint
	k.frame = save * Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), Vector3(X - 1.17, FLOOR + 0.215, 0))
	var brass: Material = _mats.brass
	k.box(Vector3(1.324, 0.185, 0.013), Vector3(0, 0, -0.016), _mats.ink, 0.006)
	k.box(Vector3(1.30, 0.166, 0.025), Vector3(0, 0, -0.0125), _mats.wood, 0.010)
	# Paired stringing stops in a little diamond in the brass.
	for s: float in [-1.0, 1.0]:
		k.tint = tint * Color(0.73, 0.50, 0.35)
		k.box(Vector3(1.23, 0.009, 0.003), Vector3(0, s * 0.058, 0), _mats.wood, 0.0)
		k.box(Vector3(0.009, 0.116, 0.003), Vector3(s * 0.609, 0, 0), _mats.wood, 0.0)
		k.tint = tint
		k.box(Vector3(1.216, 0.003, 0.002), Vector3(0, s * 0.058, 0.0018), brass, 0.0)
		k.box(Vector3(0.003, 0.119, 0.002), Vector3(s * 0.609, 0, 0.0018), brass, 0.0)
		k.box(Vector3(0.334, 0.003, 0.002), Vector3(s * 0.343, 0, 0.0008), brass, 0.0)
		k.extrude([Vector2(-0.046, 0), Vector2(0, 0.021), Vector2(0.046, 0), Vector2(0, -0.021)],
			0.003, Kit.put(s * 0.538, 0, 0.001), brass, 0.0)
		k.box(Vector3(0.012, 0.012, 0.002), Kit.put(s * 0.538, 0, 0.003, 0, 0, 45), _mats.wood, 0.0)
	# The backplate is cut from one piece. The screws hold its narrower ears.
	var outline := [Vector2(-0.158, 0), Vector2(-0.126, 0.026), Vector2(-0.076, 0.026),
		Vector2(-0.048, 0.049), Vector2(0, 0.058), Vector2(0.048, 0.049),
		Vector2(0.076, 0.026), Vector2(0.126, 0.026), Vector2(0.158, 0)]
	for i in range(outline.size() - 2, 0, -1):
		outline.append(Vector2(outline[i].x, -outline[i].y))
	k.extrude(outline, 0.009, Kit.put(0, 0, 0.004), brass, 0.002)
	for s: float in [-1.0, 1.0]:
		k.lathe([[0.014, 0.008], [0.014, 0.011], [0.010, 0.014], [0, 0.014]], Kit.put(s * 0.108, 0, 0, 0, 90), _mats.iron, 0.0, 16)
		k.box(Vector3(0.021, 0.003, 0.002), Kit.put(s * 0.108, 0, 0.014, 0, 0, 16 - 37 * s), _mats.ink, 0.0)
	var axis := Kit.put(0, 0, 0, 0, 90)
	k.lathe([[0.046, 0.008], [0.046, 0.012], [0.040, 0.016], [0.031, 0.016],
		[0.030, 0.021], [0.021, 0.026], [0.017, 0.041], [0.018, 0.052],
		[0.025, 0.058], [0.041, 0.065], [0.047, 0.073], [0.047, 0.090],
		[0.042, 0.096], [0.033, 0.098], [0.030, 0.096], [0, 0.096]], axis, brass, 0.0008, 32)
	# Reeding on the grip, a blue enamel button set inside the rolled lip.
	for i in 28:
		var a := i * TAU / 28.0
		k.box(Vector3(0.0035, 0.003, 0.016), Kit.put(0.047 * cos(a), 0.047 * sin(a), 0.0815, 0, 0, rad_to_deg(a)), brass, 0.0)
	k.lathe([[0.029, 0.095], [0.028, 0.099], [0.020, 0.104], [0.010, 0.107], [0, 0.108]], axis, _mats.blue, 0.0, 32)
	# The maker's paw is set into the convex button. The two outer toes
	# sit further down the curve, splayed to follow its edge.
	k.sphere(Vector3(0.010, 0.007, 0.002), Vector3(0, -0.006, 0.1072), brass, 14)
	for s: float in [-1.0, 1.0]:
		k.sphere(Vector3(0.0035, 0.005, 0.002), Kit.put(s * 0.0047, 0.009, 0.1068, 0, 0, -s * 9), brass, 10)
		k.sphere(Vector3(0.003, 0.0043, 0.002), Kit.put(s * 0.0124, 0.004, 0.106, 0, 0, -s * 28), brass, 10)
	k.frame = save


static func _column(k: Kit) -> void:
	var brass: Material = _mats.brass
	var y := FLOOR + 0.50
	k.lathe([[0, 0], [0.62, 0], [0.63, 0.035], [0.57, 0.07], [0.50, 0.075], [0.42, 0.14], [0.30, 0.20], [0.27, 0.26], [0.30, 0.30], [0.30, 0.34], [0.22, 0.38], [0.20, 0.46], [0.20, 1.02], [0.27, 1.06], [0.29, 1.12], [0.25, 1.18],
		[0.16, 1.24], [0.135, 1.9], [0.125, 2.6], [0.14, 2.7], [0.20, 2.74], [0.20, 2.80], [0.13, 2.86], [0.12, 3.75], [0.17, 3.80], [0.24, 3.86], [0.24, 3.93], [0.15, 3.99], [0.10, 4.06], [0.12, 4.12], [0.19, 4.20], [0.22, 4.32], [0.19, 4.44],
		[0.10, 4.52], [0.05, 4.56], [0.045, 4.62], [0.07, 4.66], [0.06, 4.71], [0, 4.74]], Vector3(X, y, 0), brass, 0.004, 48)
	for v: Vector2 in [Vector2(0.605, 0.075), Vector2(0.305, 0.27), Vector2(0.285, 1.05), Vector2(0.205, 2.73), Vector2(0.245, 3.85)]: _ring(k, Vector3(X, y + v.y, 0), v.x - 0.012, 0.016, Basis.IDENTITY)
	# the axis: a drum that the beam turns in
	var side := Basis(Vector3.BACK, PI * 0.5)
	k.lathe([[0, -0.36], [0.10, -0.36], [0.17, -0.32], [0.24, -0.30], [0.25, -0.27], [0.25, 0.27], [0.24, 0.30], [0.17, 0.32], [0.10, 0.36], [0, 0.36]], Transform3D(side, Vector3(X, PIVOT, 0)), brass, 0.004, 40)
	for s: float in [-1.0, 1.0]:
		_ring(k, Vector3(X + s * 0.302, PIVOT, 0), 0.175, 0.014, side)
		# an arm for the chain, bent like the neck of a swan
		var p := []
		for i in 13:
			var u := i / 12.0
			p.append(Vector3(X, CROWN - 0.38 + 0.52 * sin(u * PI * 0.72), s * (0.10 + 0.62 * u)))
		k.tube(p, [0.055, 0.05, 0.05, 0.045, 0.042, 0.04, 0.038, 0.036, 0.034, 0.032, 0.03, 0.03, 0.03], Kit.HERE, brass, true, 2, 14)
		k.sphere(0.05, arm_end(s) + Vector3(0, 0.03, 0), brass, 18)


static func arm_end(s: float) -> Vector3: return Vector3(X, CROWN - 0.38 + 0.52 * sin(PI * 0.72), s * 0.72)


## Green, where two parts meet and nobody polishes.
static func _ring(k: Kit, at: Vector3, radius: float, thick: float, turn: Basis) -> void:
	var p := []
	for i in 8:
		var a := TAU * i / 8.0
		p.append([radius + cos(a) * thick, sin(a) * thick * 0.6])
	p.append(p[0])
	k.lathe(p, Transform3D(turn, at), _mats.green, 0.0, 40)


static func _dial(k: Kit) -> void:
	var face := Transform3D(Basis(Vector3.BACK, PI * 0.5), DIAL)          # +y of the lathe looks west, to the hall
	k.lathe([[0, -0.07], [0.80, -0.07], [0.83, -0.03], [0.83, 0.03], [0.79, 0.065], [0.73, 0.07], [0.71, 0.03], [0, 0.03]], face, _mats.brass, 0.004, 72)
	k.lathe([[0, 0.028], [0.708, 0.028], [0.705, 0.044], [0, 0.044]], face, _mats.enamel, 0.0, 72)
	_ring(k, DIAL + Vector3(-0.044, 0, 0), 0.712, 0.012, Basis(Vector3.BACK, PI * 0.5))
	var x := DIAL.x - 0.046
	# A printed rule follows the bezel. The shorter arc follows the
	# sweep of the pointer, whose pivot is below the centre of the dial.
	k.lathe([[0.672, 0.046], [0.665, 0.046]], face, _mats.ink, 0.0, 88)
	k.lathe([[0.651, 0.046], [0.648, 0.046]], face, _mats.ink, 0.0, 88)
	var centre := Vector3(x, DIAL.y - 0.12, 0)
	var arc := []
	for i in range(-24, 25):
		var a := i * (0.82 / 24.0)
		arc.append(centre + Vector3(0, cos(a), sin(a)) * 0.72)
	k.tube(arc, 0.004, Kit.HERE, _mats.ink, false, 0, 5)
	for i in range(-20, 21):
		var a := i / 20.0 * 0.82
		var long := 0.096 if i % 10 == 0 else (0.070 if i % 5 == 0 else 0.036)
		var up := Vector3(0, cos(a), sin(a))
		var width := 0.007 if i % 5 == 0 else 0.0035
		k.tube([centre + up * (0.72 - long), centre + up * 0.72], width, Kit.HERE, _mats.ink, false, 0, 6)
	for i in range(-2, 3):
		var a := i * 0.41
		number(k, str(absi(i) * 10), centre + Vector3(0, cos(a), sin(a)) * 0.509, 0.090, _mats.ink)
	_dial_plate(k, x)
	k.lathe([[0, 0], [0.05, 0], [0.045, 0.05], [0, 0.06]], Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(x, DIAL.y - 0.12, 0)), _mats.brass)


## Two screw heads secure the enamel. The mark is low enough to stay
## clear of the counterweight at either stop of the beam.
static func _dial_plate(k: Kit, x: float) -> void:
	var save := k.frame
	k.frame = save * Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), Vector3(x, DIAL.y, 0))
	for side: float in [-1.0, 1.0]:
		var seat := Kit.put(side * 0.55, -0.081, 0, 0, 90)
		k.lathe([[0.036, -0.003], [0.036, 0.003], [0.030, 0.011], [0.0, 0.013]], seat, _mats.brass, 0.001, 20)
		k.box(Vector3(0.050, 0.009, 0.004), Kit.put(side * 0.55, -0.081, 0.013, 0, 0, 15 + side * 47), _mats.iron, 0.0)
		k.box(Vector3(0.096, 0.005, 0.002), Vector3(side * 0.242, -0.479, 0), _mats.ink, 0.0)
		k.box(Vector3(0.017, 0.017, 0.002), Kit.put(side * 0.177, -0.479, 0, 0, 0, 45), _mats.ink, 0.0)
	Letters.stamp(k, "FELIS", 0.069, _mats.ink, Kit.put(0, -0.37, 0), 0.12)
	Letters.stamp(k, "NO. 120", 0.043, _mats.ink, Kit.put(0, -0.479, 0), 0.13)
	k.frame = save


## Cut into the metal by hand, readable from the west. at: its middle.
static func number(k: Kit, text: String, at: Vector3, high: float, mat: Material) -> void:
	var z := -text.length() * 0.40 * high
	for c in text:
		for line: Array in DIGITS[c]:
			var p := []
			for i in line.size() / 2: p.append(at + Vector3(0, (float(line[i * 2 + 1]) - 0.5) * high, z + (float(line[i * 2]) + 0.1) * high))
			k.tube(p, high * 0.065, Kit.HERE, mat, false, 1, 6)
		z += 0.80 * high


## Hands have kept the edges bright. Between them the brass is brown, with a breath of green where dust and damp lie, and the green itself is broken into spots.
static func _age(k: Kit) -> void:
	var n := FastNoiseLite.new()
	n.frequency = 1.7
	n.fractal_octaves = 4
	var brown := Color(0.50, 0.42, 0.34)
	var green := Color(0.42, 0.66, 0.60)
	for name: String in ["brass", "dish", "green"]:
		if not k._bufs.has(_mats[name]): continue
		var b: Kit.Buf = k._bufs[_mats[name]]
		var much := 0.35 if name == "dish" else 1.0          # its rings are far apart, spots would become rays
		for i in b.v.size():
			var a := n.get_noise_3dv(b.v[i]) + 0.12 * maxf(-b.n[i].y, 0.0)
			var c := n.get_noise_3dv(b.v[i] * 2.3 + Vector3(9, 4, 2))
			if name == "green": b.c[i] *= Color(0.62, 0.50, 0.36).lerp(Color.WHITE, smoothstep(-0.12, 0.10, c))
			else: b.c[i] *= Color.WHITE.lerp(brown, smoothstep(-0.05, 0.34, a) * 0.85 * much).lerp(green, smoothstep(0.16, 0.42, c) * 0.7 * much)


# --- what moves. Drawn around its own middle ---

static func beam(parent: Node3D, under: Node3D) -> void:
	Work.show(parent, "Looks", await Work.mesh(under, func(k: Kit) -> void:
		var brass: Material = _mats.brass
		var outline := []
		for i in 25:
			var u := lerpf(-1.0, 1.0, i / 24.0)
			outline.append(Vector2(u * 3.2, 0.10 + 0.15 * pow(1.0 - absf(u), 1.6)))
		for i in 25:
			var u := lerpf(1.0, -1.0, i / 24.0)
			outline.append(Vector2(u * 3.2, -0.06 - 0.12 * pow(1.0 - absf(u), 1.6)))
		var along := Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT)
		k.extrude(outline, 0.13, Transform3D(along, Vector3.ZERO), brass, 0.018)
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(0.16, 0.035, 2.3), Transform3D(Basis(Vector3.RIGHT, s * 0.028), Vector3(0, 0.04, s * 1.62)), brass, 0.012)          # a rib on both sides
			for i in 9: number_mark(k, s * (0.75 + i * 0.25), i)
			k.lathe([[0, -0.13], [0.10, -0.13], [0.13, -0.10], [0.13, 0.10], [0.10, 0.13], [0, 0.13]], Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0, 0.02, s * 3.2)), brass, 0.003, 28)
			_ring(k, Vector3(-0.115, 0.02, s * 3.2), 0.115, 0.014, Basis(Vector3.BACK, PI * 0.5))
			k.lathe([[0.03, -0.012], [0.05, -0.012], [0.05, 0.012], [0.03, 0.012], [0.03, -0.012]], Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.165, s * CHAIN_END)), brass, 0.0, 20)
		_age(k)))


## The marks on the side of the beam that looks to the hall.
static func number_mark(k: Kit, z: float, i: int) -> void:
	k.rod(Vector3(-0.0845, 0.052, z), Vector3(-0.0845, 0.052 - (0.05 if i % 2 else 0.028), z), 0.004, _mats.ink, 0)


static func pan(parent: Node3D, under: Node3D) -> void:
	Work.show(parent, "Looks", await Work.mesh(under, func(k: Kit) -> void:
		var up := []          # the inside: a flat floor, turned in rings, and a rim that lies outwards
		for v: Array in [[0.0, 0.0], [0.20, 0.0], [0.205, 0.004], [0.215, 0.0], [0.46, 0.0], [0.465, 0.004], [0.475, 0.0], [0.70, 0.004], [0.78, 0.025], [0.86, 0.075], [0.92, 0.115], [0.945, 0.130], [0.965, 0.127], [0.970, 0.112], [0.955, 0.098]]: up.append(v)
		for v: Array in [[0.90, 0.065], [0.80, -0.010], [0.70, -0.045], [0.45, -0.060], [0.20, -0.066], [0.0, -0.066]]: up.append(v)
		up.reverse()          # a lathe wants the profile from the bottom up along the outside
		k.lathe(up, Kit.HERE, _mats.dish, 0.003, 96)
		k.lathe([[0, -0.45], [0.09, -0.45], [0.11, -0.41], [0.07, -0.37], [0.055, -0.30], [0.055, -0.20], [0.09, -0.17], [0.09, -0.15], [0.14, -0.11], [0.26, -0.075], [0.30, -0.060], [0, -0.055]], Kit.HERE, _mats.brass, 0.003, 40)
		_ring(k, Vector3(0, -0.062, 0), 0.305, 0.018, Basis.IDENTITY)
		_ring(k, Vector3(0, -0.165, 0), 0.090, 0.012, Basis.IDENTITY)
		_pan_fittings(k)
		_age(k)))


## A retaining nut on the stem, fine turning marks and a crescent of
## darker metal behind the five rivets visible from inside the pan.
static func _pan_fittings(k: Kit) -> void:
	var saved := k.tint
	var brass: Material = _mats.brass
	k.lathe([[0.054, -0.260], [0.075, -0.254], [0.075, -0.205], [0.056, -0.199]], Kit.HERE, brass, 0.001, 6)
	k.tint = saved * Color(0.47, 0.36, 0.28)
	k.lathe([[0.054, -0.205], [0.081, -0.203], [0.081, -0.195], [0.055, -0.194]], Kit.HERE, brass, 0.0, 32)
	k.tint = saved * Color(0.94, 0.89, 0.85)
	for r: float in [0.385, 0.398, 0.562]:
		var h := -0.060 + (r - 0.45) * (0.024 if r < 0.45 else 0.060)
		k.lathe([[r - 0.002, h + 0.0003], [r, h - 0.0012], [r + 0.002, h + 0.0003]], Kit.HERE, _mats.dish, 0.0, 96)
	k.tint = saved * Color(0.91, 0.76, 0.61)
	k.sheet(20, 6, func(u: float, v: float) -> Vector3:
		var a := 2.42 + (u - 0.5) * (0.84 - 0.08 * pow(absf(2.0 * v - 1.0), 4.0))
		var r := 0.62 + 0.12 * v
		var h := -0.045 + (r - 0.70) * (0.06 if r < 0.70 else 0.35)
		return Vector3(cos(a) * r, h - 0.010, sin(a) * r), Kit.HERE, brass, Vector2(0.57, 0.12), 0.013)
	k.tint = saved
	for i in 5:
		var a := 2.1 + i * 0.16
		var at := Vector3(cos(a) * 0.68, 0, sin(a) * 0.68)
		k.sphere(Vector3(0.016, 0.010, 0.016), at + Vector3.UP * 0.004, brass, 10)
		k.lathe([[0, -0.068], [0.010, -0.067], [0.017, -0.062], [0.018, -0.055]], at, brass, 0.0, 14)


static func needle(parent: Node3D, under: Node3D) -> Node3D:
	var n := Node3D.new()
	n.position = Vector3(DIAL.x - 0.075, DIAL.y - 0.12, 0)
	parent.add_child(n)
	Work.show(n, "Needle", await Work.mesh(under, func(k: Kit) -> void:
		var front := Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), Vector3.ZERO)
		k.extrude([Vector2(-0.020, -0.128), Vector2(0.020, -0.128), Vector2(0.014, 0.14),
			Vector2(0.004, 0.699), Vector2(-0.004, 0.699), Vector2(-0.014, 0.14)], 0.012, front, _mats.blue, 0.001)
		var facing := Basis(Vector3.BACK, PI * 0.5)
		k.lathe([[0.041, -0.008], [0.041, 0.008], [0.023, 0.008], [0.023, -0.008], [0.041, -0.008]],
			Transform3D(facing, Vector3(0, -0.144, 0)), _mats.blue, 0.002, 24)
		k.lathe([[0.063, -0.010], [0.063, 0.009], [0.051, 0.015], [0.044, 0.008]],
			Transform3D(facing, Vector3.ZERO), _mats.brass, 0.001, 28)))
	return n


## A chain of one metre that hangs along +y. hang() stretches it by a few parts of a hundred, nobody sees that.
static func chain(parent: Node3D, under: Node3D) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	Work.show(n, "Chain", await Work.mesh(under, func(k: Kit) -> void:
		var links := 36
		for i in links:
			var p := []
			for j in 13:
				var a := TAU * j / 12.0
				p.append(Vector3(cos(a) * 0.030, sin(a) * 0.0215, 0))
			var turn := Basis(Vector3.UP, PI * 0.5 * (i % 2) + 0.35)
			k.tube(p, 0.0085, Transform3D(turn, Vector3(sin(PI * (i + 0.5) / links) * -0.02, (i + 0.5) / links, 0)).scaled_local(Vector3(1.0, 0.95, 1.0)), _mats.brass, true, 0, 7)))
	return n


## From the arm to the beam, wherever that is now.
static func hang(n: Node3D, s: float, tilt: float) -> void:
	var a := arm_end(s)
	var b := Vector3(X, PIVOT, 0) + Basis(Vector3.RIGHT, tilt) * Vector3(0, 0.165, s * CHAIN_END)
	var way := b - a
	var y := way.normalized()
	n.transform = Transform3D(Basis(Vector3.RIGHT, y, Vector3.RIGHT.cross(y)) * Basis.from_scale(Vector3(1.9, way.length(), 1.9)), a)
