class_name OfficeTech
extends RefCounted
## Screens remain separate from their bezels so interaction can replace their material later.

const P := preload("res://src/house/furniture/office_parts.gd")


static func build(root: Node3D) -> void:
	var k := Kit.new()
	# The arm clamps behind the monitor, leaving usable desk space underneath.
	k.box(Vector3(0.060, 0.020, 0.068), Vector3(5.15, 0.770, -4.88), P.m(k, &"black_metal"))
	k.rod(Vector3(5.15, 0.78, -4.88), Vector3(5.15, 1.25, -4.88), 0.013, P.m(k, &"black_metal"))
	k.tube([Vector3(5.15, 1.19, -4.88), Vector3(5.27, 1.19, -4.82), Vector3(5.04, 1.17, -4.76)], 0.017, Kit.HERE, P.m(k, &"black_metal"), false, 2, 10)
	for q: Vector3 in [Vector3(5.15, 1.19, -4.88), Vector3(5.27, 1.19, -4.82)]:
		k.cylinder(0.023, 0.024, q - Vector3(0, 0.012, 0), P.m(k, &"brushed_metal"))
	P.block(root, k, Vector3(0.58, 0.35, 0.026), Kit.put(5.04, 1.175, -4.748), &"plastic", P.INK, 0.005)
	for i in 22:
		k.box(Vector3(0.002, 0.024, 0.001), Vector3(4.84 + i * 0.018, 1.317, -4.7615), P.m(k, &"rubber", Color("111315")), 0.0)
	k.sphere(0.0018, Vector3(5.28, 1.014, -4.7345), P.m(k, &"plastic", Color("8da58b")), 8)
	_dock(k)
	k.build(root, "MonitorArmAndBezel")
	var screen := Kit.new()
	screen.box(Vector3(0.551, 0.307, 0.001), Vector3(0, 0, 0), P.m(screen, &"plastic", Color("273d45")), 0.0)
	screen.box(Vector3(0.51, 0.263, 0.0003), Vector3(0, 0, 0.0007), P.m(screen, &"plastic", Color("b5beb4")), 0.0)
	screen.box(Vector3(0.115, 0.263, 0.0003), Vector3(-0.197, 0, 0.001), P.m(screen, &"plastic", Color("40535a")), 0.0)
	for i in 12:
		screen.box(Vector3(0.13 + 0.017 * (i % 6), 0.0022, 0.0003), Vector3(0.025, 0.099 - i * 0.016, 0.0014), P.m(screen, &"plastic", Color("637878")), 0.0)
	var face := screen.build(root, "DeskScreen", Kit.put(5.04, 1.175, -4.7342), false)
	face.add_to_group("desk_screen")
	_keyboard(root)
	_laptop(root)
	_mouse_camera(root)


## The monitor supply and the dock use the rear desk grommets. A device lead
## rests on top of the wood between its strain relief and the matching plug.
static func _dock(k: Kit) -> void:
	k.cylinder(0.020, 0.025, Vector3(5.15, 0.78, -4.88), P.m(k, &"brushed_metal"))
	k.cylinder(0.014, 0.008, Vector3(5.15, 1.248, -4.88), P.m(k, &"plastic", P.INK))
	k.box(Vector3(0.117, 0.117, 0.009), Vector3(5.04, 1.175, -4.765), P.m(k, &"black_metal"), 0.003)
	for x: float in [4.99, 5.09]:
		for y: float in [1.125, 1.225]:
			k.cylinder(0.004, 0.004, Kit.put(x, y, -4.773, 0, 90), P.m(k, &"brushed_metal"), 0.0005)
	var rim := [Vector3(4.760, 1.017, -4.735), Vector3(5.320, 1.017, -4.735), Vector3(5.320, 1.333, -4.735), Vector3(4.760, 1.333, -4.735)]
	k.trim([[0, -0.001], [0, 0.001], [-0.002, 0.002], [-0.003, 0.0]], rim, Vector3.BACK, P.m(k, &"brushed_metal", Color("727d7b")), true, 0.0004)
	for i in 4:
		k.box(Vector3(0.009, 0.003, 0.004), Vector3(5.20 + i * 0.016, 1.0, -4.742), P.m(k, &"rubber", P.INK), 0.0008)
	k.slab(Vector3(0.162, 0.022, 0.058), 0.008, Vector3(5.09, 0.771, -4.77), P.m(k, &"brushed_metal"), 0.002)
	k.box(Vector3(0.147, 0.015, 0.002), Vector3(5.09, 0.771, -4.741), P.m(k, &"plastic", P.INK), 0.0008)
	for x: float in [5.034, 5.059, 5.090, 5.145]:
		k.box(Vector3(0.015, 0.007, 0.001), Vector3(x, 0.771, -4.7398), P.m(k, &"rubber", Color("0a0c0f")), 0.0004)
		if x < 5.08:
			k.box(Vector3(0.011, 0.002, 0.001), Vector3(x, 0.772, -4.7393), P.m(k, &"plastic", Color("587690")), 0.0)
		else:
			k.box(Vector3(0.017, 0.010, 0.020), Vector3(x, 0.771, -4.730), P.m(k, &"rubber", P.INK), 0.0015)
			k.cylinder(0.0036, 0.008, Kit.put(x, 0.771, -4.721, 0, 90), P.m(k, &"rubber", P.INK), 0.0004)
	k.tube([Vector3(4.960, 0.760, -4.910), Vector3(4.965, 0.770, -4.899), Vector3(4.985, 0.765, -4.871),
		Vector3(5.018, 0.764, -4.851), Vector3(5.042, 0.769, -4.829), Vector3(5.042, 0.771, -4.797)], 0.003, Kit.HERE, P.m(k, &"rubber", P.INK), true, 0, 7)
	k.tube([Vector3(5.031, 0.760, -4.910), Vector3(5.039, 0.801, -4.897), Vector3(5.117, 0.86, -4.875),
		Vector3(5.132, 0.967, -4.867), Vector3(5.127, 1.064, -4.87), Vector3(5.01, 1.080, -4.758)], 0.0032, Kit.HERE, P.m(k, &"rubber", P.INK), true, 0, 7)
	k.box(Vector3(0.024, 0.013, 0.030), Vector3(5.012, 1.080, -4.774), P.m(k, &"plastic", P.INK), 0.002)


## Each hexadecimal digit describes a three-dot row of ink. Consecutive dots
## share a quad, and the ink uses the same surface as the moulded keycaps.
const STAMPS := {
	"A": 0x25755, "B": 0x65656, "C": 0x34443, "D": 0x65556, "E": 0x74647, "F": 0x74644, "G": 0x34553,
	"H": 0x55755, "I": 0x72227, "J": 0x11152, "K": 0x55655, "L": 0x44447, "M": 0x57755, "N": 0x57555,
	"O": 0x25552, "P": 0x65644, "Q": 0x25571, "R": 0x65655, "S": 0x34216, "T": 0x72222, "U": 0x55557,
	"V": 0x55552, "W": 0x55775, "X": 0x55255, "Y": 0x55222, "Z": 0x71247, "0": 0x75557, "1": 0x26227,
	"2": 0x71247, "3": 0x71317, "4": 0x55711, "5": 0x74617, "6": 0x34757, "7": 0x71122, "8": 0x75757,
	"9": 0x75716, "[": 0x64446, "]": 0x31113, "-": 0x00700, "=": 0x07070, "/": 0x11244, "~": 0x05200,
	":": 0x02020, ";": 0x02024, ".": 0x00002, ",": 0x00024, "^": 0x27222, "v": 0x22272, "<": 0x02420,
	">": 0x02120, "#": 0x01374, "!": 0x22202, "?": 0x71202
}


static func stamp(k: Kit, at: Vector3, label: String, ink: Color, pitch: float, surface := &"plastic") -> void:
	var mat := P.m(k, surface, ink)
	for i in label.length():
		var bits: int = STAMPS.get(label[i], 0)
		for row in 5:
			var dots := (bits >> (16 - 4 * row)) & 7
			if dots == 0: continue
			for side: int in (2 if dots == 5 else 1):
				var left: int = side * 2 if dots == 5 else (0 if dots >= 4 else (2 if dots == 1 else 1))
				var width := 3 if dots == 7 else (2 if dots == 3 or dots == 6 else 1)
				var x := 4.0 * (i - (label.length() - 1) * 0.5) + left - 1.5
				var a := at + Vector3(x * pitch, 0, (row - 2.5) * pitch)
				var across := Vector3.RIGHT * width * pitch
				var down := Vector3.BACK * pitch
				k.quad(a, a + across, a + across + down, a + down, mat)


static func _keyboard(root: Node3D) -> void:
	var n := P.node(root, "Keyboard", Kit.put(5.01, P.TOP, -4.325), &"keyboard")
	var k := Kit.new()
	P.board(n, k, Vector3(0.348, 0.014, 0.132), Kit.put(0, 0.007, 0), &"plastic", P.INK)
	for x: float in [-0.14, 0.14]:
		k.box(Vector3(0.023, 0.002, 0.008), Vector3(x, 0.001, 0.045), P.m(k, &"rubber", P.INK))
	k.build(n, "Case")
	k = Kit.new()
	# Six rows, with split function groups, staggered modifiers and a full space bar.
	var rows := ["EFFFFFFFFFFFFD", "~1234567890-=<H", ">QWERTYUIOP[]/P", "CASDFGHJKL:;#E", "^ZXCVBNM,./^^", "CWA AF<v>"]
	var widths := [{}, {13: 2.0}, {0: 1.5, 13: 1.5}, {0: 1.75, 12: 2.25}, {0: 2.25, 11: 2.75}, {0: 1.25, 1: 1.25, 2: 1.25, 3: 6.75, 4: 1.25, 5: 1.25}]
	var count := 0
	for row in rows.size():
		var keys: String = rows[row]
		var cursor := -8.0
		for col in keys.length():
			if row == 0 and col in [1, 5, 9, 13]: cursor += 0.5
			var units: float = widths[row].get(col, 1.0)
			var x := (cursor + 0.5 * units) * 0.0205
			var z := (row - 2.5) * 0.0185
			var legend: String = keys[col]
			var color := P.CREAM
			if units > 1.0 or row == 5: color = Color("a8b6ad")
			if row == 0:
				color = P.RUST if col == 0 else P.GREEN
				if col > 0 and col < 13: legend = "F" + str(col)
			if legend == "#": color = P.RUST
			if legend in ["A", "S", "D", "W"] and row in [2, 3]: color = color.darkened(0.085)
			var cap := Kit.round_rect(0.0205 * units - 0.0022, 0.0168, 0.002, 2)
			k.extrude(cap, 0.008, Kit.put(x, 0.018, z, 0, -90), P.m(k, &"plastic", color), 0.0016)
			stamp(k, Vector3(x, 0.02215, z), legend, P.CREAM if row == 0 or legend == "#" else P.INK, 0.0011)
			cursor += units
			count += 1
	k.build(n, "EightyKeys", Kit.HERE, false)
	n.set_meta("key_count", count)
	Kit.solid(n, Vector3(0.328, 0.008, 0.111), Kit.put(0, 0.018, 0), &"plastic", Mats.color(&"plastic", P.CREAM))
	k = Kit.new()
	k.box(Vector3(0.011, 0.008, 0.015), Vector3(0.12, 0.008, -0.070), P.m(k, &"rubber", P.INK), 0.001)
	k.tube([Vector3(0.12, 0.008, -0.074), Vector3(0.127, 0.004, -0.095), Vector3(0.130, 0.0025, -0.135),
		Vector3(0.108, 0.0025, -0.183), Vector3(0.067, 0.0025, -0.247), Vector3(0.058, 0.0025, -0.301),
		Vector3(0.076, 0.006, -0.352), Vector3(0.080, 0.011, -0.391)], 0.002, Kit.HERE, P.m(k, &"rubber", P.INK), true, 0, 7)
	k.build(n, "KeyboardCable", Kit.HERE, false)


static func _laptop(root: Node3D) -> void:
	var f := Kit.put(4.34, P.TOP, -4.555)
	var k := Kit.new()
	k.frame = f
	P.board(root, k, Vector3(0.310, 0.018, 0.220), Kit.put(0, 0.009, 0), &"brushed_metal")
	k.box(Vector3(0.086, 0.0005, 0.046), Vector3(0, 0.0184, 0.071), P.m(k, &"plastic", Color("92999b")), 0.002)
	var rows := ["1234567890-=<", "QWERTYUIOP[]/", "ASDFGHJKL:;#!", "^ZXCVBNM,./^?"]
	# The interactive screen comes down to 19.6 mm when the lid is closed.
	for row in 4:
		for col in 13:
			k.box(Vector3(0.018, 0.0013, 0.017), Vector3((col - 6) * 0.021, 0.0186, -0.065 + row * 0.021), P.m(k, &"plastic", P.INK), 0.0005)
			stamp(k, Vector3((col - 6) * 0.021, 0.0194, -0.065 + row * 0.021), rows[row][col], P.CREAM, 0.00085)
	for side: float in [-1.0, 1.0]:
		k.cylinder(0.006, 0.050, Kit.put(side * 0.106 - 0.025, 0.021, -0.105, 0, 0, -90), P.m(k, &"brushed_metal"), 0.0006)
		for i in 3:
			k.box(Vector3(0.0008, 0.003, 0.010), Vector3(side * 0.155, 0.010, -0.060 + i * 0.025), P.m(k, &"plastic", P.INK), 0.0002)
	k.build(root, "LaptopBase")
	var lid := Leaf.hinge(root, "LaptopLid", f * Kit.put(0, 0.021, -0.105), Vector3.RIGHT, -110.0, 0.65)
	k = Kit.new()
	k.slab(Vector3(0.31, 0.006, 0.212), 0.008, Vector3(0, 0.003, 0.106), P.m(k, &"brushed_metal"), 0.001)
	# The inside is the downward face while shut; it faces the sitter when opened.
	k.box(Vector3(0.286, 0.0007, 0.184), Vector3(0, -0.0004, 0.107), P.m(k, &"plastic", P.INK), 0.001)
	k.box(Vector3(0.273, 0.0003, 0.168), Vector3(0, -0.0009, 0.107), P.m(k, &"plastic", Color("7f9697")), 0.0)
	k.sphere(0.0015, Vector3(0, -0.001, 0.203), P.m(k, &"plastic", P.INK), 8)
	k.build(lid, "Lid")
	lid.solid(Vector3(0.31, 0.006, 0.212), Vector3(0, 0.003, 0.106), &"metal", Mats.color(&"brushed_metal"))
	lid.handle = Vector3(0, 0.003, 0.212)
	lid.add_to_group("laptop")
	lid.place(1.0)


## The palm bulges at the back, narrows behind the buttons and rolls into a thumb grip.
## s runs from left to right (-1 to 1), t from the cable to the heel (0 to 1).
static func _mouse_skin(s: float, t: float) -> Vector3:
	var edge := pow(absf(s), 3.0)
	var waist := exp(-pow((t - 0.33) / 0.18, 2.0))
	var x := s * (0.026 + 0.004 * smoothstep(0.33, 0.74, t) - waist * (0.003 if s < 0 else 0.001))
	var z := lerpf(-0.051 + edge * 0.014, 0.051 - edge * 0.024, t)
	var crown := 0.017 + 0.019 * exp(-pow((t - 0.61) / 0.34, 2.0)) - 0.006 * pow(t, 8)
	var y := lerpf(crown, 0.010 + 0.0035 * sin(t * PI), edge)
	return Vector3(x, y, z)


static func _mouse(k: Kit) -> void:
	var mouse := Kit.put(5.32, P.TOP, -4.33)
	var grip := P.m(k, &"rubber", Color("242a2b"))
	var body := func(u: float, v: float) -> Vector3: return _mouse_skin(2.0 * u - 1.0, v)
	k.sheet(24, 20, body, mouse, grip, Vector2(0.060, 0.102))
	var skirt := func(u: float, v: float) -> Vector3:
		var q := u * 4.0
		var p: Vector3
		if q < 1.0: p = _mouse_skin(2.0 * q - 1.0, 1.0)
		elif q < 2.0: p = _mouse_skin(1.0, 2.0 - q)
		elif q < 3.0: p = _mouse_skin(5.0 - 2.0 * q, 0.0)
		else: p = _mouse_skin(-1.0, q - 3.0)
		return Vector3(p.x * (1.0 - 0.10 * v * v), lerpf(p.y, 0.0015, v), p.z * (1.0 - 0.06 * v * v))
	k.sheet(64, 3, skirt, mouse, grip, Vector2(0.26, 0.013))
	# Three mouldings share the same underlying curve. The gaps show the black chassis.
	for side: float in [-1.0, 1.0]:
		var button := func(u: float, v: float) -> Vector3:
			var s := lerpf(0.052, 0.96, u if side > 0 else 1.0 - u) * side
			return _mouse_skin(s, lerpf(0.010, 0.450 + 0.055 * absf(s), v)) + Vector3.UP * 0.0014
		k.sheet(8, 8, button, mouse, P.m(k, &"plastic", Color("e8e6d9")), Vector2(0.026, 0.050), 0.0016)
	var palm := func(u: float, v: float) -> Vector3:
		var s := (2.0 * u - 1.0) * 0.956
		return _mouse_skin(s, lerpf(0.482 + 0.055 * absf(s), 0.990, v)) + Vector3.UP * 0.0014
	k.sheet(16, 10, palm, mouse, P.m(k, &"plastic", Color("c4cec2")), Vector2(0.058, 0.050), 0.0016)
	var wheel := mouse * Kit.put(-0.0035, 0.0235, -0.024, 0, 0, -90)
	k.cylinder(0.0085, 0.007, wheel, P.m(k, &"rubber", Color("171a1b")), 0.0007)
	for i in 9:
		var angle := 0.61 + 0.24 * i
		k.box(Vector3(0.001, 0.006, 0.0008), wheel * Transform3D(Basis(Vector3.UP, angle), Vector3.ZERO) * Kit.put(0, 0.0035, 0.0085),
			P.m(k, &"rubber", Color("54595a")), 0.0002)


static func _mouse_pad(k: Kit) -> void:
	var at := Vector3(5.329, P.TOP + 0.0008, -4.342)
	k.slab(Vector3(0.224, 0.0016, 0.222), 0.016, at, P.m(k, &"leather", Color("586f64")), 0.0006)
	# Recessed waxed thread around the perimeter, all in one surface with the hide.
	var material := P.m(k, &"leather", Color("b3b394"))
	var outline := Kit.round_rect(0.214, 0.212, 0.011, 4)
	for i in outline.size():
		var a: Vector2 = outline[i]
		var b: Vector2 = outline[(i + 1) % outline.size()]
		var stitches := maxi(1, roundi(a.distance_to(b) / 0.006))
		var step := (b - a) / stitches
		var across := Vector3(step.x, 0, step.y) * 0.62
		var down := across.cross(Vector3.UP).normalized() * 0.0007
		for j in stitches:
			var q := a + step * (j + 0.15)
			var p := at + Vector3(q.x, 0.00094, q.y)
			k.quad(p, p + across, p + across + down, p + down, material)


static func _mouse_camera(root: Node3D) -> void:
	var k := Kit.new()
	_mouse_pad(k)
	_mouse(k)
	k.tube([Vector3(5.32, 0.772, -4.377), Vector3(5.326, 0.766, -4.415), Vector3(5.306, 0.764, -4.490),
		Vector3(5.228, 0.7625, -4.550), Vector3(5.190, 0.7625, -4.607), Vector3(5.155, 0.764, -4.675),
		Vector3(5.145, 0.771, -4.717)], 0.002, Kit.HERE, P.m(k, &"rubber", P.INK), true, 0, 7)
	P.block(root, k, Vector3(0.060, 0.027, 0.025), Kit.put(5.04, 1.371, -4.739), &"plastic", P.INK)
	k.box(Vector3(0.020, 0.012, 0.040), Vector3(5.04, 1.352, -4.748), P.m(k, &"rubber", P.INK))
	k.cylinder(0.008, 0.004, Kit.put(5.04, 1.371, -4.724, 0, 90), P.m(k, &"glass"))
	k.cylinder(0.010, 0.003, Kit.put(5.04, 1.371, -4.727, 0, 90), P.m(k, &"plastic", Color("0b1014")), 0.0005)
	k.sphere(0.0017, Vector3(5.061, 1.371, -4.726), P.m(k, &"plastic", Color("78bca1")), 8)
	k.tube([Vector3(5.065, 1.371, -4.75), Vector3(5.09, 1.32, -4.78), Vector3(5.10, 1.17, -4.80),
		Vector3(5.134, 0.94, -4.848), Vector3(5.105, 0.785, -4.83), Vector3(5.090, 0.771, -4.797)], 0.0018, Kit.HERE, P.m(k, &"rubber", P.INK), true, 0, 6)
	k.build(root, "MouseAndWebcam")
	Kit.solid(root, Vector3(0.06, 0.038, 0.104), Kit.put(5.32, P.TOP + 0.019, -4.33), &"plastic", Mats.color(&"plastic", P.INK))
