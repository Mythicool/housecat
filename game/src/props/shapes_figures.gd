class_name PropShapesFigures
extends RefCounted
## The small figures on shelves and window sills. Which one it is says its title: "little wooden fox", "china hen". A title that names nobody gives the gray cat.
## figure = china or glass, it breaks. carving = wood, it only falls. Origin: middle of the underside, the face to -z. True size, a room may ask for another one.
## All colours of a figure lie in the points of its mesh: one material, one draw call. Only the glass bird has two.

const WHO := ["fox", "cub", "hare", "hen", "shepherd", "sheep", "duck", "robot", "house", "deer", "bird"]
const H := Transform3D.IDENTITY
const BOTH: Array[float] = [-1.0, 1.0]
# stains on birch
const FOX := Color(0.80, 0.34, 0.12)
const PALE := Color.WHITE
const SOOT := Color(0.16, 0.12, 0.09)
const NUT := Color(0.52, 0.36, 0.24)
# paint on china
const INK := Color(0.05, 0.05, 0.07)
const BLUE := Color(0.10, 0.20, 0.45)
const RED := Color(0.72, 0.07, 0.05)
const GILT := Color(0.80, 0.56, 0.16)
const GREEN := Color(0.24, 0.42, 0.16)


static func build(k: Kit, kind: StringName, o: Dictionary) -> bool:
	if kind != &"figure" and kind != &"carving": return false
	var title := str(o.get("title", "")).to_lower()
	var who := "cat"
	for w: String in WHO:
		if title.contains(w):
			who = w
			break
	match who:
		"fox": _fox(k, 1.0, 1.0)
		"cub": _fox(k, 0.68, 0.90)
		"hare": _hare(k)
		"bird":
			if title.contains("glass"): _glass_bird(k)
			else: _bird(k)
		"house": _house(k)
		"deer": _deer(k)
		"duck": _duck(k)
		"robot": _robot(k)
		"hen": _hen(k)
		"shepherd": _shepherd(k)
		"sheep": _sheep(k)
		_: _cat(k)
	k.frame = H
	k.tint = Color.WHITE
	return true


static func _wood(k: Kit, stain := PALE) -> Material:
	k.tint = stain
	return Mats.of("birch")


static func _china(k: Kit, paint := Color.WHITE) -> Material:
	k.tint = paint
	return Mats.of("porcelain")


## A pointed brush stroke, sunk at the ends. Use the figure's own stain
## or glaze so tiny details stay in its single material batch.
static func _stroke(k: Kit, p: Array, r: float, m: Material) -> void:
	var radii := PackedFloat32Array()
	radii.resize(p.size())
	radii.fill(r)
	radii[0] = 0.0
	radii[-1] = 0.0
	k.tube(p, radii, H, m, false, 0, 5)


## A folded feather follows the ellipsoid of the carved wing, in its own
## frame. Sink both edges of the vane into the ground and lift the quill.
static func _wing(k: Kit, at: Transform3D, r: Vector3, side: float, shades: Array, m: Material, limit := 1.0) -> void:
	var w := k.frame
	k.frame = w * at
	for i in 4:
		k.tint = shades[i]
		k.sheet(6, 3, func(u: float, v: float) -> Vector3:
			var z := lerpf(-0.53 + i * 0.046, 0.68 - absf(i - 1.5) * 0.09, u)
			var spread := 0.008 + 0.146 * sin(PI * u)
			var y := (1.5 - i) * (0.26 + 0.038 * u) + 0.076 * sin(PI * u)
			y += (v - 0.5) * side * 2 * spread
			var raised := 0.00069 * sin(PI * u) * sin(PI * v)
			var x := r.x * sqrt(1.0 - y * y - z * z) + raised - 0.00021
			var edge := side * (at * Vector3(0, y * r.y, z * r.z)).x
			x = minf(x, (limit - edge) / at.basis.x.x)
			return Vector3(side * x, y * r.y, z * r.z),
			H, m, Vector2(1.2 * r.z, 0.3 * r.y))
	# Scallops mark the smaller feathers at the shoulder.
	for i in 3:
		var dy := (i - 1) * 0.29
		var z := -0.55 - (0.08 if i == 1 else 0.0)
		var x := r.x * sqrt(1.0 - dy * dy - z * z)
		k.tint = shades[(i + 2) % 4]
		k.sphere(Vector3(0.00033, 0.12 * r.y, 0.146 * r.z),
			Vector3(side * (x - 0.00013), dy * r.y, z * r.z), m, 8)
	k.frame = w


## A cone that is thin from front to back: ears, tail feathers.
static func _flat(k: Kit, a: Vector3, b: Vector3, ra: float, rb: float, thin: float, m: Material) -> void:
	var d := b - a
	k.tube([Vector3.ZERO, Vector3(d.x, d.y, d.z / thin)], [ra, rb], Transform3D(Basis.from_scale(Vector3(1, 1, thin)), a), m, false, 2, 12)


# =====================================================================  carved from wood

## Sits with its tail around its feet. The cub is the same animal with a small body and a big head.
static func _fox(k: Kit, body: float, head: float) -> void:
	k.frame = Transform3D(Basis.from_scale(Vector3.ONE * body), Vector3.ZERO)
	k.tube([Vector3(0, 0.0015, 0.006), Vector3(0, 0.017, 0.006), Vector3(0, 0.033, 0.003), Vector3(0, 0.050, -0.004)], [0.0150, 0.0185, 0.0150, 0.0085], H, _wood(k, FOX), true, 1, 16)
	k.sphere(Vector3(0.0092, 0.0150, 0.0070), Kit.put(0, 0.0335, -0.0082, 0, -12), _wood(k), 12)
	for s in BOTH:
		k.sphere(Vector3(0.0082, 0.0120, 0.0125), Vector3(s * 0.0122, 0.0120, 0.0045), _wood(k, FOX), 16)
		k.tube([Vector3(s * 0.0072, 0.030, -0.0085), Vector3(s * 0.0070, 0.0105, -0.0135)], [0.0050, 0.0037], H, _wood(k, FOX), false, 1, 8)
		k.tube([Vector3(s * 0.0070, 0.0125, -0.0131), Vector3(s * 0.0070, 0.0034, -0.0146)], [0.0039, 0.0034], H, _wood(k, SOOT), false, 1, 8)
		k.sphere(Vector3(0.0041, 0.0027, 0.0058), Vector3(s * 0.0070, 0.0027, -0.0170), _wood(k, SOOT), 10)
		k.sphere(Vector3(0.0041, 0.0027, 0.0060), Vector3(s * 0.0150, 0.0027, -0.0070), _wood(k, SOOT), 10)
	k.tube([Vector3(0.002, 0.0060, 0.0190), Vector3(0.0130, 0.0065, 0.0185), Vector3(0.0185, 0.0068, 0.0080), Vector3(0.0180, 0.0062, -0.0040)], [0.0040, 0.0062, 0.0068, 0.0052], H, _wood(k, FOX), true, 2, 12)
	k.tube([Vector3(0.0180, 0.0068, -0.0039), Vector3(0.0168, 0.0053, -0.0120), Vector3(0.0136, 0.0048, -0.0178)], [0.0063, 0.0040, 0.0008], H, _wood(k), true, 2, 12)
	k.frame = Transform3D(Basis.from_scale(Vector3.ONE * head), Vector3(0, 0.049, -0.004) * body)
	k.sphere(Vector3(0.0130, 0.0108, 0.0118), Vector3(0, 0.0095, -0.0015), _wood(k, FOX), 18)
	k.tube([Vector3(0, 0.0082, -0.0080), Vector3(0, 0.0062, -0.0190)], [0.0076, 0.0024], H, _wood(k, FOX), false, 2, 14)
	k.tube([Vector3(0, 0.0056, -0.0075), Vector3(0, 0.0044, -0.0180)], [0.0077, 0.0020], H, _wood(k), false, 2, 14)
	k.sphere(0.0021, Vector3(0, 0.0064, -0.0208), _wood(k, SOOT), 8)
	for s in BOTH:
		k.sphere(Vector3(0.0058, 0.0062, 0.0058), Vector3(s * 0.0078, 0.0060, -0.0058), _wood(k), 12)
		_flat(k, Vector3(s * 0.0080, 0.0160, 0.0005), Vector3(s * 0.0108, 0.0352, 0.0020), 0.0066, 0.0007, 0.5, _wood(k, FOX))
		_flat(k, Vector3(s * 0.0083, 0.0172, -0.0016), Vector3(s * 0.0104, 0.0308, -0.0004), 0.0042, 0.0005, 0.5, _wood(k, SOOT))
		k.sphere(0.0015, Vector3(s * 0.0056, 0.0118, -0.0113), _wood(k, SOOT), 8)
		k.sphere(0.00043, Vector3(s * 0.0060, 0.01235, -0.01244), _wood(k), 6)
		_stroke(k, [Vector3(s * 0.0033, 0.0135, -0.0111),
			Vector3(s * 0.0053, 0.0145, -0.0108), Vector3(s * 0.0075, 0.0144, -0.0095),
			Vector3(s * 0.0091, 0.0132, -0.0084)], 0.00072, _wood(k, Color("ffdaa2")))
		# A line from the nose back to each cheek and three little
		# burned-in whisker dots. The cub has a distinctive brow blaze.
		_stroke(k, [Vector3(0, 0.0048, -0.0202), Vector3(s * 0.0020, 0.0041, -0.0180),
			Vector3(s * 0.0034, 0.0045, -0.0153), Vector3(s * 0.0048, 0.0051, -0.0121)],
			0.00029, _wood(k, SOOT))
		for i in 3:
			var x := 0.0083 + 0.0016 * i
			var y := 0.0054 + 0.0014 * (i % 2)
			var z := -0.0058 - 0.0058 * sqrt(1 - pow((x - 0.0078) / 0.0058, 2) - pow((y - 0.006) / 0.0062, 2))
			k.sphere(0.00045, Vector3(s * x, y, z + 0.00018), _wood(k, NUT), 6)
		_stroke(k, [Vector3(s * 0.0083, 0.0183, -0.0032), Vector3(s * 0.0090, 0.0210, -0.00348),
			Vector3(s * 0.0103, 0.0288, -0.0011)], 0.00094, _wood(k, Color("c27054")))
	if body < 1.0:
		_stroke(k, [Vector3(0, 0.0104, -0.0129), Vector3(0, 0.0138, -0.0122),
			Vector3(0, 0.017, -0.0098), Vector3(0, 0.0196, -0.005)], 0.00115, _wood(k))


## Upright, the ears laid back a little.
static func _hare(k: Kit) -> void:
	var fur := Color(0.74, 0.60, 0.46)
	k.tube([Vector3(0, 0.0015, 0.006), Vector3(0, 0.015, 0.006), Vector3(0, 0.031, 0.002), Vector3(0, 0.046, -0.003)], [0.0130, 0.0165, 0.0128, 0.0082], H, _wood(k, fur), true, 1, 16)
	k.sphere(Vector3(0.0082, 0.0145, 0.0060), Kit.put(0, 0.028, -0.0080, 0, -10), _wood(k), 12)
	k.sphere(Vector3(0.0092, 0.0098, 0.0118), Kit.put(0, 0.0535, -0.0060, 0, -8), _wood(k, fur), 18)
	k.sphere(Vector3(0.0060, 0.0050, 0.0055), Vector3(0, 0.0505, -0.0150), _wood(k), 14)
	k.sphere(Vector3(0.0016, 0.0011, 0.0010), Vector3(0, 0.0528, -0.0200), _wood(k, SOOT), 8)
	k.sphere(0.0058, Vector3(0, 0.0095, 0.0205), _wood(k), 12)
	for s in BOTH:
		k.sphere(Vector3(0.0072, 0.0130, 0.0138), Vector3(s * 0.0132, 0.0132, 0.0042), _wood(k, fur), 16)
		k.sphere(Vector3(0.0046, 0.0030, 0.0112), Vector3(s * 0.0142, 0.0030, -0.0080), _wood(k, fur), 12)
		k.tube([Vector3(s * 0.0062, 0.0310, -0.0070), Vector3(s * 0.0060, 0.0190, -0.0125), Vector3(s * 0.0056, 0.0062, -0.0140)], [0.0042, 0.0034, 0.0030], H, _wood(k, fur), false, 1, 10)
		k.sphere(Vector3(0.0034, 0.0024, 0.0050), Vector3(s * 0.0056, 0.0024, -0.0158), _wood(k, fur), 10)
		k.tube([Vector3(s * 0.0040, 0.0600, -0.0030), Vector3(s * 0.0062, 0.0740, 0.0010), Vector3(s * 0.0074, 0.0890, 0.0065)], [0.0032, 0.0048, 0.0012], H, _wood(k, fur), true, 2, 12)
		k.tube([Vector3(s * 0.0044, 0.0625, -0.0046), Vector3(s * 0.0063, 0.0740, -0.0018), Vector3(s * 0.0073, 0.0855, 0.0032)], [0.0018, 0.0030, 0.0008], H, _wood(k, Color(0.72, 0.44, 0.34)), true, 2, 10)
		k.sphere(0.0016, Vector3(s * 0.0078, 0.0560, -0.0112), _wood(k, SOOT), 8)
		k.sphere(0.00046, Vector3(s * 0.00845, 0.05652, -0.01226), _wood(k), 6)
		_stroke(k, [Vector3(s * 0.004, 0.0567, -0.0150), Vector3(s * 0.0056, 0.0583, -0.01355),
			Vector3(s * 0.0072, 0.0582, -0.0103), Vector3(s * 0.0081, 0.056, -0.0089)],
			0.00072, _wood(k))
		_stroke(k, [Vector3(0, 0.0523, -0.0201), Vector3(0, 0.0505, -0.0205),
			Vector3(s * 0.0016, 0.0496, -0.0202), Vector3(s * 0.0033, 0.0504, -0.01935)],
			0.00029, _wood(k, SOOT))
		for i in 2:
			_stroke(k, [Vector3(s * 0.0034, 0.0514 - i * 0.0017, -0.0191),
				Vector3(s * 0.0046, 0.0517 - i * 0.0021, -0.0185),
				Vector3(s * 0.0059, 0.0523 - i * 0.0032, -0.0160)], 0.00029, _wood(k, NUT))
		_stroke(k, [Vector3(s * 0.0048, 0.065, -0.0058), Vector3(s * 0.0063, 0.074, -0.00485),
			Vector3(s * 0.007, 0.0826, 0.0003)], 0.00055, _wood(k, Color("f0b68a")))


## A robin on two wires, turned and carved, on a dark foot.
static func _bird(k: Kit) -> void:
	k.lathe([[0, 0], [0.0159, 0], [0.0165, 0.0007], [0.0165, 0.0026],
		[0.0158, 0.0030], [0.014, 0.0056], [0.0124, 0.0062], [0, 0.0066]],
		H, _wood(k, NUT), 0, 26)
	k.lathe([[0.0158, 0.003], [0.01588, 0.00365], [0.01469, 0.00468]],
		H, _wood(k, Color("e6b767")), 0, 26)
	for s in BOTH: k.rod(Vector3(s * 0.0032, 0.0055, 0.0010), Vector3(s * 0.0042, 0.0260, 0.0005), 0.0008, _wood(k, SOOT))
	var back := Color(0.50, 0.38, 0.27)
	k.sphere(Vector3(0.0122, 0.0125, 0.0165), Kit.put(0, 0.0370, 0.0010, 0, 24), _wood(k, back), 20)
	k.sphere(Vector3(0.0104, 0.0115, 0.0110), Vector3(0, 0.0345, -0.0040), _wood(k), 14)
	k.sphere(Vector3(0.0096, 0.0098, 0.0080), Vector3(0, 0.0440, -0.0082), _wood(k, Color(0.88, 0.32, 0.10)), 16)
	k.sphere(Vector3(0.0092, 0.0088, 0.0092), Vector3(0, 0.0560, -0.0052), _wood(k, back), 18)
	k.sphere(Vector3(0.0074, 0.0066, 0.0060), Vector3(0, 0.0545, -0.0096), _wood(k, Color(0.88, 0.32, 0.10)), 14)
	k.tube([Vector3(0, 0.0555, -0.0140), Vector3(0, 0.0545, -0.0196)], [0.0018, 0.0003], H, _wood(k, SOOT), false, 2, 8)
	_flat(k, Vector3(0, 0.0330, 0.0125), Vector3(0, 0.0265, 0.0290), 0.0056, 0.0034, 0.9, _wood(k, SOOT))
	for s in BOTH:
		var wing := Kit.put(s * 0.0112, 0.0375, 0.0040, s * -7, 26)
		var span := Vector3(0.0030, 0.0075, 0.0138)
		k.sphere(span, wing, _wood(k, Color("533224")), 14)
		_wing(k, wing, span, s, [Color("b87b42"), Color("ac6c41"), NUT, Color("ad754e")], _wood(k))
		k.sphere(0.0013, Vector3(s * 0.0066, 0.0575, -0.0112), _wood(k, SOOT), 8)
		k.sphere(0.00037, Vector3(s * 0.00718, 0.05805, -0.01202), _wood(k), 6)
		_stroke(k, [Vector3(s * 0.0035, 0.0594, -0.0125), Vector3(s * 0.005, 0.0603, -0.0116),
			Vector3(s * 0.0076, 0.0594, -0.009)], 0.00055, _wood(k, Color("e5874d")))
		for i in 3:
			var y := 0.039 + i * 0.0028
			var x := s * (0.003 + 0.00068 * i)
			var z := -0.0082 - 0.008 * sqrt(1 - pow(x / 0.0096, 2) - pow((y - 0.044) / 0.0098, 2))
			_stroke(k, [Vector3(x * 0.65, y + 0.0014, z + 0.00018), Vector3(x, y, z),
				Vector3(x * 1.4, y + 0.0012, z + 0.00038)], 0.00042, _wood(k, Color("ffc078")))


## Red boards, white corners, a roof of slate and a warm window.
static func _house(k: Kit) -> void:
	var wall := Color(0.62, 0.16, 0.11)
	var slate := Color(0.22, 0.21, 0.21)
	k.box(Vector3(0.045, 0.003, 0.040), Vector3(0, 0.0015, 0), _wood(k, NUT), 0.0008)
	k.extrude([Vector2(-0.0170, 0.003), Vector2(0.0170, 0.003), Vector2(0.0170, 0.034), Vector2(0, 0.0535), Vector2(-0.0170, 0.034)], 0.0310, H, _wood(k, wall), 0.0006)
	for s in BOTH:
		k.box(Vector3(0.0300, 0.0026, 0.0385), Kit.put(s * 0.0106, 0.0432, 0, 0, 0, -s * 48.9), _wood(k, slate), 0.0006)
		for z: float in [-0.0150, 0.0150]: k.box(Vector3(0.0026, 0.0310, 0.0026), Vector3(s * 0.0165, 0.0185, z), _wood(k), 0.0004)
		for z: float in [-0.0072, 0.0072]:
			k.box(Vector3(0.0012, 0.0092, 0.0078), Vector3(s * 0.0172, 0.0205, z), _wood(k), 0)
			k.box(Vector3(0.0010, 0.0070, 0.0056), Vector3(s * 0.0177, 0.0205, z), _wood(k, SOOT), 0.0)
	k.box(Vector3(0.0080, 0.0170, 0.0014), Vector3(-0.0055, 0.0115, -0.0158), _wood(k), 0.0004)
	k.box(Vector3(0.0062, 0.0154, 0.0014), Vector3(-0.0055, 0.0108, -0.0163), _wood(k, Color(0.20, 0.34, 0.30)), 0.0004)
	k.sphere(0.0006, Vector3(-0.0032, 0.0110, -0.0173), _wood(k, Color(0.95, 0.70, 0.25)), 6)
	k.box(Vector3(0.0100, 0.0100, 0.0014), Vector3(0.0070, 0.0205, -0.0158), _wood(k), 0.0004)
	k.box(Vector3(0.0082, 0.0082, 0.0012), Vector3(0.0070, 0.0205, -0.0163), _wood(k, Color(1.0, 0.82, 0.36)), 0.0)
	k.box(Vector3(0.0008, 0.0084, 0.0014), Vector3(0.0070, 0.0205, -0.0165), _wood(k), 0.0)
	k.box(Vector3(0.0084, 0.0008, 0.0014), Vector3(0.0070, 0.0205, -0.0165), _wood(k), 0.0)
	k.cylinder(0.0030, 0.0012, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0.0410, -0.0152)), _wood(k, SOOT), 0.0002)
	k.box(Vector3(0.0072, 0.0260, 0.0072), Vector3(0.0088, 0.0530, 0.0060), _wood(k, Color(0.55, 0.30, 0.22)), 0.0005)
	k.box(Vector3(0.0088, 0.0022, 0.0088), Vector3(0.0088, 0.0668, 0.0060), _wood(k, slate), 0.0005)
	k.box(Vector3(0.0047, 0.00012, 0.0047), Vector3(0.0088, 0.06784, 0.006), _wood(k, INK), 0)
	# Narrow laps in the roof, a bargeboard and glazed side lights.
	for s in BOTH:
		k.frame = Kit.put(s * 0.0106, 0.0432, 0, 0, 0, -s * 48.9)
		for i in 5:
			k.box(Vector3(0.00068, 0.00046, 0.0383), Vector3(s * (i - 2) * 0.0058, 0.00136, 0),
				_wood(k, Color("524a46")), 0)
		k.box(Vector3(0.0296, 0.0014, 0.0011), Vector3(0, -0.00022, -0.01895), _wood(k), 0)
		k.frame = H
		for z: float in [-0.0072, 0.0072]:
			k.box(Vector3(0.00036, 0.0069, 0.00052), Vector3(s * 0.01825, 0.0205, z), _wood(k), 0)
			k.box(Vector3(0.00036, 0.00052, 0.0056), Vector3(s * 0.01822, 0.0205, z), _wood(k), 0)
	k.box(Vector3(0.0020, 0.0014, 0.0384), Vector3(0, 0.0547, 0), _wood(k, slate), 0)
	for x: float in [-0.010, -0.005, 0, 0.005, 0.010]:
		k.box(Vector3(0.00058, 0.012, 0.00045), Vector3(x, 0.0306, -0.01552), _wood(k, Color("81382c")), 0)
	k.box(Vector3(0.011, 0.001, 0.003), Vector3(0.007, 0.0154, -0.0168), _wood(k), 0)
	k.box(Vector3(0.012, 0.001, 0.004), Vector3(-0.0055, 0.0034, -0.0175), _wood(k, slate), 0)
	k.lathe([[0.0024, 0], [0.0024, 0.00112], [0, 0.00129]],
		Kit.put(0, 0.041, -0.01552, 0, -90), _wood(k, Color("ffd786")), 0, 12)
	k.box(Vector3(0.005, 0.00058, 0.00052), Vector3(0, 0.041, -0.01682), _wood(k), 0)
	k.box(Vector3(0.00058, 0.005, 0.00052), Vector3(0, 0.041, -0.01685), _wood(k), 0)


## Legs like matches, twigs for antlers.
static func _deer(k: Kit) -> void:
	var coat := Color(0.70, 0.46, 0.28)
	k.tube([Vector3(0, 0.0370, 0.0150), Vector3(0, 0.0372, 0.0050), Vector3(0, 0.0385, -0.0085)], [0.0072, 0.0080, 0.0088], H, _wood(k, coat), true, 2, 14)
	k.sphere(Vector3(0.0066, 0.0060, 0.0128), Vector3(0, 0.0340, 0.0025), _wood(k), 14)
	k.tube([Vector3(0, 0.0400, -0.0085), Vector3(0, 0.0500, -0.0135), Vector3(0, 0.0592, -0.0140)], [0.0076, 0.0052, 0.0044], H, _wood(k, coat), true, 2, 14)
	k.tube([Vector3(0, 0.0600, -0.0125), Vector3(0, 0.0586, -0.0190), Vector3(0, 0.0566, -0.0250)], [0.0052, 0.0044, 0.0026], H, _wood(k, coat), true, 2, 14)
	k.sphere(0.0017, Vector3(0, 0.0572, -0.0276), _wood(k, SOOT), 8)
	k.sphere(Vector3(0.0032, 0.0046, 0.0032), Vector3(0, 0.0395, 0.0222), _wood(k), 10)
	var horn := Color(0.40, 0.28, 0.19)
	for s in BOTH:
		k.tube([Vector3(s * 0.0044, 0.0345, 0.0125), Vector3(s * 0.0062, 0.0180, 0.0150), Vector3(s * 0.0066, 0.0010, 0.0145)], [0.0034, 0.0019, 0.0016], H, _wood(k, coat), false, 1, 10)
		k.tube([Vector3(s * 0.0048, 0.0350, -0.0100), Vector3(s * 0.0062, 0.0180, -0.0108), Vector3(s * 0.0066, 0.0010, -0.0118)], [0.0034, 0.0018, 0.0015], H, _wood(k, coat), false, 1, 10)
		for z: float in [0.0145, -0.0117]:
			k.lathe([[0, 0], [0.0019, 0], [0.0021, 0.00032], [0.0021, 0.0037],
				[0.0015, 0.004]], Vector3(s * 0.0066, 0, z), _wood(k, SOOT), 0, 8)
		_flat(k, Vector3(s * 0.0036, 0.0620, -0.0105), Vector3(s * 0.0128, 0.0640, -0.0085), 0.0026, 0.0006, 0.6, _wood(k, coat))
		k.sphere(0.0011, Vector3(s * 0.0043, 0.0605, -0.0178), _wood(k, SOOT), 8)
		k.sphere(0.00036, Vector3(s * 0.00484, 0.06096, -0.01835), _wood(k), 6)
		_stroke(k, [Vector3(s * 0.0024, 0.0597, -0.0222), Vector3(s * 0.0032, 0.06195, -0.019),
			Vector3(s * 0.0042, 0.0623, -0.0153)], 0.00055, _wood(k))
		_stroke(k, [Vector3(s * 0.0048, 0.0625, -0.0114), Vector3(s * 0.0074, 0.0628, -0.0112),
			Vector3(s * 0.0112, 0.0635, -0.0095)], 0.0007, _wood(k, Color("f7bf8e")))
		for i in 6:
			var z := 0.012 - i * 0.00365
			var dy := 0.0032 + (i % 2) * 0.0023
			var r := 0.0075 + i * 0.00024
			k.sphere(Vector3(0.00086, 0.00093, 0.00134),
				Vector3(s * sqrt(r * r - dy * dy), 0.0371 + 0.00022 * i + dy, z), _wood(k), 6)
		k.tube([Vector3(s * 0.0020, 0.0625, -0.0125), Vector3(s * 0.0085, 0.0695, -0.0095), Vector3(s * 0.0100, 0.0795, -0.0125)], [0.0011, 0.0009, 0.0005], H, _wood(k, horn), true, 2, 7)
		k.tube([Vector3(s * 0.0058, 0.0668, -0.0108), Vector3(s * 0.0060, 0.0735, -0.0155)], [0.0008, 0.0004], H, _wood(k, horn), false, 2, 6)
		k.tube([Vector3(s * 0.0092, 0.0715, -0.0098), Vector3(s * 0.0160, 0.0765, -0.0085)], [0.0008, 0.0004], H, _wood(k, horn), false, 2, 6)
		k.tube([Vector3(s * 0.0098, 0.0755, -0.0110), Vector3(s * 0.0070, 0.0800, -0.0060)], [0.0007, 0.0004], H, _wood(k, horn), false, 2, 6)


## A duckling that was turned from two kinds of wood. It looks up at whoever stands before it.
static func _duck(k: Kit) -> void:
	var breast := Kit.put(0, 0.0275, 0.0040, 0, 16)
	k.sphere(Vector3(0.0185, 0.0180, 0.0260), breast, _wood(k, Color(0.86, 0.68, 0.46)), 22)
	k.tube([Vector3(0, 0.0320, 0.0230), Vector3(0, 0.0395, 0.0360)], [0.0080, 0.0014], H, _wood(k, Color(0.86, 0.68, 0.46)), false, 2, 14)
	k.lathe([[0.0048, 0.033], [0.0074, 0.0347], [0.0092, 0.0366], [0.0099, 0.039],
		[0.00972, 0.041], [0.009, 0.044], [0.0077, 0.047], [0.0077, 0.052], [0.0081, 0.061]],
		Vector3(0, 0, -0.0134), _wood(k, NUT), 0, 20)
	k.sphere(Vector3(0.0118, 0.0114, 0.0124), Vector3(0, 0.0640, -0.0165), _wood(k, NUT), 22)
	k.lathe([[0.0085, 0.043], [0.00982, 0.0441], [0.00932, 0.0464], [0.0078, 0.0472]],
		Vector3(0, 0, -0.0134), _wood(k), 0, 18)
	var beak := Color(0.95, 0.56, 0.16)
	k.sphere(Vector3(0.0062, 0.0021, 0.0086), Kit.put(0, 0.0632, -0.0305, 0, 10), _wood(k, beak), 14)
	k.sphere(Vector3(0.0054, 0.0016, 0.0070), Kit.put(0, 0.0610, -0.0290, 0, 4), _wood(k, beak), 14)
	for s in BOTH:
		var wing := Kit.put(s * 0.0172, 0.0300, 0.0070, s * -6, 18)
		var span := Vector3(0.0034, 0.0098, 0.0165)
		k.sphere(span, wing, _wood(k, Color("65432b")), 16)
		_wing(k, wing, span, s, [Color("f3c28a"), Color("397370"), Color("457e75"), PALE], _wood(k), 0.020952)
		k.sphere(Vector3(0.00064, 0.00044, 0.00103),
			Kit.put(s * 0.00255, 0.0651, -0.0320, 0, 8), _wood(k, SOOT), 8)
		_stroke(k, [Vector3(s * 0.0041, 0.0618, -0.0260), Vector3(s * 0.00475, 0.06175, -0.0290),
			Vector3(s * 0.0046, 0.0625, -0.0327), Vector3(s * 0.0027, 0.0633, -0.0363)],
			0.00033, _wood(k, Color("7c4021")))
		_stroke(k, [Vector3(s * 0.0041, 0.0673, -0.0273), Vector3(s * 0.0068, 0.0699, -0.0245),
			Vector3(s * 0.0092, 0.0706, -0.0201), Vector3(s * 0.0103, 0.0692, -0.0165)],
			0.00088, _wood(k, Color("f5d493")))
		k.rod(Vector3(s * 0.0082, 0.0020, -0.0010), Vector3(s * 0.0075, 0.0150, 0.0010), 0.0017, _wood(k, beak))
		for a: float in [-26.0, 0.0, 26.0]: k.tube([Vector3(0, 0, 0.002), Vector3(0, 0, -0.0125)], [0.0016, 0.0021], Kit.put(s * 0.0082, 0.0021, -0.0010, a - s * 6), _wood(k, beak), false, 2, 8)
		k.sphere(Vector3(0.0075, 0.0011, 0.0065), Vector3(s * 0.0084, 0.0011, -0.0082), _wood(k, beak), 12)
		for i in 3:
			var tick := []
			for j: float in [-1.0, 0.0, 1.0]:
				var x: float = s * (0.0047 + i * 0.001 + 0.00255 * j)
				var y := -0.0112 + i * 0.00365 + 0.0015 * absf(j)
				var z := -0.026 * sqrt(1.0 - pow(x / 0.0185, 2) - pow(y / 0.018, 2))
				tick.append(breast * Vector3(x, y, z + 0.00027 * absf(j)))
			_stroke(k, tick, 0.00055, _wood(k, Color("975332")))
		k.sphere(0.0019, Vector3(s * 0.0098, 0.0668, -0.0222), _wood(k, SOOT), 10)
		k.sphere(0.0006, Vector3(s * 0.0110, 0.0676, -0.0234), _wood(k), 6)


## Blocks on pegs, painted. Its arms are in the air because somebody has turned them up.
static func _robot(k: Kit) -> void:
	var teal := Color(0.22, 0.52, 0.56)
	var steel := Color(0.62, 0.66, 0.70)
	k.box(Vector3(0.030, 0.028, 0.01994), Vector3(0, 0.0340, -0.00053), _wood(k, teal), 0.0022)
	k.box(Vector3(0.022, 0.012, 0.0014), Vector3(0, 0.0390, -0.0108), _wood(k), 0.0005)
	for i in 3:
		k.lathe([[0.0019, 0], [0.0019, 0.0011], [0.0015, 0.0014], [0, 0.0014]],
			Kit.put(-0.0065 + i * 0.0065, 0.0390, -0.0114, 0, -90),
			_wood(k, [Color("d92618"), Color("faba18"), Color("419432")][i]), 0, 10)
	for i in 4: k.box(Vector3(0.0170, 0.0009, 0.0008), Vector3(0, 0.0245 + i * 0.0021, -0.0107), _wood(k, SOOT), 0.0)
	var trim := Color("e1a04c")
	var deep := Color("1c4141")
	# Stepped spindle, collar and a cream inset speaker with a painted border.
	k.lathe([[0.006, 0.0478], [0.006, 0.0488], [0.0046, 0.0492], [0.0046, 0.0515],
		[0.0059, 0.0519], [0.0059, 0.053]], H, _wood(k, steel), 0, 12)
	k.lathe([[0.0047, 0.0496], [0.0049, 0.0503], [0.0047, 0.051]], H, _wood(k, deep), 0, 12)
	for edge in BOTH:
		k.box(Vector3(0.00068, 0.0094, 0.00043), Vector3(edge * 0.0095, 0.0274, -0.0106), _wood(k, trim), 0)
		for y: float in [0.0242, 0.0306, 0.0439]:
			k.sphere(Vector3(0.00082, 0.00082, 0.00042), Vector3(edge * 0.0122, y, -0.0105), _wood(k, steel), 6)
	k.box(Vector3(0.0236, 0.0136, 0.0006), Vector3(0, 0.0390, -0.01064), _wood(k, deep), 0)
	k.box(Vector3(0.0226, 0.0048, 0.0184), Vector3(0, 0.0198, 0), _wood(k, deep), 0.0008)
	k.box(Vector3(0.026, 0.019, 0.019), Vector3(0, 0.0620, 0), _wood(k, teal), 0.0024)
	k.rod(Vector3(0, 0.0710, 0), Vector3(0, 0.0800, 0), 0.0008, _wood(k, steel))
	k.sphere(0.0026, Vector3(0, 0.0815, 0), _wood(k, Color(0.85, 0.12, 0.08)), 12)
	k.lathe([[0.003, 0.0712], [0.003, 0.0727], [0.0015, 0.0735],
		[0.0011, 0.074], [0.00055, 0.074]], H, _wood(k, trim), 0, 12)
	k.box(Vector3(0.021, 0.0098, 0.001), Vector3(0, 0.065, -0.0093), _wood(k, deep), 0.0004)
	# The removable battery door is visible after a tumble.
	k.box(Vector3(0.019, 0.0188, 0.00058), Vector3(0, 0.034, 0.00964), _wood(k, deep), 0)
	k.box(Vector3(0.0178, 0.0175, 0.00042), Vector3(0, 0.034, 0.01008), _wood(k, teal), 0)
	for i in 3:
		k.box(Vector3(0.0105 - 0.0015 * i, 0.00077, 0.00023), Vector3(0, 0.038 - 0.0021 * i, 0.010375), _wood(k, deep), 0)
	k.box(Vector3(0.0047, 0.0015, 0.00042), Vector3(0, 0.0288, 0.01029), _wood(k, trim), 0)
	k.box(Vector3(0.0130, 0.0030, 0.0012), Vector3(0, 0.0560, -0.0098), _wood(k, SOOT), 0.0003)
	for i in 4: k.box(Vector3(0.0006, 0.0030, 0.0014), Vector3(-0.0042 + i * 0.0028, 0.0560, -0.0099), _wood(k), 0.0)
	for s in BOTH:
		var socket := Kit.put(s * 0.006, 0.065, -0.0093, 0, -90)
		k.lathe([[0.0044, 0], [0.0044, 0.00136], [0.0041, 0.0017],
			[0.0035, 0.0017], [0.00325, 0.0014], [0.00325, 0.0008], [0, 0.0008]],
			socket, _wood(k, steel), 0, 16)
		k.sphere(Vector3(0.0032, 0.0032, 0.0012), Vector3(s * 0.0060, 0.0650, -0.0101), _wood(k, Color(1.0, 0.84, 0.30)), 12)
		k.sphere(Vector3(0.0013, 0.0013, 0.0008), Vector3(s * 0.0055, 0.0645, -0.0111), _wood(k, SOOT), 8)
		k.sphere(0.00049, Vector3(s * 0.00555, 0.06494, -0.01169), _wood(k), 6)
		var ear := Kit.put(s * 0.0130, 0.0630, 0, 0, 0, -s * 90)
		k.lathe([[0.0038, -0.0003], [0.0038, 0.0026], [0.0034, 0.003],
			[0.0024, 0.003], [0.0024, 0.0026], [0, 0.0026]], ear, _wood(k, steel), 0, 12)
		k.lathe([[0.00165, 0.00256], [0.00165, 0.0032], [0, 0.00348]], ear, _wood(k, trim), 0, 10)
		k.box(Vector3(0.0004, 0.00049, 0.0024), Kit.put(s * 0.0164, 0.063, 0, 0, 29 * s), _wood(k, deep), 0)
		k.lathe([[0.004, -0.0002], [0.0042, 0.0004], [0.0042, 0.0035], [0.00355, 0.0044], [0, 0.0044]],
			Kit.put(s * 0.0150, 0.0430, 0, 0, 0, -s * 90), _wood(k, steel), 0, 10)
		var up := 38.0 if s > 0.0 else -24.0
		var joint := Kit.put(s * 0.0212, 0.0430, 0, 0, up)
		k.box(Vector3(0.0058, 0.0059, 0.0171), joint * Kit.put(0, 0, -0.00755), _wood(k, teal), 0.0012)
		k.sphere(0.0040, joint * Vector3(0, 0, -0.0195), _wood(k, steel), 12)
		k.lathe([[0.0026, 0], [0.004, 0], [0.004, 0.00142], [0.0038, 0.00235], [0.002, 0.00235]],
			joint * Kit.put(0, 0, -0.0146, 0, -90), _wood(k, trim), 0, 10)
		k.lathe([[0.002, 0], [0.002, 0.0007], [0.0017, 0.0010], [0, 0.001]],
			Kit.put(s * 0.024, 0.043, 0, 0, 0, -s * 90), _wood(k, trim), 0, 10)
		k.lathe([[0.0042, 0.011], [0.0042, 0.021]], Vector3(s * 0.008, 0, 0), _wood(k, steel), 0, 12)
		k.box(Vector3(0.0125, 0.0120, 0.0190), Vector3(s * 0.0080, 0.0060, -0.0020), _wood(k, teal), 0.0018)
		k.box(Vector3(0.01235, 0.00187, 0.0188), Vector3(s * 0.008, 0.00104, -0.002), _wood(k, deep), 0.00052)
		k.box(Vector3(0.0096, 0.00135, 0.00039), Vector3(s * 0.008, 0.0068, -0.01145), _wood(k, trim), 0)


# =====================================================================  china and glass

## Speckled, on a green mound, with eggs that nobody may touch.
static func _hen(k: Kit) -> void:
	var foot := Transform3D(Basis.from_scale(Vector3(1, 1, 1.25)), Vector3.ZERO)
	k.lathe([[0, 0], [0.0247, 0], [0.0254, 0.00056], [0.0268, 0.0040],
		[0.0258, 0.0061], [0.0215, 0.0105], [0.0174, 0.0118], [0, 0.013]],
		foot, _china(k, GREEN), 0, 34)
	k.lathe([[0.0259, 0.0027], [0.0274, 0.0037], [0.0270, 0.0051], [0.0253, 0.006]], foot, _china(k, GILT), 0, 34)
	k.sphere(Vector3(0.0235, 0.0215, 0.0310), Kit.put(0, 0.0320, 0.0030, 0, 10), _china(k), 24)
	k.tube([Vector3(0, 0.0400, -0.0170), Vector3(0, 0.0560, -0.0265), Vector3(0, 0.0690, -0.0270)], [0.0165, 0.0105, 0.0080], H, _china(k), true, 2, 18)
	k.sphere(Vector3(0.0088, 0.0088, 0.0098), Vector3(0, 0.0705, -0.0280), _china(k), 18)
	for i in 5:
		var a := -0.62 + i * 0.31
		_flat(k, Vector3(a * 0.012, 0.0380, 0.0220), Vector3(a * 0.030, 0.0700 - absf(a) * 0.012, 0.0405), 0.0075, 0.0036, 0.75, _china(k, Color.WHITE if i % 2 == 0 else BLUE))
	for i in 4: k.sphere(Vector3(0.0018, 0.0040 - absf(i - 1.3) * 0.0006, 0.0030), Vector3(0, 0.0800 - absf(i - 1.2) * 0.0012, -0.0345 + i * 0.0042), _china(k, RED), 10)
	k.tube([Vector3(0, 0.0695, -0.0365), Vector3(0, 0.0675, -0.0435)], [0.0026, 0.0004], H, _china(k, GILT), false, 2, 10)
	for s in BOTH:
		k.sphere(Vector3(0.0018, 0.0042, 0.0020), Vector3(s * 0.0022, 0.0620, -0.0370), _china(k, RED), 10)
		k.sphere(Vector3(0.0010, 0.0020, 0.0024), Vector3(s * 0.0080, 0.0705, -0.0315), _china(k, RED), 8)
		k.sphere(0.0011, Vector3(s * 0.0073, 0.0728, -0.0332), _china(k, INK), 8)
		var wing := Kit.put(s * 0.0212, 0.0345, 0.0070, s * -5, 14)
		var span := Vector3(0.0044, 0.0125, 0.0190)
		k.sphere(span, wing, _china(k), 16)
		_wing(k, wing, span, s, [BLUE, Color("6785a9"), BLUE, GILT], _china(k))
		k.sphere(0.00033, Vector3(s * 0.0078, 0.07316, -0.03391), _china(k), 6)
		for i in 3:
			var x := s * (0.0028 + i * 0.0023)
			var y := 0.0496 + 0.0024 * i
			var z := -0.0369 + 0.00072 * i * i
			_stroke(k, [Vector3(x, y + 0.0038, z + 0.00043), Vector3(x, y + 0.0014, z),
				Vector3(x, y - 0.0013, z + 0.00096)], 0.00088, _china(k, BLUE))
	for i in 34:          # speckles: a golden spiral over the breast and the back
		var y := 1.0 - (i + 0.5) / 17.0
		var a := i * 2.39996
		var d := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
		if absf(d.x) > 0.80 or d.y < -0.55 or d.z < -0.86: continue
		var at := Kit.put(0, 0.0320, 0.0030, 0, 10) * (d * Vector3(0.0234, 0.0214, 0.0309))
		k.sphere(0.0011, at, _china(k, BLUE), 6)
	for q: Vector2 in [Vector2(-0.012, -0.020), Vector2(0.013, -0.019)]: k.sphere(Vector3(0.0042, 0.0050, 0.0042), Vector3(q.x, 0.0118, q.y), _china(k, Color(0.93, 0.80, 0.66)), 12)


## In a smock, with hat, beard and crook. A lamb leans on his boot.
static func _shepherd(k: Kit) -> void:
	k.lathe([[0, 0], [0.0205, 0], [0.0219, 0.0022], [0.022, 0.0035],
		[0.0213, 0.0054], [0.0185, 0.008], [0.013, 0.009], [0, 0.0095]],
		H, _china(k, GREEN), 0, 32)
	k.lathe([[0.0222, 0.0026], [0.0226, 0.0035], [0.0219, 0.0046]], H, _china(k, GILT), 0.0, 32)
	for s in BOTH:
		k.lathe([[0.0036, 0.008], [0.0036, 0.016]], Vector3(s * 0.0046, 0, 0.0005),
			_china(k, Color(0.24, 0.14, 0.08)), 0, 10)
		k.sphere(Vector3(0.0036, 0.0028, 0.0058), Vector3(s * 0.0048, 0.0104, -0.0032), _china(k, Color(0.24, 0.14, 0.08)), 12)
	# A pressed pleat fans out below the belt. The placket follows the chest.
	var cream := Color("ceb68f")
	var oval := Transform3D(Basis.from_scale(Vector3(1, 1, 0.82)), Vector3.ZERO)
	k.lathe([[0, 0.015], [0.0135, 0.0148], [0.0138, 0.0165]], oval, _china(k, cream), 0, 32)
	k.sheet(32, 4, func(u: float, v: float) -> Vector3:
		var a := TAU * u
		var r := lerpf(0.0138, 0.0102, v) + (0.00047 * sin(PI * v) * cos(a * 8.0 + 0.42 * v))
		return Vector3(r * cos(a), 0.0165 + 0.0275 * v, r * sin(a)),
		oval, _china(k, cream), Vector2(0.079, 0.028))
	k.lathe([[0.0102, 0.044], [0.010, 0.048], [0.0095, 0.056], [0.0088, 0.059],
		[0.0066, 0.063], [0.0042, 0.065], [0, 0.0655]], oval, _china(k, cream), 0, 20)
	_stroke(k, [Vector3(0, 0.0445, -0.0082), Vector3(0, 0.051, -0.0081),
		Vector3(0, 0.057, -0.00767), Vector3(0, 0.0615, -0.0064)], 0.00062, _china(k, BLUE))
	for i in 3:
		k.sphere(0.00075, Vector3(0, 0.048 + 0.0044 * i, -0.00827 + 0.00019 * i), _china(k, GILT), 6)
	for i in range(-4, 5):
		var a := 0.42 * i
		var p := Vector3(0.01335 * sin(a), 0.0207, -0.01098 * cos(a))
		k.sphere(Vector3(0.00071, 0.00137, 0.00077), p, _china(k, BLUE), 6)
	k.box(Vector3(0.0052, 0.0035, 0.0011), Vector3(0, 0.044, -0.00928), _china(k, GILT), 0)
	k.box(Vector3(0.0035, 0.00193, 0.00042), Vector3(0, 0.044, -0.00999), _china(k, SOOT), 0)
	k.lathe([[0.0132, 0.0152], [0.0143, 0.0157], [0.0143, 0.0178], [0.0132, 0.0183]], Transform3D(Basis.from_scale(Vector3(1, 1, 0.82)), Vector3.ZERO), _china(k, BLUE), 0.0, 28)
	k.lathe([[0.0101, 0.0422], [0.0111, 0.0426], [0.0112, 0.0453], [0.0098, 0.0457]], Transform3D(Basis.from_scale(Vector3(1, 1, 0.84)), Vector3.ZERO), _china(k, Color(0.42, 0.24, 0.12)), 0.0, 28)
	k.lathe([[0.0062, 0.0610], [0.0084, 0.0632], [0.0066, 0.0660]], H, _china(k, RED), 0.0006, 20)
	k.sphere(Vector3(0.0068, 0.0076, 0.0070), Vector3(0, 0.0725, -0.0004), _china(k, Color(0.84, 0.58, 0.43)), 18)
	k.sphere(Vector3(0.0062, 0.0062, 0.0050), Vector3(0, 0.0685, -0.0036), _china(k, Color(0.88, 0.87, 0.85)), 14)
	k.sphere(Vector3(0.0070, 0.0050, 0.0066), Vector3(0, 0.0735, 0.0016), _china(k, Color(0.88, 0.87, 0.85)), 14)
	k.sphere(0.0013, Vector3(0, 0.0722, -0.0074), _china(k, Color(0.92, 0.58, 0.48)), 8)
	k.lathe([[0, 0.0772], [0.0132, 0.0766], [0.0136, 0.0776], [0.0070, 0.0790], [0.0062, 0.0850], [0.0040, 0.0868], [0, 0.0870]], H, _china(k, Color(0.34, 0.22, 0.13)), 0.0004, 20)
	k.lathe([[0.0071, 0.0790], [0.0073, 0.0802], [0.0069, 0.0814]], H, _china(k, RED), 0.0, 26)
	k.sphere(Vector3(0.0011, 0.00127, 0.00074), Vector3(-0.0025, 0.080, -0.00665), _china(k, GILT), 8)
	for s in BOTH:
		k.sphere(0.00083, Vector3(s * 0.0026, 0.0742, -0.0068), _china(k, INK), 8)
		k.sphere(0.00025, Vector3(s * 0.00284, 0.0746, -0.00732), _china(k), 6)
		_stroke(k, [Vector3(s * 0.001, 0.0752, -0.00648),
			Vector3(s * 0.0025, 0.07595, -0.0063), Vector3(s * 0.00458, 0.07555, -0.00452)],
			0.0005, _china(k, NUT))
		k.sphere(Vector3(0.00122, 0.00095, 0.00075),
			Vector3(s * 0.0046, 0.0724, -0.00526), _china(k, Color("ed9b7c")), 8)
		_stroke(k, [Vector3(0, 0.0715, -0.0076), Vector3(s * 0.0017, 0.0716, -0.00823),
			Vector3(s * 0.00335, 0.0705, -0.0078), Vector3(s * 0.00463, 0.0699, -0.0066)],
			0.00095, _china(k))
		_stroke(k, [Vector3(0, 0.0696, -0.00845), Vector3(s * 0.00064, 0.06963, -0.00850),
			Vector3(s * 0.0013, 0.070, -0.0082)], 0.00028, _china(k, NUT))
		k.tube([Vector3(s * 0.0078, 0.0590, 0.0005), Vector3(s * 0.0142, 0.0490, -0.0010), Vector3(s * 0.0128, 0.0430, -0.0095)], [0.0042, 0.0040, 0.0034], H, _china(k, cream), true, 1, 9)
		k.tube([Vector3(s * 0.013, 0.04386, -0.00815), Vector3(s * 0.01291, 0.0437, -0.00843),
			Vector3(s * 0.01266, 0.04258, -0.01038), Vector3(s * 0.01255, 0.04228, -0.01088)],
			[0.0029, 0.0037, 0.0036, 0.0015], H, _china(k, BLUE), false, 0, 12)
		k.sphere(0.0027, Vector3(s * 0.0125, 0.0428, -0.0125), _china(k, Color(0.84, 0.58, 0.43)), 10)
	var crook := Color(0.45, 0.28, 0.14)
	k.tube([Vector3(0.0126, 0.0060, -0.0135), Vector3(0.0126, 0.0480, -0.0130), Vector3(0.0126, 0.0800, -0.0125), Vector3(0.0118, 0.0880, -0.0125), Vector3(0.0070, 0.0905, -0.0125), Vector3(0.0046, 0.0862, -0.0125), Vector3(0.0064, 0.0835, -0.0125)], 0.0010, H, _china(k, crook), true, 2, 8)
	k.frame = Transform3D(Basis(Vector3.UP, deg_to_rad(-58.0)).scaled(Vector3.ONE * 0.36), Vector3(-0.0105, 0.00765, -0.0100))
	_sheep(k, 6)


## Wool of little china balls. round: sides of each ball.
static func _sheep(k: Kit, round := 9) -> void:
	k.sphere(Vector3(0.0165, 0.0145, 0.0225), Vector3(0, 0.0300, 0.0030), _china(k, Color("cdc0aa")), 16)
	for i in 46:
		var y := 1.0 - (i + 0.5) / 23.0
		var a := i * 2.39996
		var d := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
		k.sphere(0.0056 + 0.0008 * sin(i * 1.7), Vector3(0, 0.0300, 0.0030) + d * Vector3(0.0160, 0.0140, 0.0220), _china(k, Color("deceb5").lerp(Color("f4e9d5"), 0.5 + 0.5 * sin(a))), round)
	for s in BOTH:
		for z: float in [0.0170, -0.0115]:
			var foot := Vector3(s * 0.0088, 0, z - 0.0004)
			k.lathe([[0, 0], [0.003, 0], [0.0033, 0.00045], [0.0033, 0.0026],
				[0.00281, 0.0032], [0.00288, 0.011], [0.0036, 0.022]], foot, _china(k, INK), 0, 8)
		_flat(k, Vector3(s * 0.0058, 0.0440, -0.0262), Vector3(s * 0.0148, 0.0412, -0.0250), 0.0032, 0.0010, 0.6, _china(k, INK))
		k.sphere(0.0013, Vector3(s * 0.0056, 0.0425, -0.0325), _china(k), 8)
		k.sphere(0.0008, Vector3(s * 0.0062, 0.0425, -0.0336), _china(k, INK), 6)
		if round > 6:
			_stroke(k, [Vector3(s * 0.006, 0.0437, -0.027),
				Vector3(s * 0.0102, 0.0425, -0.02695), Vector3(s * 0.0143, 0.0414, -0.0252)],
				0.00104, _china(k, Color("bb7965")))
			k.sphere(Vector3(0.00079, 0.00117, 0.00057),
				Kit.put(s * 0.00177, 0.037, -0.04329, -s * 20, 0, s * 24), _china(k, Color("ac867e")), 8)
	k.tube([Vector3(0, 0.0430, -0.0230), Vector3(0, 0.0405, -0.0320), Vector3(0, 0.0368, -0.0395)], [0.0074, 0.0066, 0.0045], H, _china(k, Color(0.10, 0.10, 0.11)), true, 2, 16)
	for i in 6: k.sphere(0.0046, Vector3(cos(TAU * i / 6.0) * 0.0042, 0.0490, -0.0250 + sin(TAU * i / 6.0) * 0.0040), _china(k), 9)
	k.sphere(0.0048, Vector3(0, 0.0520, -0.0250), _china(k), 9)
	k.sphere(Vector3(0.0036, 0.0060, 0.0040), Vector3(0, 0.0310, 0.0285), _china(k), 9)
	if round > 6:
		# A tiny red ribbon and the gilt bell under the chin.
		k.tube([Vector3(0, 0.043, -0.023), Vector3(0, 0.0417, -0.026)],
			[0.00794, 0.00746], H, _china(k, RED), false, 0, 16)
		k.lathe([[0, 0.027], [0.0023, 0.027], [0.0027, 0.0277], [0.0017, 0.029],
			[0.00142, 0.0316], [0.0007, 0.0322], [0.0007, 0.0355]],
			Vector3(0, 0, -0.0247), _china(k, GILT), 0, 12)


## Drawn from one drop: clear outside, blue inside.
static func _glass_bird(k: Kit) -> void:
	var line := [Vector3(0, 0.0445, -0.0430), Vector3(0, 0.0450, -0.0340), Vector3(0, 0.0435, -0.0250), Vector3(0, 0.0330, -0.0130), Vector3(0, 0.0235, 0.0060), Vector3(0, 0.0290, 0.0270), Vector3(0, 0.0440, 0.0480), Vector3(0, 0.0560, 0.0600)]
	k.tint = Color.WHITE
	k.tube(line, [0.0006, 0.0050, 0.0100, 0.0140, 0.0195, 0.0120, 0.0062, 0.0030], H, "glass", true, 2, 28)
	k.lathe([[0, 0], [0.0130, 0], [0.0136, 0.0014], [0.0095, 0.0050], [0, 0.0054]], Vector3(0, 0, 0.0060), "glass", 0.0008, 26)
	k.tint = Color(0.05, 0.25, 0.55)
	var gloss := Mats.of("gloss")
	k.tube(line.slice(2, 7), [0.0012, 0.0050, 0.0105, 0.0060, 0.0010], Vector3(0, 0.0012, 0), gloss, true, 2, 14)
	k.tint = Color(0.95, 0.60, 0.12)
	k.tube([Vector3(0, 0.0448, -0.0352), Vector3(0, 0.0443, -0.0465)], [0.0028, 0.0004], H, gloss, false, 2, 10)
	k.tint = Color(0.02, 0.02, 0.03)
	for s in BOTH:
		k.sphere(0.0013, Vector3(s * 0.0072, 0.0478, -0.0298), gloss, 8)
	# Two threads of colour drawn through the blue glass while hot.
	# The ends plunge back into the solid heart of the bird.
	for s in BOTH:
		k.tint = Color("5cb8be") if s > 0 else Color("4674a6")
		var thread := []
		var start := Vector3(s * 0.003, 0.036, -0.013)
		var belly := Vector3(s * 0.0095, 0.021, 0.014)
		for i in 6:
			thread.append(start.bezier_interpolate(Vector3(s * 0.011, 0.035, -0.002),
				Vector3(s * 0.011, 0.021, 0.004), belly, i / 6.0))
		for i in 7:
			thread.append(belly.bezier_interpolate(Vector3(s * 0.008, 0.021, 0.024),
				Vector3(s * 0.003, 0.035, 0.036), Vector3(0, 0.042, 0.046), i / 6.0))
		_stroke(k, thread, 0.0013, gloss)
		k.tint = Color("fff1ce")
		k.sphere(0.00034, Vector3(s * 0.00772, 0.04833, -0.03071), gloss, 6)
		for i in 4:
			k.sphere(0.00053 + 0.000075 * i,
				Vector3(s * (0.0123 - i * 0.00173), 0.029 + 0.0024 * i, 0.009 + 0.0069 * i), gloss, 6)


## Gray with darker stripes, a red collar and closed eyes. It looks like somebody who lives here.
static func _cat(k: Kit) -> void:
	var coat := Color(0.50, 0.52, 0.56)
	var dark := Color(0.24, 0.25, 0.28)
	k.tube([Vector3(0, 0.0015, 0.005), Vector3(0, 0.016, 0.005), Vector3(0, 0.032, 0.001), Vector3(0, 0.047, -0.003)], [0.0170, 0.0190, 0.0142, 0.0088], H, _china(k, coat), true, 1, 24)
	k.sphere(Vector3(0.0085, 0.0145, 0.0058), Kit.put(0, 0.0300, -0.0096, 0, -14), _china(k), 16)
	k.sphere(Vector3(0.0142, 0.0118, 0.0122), Vector3(0, 0.0595, -0.0050), _china(k, coat), 22)
	for s in BOTH:
		k.sphere(Vector3(0.0050, 0.0040, 0.0040), Vector3(s * 0.0036, 0.0560, -0.0148), _china(k), 12)
		_flat(k, Vector3(s * 0.0085, 0.0655, -0.0035), Vector3(s * 0.0118, 0.0790, -0.0030), 0.0056, 0.0008, 0.5, _china(k, coat))
		_flat(k, Vector3(s * 0.0087, 0.0665, -0.0056), Vector3(s * 0.0113, 0.0760, -0.0050), 0.0034, 0.0006, 0.5, _china(k, Color(0.92, 0.62, 0.60)))
		# Trace each eyelid along the outer surface of the glaze.
		var lid := []
		for i in 7:
			var x := 0.0027 + i * 0.00119
			var y := 0.0627 - 0.0014 * sin(PI * i / 6)
			var z := -0.005 - 0.0122 * sqrt(1 - pow(x / 0.0142, 2) - pow((y - 0.0595) / 0.0118, 2))
			lid.append(Vector3(s * x, y, z))
		_stroke(k, lid, 0.00059, _china(k, INK))
		for i in 3:
			var x := 0.0039 + 0.00115 * i
			var y := 0.0558 + 0.00132 * (i % 2)
			var z := -0.0148 - 0.004 * sqrt(1 - pow((x - 0.0036) / 0.005, 2) - pow((y - 0.056) / 0.004, 2))
			k.sphere(0.00037, Vector3(s * x, y, z + 0.00016), _china(k, dark), 6)
		_stroke(k, [Vector3(0, 0.0576, -0.0169), Vector3(s * 0.00045, 0.0551, -0.01782),
			Vector3(s * 0.0018, 0.0545, -0.0181), Vector3(s * 0.0029, 0.0550, -0.0183)],
			0.00031, _china(k, dark))
		for i in 2: k.rod(Vector3(s * 0.0072, 0.0560 - i * 0.0016, -0.0160), Vector3(s * 0.0172, 0.0572 - i * 0.0034, -0.0125), 0.00022, _china(k, INK))
		k.sphere(Vector3(0.0075, 0.0115, 0.0120), Vector3(s * 0.0122, 0.0115, 0.0030), _china(k, coat), 16)
		k.tube([Vector3(s * 0.0062, 0.0290, -0.0100), Vector3(s * 0.0058, 0.0060, -0.0150)], [0.0044, 0.0036], H, _china(k, coat), false, 2, 12)
		k.sphere(Vector3(0.0043, 0.0030, 0.0058), Vector3(s * 0.0058, 0.0030, -0.0170), _china(k), 12)
		for i in 3:
			var y := 0.0235 + i * 0.0085
			var r: float = [0.01703, 0.0142, 0.01095][i]
			var stripe := []
			for j in 8:
				var a := -0.86 + j * 0.264
				var h := 0.0034 * a * a
				var rr := r - h * 0.33
				stripe.append(Vector3(s * rr * cos(a), y + h, 0.0035 - 0.00235 * i + rr * sin(a)))
			_stroke(k, stripe, 0.00108, _china(k, dark))
	k.sphere(Vector3(0.0017, 0.0012, 0.0010), Vector3(0, 0.0582, -0.0178), _china(k, Color(0.90, 0.45, 0.45)), 8)
	for x: float in [-0.0038, 0.0, 0.0038]:
		var stripe := []
		for j in 7:
			var z := -0.0144 + j * 0.00252
			var y := 0.0595 + 0.0118 * sqrt(1 - pow(x / 0.0142, 2) - pow((z + 0.005) / 0.0122, 2))
			stripe.append(Vector3(x, y - 0.00018, z))
		_stroke(k, stripe, 0.00097, _china(k, dark))
	k.lathe([[0.0088, 0.0466], [0.0103, 0.047], [0.0106, 0.0496],
		[0.0101, 0.0504], [0.0072, 0.0513]], Vector3(0, 0, -0.0032), _china(k, RED), 0, 22)
	k.lathe([[0.01038, 0.0476], [0.01066, 0.0479], [0.0104, 0.0483]],
		Vector3(0, 0, -0.0032), _china(k, GILT), 0, 22)
	k.sphere(0.0023, Vector3(0, 0.0470, -0.0138), _china(k, GILT), 12)
	k.sphere(0.00055, Vector3(0, 0.0463, -0.01588), _china(k, dark), 6)
	k.tube([Vector3(0.0040, 0.0052, 0.0215), Vector3(0.0170, 0.0050, 0.0165), Vector3(0.0215, 0.0046, 0.0030), Vector3(0.0165, 0.0044, -0.0110)], [0.0040, 0.0044, 0.0044, 0.0040], H, _china(k, coat), true, 2, 12)
	k.sphere(Vector3(0.0043, 0.0043, 0.0048), Vector3(0.0160, 0.0044, -0.0122), _china(k), 10)
