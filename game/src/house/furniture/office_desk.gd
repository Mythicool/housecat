class_name OfficeDesk
extends RefCounted
## Oak has separate planks and a rubbed front edge; the hollow pedestal opens towards the sitter.

const P := preload("res://src/house/furniture/office_parts.gd")


## The fixed desk and each sliding drawer contribute separate geometry to
## the room shadow batches. Keep the drawer boxes hollow when open.
static func _finish(k: Kit, shade: Kit, parent: Node, title: String) -> void:
	var node := k.build(parent, title)
	if Kit.keep: node.set_meta(&"kit", shade)


## A tapered leg with a shallow shoulder, a turned ferrule and a non-slip pad.
static func _leg(k: Kit, shade: Kit, z: float) -> void:
	var foot := Vector3(0.735, 0, z + signf(z) * 0.012)
	var top := Vector3(0.71, 0.727, z)
	var line := []
	for y: float in [0.022, 0.040, 0.050, 0.056, 0.067, 0.606, 0.618, 0.622, 0.630, 0.633, 0.648, 0.719]:
		line.append(foot.lerp(top, y / top.y))
	k.tube(line, [0.017, 0.018, 0.018, 0.019, 0.019, 0.024, 0.024, 0.022,
		0.022, 0.025, 0.026, 0.026], Kit.HERE, P.m(k, &"oak"), false, 0, 18)
	k.lathe([[0, 0], [0.018, 0], [0.021, 0.002], [0.021, 0.005], [0.020, 0.007], [0, 0.007]],
		foot, P.m(k, &"rubber", P.INK), 0, 18)
	k.lathe([[0.018, 0.006], [0.021, 0.006], [0.0215, 0.009], [0.0215, 0.011],
		[0.0205, 0.012], [0.020, 0.033], [0.019, 0.035], [0.019, 0.037], [0.021, 0.038],
		[0.021, 0.042], [0.019, 0.044], [0.016, 0.044]], foot, P.m(k, &"brass", Color("eddabe")), 0, 20)
	k.lathe([[0.019, 0.034], [0.020, 0.035], [0.020, 0.0365], [0.019, 0.037]],
		foot, P.m(k, &"brass", Color("8e673e")), 0, 20)
	# A cast socket at the root of the leg, and recessed screws under the plate.
	k.lathe([[0.025, 0.704], [0.028, 0.705], [0.030, 0.717], [0.032, 0.721]],
		Vector3(0.71, 0, z), P.m(k, &"brushed_metal", Color("a5a095")), 0, 18)
	k.slab(Vector3(0.080, 0.007, 0.080), 0.006, Vector3(0.71, 0.7235, z), P.m(k, &"brushed_metal"), 0.0012)
	for x: float in [0.680, 0.740]:
		_screw(k, Kit.put(x, 0.720, z + signf(z) * 0.029, 0, 180))
	if Kit.keep:
		shade.tube([foot, top], [0.02, 0.026], Kit.HERE, &"oak", false, 0, 9)


static func _screw(k: Kit, at: Transform3D) -> void:
	k.lathe([[0.005, -0.0003], [0.005, 0.001], [0.0036, 0.0022], [0, 0.0022]], at, P.m(k, &"brass"), 0, 10)
	k.box(Vector3(0.0053, 0.0004, 0.0009), at * Kit.put(0, 0.0022, 0, 24), P.m(k, &"brass", Color("473123")), 0)


## A mitred bead over a fine shadow line where the panel meets its frame.
static func _bead(k: Kit, at: Transform3D, w: float, h: float) -> void:
	var edge := [at * Vector3(-w, -h, 0), at * Vector3(w, -h, 0), at * Vector3(w, h, 0), at * Vector3(-w, h, 0)]
	k.trim([[0.006, -0.001], [0.006, 0.001], [0.004, 0.002], [0.0015, 0.002],
		[0, 0.0035], [-0.003, 0.004], [-0.005, 0.003], [-0.006, 0.0003], [-0.006, -0.001]],
		edge, at.basis.z, P.m(k, &"oak", Color("d4b491")), true, 0)
	k.trim([[-0.006, 0.0], [-0.0063, 0.0007], [-0.008, 0.0007], [-0.008, -0.0003]],
		edge, at.basis.z, P.m(k, &"oak", Color("795942")), true, 0)


## The original brass hook point sits 12 mm inboard of the headband.
## Turn the strap over at that point into a rubber-lined saddle.
static func _hook(k: Kit) -> void:
	k.box(Vector3(0.080, 0.006, 0.036), Vector3(0.761, 0.724, 0.150), P.m(k, &"brass"), 0.001)
	k.box(Vector3(0.006, 0.057, 0.024), Vector3(0.798, 0.696, 0.150), P.m(k, &"brass"), 0.002)
	for x: float in [0.735, 0.775]: _screw(k, Kit.put(x, 0.721, 0.15, 0, 180))
	var path := [Vector3(0.798, 0.671, 0.15), Vector3(0.806, 0.669, 0.15), Vector3(0.835, 0.674, 0.15),
		Vector3(0.849, 0.680, 0.15), Vector3(0.855, 0.680, 0.15), Vector3(0.856, 0.663, 0.15),
		Vector3(0.859, 0.658, 0.15), Vector3(0.875, 0.658, 0.15), Vector3(0.880, 0.662, 0.15), Vector3(0.881, 0.674, 0.15)]
	k.tube(path, 0.0038, Kit.HERE, P.m(k, &"brass"), false, 2, 9)
	k.slab(Vector3(0.020, 0.005, 0.030), 0.004, Vector3(0.867, 0.658, 0.150), P.m(k, &"brass"), 0.0008)
	k.slab(Vector3(0.017, 0.004, 0.028), 0.003, Vector3(0.867, 0.6615, 0.150), P.m(k, &"rubber", P.INK), 0.0008)


static func build(root: Node3D) -> void:
	var k := Kit.new()
	k.frame = Transform3D(Basis.IDENTITY, P.DESK)
	var shade := Kit.new()
	shade.frame = k.frame
	for i in 5:
		k.slab(Vector3(1.60, 0.033, 0.1492), 0.004, Vector3(0, 0.7435, -0.30 + i * 0.15), P.m(k, &"oak", Color(0.94 + i * 0.012, 0.94, 0.93)), 0.0015)
	# Glue joints have a shoulder underneath, closing the daylight between boards.
	for i in 4:
		k.box(Vector3(1.592, 0.022, 0.004), Vector3(0, 0.7435, -0.225 + i * 0.15), P.m(k, &"oak", Color("847059")), 0)
	Kit.solid(root, Vector3(1.60, 0.033, 0.75), k.frame * Kit.put(0, 0.7435, 0), &"wood", Mats.color(&"oak"))
	P.block(root, k, Vector3(1.46, 0.072, 0.026), Kit.put(0, 0.687, -0.31), &"oak")
	k.box(Vector3(1.024, 0.010, 0.035), Vector3(0.176, 0.722, -0.310), P.m(k, &"oak", Color("cda37b")), 0.001)
	k.box(Vector3(0.030, 0.064, 0.61), Vector3(0.705, 0.695, 0), P.m(k, &"oak"), 0.002)
	k.box(Vector3(0.43, 0.010, 0.61), Vector3(-0.55, 0.723, -0.015), P.m(k, &"oak", Color("ba997d")), 0.002)
	if Kit.keep:
		shade.box(Vector3(1.60, 0.033, 0.75), Vector3(0, 0.7435, 0), &"oak", 0)
		shade.box(Vector3(1.46, 0.076, 0.026), Vector3(0, 0.689, -0.31), &"oak", 0)
		shade.box(Vector3(0.030, 0.064, 0.61), Vector3(0.705, 0.695, 0), &"oak", 0)
		shade.box(Vector3(0.43, 0.010, 0.61), Vector3(-0.55, 0.723, -0.015), &"oak", 0)
	for z: float in [-0.30, 0.30]:
		_leg(k, shade, z)
		Kit.solid(root, Vector3(0.053, 0.727, 0.051), k.frame * Kit.put(0.722, 0.3635, z), &"wood", Mats.color(&"oak"))
	# The end frame's outer stile covers the end grain. Pins locate the rail tenons.
	for x: float in [-0.755, -0.345]:
		var side := signf(x + 0.55)
		P.block(root, k, Vector3(0.018, 0.63, 0.60), Kit.put(x, 0.405, -0.015), &"oak")
		_bead(k, Kit.put(x + side * 0.009, 0.405, -0.015, side * 90), 0.264, 0.276)
		k.box(Vector3(0.018, 0.63, 0.008), Vector3(x, 0.405, 0.289), P.m(k, &"oak", Color("cba887")), 0.001)
		if Kit.keep: shade.box(Vector3(0.018, 0.63, 0.608), Vector3(x, 0.405, -0.011), &"oak", 0)
		for z: float in [-0.265, 0.235]:
			P.block(root, k, Vector3(0.035, 0.09, 0.035), Kit.put(x, 0.045, z), &"oak")
			k.box(Vector3(0.039, 0.009, 0.039), Vector3(x, 0.083, z), P.m(k, &"oak", Color("ad835d")), 0.001)
			for y: float in [0.108, 0.697]:
				k.lathe([[0.0055, -0.001], [0.0055, 0.0005], [0, 0.0005]],
					Kit.put(x + 0.009 * side, y, z, 0, 0, -90 * side), P.m(k, &"birch", Color("b58058")), 0, 10)
			if Kit.keep: shade.box(Vector3(0.035, 0.09, 0.035), Vector3(x, 0.045, z), &"oak", 0)
	P.block(root, k, Vector3(0.392, 0.018, 0.60), Kit.put(-0.55, 0.099, -0.015), &"birch")
	k.box(Vector3(0.392, 0.018, 0.008), Vector3(-0.55, 0.099, 0.289), P.m(k, &"oak", Color("cba887")), 0.001)
	P.block(root, k, Vector3(0.392, 0.61, 0.012), Kit.put(-0.55, 0.414, -0.309), &"birch")
	if Kit.keep:
		shade.box(Vector3(0.392, 0.018, 0.60), Vector3(-0.55, 0.099, -0.015), &"oak", 0)
		shade.box(Vector3(0.392, 0.61, 0.012), Vector3(-0.55, 0.414, -0.309), &"oak", 0)
	# Rails behind the reveals stop short of each passing birch box.
	for y: float in [0.109, 0.311, 0.513, 0.715]:
		k.box(Vector3(0.392, 0.012, 0.041), Vector3(-0.55, y, 0.269), P.m(k, &"oak", Color("9e7856")), 0.001)
	for i in 3:
		for x: float in [-0.741, -0.359]:
			k.box(Vector3(0.010, 0.021, 0.50), Vector3(x, 0.166 + 0.202 * i, -0.013), P.m(k, &"brushed_metal"), 0.0007)
		_drawer(root, k.frame, i)
	# Local scuffs follow the front edge where sleeves rub the finish.
	k.box(Vector3(1.575, 0.002, 0.002), Vector3(0, 0.731, 0.374), P.m(k, &"oak", Color("bd8a69")), 0.0006)
	for i in 13:
		var x: float = [-0.272, -0.108, -0.102, -0.092, 0.038, 0.044, 0.120, 0.174, 0.186, 0.211, 0.216, 0.219, 0.513][i]
		var a := Vector3(x, 0.746 + 0.006 * sin(i * 2.0), 0.37468)
		var b := a + Vector3(0.014 + 0.009 * cos(i * 2.3), 0.002 * cos(i), 0)
		k.tube([a, b], [0.00055, 0.00007], Kit.HERE, P.m(k, &"birch", Color("e2bb91")), false, 0, 4)
	_hook(k)
	# The three floor leads from OfficeDetails._cables enter the rear plank here.
	for i in 3:
		var at := Vector3(0.060 + i * 0.071, P.TOP, -0.345)
		k.lathe([[0.013, -0.033], [0.015, 0.0], [0.015, 0.002], [0.010, 0.003], [0.009, 0.0]], at, P.m(k, &"brushed_metal"), 0.0005, 18)
		k.cylinder(0.010, 0.0015, at, P.m(k, &"rubber", P.INK), 0.0)
		k.cylinder(0.008, 0.012, at - Vector3.UP * 0.044, P.m(k, &"rubber", P.INK), 0.001)
	# The strip's wall lead ends at (3.40, 0.28, -4.95), beside the bookcase.
	k.frame = Kit.put(3.40, 0.28, -5.0)
	k.box(Vector3(0.078, 0.116, 0.009), Vector3(0, 0, 0.0045), P.m(k, &"rubber", P.CREAM), 0.003)
	for y: float in [-0.046, 0.046]:
		k.cylinder(0.003, 0.0015, Kit.put(0, y, 0.0085, 0, 90), P.m(k, &"brushed_metal"), 0.0005)
	k.box(Vector3(0.037, 0.040, 0.046), Vector3(0, 0.003, 0.031), P.m(k, &"rubber", Color("dad6c7")), 0.005)
	k.cylinder(0.006, 0.022, Vector3(0, -0.032, 0.049), P.m(k, &"rubber", P.CREAM), 0.0008)
	_finish(k, shade, root, "OakDesk")

## Turned posts, patinated rosettes and a brass grip centred on the handle.
static func _pull(k: Kit) -> void:
	for x: float in [-0.032, 0.032]:
		var face := Kit.put(x, 0.112, 0.020, 0, 90)
		k.lathe([[0.013, -0.001], [0.0135, 0.001], [0.012, 0.002], [0.0105, 0.002],
			[0.010, 0.0015], [0.0085, 0.0015], [0.008, 0.0025], [0.005, 0.003]],
			face, P.m(k, &"brass", Color("c8a579")), 0, 16)
		k.lathe([[0.007, 0.002], [0.007, 0.004], [0.0055, 0.006], [0.0037, 0.008],
			[0.0035, 0.015], [0.005, 0.018], [0.005, 0.021], [0.003, 0.024]],
			face, P.m(k, &"brass"), 0, 12)
	# An eased cap at each end protects fingers from the machined edge.
	k.lathe([[0, -0.055], [0.0045, -0.055], [0.0052, -0.054], [0.0052, -0.050],
		[0.0043, -0.049], [0.0043, -0.047], [0.005, -0.046], [0.005, -0.027],
		[0.0055, -0.024], [0.0055, 0.024], [0.005, 0.027], [0.005, 0.046],
		[0.0043, 0.047], [0.0043, 0.049], [0.0052, 0.050], [0.0052, 0.054], [0.0045, 0.055], [0, 0.055]],
		Kit.put(0, 0.112, 0.046, 0, 0, -90), P.m(k, &"brass", Color("f3e4cc")), 0, 12)


static func _drawer(root: Node3D, f: Transform3D, i: int) -> void:
	var low := 0.113 + i * 0.202
	var l := Leaf.slide(root, "DeskDrawer%d" % i, f * Kit.put(-0.55, low, 0.293), Vector3.BACK, 0.38, 2.4)
	var k := Kit.new()
	var shade := Kit.new()
	# Frame the inset field with actual rails and stiles. Keep the outer
	# dimensions and original solid intact, including the bed for the pull.
	k.extrude(Kit.round_rect(0.398, 0.194, 0.003, 2), 0.016, Vector3(0, 0.097, 0.008), P.m(k, &"oak", Color("dbbea0")), 0.0015)
	for x: float in [-0.186, 0.186]:
		k.extrude(Kit.round_rect(0.026, 0.194, 0), 0.006, Vector3(x, 0.097, 0.017), P.m(k, &"oak"), 0.001, true)
	for y: float in [0.013, 0.181]:
		k.extrude(Kit.round_rect(0.346, 0.026, 0), 0.006, Vector3(0, y, 0.017), P.m(k, &"oak"), 0.001)
	k.extrude(Kit.round_rect(0.348, 0.145, 0), 0.005, Vector3(0, 0.097, 0.0175), P.m(k, &"oak", Color("eddbc7")), 0.001)
	_bead(k, Kit.put(0, 0.097, 0.020), 0.173, 0.071)
	_pull(k)
	# Front liner closes the 7 mm reveal between the face and the drawer box.
	k.box(Vector3(0.354, 0.151, 0.008), Vector3(0, 0.093, -0.0035), P.m(k, &"birch"), 0.0007)
	k.box(Vector3(0.354, 0.010, 0.536), Vector3(0, 0.023, -0.275), P.m(k, &"birch"), 0.001)
	l.solid(Vector3(0.398, 0.194, 0.020), Vector3(0, 0.097, 0.010), &"wood", Mats.color(&"oak"))
	l.solid(Vector3(0.354, 0.010, 0.536), Vector3(0, 0.023, -0.275), &"wood", Mats.color(&"birch"))
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.010, 0.14, 0.536), Vector3(s * 0.172, 0.098, -0.275), P.m(k, &"birch"), 0.001)
		l.solid(Vector3(0.010, 0.14, 0.536), Vector3(s * 0.172, 0.098, -0.275), &"wood", Mats.color(&"birch"))
		for y: float in [0.087, 0.114, 0.141]:
			k.extrude([[0, -0.005], [0.013, -0.008], [0.013, 0.008], [0, 0.005]], 0.0008,
				Kit.put(s * 0.177, y, -0.007, 90), P.m(k, &"oak", Color("e0bd92")), 0.0002)
		k.box(Vector3(0.006, 0.014, 0.49), Vector3(s * 0.180, 0.053, -0.274), P.m(k, &"brushed_metal", Color("c0bbb5")), 0.001)
		for z: float in [-0.47, -0.264, -0.051]:
			_screw(k, Kit.put(s * 0.183, 0.053, z, 0, 0, -s * 90))
		if Kit.keep: shade.box(Vector3(0.010, 0.14, 0.536), Vector3(s * 0.172, 0.098, -0.275), &"oak", 0)
	k.box(Vector3(0.344, 0.14, 0.012), Vector3(0, 0.098, -0.537), P.m(k, &"birch"))
	l.solid(Vector3(0.344, 0.14, 0.012), Vector3(0, 0.098, -0.537), &"wood", Mats.color(&"birch"))
	if Kit.keep:
		shade.box(Vector3(0.398, 0.194, 0.020), Vector3(0, 0.097, 0.010), &"oak", 0)
		shade.box(Vector3(0.354, 0.010, 0.536), Vector3(0, 0.023, -0.275), &"oak", 0)
		shade.box(Vector3(0.344, 0.14, 0.012), Vector3(0, 0.098, -0.537), &"oak", 0)
		shade.tube([Vector3(-0.055, 0.112, 0.046), Vector3(0.055, 0.112, 0.046)], 0.005, Kit.HERE, &"oak", false, 0, 6)
	_finish(k, shade, l, "Drawer")
	l.handle = Vector3(0, 0.112, 0.046)
	l.add_to_group("desk_drawer")


## Two flat links and a tension spring between the pivot pins. The winding sits
## in front of the linkage. Its ends reach the same axles as the arms.
static func _linkage(k: Kit, a: Vector3, b: Vector3) -> void:
	var along := (b - a).normalized()
	var across := along.cross(Vector3.BACK)
	var basis := Basis(across, along, Vector3.BACK)
	for side: float in [-1.0, 1.0]:
		var center := a.lerp(b, 0.5) + across * side * 0.011
		k.box(Vector3(0.006, a.distance_to(b), 0.012), Transform3D(basis, center), P.m(k, &"black_metal", Color("a0b4aa")), 0.0015)
	var start := a + Vector3.BACK * 0.014
	var end := b + Vector3.BACK * 0.014
	var wire := [start, start.lerp(end, 0.15)]
	for i in 73:
		var t := i / 72.0
		var angle := t * TAU * 12.0
		wire.append(start.lerp(end, 0.17 + 0.34 * t) + 0.0045 * (across * cos(angle) + Vector3.BACK * sin(angle)))
	wire.append(start.lerp(end, 0.53))
	wire.append(end)
	k.tube(wire, 0.0009, Kit.HERE, P.m(k, &"brass", Color("b09b85")), false, 0, 5)


static func _pivot(k: Kit, at: Vector3) -> void:
	var axis := Transform3D(KitchenParts.OUT.basis, at)
	k.cylinder(0.0165, 0.016, axis * Kit.put(0, -0.008, 0), P.m(k, &"black_metal"), 0.001)
	for side: float in [-1.0, 1.0]:
		var cap := axis * Kit.put(0, side * 0.0075, 0, 0, 90.0 * (1.0 - side))
		k.lathe([[0,0], [0.014,0], [0.014,0.003], [0.010,0.005], [0.008,0.005], [0.008,0.008], [0,0.008]],
			cap, P.m(k, &"black_metal", Color("b1c2b4")), 0.0006, 16)
		k.cylinder(0.0055, 0.0024, cap * Kit.put(0, 0.0078, 0), P.m(k, &"brass", Color("d9c8ab")), 0.0004)
		k.box(Vector3(0.008, 0.0005, 0.0012), cap * Kit.put(0, 0.0101, 0, 35), P.m(k, &"black_metal"), 0.0)


## Called on the main thread after the room enters the tree, as add_lamp needs global positions.
static func lamp(root: Node3D) -> void:
	var n := P.node(root, "DeskLamp", Kit.put(5.52, P.TOP, -4.78))
	var k := Kit.new()
	k.lathe([[0, 0], [0.067, 0], [0.070, 0.009], [0.061, 0.018], [0.020, 0.024], [0, 0.024]], Kit.HERE, P.m(k, &"black_metal", P.GREEN), 0.002, 36)
	var brass := Color("cab597")
	k.lathe([[0.066,0.003], [0.070,0.003], [0.070,0.006], [0.067,0.006]], Kit.HERE, P.m(k, &"brass", brass), 0.0005, 32)
	k.cylinder(0.010, 0.005, Vector3(-0.029, 0.019, 0.030), P.m(k, &"brass", brass), 0.0007)
	k.tube([Vector3(-0.029, 0.023, 0.030), Vector3(-0.034, 0.034, 0.030)], [0.002, 0.0035], Kit.HERE, P.m(k, &"black_metal"), false, 2, 8)
	var pivots := [Vector3(0, 0.039, 0), Vector3(0.068, 0.239, 0), Vector3(-0.042, 0.468, 0)]
	_linkage(k, pivots[0], pivots[1])
	_linkage(k, pivots[1], pivots[2])
	for q: Vector3 in pivots: _pivot(k, q)
	k.cylinder(0.011, 0.018, Vector3(0, 0.022, 0), P.m(k, &"brass", brass), 0.001)
	k.lathe([[0.011, 0.435], [0.015,0.437], [0.015,0.443], [0.009,0.445], [0.009,0.453], [0.005,0.453]], Vector3(-0.085, 0, 0), P.m(k, &"brass", brass), 0.001, 20)
	k.tube([Vector3(-0.085, 0.449, 0), Vector3(-0.081, 0.464, 0), Vector3(-0.065, 0.468, 0), pivots[2]], 0.006, Kit.HERE, P.m(k, &"black_metal"), true, 0, 10)
	var shade := Vector3(-0.085, 0.365, 0)
	k.lathe([[0.066, 0.0], [0.071, 0.0], [0.072, 0.002], [0.070, 0.005]], shade, P.m(k, &"brass", brass), 0.0007, 32)
	k.lathe([[0.071, 0.002], [0.069, 0.011], [0.043, 0.042], [0.032, 0.064], [0.024, 0.072], [0.012, 0.073]],
		shade, P.m(k, &"black_metal", P.GREEN), 0.0015, 36)
	k.lathe([[0.012, 0.071], [0.025, 0.068], [0.030, 0.062], [0.040, 0.040], [0.065, 0.010], [0.068, 0.000]],
		shade, P.m(k, &"porcelain", P.CREAM), 0.001, 36)
	k.sphere(Vector3(0.023, 0.028, 0.023), Vector3(-0.085, 0.39, 0), P.m(k, &"porcelain", Color(1.0, 0.91, 0.71)), 16)
	k.tube([Vector3(0.03, 0.012, -0.01), Vector3(0.06, 0.004, -0.04), Vector3(0.068, 0.0022, -0.075),
		Vector3(0.052, 0.0022, -0.12), Vector3(0.026, 0.0022, -0.14), Vector3(-0.05, 0.0022, -0.15),
		Vector3(-0.37, 0.0022, -0.15), Vector3(-0.401, 0.005, -0.146), Vector3(-0.417, 0.009, -0.136),
		Vector3(-0.418, 0.0, -0.13)], 0.002, Kit.HERE, P.m(k, &"rubber", P.INK), false, 0, 7)
	k.build(n, "Anglepoise")
	Kit.solid(n, Vector3(0.14, 0.024, 0.14), Kit.put(0, 0.012, 0), &"metal", Mats.color(&"black_metal", P.GREEN))
	if World.light != null:
		World.light.add_lamp(&"desk", n, Color(1.0, 0.86, 0.65), 0.32, 3.2, Vector3(-0.085, 0.355, 0))
