class_name OfficeTech
extends RefCounted
## Screens remain separate from their bezels so interaction can replace their material later.

const P := preload("res://src/house/furniture/office_parts.gd")


## The shaft, the two links and the VESA plate share the monitor's shadow.
## The legend, glass and status LEDs do not need a second pass.
static func build(root: Node3D) -> void:
	var k := Kit.new()
	var shade := Kit.new()
	_arm(k, shade)
	P.block(root, k, Vector3(0.58, 0.35, 0.026), Kit.put(5.04, 1.175, -4.748), &"plastic", P.INK, 0.005)
	_case(k)
	_dock(k)
	var monitor := k.build(root, "MonitorArmAndBezel")
	if Kit.keep:
		shade.box(Vector3(0.58, 0.35, 0.026), Vector3(5.04, 1.175, -4.748), &"plastic", 0)
		shade.box(Vector3(0.117, 0.117, 0.015), Vector3(5.04, 1.175, -4.768), &"plastic", 0)
		shade.box(Vector3(0.162, 0.022, 0.058), Vector3(5.09, 0.771, -4.77), &"plastic", 0)
		monitor.set_meta(&"kit", shade)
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


## A padded clamp over the rear edge of the oak. The two cast links
## turn on separate levels of the elbow and meet a horizontal tilt pin.
static func _arm(k: Kit, shade: Kit) -> void:
	k.slab(Vector3(0.062, 0.003, 0.084), 0.008, Vector3(5.15, 0.7615, -4.892), P.m(k, &"rubber", P.INK), 0.0006)
	k.slab(Vector3(0.060, 0.012, 0.104), 0.008, Vector3(5.15, 0.769, -4.896), P.m(k, &"black_metal"), 0.002)
	k.box(Vector3(0.051, 0.103, 0.009), Vector3(5.15, 0.717, -4.945), P.m(k, &"black_metal"), 0.001)
	k.slab(Vector3(0.049, 0.009, 0.064), 0.006, Vector3(5.15, 0.669, -4.917), P.m(k, &"black_metal"), 0.001)
	var foot := Vector3(5.15, 0, -4.91)
	k.lathe([[0, 0.640], [0.005, 0.640], [0.005, 0.709], [0.008, 0.714],
		[0.014, 0.718], [0.014, 0.723], [0, 0.723]], foot, P.m(k, &"brushed_metal"), 0, 12)
	k.lathe([[0.014, 0.722], [0.015, 0.723], [0.015, 0.727]], foot, P.m(k, &"rubber", P.INK), 0, 12)
	k.tube([Vector3(5.11, 0.645, -4.91), Vector3(5.19, 0.645, -4.91)], 0.003, Kit.HERE, P.m(k, &"black_metal"), false, 1, 8)
	var mast := Vector3(5.15, 0, -4.88)
	k.lathe([[0.023, 0.774], [0.023, 0.778], [0.020, 0.780], [0.018, 0.787],
		[0.017, 0.792], [0.013, 0.792], [0.013, 1.248], [0, 1.248]], mast, P.m(k, &"black_metal"), 0, 18)
	k.lathe([[0.016, 0.786], [0.0185, 0.787], [0.0185, 0.790], [0.017, 0.791]], mast, P.m(k, &"brushed_metal"), 0, 18)
	k.lathe([[0.014, 1.244], [0.015, 1.245], [0.015, 1.250], [0.013, 1.252], [0, 1.252]], mast, P.m(k, &"plastic", P.INK), 0, 16)
	var elbow := Vector3(5.27, 0, -4.82)
	var tilt := Vector3(5.04, 0, -4.807)
	for i in 2:
		var a := mast if i == 0 else elbow
		var b := elbow if i == 0 else tilt
		var f := (b - a).normalized()
		var y := 1.196 if i == 0 else 1.162
		var xf := Transform3D(Basis(f, Vector3.UP, f.cross(Vector3.UP)), (a + b) * 0.5 + Vector3.UP * y)
		var span := a.distance_to(b)
		k.slab(Vector3(span, 0.026, 0.031), 0.009, xf, P.m(k, &"black_metal"), 0.004)
		k.slab(Vector3(span - 0.050, 0.003, 0.016), 0.006, xf * Kit.put(0, 0.013, 0), P.m(k, &"plastic", Color("51595a")), 0.001)
		if Kit.keep: shade.box(Vector3(span, 0.026, 0.031), xf, &"plastic", 0)
	for joint: Vector3 in [mast, elbow]:
		var low := 1.170 if joint == mast else 1.144
		k.lathe([[0, low], [0.021, low], [0.023, low + 0.003], [0.023, 1.176],
			[0.020, 1.178], [0.020, 1.181], [0.023, 1.183], [0.023, 1.208],
			[0.020, 1.212], [0, 1.212]], joint, P.m(k, &"black_metal"), 0, 16)
		k.lathe([[0.020, 1.177], [0.022, 1.178], [0.022, 1.181], [0.020, 1.182]], joint, P.m(k, &"brushed_metal"), 0, 16)
		if Kit.keep: shade.lathe([[0, low], [0.022, low], [0.022, 1.211], [0, 1.211]], joint, &"plastic", 0, 8)
	k.cylinder(0.010, 0.004, elbow + Vector3.UP * 1.211, P.m(k, &"brushed_metal"), 0.0008)
	k.box(Vector3(0.011, 0.001, 0.002), elbow + Vector3.UP * 1.215, P.m(k, &"rubber", P.INK), 0)
	k.cylinder(0.018, 0.056, Kit.put(5.012, 1.162, -4.807, 0, 0, -90), P.m(k, &"black_metal"), 0.001)
	for s: float in [-1.0, 1.0]:
		var x := 5.04 + s * 0.022
		k.box(Vector3(0.010, 0.033, 0.047), Vector3(x, 1.162, -4.79), P.m(k, &"black_metal"), 0.003)
		k.cylinder(0.009, 0.004, Kit.put(5.04, 1.162, -4.807, 0, 0, -s * 90) * Kit.put(0, 0.028, 0), P.m(k, &"brushed_metal"), 0.0006)
	if Kit.keep:
		shade.box(Vector3(0.06, 0.015, 0.104), Vector3(5.15, 0.7675, -4.896), &"plastic", 0)
		shade.box(Vector3(0.051, 0.103, 0.009), Vector3(5.15, 0.717, -4.945), &"plastic", 0)
		shade.box(Vector3(0.049, 0.009, 0.064), Vector3(5.15, 0.669, -4.917), &"plastic", 0)
		shade.box(Vector3(0.012, 0.083, 0.012), foot + Vector3.UP * 0.683, &"plastic", 0)
		shade.lathe([[0.017, 0.775], [0.013, 0.799], [0.013, 1.251], [0, 1.251]], mast, &"plastic", 0, 8)
		shade.box(Vector3(0.054, 0.034, 0.057), Vector3(5.04, 1.162, -4.795), &"plastic", 0)


## Rear ventilation, a thin gasket and four controls that line up with
## the front-panel legends. The typing surface keeps its own transform.
static func _case(k: Kit) -> void:
	var slots := P.m(k, &"rubber", Color("0a1013"))
	for i in 50:
		var x := 4.791 + 0.010 * i
		if i % 10 != 9:
			var a := Vector3(x, 1.327, -4.76128)
			k.quad(a, a + Vector3.LEFT * 0.004, a + Vector3(-0.004, -0.023, 0), a + Vector3.DOWN * 0.023, slots)
			var b := Vector3(x, 0.99974, -4.747)
			k.quad(b, b + Vector3.RIGHT * 0.004, b + Vector3(0.004, 0, -0.009), b + Vector3.FORWARD * 0.009, slots)
	var seam := []
	for p: Vector2 in Kit.round_rect(0.58, 0.35, 0.005, 3):
		seam.append(Vector3(5.04 + p.x, 1.175 + p.y, -4.746))
	k.trim([[-0.001, -0.001], [0.0004, -0.0008], [0.0004, 0.0008], [-0.001, 0.001]], seam, Vector3.BACK, slots, true, 0)
	k.frame = Kit.put(5.2, 1.009, -4.73483, 0, 90)
	for i in 4:
		stamp(k, Vector3(i * 0.016, 0, 0), ["<", ">", "-", "+"][i], Color("b5bbb4"), 0.00071)
	k.frame = Kit.HERE
	k.cylinder(0.003, 0.001, Kit.put(5.28, 1.014, -4.7352, 0, 90), P.m(k, &"rubber", P.INK), 0)
	k.sphere(0.0018, Vector3(5.28, 1.014, -4.7345), P.m(k, &"plastic", Color("8da58b")), 8)


## The monitor supply and the dock use the rear desk grommets. A device lead
## rests on top of the wood between its strain relief and the matching plug.
static func _dock(k: Kit) -> void:
	k.box(Vector3(0.117, 0.117, 0.009), Vector3(5.04, 1.175, -4.765), P.m(k, &"black_metal"), 0.003)
	for x: float in [4.99, 5.09]:
		for y: float in [1.125, 1.225]:
			k.cylinder(0.004, 0.004, Kit.put(x, y, -4.773, 0, 90), P.m(k, &"brushed_metal"), 0.0005)
	var rim := [Vector3(4.760, 1.017, -4.735), Vector3(5.320, 1.017, -4.735), Vector3(5.320, 1.333, -4.735), Vector3(4.760, 1.333, -4.735)]
	k.trim([[0, -0.001], [0, 0.001], [-0.002, 0.002], [-0.003, 0.0]], rim, Vector3.BACK, P.m(k, &"brushed_metal", Color("727d7b")), true, 0.0004)
	for i in 4:
		k.box(Vector3(0.009, 0.003, 0.004), Vector3(5.20 + i * 0.016, 1.0, -4.742), P.m(k, &"rubber", P.INK), 0.0008)
	k.slab(Vector3(0.162, 0.022, 0.058), 0.008, Vector3(5.09, 0.771, -4.77), P.m(k, &"brushed_metal"), 0.002)
	k.slab(Vector3(0.1624, 0.001, 0.0584), 0.008, Vector3(5.09, 0.765, -4.77), P.m(k, &"rubber", P.INK), 0.0004)
	for i in 4:
		var x: float = [5.034, 5.059, 5.090, 5.145][i]
		stamp(k, Vector3(x, 0.78220, -4.753), ["1", "2", "KEY", "MOUSE"][i], Color("162025"), 0.00095)
	k.sphere(0.0012, Vector3(5.119, 0.771, -4.7401), P.m(k, &"plastic", Color("98c1a4")), 8)
	k.box(Vector3(0.147, 0.015, 0.002), Vector3(5.09, 0.771, -4.741), P.m(k, &"plastic", P.INK), 0.0008)
	for x: float in [5.034, 5.059, 5.090, 5.145]:
		k.box(Vector3(0.015, 0.007, 0.001), Vector3(x, 0.771, -4.7398), P.m(k, &"rubber", Color("0a0c0f")), 0.0004)
		if x < 5.08:
			k.box(Vector3(0.014, 0.006, 0.0005), Vector3(x, 0.771, -4.7393), P.m(k, &"brushed_metal", Color("6c7475")), 0)
			k.box(Vector3(0.012, 0.0042, 0.0005), Vector3(x, 0.771, -4.7391), P.m(k, &"rubber", Color("0a0c0f")), 0)
			k.box(Vector3(0.011, 0.002, 0.001), Vector3(x, 0.772, -4.7391), P.m(k, &"plastic", Color("587690")), 0.0)
		else:
			k.box(Vector3(0.017, 0.010, 0.020), Vector3(x, 0.771, -4.730), P.m(k, &"rubber", P.INK), 0.0015)
			k.cylinder(0.0036, 0.008, Kit.put(x, 0.771, -4.721, 0, 90), P.m(k, &"rubber", P.INK), 0.0004)
	# Two rear plugs grip the supply and webcam leads clear of the clamp.
	for x: float in [5.042, 5.090]:
		k.box(Vector3(0.015, 0.010, 0.013), Vector3(x, 0.771, -4.804), P.m(k, &"rubber", P.INK), 0.001)
		k.cylinder(0.004, 0.006, Kit.put(x, 0.771, -4.809, 0, -90), P.m(k, &"rubber", P.INK), 0)
	k.tube([Vector3(4.960, 0.760, -4.910), Vector3(4.965, 0.770, -4.899), Vector3(4.985, 0.765, -4.871),
		Vector3(5.018, 0.764, -4.851), Vector3(5.042, 0.769, -4.829), Vector3(5.042, 0.771, -4.797)], 0.003, Kit.HERE, P.m(k, &"rubber", P.INK), true, 0, 7)
	k.tube([Vector3(5.031, 0.760, -4.910), Vector3(5.052, 0.804, -4.897), Vector3(5.119, 0.848, -4.875),
		Vector3(5.134, 0.93, -4.868), Vector3(5.134, 1.015, -4.868), Vector3(5.106, 1.04, -4.849),
		Vector3(5.030, 1.074, -4.811), Vector3(5.012, 1.080, -4.785)], 0.0032, Kit.HERE, P.m(k, &"rubber", P.INK), true, 0, 7)
	for y: float in [0.912, 1.006]:
		k.lathe([[0.013, -0.006], [0.014, -0.006], [0.015, -0.004], [0.015, 0.004], [0.014, 0.006], [0.013, 0.006]],
			Vector3(5.15, y, -4.88), P.m(k, &"rubber", P.INK), 0, 12)
		k.box(Vector3(0.013, 0.009, 0.012), Kit.put(5.136, y, -4.869, 36), P.m(k, &"rubber", P.INK), 0.0014)
	k.box(Vector3(0.024, 0.013, 0.030), Vector3(5.012, 1.080, -4.774), P.m(k, &"plastic", P.INK), 0.002)


## Each hexadecimal digit describes a three-dot row of ink. Consecutive dots
## share a quad, and the ink uses the same surface as the moulded keycaps.
const STAMPS := {
	"A": 0x25755, "B": 0x65656, "C": 0x34443, "D": 0x65556, "E": 0x74647, "F": 0x74644, "G": 0x34553,
	"H": 0x55755, "I": 0x72227, "J": 0x11152, "K": 0x55655, "L": 0x44447, "M": 0x57755, "N": 0x57555,
	"O": 0x25552, "P": 0x65644, "Q": 0x25571, "R": 0x65655, "S": 0x34216, "T": 0x72222, "U": 0x55557,
	"V": 0x55552, "W": 0x55775, "X": 0x55255, "Y": 0x55222, "Z": 0x71247, "0": 0x75557, "1": 0x26227,
	"2": 0x71247, "3": 0x71317, "4": 0x55711, "5": 0x74617, "6": 0x34757, "7": 0x71122, "8": 0x75757,
	"9": 0x75716, "[": 0x64446, "]": 0x31113, "-": 0x00700, "=": 0x07070, "+": 0x02720, "/": 0x11244, "~": 0x05200,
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
	k.slab(Vector3(0.335, 0.001, 0.116), 0.006, Vector3(0, 0.014, 0), P.m(k, &"plastic", Color("111718")), 0.0004)
	k.slab(Vector3(0.3488, 0.0014, 0.1328), 0.012, Vector3(0, 0.005, 0), P.m(k, &"plastic", Color("404d4c")), 0.0005)
	var tray := k.build(n, "Case")
	if Kit.keep:
		var shade := Kit.new()
		shade.box(Vector3(0.348, 0.014, 0.132), Vector3(0, 0.007, 0), &"plastic", 0)
		shade.box(Vector3(0.328, 0.008, 0.111), Vector3(0, 0.018, 0), &"plastic", 0)
		tray.set_meta(&"kit", shade)
	k = Kit.new()
	# Six rows, with split function groups, staggered modifiers and a full space bar.
	var rows := ["EFFFFFFFFFFFFD", "~1234567890-=<H", ">QWERTYUIOP[]/P", "CASDFGHJKL:;#E", "^ZXCVBNM,./^^", "CWA AF<v>"]
	var widths := [{}, {13: 2.0}, {0: 1.5, 13: 1.5}, {0: 1.75, 12: 2.25}, {0: 2.25, 11: 2.75}, {0: 1.25, 1: 1.25, 2: 1.25, 3: 6.75, 4: 1.25, 5: 1.25}]
	var modifiers := [{0: "ESC", 13: "DEL"}, {13: "BACK", 14: "HOME"}, {0: "TAB", 14: "PG"}, {0: "CAPS", 12: "ENTER", 13: "END"},
		{0: "SHIFT", 11: "SHIFT"}, {0: "CTRL", 1: "WIN", 2: "ALT", 4: "ALT", 5: "FN"}]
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
			var label: String = modifiers[row].get(col, legend)
			var pitch := 0.00078 if label.length() > 2 else 0.0011
			var center := Vector3(x, 0.02215, z)
			if row >= 4 and label in ["^", "<", "v", ">"]:
				var dir: Vector3 = {"^": Vector3.FORWARD, "<": Vector3.LEFT, "v": Vector3.BACK, ">": Vector3.RIGHT}[label]
				var up := dir * 0.00054
				var right := up.cross(Vector3.UP)
				var ink := P.m(k, &"plastic", P.INK)
				var tip := center + up * 5.5
				k.quad(tip - right * 0.25, tip + right * 0.25, center + right * 5, center - right * 5, ink)
				k.quad(center - right, center + right, center - up * 5.5 + right, center - up * 5.5 - right, ink)
			else:
				stamp(k, center, label, P.CREAM if row == 0 or legend == "#" else P.INK, pitch)
			if row == 3 and legend in ["F", "J"]:
				k.box(Vector3(0.005, 0.0006, 0.0011), Vector3(x, 0.0221, z + 0.005), P.m(k, &"plastic", color.darkened(0.25)), 0.0002)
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
	# The narrow relief line stays below the typing surface.
	k.slab(Vector3(0.277, 0.0004, 0.107), 0.004, Vector3(0, 0.018, -0.023), P.m(k, &"plastic", Color("485459")), 0.00015)
	for row in 4:
		for col in 13:
			var x := (col - 6) * 0.021
			var z := -0.065 + row * 0.021
			var profile := Kit.round_rect(0.018, 0.017, 0.0014, 1)
			k.extrude(profile, 0.0013, Kit.put(x, 0.0186, z, 0, -90), P.m(k, &"plastic", P.INK), 0.0004)
			stamp(k, Vector3(x, 0.0194, z), rows[row][col], P.CREAM, 0.00085)
	# The extra row occupies the strip between the key bed and touchpad.
	for i in 7:
		var x := signf(i - 3.0) * (0.066 + absf(i - 3.0) * 0.020)
		var w := 0.150 if i == 3 else 0.018
		k.extrude(Kit.round_rect(w, 0.017, 0.0014, 1), 0.0013, Kit.put(x, 0.0186, 0.019, 0, -90), P.m(k, &"plastic", P.INK), 0.0004)
		stamp(k, Vector3(x, 0.0194, 0.019), ["FN", "C", "A", "", "<", "v", ">"][i], P.CREAM, 0.00072)
	k.slab(Vector3(0.089, 0.0004, 0.049), 0.003, Vector3(0, 0.0181, 0.071), P.m(k, &"plastic", Color("465056")), 0.0001)
	var ink := P.m(k, &"plastic", Color("384246"))
	for side: float in [-1.0, 1.0]:
		for i in 19:
			var a := Vector3(side * 0.143 - 0.002, 0.01817, -0.069 + i * 0.005)
			k.quad(a, a + Vector3.RIGHT * 0.004, a + Vector3(0.004, 0, 0.0013), a + Vector3.BACK * 0.0013, ink)
		k.cylinder(0.006, 0.050, Kit.put(side * 0.106 - 0.025, 0.021, -0.105, 0, 0, -90), P.m(k, &"brushed_metal"), 0.0006)
		for i in 3:
			var port := Kit.put(side * 0.155, 0.010, -0.060 + i * 0.025, side * 90)
			k.box(Vector3(0.011, 0.004, 0.0008), port, P.m(k, &"plastic", P.INK), 0.0003)
			k.box(Vector3(0.008, 0.001, 0.0003), port * Kit.put(0, 0, 0.0004), P.m(k, &"brushed_metal", Color("85888c")), 0)
	var base := k.build(root, "LaptopBase")
	if Kit.keep:
		var shade := Kit.new()
		shade.box(Vector3(0.310, 0.019, 0.220), f * Kit.put(0, 0.0095, 0), &"plastic", 0)
		base.set_meta(&"kit", shade)
	var lid := Leaf.hinge(root, "LaptopLid", f * Kit.put(0, 0.021, -0.105), Vector3.RIGHT, -110.0, 0.65)
	k = Kit.new()
	k.slab(Vector3(0.31, 0.006, 0.212), 0.008, Vector3(0, 0.003, 0.106), P.m(k, &"brushed_metal"), 0.001)
	# The inside is the downward face while shut; it faces the sitter when opened.
	k.box(Vector3(0.286, 0.0007, 0.184), Vector3(0, -0.0004, 0.107), P.m(k, &"plastic", P.INK), 0.001)
	k.box(Vector3(0.273, 0.0003, 0.168), Vector3(0, -0.0009, 0.107), P.m(k, &"plastic", Color("7f9697")), 0.0)
	k.sphere(0.0015, Vector3(0, -0.001, 0.203), P.m(k, &"plastic", P.INK), 8)
	var shell := k.build(lid, "Lid")
	if Kit.keep:
		var lid_shade := Kit.new()
		lid_shade.box(Vector3(0.31, 0.006, 0.212), Vector3(0, 0.003, 0.106), &"plastic", 0)
		shell.set_meta(&"kit", lid_shade)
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
	k.lathe([[0, 0], [0.0075, 0], [0.0085, 0.0009], [0.0085, 0.0061], [0.0075, 0.007], [0, 0.007]],
		wheel, P.m(k, &"rubber", Color("171a1b")), 0, 18)
	for i in 9:
		var angle := -0.61 - 0.24 * i
		k.box(Vector3(0.001, 0.006, 0.001), wheel * Transform3D(Basis(Vector3.UP, angle), Vector3.ZERO) * Kit.put(0, 0.0035, 0.0085),
			P.m(k, &"rubber", Color("54595a")), 0)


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
	k.box(Vector3(0.020, 0.020, 0.006), Vector3(5.04, 1.343, -4.764), P.m(k, &"plastic", P.INK), 0.001)
	# The lens glass stays behind CallView.LENS. The clear part covers a
	# stepped barrel with a dark entrance pupil, a pale rim and two mics.
	var lens := Kit.put(5.04, 1.371, -4.727, 0, 90)
	k.lathe([[0.0095, 0], [0.0105, 0.001], [0.0105, 0.004], [0.010, 0.005],
		[0.008, 0.005], [0.007, 0.003], [0, 0.003]], lens, P.m(k, &"plastic", Color("0b1014")), 0, 20)
	k.lathe([[0.0098, 0.0048], [0.0098, 0.0052], [0.0091, 0.0052], [0.0091, 0.0048]],
		lens, P.m(k, &"rubber", Color("919890")), 0, 20)
	k.lathe([[0.0069, 0.0031], [0.005, 0.0035], [0.003, 0.0033]],
		lens, P.m(k, &"plastic", Color("38606c")), 0, 16)
	k.lathe([[0.0078, 0.004], [0.007, 0.005], [0.004, 0.0057], [0, 0.006]], lens, P.m(k, &"glass"), 0, 20)
	for side: float in [-1.0, 1.0]:
		for i in 4:
			k.cylinder(0.00074, 0.0005, Kit.put(5.04 + side * (0.014 + i * 0.0035), 1.366, -4.72665, 0, 90), P.m(k, &"rubber", Color("050708")), 0)
	k.sphere(0.0017, Vector3(5.061, 1.371, -4.726), P.m(k, &"plastic", Color("78bca1")), 8)
	k.tube([Vector3(5.065, 1.371, -4.75), Vector3(5.054, 1.352, -4.781), Vector3(4.97, 1.265, -4.789),
		Vector3(4.95, 1.151, -4.806), Vector3(4.966, 1.03, -4.823), Vector3(5.053, 0.88, -4.832),
		Vector3(5.09, 0.790, -4.831), Vector3(5.09, 0.771, -4.818), Vector3(5.09, 0.771, -4.806)],
		0.0018, Kit.HERE, P.m(k, &"rubber", P.INK), true, 0, 6)
	var devices := k.build(root, "MouseAndWebcam")
	if Kit.keep:
		var shade := Kit.new()
		shade.box(Vector3(0.060, 0.027, 0.025), Vector3(5.04, 1.371, -4.739), &"plastic", 0)
		shade.box(Vector3(0.020, 0.012, 0.040), Vector3(5.04, 1.352, -4.748), &"plastic", 0)
		shade.sphere(Vector3(0.029, 0.017, 0.050), Vector3(5.32, P.TOP + 0.018, -4.33), &"plastic", 10)
		devices.set_meta(&"kit", shade)
	Kit.solid(root, Vector3(0.06, 0.038, 0.104), Kit.put(5.32, P.TOP + 0.019, -4.33), &"plastic", Mats.color(&"plastic", P.INK))
