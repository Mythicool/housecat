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


## A cone that is thin from front to back: ears, tail feathers.
static func _flat(k: Kit, a: Vector3, b: Vector3, ra: float, rb: float, thin: float, m: Material) -> void:
	var d := b - a
	k.tube([Vector3.ZERO, Vector3(d.x, d.y, d.z / thin)], [ra, rb], Transform3D(Basis.from_scale(Vector3(1, 1, thin)), a), m, false, 2, 12)


# =====================================================================  carved from wood

## Sits with its tail around its feet. The cub is the same animal with a small body and a big head.
static func _fox(k: Kit, body: float, head: float) -> void:
	k.frame = Transform3D(Basis.from_scale(Vector3.ONE * body), Vector3.ZERO)
	k.tube([Vector3(0, 0.0015, 0.006), Vector3(0, 0.017, 0.006), Vector3(0, 0.033, 0.003), Vector3(0, 0.050, -0.004)], [0.0150, 0.0185, 0.0150, 0.0085], H, _wood(k, FOX), true, 1, 22)
	k.sphere(Vector3(0.0092, 0.0150, 0.0070), Kit.put(0, 0.0335, -0.0082, 0, -12), _wood(k), 16)
	for s in BOTH:
		k.sphere(Vector3(0.0082, 0.0120, 0.0125), Vector3(s * 0.0122, 0.0120, 0.0045), _wood(k, FOX), 16)
		k.tube([Vector3(s * 0.0072, 0.030, -0.0085), Vector3(s * 0.0070, 0.0105, -0.0135)], [0.0050, 0.0037], H, _wood(k, FOX), false, 2, 10)
		k.tube([Vector3(s * 0.0070, 0.0125, -0.0131), Vector3(s * 0.0070, 0.0034, -0.0146)], [0.0039, 0.0034], H, _wood(k, SOOT), false, 2, 10)
		k.sphere(Vector3(0.0041, 0.0027, 0.0058), Vector3(s * 0.0070, 0.0027, -0.0170), _wood(k, SOOT), 10)
		k.sphere(Vector3(0.0041, 0.0027, 0.0060), Vector3(s * 0.0150, 0.0027, -0.0070), _wood(k, SOOT), 10)
	k.tube([Vector3(0.002, 0.0060, 0.0190), Vector3(0.0130, 0.0065, 0.0185), Vector3(0.0185, 0.0068, 0.0080), Vector3(0.0180, 0.0062, -0.0040)], [0.0040, 0.0062, 0.0068, 0.0052], H, _wood(k, FOX), true, 2, 12)
	k.tube([Vector3(0.0181, 0.0062, -0.0030), Vector3(0.0168, 0.0053, -0.0120), Vector3(0.0136, 0.0048, -0.0178)], [0.0055, 0.0040, 0.0008], H, _wood(k), true, 2, 12)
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


## Upright, the ears laid back a little.
static func _hare(k: Kit) -> void:
	var fur := Color(0.74, 0.60, 0.46)
	k.tube([Vector3(0, 0.0015, 0.006), Vector3(0, 0.015, 0.006), Vector3(0, 0.031, 0.002), Vector3(0, 0.046, -0.003)], [0.0130, 0.0165, 0.0128, 0.0082], H, _wood(k, fur), true, 1, 22)
	k.sphere(Vector3(0.0082, 0.0145, 0.0060), Kit.put(0, 0.028, -0.0080, 0, -10), _wood(k), 16)
	k.sphere(Vector3(0.0092, 0.0098, 0.0118), Kit.put(0, 0.0535, -0.0060, 0, -8), _wood(k, fur), 18)
	k.sphere(Vector3(0.0060, 0.0050, 0.0055), Vector3(0, 0.0505, -0.0150), _wood(k), 14)
	k.sphere(Vector3(0.0016, 0.0011, 0.0010), Vector3(0, 0.0528, -0.0200), _wood(k, SOOT), 8)
	k.sphere(0.0058, Vector3(0, 0.0095, 0.0205), _wood(k), 12)
	for s in BOTH:
		k.sphere(Vector3(0.0072, 0.0130, 0.0138), Vector3(s * 0.0132, 0.0132, 0.0042), _wood(k, fur), 16)
		k.sphere(Vector3(0.0046, 0.0030, 0.0112), Vector3(s * 0.0142, 0.0030, -0.0080), _wood(k, fur), 12)
		k.tube([Vector3(s * 0.0062, 0.0310, -0.0070), Vector3(s * 0.0060, 0.0190, -0.0125), Vector3(s * 0.0056, 0.0062, -0.0140)], [0.0042, 0.0034, 0.0030], H, _wood(k, fur), true, 2, 10)
		k.sphere(Vector3(0.0034, 0.0024, 0.0050), Vector3(s * 0.0056, 0.0024, -0.0158), _wood(k, fur), 10)
		k.tube([Vector3(s * 0.0040, 0.0600, -0.0030), Vector3(s * 0.0062, 0.0740, 0.0010), Vector3(s * 0.0074, 0.0890, 0.0065)], [0.0032, 0.0048, 0.0012], H, _wood(k, fur), true, 2, 12)
		k.tube([Vector3(s * 0.0044, 0.0625, -0.0046), Vector3(s * 0.0063, 0.0740, -0.0018), Vector3(s * 0.0073, 0.0855, 0.0032)], [0.0018, 0.0030, 0.0008], H, _wood(k, Color(0.72, 0.44, 0.34)), true, 2, 10)
		k.sphere(0.0015, Vector3(s * 0.0078, 0.0560, -0.0112), _wood(k, SOOT), 8)


## A robin on two wires, turned and carved, on a dark foot.
static func _bird(k: Kit) -> void:
	k.lathe([[0, 0], [0.0165, 0], [0.0165, 0.0035], [0.0140, 0.0060], [0, 0.0066]], H, _wood(k, NUT), 0.0008, 26)
	for s in BOTH: k.rod(Vector3(s * 0.0032, 0.0055, 0.0010), Vector3(s * 0.0042, 0.0260, 0.0005), 0.0008, _wood(k, SOOT))
	var back := Color(0.50, 0.38, 0.27)
	k.sphere(Vector3(0.0122, 0.0125, 0.0165), Kit.put(0, 0.0370, 0.0010, 0, 24), _wood(k, back), 20)
	k.sphere(Vector3(0.0104, 0.0115, 0.0110), Vector3(0, 0.0345, -0.0040), _wood(k), 18)
	k.sphere(Vector3(0.0096, 0.0098, 0.0080), Vector3(0, 0.0440, -0.0082), _wood(k, Color(0.88, 0.32, 0.10)), 18)
	k.sphere(Vector3(0.0092, 0.0088, 0.0092), Vector3(0, 0.0560, -0.0052), _wood(k, back), 18)
	k.sphere(Vector3(0.0074, 0.0066, 0.0060), Vector3(0, 0.0545, -0.0096), _wood(k, Color(0.88, 0.32, 0.10)), 14)
	k.tube([Vector3(0, 0.0555, -0.0140), Vector3(0, 0.0545, -0.0196)], [0.0018, 0.0003], H, _wood(k, SOOT), false, 2, 8)
	_flat(k, Vector3(0, 0.0330, 0.0125), Vector3(0, 0.0265, 0.0290), 0.0056, 0.0034, 0.9, _wood(k, SOOT))
	for s in BOTH:
		k.sphere(Vector3(0.0030, 0.0075, 0.0138), Kit.put(s * 0.0112, 0.0375, 0.0040, s * -7, 26), _wood(k, Color(0.34, 0.25, 0.18)), 14)
		k.sphere(0.0013, Vector3(s * 0.0066, 0.0575, -0.0112), _wood(k, SOOT), 8)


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
			k.box(Vector3(0.0012, 0.0092, 0.0078), Vector3(s * 0.0172, 0.0205, z), _wood(k), 0.0003)
			k.box(Vector3(0.0010, 0.0070, 0.0056), Vector3(s * 0.0177, 0.0205, z), _wood(k, SOOT), 0.0)
	k.box(Vector3(0.0080, 0.0170, 0.0014), Vector3(-0.0055, 0.0115, -0.0158), _wood(k), 0.0004)
	k.box(Vector3(0.0062, 0.0154, 0.0014), Vector3(-0.0055, 0.0108, -0.0163), _wood(k, Color(0.20, 0.34, 0.30)), 0.0004)
	k.sphere(0.0006, Vector3(-0.0032, 0.0110, -0.0173), _wood(k, Color(0.95, 0.70, 0.25)), 6)
	k.box(Vector3(0.0100, 0.0100, 0.0014), Vector3(0.0070, 0.0205, -0.0158), _wood(k), 0.0004)
	k.box(Vector3(0.0082, 0.0082, 0.0012), Vector3(0.0070, 0.0205, -0.0163), _wood(k, Color(1.0, 0.82, 0.36)), 0.0)
	k.box(Vector3(0.0008, 0.0084, 0.0014), Vector3(0.0070, 0.0205, -0.0165), _wood(k), 0.0)
	k.box(Vector3(0.0084, 0.0008, 0.0014), Vector3(0.0070, 0.0205, -0.0165), _wood(k), 0.0)
	k.cylinder(0.0030, 0.0012, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0.0410, -0.0152)), _wood(k, SOOT), 0.0002)
	k.box(Vector3(0.0072, 0.0200, 0.0072), Vector3(0.0088, 0.0560, 0.0060), _wood(k, Color(0.55, 0.30, 0.22)), 0.0005)
	k.box(Vector3(0.0088, 0.0022, 0.0088), Vector3(0.0088, 0.0668, 0.0060), _wood(k, slate), 0.0005)


## Legs like matches, twigs for antlers.
static func _deer(k: Kit) -> void:
	var coat := Color(0.70, 0.46, 0.28)
	k.tube([Vector3(0, 0.0370, 0.0150), Vector3(0, 0.0372, 0.0050), Vector3(0, 0.0385, -0.0085)], [0.0072, 0.0080, 0.0088], H, _wood(k, coat), true, 2, 18)
	k.sphere(Vector3(0.0066, 0.0060, 0.0128), Vector3(0, 0.0340, 0.0025), _wood(k), 14)
	k.tube([Vector3(0, 0.0400, -0.0085), Vector3(0, 0.0500, -0.0135), Vector3(0, 0.0592, -0.0140)], [0.0076, 0.0052, 0.0044], H, _wood(k, coat), true, 2, 14)
	k.tube([Vector3(0, 0.0600, -0.0125), Vector3(0, 0.0586, -0.0190), Vector3(0, 0.0566, -0.0250)], [0.0052, 0.0044, 0.0026], H, _wood(k, coat), true, 2, 14)
	k.sphere(0.0017, Vector3(0, 0.0572, -0.0276), _wood(k, SOOT), 8)
	k.sphere(Vector3(0.0032, 0.0046, 0.0032), Vector3(0, 0.0395, 0.0222), _wood(k), 10)
	var horn := Color(0.40, 0.28, 0.19)
	for s in BOTH:
		k.tube([Vector3(s * 0.0044, 0.0345, 0.0125), Vector3(s * 0.0062, 0.0180, 0.0150), Vector3(s * 0.0066, 0.0010, 0.0145)], [0.0034, 0.0019, 0.0016], H, _wood(k, coat), true, 1, 10)
		k.tube([Vector3(s * 0.0048, 0.0350, -0.0100), Vector3(s * 0.0062, 0.0180, -0.0108), Vector3(s * 0.0066, 0.0010, -0.0118)], [0.0034, 0.0018, 0.0015], H, _wood(k, coat), true, 1, 10)
		for z: float in [0.0145, -0.0117]: k.cylinder(0.0021, 0.0040, Vector3(s * 0.0066, 0, z), _wood(k, SOOT), 0.0003)
		_flat(k, Vector3(s * 0.0036, 0.0620, -0.0105), Vector3(s * 0.0128, 0.0640, -0.0085), 0.0026, 0.0006, 0.6, _wood(k, coat))
		k.sphere(0.0011, Vector3(s * 0.0043, 0.0605, -0.0178), _wood(k, SOOT), 8)
		k.tube([Vector3(s * 0.0020, 0.0625, -0.0125), Vector3(s * 0.0085, 0.0695, -0.0095), Vector3(s * 0.0100, 0.0795, -0.0125)], [0.0011, 0.0009, 0.0005], H, _wood(k, horn), true, 2, 7)
		k.tube([Vector3(s * 0.0058, 0.0668, -0.0108), Vector3(s * 0.0060, 0.0735, -0.0155)], [0.0008, 0.0004], H, _wood(k, horn), false, 2, 6)
		k.tube([Vector3(s * 0.0092, 0.0715, -0.0098), Vector3(s * 0.0160, 0.0765, -0.0085)], [0.0008, 0.0004], H, _wood(k, horn), false, 2, 6)
		k.tube([Vector3(s * 0.0098, 0.0755, -0.0110), Vector3(s * 0.0070, 0.0800, -0.0060)], [0.0007, 0.0004], H, _wood(k, horn), false, 2, 6)


## A duckling that was turned from two kinds of wood. It looks up at whoever stands before it.
static func _duck(k: Kit) -> void:
	k.sphere(Vector3(0.0185, 0.0180, 0.0260), Kit.put(0, 0.0275, 0.0040, 0, 16), _wood(k, Color(0.86, 0.68, 0.46)), 26)
	k.tube([Vector3(0, 0.0320, 0.0230), Vector3(0, 0.0395, 0.0360)], [0.0080, 0.0014], H, _wood(k, Color(0.86, 0.68, 0.46)), false, 2, 14)
	k.tube([Vector3(0, 0.0360, -0.0100), Vector3(0, 0.0480, -0.0145), Vector3(0, 0.0580, -0.0150)], [0.0118, 0.0074, 0.0082], H, _wood(k, NUT), true, 2, 18)
	k.sphere(Vector3(0.0118, 0.0114, 0.0124), Vector3(0, 0.0640, -0.0165), _wood(k, NUT), 22)
	k.tube([Vector3(0, 0.0445, -0.0132), Vector3(0, 0.0462, -0.0138)], [0.0083, 0.0081], H, _wood(k), false, 1, 18)
	var beak := Color(0.95, 0.56, 0.16)
	k.sphere(Vector3(0.0062, 0.0021, 0.0086), Kit.put(0, 0.0632, -0.0305, 0, 10), _wood(k, beak), 14)
	k.sphere(Vector3(0.0054, 0.0016, 0.0070), Kit.put(0, 0.0610, -0.0290, 0, 4), _wood(k, beak), 14)
	for s in BOTH:
		k.sphere(Vector3(0.0034, 0.0098, 0.0165), Kit.put(s * 0.0172, 0.0300, 0.0070, s * -6, 18), _wood(k, NUT), 16)
		k.rod(Vector3(s * 0.0082, 0.0020, -0.0010), Vector3(s * 0.0075, 0.0150, 0.0010), 0.0017, _wood(k, beak))
		for a: float in [-26.0, 0.0, 26.0]: k.tube([Vector3(0, 0, 0.002), Vector3(0, 0, -0.0125)], [0.0016, 0.0021], Kit.put(s * 0.0082, 0.0021, -0.0010, a - s * 6), _wood(k, beak), false, 2, 8)
		k.sphere(Vector3(0.0075, 0.0011, 0.0065), Vector3(s * 0.0084, 0.0011, -0.0082), _wood(k, beak), 12)
		k.sphere(0.0019, Vector3(s * 0.0098, 0.0668, -0.0222), _wood(k, SOOT), 10)
		k.sphere(0.0006, Vector3(s * 0.0110, 0.0676, -0.0234), _wood(k), 6)


## Blocks on pegs, painted. Its arms are in the air because somebody has turned them up.
static func _robot(k: Kit) -> void:
	var teal := Color(0.22, 0.52, 0.56)
	var steel := Color(0.62, 0.66, 0.70)
	k.box(Vector3(0.030, 0.028, 0.021), Vector3(0, 0.0340, 0), _wood(k, teal), 0.0022)
	k.box(Vector3(0.022, 0.012, 0.0014), Vector3(0, 0.0390, -0.0108), _wood(k), 0.0005)
	for i in 3: k.cylinder(0.0019, 0.0014, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(-0.0065 + i * 0.0065, 0.0390, -0.0114)), _wood(k, [Color(0.85, 0.12, 0.08), Color(0.98, 0.72, 0.12), Color(0.24, 0.58, 0.20)][i]), 0.0003)
	for i in 4: k.box(Vector3(0.0170, 0.0009, 0.0008), Vector3(0, 0.0245 + i * 0.0021, -0.0107), _wood(k, SOOT), 0.0)
	k.cylinder(0.0050, 0.0060, Vector3(0, 0.0475, 0), _wood(k, steel), 0.0004)
	k.box(Vector3(0.026, 0.019, 0.019), Vector3(0, 0.0620, 0), _wood(k, teal), 0.0024)
	k.rod(Vector3(0, 0.0710, 0), Vector3(0, 0.0800, 0), 0.0008, _wood(k, steel))
	k.sphere(0.0026, Vector3(0, 0.0815, 0), _wood(k, Color(0.85, 0.12, 0.08)), 12)
	k.box(Vector3(0.0130, 0.0030, 0.0012), Vector3(0, 0.0560, -0.0098), _wood(k, SOOT), 0.0003)
	for i in 4: k.box(Vector3(0.0006, 0.0030, 0.0014), Vector3(-0.0042 + i * 0.0028, 0.0560, -0.0099), _wood(k), 0.0)
	for s in BOTH:
		k.lathe([[0, 0], [0.0044, 0], [0.0044, 0.0016], [0.0034, 0.0016], [0.0034, 0.0008], [0, 0.0008]], Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(s * 0.0060, 0.0650, -0.0093)), _wood(k, steel), 0.0002, 16)
		k.sphere(Vector3(0.0032, 0.0032, 0.0012), Vector3(s * 0.0060, 0.0650, -0.0101), _wood(k, Color(1.0, 0.84, 0.30)), 12)
		k.sphere(Vector3(0.0013, 0.0013, 0.0008), Vector3(s * 0.0055, 0.0645, -0.0111), _wood(k, SOOT), 8)
		k.cylinder(0.0038, 0.0030, Kit.put(s * 0.0130, 0.0630, 0, 0, 0, -s * 90), _wood(k, steel), 0.0005)
		k.cylinder(0.0042, 0.0034, Kit.put(s * 0.0150, 0.0430, 0, 0, 0, -s * 90), _wood(k, steel), 0.0005)
		var up := 38.0 if s > 0.0 else -24.0
		k.box(Vector3(0.0060, 0.0062, 0.0190), Kit.put(s * 0.0212, 0.0430 + sin(deg_to_rad(up)) * 0.0085, -cos(deg_to_rad(up)) * 0.0085, 0, up), _wood(k, teal), 0.0012)
		k.sphere(0.0040, Vector3(s * 0.0212, 0.0430 + sin(deg_to_rad(up)) * 0.0195, -cos(deg_to_rad(up)) * 0.0195), _wood(k, steel), 12)
		k.cylinder(0.0042, 0.0100, Vector3(s * 0.0080, 0.0110, 0), _wood(k, steel), 0.0004)
		k.box(Vector3(0.0125, 0.0120, 0.0190), Vector3(s * 0.0080, 0.0060, -0.0020), _wood(k, teal), 0.0018)


# =====================================================================  china and glass

## Speckled, on a green mound, with eggs that nobody may touch.
static func _hen(k: Kit) -> void:
	k.lathe([[0, 0], [0.0250, 0], [0.0268, 0.0040], [0.0215, 0.0105], [0, 0.0130]], Transform3D(Basis.from_scale(Vector3(1, 1, 1.25)), Vector3.ZERO), _china(k, GREEN), 0.0014, 34)
	k.lathe([[0.0270, 0.0030], [0.0274, 0.0040], [0.0268, 0.0052]], Transform3D(Basis.from_scale(Vector3(1, 1, 1.25)), Vector3.ZERO), _china(k, GILT), 0.0, 34)
	k.sphere(Vector3(0.0235, 0.0215, 0.0310), Kit.put(0, 0.0320, 0.0030, 0, 10), _china(k), 30)
	k.tube([Vector3(0, 0.0400, -0.0170), Vector3(0, 0.0560, -0.0265), Vector3(0, 0.0690, -0.0270)], [0.0165, 0.0105, 0.0080], H, _china(k), true, 2, 22)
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
		k.sphere(Vector3(0.0044, 0.0125, 0.0190), Kit.put(s * 0.0212, 0.0345, 0.0070, s * -5, 14), _china(k), 20)
		for i in 3: k.sphere(Vector3(0.0012, 0.0030, 0.0072), Kit.put(s * (0.0250 - i * 0.0008), 0.0400 - i * 0.0062, 0.0125 - i * 0.0010, s * -8, 14), _china(k, BLUE), 10)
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
	k.lathe([[0, 0], [0.0205, 0], [0.0220, 0.0035], [0.0185, 0.0080], [0, 0.0095]], H, _china(k, GREEN), 0.0012, 32)
	k.lathe([[0.0222, 0.0026], [0.0226, 0.0035], [0.0219, 0.0046]], H, _china(k, GILT), 0.0, 32)
	for s in BOTH:
		k.cylinder(0.0036, 0.0090, Vector3(s * 0.0046, 0.0075, 0.0005), _china(k, Color(0.24, 0.14, 0.08)), 0.0004)
		k.sphere(Vector3(0.0036, 0.0028, 0.0058), Vector3(s * 0.0048, 0.0104, -0.0032), _china(k, Color(0.24, 0.14, 0.08)), 12)
	k.lathe([[0, 0.0150], [0.0135, 0.0148], [0.0138, 0.0165], [0.0112, 0.0360], [0.0100, 0.0480], [0.0088, 0.0590], [0.0042, 0.0650], [0, 0.0655]], Transform3D(Basis.from_scale(Vector3(1, 1, 0.82)), Vector3.ZERO), _china(k, Color(0.97, 0.94, 0.84)), 0.0016, 28)
	k.lathe([[0.0141, 0.0155], [0.0143, 0.0168], [0.0139, 0.0180]], Transform3D(Basis.from_scale(Vector3(1, 1, 0.82)), Vector3.ZERO), _china(k, BLUE), 0.0, 28)
	k.lathe([[0.0106, 0.0425], [0.0112, 0.0440], [0.0104, 0.0455]], Transform3D(Basis.from_scale(Vector3(1, 1, 0.84)), Vector3.ZERO), _china(k, Color(0.42, 0.24, 0.12)), 0.0, 28)
	k.lathe([[0.0062, 0.0610], [0.0084, 0.0632], [0.0066, 0.0660]], H, _china(k, RED), 0.0006, 20)
	k.sphere(Vector3(0.0068, 0.0076, 0.0070), Vector3(0, 0.0725, -0.0004), _china(k, Color(0.96, 0.76, 0.64)), 18)
	k.sphere(Vector3(0.0062, 0.0062, 0.0050), Vector3(0, 0.0685, -0.0036), _china(k, Color(0.88, 0.87, 0.85)), 14)
	k.sphere(Vector3(0.0070, 0.0050, 0.0066), Vector3(0, 0.0735, 0.0016), _china(k, Color(0.88, 0.87, 0.85)), 14)
	k.sphere(0.0013, Vector3(0, 0.0722, -0.0074), _china(k, Color(0.92, 0.58, 0.48)), 8)
	k.lathe([[0, 0.0772], [0.0132, 0.0766], [0.0136, 0.0776], [0.0070, 0.0790], [0.0062, 0.0850], [0.0040, 0.0868], [0, 0.0870]], Kit.put(0, 0, 0, 0, 0, 0), _china(k, Color(0.34, 0.22, 0.13)), 0.0008, 26)
	k.lathe([[0.0071, 0.0790], [0.0073, 0.0802], [0.0069, 0.0814]], H, _china(k, RED), 0.0, 26)
	var cream := Color(0.97, 0.94, 0.84)
	for s in BOTH:
		k.sphere(0.0008, Vector3(s * 0.0026, 0.0742, -0.0068), _china(k, INK), 6)
		k.tube([Vector3(s * 0.0078, 0.0590, 0.0005), Vector3(s * 0.0142, 0.0490, -0.0010), Vector3(s * 0.0128, 0.0430, -0.0095)], [0.0042, 0.0040, 0.0034], H, _china(k, cream), true, 2, 12)
		k.sphere(0.0027, Vector3(s * 0.0125, 0.0428, -0.0125), _china(k, Color(0.96, 0.76, 0.64)), 10)
	var crook := Color(0.45, 0.28, 0.14)
	k.tube([Vector3(0.0126, 0.0060, -0.0135), Vector3(0.0126, 0.0480, -0.0130), Vector3(0.0126, 0.0800, -0.0125), Vector3(0.0118, 0.0880, -0.0125), Vector3(0.0070, 0.0905, -0.0125), Vector3(0.0046, 0.0862, -0.0125), Vector3(0.0064, 0.0835, -0.0125)], 0.0010, H, _china(k, crook), true, 2, 8)
	k.frame = Transform3D(Basis(Vector3.UP, deg_to_rad(-58.0)).scaled(Vector3.ONE * 0.36), Vector3(-0.0105, 0.0080, -0.0100))
	_sheep(k, 6)


## Wool of little china balls. round: sides of each ball.
static func _sheep(k: Kit, round := 9) -> void:
	k.sphere(Vector3(0.0165, 0.0145, 0.0225), Vector3(0, 0.0300, 0.0030), _china(k), 16)
	for i in 46:
		var y := 1.0 - (i + 0.5) / 23.0
		var a := i * 2.39996
		var d := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
		k.sphere(0.0056 + 0.0008 * sin(i * 1.7), Vector3(0, 0.0300, 0.0030) + d * Vector3(0.0160, 0.0140, 0.0220), _china(k), round)
	for s in BOTH:
		for z: float in [0.0170, -0.0115]:
			k.tube([Vector3(s * 0.0085, 0.0230, z), Vector3(s * 0.0088, 0.0020, z)], [0.0036, 0.0028], H, _china(k, INK), false, 1, 10)
			k.cylinder(0.0033, 0.0030, Vector3(s * 0.0088, 0, z - 0.0004), _china(k, INK), 0.0004)
		_flat(k, Vector3(s * 0.0058, 0.0440, -0.0262), Vector3(s * 0.0148, 0.0412, -0.0250), 0.0032, 0.0010, 0.6, _china(k, INK))
		k.sphere(0.0013, Vector3(s * 0.0056, 0.0425, -0.0325), _china(k), 8)
		k.sphere(0.0007, Vector3(s * 0.0062, 0.0425, -0.0336), _china(k, INK), 6)
	k.tube([Vector3(0, 0.0430, -0.0230), Vector3(0, 0.0405, -0.0320), Vector3(0, 0.0368, -0.0395)], [0.0074, 0.0066, 0.0045], H, _china(k, Color(0.10, 0.10, 0.11)), true, 2, 16)
	for i in 6: k.sphere(0.0046, Vector3(cos(TAU * i / 6.0) * 0.0042, 0.0490, -0.0250 + sin(TAU * i / 6.0) * 0.0040), _china(k), 9)
	k.sphere(0.0048, Vector3(0, 0.0520, -0.0250), _china(k), 9)
	k.sphere(Vector3(0.0036, 0.0060, 0.0040), Vector3(0, 0.0310, 0.0285), _china(k), 9)


## Drawn from one drop: clear outside, blue inside.
static func _glass_bird(k: Kit) -> void:
	var line := [Vector3(0, 0.0445, -0.0430), Vector3(0, 0.0450, -0.0340), Vector3(0, 0.0435, -0.0250), Vector3(0, 0.0330, -0.0130), Vector3(0, 0.0235, 0.0060), Vector3(0, 0.0290, 0.0270), Vector3(0, 0.0440, 0.0480), Vector3(0, 0.0560, 0.0600)]
	k.tint = Color.WHITE
	k.tube(line, [0.0006, 0.0050, 0.0100, 0.0140, 0.0195, 0.0120, 0.0062, 0.0030], H, "glass", true, 2, 28)
	k.lathe([[0, 0], [0.0130, 0], [0.0136, 0.0014], [0.0095, 0.0050], [0, 0.0054]], Vector3(0, 0, 0.0060), "glass", 0.0008, 26)
	k.tint = Color(0.05, 0.25, 0.55)
	var gloss := Mats.of("gloss")
	k.tube(line.slice(2, 7), [0.0012, 0.0050, 0.0105, 0.0060, 0.0010], Vector3(0, 0.0012, 0), gloss, true, 2, 18)
	k.tint = Color(0.95, 0.60, 0.12)
	k.tube([Vector3(0, 0.0448, -0.0352), Vector3(0, 0.0443, -0.0465)], [0.0028, 0.0004], H, gloss, false, 2, 10)
	k.tint = Color(0.02, 0.02, 0.03)
	for s in BOTH: k.sphere(0.0013, Vector3(s * 0.0072, 0.0478, -0.0298), gloss, 8)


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
		var lid := []
		for i in 5: lid.append(Vector3(s * (0.0036 + i * 0.0012), 0.0612 - 0.0011 * sin(PI * i / 4.0), -0.0160 + i * 0.00075))
		k.tube(lid, 0.00045, H, _china(k, INK), true, 2, 6)
		for i in 2: k.rod(Vector3(s * 0.0072, 0.0560 - i * 0.0016, -0.0160), Vector3(s * 0.0172, 0.0572 - i * 0.0034, -0.0125), 0.00022, _china(k, INK))
		k.sphere(Vector3(0.0075, 0.0115, 0.0120), Vector3(s * 0.0122, 0.0115, 0.0030), _china(k, coat), 16)
		k.tube([Vector3(s * 0.0062, 0.0290, -0.0100), Vector3(s * 0.0058, 0.0060, -0.0150)], [0.0044, 0.0036], H, _china(k, coat), false, 2, 12)
		k.sphere(Vector3(0.0043, 0.0030, 0.0058), Vector3(s * 0.0058, 0.0030, -0.0170), _china(k), 12)
		for i in 3:
			var y := 0.0235 + i * 0.0085
			var r := 0.0180 - i * 0.0028
			k.tube([Vector3(s * r * 0.70, y + 0.0020, 0.0040 - i * 0.0016 - r * 0.45), Vector3(s * r * 1.00, y, 0.0040 - i * 0.0016), Vector3(s * r * 0.62, y + 0.0030, 0.0040 - i * 0.0016 + r * 0.72)], [0.0004, 0.0013, 0.0005], H, _china(k, dark), true, 2, 7)
	k.sphere(Vector3(0.0017, 0.0012, 0.0010), Vector3(0, 0.0582, -0.0178), _china(k, Color(0.90, 0.45, 0.45)), 8)
	for x: float in [-0.0038, 0.0, 0.0038]: k.tube([Vector3(x, 0.0700, -0.0078), Vector3(x * 1.15, 0.0705, -0.0010)], [0.0009, 0.0005], H, _china(k, dark), false, 2, 7)
	k.lathe([[0.0092, 0.0478], [0.0106, 0.0490], [0.0092, 0.0504]], Vector3(0, 0, -0.0032), _china(k, RED), 0.0, 22)
	k.sphere(0.0023, Vector3(0, 0.0470, -0.0138), _china(k, GILT), 10)
	k.tube([Vector3(0.0040, 0.0052, 0.0215), Vector3(0.0170, 0.0050, 0.0165), Vector3(0.0215, 0.0046, 0.0030), Vector3(0.0165, 0.0044, -0.0110)], [0.0040, 0.0044, 0.0044, 0.0040], H, _china(k, coat), true, 2, 12)
	k.sphere(Vector3(0.0043, 0.0043, 0.0048), Vector3(0.0160, 0.0044, -0.0122), _china(k), 10)
