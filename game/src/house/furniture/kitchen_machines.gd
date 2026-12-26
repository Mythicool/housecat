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
	k.box(Vector3(FW - 0.04, 0.003, 0.021), Vector3(0, 0.012, FD - 0.021), P.m(k, &"plastic", Color("888178")), 0.0006)
	for s: float in [-1.0, 1.0]:
		for z: float in [0.07, FD - 0.07]:
			var foot := Kit.put(s * (hw - 0.06), 0, z)
			k.lathe([[0.020, 0.0], [0.021, 0.003], [0.021, 0.011], [0.018, 0.014], [0.012, 0.014], [0.012, 0.046]], foot, P.dark(k), 0.0, 14)
			k.lathe([[0.012, 0.014], [0.016, 0.014], [0.016, 0.020], [0.012, 0.020]], foot, P.m(k, &"chrome"), 0.0, 6)
		var screw := Kit.put(s * 0.32, 0.028, FD - 0.0115)
		k.lathe([[0.0034, 0.0], [0.0034, 0.001], [0.0028, 0.0015], [0.0, 0.0015]], screw * P.OUT, P.m(k, &"chrome"), 0.0, 10)
		k.box(Vector3(0.004, 0.0008, 0.0002), screw * Kit.put(0, 0, 0.0015, 0, 0, s * 21), P.dark(k), 0.0)
	# Fixed steel straps terminate on the true axis of both doors. The middle pin is shared.
	for y: float in [0.050, SPLIT, FH + 0.0025]:
		var strap := Kit.put(-hw, y, FD + 0.061)
		k.slab(Vector3(0.049, 0.006, 0.113), 0.010, strap * Kit.put(0.014, 0, -0.046), P.m(k, &"chrome"), 0.001)
		k.lathe([[0.0, -0.007], [0.006, -0.007], [0.006, 0.007], [0.0, 0.007]], strap, P.m(k, &"chrome"), 0.0, 12)
		if y > FH:
			for x: float in [0.005, 0.024]:
				var bolt := strap * Kit.put(x, 0.0025, -0.083)
				k.lathe([[0.0056, 0.0], [0.0056, 0.002], [0.0046, 0.003], [0.0, 0.003]], bolt, P.m(k, &"chrome"), 0.0, 12)
				k.lathe([[0.0019, 0.0032], [0.0, 0.0032]], bolt, P.dark(k), 0.0, 6)
	# calendar and notes on the side that looks to the hall
	var side := Kit.put(hw + 0.0012, 0, 0, 90)
	var month := side * Kit.put(-0.30, 1.34, 0.004, 0, 0, 0.6)
	k.box(Vector3(0.239, 0.359, 0.005), month * Kit.put(0, 0, -0.0028), P.m(k, &"paper", Color("ece1cf")), 0.0006)
	P.card(k, &"calendar", month, Vector2.ZERO, 0.010)
	for j in 14:
		var loop := month * Kit.put((j - 6.5) * 0.016, 0.177, 0)
		k.tube([Vector3(0, 0, -0.001), Vector3(0, 0, 0.003), Vector3(0, 0.005, 0.003), Vector3(0, 0.006, -0.003), Vector3(0, 0.002, -0.003)], 0.0008, loop, P.m(k, &"chrome"), false, 0, 5)
	k.box(Vector3(0.10, 0.012, 0.010), month * Kit.put(0, 0.185, 0.0004), P.m(k, &"plastic", Color(0.75, 0.22, 0.18)), 0.003)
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
	# The ferrite button goes through the paper to meet the enamel.
	k.lathe([[0.008, -0.0027], [0.008, 0.001]], at * P.OUT, P.dark(k), 0.0, 12)
	if kind == 3:
		k.extrude([Vector2(-0.012, -0.006), Vector2(-0.007, -0.011), Vector2(0.007, -0.011), Vector2(0.012, -0.006), Vector2(0.012, 0.012), Vector2(0.005, 0.007), Vector2(-0.005, 0.007), Vector2(-0.012, 0.012)], 0.006, at * Kit.put(0, 0, 0.003), P.m(k, &"gloss", Color("4a4442")), 0.001)
		for s: float in [-1.0, 1.0]:
			k.sphere(Vector3(0.0014, 0.0018, 0.0008), at * Kit.put(s * 0.005, 0.001, 0.006), P.m(k, &"gloss", Color("f7d977")), 8)
			k.sphere(Vector3(0.0034, 0.0028, 0.0012), at * Kit.put(s * 0.0026, -0.004, 0.006), P.enamel(k), 8)
		k.sphere(Vector3(0.0017, 0.0013, 0.0011), at * Kit.put(0, -0.002, 0.0068), P.m(k, &"gloss", Color("c37773")), 8)
		return
	var c: Color = [Color("cd4e32"), Color("4378a4"), Color("efbc42"), Color.WHITE, Color("30686b"), Color("65936b")][kind]
	k.lathe([[0.008, 0.0], [0.0102, 0.0], [0.0108, 0.001], [0.0108, 0.0036], [0.010, 0.004], [0.0107, 0.0046], [0.009, 0.006], [0.006, 0.0067], [0.0, 0.0069]], at * P.OUT, P.m(k, &"gloss", c), 0.0, 16)
	if kind == 4:
		k.sphere(Vector3(0.0045, 0.0034, 0.0011), at * Kit.put(0, -0.0025, 0.0067), P.enamel(k), 10)
		for toe: float in [-1.5, -0.5, 0.5, 1.5]:
			k.sphere(Vector3(0.0012, 0.0017, 0.001), at * Kit.put(toe * 0.0035, 0.0048 - toe * toe * 0.0012, 0.0067, 0, 0, -toe * 20), P.enamel(k), 8)


## A door with a soft edge, a rubber lip and a long chrome handle. The hinge is on the left (north), so the light falls towards the table.
static func _fridge_door(root: Node3D, f: Transform3D, title: String, y0: float, y1: float, grip: Vector2) -> Array:
	var h := y1 - y0
	var t := 0.052
	var l := Leaf.hinge(root, title, f * Kit.put(-FW * 0.5, y0, FD + 0.009 + t), Vector3.UP, -122.0, 14.0 * h)
	var k := Kit.new()
	k.extrude(Kit.round_rect(FW, h, 0.032, 5), t, Vector3(FW * 0.5, h * 0.5, -t * 0.5), P.enamel(k), 0.015)
	# The double fold seals the nine-millimetre gap against the cabinet. Return the inner
	# edge to the door so the gasket also reads as a solid strip with the door open.
	var seal := Kit.put(FW * 0.5, h * 0.5, -t) * P.OUT
	P.loft(k, Vector2(FW - 0.044, h - 0.044), 0.022, [[-0.016, 0.001], [-0.016, -0.007], [-0.014, -0.009], [-0.002, -0.009], [0.0, -0.007], [-0.002, -0.0045], [0.0, -0.002], [0.0, 0.001]], seal, P.m(k, &"rubber", Color("989694")), 0.0, 4)
	P.loft(k, Vector2(FW - 0.054, h - 0.054), 0.017, [[-0.003, -0.0088], [-0.003, -0.0091], [0.0, -0.0091], [0.0, -0.0088]], seal, P.m(k, &"rubber", Color("726f69")), 0.0, 4)
	for end: float in [0.0, h]:
		var hinge := Kit.put(0, end, 0, 0, 0, 180 if end > 0.0 else 0)
		k.lathe([[0.006, -0.001], [0.009, -0.001], [0.009, 0.004], [0.008, 0.005], [0.009, 0.006], [0.009, 0.023], [0.007, 0.024], [0.0, 0.024]], hinge, P.m(k, &"chrome"), 0.0, 16)
		var tab := Kit.put(0.023, end + (-0.015 if end > 0.0 else 0.015), -0.004)
		k.slab(Vector3(0.047, 0.015, 0.020), 0.005, tab, P.m(k, &"chrome"), 0.0015)
		for screw_x: float in [0.0, 0.014]:
			k.lathe([[0.0035, 0.0], [0.003, 0.001], [0.0, 0.001]], tab * Kit.put(screw_x, 0, 0.0098) * P.OUT, P.m(k, &"chrome"), 0.0, 10)
			k.box(Vector3(0.0036, 0.0007, 0.0002), tab * Kit.put(screw_x, 0, 0.0108, 0, 0, 36), P.dark(k), 0.0)
	var x := FW - 0.052
	var height := grip.y - grip.x
	k.lathe([[0.0, 0.0], [0.007, 0.0], [0.010, 0.002], [0.010, 0.010], [0.009, 0.011], [0.010, 0.012], [0.010, height - 0.012], [0.009, height - 0.011], [0.010, height - 0.010], [0.010, height - 0.002], [0.007, height], [0.0, height]], Vector3(x, grip.x, 0.046), P.m(k, &"chrome"), 0.0, 18)
	for y: float in [grip.x + 0.035, grip.y - 0.035]:
		var post := Kit.put(x, y, 0) * P.OUT
		k.lathe([[0.016, -0.0005], [0.016, 0.0014], [0.013, 0.0014]], post, P.m(k, &"rubber", Color("655f58")), 0.0, 16)
		k.lathe([[0.015, 0.001], [0.015, 0.003], [0.014, 0.004], [0.010, 0.005], [0.008, 0.008], [0.006, 0.025], [0.007, 0.034], [0.008, 0.036], [0.008, 0.043]], post, P.m(k, &"chrome"), 0.0, 16)
		k.lathe([[0.010, -0.010], [0.011, -0.009], [0.011, 0.009], [0.010, 0.010]], Vector3(x, y, 0.046), P.m(k, &"chrome"), 0.0, 18)
		k.lathe([[0.002, 0.0105], [0.002, 0.0113], [0.0, 0.0113]], Kit.put(x, y, 0.046, 0, 0, -90), P.dark(k), 0.0, 6)
	l.solid(Vector3(FW, h, t), Vector3(FW * 0.5, h * 0.5, -t * 0.5), &"metal", Mats.color("gloss", P.CREAM))
	l.handle = Vector3(x, (grip.x + grip.y) * 0.5, 0.05)
	l.sound = &"fridge"
	l.latch = 0.9
	# Only the large forms need to shade the room when a door swings open.
	var shade := Kit.new()
	shade.box(Vector3(FW, h, t + 0.012), Vector3(FW * 0.5, h * 0.5, -0.032), P.dark(shade), 0.0)
	shade.box(Vector3(0.018, height, 0.018), Vector3(x, (grip.x + grip.y) * 0.5, 0.046), P.dark(shade), 0.0)
	for y: float in [grip.x + 0.035, grip.y - 0.035]:
		shade.box(Vector3(0.014, 0.014, 0.046), Vector3(x, y, 0.023), P.dark(shade), 0.0)
	if title == "FridgeDoor":
		for y: float in [0.10, 0.47, 0.80]:
			shade.box(Vector3(FW - 0.17, 0.008, 0.105), Vector3(FW * 0.5, y + 0.004, -0.1205), P.dark(shade), 0.0)
			shade.box(Vector3(FW - 0.17, 0.055, 0.006), Vector3(FW * 0.5, y + 0.0275, -0.175), P.dark(shade), 0.0)
			for edge: float in [0.088, FW - 0.088]:
				shade.box(Vector3(0.006, 0.055, 0.105), Vector3(edge, y + 0.0275, -0.1205), P.dark(shade), 0.0)
		for item: Array in [[0.15, 0.070, 0.24], [0.25, 0.068, 0.20], [0.25, 0.028, 0.30], [0.345, 0.064, 0.224], [0.44, 0.056, 0.169], [0.52, 0.047, 0.139]]:
			shade.box(Vector3(item[1], item[2], item[1]), Vector3(item[0], 0.108 + item[2] * 0.5, -0.120), P.dark(shade), 0.0)
		for j in 4: shade.box(Vector3(0.060, 0.084, 0.060), Vector3(0.15 + j * 0.088, 0.52, -0.12), P.dark(shade), 0.0)
	var caster := shade.build(l, "DoorShade", P.HERE, false)
	caster.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	caster.visible = false
	l.opened.connect(caster.show)
	l.shut.connect(caster.hide)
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
	for c: Array in [[&"shopping", 0.20, 0.98, -2.0, 0], [&"sticky_yellow", 0.36, 1.05, 5.0, 2], [&"sticky_pink", 0.45, 0.94, -4.0, 1], [&"polaroid", 0.30, 0.76, 3.0, 3], [&"vet", 0.47, 1.14, -1.5, 4], [&"recipe", 0.17, 0.74, 2.0, 5]]:
		var at := Kit.put(c[1], c[2], 0.0012, 0, 0, c[3])
		P.card(k, c[0], at, Vector2.ZERO, 0.009)
		var size: Vector2 = KitchenPrints.CELLS[c[0]][1]
		_magnet(k, at * Kit.put(0.004, size.y * 0.5 - 0.012, 0.0008), c[4])
	_alphabet(k)
	k.build(l, "Looks", P.HERE, false)
	# The racks, food and liner are only visible while this door is open.
	k = Kit.new()
	var h := SPLIT - 0.005 - y0
	k.box(Vector3(FW - 0.09, h - 0.09, 0.016), Vector3(FW * 0.5, h * 0.5, -0.060), P.m(k, &"plastic", Color(0.95, 0.96, 0.96)), 0.004)
	var back := -0.068
	for y: float in [0.10, 0.47, 0.80]:
		P.board(k, Vector3(0.085, y, back - 0.105), Vector3(FW - 0.085, y + 0.008, back), P.m(k, &"plastic", Color(0.95, 0.96, 0.96)), 0.002)
		P.board(k, Vector3(0.085, y, back - 0.110), Vector3(FW - 0.085, y + 0.055, back - 0.104), P.m(k, &"plastic", Color(0.95, 0.96, 0.96)), 0.002)
		for x: float in [0.085, FW - 0.091]: P.board(k, Vector3(x, y, back - 0.105), Vector3(x + 0.006, y + 0.055, back), P.m(k, &"plastic", Color(0.95, 0.96, 0.96)), 0.002)
		var trim := Color("92b0ae")
		k.box(Vector3(FW - 0.164, 0.006, 0.009), Vector3(FW * 0.5, y + 0.054, back - 0.107), P.m(k, &"plastic", trim), 0.002)
		k.box(Vector3(FW - 0.18, 0.002, 0.001), Vector3(FW * 0.5, y + 0.010, back - 0.110), P.m(k, &"plastic", Color("bccac8")), 0.0)
		for edge: float in [0.082, FW - 0.082]:
			k.box(Vector3(0.014, 0.075, 0.025), Vector3(edge, y + 0.028, back - 0.012), P.m(k, &"plastic", Color("c4d3d2")), 0.004)
			k.box(Vector3(0.012, 0.024, 0.010), Vector3(edge, y + 0.042, back - 0.025), P.m(k, &"plastic", trim), 0.001)
		l.solid(Vector3(FW - 0.17, 0.010, 0.105), Vector3(FW * 0.5, y + 0.004, back - 0.053), &"plastic")
		l.solid(Vector3(FW - 0.17, 0.055, 0.008), Vector3(FW * 0.5, y + 0.028, back - 0.107), &"plastic")
	_door_food(k, back - 0.052)
	var racks := k.build(l, "Racks", P.HERE, false)
	racks.visible = false
	l.opened.connect(racks.show)
	l.shut.connect(racks.hide)
	# inside: white lining, glass shelves, two drawers
	var i := Kit.new()
	i.frame = f
	var plastic := Color(0.93, 0.945, 0.95)
	_hollow(i, Vector3(-iw + 0.001, 0.1005, WALL + 0.001), Vector3(iw - 0.001, SPLIT - 0.0305, FD), P.m(i, &"plastic", plastic))
	# The light's lens is a separate node driven by KitchenLife. Only its socket is fixed.
	i.slab(Vector3(0.126, 0.011, 0.079), 0.019, Vector3(0.16, SPLIT - 0.0355, 0.40), P.m(i, &"plastic", Color("647b7b")), 0.002)
	i.slab(Vector3(0.113, 0.009, 0.068), 0.016, Vector3(0.16, SPLIT - 0.040, 0.40), P.m(i, &"plastic", Color("bbccca")), 0.002)
	_cold_vent(i, 1.177)
	var boards: Array[StaticBody3D] = []
	for y: float in SHELVES:
		i.box(Vector3(iw * 2.0 - 0.012, 0.005, 0.44), Vector3(0, y, 0.29), P.m(i, &"glass"), 0.0)
		P.board(i, Vector3(-iw + 0.004, y - 0.009, 0.500), Vector3(iw - 0.004, y + 0.007, 0.514), P.m(i, &"plastic", plastic), 0.003)
		# The back stop outlines the far edge where the glass disappears into white light.
		i.box(Vector3(iw * 2.0 - 0.012, 0.014, 0.011), Vector3(0, y + 0.002, 0.070), P.m(i, &"plastic", Color("a1b8b6")), 0.0015)
		i.box(Vector3(iw * 2.0 - 0.018, 0.004, 0.002), Vector3(0, y - 0.002, 0.514), P.m(i, &"plastic", Color("779694")), 0.0006)
		for s: float in [-1.0, 1.0]:
			i.box(Vector3(0.016, 0.013, 0.438), Vector3(s * (iw - 0.008), y - 0.009, 0.289), P.m(i, &"plastic", Color("b6c6c6")), 0.002)
			i.box(Vector3(0.012, 0.016, 0.014), Vector3(s * (iw - 0.007), y, 0.490), P.m(i, &"plastic", plastic), 0.0015)
		boards.append(P.solid(root, f, Vector3(-iw, y - 0.008, 0.06), Vector3(iw, y + 0.0025, 0.512), &"glass"))
	for s: float in [-1.0, 1.0]:                         # drawers for vegetables
		var cx := s * iw * 0.5
		P.loft(i, Vector2(iw - 0.016, 0.40), 0.02, [[-0.01, 0.0], [0.0, 0.004], [0.0, 0.215], [-0.004, 0.215], [-0.004, 0.006], [-0.03, 0.005]], Vector3(cx, 0.106, 0.29), P.m(i, &"glass"), 0.003, 3, true)
		P.board(i, Vector3(cx - iw * 0.5 + 0.006, 0.106, 0.489), Vector3(cx + iw * 0.5 - 0.006, 0.330, 0.506), P.m(i, &"plastic", plastic), 0.004)
		P.board(i, Vector3(cx - 0.07, 0.292, 0.505), Vector3(cx + 0.07, 0.306, 0.522), P.m(i, &"plastic", plastic), 0.004)
		for foot: float in [-0.108, 0.108]:
			i.box(Vector3(0.020, 0.009, 0.368), Vector3(cx + foot, 0.104, 0.303), P.m(i, &"plastic", Color("859795")), 0.0015)
		# Rolled grip and humidity gate with contrasting slits. Leave the top clear for the cucumber.
		i.slab(Vector3(0.154, 0.002, 0.032), 0.009, Kit.put(cx, 0.286, 0.506) * P.OUT, P.m(i, &"plastic", Color("b9c8c6")), 0.0006)
		i.box(Vector3(0.140, 0.012, 0.005), Vector3(cx, 0.291, 0.520), P.m(i, &"plastic", Color("8ca6a3")), 0.0018)
		i.box(Vector3(iw - 0.020, 0.004, 0.004), Vector3(cx, 0.320, 0.506), P.m(i, &"plastic", Color("779694")), 0.001)
		i.slab(Vector3(0.099, 0.003, 0.022), 0.008, Kit.put(cx, 0.144, 0.507) * P.OUT, P.m(i, &"plastic", Color("cad4d3")), 0.0005)
		for j in 13:
			i.box(Vector3(0.0035, 0.010, 0.001), Vector3(cx + (j - 6) * 0.0065, 0.144, 0.5085), P.m(i, &"plastic", Color("738988")), 0.0)
		var gate := cx + s * 0.017
		i.box(Vector3(0.054, 0.017, 0.004), Vector3(gate, 0.144, 0.510), P.m(i, &"plastic", plastic), 0.001)
		for j in 3:
			i.box(Vector3(0.002, 0.012, 0.002), Vector3(gate + (j - 1) * 0.004, 0.144, 0.512), P.m(i, &"plastic", Color("95a9a7")), 0.0005)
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


static func _cold_vent(k: Kit, y: float) -> void:
	var vent := Kit.put(0, y, WALL + 0.006)
	k.slab(Vector3(0.35, 0.013, 0.081), 0.019, vent * P.OUT, P.m(k, &"plastic", Color("d2dedd")), 0.003)
	for s: float in [-1.0, 1.0]:
		for j in 4:
			var a := vent * Kit.put(s * 0.078, (j - 1.5) * 0.013, 0.0066)
			k.box(Vector3(0.141, 0.006, 0.001), a, P.m(k, &"plastic", Color("627777")), 0.0004)
			k.box(Vector3(0.143, 0.003, 0.005), a * Kit.put(0, 0.002, 0.001, 0, 20), P.m(k, &"plastic", Color("adbfbe")), 0.0006)


## A few strokes from the kitchen's own hand-lettered alphabet. Bend the baseline
## around bottles, or print flat on the ends of the frozen cartons.
static func _cold_ink(k: Kit, at: Transform3D, word: String, height: float, color: Color, radius := 0.0) -> void:
	var ink := P.m(k, &"paper", color)
	var project := func(p: Vector2) -> Vector3:
		if radius == 0.0: return at * Vector3(p.x, p.y, 0.0)
		return at * Vector3(sin(p.x / radius) * radius, p.y, cos(p.x / radius) * radius)
	var cursor := -0.5 * (word.length() - 0.3)
	for letter in word:
		for path: String in KitchenPrints.GLYPHS[letter].split("|"):
			var first := true
			var a := Vector2.ZERO
			for point: String in path.split(" "):
				var xy := point.split(",")
				var b := Vector2(cursor + float(xy[0]), 0.5 - float(xy[1])) * height
				if not first:
					var cap := (b - a).normalized() * height * 0.065
					var edge := Vector2(-cap.y, cap.x)
					k.quad(project.call(a - cap + edge), project.call(b + cap + edge), project.call(b + cap - edge), project.call(a - cap - edge), ink)
				a = b
				first = false
		cursor += 1.0


static func _bottle_wrap(k: Kit, at: Transform3D, radius: float, h: float, name: String, color: Color) -> void:
	var r := radius + 0.0006
	# The paper stock has a coloured border rolled round both edges.
	k.lathe([[r, 0.0], [r, h]], at, P.m(k, &"paper", Color("f8e8c4")), 0.0, 32)
	for y: float in [0.002, h - 0.004]:
		k.lathe([[r + 0.0003, y], [r + 0.0003, y + 0.002]], at, P.m(k, &"paper", color), 0.0, 32)
	_cold_ink(k, at * Kit.put(0, h * 0.52, 0), name, minf(0.011, minf(0.43 * h, radius * 1.64 / name.length())), color, r + 0.00055)


static func _door_food(k: Kit, z: float) -> void:
	var low := 0.108
	P.carton(k, &"milk", &"milk", Vector3(0.070, 0.205, 0.070), Kit.put(0.15, low, z, 178), Color(0.93, 0.95, 0.95))
	k.extrude([Vector2(-0.035, 0), Vector2(0.035, 0), Vector2(0.002, 0.035), Vector2(0.002, 0.052), Vector2(-0.002, 0.052), Vector2(-0.002, 0.035)], 0.069, Kit.put(0.15, low + 0.205, z, 178), P.m(k, &"paper", Color(0.93, 0.95, 0.95)), 0.001)
	var fold := Kit.put(0.15, low + 0.205, z, 178)
	k.box(Vector3(0.0045, 0.004, 0.068), fold * Kit.put(0, 0.047, 0), P.m(k, &"paper", Color("44897c")), 0.0)
	var cap := fold * Kit.put(0.018, 0.018, 0, 0, 0, -46.7)
	k.lathe([[0.014, -0.001], [0.014, 0.002], [0.011, 0.003], [0.011, 0.005]], cap, P.m(k, &"plastic", Color("fff7e9")), 0.0, 16)
	k.lathe([[0.012, 0.003], [0.012, 0.005], [0.011, 0.0055], [0.012, 0.006], [0.012, 0.012], [0.011, 0.013], [0.0, 0.013]], cap, P.m(k, &"plastic", Color("3a8472")), 0.0, 16)
	var glass := [[0.0, 0.0], [0.036, 0.0], [0.038, 0.004], [0.038, 0.165], [0.030, 0.200], [0.014, 0.235], [0.013, 0.285], [0.015, 0.287], [0.015, 0.300], [0.0, 0.300]]
	k.lathe(glass, Vector3(0.25, low, z), P.m(k, &"gloss", Color(0.10, 0.17, 0.09)), 0.003, 20)                      # wine
	var wine := Kit.put(0.25, low, z, 176)
	_bottle_wrap(k, wine * Kit.put(0, 0.060, 0), 0.038, 0.078, "VIN", Color("7b2c3a"))
	k.lathe([[0.0142, 0.248], [0.0142, 0.283], [0.0156, 0.286], [0.0156, 0.299], [0.014, 0.301], [0.0, 0.301]], wine, P.m(k, &"gloss", Color("7a3041")), 0.0, 20)
	k.lathe([[0.0145, 0.252], [0.0145, 0.255]], wine, P.m(k, &"brass"), 0.0, 20)
	for j in 6:
		var grape := wine * Kit.put(0, [0.073, 0.078, 0.078, 0.083, 0.083, 0.083][j], 0, [0, -4, 4, -8, 0, 8][j])
		k.lathe([[0.0027, 0.039], [0.0, 0.039]], grape * P.OUT, P.m(k, &"paper", Color("7b2c3a")), 0.0, 9)
	k.lathe([[0.0, 0.0], [0.034, 0.0], [0.036, 0.01], [0.036, 0.16], [0.018, 0.20], [0.018, 0.215], [0.020, 0.216], [0.020, 0.238], [0.0, 0.238]], Vector3(0.345, low, z), P.m(k, &"gloss", Color(0.90, 0.50, 0.10)), 0.004, 20)
	k.lathe([[0.0, 0.0], [0.030, 0.0], [0.032, 0.01], [0.031, 0.10], [0.022, 0.155], [0.010, 0.175], [0.012, 0.177], [0.011, 0.195], [0.0, 0.196]], Vector3(0.44, low, z), P.m(k, &"plastic", Color(0.72, 0.09, 0.06)), 0.004, 18)
	k.lathe([[0.0, 0.0], [0.026, 0.0], [0.028, 0.01], [0.027, 0.09], [0.018, 0.13], [0.009, 0.15], [0.009, 0.16], [0.0, 0.16]], Vector3(0.52, low, z), P.m(k, &"plastic", Color(0.90, 0.72, 0.10)), 0.004, 18)
	_bottle_wrap(k, Kit.put(0.345, low + 0.056, z, 184), 0.036, 0.086, "JUICE", Color("ad4c20"))
	_bottle_wrap(k, Kit.put(0.44, low + 0.051, z, 173), 0.0316, 0.046, "TOMATO", Color("a32928"))
	_bottle_wrap(k, Kit.put(0.52, low + 0.051, z, 184), 0.0276, 0.037, "DIJON", Color("534635"))
	for bottle: Array in [[0.345, 0.215, 0.0218, 0.025, Color("ece5cd")], [0.44, 0.177, 0.013, 0.021, Color("80342d")], [0.52, 0.150, 0.012, 0.020, Color("b6812f")]]:
		var r: float = bottle[2]
		var h: float = bottle[3]
		k.lathe([[r * 0.8, 0], [r, 0], [r, 0.004], [r * 0.95, 0.005], [r, 0.006], [r, h - 0.002], [r - 0.002, h], [0, h]], Vector3(bottle[0], low + bottle[1], z), P.m(k, &"plastic", bottle[4]), 0.0, 18)
	for j in 4:                                                   # jam and mustard
		var x := 0.15 + j * 0.088
		k.lathe([[0.0, 0.0], [0.031, 0.0], [0.033, 0.006], [0.033, 0.060], [0.028, 0.070], [0.0, 0.070]], Vector3(x, 0.478, z), P.m(k, &"gloss", [Color(0.42, 0.05, 0.07), Color(0.66, 0.40, 0.08), Color(0.62, 0.55, 0.20), Color(0.20, 0.06, 0.12)][j]), 0.003, 18)
		k.lathe([[0.0, 0.0], [0.031, 0.0], [0.032, 0.002], [0.032, 0.014], [0.030, 0.016], [0.0, 0.016]], Vector3(x, 0.546, z), P.m(k, &"brass"), 0.001, 18)
		var jam := Kit.put(x, 0.478, z, [176, 183, 172, 187][j])
		var ink: Color = [Color("99343c"), Color("ac5622"), Color("715b1c"), Color("5f304d")][j]
		_bottle_wrap(k, jam * Kit.put(0, 0.043, 0), 0.033, 0.018, ["JAM", "HONEY", "LEMON", "PLUM"][j], ink)
		k.lathe([[0.024, 0.0845], [0.0, 0.0845]], jam, P.m(k, &"paper", Color("f8e8c4")), 0.0, 20)
		k.lathe([[0.011, 0.0848], [0.0, 0.0848]], jam, P.m(k, &"paper", ink), 0.0, 16)
		k.box(Vector3(0.009, 0.027, 0.002), jam * Kit.put(0, 0, 0, 67) * Kit.put(0.0, 0.071, 0.032), P.m(k, &"paper", ink), 0.0)
		k.box(Vector3(0.009, 0.001, 0.025), jam * Kit.put(0, 0, 0, 67) * Kit.put(0.0, 0.0844, 0.020), P.m(k, &"paper", ink), 0.0)
	var cup := Color("91b4b4")
	k.slab(Vector3(0.33, 0.005, 0.068), 0.010, Vector3(0.285, 0.8105, z), P.m(k, &"plastic", cup), 0.001)
	for j in 6:
		var nest := Kit.put(0.16 + j * 0.052, 0.813, z)
		k.lathe([[0.017, -0.0006], [0.024, 0.013], [0.024, 0.016], [0.021, 0.016], [0.011, 0.0]], nest, P.m(k, &"plastic", cup), 0.0, 14)
		var shell: Color = [Color("f3e6d1"), Color("ca986e"), Color("dbb595"), Color("ebdecb"), Color("c98d66"), Color("e2b08d")][j]
		k.lathe([[0.0, 0.0], [0.010, 0.002], [0.017, 0.009], [0.021, 0.017], [0.0215, 0.024], [0.019, 0.035], [0.014, 0.045], [0.008, 0.051], [0.0, 0.053]], nest * Kit.put(0, 0, 0, 0, sin(j) * 4, cos(j * 2.5) * 4), P.m(k, &"plastic", shell), 0.0, 18)


static func _food(k: Kit) -> void:
	var s: Array = SHELVES
	# Allow half a millimetre over the glass so the bottom faces stay clean from below.
	var top: float = s[2] + 0.003
	# pot with yesterday's soup, a bowl below a plate, cheese
	k.lathe([[0.0, 0.0], [0.092, 0.0], [0.098, 0.010], [0.098, 0.105], [0.102, 0.108], [0.099, 0.112], [0.060, 0.128], [0.0, 0.134]], Vector3(-0.17, top, 0.27), P.m(k, &"gloss", Color(0.16, 0.27, 0.42)), 0.004, 32)
	k.sphere(Vector3(0.016, 0.013, 0.016), Vector3(-0.17, top + 0.143, 0.27), P.m(k, &"black_metal"), 12)
	for q: float in [-1.0, 1.0]: k.tube([Vector3(-0.17 + q * 0.097, top + 0.082, 0.245), Vector3(-0.17 + q * 0.130, top + 0.084, 0.27), Vector3(-0.17 + q * 0.097, top + 0.082, 0.295)], 0.006, P.HERE, P.m(k, &"gloss", Color(0.16, 0.27, 0.42)), true, 0, 8)
	var pot := Kit.put(-0.17, top, 0.27)
	k.lathe([[0.098, 0.102], [0.100, 0.102], [0.102, 0.106], [0.102, 0.108], [0.100, 0.110]], pot, P.m(k, &"gloss", Color("1d2a3e")), 0.0, 32)
	k.lathe([[0.102, 0.109], [0.103, 0.110], [0.100, 0.113], [0.096, 0.114]], pot, P.m(k, &"gloss", Color("ddc392")), 0.0, 32)
	k.lathe([[0.018, 0.131], [0.018, 0.134], [0.012, 0.136], [0.009, 0.142]], pot, P.m(k, &"black_metal"), 0.0, 16)
	for side: float in [-1.0, 1.0]:
		for q: float in [-1.0, 1.0]:
			k.sphere(Vector3(0.006, 0.011, 0.011), pot * Kit.put(side * 0.096, 0.082, q * 0.023), P.m(k, &"gloss", Color("304e6a")), 10)
	k.lathe([[0.0, 0.0], [0.042, 0.0], [0.080, 0.045], [0.084, 0.070], [0.080, 0.070], [0.074, 0.045], [0.0, 0.006]], Vector3(0.06, top, 0.23), P.m(k, &"glazed_ceramic", Color(0.93, 0.86, 0.70)), 0.002, 28)
	k.lathe([[0.0, 0.0], [0.068, 0.0], [0.068, -0.004], [0.072, -0.004], [0.072, 0.0], [0.085, 0.0], [0.100, 0.007], [0.100, 0.010], [0.085, 0.004], [0.0, 0.004]], Vector3(0.06, top + 0.070, 0.23), P.m(k, &"porcelain"), 0.001, 28)
	k.lathe([[0.0, 0.0], [0.040, 0.0], [0.041, 0.09], [0.0, 0.09]], Vector3(0.21, top, 0.30), P.m(k, &"glazed_ceramic", Color(0.55, 0.66, 0.70)), 0.003, 24)
	k.lathe([[0.081, 0.053], [0.0832, 0.055], [0.084, 0.062], [0.082, 0.062]], Vector3(0.06, top, 0.23), P.m(k, &"glazed_ceramic", Color("609592")), 0.0, 28)
	var jar := Kit.put(0.21, top, 0.30, -6)
	k.lathe([[0.041, 0.081], [0.0417, 0.081], [0.0417, 0.084], [0.041, 0.084]], jar, P.m(k, &"plastic", Color("506f79")), 0.0, 24)
	k.lathe([[0.041, 0.085], [0.043, 0.086], [0.043, 0.091], [0.041, 0.093], [0.0, 0.093]], jar, P.oak(k), 0.0, 24)
	_bottle_wrap(k, jar * Kit.put(0, 0.025, 0), 0.041, 0.035, "OLIVES", Color("436559"))
	# middle: cheese on a board, butter, sausage
	var mid: float = s[1] + 0.003
	k.slab(Vector3(0.26, 0.014, 0.17), 0.02, Vector3(-0.14, mid + 0.007, 0.32), P.oak(k))
	k.extrude([Vector2(0, 0), Vector2(0.12, -0.035), Vector2(0.12, 0.035)], 0.055, Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), Vector3(-0.20, mid + 0.0415, 0.33)), P.m(k, &"plastic", Color(0.93, 0.72, 0.27)), 0.002)
	var cut := Kit.put(-0.20, mid + 0.014, 0.33, -16.26)
	for hole: Array in [[0.028, 0.030, 0.005], [0.048, 0.014, 0.004], [0.062, 0.034, 0.007], [0.097, 0.020, 0.009], [0.108, 0.041, 0.004]]:
		var radius: float = hole[2]
		k.lathe([[radius, 0.0004], [radius * 0.75, 0.0004], [0.0, 0.0004]], cut * Kit.put(hole[0], hole[1], 0) * P.OUT, P.m(k, &"plastic", Color("bc812e")), 0.0, 12)
		k.lathe([[radius * 0.77, 0.0006], [0.0, 0.0006]], cut * Kit.put(hole[0], hole[1] - radius * 0.18, 0) * P.OUT, P.m(k, &"plastic", Color("dfa339")), 0.0, 10)
	k.box(Vector3(0.004, 0.0555, 0.070), Vector3(-0.081, mid + 0.04175, 0.33), P.m(k, &"plastic", Color("c37925")), 0.001)
	var butter := Kit.put(-0.045, mid + 0.014, 0.30, -2)
	k.box(Vector3(0.056, 0.045, 0.091), butter * Kit.put(0, 0.0225, 0), P.m(k, &"plastic", Color("f9dd88")), 0.003)
	k.box(Vector3(0.058, 0.046, 0.060), butter * Kit.put(0, 0.023, -0.016), P.m(k, &"paper", Color("f8e8c4")), 0.001)
	for z: float in [-0.039, 0.008]:
		k.box(Vector3(0.0585, 0.0463, 0.003), butter * Kit.put(0, 0.0232, z), P.m(k, &"paper", Color("617b89")), 0.0)
	_cold_ink(k, butter * Kit.put(0, 0.0465, -0.016, 0, -90), "BUTTER", 0.0075, Color("425977"))
	k.tube([Vector3(0.05, mid + 0.024, 0.20), Vector3(0.14, mid + 0.024, 0.18), Vector3(0.25, mid + 0.024, 0.21)], [0.020, 0.024, 0.021], P.HERE, P.m(k, &"leather", Color(0.55, 0.20, 0.13)), true, 2, 14)
	P.loft(k, Vector2(0.17, 0.12), 0.02, [[-0.01, 0.0], [0.0, 0.006], [0.004, 0.060], [0.0, 0.060], [-0.004, 0.008], [-0.03, 0.006]], Vector3(0.17, mid, 0.38), P.m(k, &"glass"), 0.002, 4, true)
	P.loft(k, Vector2(0.178, 0.128), 0.024, [[-0.001, 0.055], [0.001, 0.056], [0.001, 0.061], [-0.005, 0.061], [-0.005, 0.059]], Vector3(0.17, mid, 0.38), P.m(k, &"plastic", Color("8fb7b0")), 0.0, 4)
	for j in 5:
		var tomato := Kit.put(0.12 + (j % 3) * 0.045, mid + 0.026, 0.36 + (j / 3) * 0.042, j * 39, sin(j) * 12, cos(j * 3.1) * 18)
		k.sphere(0.020, tomato, P.m(k, &"gloss", Color("be291b").lerp(Color("ea6725"), j * 0.14)), 16)
		for n in 5:
			var leaf := tomato * Kit.put(0, 0.0205, 0, n * 72)
			k.quad(leaf * Vector3(-0.0025, 0, 0.003), leaf.origin, leaf * Vector3(0.0025, 0, 0.003), leaf * Vector3(0.0, -0.0025, 0.010), P.m(k, &"plastic", Color("598146")))
		k.lathe([[0.0026, 0.018], [0.0016, 0.024], [0.0, 0.024]], tomato, P.m(k, &"plastic", Color("658547")), 0.0, 7)
	# below: salad, and a plate
	var low: float = s[0] + 0.003
	var salad := Kit.put(-0.18, low, 0.29)
	k.lathe([[0.0, 0.0], [0.057, 0.0], [0.058, 0.005], [0.085, 0.012], [0.098, 0.024], [0.098, 0.028], [0.094, 0.028], [0.080, 0.017], [0.048, 0.009], [0.0, 0.009]], salad, P.m(k, &"glazed_ceramic", Color("63938b")), 0.0, 28)
	k.lathe([[0.098, 0.023], [0.099, 0.024], [0.099, 0.027], [0.098, 0.028]], salad, P.m(k, &"glazed_ceramic", Color("ead6b1")), 0.0, 28)
	k.sphere(Vector3(0.030, 0.019, 0.030), salad * Kit.put(0, 0.027, 0), P.m(k, &"plastic", Color("99ac61")), 14)
	var r := RandomNumberGenerator.new()
	r.seed = 3
	for j in 14:
		var a := j * 2.4
		var tilt := lerpf(75.0, 24.0, j / 13.0) + 1.6 * sin(j * 5.4)
		var leaf := func(u: float, v: float) -> Vector3:
			var w := (u - 0.5) * 2.0
			var width: float = 0.052 * pow(sin(PI * (v * 0.92 + 0.04)), 0.60)
			var rib := (1.0 - v) * (0.095 - 0.013 * w * w + 0.003 * sin(w * 7.0 + j))
			var curl := 0.022 * (1.0 - v) * (1.0 - v) - 0.010 * w * w + 0.006 * sin(w * 9.0 + j) * (1.0 - v)
			return Vector3(w * width, rib, curl)
		k.sheet(8, 6, leaf, Transform3D(Basis(Vector3.UP, a), Vector3(-0.18, low + 0.022, 0.29)) * Kit.put(0, 0, 0, 0, 90.0 - tilt), P.m(k, &"leaf", Color(1.0, 1.0, 0.75).lerp(Color(0.75, 0.95, 0.6), r.randf())), Vector2(0.1, 0.1))
	k.lathe([[0.0, 0.0], [0.11, 0.0], [0.125, 0.008], [0.125, 0.012], [0.0, 0.010]], Vector3(0.10, low, 0.28), P.m(k, &"porcelain"), 0.0015, 32)
	# where a cake was, the roast chicken lies now: src/goat/secrets/chicken.gd
	# in the drawers: colours behind the milky fronts
	for j in 9: k.sphere(Vector3(0.034, 0.032, 0.034), Vector3(-0.25 + (j % 5) * 0.055, 0.145 + 0.055 * (j / 5), 0.36 + 0.04 * (j % 2)), P.m(k, &"gloss", [Color(0.72, 0.13, 0.08), Color(0.48, 0.60, 0.14), Color(0.86, 0.50, 0.08)][j % 3]), 12)


static func _flake(k: Kit, at: Transform3D, r: float, tint: Color) -> void:
	for j in 6:
		var branch := at * Kit.put(0, 0, 0, 0, 0, j * 60)
		for ray: Array in [[0.0, 0.0, 1.0], [0.55, -45.0, 0.37], [0.55, 45.0, 0.37]]:
			var head := branch * Kit.put(0, r * ray[0], 0, 0, 0, ray[1])
			var d: float = r * ray[2]
			k.quad(head * Vector3(-r * 0.05, d, 0), head * Vector3(r * 0.05, d, 0), head * Vector3(r * 0.05, 0, 0), head * Vector3(-r * 0.05, 0, 0), P.m(k, &"plastic", tint))


static func _ice_tray(k: Kit, at: Transform3D) -> void:
	var blue := Color("488994")
	k.slab(Vector3(0.234, 0.006, 0.094), 0.012, at * Kit.put(0, 0.003, 0), P.m(k, &"plastic", blue), 0.001)
	P.loft(k, Vector2(0.244, 0.104), 0.013, [[-0.006, 0.002], [-0.005, 0.003], [0.0, 0.030], [0.003, 0.031], [0.003, 0.034], [-0.004, 0.034], [-0.007, 0.006], [-0.014, 0.005]], at, P.m(k, &"plastic", blue), 0.0, 4)
	k.box(Vector3(0.233, 0.028, 0.0035), at * Kit.put(0, 0.019, 0), P.m(k, &"plastic", blue), 0.0008)
	for j in 4:
		k.box(Vector3(0.0035, 0.028, 0.092), at * Kit.put((j - 1.5) * 0.046, 0.019, 0), P.m(k, &"plastic", blue), 0.0008)
	for j in 10:
		if j == 9: continue
		var well := at * Kit.put((j % 5 - 2) * 0.046, 0.006, (-0.023 if j < 5 else 0.023))
		var h := 0.031 + 0.002 * cos(j * 4.1)
		var tint := Color("b9d9e2").lerp(Color("e8f4f5"), 0.5 + 0.42 * sin(j * 3.7))
		# Ice rises slightly at the mould walls and dips across the centre.
		var meniscus := h - 0.0012 + 0.0008 * sin(j * 2.4)
		P.loft(k, Vector2(0.040, 0.040), 0.009, [[-0.003, 0.0], [0.0, h - 0.006], [-0.0006, h - 0.002], [-0.002, h], [-0.0045, h + 0.0003], [-0.008, meniscus]], well, P.m(k, &"gloss", tint), 0.0, 3, true)


static func _frozen(k: Kit, iw: float) -> void:
	# A removable wire shelf clears the tallest carton by over 20 mm. Runners clip into the liner.
	var y := 1.530
	for side: float in [-1.0, 1.0]:
		k.box(Vector3(0.021, 0.015, 0.338), Vector3(side * (iw - 0.0105), y - 0.018, 0.30), P.m(k, &"plastic", Color("a8c4c4")), 0.003)
		k.box(Vector3(0.012, 0.009, 0.313), Vector3(side * (iw - 0.014), y - 0.0065, 0.30), P.m(k, &"plastic", Color("e2efee")), 0.002)
	for z: float in [0.151, 0.447]:
		k.tube([Vector3(-iw + 0.013, y - 0.007, z), Vector3(iw - 0.013, y - 0.007, z)], 0.004, P.HERE, P.m(k, &"plastic", Color("9dbecc")), false, 0, 10)
	for j in 20:
		var x := (j - 9.5) * 0.029
		k.tube([Vector3(x, y - 0.002, 0.151), Vector3(x, y - 0.002, 0.447)], 0.002, P.HERE, P.m(k, &"plastic", Color("d0dadb")), false, 0, 8)
	_ice_tray(k, Kit.put(-0.124, y, 0.385, -2))
	var tub := Kit.put(0.15, y, 0.30, -8)
	k.lathe([[0.0, 0.0], [0.075, 0.0], [0.076, 0.003], [0.076, 0.008], [0.080, 0.015], [0.080, 0.112], [0.082, 0.114], [0.082, 0.121], [0.0, 0.121]], tub, P.m(k, &"paper", Color("ebd6ab")), 0.0, 28)
	_bottle_wrap(k, tub * Kit.put(0, 0.022, 0), 0.080, 0.082, "VANILLA", Color("773e33"))
	k.lathe([[0.080, 0.111], [0.085, 0.111], [0.086, 0.114], [0.086, 0.124], [0.084, 0.127], [0.080, 0.127], [0.078, 0.125], [0.0, 0.125]], tub, P.m(k, &"plastic", Color("7c443d")), 0.0, 28)
	_flake(k, tub * Kit.put(0, 0.1254, 0, 0, -90), 0.041, Color("efdfba"))
	_cold_vent(k, 1.661)


static func _ice(root: Node3D, f: Transform3D, iw: float) -> void:
	var parts := _fridge_door(root, f, "FreezerDoor", SPLIT + 0.005, FH - 0.004, Vector2(0.06, 0.26))
	var l: Leaf = parts[0]
	var k: Kit = parts[1]
	k.box(Vector3(FW - 0.09, FH - SPLIT - 0.10, 0.016), Vector3(FW * 0.5, (FH - SPLIT) * 0.5, -0.060), P.m(k, &"plastic", Color(0.95, 0.96, 0.96)), 0.004)
	k.slab(Vector3(0.075, 0.004, 0.020), 0.008, Kit.put(0.13, 0.405, 0.001, 0, 90), P.m(k, &"chrome"), 0.001)          # maker's plate
	var badge := Kit.put(0.13, 0.405, 0.003)
	k.slab(Vector3(0.068, 0.001, 0.016), 0.006, badge * P.OUT, P.m(k, &"plastic", Color("446769")), 0.0004)
	_flake(k, badge * Kit.put(-0.022, 0, 0.0008), 0.006, Color("eadac3"))
	for j in 3:
		k.box(Vector3(0.038 - 0.007 * j, 0.001, 0.0004), badge * Kit.put(0.009, 0.003 - j * 0.003, 0.0006), P.enamel(k), 0.0)
	var liner := Kit.put(FW * 0.5, (FH - SPLIT) * 0.5, -0.068, 180)
	P.loft(k, Vector2(0.558, 0.341), 0.027, [[0.0, -0.001], [-0.004, 0.003], [-0.011, 0.003], [-0.015, -0.001]], liner * P.OUT, P.m(k, &"plastic", Color("dbe5e5")), 0.0, 5)
	for side: float in [-1.0, 1.0]:
		for j in 5:
			k.slab(Vector3(0.160, 0.005, 0.017), 0.008, liner * Kit.put(0.165 * side, (j - 2) * 0.050, 0.001) * P.OUT, P.m(k, &"plastic", Color("e1ebea")), 0.0015)
	_flake(k, liner * Kit.put(0, 0, 0.00035), 0.048, Color("80a6b7"))
	k.build(l, "Looks", P.HERE, false)
	var i := Kit.new()
	i.frame = f
	_hollow(i, Vector3(-iw + 0.001, SPLIT + 0.0305, WALL + 0.001), Vector3(iw - 0.001, FH - 0.0565, FD), P.m(i, &"plastic", Color(0.95, 0.97, 1.0)))
	_frozen(i, iw)
	for b: Array in [[-0.17, 0.25, 0.19, 0.09, Color("d97580"), "BERRIES"], [-0.16, 0.24, 0.17, 0.07, Color("64884d"), "PEAS"], [0.08, 0.30, 0.16, 0.12, Color("537a9d"), "FISH"], [0.22, 0.28, 0.10, 0.16, Color("e2d8bb"), "STOCK"]]:
		var y := SPLIT + 0.0305 + (0.090 if b[5] == "PEAS" else 0.0)
		var w: float = b[2]
		var h: float = b[3]
		var tint: Color = b[4]
		var box := Kit.put(b[0], y + h * 0.5, b[1], 4.0)
		i.box(Vector3(w, h, 0.20), box, P.m(i, &"paper", tint), 0.003)
		# Twin folded end flaps with the stock name left visible on a cream band.
		for s: float in [-1.0, 1.0]:
			var edge := s * w * 0.5
			var flap := edge - s * minf(h, w) * 0.38
			i.quad(box * Vector3(edge - 0.002 * s, -s * (0.5 * h - 0.003), 0.1002), box * Vector3(flap, -s * 0.007, 0.1002), box * Vector3(flap, s * 0.007, 0.1002), box * Vector3(edge - 0.002 * s, s * (0.5 * h - 0.003), 0.1002), P.m(i, &"paper", tint.darkened(0.15)))
		var band := box * Kit.put(0, 0, 0.1006)
		i.box(Vector3(w - 0.006, 0.035, 0.0006), band, P.m(i, &"paper", Color("f8edcd")), 0.0)
		_cold_ink(i, band * Kit.put(0, 0, 0.0007), b[5], minf(0.015, (w - 0.030) / b[5].length()), tint.darkened(0.56))
		_flake(i, box * Kit.put(w * 0.5 - 0.016, h * 0.5 - 0.012, 0.1006), 0.008, Color("fff2d5"))
	_behind(root, l, i)
