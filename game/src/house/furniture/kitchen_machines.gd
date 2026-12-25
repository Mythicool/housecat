class_name KitchenMachines
extends RefCounted
## Stove with oven, refrigerator with freezer, dishwasher. What is inside is only drawn while a door stands open.

const P := preload("res://src/house/furniture/kitchen_parts.gd")
const STOVE := Transform3D(Basis(Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0)), Vector3(-6.6, 0, -4.005))          ## middle of the stove at the west wall
const FRIDGE := Transform3D(Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0)), Vector3(-1.69, 0, -2.98))         ## middle of its back at the east wall
const GRATE := 0.957             ## height of the iron bars that carry the pots
const FW := 0.70                 ## refrigerator: width, height, depth without the door, wall, height of the shelf between its two parts
const FH := 1.80
const FD := 0.585
const WALL := 0.042
const SPLIT := 1.305
const SHELVES := [0.455, 0.715, 0.985]


## A node whose content is hidden while the door is shut.
static func _behind(root: Node3D, door: Leaf, k: Kit) -> void:
	var m := k.build(root, String(door.name) + "Inside", P.HERE, false)
	m.visible = false
	door.opened.connect(m.show)
	door.shut.connect(m.hide)


# =====================================================================  stove
static func stove(root: Node3D) -> void:
	var f := STOVE
	var k := Kit.new()
	k.frame = f
	var hw := 0.298
	var front := 0.575
	for s: float in [-1.0, 1.0]: P.board(k, Vector3(s * hw - (0.0 if s < 0.0 else 0.014), 0.060, 0.012), Vector3(s * hw + (0.014 if s < 0.0 else 0.0), 0.905, front), P.enamel(k), 0.002)
	P.board(k, Vector3(-hw + 0.014, 0.060, 0.012), Vector3(hw - 0.014, 0.905, 0.024), P.enamel(k), 0.0)
	P.board(k, Vector3(-hw + 0.012, 0.085, front - 0.010), Vector3(hw - 0.012, 0.194, front + 0.022), P.enamel(k), 0.004)              # drawer for trays
	P.board(k, Vector3(-0.20, 0.172, front + 0.0215), Vector3(0.20, 0.184, front + 0.0225), P.dark(k), 0.0)
	k.box(Vector3(0.406, 0.003, 0.005), Vector3(0, 0.184, front + 0.023), P.m(k, &"brushed_metal"), 0.0008)
	P.board(k, Vector3(-hw, 0.0, front - 0.075), Vector3(hw, 0.075, front - 0.060), P.dark(k), 0.0)
	# panel with knobs and a clock
	P.board(k, Vector3(-hw, 0.779, front - 0.020), Vector3(hw, 0.904, front + 0.026), P.enamel(k), 0.006)
	for i in 5:
		var x: float = [-0.245, -0.180, 0.115, 0.180, 0.245][i]
		_knob(k, Vector3(x, 0.841, front + 0.026))
		_stove_marks(k, Vector3(x, 0.841, front + 0.02635), i)
	P.board(k, Vector3(-0.105, 0.822, front + 0.020), Vector3(0.045, 0.862, front + 0.0275), P.black_glass(k), 0.0012)
	_stove_clock(k, front)
	# hob: a black tray, four burners, two iron grates
	P.loft(k, Vector2(0.598, 0.568), 0.014, [[0.0, 0.0], [0.0, 0.018], [-0.012, 0.022], [-0.024, 0.013], [-0.10, 0.012]], Vector3(0, 0.903, 0.306), P.m(k, &"gloss", Color(0.035, 0.035, 0.038)), 0.004, 4, true)
	var y := 0.9155
	# Same order as the four control diagrams, rear then front on each side.
	for b: Array in [[-0.145, 0.165, 0.040], [-0.145, 0.430, 0.032], [0.145, 0.165, 0.034], [0.145, 0.430, 0.048]]:
		_gas_burner(k, Vector3(b[0], y, b[1]), b[2])
	for s: float in [-1.0, 1.0]:
		var x0 := s * 0.012
		var x1 := s * 0.284
		var iron := func(a: Vector3, b: Vector3) -> void: P.board(k, a.min(b), a.max(b), P.m(k, &"black_metal"), 0.0025)
		for x: float in [x0, x1]: iron.call(Vector3(x - s * 0.0, GRATE - 0.013, 0.040), Vector3(x + s * 0.010 * (1.0 if x == x0 else -1.0), GRATE - 0.001, 0.552))
		for z: float in [0.040, 0.291, 0.542]: iron.call(Vector3(x0, GRATE - 0.013, z), Vector3(x1, GRATE - 0.001, z + 0.010))
		for z: float in [0.170, 0.425]:
			iron.call(Vector3(x0, GRATE - 0.012, z - 0.005), Vector3(x0 + s * 0.105, GRATE, z + 0.005))
			iron.call(Vector3(x1, GRATE - 0.012, z - 0.005), Vector3(x1 - s * 0.110, GRATE, z + 0.005))
			for q: float in [-1.0, 1.0]: iron.call(Vector3(s * 0.143, GRATE - 0.012, z + q * 0.026), Vector3(s * 0.153, GRATE, z + q * 0.124))
		for x: float in [x0 + s * 0.005, x1 - s * 0.005]:
			for z: float in [0.046, 0.546]: iron.call(Vector3(x - 0.005, y, z - 0.005), Vector3(x + 0.005, GRATE - 0.010, z + 0.005))
	var cream := Mats.color("gloss", P.CREAM)
	P.solid(root, f, Vector3(-hw, 0.0, 0.0), Vector3(hw, 0.235, front + 0.02), &"metal", cream)
	P.solid(root, f, Vector3(-hw, 0.735, 0.0), Vector3(hw, 0.920, front + 0.02), &"metal", cream)
	P.solid(root, f, Vector3(-0.29, 0.920, 0.035), Vector3(0.29, GRATE, 0.555), &"metal", Color(0.05, 0.05, 0.05))
	P.solid(root, f, Vector3(-hw, 0.235, 0.0), Vector3(hw, 0.735, 0.10), &"metal", Color(0.05, 0.05, 0.05))
	for s: float in [-1.0, 1.0]: P.solid(root, f, Vector3(minf(s * 0.235, s * hw), 0.235, 0.0), Vector3(maxf(s * 0.235, s * hw), 0.735, front), &"metal", cream)
	_oven(root, f, front)
	P.build_boxy(k, root, "Stove")


## Screen printing on the enamel face, outside the chrome knob collars.
static func _stove_line(k: Kit, a: Vector3, b: Vector3, width: float, ink: Material) -> void:
	var cap := (b - a).normalized() * width * 0.5
	var edge := Vector3(-cap.y, cap.x, 0)
	k.quad(a - cap + edge, b + cap + edge, b + cap - edge, a - cap - edge, ink)


static func _stove_number(k: Kit, centre: Vector3, label: String, ink: Material) -> void:
	# Seven strokes per character, laid out in millimetres.
	var masks := {"0": 63, "1": 6, "2": 91, "5": 109, "°": 99, "C": 57}
	var strokes := [[-1, 2, 1, 2], [1, 2, 1, 0], [1, 0, 1, -2], [-1, -2, 1, -2],
		[-1, 0, -1, -2], [-1, 2, -1, 0], [-1, 0, 1, 0]]
	for i in label.length():
		var bits: int = masks[label[i]]
		var c := centre + Vector3.RIGHT * (i - (label.length() - 1) * 0.5) * 0.00365
		for j in strokes.size():
			if (bits & (1 << j)) == 0: continue
			var p: Array = strokes[j]
			_stove_line(k, c + Vector3(p[0], p[1], 0) * 0.001, c + Vector3(p[2], p[3], 0) * 0.001, 0.00074, ink)


static func _stove_marks(k: Kit, at: Vector3, index: int) -> void:
	var ink := P.m(k, &"plastic", Color("3e4543"))
	k.lathe([[0.0024, 0], [0.0013, 0]], Transform3D(P.OUT.basis, at + Vector3.UP * 0.027), ink, 0.0, 12)
	for j in 17:
		var angle := deg_to_rad(48.0 + j * 16.5)
		var ray := Vector3(sin(angle), cos(angle), 0)
		var major := j % 4 == 0
		_stove_line(k, at + ray * 0.024, at + ray * (0.0275 if major else 0.0256), 0.0013 if major else 0.0008, ink)
		if index == 4 and major:
			_stove_number(k, at + ray * 0.0328, str(50 + (j >> 2) * 50), ink)
	if index == 4:
		_stove_number(k, at + Vector3.DOWN * 0.044, "°C", ink)
	else:
		# A marked corner in each four-burner diagram identifies that control.
		for j in 4:
			var pos := at + Vector3(-0.004 if j < 2 else 0.004, -0.040 if j % 2 == 0 else -0.047, 0)
			k.lathe([[0.00265, 0], [0.0 if j == index else 0.00165, 0]], Transform3D(P.OUT.basis, pos), ink, 0.0, 10)


## The clock digits are a separate live surface. Only dress the surround and margins.
static func _stove_clock(k: Kit, front: float) -> void:
	P.loft(k, Vector2(0.160, 0.050), 0.007, [[0, 0], [-0.001, 0.002], [-0.002, 0.0028],
		[-0.004, 0.0028], [-0.0055, 0.001]], Kit.put(-0.030, 0.842, front + 0.0259) * P.OUT, P.m(k, &"brushed_metal"), 0.0, 4)
	var ink := P.m(k, &"plastic", Color("a8aba6"))
	for side: float in [-1.0, 1.0]:
		var key := Vector3(-0.030 + side * 0.055, 0.842, front + 0.0278)
		_stove_line(k, key - Vector3.RIGHT * 0.004, key + Vector3.RIGHT * 0.004, 0.00125, ink)
		if side > 0.0:
			_stove_line(k, key - Vector3.UP * 0.004, key + Vector3.UP * 0.004, 0.00125, ink)


static func _gas_burner(k: Kit, c: Vector3, r: float) -> void:
	var ports := roundi(r * 600.0)
	k.lathe([[r + 0.014, -0.001], [r + 0.014, 0.0018], [r + 0.012, 0.004], [r + 0.002, 0.004],
		[r, 0.006], [r, 0.0155], [r - 0.004, 0.0155]], c, P.m(k, &"brushed_metal", Color("c5c1b9")), 0.0, ports)
	k.lathe([[r - 0.002, 0.015], [r + 0.001, 0.0155], [r + 0.001, 0.018], [r - 0.002, 0.024],
		[r - 0.005, 0.026], [r - 0.008, 0.026], [r - 0.009, 0.025], [0, 0.025]], c, P.m(k, &"black_metal"), 0.0, 28)
	# Each dark slot follows a flat facet on the burner crown.
	var slot := P.dark(k)
	for j in ports:
		var a := TAU * (j + 0.5) / ports
		var radial := Vector3(cos(a), 0, -sin(a))
		var tangent := Vector3(-sin(a), 0, -cos(a)) * 0.0016
		var tip := c + radial * (r * cos(PI / ports) + 0.0002) + Vector3.UP * 0.0154
		var foot := tip - Vector3.UP * 0.0068
		k.quad(tip - tangent, tip + tangent, foot + tangent, foot - tangent, slot)
	# Porcelain ignition post and bent electrode between two grate arms.
	var out := Vector3(0.8, 0, 0.6)
	var post := c + out * (r + 0.009)
	k.lathe([[0.0045, 0.003], [0.0045, 0.007], [0.0035, 0.008], [0.0035, 0.020], [0, 0.020]], post, P.enamel(k), 0.0, 10)
	k.tube([Vector3.UP * 0.020, Vector3.UP * 0.023, Vector3.UP * 0.024 - out * 0.002,
		Vector3.UP * 0.024 - out * 0.006], 0.0011, post, P.m(k, &"brushed_metal"), false, 1, 5)


static func _knob(k: Kit, at: Vector3) -> void:
	k.lathe([[0.0, 0.0], [0.0225, 0.0], [0.0225, 0.0035], [0.0205, 0.0045], [0.0, 0.0045]], Transform3D(P.OUT.basis, at), P.m(k, &"chrome"), 0.0008, 22)
	k.lathe([[0.0, 0.0], [0.0185, 0.0], [0.0180, 0.006], [0.0165, 0.020], [0.0155, 0.0225], [0.0, 0.0230]], Transform3D(P.OUT.basis, at + Vector3(0, 0, 0.0042)), P.dark(k), 0.0012, 22)
	k.box(Vector3(0.0065, 0.032, 0.008), at + Vector3(0, 0, 0.029), P.dark(k), 0.002)
	k.box(Vector3(0.0016, 0.013, 0.0006), at + Vector3(0, 0.008, 0.0332), P.m(k, &"plastic", Color(0.9, 0.9, 0.88)), 0.0)


static func _oven(root: Node3D, f: Transform3D, front: float) -> void:
	var w := 0.578
	var h := 0.574
	var deep := 0.034
	var l := Leaf.hinge(root, "OvenDoor", f * Kit.put(0, 0.199, front + deep), Vector3.RIGHT, 86.0, 7.0)
	var k := Kit.new()
	k.box(Vector3(w, h, deep - 0.004), Vector3(0, h * 0.5, -deep * 0.5 + 0.002), P.enamel(k), 0.005)
	k.box(Vector3(0.40, 0.285, 0.003), Vector3(0, 0.275, 0.0012), P.black_glass(k), 0.0012)
	var q := Vector2(0.2025, 0.145)
	k.trim([[0.0, 0.0], [0.0, 0.0030], [-0.010, 0.0030], [-0.010, 0.0]], [Vector3(-q.x, 0.275 - q.y, 0.0), Vector3(q.x, 0.275 - q.y, 0.0), Vector3(q.x, 0.275 + q.y, 0.0), Vector3(-q.x, 0.275 + q.y, 0.0)], Vector3.BACK, P.m(k, &"brushed_metal", Color(0.86, 0.85, 0.83)), true, 0.0)       # chrome with a bevel this thin breaks into dashes from one metre away
	k.box(Vector3(w - 0.05, h - 0.06, 0.006), Vector3(0, h * 0.5, -deep + 0.001), P.m(k, &"gloss", Color(0.05, 0.05, 0.055)), 0.002)
	_oven_door_detail(k, deep)
	P.bar(k, Vector3(-0.235, 0.505, 0.0), Vector3(0.235, 0.505, 0.0), 0.046, 0.0085, P.m(k, &"chrome"))
	KitchenCloth.towel(k, Kit.put(-0.075, 0.5135, 0.046), 0.27, 0.36, 0.24, [Color(0.93, 0.91, 0.85), Color(0.62, 0.30, 0.24)], 0.0100)
	P._looks(l, k)
	l.solid(Vector3(w, h, deep), Vector3(0, h * 0.5, -deep * 0.5), &"metal", Mats.color("gloss", P.CREAM))
	l.handle = Vector3(0, 0.505, 0.05)
	l.sound = &"oven"
	l.latch = 0.5
	l.set_meta("scratch", true)                  # the towel
	var i := Kit.new()
	i.frame = f
	var black := Color(0.055, 0.055, 0.065)
	var a := Vector3(-0.225, 0.250, 0.10)
	var b := Vector3(0.225, 0.722, front - 0.002)
	P.board(i, Vector3(-0.284, 0.200, front - 0.014), Vector3(a.x, 0.776, front - 0.002), P.m(i, &"gloss", black), 0.0)
	P.board(i, Vector3(b.x, 0.200, front - 0.014), Vector3(0.284, 0.776, front - 0.002), P.m(i, &"gloss", black), 0.0)
	P.board(i, Vector3(a.x, 0.200, front - 0.014), Vector3(b.x, a.y, front - 0.002), P.m(i, &"gloss", black), 0.0)
	P.board(i, Vector3(a.x, b.y, front - 0.014), Vector3(b.x, 0.776, front - 0.002), P.m(i, &"gloss", black), 0.0)
	_hollow(i, a, b, P.m(i, &"gloss", Color("383c3e")))
	_oven_liner(i, front)
	for y: float in [0.36, 0.50]:
		for x in 15: i.box(Vector3(0.003, 0.003, 0.42), Vector3(-0.21 + x * 0.03, y, 0.33), P.m(i, &"chrome"), 0.0)
		for z: float in [0.125, 0.33, 0.535]: i.box(Vector3(0.445, 0.004, 0.004), Vector3(0, y - 0.003, z), P.m(i, &"chrome"), 0.0)
	P.loft(i, Vector2(0.41, 0.36), 0.03, [[0.0, 0.0], [0.012, 0.028], [0.018, 0.028], [0.010, 0.026], [-0.004, 0.003], [-0.1, 0.002]], Vector3(0, 0.364, 0.33), P.m(i, &"black_metal"), 0.002, 4, true)
	_behind(root, l, i)
	P.inside([l], [P.solid(root, f, Vector3(-0.22, 0.350, 0.10), Vector3(0.22, 0.368, 0.54), &"metal")])


## Door vents sit above the towel. The second pane faces up when the door opens.
static func _oven_door_detail(k: Kit, deep: float) -> void:
	for j in 9:
		var x := (j - 4) * 0.050
		var c := Vector3(x, 0.547, 0.00035)
		var half := Vector3.RIGHT * 0.020
		var lip := Vector3(0, -0.005, 0)
		k.quad(c - half, c + half, c + half + lip, c - half + lip, P.m(k, &"gloss", Color("252422")))
		k.quad(c - half + Vector3.UP * 0.0018, c + half + Vector3.UP * 0.0018,
			c + half + Vector3.BACK * 0.002, c - half + Vector3.BACK * 0.002, P.enamel(k))
	k.box(Vector3(0.404, 0.288, 0.0012), Vector3(0, 0.275, -deep - 0.0024), P.black_glass(k), 0.0)
	P.loft(k, Vector2(0.420, 0.304), 0.013, [[0, 0], [-0.002, 0.002], [-0.006, 0.002], [-0.009, 0.0008]],
		Kit.put(0, 0.275, -deep - 0.0018, 0, -90), P.m(k, &"gloss", Color("323637")), 0.0, 4)


## The fan sits behind a shallow wire guard above the upper rack.
static func _oven_fan(k: Kit) -> void:
	var mount := Kit.put(0, 0.598, 0.100) * P.OUT
	k.lathe([[0.082, 0], [0.082, 0.004], [0.078, 0.007], [0.073, 0.007], [0.070, 0.002], [0, 0.002]],
		mount, P.m(k, &"black_metal"), 0.0, 32)
	for j in 8:
		var turn := Kit.put(0, 0.598, 0.104, 0, 0, j * 45.0)
		k.quad(turn * Vector3(-0.006, 0.011, 0), turn * Vector3(-0.029, 0.057, 0),
			turn * Vector3(0.004, 0.066, 0), turn * Vector3(0.006, 0.013, 0), P.m(k, &"gloss", Color("53575b")))
		if j % 2 == 0:
			k.rod(turn * Vector3(0, 0.012, 0.005), turn * Vector3(0, 0.077, 0.0035), 0.0016, P.m(k, &"chrome"), 0)
	for r: float in [0.025, 0.041, 0.057, 0.073]:
		k.lathe([[r + 0.0015, 0.008], [r, 0.0105], [r - 0.0015, 0.008]], mount, P.m(k, &"gloss", Color("919697")), 0.0, 32)
	k.lathe([[0.015, 0.002], [0.015, 0.011], [0.011, 0.014], [0, 0.014]], mount, P.m(k, &"chrome"), 0.0, 16)


static func _oven_liner(k: Kit, front: float) -> void:
	_oven_fan(k)
	P.loft(k, Vector2(0.488, 0.510), 0.021, [[0, 0], [-0.002, 0.002], [-0.007, 0.002], [-0.010, 0]],
		Kit.put(0, 0.486, front - 0.0022) * P.OUT, P.m(k, &"gloss", Color("343835")), 0.0, 4)
	# Bent runners return into the side walls. The cross wires sit on their crowns.
	for side: float in [-1.0, 1.0]:
		for level: float in [0.29, 0.36, 0.43, 0.50, 0.57, 0.64]:
			var y := level - 0.008
			k.tube([Vector3(side * 0.225, y, 0.115), Vector3(side * 0.217, y, 0.126), Vector3(side * 0.217, y, 0.534),
				Vector3(side * 0.225, y, 0.545)], 0.0032, P.HERE, P.m(k, &"chrome"), false, 0, 6)
		k.box(Vector3(0.008, 0.0026, 0.293), Vector3(side * 0.150, 0.36275, 0.33), P.m(k, &"black_metal"), 0.0)
		k.box(Vector3(0.012, 0.019, 0.012), Vector3(side * 0.128, 0.7125, 0.454), P.m(k, &"chrome"), 0.0)
		k.lathe([[0.012, 0], [0.012, 0.006], [0.009, 0.009], [0, 0.009]], Kit.put(side * 0.159, 0.696, 0.10) * P.OUT, P.m(k, &"chrome"), 0.0, 12)
	# A cold grill element held by the cross strap and rear sockets.
	k.box(Vector3(0.334, 0.004, 0.012), Vector3(0, 0.703, 0.454), P.m(k, &"chrome"), 0.0)
	var bends := [Vector2(-0.159, 0.10), Vector2(-0.159, 0.49), Vector2(-0.146, 0.506), Vector2(-0.067, 0.506),
		Vector2(-0.053, 0.49), Vector2(-0.053, 0.223), Vector2(-0.039, 0.208), Vector2(0.039, 0.208)]
	var path := []
	for p: Vector2 in bends: path.append(Vector3(p.x, 0.696, p.y))
	for j in range(bends.size() - 3, -1, -1):
		var p: Vector2 = bends[j]
		path.append(Vector3(-p.x, 0.696, p.y))
	k.tube(path, 0.0052, P.HERE, P.m(k, &"gloss", Color("695549")), false, 0, 8)


## Five inner faces of a box that is open to the front.
static func _hollow(k: Kit, a: Vector3, b: Vector3, mat: Material) -> void:
	k.quad(Vector3(a.x, b.y, a.z), Vector3(b.x, b.y, a.z), Vector3(b.x, a.y, a.z), Vector3(a.x, a.y, a.z), mat)
	k.quad(Vector3(a.x, b.y, b.z), Vector3(a.x, b.y, a.z), Vector3(a.x, a.y, a.z), Vector3(a.x, a.y, b.z), mat)
	k.quad(Vector3(b.x, b.y, a.z), Vector3(b.x, b.y, b.z), Vector3(b.x, a.y, b.z), Vector3(b.x, a.y, a.z), mat)
	k.quad(Vector3(a.x, a.y, a.z), Vector3(b.x, a.y, a.z), Vector3(b.x, a.y, b.z), Vector3(a.x, a.y, b.z), mat)
	k.quad(Vector3(a.x, b.y, b.z), Vector3(b.x, b.y, b.z), Vector3(b.x, b.y, a.z), Vector3(a.x, b.y, a.z), mat)


# =====================================================================  dishwasher
static func dishwasher(root: Node3D) -> void:
	var f := P.NORTH * Kit.put(-4.995, 0, 0)
	var w := 0.596
	var h := 0.776
	var z := P.FACE + P.THICK + 0.004
	var l := Leaf.hinge(root, "Dishwasher", f * Kit.put(0, 0.108, z), Vector3.RIGHT, 87.0, 6.0)
	var k := Kit.new()
	k.box(Vector3(w, h - 0.112, 0.026), Vector3(0, (h - 0.112) * 0.5, -0.013), P.enamel(k), 0.004)
	k.box(Vector3(w, 0.108, 0.030), Vector3(0, h - 0.054, -0.013), P.enamel(k), 0.005)
	_dishwasher_fascia(k, w, h)
	P.bar(k, Vector3(-0.21, h - 0.138, 0.0), Vector3(0.21, h - 0.138, 0.0), 0.040, 0.0075, P.m(k, &"chrome"))
	k.box(Vector3(w - 0.03, h - 0.03, 0.020), Vector3(0, h * 0.5, -0.034), P.m(k, &"brushed_metal"), 0.004)
	k.box(Vector3(0.16, 0.10, 0.008), Vector3(0.02, h * 0.55, -0.047), P.m(k, &"plastic", Color(0.70, 0.70, 0.68)), 0.002)
	P._looks(l, k)
	l.solid(Vector3(w, h, 0.044), Vector3(0, h * 0.5, -0.022), &"metal", Mats.color("gloss", P.CREAM))
	l.handle = Vector3(0, h - 0.138, 0.045)
	l.sound = &"oven"
	l.latch = 0.5
	var s := Kit.new()
	s.frame = f
	var a := Vector3(-0.280, 0.125, 0.03)
	var b := Vector3(0.280, 0.870, P.FACE - 0.004)
	_hollow(s, a, b, P.m(s, &"brushed_metal", Color(0.80, 0.80, 0.80)))
	_dishwasher_rack(s, 0.200, true)
	_dishwasher_rack(s, 0.530, false)
	_dishwasher_wash_arms(s)
	_dishwasher_load(s)
	_behind(root, l, s)
	P.solid(root, f, Vector3(-0.29, 0.0, 0.0), Vector3(0.29, 0.120, P.FACE), &"metal", Color(0.7, 0.7, 0.7))
	P.solid(root, f, Vector3(-0.29, 0.200, 0.0), Vector3(0.29, P.TOP - P.STONE, 0.03), &"metal")
	P.inside([l], [P.solid(root, f, Vector3(-0.29, 0.120, 0.0), Vector3(0.29, 0.200, P.FACE), &"metal"), P.solid(root, f, Vector3(-0.26, 0.520, 0.05), Vector3(0.26, 0.534, 0.52), &"metal")])
	P.shade(root, f, Vector3(-0.29, 0.20, 0.0), Vector3(0.29, 0.88, 0.10), Color(0.7, 0.7, 0.7))


## Continuous bent wires carry the two perimeter rails down to the floor grid.
static func _dishwasher_rack(s: Kit, y: float, lower: bool) -> void:
	var wire := P.m(s, &"plastic", Color("a7afae"))
	for i in 9:
		var x := -0.25 + i * 0.0625
		s.tube([Vector3(x, y + 0.10, 0.058), Vector3(x, y + 0.009, 0.058), Vector3(x, y, 0.067),
			Vector3(x, y, 0.513), Vector3(x, y + 0.009, 0.522), Vector3(x, y + 0.10, 0.522)], 0.002, P.HERE, wire, false, 0, 5)
	for z: float in [0.077, 0.140, 0.180, 0.220, 0.240, 0.300, 0.353, 0.400, 0.449, 0.504]:
		# Three raised cross wires support the lower dishes at their rims.
		var base := y + (0.0035 if lower and z in [0.18, 0.24, 0.30] else -0.0035)
		s.tube([Vector3(-0.25, y + 0.10, z), Vector3(-0.25, base + 0.009, z), Vector3(-0.241, base, z),
			Vector3(0.241, base, z), Vector3(0.25, base + 0.009, z), Vector3(0.25, y + 0.10, z)], 0.002, P.HERE, wire, false, 0, 5)
	for rise: float in [0.05, 0.10]:
		for side: float in [-1.0, 1.0]:
			s.rod(Vector3(-0.25, y + rise, 0.29 + side * 0.232), Vector3(0.25, y + rise, 0.29 + side * 0.232), 0.0025, wire, 0)
			s.rod(Vector3(side * 0.25, y + rise, 0.058), Vector3(side * 0.25, y + rise, 0.522), 0.0025, wire, 0)
	s.box(Vector3(0.136, 0.013, 0.010), Vector3(0, y + 0.10, 0.522), P.m(s, &"plastic", Color("4e605c")), 0.003)
	# Wall channels, end stops and two captive nylon rollers on each side.
	for side: float in [-1.0, 1.0]:
		var steel := P.m(s, &"brushed_metal", Color("babfbd"))
		s.box(Vector3(0.006, 0.040, 0.476), Vector3(side * 0.277, y, 0.290), steel, 0.0)
		for dy: float in [-0.0175, 0.0175]:
			s.box(Vector3(0.024, 0.005, 0.476), Vector3(side * 0.266, y + dy, 0.290), steel, 0.0)
		s.box(Vector3(0.021, 0.030, 0.008), Vector3(side * 0.265, y, 0.523), P.m(s, &"plastic", Color("56615f")), 0.001)
		for z: float in [0.14, 0.449]:
			var axle := Kit.put(side * 0.272, y, z, 0, 0, side * 90.0)
			s.lathe([[0.015, 0], [0.015, 0.011], [0.013, 0.013], [0.005, 0.013], [0, 0.011]],
				axle, P.m(s, &"plastic", Color("dfdfd5")), 0.0, 12)
			s.lathe([[0.005, 0.011], [0.005, 0.023], [0, 0.023]], axle, P.m(s, &"brushed_metal"), 0.0, 8)


## The rear feed serves the shower head and spray arms below the baskets.
static func _dishwasher_wash_arms(s: Kit) -> void:
	var casing := P.m(s, &"plastic", Color("7a8384"))
	s.box(Vector3(0.042, 0.745, 0.019), Vector3(0, 0.4975, 0.0395), casing, 0.004)
	s.box(Vector3(0.037, 0.017, 0.258), Vector3(0, 0.509, 0.164), casing, 0.003)
	s.box(Vector3(0.037, 0.014, 0.258), Vector3(0, 0.863, 0.164), casing, 0.003)
	var shower := Kit.put(0, 0.858, 0.290, 0, 180)
	s.lathe([[0, 0], [0.065, 0], [0.064, 0.007], [0.058, 0.011], [0.018, 0.011], [0.014, 0.015], [0, 0.015]], shower, casing, 0.0, 20)
	for i in 8:
		var p := Vector2.from_angle(i * TAU / 8.0) * 0.043
		s.lathe([[0.004, 0], [0, 0]], shower * Kit.put(p.x, 0.0112, p.y), P.m(s, &"plastic", Color("38434a")), 0.0, 8)
	s.lathe([[0.075, 0], [0.072, 0.005], [0.042, 0.005], [0.034, 0.012], [0.020, 0.012], [0.020, 0.034]],
		Vector3(0, 0.125, 0.290), P.m(s, &"brushed_metal"), 0.0, 20)
	for upper in [false, true]:
		var y := 0.488 if upper else 0.161
		var arm := Kit.put(0, y, 0.290, 14 if upper else -19)
		s.box(Vector3(0.404, 0.013, 0.030), arm, P.m(s, &"plastic", Color("9ca6a4")), 0.003)
		s.lathe([[0, 0], [0.019, 0], [0.023, 0.004], [0.023, 0.024], [0.019, 0.028], [0, 0.028]],
			arm * Kit.put(0, -0.013, 0), P.m(s, &"plastic", Color("4e605c")), 0.0, 12)
		for side: float in [-1.0, 1.0]:
			for i in 4:
				s.lathe([[0.004, 0], [0.003, 0.0015], [0, 0.0015]], arm * Kit.put(side * (0.054 + 0.043 * i), 0.0065, 0.005 * side),
					P.m(s, &"plastic", Color("455352")), 0.0, 6)


static func _dishwasher_pin(s: Kit, foot: Vector3, length: float, lean := 0.0) -> void:
	s.lathe([[0.0024, 0], [0.0024, length], [0.0017, length + 0.0015], [0, length + 0.002]],
		Kit.put(foot.x, foot.y, foot.z, 0, 0, lean), P.m(s, &"plastic", Color("a7afae")), 0.0, 6)


## A pair of inclined tines touches each plate or bowl on the back. The offset
## accounts for the depth of the dish at the radius where the tines meet it.
static func _dishwasher_tines(s: Kit, centre: Vector3, angle: float, radius: float, depth: float, foot_y: float) -> void:
	var a := deg_to_rad(angle)
	var x := centre.x + ((foot_y - centre.y) * cos(a) + 0.0024 - depth) / sin(a)
	for side: float in [-1.0, 1.0]:
		_dishwasher_pin(s, Vector3(x, foot_y, centre.z + side * radius), (centre.y - foot_y + 0.033) / sin(a), angle - 90.0)


static func _dishwasher_load(s: Kit) -> void:
	# The projecting rim rests on the raised wire at 205.5 mm.
	for i in 6:
		var angle := 84.0 - i % 2 * 2.0
		var a := deg_to_rad(angle)
		var centre := Vector3(-0.20 + i * 0.042, 0.2055 + 0.115 * sin(a) - 0.013 * cos(a), 0.24)
		s.lathe([[0.0, 0.0], [0.055, 0.0], [0.115, 0.013], [0.115, 0.016], [0.055, 0.004], [0.0, 0.004]],
			Kit.put(centre.x, centre.y, centre.z, 0, 0, angle), P.m(s, &"porcelain"), 0.0012, 28)
		_dishwasher_tines(s, centre, angle, 0.060, 0.00108, 0.2035)
	for i in 3:
		var centre := Vector3(0.12 + i * 0.055, 0.2587, 0.18)
		s.lathe([[0.0, 0.0], [0.03, 0.0], [0.07, 0.042], [0.073, 0.056], [0.069, 0.056], [0.064, 0.042], [0.0, 0.006]],
			Kit.put(centre.x, centre.y, centre.z, 0, 0, 72), P.m(s, &"glazed_ceramic", Color(0.55, 0.66, 0.70)), 0.0015, 24)
		_dishwasher_tines(s, centre, 72.0, 0.040, 0.0105, 0.1965)
	for i in 5:
		var x := -0.20 + i * 0.085
		_dishwasher_pin(s, Vector3(x, 0.5265, 0.18), 0.055)
		s.lathe([[0.0, 0.0], [0.028, 0.0], [0.034, 0.10], [0.032, 0.10], [0.026, 0.006], [0.0, 0.006]],
			Kit.put(x, 0.6318, 0.17 + 0.02 * (i % 2), 0, 180), P.m(s, &"glass"), 0.0008, 20)
	for i in 3:
		var x := -0.16 + i * 0.11
		var c: Color = [Color(0.93, 0.90, 0.82), Color(0.80, 0.42, 0.30), Color(0.36, 0.48, 0.52)][i]
		_dishwasher_pin(s, Vector3(x, 0.5265, 0.40), 0.051)
		var mug := Kit.put(x, 0.6178, 0.40, 0, 180)
		s.lathe([[0.0, 0.0], [0.033, 0.0], [0.039, 0.006], [0.040, 0.084], [0.037, 0.086], [0.034, 0.010], [0.0, 0.008]],
			mug, P.m(s, &"glazed_ceramic", c), 0.0015, 24)
		s.tube([Vector3(0.037, 0.014, 0), Vector3(0.054, 0.014, 0), Vector3(0.061, 0.021, 0),
			Vector3(0.061, 0.047, 0), Vector3(0.055, 0.057, 0), Vector3(0.037, 0.060, 0)],
			0.0045, mug, P.m(s, &"glazed_ceramic", c), false, 0, 7)


## The window sits behind a folded stainless bezel. The lens and the glass stay dark.
static func _dishwasher_fascia(k: Kit, w: float, h: float) -> void:
	var y := h - 0.050
	var seal := Color("353836")
	var steel := Color("d4d2c9")
	var window := Kit.put(-0.155, y, 0.0019) * P.OUT
	P.loft(k, Vector2(0.212, 0.044), 0.008, [[0, 0], [-0.0005, 0.0015], [-0.0015, 0.0022],
		[-0.004, 0.0022], [-0.006, 0.0007]], window, P.m(k, &"brushed_metal", steel), 0.0, 4)
	k.box(Vector3(0.202, 0.034, 0.0012), Vector3(-0.155, y, 0.0022), P.black_glass(k), 0.0)
	# Dark clearance around each key, a chrome shoulder and a flat satin centre.
	for i in 4:
		var key := Kit.put(0.050 + i * 0.030, y, 0.0018) * P.OUT
		k.lathe([[0.0087, 0], [0.0084, 0.0009], [0.0062, 0.0009]], key, P.m(k, &"plastic", seal), 0.0, 16)
		k.lathe([[0.0065, 0], [0.0065, 0.0015], [0.006, 0.002], [0.0049, 0.002]],
			key, P.m(k, &"chrome"), 0.0, 16)
		k.lathe([[0.0049, 0.002], [0, 0.002]], key, P.m(k, &"brushed_metal", steel), 0.0, 16)
	var lens := Kit.put(0.215, y, 0.0019) * P.OUT
	k.lathe([[0.004, 0], [0.0035, 0.0008], [0.0022, 0.0008]], lens, P.m(k, &"plastic", seal), 0.0, 12)
	k.lathe([[0.0022, 0.0008], [0.0015, 0.0011], [0, 0.0012]], lens, P.m(k, &"gloss", Color("274736")), 0.0, 12)
	# Screen-printed saucepan, stemware, leaf, short cycle and standby symbols.
	var row := y + 0.023
	_dishwasher_ink(k, 0.050, row, [[-8, 2, -5, 2, -5, -4, -4, -5, 4, -5, 5, -4, 5, 2, 8, 2],
		[-6, 4, 6, 4], [-1.5, 6, 1.5, 6]])
	_dishwasher_ink(k, 0.080, row, [[-5, 6, 5, 6, 4, 0, 2, -1.5, -2, -1.5, -4, 0, -5, 6],
		[0, -1.5, 0, -7], [-3, -7, 3, -7], [-4, 2, 4, 2]])
	_dishwasher_ink(k, 0.110, row, [[-4, -4, -5, 0, -3, 3, 0, 5, 6, 6, 5, 0, 3, -3, 0, -5, -4, -4],
		[-6, -6, 2, 2]])
	_dishwasher_ink(k, 0.140, row, [[0, 6.5, 3.3, 5.6, 5.6, 3.3, 6.5, 0, 5.6, -3.3, 3.3, -5.6, 0, -6.5,
		-3.3, -5.6, -5.6, -3.3, -6.5, 0, -5.6, 3.3, -3.3, 5.6, 0, 6.5], [0, 4, 0, 0, 3, -2]])
	_dishwasher_ink(k, 0.215, row, [[-3, 4.5, -5, 2, -5, -2, -3, -5, 0, -6, 3, -5, 5, -2, 5, 2, 3, 4.5], [0, 7, 0, 0]])
	# The seal lies behind the joint between fascia and door skin. The steel returns
	# and handle washers travel with the door as it lowers.
	k.box(Vector3(w - 0.012, 0.008, 0.004), Vector3(0, h - 0.110, -0.005), P.m(k, &"plastic", seal), 0.0)
	k.box(Vector3(w - 0.010, 0.002, 0.004), Vector3(0, h - 0.113, -0.0015), P.m(k, &"brushed_metal", steel), 0.0005)
	k.box(Vector3(w - 0.012, 0.004, 0.003), Vector3(0, 0.005, -0.0008), P.m(k, &"brushed_metal", steel), 0.0006)
	for side: float in [-1.0, 1.0]:
		var mount := Kit.put(side * 0.175, h - 0.138, 0) * P.OUT
		k.lathe([[0.013, -0.0002], [0.013, 0.0008], [0.011, 0.0011]], mount, P.m(k, &"plastic", seal), 0.0, 16)
		k.lathe([[0.0072, 0.003], [0.0072, 0.007], [0.0053, 0.008]], mount, P.m(k, &"brushed_metal", steel), 0.0, 16)


## Flat strokes in millimetres on the front of the enamel panel.
static func _dishwasher_ink(k: Kit, x: float, y: float, strokes: Array) -> void:
	var centre := Vector3(x, y, 0.00225)
	var ink := P.m(k, &"plastic", Color("414a49"))
	for line: Array in strokes:
		var a := centre + Vector3(line[0], line[1], 0) * 0.001
		for i in range(2, line.size(), 2):
			var b := centre + Vector3(line[i], line[i + 1], 0) * 0.001
			var cap := (b - a).normalized() * 0.00068
			var edge := Vector3(-cap.y, cap.x, 0)
			k.quad(a - cap + edge, b + cap + edge, b + cap - edge, a - cap - edge, ink)
			a = b


# =====================================================================  refrigerator
static func fridge(root: Node3D) -> void:
	var f := FRIDGE
	var k := Kit.new()
	k.frame = f
	var hw := FW * 0.5
	var iw := hw - WALL
	# a shell in the shape of a U, round at the back
	var o := []
	for i in 5: o.append(Vector2(-hw + 0.03, 0.03) + Vector2.from_angle(PI + i * PI * 0.125) * 0.03)
	for i in 5: o.append(Vector2(hw - 0.03, 0.03) + Vector2.from_angle(PI * 1.5 + i * PI * 0.125) * 0.03)
	o.append_array([Vector2(hw, FD), Vector2(iw, FD), Vector2(iw, WALL), Vector2(-iw, WALL), Vector2(-iw, FD), Vector2(-hw, FD)])
	var flat := []
	for q: Vector2 in o: flat.append(Vector2(q.x, -q.y))
	k.extrude(flat, FH - 0.10, Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), Vector3(0, 0.045 + (FH - 0.10) * 0.5, 0)), P.enamel(k), 0.003)
	k.slab(Vector3(FW, 0.056, FD), 0.03, Vector3(0, FH - 0.028, FD * 0.5), P.enamel(k), 0.012)
	k.slab(Vector3(FW - 0.004, 0.055, FD), 0.03, Vector3(0, 0.0725, FD * 0.5), P.enamel(k), 0.003)
	P.board(k, Vector3(-iw, SPLIT - 0.030, WALL), Vector3(iw, SPLIT + 0.030, FD), P.enamel(k), 0.002)
	P.board(k, Vector3(-hw + 0.02, 0.012, FD - 0.05), Vector3(hw - 0.02, 0.050, FD - 0.03), P.dark(k), 0.0)
	# The grille is recessed under the sweep of the door; its vanes tilt down to the floor.
	for row in 4:
		k.box(Vector3(FW - 0.046, 0.003, 0.019), Kit.put(0, 0.017 + row * 0.009, FD - 0.021, 0, 12), P.m(k, &"plastic", Color(0.39, 0.37, 0.34)), 0.0007)
	for x: float in [-0.32, -0.107, 0.107, 0.32]:
		k.box(Vector3(0.008, 0.039, 0.020), Vector3(x, 0.031, FD - 0.021), P.m(k, &"plastic", Color(0.45, 0.43, 0.39)), 0.001)
	for s: float in [-1.0, 1.0]:
		for z: float in [0.07, FD - 0.07]: k.cylinder(0.018, 0.046, Vector3(s * (hw - 0.06), 0, z), P.dark(k))
	k.box(Vector3(0.03, 0.014, 0.05), Vector3(-hw + 0.04, FH + 0.006, FD + 0.01), P.m(k, &"chrome"), 0.003)
	# calendar and notes on the side that looks to the hall
	var side := Kit.put(hw + 0.0012, 0, 0, 90)
	P.card(k, &"calendar", side * Kit.put(-0.30, 1.34, 0.004, 0, 0, 0.6), Vector2.ZERO, 0.010)
	k.box(Vector3(0.10, 0.012, 0.010), side * Kit.put(-0.30, 1.525, 0.005, 0, 0, 0.6), P.m(k, &"plastic", Color(0.75, 0.22, 0.18)), 0.003)
	P.card(k, &"child", side * Kit.put(-0.32, 0.86, 0.001, 0, 0, -2.5), Vector2.ZERO, 0.008)
	P.card(k, &"pizza", side * Kit.put(-0.13, 1.08, 0.001, 0, 0, 4.0), Vector2.ZERO, 0.012)
	P.card(k, &"postcard", side * Kit.put(-0.46, 1.06, 0.001, 0, 0, -3.0))
	for p: Array in [[-0.41, 0.922, 0], [-0.23, 0.930, 1], [-0.13, 1.142, 2], [-0.46, 1.098, 3]]: _magnet(k, side * Kit.put(p[0], p[1], 0.0015), p[2])
	var gi := Mats.color("gloss", P.CREAM)
	for s: float in [-1.0, 1.0]: P.solid(root, f, Vector3(minf(s * hw, s * iw), 0.02, 0.0), Vector3(maxf(s * hw, s * iw), FH, FD), &"metal", gi)
	P.solid(root, f, Vector3(-iw, 0.02, 0.0), Vector3(iw, FH, WALL), &"metal", gi)
	P.solid(root, f, Vector3(-hw, FH - 0.05, 0.0), Vector3(hw, FH, FD + 0.05), &"metal", gi)
	P.solid(root, f, Vector3(-iw, 0.02, 0.0), Vector3(iw, 0.10, FD), &"metal", gi)
	P.solid(root, f, Vector3(-iw, SPLIT - 0.03, 0.0), Vector3(iw, SPLIT + 0.03, FD), &"metal", gi)
	_cold(root, f, iw)
	_ice(root, f, iw)
	P.build_boxy(k, root, "Fridge")


static func _magnet(k: Kit, at: Transform3D, kind: int) -> void:
	var c: Color = [Color(0.80, 0.20, 0.16), Color(0.18, 0.38, 0.62), Color(0.93, 0.74, 0.18), Color(0.25, 0.50, 0.30), Color(0.12, 0.12, 0.13)][kind % 5]
	if kind < 3: k.lathe([[0.0, 0.0], [0.0115, 0.0], [0.0115, 0.004], [0.0095, 0.0065], [0.0, 0.0070]], at * P.OUT, P.m(k, &"gloss", c), 0.001, 16)
	elif kind == 3: k.extrude([Vector2(-0.013, -0.012), Vector2(0.013, -0.012), Vector2(0.013, 0.004), Vector2(0.009, 0.014), Vector2(0.004, 0.007), Vector2(-0.004, 0.007), Vector2(-0.009, 0.014), Vector2(-0.013, 0.004)], 0.006, at * Kit.put(0, 0, 0.003), P.m(k, &"gloss", Color(0.35, 0.36, 0.38)), 0.0015)
	else: k.box(Vector3(0.020, 0.020, 0.005), at * Kit.put(0, 0, 0.0025, 0, 0, 12), P.m(k, &"gloss", c), 0.0015)


## A door with a soft edge, a rubber lip and a long chrome handle. The hinge is on the left (north), so the light falls towards the table.
static func _fridge_door(root: Node3D, f: Transform3D, title: String, y0: float, y1: float, grip: Vector2) -> Array:
	var h := y1 - y0
	var t := 0.052
	var l := Leaf.hinge(root, title, f * Kit.put(-FW * 0.5, y0, FD + 0.009 + t), Vector3.UP, -122.0, 14.0 * h)
	var k := Kit.new()
	k.extrude(Kit.round_rect(FW, h, 0.032, 5), t, Vector3(FW * 0.5, h * 0.5, -t * 0.5), P.enamel(k), 0.015)
	k.trim([[0.0, 0.0], [0.0, 0.010], [-0.016, 0.010], [-0.016, 0.0]], [Vector3(0.022, 0.022, -t - 0.009), Vector3(FW - 0.022, 0.022, -t - 0.009), Vector3(FW - 0.022, h - 0.022, -t - 0.009), Vector3(0.022, h - 0.022, -t - 0.009)], Vector3.BACK, P.m(k, &"rubber", Color(0.62, 0.61, 0.58)), true, 0.002)
	var x := FW - 0.052
	P.bar(k, Vector3(x, grip.x, 0.0), Vector3(x, grip.y, 0.0), 0.046, 0.0100, P.m(k, &"chrome"))
	l.solid(Vector3(FW, h, t), Vector3(FW * 0.5, h * 0.5, -t * 0.5), &"metal", Mats.color("gloss", P.CREAM))
	l.handle = Vector3(x, (grip.x + grip.y) * 0.5, 0.05)
	l.sound = &"fridge"
	l.latch = 0.9
	return [l, k]


## Moulded alphabet magnets, traced in millimetres. The D has a small split on its bottom stroke
## so the inside and the outside can share one outline on the bevelled extrusion.
static func _alphabet(k: Kit) -> void:
	var f := [[-14,-21], [-14,21], [14,21], [14,13], [-5,13], [-5,4], [10,4], [10,-4], [-5,-4], [-5,-21]]
	var e := f.slice(0, 9) + [[-5,-13], [14,-13], [14,-21]]
	var d := [[-3,-21], [-15,-21], [-15,21], [-1,21], [7,19], [13,13], [16,5], [16,-5], [13,-13], [7,-19], [-1,-21],
		[-1,-13], [4,-11], [7,-5], [7,5], [4,11], [-1,13], [-6,13], [-6,-13], [-3,-13]]
	var m := [[-17,-21], [-17,21], [-8,21], [0,2], [8,21], [17,21], [17,-21], [9,-21], [9,3], [2,-12], [-2,-12], [-9,3], [-9,-21]]
	var colors := [Color("d44f31"), Color("f2be39"), Color("4384b9"), Color("4d9662"), Color("e48631"), Color("b84147")]
	for i in 6:
		var letter: Array = [f, e, e, d, m, e][i]
		var outline := []
		for point: Array in letter:
			outline.append(Vector2(point[0], point[1]) * 0.001)
		var x := 0.17 + 0.043 * i + (0.025 if i >= 4 else 0.0)
		var at := Kit.put(x, 0.42 + 0.006 * sin(i * 2.3), 0, 0, 0, [8, -11, 4, 12, -6, 5][i])
		k.extrude(outline, 0.0016, at * Kit.put(0, 0, 0.0007), P.m(k, &"plastic", Color(0.10, 0.09, 0.085)), 0.0003)
		k.extrude(outline, 0.007, at * Kit.put(0, 0, 0.0049), P.m(k, &"gloss", colors[i]), 0.0014)


static func _cold(root: Node3D, f: Transform3D, iw: float) -> void:
	var y0 := 0.055
	var parts := _fridge_door(root, f, "FridgeDoor", y0, SPLIT - 0.005, Vector2(0.80, 1.17))
	var l: Leaf = parts[0]
	var k: Kit = parts[1]
	# notes at the height of people, and one that only a cat sees
	for c: Array in [[&"shopping", 0.20, 0.98, -2.0], [&"sticky_yellow", 0.36, 1.05, 5.0], [&"sticky_pink", 0.45, 0.94, -4.0], [&"polaroid", 0.30, 0.76, 3.0], [&"vet", 0.47, 1.14, -1.5], [&"recipe", 0.17, 0.74, 2.0]]:
		var at := Kit.put(c[1], c[2], 0.0012, 0, 0, c[3])
		P.card(k, c[0], at, Vector2.ZERO, 0.009)
		var size: Vector2 = KitchenPrints.CELLS[c[0]][1]
		_magnet(k, at * Kit.put(0.004, size.y * 0.5 - 0.012, 0.0008), String(c[0]).length())
	_alphabet(k)
	# the inner side: a white plate with three racks and what stands in them
	var h := SPLIT - 0.005 - y0
	k.box(Vector3(FW - 0.09, h - 0.09, 0.016), Vector3(FW * 0.5, h * 0.5, -0.060), P.m(k, &"plastic", Color(0.95, 0.96, 0.96)), 0.004)
	var back := -0.068
	for y: float in [0.10, 0.47, 0.80]:
		P.board(k, Vector3(0.085, y, back - 0.105), Vector3(FW - 0.085, y + 0.008, back), P.m(k, &"plastic", Color(0.95, 0.96, 0.96)), 0.002)
		P.board(k, Vector3(0.085, y, back - 0.110), Vector3(FW - 0.085, y + 0.055, back - 0.104), P.m(k, &"plastic", Color(0.95, 0.96, 0.96)), 0.002)
		for x: float in [0.085, FW - 0.091]: P.board(k, Vector3(x, y, back - 0.105), Vector3(x + 0.006, y + 0.055, back), P.m(k, &"plastic", Color(0.95, 0.96, 0.96)), 0.002)
		l.solid(Vector3(FW - 0.17, 0.010, 0.105), Vector3(FW * 0.5, y + 0.004, back - 0.053), &"plastic")
		l.solid(Vector3(FW - 0.17, 0.055, 0.008), Vector3(FW * 0.5, y + 0.028, back - 0.107), &"plastic")
	_door_food(k, back - 0.052)
	P._looks(l, k)
	# inside: white lining, glass shelves, two drawers
	var i := Kit.new()
	i.frame = f
	var plastic := Color(0.93, 0.945, 0.95)
	_hollow(i, Vector3(-iw + 0.001, 0.1005, WALL + 0.001), Vector3(iw - 0.001, SPLIT - 0.0305, FD), P.m(i, &"plastic", plastic))
	var boards: Array[StaticBody3D] = []
	for y: float in SHELVES:
		i.box(Vector3(iw * 2.0 - 0.012, 0.005, 0.44), Vector3(0, y, 0.29), P.m(i, &"glass"), 0.0)
		P.board(i, Vector3(-iw + 0.004, y - 0.009, 0.500), Vector3(iw - 0.004, y + 0.007, 0.514), P.m(i, &"plastic", plastic), 0.003)
		for s: float in [-1.0, 1.0]: P.board(i, Vector3(minf(s * iw, s * (iw - 0.010)), y - 0.012, 0.07), Vector3(maxf(s * iw, s * (iw - 0.010)), y - 0.003, 0.51), P.m(i, &"plastic", plastic), 0.0)
		boards.append(P.solid(root, f, Vector3(-iw, y - 0.008, 0.06), Vector3(iw, y + 0.0025, 0.512), &"glass"))
	for s: float in [-1.0, 1.0]:                         # drawers for vegetables
		var cx := s * iw * 0.5
		P.loft(i, Vector2(iw - 0.016, 0.40), 0.02, [[-0.01, 0.0], [0.0, 0.004], [0.0, 0.215], [-0.004, 0.215], [-0.004, 0.006], [-0.03, 0.005]], Vector3(cx, 0.106, 0.29), P.m(i, &"glass"), 0.003, 3, true)
		P.board(i, Vector3(cx - iw * 0.5 + 0.006, 0.106, 0.492), Vector3(cx + iw * 0.5 - 0.006, 0.330, 0.506), P.m(i, &"plastic", plastic), 0.004)
		P.board(i, Vector3(cx - 0.07, 0.292, 0.505), Vector3(cx + 0.07, 0.306, 0.522), P.m(i, &"plastic", plastic), 0.004)
		boards.append(P.solid(root, f, Vector3(cx - iw * 0.5, 0.10, 0.08), Vector3(cx + iw * 0.5, 0.335, 0.508), &"plastic"))
	P.inside([l], boards)
	_food(i)
	_behind(root, l, i)
	var lamp := Node3D.new()                              # KitchenLife switches it with the door
	lamp.name = "FridgeLamp"
	lamp.transform = f * Kit.put(0.16, SPLIT - 0.045, 0.40)
	lamp.add_to_group("fridge_lamp")
	var g := Kit.new()
	g.slab(Vector3(0.10, 0.016, 0.055), 0.014, P.HERE, Fixtures.glow_mat(Color(0.86, 0.94, 1.0)), 0.004)
	g.build(lamp, "Glow", P.HERE, false)
	root.add_child(lamp)


static func _door_food(k: Kit, z: float) -> void:
	var low := 0.108
	P.carton(k, &"milk", &"milk", Vector3(0.070, 0.205, 0.070), Kit.put(0.15, low, z, 178), Color(0.93, 0.95, 0.95))
	k.extrude([Vector2(-0.035, 0), Vector2(0.035, 0), Vector2(0.002, 0.035), Vector2(0.002, 0.052), Vector2(-0.002, 0.052), Vector2(-0.002, 0.035)], 0.069, Kit.put(0.15, low + 0.205, z, 178), P.m(k, &"paper", Color(0.93, 0.95, 0.95)), 0.001)
	var glass := [[0.0, 0.0], [0.036, 0.0], [0.038, 0.004], [0.038, 0.165], [0.030, 0.200], [0.014, 0.235], [0.013, 0.285], [0.015, 0.287], [0.015, 0.300], [0.0, 0.300]]
	k.lathe(glass, Vector3(0.25, low, z), P.m(k, &"gloss", Color(0.10, 0.17, 0.09)), 0.003, 20)                      # wine
	P.label(k, &"oil", 0.0386, 0.080, Kit.put(0.25, low + 0.06, z, 180))
	k.lathe([[0.0, 0.0], [0.034, 0.0], [0.036, 0.01], [0.036, 0.16], [0.018, 0.20], [0.018, 0.215], [0.020, 0.216], [0.020, 0.238], [0.0, 0.238]], Vector3(0.345, low, z), P.m(k, &"gloss", Color(0.90, 0.50, 0.10)), 0.004, 20)
	k.lathe([[0.0, 0.0], [0.030, 0.0], [0.032, 0.01], [0.031, 0.10], [0.022, 0.155], [0.010, 0.175], [0.012, 0.177], [0.011, 0.195], [0.0, 0.196]], Vector3(0.44, low, z), P.m(k, &"plastic", Color(0.72, 0.09, 0.06)), 0.004, 18)
	k.lathe([[0.0, 0.0], [0.026, 0.0], [0.028, 0.01], [0.027, 0.09], [0.018, 0.13], [0.009, 0.15], [0.0, 0.17]], Vector3(0.52, low, z), P.m(k, &"plastic", Color(0.90, 0.72, 0.10)), 0.004, 18)
	for j in 4:                                                   # jam and mustard
		var x := 0.15 + j * 0.088
		k.lathe([[0.0, 0.0], [0.031, 0.0], [0.033, 0.006], [0.033, 0.060], [0.028, 0.070], [0.0, 0.070]], Vector3(x, 0.478, z), P.m(k, &"gloss", [Color(0.42, 0.05, 0.07), Color(0.66, 0.40, 0.08), Color(0.62, 0.55, 0.20), Color(0.20, 0.06, 0.12)][j]), 0.003, 18)
		k.lathe([[0.0, 0.0], [0.031, 0.0], [0.032, 0.002], [0.032, 0.014], [0.030, 0.016], [0.0, 0.016]], Vector3(x, 0.546, z), P.m(k, &"brass"), 0.001, 18)
		P.label(k, [&"label_sugar", &"label_tea", &"label_rice", &"label_oats"][j], 0.0336, 0.030, Kit.put(x, 0.496, z, 180), -45, 45)
	for j in 6: k.sphere(Vector3(0.0215, 0.027, 0.0215), Vector3(0.16 + j * 0.052, 0.832, z), P.m(k, &"plastic", Color(0.86, 0.66, 0.50) if j % 3 else Color(0.93, 0.86, 0.78)), 14)       # eggs
	P.board(k, Vector3(0.12, 0.808, z - 0.034), Vector3(0.45, 0.822, z + 0.034), P.m(k, &"plastic", Color(0.80, 0.85, 0.88)), 0.004)


static func _food(k: Kit) -> void:
	var s: Array = SHELVES
	var top: float = s[2] + 0.003
	# pot with yesterday's soup, a bowl below a plate, cheese
	k.lathe([[0.0, 0.0], [0.092, 0.0], [0.098, 0.010], [0.098, 0.105], [0.102, 0.108], [0.099, 0.112], [0.060, 0.128], [0.0, 0.134]], Vector3(-0.17, top, 0.27), P.m(k, &"gloss", Color(0.16, 0.27, 0.42)), 0.004, 32)
	k.sphere(Vector3(0.016, 0.013, 0.016), Vector3(-0.17, top + 0.143, 0.27), P.m(k, &"black_metal"), 12)
	for q: float in [-1.0, 1.0]: k.tube([Vector3(-0.17 + q * 0.097, top + 0.082, 0.245), Vector3(-0.17 + q * 0.130, top + 0.084, 0.27), Vector3(-0.17 + q * 0.097, top + 0.082, 0.295)], 0.006, P.HERE, P.m(k, &"gloss", Color(0.16, 0.27, 0.42)), true, 0, 8)
	k.lathe([[0.0, 0.0], [0.042, 0.0], [0.080, 0.045], [0.084, 0.070], [0.080, 0.070], [0.074, 0.045], [0.0, 0.006]], Vector3(0.06, top, 0.23), P.m(k, &"glazed_ceramic", Color(0.93, 0.86, 0.70)), 0.002, 28)
	k.lathe([[0.0, 0.0], [0.055, 0.0], [0.100, 0.010], [0.100, 0.013], [0.055, 0.004], [0.0, 0.004]], Vector3(0.06, top + 0.070, 0.23), P.m(k, &"porcelain"), 0.001, 28)
	k.lathe([[0.0, 0.0], [0.040, 0.0], [0.041, 0.09], [0.0, 0.09]], Vector3(0.21, top, 0.30), P.m(k, &"glazed_ceramic", Color(0.55, 0.66, 0.70)), 0.003, 24)
	# middle: cheese on a board, butter, sausage
	var mid: float = s[1] + 0.003
	k.slab(Vector3(0.26, 0.014, 0.17), 0.02, Vector3(-0.14, mid + 0.007, 0.32), P.oak(k))
	k.extrude([Vector2(0, 0), Vector2(0.12, -0.035), Vector2(0.12, 0.035)], 0.055, Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), Vector3(-0.20, mid + 0.0415, 0.33)), P.m(k, &"plastic", Color(0.93, 0.72, 0.27)), 0.002)
	k.box(Vector3(0.095, 0.045, 0.060), Kit.put(-0.05, mid + 0.0365, 0.29, 12), P.m(k, &"plastic", Color(0.95, 0.88, 0.60)), 0.004)
	k.tube([Vector3(0.05, mid + 0.024, 0.20), Vector3(0.14, mid + 0.024, 0.18), Vector3(0.25, mid + 0.024, 0.21)], [0.020, 0.024, 0.021], P.HERE, P.m(k, &"leather", Color(0.55, 0.20, 0.13)), true, 2, 14)
	P.loft(k, Vector2(0.17, 0.12), 0.02, [[-0.01, 0.0], [0.0, 0.006], [0.004, 0.060], [0.0, 0.060], [-0.004, 0.008], [-0.03, 0.006]], Vector3(0.17, mid, 0.38), P.m(k, &"glass"), 0.002, 4, true)
	for j in 5: k.sphere(0.020, Vector3(0.12 + (j % 3) * 0.045, mid + 0.027, 0.36 + (j / 3) * 0.042), P.m(k, &"gloss", Color(0.75, 0.10, 0.06)), 14)
	# below: salad, and a plate
	var low: float = s[0] + 0.003
	var r := RandomNumberGenerator.new()
	r.seed = 3
	for j in 14:
		var a := j * 2.4
		var tilt := lerpf(75.0, 12.0, j / 13.0)
		var leaf := func(u: float, v: float) -> Vector3:
			var w := (u - 0.5) * 2.0
			return Vector3(w * 0.050 * pow(sin(PI * clampf(v * 0.86 + 0.10, 0.0, 1.0)), 0.6), (1.0 - v) * 0.095, 0.026 * (1.0 - v) * (1.0 - v) - 0.010 * w * w + 0.007 * sin(w * 9.0 + j) * (1.0 - v))
		k.sheet(6, 5, leaf, Transform3D(Basis(Vector3.UP, a), Vector3(-0.18, low + 0.022, 0.29)) * Kit.put(0, 0, 0, 0, 90.0 - tilt), P.m(k, &"leaf", Color(1.0, 1.0, 0.75).lerp(Color(0.75, 0.95, 0.6), r.randf())), Vector2(0.1, 0.1))
	k.lathe([[0.0, 0.0], [0.11, 0.0], [0.125, 0.008], [0.125, 0.012], [0.0, 0.010]], Vector3(0.10, low, 0.28), P.m(k, &"porcelain"), 0.0015, 32)
	# where a cake was, the roast chicken lies now: src/goat/secrets/chicken.gd
	# in the drawers: colours behind the milky fronts
	for j in 9: k.sphere(Vector3(0.034, 0.032, 0.034), Vector3(-0.25 + (j % 5) * 0.055, 0.145 + 0.055 * (j / 5), 0.36 + 0.04 * (j % 2)), P.m(k, &"gloss", [Color(0.72, 0.13, 0.08), Color(0.48, 0.60, 0.14), Color(0.86, 0.50, 0.08)][j % 3]), 12)


static func _ice(root: Node3D, f: Transform3D, iw: float) -> void:
	var parts := _fridge_door(root, f, "FreezerDoor", SPLIT + 0.005, FH - 0.004, Vector2(0.06, 0.26))
	var l: Leaf = parts[0]
	var k: Kit = parts[1]
	k.box(Vector3(FW - 0.09, FH - SPLIT - 0.10, 0.016), Vector3(FW * 0.5, (FH - SPLIT) * 0.5, -0.060), P.m(k, &"plastic", Color(0.95, 0.96, 0.96)), 0.004)
	k.slab(Vector3(0.075, 0.004, 0.020), 0.008, Kit.put(0.13, 0.405, 0.001, 0, 90), P.m(k, &"chrome"), 0.001)          # maker's plate
	P._looks(l, k)
	var i := Kit.new()
	i.frame = f
	_hollow(i, Vector3(-iw + 0.001, SPLIT + 0.0305, WALL + 0.001), Vector3(iw - 0.001, FH - 0.0565, FD), P.m(i, &"plastic", Color(0.95, 0.97, 1.0)))
	for b: Array in [[-0.17, 0.25, 0.19, 0.09, Color(0.93, 0.55, 0.62)], [-0.16, 0.24, 0.17, 0.07, Color(0.35, 0.55, 0.30)], [0.08, 0.30, 0.16, 0.12, Color(0.25, 0.45, 0.66)], [0.22, 0.28, 0.10, 0.16, Color(0.90, 0.88, 0.80)]]:
		var y := SPLIT + 0.031 + (0.092 if b[3] == 0.07 else 0.0)
		i.box(Vector3(b[2], b[3], 0.20), Kit.put(b[0], y + b[3] * 0.5, b[1], 4.0), P.m(i, &"paper", b[4]), 0.004)
	_behind(root, l, i)
