class_name KitchenCabinets
extends RefCounted
## The two runs of cabinets along the north and the west wall: hollow boxes with shelves, stone, tiles, sink and tap, wall cupboards, cooker hood. The machines stand in the gaps (KitchenMachines).
## x values of the north run are those of the house. All fronts are Leafs, so everything opens.

const P := preload("res://src/house/furniture/kitchen_parts.gd")
const BACK := 0.012
const TOP := P.TOP
const FACE := P.FACE
const KICK := P.KICK
const UNDER := P.TOP - P.STONE       ## lower side of the stone
const LOW := 1.42                    ## wall cupboards: lower side, upper side, depth
const HIGH := 2.13
const SLIM := 0.31
const WALLS := [-5.946, -5.303, -4.687, -3.7125, -3.1075, -2.3025, -1.706]     ## middle of the boards between the units of the north run
const SINK := -4.20                  ## middle of the sink


# =====================================================================  lower cabinets
static func north(root: Node3D) -> void:
	var f := P.NORTH
	var k := Kit.new()
	k.frame = f
	var gi := Mats.color("painted_wood", P.SAGE)
	var gi_in := Mats.color("birch")
	var boards: Array[Array] = [[], [], [], [], [], []]             # solid boards of every unit, for P.inside
	for x: float in WALLS:
		P.board(k, Vector3(x - 0.009, KICK, BACK), Vector3(x + 0.009, UNDER, FACE - 0.001), P.m(k, &"birch"), 0.0)
		P.board(k, Vector3(x - 0.009, KICK, FACE - 0.002), Vector3(x + 0.009, UNDER, FACE), P.paint(k), 0.0)          # the painted edge that shows in the gaps between the fronts
		P.solid(root, f, Vector3(x - 0.009, KICK, 0.0), Vector3(x + 0.009, UNDER, FACE), &"wood", gi_in)
	for i in WALLS.size() - 1:
		if i == 1: continue                                                       # the dishwasher
		var a: float = WALLS[i] + 0.009
		var b: float = WALLS[i + 1] - 0.009
		P.board(k, Vector3(a, KICK, BACK), Vector3(b, KICK + 0.018, FACE - 0.001), P.m(k, &"birch"), 0.0)
		P.board(k, Vector3(a, KICK + 0.018, BACK - 0.008), Vector3(b, UNDER, BACK), P.m(k, &"birch"), 0.0)
		boards[i].append(P.solid(root, f, Vector3(a, 0.0, 0.0), Vector3(b, KICK + 0.018, FACE), &"wood", gi_in))
		P.solid(root, f, Vector3(a, KICK, 0.0), Vector3(b, UNDER, BACK), &"wood", gi_in)
		if i in [0, 4, 5]:
			var y := 0.40 if i < 5 else 0.475
			P.board(k, Vector3(a, y, BACK), Vector3(b, y + 0.018, FACE - (0.07 if i < 5 else 0.004)), P.m(k, &"birch" if i < 5 else &"oak"), 0.0012)
			boards[i].append(P.solid(root, f, Vector3(a, y, 0.0), Vector3(b, y + 0.018, FACE - 0.03), &"wood", gi_in))
	P.board(k, Vector3(-5.99, UNDER - 0.012, FACE - 0.05), Vector3(SINK - 0.41, UNDER, FACE), P.paint(k), 0.0)
	P.board(k, Vector3(SINK + 0.41, UNDER - 0.012, FACE - 0.05), Vector3(-1.665, UNDER, FACE), P.paint(k), 0.0)
	P.board(k, Vector3(-5.99, 0.0, FACE - 0.062), Vector3(-1.665, KICK, FACE - 0.050), P.paint(k), 0.001)
	# fillers at both ends and beside the sink
	for x: Array in [[-5.996, -5.949, KICK + 0.004], [-1.703, -1.664, KICK + 0.004], [-4.685, SINK - 0.401, 0.655], [SINK + 0.401, -3.715, 0.655]]:
		P.board(k, Vector3(x[0], x[2], FACE - 0.002), Vector3(x[1], UNDER - 0.003, FACE + P.THICK), P.paint(k), 0.0018)
	# the open unit at the end has a frame
	for x: float in [-2.2935, -1.7150]: P.board(k, Vector3(x - 0.0150, KICK + 0.004, FACE - 0.001), Vector3(x + 0.0150, UNDER - 0.003, FACE + P.THICK - 0.002), P.paint(k), 0.0018)
	P.board(k, Vector3(-2.279, UNDER - 0.050, FACE - 0.001), Vector3(-1.730, UNDER - 0.003, FACE + P.THICK - 0.003), P.paint(k), 0.0018)
	P.shade(root, f, Vector3(-3.70, KICK, 0.05), Vector3(-3.11, UNDER, 0.50), gi_in)                               # full of drawers
	_stone(k, root)
	_sink(k, root)
	_tiles(k)
	_inside(k)
	# fronts
	var g := 0.0015
	var row := [0.105, 0.732, 0.735, 0.885]                                                                        # doors and the row of drawers above them
	P.drawer(root, "DrawerLeft", f, _r(WALLS[0] + g, row[2], WALLS[1] - g, row[3]), FACE, P.SAGE, _cutlery)
	_wake([P.door(root, "DoorLeft", f, _r(WALLS[0] + g, row[0], WALLS[1] - g, row[1]), FACE, true, P.SAGE)], boards[0])
	_wake([P.door(root, "SinkLeft", f, _r(WALLS[2] + g, row[0], SINK - g, 0.652), FACE, true, P.SAGE),
		P.door(root, "SinkRight", f, _r(SINK + g, row[0], WALLS[3] - g, 0.652), FACE, false, P.SAGE)], boards[2])
	for i in 3:
		var y: Array = [[0.105, 0.422], [0.425, 0.732], [0.735, 0.885]][i]
		P.drawer(root, "Drawer%d" % i, f, _r(WALLS[3] + g, y[0], WALLS[4] - g, y[1]), FACE, P.SAGE, [_towels, _boxes, _cutlery][i], i == 2)
	var mid: float = (WALLS[4] + WALLS[5]) * 0.5
	P.drawer(root, "DrawerMid", f, _r(WALLS[4] + g, row[2], mid - g, row[3]), FACE, P.SAGE, _tools)
	P.drawer(root, "DrawerRight", f, _r(mid + g, row[2], WALLS[5] - g, row[3]), FACE, P.SAGE, _baking)
	var middle := P.door(root, "DoorMid", f, _r(WALLS[4] + g, row[0], mid - g, row[1]), FACE, true, P.SAGE)
	_wake([middle, P.door(root, "DoorRight", f, _r(mid + g, row[0], WALLS[5] - g, row[1]), FACE, false, P.SAGE)], boards[4])
	P.ajar(middle, 0.035)                          # it never shuts properly
	k.lod_edge = 0.0016
	P.build_boxy(k, root, "NorthRun")


static func _wake(doors: Array[Leaf], bodies: Array) -> void:
	var list: Array[StaticBody3D] = []
	list.assign(bodies)
	P.inside(doors, list)


static func _r(x0: float, y0: float, x1: float, y1: float) -> Rect2: return Rect2(x0, y0, x1 - x0, y1 - y0)


## Points are (x, distance from the wall).
static func _plate(k: Kit, points: Array) -> void:
	var o := []
	for p: Vector2 in points: o.append(Vector2(p.x, -p.y))
	k.shift = false                                   # the veins run on over the joints
	k.extrude(o, P.STONE, Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), Vector3(0, TOP - P.STONE * 0.5, 0)), P.stone(k), 0.0035)
	k.shift = true


static func _stone(k: Kit, root: Node3D) -> void:
	var a := SINK - 0.392
	var b := SINK + 0.392
	var west := -6.6 + P.DEEP
	var corner := []
	for i in 5: corner.append(Vector2(west + 0.02, P.DEEP + 0.02) + Vector2.from_angle(PI * (1.5 - i * 0.125)) * 0.02)        # the inner corner is round
	_plate(k, [Vector2(-6.6, 0), Vector2(a, 0), Vector2(a, P.DEEP)] + corner + [Vector2(west, 0.690), Vector2(-6.6, 0.690)])
	_plate(k, [Vector2(a, 0), Vector2(b, 0), Vector2(b, 0.088), Vector2(a, 0.088)])
	_drainboard(k, b, -1.663)
	_plate(k, [Vector2(-6.6, 1.300), Vector2(west, 1.300), Vector2(west, 1.490), Vector2(-6.6, 1.490)])
	var gi := Mats.color("stone_counter")
	for r: Array in [[-6.6, 0.0, a, P.DEEP], [-6.6, P.DEEP, west, 0.690], [a, 0.0, b, 0.088], [b, 0.0, -1.663, P.DEEP], [-6.6, 1.300, west, 1.490]]:
		P.solid(root, P.NORTH, Vector3(r[0], UNDER, r[1]), Vector3(r[2], TOP, r[3]), &"stone", gi)


## Eight shallow runnels in the right-hand slab. The near rack feet stay on the flats
## between the cuts. Retain the same 3.5 mm arris and world UVs as the adjoining stone.
static func _drainboard(k: Kit, left: float, right: float) -> void:
	var mat := P.stone(k)
	var edge := 0.0035
	var height := Vector3.UP * (P.STONE - edge * 2.0)
	var outer := [Vector3(left, TOP - edge, 0), Vector3(left, TOP - edge, P.DEEP),
		Vector3(right, TOP - edge, P.DEEP), Vector3(right, TOP - edge, 0)]
	var inner := [Vector3(left + edge, TOP, edge), Vector3(left + edge, TOP, P.DEEP - edge),
		Vector3(right - edge, TOP, P.DEEP - edge), Vector3(right - edge, TOP, edge)]
	for i in 4:
		var j := (i + 1) % 4
		var a: Vector3 = outer[i]
		var b: Vector3 = outer[j]
		var c: Vector3 = inner[i]
		var d: Vector3 = inner[j]
		if i != 0: k.quad(c, d, b, a, mat)
		k.quad(a, b, b - height, a - height, mat)
		k.quad(a - height, b - height, d - Vector3.UP * P.STONE, c - Vector3.UP * P.STONE, mat)
	var down := Vector3.UP * P.STONE
	k.quad(inner[0] - down, inner[1] - down, inner[2] - down, inner[3] - down, mat)

	# At the basin each cut runs out through the bevel. At the other end
	# it rises to meet the uncut stone under the tray, well short of its far feet.
	var across := [Vector2(left, edge), Vector2(left + edge, 0.0030), Vector2(left + 0.295, 0.00165),
		Vector2(left + 0.316, 0.00115), Vector2(left + 0.326, 0.0), Vector2(right - edge, 0.0)]
	var rows := [Vector2(edge, 0)]
	for i in 8:
		var centre := 0.142 + 0.045 * i
		for step in range(-3, 4):
			rows.append(Vector2(centre + step * 0.0025, [1.0, 0.87, 0.45, 0.0][absi(step)]))
	rows.append(Vector2(P.DEEP - edge, 0))
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var tris := PackedVector3Array()
	var w := across.size()
	for j in rows.size():
		var row: Vector2 = rows[j]
		for i in w:
			var p: Vector2 = across[i]
			var z := row.x
			if i == 0 and j == 0: z = 0.0
			if i == 0 and j == rows.size() - 1: z = P.DEEP
			var a := v.size()
			v.append(Vector3(p.x, TOP - (edge if i == 0 else p.y * row.y), z))
			uv.append(Vector2(p.x, z))
			if i + 1 < w and j + 1 < rows.size():
				tris.append(Vector3(a, a + 1, a + w + 1))
				tris.append(Vector3(a, a + w + 1, a + w))
	var normals := PackedVector3Array()
	var tangents := PackedVector4Array()
	for i in v.size():
		var dx := Vector3.RIGHT
		var normal := Vector3.UP
		if i % w == 0:
			dx = Vector3.UP
			normal = Vector3.LEFT
		elif i >= w and i < v.size() - w:
			normal = (v[i + w] - v[i - w]).cross(dx).normalized()
		normals.append(normal)
		tangents.append(Vector4(dx.x, dx.y, 0.0, 1.0))
	k.raw(mat, k.frame, v, normals, tangents, uv, tris)


## A sink of white fireclay with its front in the row of the cabinets, and a tap with two valves.
static func _sink(k: Kit, root: Node3D) -> void:
	var at := Vector3(SINK, 0.655, 0.354)
	# Finish on the flat at the drip landing height. Stop the inner loft before
	# its corner radii hit zero, so there are no collapsed rings under the glaze.
	var section := [[-0.012, 0.0], [0.0, 0.004], [0.0, 0.252], [-0.027, 0.254], [-0.030, 0.235],
		[-0.038, 0.050], [-0.042, 0.038], [-0.049, 0.029], [-0.059, 0.024], [-0.068, 0.022], [-0.076, 0.022]]
	P.loft(k, Vector2(0.798, 0.532), 0.016, section, at, P.m(k, &"porcelain"), 0.007, 6, true, Vector2(-0.03, 0.055))
	# Close the rounded bottom of the shell over the cupboard.
	k.slab(Vector3(0.774, 0.002, 0.508), 0.004, at + Vector3(0, 0.001, 0), P.m(k, &"porcelain"), 0.0)
	_apron(k, at)
	_overflow(k)
	_strainer(k, at + Vector3(0, 0.022, 0))
	var f := P.NORTH
	var gi := Mats.color("porcelain")
	P.solid(root, f, at + Vector3(-0.399, 0.0, -0.266), at + Vector3(0.399, 0.022, 0.266), &"ceramic", gi)
	P.solid(root, f, at + Vector3(-0.399, 0.0, 0.236), at + Vector3(0.399, 0.253, 0.266), &"ceramic", gi)
	P.solid(root, f, at + Vector3(-0.399, 0.0, -0.266), at + Vector3(0.399, 0.253, -0.236), &"ceramic")
	for s: float in [-1.0, 1.0]: P.solid(root, f, at + Vector3(minf(s * 0.369, s * 0.399), 0.0, -0.266), at + Vector3(maxf(s * 0.369, s * 0.399), 0.253, 0.266), &"ceramic")
	var z := 0.058
	_mixer(k, z)
	P.solid(root, f, Vector3(SINK - 0.012, TOP, z - 0.012), Vector3(SINK + 0.012, TOP + 0.33, z + 0.012), &"metal")
	_trap(k, at)


## Rounded beads, shoulders and flutes in a single glazed apron. Keep the samples
## at the changes in section, leaving the long straight middles inexpensive.
static func _apron(k: Kit, at: Vector3) -> void:
	var count := 19
	var sections := [
		Vector3(0.244, 0.265, 0), Vector3(0.239, 0.269, 0), Vector3(0.236, 0.270, 0),
		Vector3(0.233, 0.269, 0), Vector3(0.229, 0.267, 0), Vector3(0.224, 0.267, 0.0015),
		Vector3(0.217, 0.267, 0.005), Vector3(0.205, 0.267, 0.0063),
		Vector3(0.048, 0.267, 0.0063), Vector3(0.036, 0.267, 0.005),
		Vector3(0.029, 0.267, 0.0015), Vector3(0.024, 0.267, 0), Vector3(0.020, 0.269, 0),
		Vector3(0.017, 0.2695, 0), Vector3(0.013, 0.2685, 0), Vector3(0.009, 0.265, 0)]
	var flutes := func(u: float, v: float) -> Vector3:
		var p: Vector3 = sections[roundi(v * (sections.size() - 1))]
		var side := smoothstep(0.0, 0.016, minf(u, 1.0 - u))
		var crest := pow(absf(sin(PI * count * u)), 0.76)
		return Vector3((u - 0.5) * 0.754, p.x, lerpf(0.265, p.y + crest * p.z, side))
	k.sheet(count * 6, sections.size() - 1, flutes, at, P.m(k, &"porcelain"), Vector2(0.754, 0.235))


## Follow the slight slope of the inner back wall, clear of the drip line.
static func _overflow(k: Kit) -> void:
	var face := Kit.put(SINK, 0.839, 0.1202, 0, -2.48)
	k.lathe([[0.022,-0.001], [0.022,0.0006], [0.020,0.0025], [0.016,0.0034],
		[0.015,0.0028], [0.015,0.00015]], face * P.OUT, P.m(k, &"chrome"), 0.0, 24)
	k.lathe([[0.016,0.0004], [0,0.0004]], face * P.OUT, P.dark(k), 0.0, 20)
	for i in range(-2, 3):
		var x := i * 0.0056
		var span := sqrt(0.0158 * 0.0158 - x * x)
		k.box(Vector3(0.0024, 2.0 * span, 0.0014), face * Kit.put(x, 0, 0.0018), P.m(k, &"brushed_metal"), 0.0)


## A lift-out basket on a rubber seat, with gaps between the stamped radial webs.
static func _strainer(k: Kit, at: Vector3) -> void:
	k.lathe([[0.044,-0.001], [0.044,0.00075], [0.040,0.00075]], at, P.dark(k), 0.0, 40)
	k.lathe([[0.043,0.0006], [0.042,0.0018], [0.037,0.0026], [0.033,0.0027], [0.031,0.0018],
		[0.0305,0.0005]], at, P.m(k, &"chrome"), 0.0, 40)
	k.lathe([[0.031,0.00065], [0,0.00065]], at, P.dark(k), 0.0, 32)
	k.lathe([[0.0297,0.00055], [0.0297,0.0021], [0.0285,0.0029], [0.027,0.0029], [0.0265,0.0024],
		[0.0265,0.0011]], at, P.m(k, &"brushed_metal"), 0.0, 36)
	for i in 16:
		var turn := Transform3D(Basis(Vector3.UP, TAU * i / 16.0), at)
		var a := turn * Vector3(-0.0017, 0.0022, 0.0118)
		var b := turn * Vector3(0.0017, 0.0022, 0.0118)
		var c := turn * Vector3(0.0031, 0.0022, 0.027)
		var d := turn * Vector3(-0.0031, 0.0022, 0.027)
		var drop := Vector3.DOWN * 0.0011
		var steel := P.m(k, &"brushed_metal")
		k.quad(a, b, c, d, steel)
		k.quad(a, d, d + drop, a + drop, steel)
		k.quad(c, b, b + drop, c + drop, steel)
	k.lathe([[0.0127,0.00055], [0.0127,0.0023], [0.0115,0.0028], [0.005,0.0028],
		[0.004,0.0037], [0.004,0.0072], [0.007,0.0087], [0.007,0.010], [0.006,0.0108], [0,0.011]],
		at, P.m(k, &"chrome"), 0.0, 24)
	k.box(Vector3(0.007, 0.0004, 0.00095), Transform3D(Basis(Vector3.UP, 0.48), at + Vector3.UP * 0.01095), P.dark(k), 0.0)


## Brass bridge with separate compression fittings and a swivelling swan neck.
static func _mixer(k: Kit, z: float) -> void:
	var hub := Vector3(SINK, TOP, z)
	var hex := []
	for i in 6: hex.append(Vector2.from_angle(TAU * i / 6.0) * 0.0147)
	for s: float in [-1.0, 1.0]:
		var post := hub + Vector3(s * 0.095, 0, 0)
		_valve(k, post, s < 0.0)
		var along := Kit.put(SINK, TOP + 0.067, z, 0, 0, -90.0 * s)
		k.lathe([[0.012,0.011], [0.012,0.020], [0.010,0.022], [0.010,0.061], [0.012,0.063],
			[0.012,0.077], [0.013,0.078], [0.013,0.087]], along, P.brass(k), 0.0, 14)
		k.extrude(hex, 0.010, Kit.put(SINK + s * 0.070, TOP + 0.067, z, 90), P.brass(k), 0.00085)
	k.lathe([[0,0.050], [0.013,0.050], [0.015,0.051], [0.015,0.053], [0.0175,0.055],
		[0.0175,0.080], [0.016,0.083], [0.014,0.084], [0.014,0.092], [0.012,0.094],
		[0.012,0.098], [0.014,0.099], [0.014,0.103], [0.011,0.105]], hub, P.brass(k), 0.0, 22)
	k.lathe([[0.0119,0.0949], [0.0123,0.095], [0.0123,0.097], [0.0119,0.0971]], hub, P.dark(k), 0.0, 20)
	k.tube([Vector3(0, 0.100, 0), Vector3(0, 0.210, 0), Vector3(0, 0.295, 0.012),
		Vector3(0, 0.343, 0.065), Vector3(0, 0.348, 0.120), Vector3(0, 0.315, 0.172),
		Vector3(0, 0.265, 0.191), Vector3(0, 0.229, 0.192)],
		[0.0118, 0.0112, 0.0112, 0.0110, 0.0108, 0.0106, 0.0106, 0.0112], hub, P.brass(k), true, 0, 20)
	_aerator(k, hub + Vector3(0, 0.212, 0.192))


static func _valve(k: Kit, post: Vector3, hot: bool) -> void:
	# Black gasket, bell-shaped foot, bonnet and spindle. Both feet clear the stone arris.
	k.lathe([[0.024,0], [0.024,0.0014], [0.022,0.0014]], post, P.dark(k), 0.0, 24)
	k.lathe([[0.023,0.001], [0.024,0.002], [0.024,0.004], [0.023,0.005], [0.020,0.005],
		[0.0195,0.0065], [0.015,0.010], [0.013,0.014], [0.014,0.015], [0.014,0.017],
		[0.012,0.018], [0.012,0.050], [0.014,0.052], [0.014,0.054], [0.0165,0.058],
		[0.0165,0.076], [0.015,0.079], [0.011,0.083], [0.011,0.086], [0.008,0.087],
		[0.008,0.097], [0.011,0.099], [0.012,0.101], [0.012,0.111], [0.011,0.113],
		[0.010,0.114], [0.008,0.114]], post, P.brass(k), 0.0, 22)
	k.lathe([[0.0078,0.0879], [0.0083,0.088], [0.0083,0.0893], [0.0078,0.0894]], post, P.dark(k), 0.0, 16)
	for i in 4:
		var arm := Kit.put(post.x, post.y + 0.104, post.z, -20 + i * 90, 0, -90)
		k.lathe([[0.0038,0.010], [0.0038,0.015], [0.005,0.016], [0.005,0.0175],
			[0.0031,0.018], [0.0031,0.031], [0.0043,0.032], [0.0038,0.034], [0,0.035]],
			arm, P.brass(k), 0.0, 10)
		k.lathe([[0.003,0.0172], [0.0047,0.0175], [0.0051,0.019], [0.0057,0.028],
			[0.0053,0.030], [0.004,0.0315], [0.0027,0.0315]], arm, P.m(k, &"porcelain", P.CREAM), 0.0, 10)
	_index_button(k, post, hot)


## Fired enamel on white ceramic, readable even without the red and blue rims.
static func _index_button(k: Kit, post: Vector3, hot: bool) -> void:
	k.lathe([[0.009,0.1136], [0.009,0.1146], [0.0084,0.1153], [0.0077,0.1156], [0,0.1156]],
		post, P.m(k, &"porcelain"), 0.0, 24)
	var ink := P.m(k, &"gloss", Color(0.66, 0.14, 0.085) if hot else Color(0.10, 0.29, 0.56))
	k.lathe([[0.007,0.1157], [0.00635,0.1157]], post, ink, 0.0, 24)
	var centre := post + Vector3.UP * 0.1157
	if hot:
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(0.0014, 0.00018, 0.0076), centre + Vector3(s * 0.0023, 0, 0), ink, 0.0)
		k.box(Vector3(0.0032, 0.00018, 0.0012), centre, ink, 0.0)
	else:
		for i in 14:
			var angle := deg_to_rad(42.0 + i * 276.0 / 14.0)
			var a := Vector3(cos(angle), 0, sin(angle)) - Vector3.RIGHT * 0.075
			var next := angle + deg_to_rad(276.0 / 14.0)
			var b := Vector3(cos(next), 0, sin(next)) - Vector3.RIGHT * 0.075
			k.quad(centre + a * 0.0026, centre + a * 0.004, centre + b * 0.004, centre + b * 0.0026, ink)


## Keep the underside at KitchenLife.SPOUT. A recessed screen sits inside the bezel
## and above the droplet, with its two sets of threads at slightly different depths.
static func _aerator(k: Kit, mouth: Vector3) -> void:
	k.lathe([[0.0085,0.0017], [0.0085,0.0006], [0.0092,0], [0.0132,0], [0.014,0.0008],
		[0.014,0.004], [0.013,0.005], [0.013,0.014], [0.012,0.015], [0.012,0.017],
		[0.014,0.018], [0.014,0.020], [0.012,0.022], [0.010,0.022]], mouth, P.brass(k), 0.0, 26)
	k.lathe([[0.012,0.0148], [0.0127,0.015], [0.0127,0.017], [0.012,0.0172]], mouth, P.dark(k), 0.0, 20)
	# Capture the edge of the wire cloth in a dark return on the inside of the brass lip.
	k.lathe([[0,0.00058], [0.00835,0.00058], [0.00835,0.00004], [0.00905,0.00004],
		[0.00935,0.00035]], mouth, P.dark(k), 0.0, 26)
	for s: float in [-1.0, 1.0]:
		var direction := Vector3(s, 0, 1).normalized()
		var across := Vector3(-1, 0, s).normalized()
		var edge := across * 0.00014
		var mat := P.m(k, &"brushed_metal", Color(0.48, 0.47, 0.43))
		for i in range(-6, 7):
			var offset := i * 0.0013
			var centre := mouth + across * offset + Vector3.UP * (0.00022 + 0.00011 * s)
			var reach := direction * sqrt(0.0087 * 0.0087 - offset * offset)
			k.quad(centre - reach + edge, centre + reach + edge, centre + reach - edge, centre - reach - edge, mat)


## The waste stack meets the underside of the bowl and runs into the cabinet back.
## Keep the original trap low point, 75 mm offset and 42 mm pipe diameter.
static func _trap(k: Kit, at: Vector3) -> void:
	var white := Color(0.86, 0.86, 0.84)
	k.lathe([[0.045,-0.004], [0.048,-0.003], [0.048,0.0003]], at, P.dark(k), 0.0, 24)
	k.lathe([[0.020,-0.043], [0.025,-0.042], [0.025,-0.035], [0.038,-0.027],
		[0.040,-0.024], [0.040,-0.009], [0.046,-0.007], [0.046,-0.002]], at, P.m(k, &"brushed_metal"), 0.0, 24)
	var path := [Vector3(0, -0.037, 0)]
	for i in 13:
		var angle := i * PI / 12.0
		path.append(Vector3(0.0375 * (1.0 - cos(angle)), -0.1775 - 0.0375 * sin(angle), 0))
	for i in range(1, 7):
		var angle := i * PI / 12.0
		path.append(Vector3(0.075, -0.1775 + 0.0475 * sin(angle), 0.0475 * (cos(angle) - 1.0)))
	path.append(Vector3(0.075, -0.13, BACK - at.z - 0.001))
	k.tube(path, 0.021, at, P.m(k, &"plastic", white), false, 0, 16)
	var end := Kit.put(at.x + 0.075, at.y - 0.13, BACK) * P.OUT
	k.lathe([[0.039,0], [0.039,0.003], [0.034,0.007], [0.028,0.008], [0.026,0.019],
		[0.020,0.019]], end, P.m(k, &"plastic", white), 0.0, 16)
	for joint: Transform3D in [Kit.put(0, -0.082, 0), Kit.put(0.075, -0.13, -0.15) * P.OUT]:
		var ring := Transform3D(Basis.IDENTITY, at) * joint
		k.lathe([[0.020,-0.015], [0.024,-0.015], [0.024,-0.012], [0.028,-0.010],
			[0.028,0.010], [0.026,0.012], [0.023,0.012], [0.023,0.015], [0.020,0.015]],
			ring, P.m(k, &"plastic", Color(0.77, 0.77, 0.75)), 0.0, 16)
		for i in 12:
			var rib := ring * Kit.put(0, 0, 0, 30.0 * i) * Kit.put(0, 0, 0.028)
			k.box(Vector3(0.004, 0.017, 0.003), rib, P.m(k, &"plastic", white), 0.0)
	for s: float in [-1.0, 1.0]: _feed(k, s)


## Separate angle stops behind the trap. The feed lines rise behind the shell
## in the narrow space between it and the birch back, directly to the two valve feet.
static func _feed(k: Kit, s: float) -> void:
	var wall := Kit.put(SINK + 0.168 * s, 0.443, BACK) * P.OUT
	k.lathe([[0.030,0], [0.030,0.002], [0.023,0.006], [0.013,0.007], [0.011,0.012],
		[0.011,0.028], [0.014,0.030], [0.014,0.053], [0.009,0.058], [0.009,0.067]],
		wall, P.m(k, &"chrome"), 0.0, 14)
	var stop := Vector3(SINK + 0.168 * s, 0.443, 0.054)
	var top := Vector3(SINK + 0.095 * s, UNDER, 0.058)
	k.tube([stop + Vector3.UP * 0.023, stop + Vector3.UP * 0.065,
		Vector3(SINK + 0.119 * s, 0.595, 0.054), top - Vector3.UP * 0.18, top],
		0.0068, P.HERE, P.m(k, &"brushed_metal"), true, 0, 8)
	k.lathe([[0.010,0.007], [0.010,0.014], [0.013,0.016], [0.013,0.028],
		[0.008,0.030], [0.008,0.038], [0.006,0.038]], stop, P.brass(k), 0.0, 8)
	k.lathe([[0.006,-0.028], [0.011,-0.026], [0.011,-0.010], [0.015,-0.007], [0.015,0]],
		top, P.brass(k), 0.0, 8)
	var handle := Kit.put(stop.x, stop.y, 0.08, 0, 0, 12.0 * s)
	k.box(Vector3(0.052, 0.011, 0.007), handle, P.m(k, &"plastic", P.CREAM), 0.001)
	var tint := Color(0.68, 0.15, 0.10) if s < 0.0 else Color(0.12, 0.32, 0.59)
	k.lathe([[0.007,0.064], [0.007,0.073], [0.006,0.074], [0,0.074]], wall, P.m(k, &"gloss", tint), 0.0, 12)


## White tiles between the stone and the cupboards. The pattern runs on around the corner.
static func _tiles(k: Kit) -> void:
	var z := 0.009
	var north := func(x0: float, y0: float, x1: float, y1: float) -> void:
		k.quad(Vector3(x0, y1, z), Vector3(x1, y1, z), Vector3(x1, y0, z), Vector3(x0, y0, z), P.m(k, &"subway_tile"), Vector2(x0 + 6.6, 1.0 + TOP - y1))
	north.call(-6.6, TOP, -5.31, LOW + 0.005)
	north.call(-5.31, TOP, -3.09, 1.034)
	north.call(-3.09, TOP, -1.662, LOW + 0.005)
	for x: float in [-5.31, -3.09]: P.board(k, Vector3(x - 0.004, 1.034, 0), Vector3(x + 0.004, LOW, z + 0.0015), P.white(k), 0.001)
	var home := k.frame
	k.frame = P.WEST
	k.quad(Vector3(-0.035, LOW + 0.005, z), Vector3(1.455, LOW + 0.005, z), Vector3(1.455, TOP, z), Vector3(-0.035, TOP, z), P.m(k, &"subway_tile"), Vector2(-1.49, 1.0 + TOP - LOW - 0.005))
	k.quad(Vector3(0.11, 1.64, z), Vector3(0.81, 1.64, z), Vector3(0.81, LOW + 0.005, z), Vector3(0.11, LOW + 0.005, z), P.m(k, &"subway_tile"), Vector2(-1.345, 1.0 + TOP - 1.64))
	P.board(k, Vector3(-0.039, TOP, 0), Vector3(-0.030, LOW + 0.012, z + 0.002), P.white(k), 0.001)
	P.board(k, Vector3(-0.035, LOW + 0.004, 0), Vector3(0.113, LOW + 0.012, z + 0.002), P.white(k), 0.001)
	k.frame = home


## The narrow unit beside the stove, its side towards the table, and the filler in the corner.
static func west(root: Node3D) -> void:
	var f := P.WEST
	var k := Kit.new()
	k.frame = f
	var gi := Mats.color("painted_wood", P.SAGE)
	P.board(k, Vector3(0.0, 0.0, 0.004), Vector3(0.018, UNDER, FACE), P.paint(k), 0.0)
	P.board(k, Vector3(0.139, KICK, 0.004), Vector3(0.157, UNDER, FACE), P.paint(k), 0.0)
	P.board(k, Vector3(0.018, KICK, 0.004), Vector3(0.139, KICK + 0.018, FACE), P.paint(k), 0.0)
	P.board(k, Vector3(0.0, 0.0, FACE - 0.062), Vector3(0.157, KICK, FACE - 0.050), P.paint(k), 0.001)
	P.board(k, Vector3(0.766, KICK + 0.004, FACE - 0.03), Vector3(0.849, UNDER - 0.003, FACE + P.THICK), P.paint(k), 0.0018)
	P.board(k, Vector3(0.766, 0.0, FACE - 0.062), Vector3(0.91, KICK, FACE - 0.050), P.paint(k), 0.001)
	k.frame = f * Kit.put(0, 0, 0, -90)
	P.front(k, 0.006, KICK - 0.096, FACE + P.THICK - 0.006, UNDER - 0.007, 0.0, P.paint(k))
	P.solid(root, f, Vector3(-0.02, 0.0, 0.0), Vector3(0.018, UNDER, FACE + 0.01), &"wood", gi)
	P.solid(root, f, Vector3(0.139, 0.0, 0.0), Vector3(0.157, UNDER, FACE), &"wood")
	P.solid(root, f, Vector3(0.018, 0.0, 0.0), Vector3(0.139, KICK + 0.018, FACE), &"wood", gi)
	P.solid(root, f, Vector3(0.766, 0.0, 0.0), Vector3(1.455, UNDER, FACE + P.THICK), &"wood", gi)
	# a rack that pulls out, with bottles and trays
	var l := P.drawer(root, "TrayRack", f, _r(0.0015, 0.105, 0.1555, 0.885), FACE, P.SAGE, func(d: Kit, _b: AABB) -> void:
		for z: float in [-0.10, -0.19]: d.lathe([[0.0, 0.0], [0.031, 0.0], [0.033, 0.01], [0.033, 0.17], [0.012, 0.215], [0.012, 0.25], [0.0, 0.25]], Vector3(0, 0.034, z), P.m(d, &"gloss", Color(0.24, 0.30, 0.13)), 0.004, 18)
		for i in 3: d.box(Vector3(0.004, 0.30, 0.16 + 0.02 * i), Vector3(-0.025 + 0.022 * i, 0.185, -0.35), P.m(d, &"brushed_metal"), 0.001), false)
	l.sound = &"drawer"
	k.lod_edge = 0.0016
	P.build_boxy(k, root, "WestRun")


# =====================================================================  wall cupboards
static func wall_units(root: Node3D) -> void:
	var k := Kit.new()
	var gi := Mats.color("painted_wood", P.WHITE)
	k.frame = P.NORTH
	var left := _box(k, root, P.NORTH, -6.6, -5.345, [-5.808], P.WHITE, gi)
	var right := _box(k, root, P.NORTH, -3.055, -1.664, [-2.6035, -2.153], P.WHITE, gi, 2, 1)
	k.frame = P.WEST
	var west_side := _box(k, root, P.WEST, 0.800, 1.455, [], P.WHITE, gi)
	# crown along the upper edge. Behind it is a low rim, so a cat on top is half hidden
	k.frame = P.HERE
	var profile := [[0.0, 0.0], [0.004, 0.0], [0.010, 0.012], [0.026, 0.030], [0.034, 0.036], [0.034, 0.050], [0.016, 0.050], [0.012, 0.006], [0.0, 0.006]]
	var z := -5.0 + SLIM + P.THICK - 0.004
	var x := -6.6 + SLIM + P.THICK - 0.004
	var y := HIGH - 0.008
	k.trim(profile, [Vector3(x, y, -4.345), Vector3(x, y, z), Vector3(-5.343, y, z), Vector3(-5.343, y, -4.998)], Vector3.UP, P.white(k))
	k.trim(profile, [Vector3(-3.057, y, -4.998), Vector3(-3.057, y, z), Vector3(-1.664, y, z)], Vector3.UP, P.white(k))
	_hood_return(k)
	_crockery(k)
	var g := 0.0015
	var lo := LOW - 0.002
	var hi := HIGH - 0.004
	_wake([P.door(root, "CupboardCorner", P.NORTH, _r(-6.262, lo, -5.808 - g, hi), SLIM, true, P.WHITE)], left[0])
	_wake([P.door(root, "CupboardGlass", P.NORTH, _r(-5.808 + g, lo, -5.347, hi), SLIM, false, P.WHITE, _glass_front.bind(_r(-5.808 + g, lo, -5.347, hi)))], left[1])
	_wake([P.door(root, "CupboardWest", P.WEST, _r(0.802, lo, 1.120, hi), SLIM, true, P.WHITE)], west_side[0])
	_wake([P.door(root, "CupboardMugs", P.NORTH, _r(-3.053, lo, -2.6035 - g, hi), SLIM, true, P.WHITE)], right[0])
	var treats := P.door(root, "CupboardTreats", P.NORTH, _r(-2.6035 + g, lo, -2.153 - g, hi), SLIM, false, P.WHITE)
	treats.set_meta("treats", true)
	treats.add_to_group("treat_cupboard")
	treats.latch = 0.9
	_wake([treats], right[1])
	k.lod_edge = 0.0016
	P.build_boxy(k, root, "WallUnits")


## A hollow box with two shelves inside, open at the front. walls: x of the boards between the doors. open: the last field (counted from here) has oak shelves and no door.
## roomy: this field has only one shelf, so a cat can sit in it. Returns the solid shelves of every field.
static func _box(k: Kit, root: Node3D, f: Transform3D, a: float, b: float, walls: Array, color: Color, gi: Color, open := -1, roomy := -1) -> Array[Array]:
	var fields: Array[Array] = []
	var list := [a + 0.009] + walls + [b - 0.009]
	for x: float in list:
		P.board(k, Vector3(x - 0.009, LOW, 0.002), Vector3(x + 0.009, HIGH, SLIM), P.m(k, &"painted_wood", color), 0.001)
		P.solid(root, f, Vector3(x - 0.009, LOW, 0.0), Vector3(x + 0.009, HIGH, SLIM), &"wood", gi)
	for i in list.size() - 1:
		var x0: float = list[i] + 0.009
		var x1: float = list[i + 1] - 0.009
		fields.append([])
		for y: float in ([LOW, LOW + 0.365] if i == roomy else [LOW, LOW + 0.232, LOW + 0.464]):
			var deep := SLIM - (0.0 if y == LOW else 0.025)
			var oak := i == open and y > LOW
			P.board(k, Vector3(x0, y, 0.004), Vector3(x1, y + (0.024 if oak else 0.018), deep), P.oak(k) if oak else P.m(k, &"painted_wood", color), 0.0015)
			fields[i].append(P.solid(root, f, Vector3(x0, y, 0.0), Vector3(x1, y + (0.024 if oak else 0.018), deep), &"wood", gi))
	P.board(k, Vector3(a, LOW, 0.0), Vector3(b, HIGH, 0.004), P.m(k, &"painted_wood", color), 0.0)
	P.board(k, Vector3(a, HIGH - 0.018, 0.004), Vector3(b, HIGH, SLIM), P.m(k, &"painted_wood", color), 0.001)
	P.solid(root, f, Vector3(a, HIGH - 0.018, 0.0), Vector3(b, HIGH, SLIM + P.THICK), &"wood", gi)
	return fields


## A door with six small panes.
static func _glass_front(k: Kit, r: Rect2) -> void:
	var z := SLIM
	var w := P.RAIL
	k.trim([[0.0, 0.0], [0.0, P.THICK], [-w, P.THICK], [-w, 0.0]], [Vector3(r.position.x, r.position.y, z), Vector3(r.end.x, r.position.y, z), Vector3(r.end.x, r.end.y, z), Vector3(r.position.x, r.end.y, z)], Vector3.BACK, P.white(k), true, 0.0018)
	var c := Vector3(r.get_center().x, r.get_center().y, z + 0.010)
	var iw := r.size.x - w * 2.0
	var ih := r.size.y - w * 2.0
	k.box(Vector3(0.018, ih + 0.004, 0.016), c, P.white(k), 0.003)
	for s: float in [-1.0, 1.0]: k.box(Vector3(iw + 0.004, 0.018, 0.0156), c + Vector3(0, s * ih / 6.0, 0), P.white(k), 0.003)
	k.quad(c + Vector3(-iw * 0.5, ih * 0.5, 0), c + Vector3(iw * 0.5, ih * 0.5, 0), c + Vector3(iw * 0.5, -ih * 0.5, 0), c + Vector3(-iw * 0.5, -ih * 0.5, 0), P.m(k, &"glass"))
	P.knob(k, Vector3(r.position.x + w * 0.5, r.position.y + 0.075, z + P.THICK))


## A painted return covers the joint with the tiles. Its fasteners stay behind both
## swinging fronts, tucked into the underside of the wall unit beside the cooker.
static func _hood_return(k: Kit) -> void:
	var corner := [Vector3(-6.59, LOW, -4.347), Vector3(-6.59, LOW, -4.99), Vector3(-5.347, LOW, -4.99)]
	k.trim([[-0.003, -0.019], [0.009, -0.019], [0.012, -0.016], [0.012, -0.010],
			[0.019, -0.006], [0.021, 0.001], [-0.003, 0.001]], corner, Vector3.UP, P.white(k), false, 0.0014)
	for x: float in [0.833, 1.115]:
		var tab := P.WEST * Kit.put(x, LOW, 0.062)
		k.slab(Vector3(0.024, 0.003, 0.076), 0.006, tab * Kit.put(0, -0.001, 0), P.m(k, &"painted_wood", Color("dbd8ce")), 0.0007)
		for s: float in [-1.0, 1.0]:
			var fixing := tab * Kit.put(0, -0.0024, s * 0.024, x * 130 + s * 21, 180)
			k.lathe([[0.0045, 0.0], [0.0045, 0.001], [0.0036, 0.0015], [0.0, 0.0015]], fixing, P.m(k, &"chrome"), 0.0, 12)
			k.box(Vector3(0.005, 0.0003, 0.001), fixing * Kit.put(0, 0.0015, 0), P.m(k, &"painted_wood", Color("534d43")), 0.0)


# =====================================================================  cooker hood
## A painted chimney with an oak apron. KitchenLife owns the two lit lenses.
static func hood(root: Node3D) -> void:
	var f := P.WEST
	var k := Kit.new()
	k.frame = f
	var shade := Kit.new()
	shade.frame = f
	var cx := 0.46
	_hood_chimney(k, shade, cx)
	var edge := _hood_section(cx, 1.0)
	for j in edge.size(): edge[j].y = 1.60
	# The lower return closes the gap between the timber and the recessed steel liner.
	k.trim([[-0.006, 0.016], [-0.006, 0.003], [-0.004, 0], [0.010, 0], [0.014, 0.004],
			[0.014, 0.010], [0.010, 0.014], [0.010, 0.017], [0.012, 0.019], [0.012, 0.110],
			[0.010, 0.112], [0.010, 0.116], [0.014, 0.118], [0.014, 0.122], [0.022, 0.131],
			[0.022, 0.145], [0.019, 0.148], [-0.008, 0.148], [-0.008, 0.139]], edge, Vector3.UP, P.oak(k), false, 0.001)
	k.trim([[0.009, 0.112], [0.0107, 0.112], [0.0107, 0.115], [0.009, 0.115]], edge, Vector3.UP, P.brass(k), false, 0.0004)
	_hood_plate(k, edge, 1.615, 0.010, P.m(k, &"brushed_metal"))
	_hood_keys(k, cx)
	_hood_filter(k, cx)
	for s: float in [-1.0, 1.0]:
		_hood_light(k, cx + s * 0.235)
	# Only the wooden rim, chimney and solid steel back interrupt the light. The mesh,
	# escutcheons and lamp collars remain outside the shadow pass.
	shade.trim([[-0.005, 0.016], [-0.005, 0.0], [0.013, 0.0], [0.013, 0.118],
			[0.022, 0.13], [0.022, 0.148], [-0.008, 0.148]], edge, Vector3.UP, P.dark(shade), false, 0.0)
	_hood_plate(shade, edge, 1.615, 0.010, P.dark(shade))
	k.build(root, "Hood", P.HERE, false)
	var buf: Kit.Buf = shade._bufs[P.dark(shade)]
	P._shadow(root, "HoodShadow", buf.v, PackedInt32Array(Array(buf.tri.to_byte_array().to_float32_array())))
	var gi := Mats.color("painted_wood", P.WHITE)
	P.solid(root, f, Vector3(cx - 0.317, 1.60, 0.0), Vector3(cx + 0.317, 1.75, 0.467), &"wood", gi)
	P.solid(root, f, Vector3(cx - 0.21, 1.75, 0.0), Vector3(cx + 0.21, 1.98, 0.32), &"wood", gi)
	P.solid(root, f, Vector3(cx - 0.15, 1.98, 0.0), Vector3(cx + 0.15, 2.6, 0.24), &"wood", gi)


## Open back, two swept cheeks and a flat front. At the bottom the cheek runs from
## (0.765, 0.320) to (0.709, 0.455), keeping even the 22 mm bead clear of CupboardWest.
static func _hood_section(cx: float, v: float) -> Array[Vector3]:
	var bend := pow(v, 2.3)
	var y := lerpf(2.30, 1.745, v)
	var side := lerpf(0.145, 0.305, bend)
	var front := lerpf(0.133, 0.249, bend)
	var deep := lerpf(0.235, 0.455, bend)
	var start := lerpf(0.211, 0.320, bend)
	return [Vector3(cx - side, y, 0), Vector3(cx - side, y, start), Vector3(cx - front, y, deep),
			Vector3(cx + front, y, deep), Vector3(cx + side, y, start), Vector3(cx + side, y, 0)]


static func _hood_plate(k: Kit, edge: Array[Vector3], y: float, height: float, mat: Material) -> void:
	var outline := []
	for p in edge: outline.append(Vector2(p.x, -p.z))
	k.extrude(outline, height, Kit.put(0, y + height * 0.5, 0) * P.FLAT, mat, 0.0)


static func _hood_chimney(k: Kit, shade: Kit, cx: float) -> void:
	for panel in 5:
		var face := func(u: float, v: float) -> Vector3:
			var ring := _hood_section(cx, v)
			return ring[panel].lerp(ring[panel + 1], u)
		var uv := Vector2([0.27, 0.08, 0.38, 0.08, 0.27][panel], 0.60)
		k.sheet(1, 16, face, P.HERE, P.white(k), uv)
		shade.sheet(1, 6, face, P.HERE, P.dark(shade), uv)
	# Fine painted beads follow the bell. The outer pair covers the joint against the wall.
	var profile := [Vector2(-0.009, -0.001), Vector2(-0.008, 0.002), Vector2(-0.004, 0.002),
			Vector2(-0.003, 0.004), Vector2(0, 0.005), Vector2(0.003, 0.004), Vector2(0.004, 0.002),
			Vector2(0.008, 0.002), Vector2(0.009, -0.001)]
	for s: float in [-1.0, 1.0]:
		var bead := func(u: float, v: float) -> Vector3:
			var p: Vector2 = profile[roundi(u * 8)]
			var ring := _hood_section(cx, v)
			var end := ring[3] if s > 0 else ring[2]
			return end + Vector3(p.x - s * 0.024, 0, p.y)
		var seam := func(u: float, v: float) -> Vector3:
			var p: Vector2 = profile[roundi(u * 8)]
			var end := _hood_section(cx, v)[5 if s > 0 else 0]
			return end + Vector3(s * p.y, 0, 0.014 - s * p.x)
		k.sheet(8, 16, bead, P.HERE, P.white(k), Vector2(0.022, 0.60))
		k.sheet(8, 16, seam, P.HERE, P.white(k), Vector2(0.022, 0.60))
	var neck := _hood_section(cx, 0.0)
	_hood_plate(k, neck, 2.30, 0.30, P.white(k))
	_hood_plate(shade, neck, 2.30, 0.30, P.dark(shade))
	k.trim([[-0.002, -0.016], [0.006, -0.016], [0.010, -0.012], [0.010, -0.007],
			[0.006, -0.003], [0.006, 0.013], [0.008, 0.014], [0.008, 0.019], [-0.002, 0.019]], neck, Vector3.UP, P.white(k), false, 0.0013)
	k.trim([[-0.002, 0.244], [0.006, 0.244], [0.007, 0.253], [0.011, 0.254],
			[0.014, 0.264], [0.024, 0.282], [0.028, 0.284], [0.028, 0.300], [-0.001, 0.300]], neck, Vector3.UP, P.white(k), false, 0.0018)
	shade.trim([[0.0, 0.247], [0.009, 0.253], [0.028, 0.284], [0.028, 0.300], [0.0, 0.300]], neck, Vector3.UP, P.dark(shade), false, 0.0)


## A shallow cassette of folded steel baffles over two crossed layers of expanded mesh.
## The backing is recessed above the openings. Nothing projects past the oak return.
static func _hood_filter(k: Kit, cx: float) -> void:
	var centre := Vector3(cx, 1.607, 0.20)
	k.slab(Vector3(0.393, 0.002, 0.243), 0.012, centre + Vector3.UP * 0.008, P.dark(k), 0.0)
	for s: float in [-1.0, 1.0]:
		var wire := P.m(k, &"brushed_metal", Color("adaca2") if s > 0.0 else Color("837e76"))
		var edge := Vector3(-1, 0, s) * 0.00047
		for j in range(-36, 37):
			var x := j * 0.0082
			var z0 := maxf(-0.114, -s * x - 0.189)
			var z1 := minf(0.114, -s * x + 0.189)
			var a := centre + Vector3(x + s * z0, 0.006 + s * 0.00026, z0)
			var b := centre + Vector3(x + s * z1, 0.006 + s * 0.00026, z1)
			k.quad(a + edge, b + edge, b - edge, a - edge, wire)
	for j in 11:
		var p := centre + Vector3.FORWARD * (j - 5) * 0.0205
		k.trim([[-0.006, 0.005], [-0.005, -0.0008], [-0.003, -0.002], [0.003, -0.002],
				[0.004, -0.001], [0.006, 0.003], [0.005, 0.003], [0.002, -0.001], [-0.004, -0.001]],
				[p - Vector3.RIGHT * 0.190, p + Vector3.RIGHT * 0.190], Vector3.UP, P.m(k, &"brushed_metal"), false, 0.0)
	P.loft(k, Vector2(0.400, 0.250), 0.014, [[-0.013, 0.008], [-0.013, -0.001],
			[-0.012, -0.003], [-0.002, -0.003], [0.0, -0.001], [0.0, 0.005], [-0.002, 0.008]],
			centre, P.m(k, &"brushed_metal"), 0.0, 4)
	for s: float in [-1.0, 1.0]:
		for z: float in [0.083, 0.317]:
			_hood_screw(k, Kit.put(cx + s * 0.191, 1.604, z, s * 27, 180))
		# Hooks on the wall edge of the frame.
		k.box(Vector3(0.033, 0.010, 0.021), Vector3(cx + s * 0.133, 1.611, 0.066), P.m(k, &"brushed_metal"), 0.002)
		k.box(Vector3(0.024, 0.003, 0.013), Vector3(cx + s * 0.133, 1.605, 0.072), P.m(k, &"brushed_metal", Color("918f87")), 0.0008)
	# Folded finger catch on the front edge, with a ridged thumb tab.
	var latch := Kit.put(cx, 1.607, 0.334)
	k.slab(Vector3(0.104, 0.010, 0.036), 0.008, latch * Kit.put(0, 0.004, 0.006), P.m(k, &"brushed_metal"), 0.0014)
	k.slab(Vector3(0.068, 0.002, 0.020), 0.008, latch * Kit.put(0, -0.001, 0.007), P.dark(k), 0.0004)
	k.box(Vector3(0.048, 0.004, 0.016), latch * Kit.put(0, -0.003, -0.004), P.m(k, &"brushed_metal", Color("d6d2c6")), 0.001)
	for j in 7:
		k.box(Vector3(0.002, 0.001, 0.010), latch * Kit.put((j - 3) * 0.005, -0.005, -0.004), P.m(k, &"brushed_metal", Color("928e86")), 0.0)
	for s: float in [-1.0, 1.0]:
		_hood_screw(k, latch * Kit.put(s * 0.042, -0.001, 0.007, s * 23, 180))
		for z: float in [0.042, 0.316]:
			_hood_screw(k, Kit.put(cx + s * 0.277, 1.615, z, z * 200, 180))


static func _hood_screw(k: Kit, at: Transform3D) -> void:
	k.lathe([[0.0036, -0.0004], [0.0036, 0.0007], [0.0029, 0.0012], [0.0, 0.0012]], at, P.m(k, &"brushed_metal"), 0.0, 12)
	k.box(Vector3(0.004, 0.00025, 0.0008), at * Kit.put(0, 0.0012, 0), P.dark(k), 0.0)


## The two 26 mm lenses in KitchenLife span y=1.602..1.608. The retainer catches their
## bevel, leaving the full luminous face open. A spring clip locks into each of the slots.
static func _hood_light(k: Kit, x: float) -> void:
	var at := Kit.put(x, 1.602, 0.20)
	k.lathe([[0.0256, 0.006], [0.0256, 0.0006], [0.0264, -0.0003], [0.028, -0.0003],
			[0.0288, 0.0005], [0.0292, -0.0003], [0.0307, -0.0003], [0.0325, 0.001],
			[0.0325, 0.0025], [0.031, 0.003], [0.031, 0.0105], [0.033, 0.0115], [0.033, 0.014]],
			at, P.m(k, &"brushed_metal"), 0.0, 32)
	k.lathe([[0.031, 0.009], [0.032, 0.009], [0.0325, 0.0096], [0.0325, 0.0114], [0.031, 0.0114]], at, P.dark(k), 0.0, 28)
	k.lathe([[0.027, -0.0002], [0.0273, -0.0006], [0.0282, -0.0006], [0.0286, 0.0005]], at, P.brass(k), 0.0, 32)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.005, 0.0006, 0.0014), at * Kit.put(0, -0.0004, s * 0.030), P.dark(k), 0.0)
		k.box(Vector3(0.003, 0.0008, 0.003), at * Kit.put(s * 0.0047, -0.0005, s * 0.0285), P.m(k, &"brushed_metal"), 0.0002)


## Brass push-buttons at their original centres, with unlit silk-screened legends.
static func _hood_keys(k: Kit, cx: float) -> void:
	var plate := Kit.put(cx + 0.13, 1.664, 0.467)
	k.slab(Vector3(0.132, 0.002, 0.055), 0.009, plate * Kit.put(0, 0, 0.0006) * P.OUT, P.brass(k), 0.0006)
	k.slab(Vector3(0.127, 0.0013, 0.050), 0.007, plate * Kit.put(0, 0, 0.0018) * P.OUT, P.m(k, &"plastic", Color("273e37")), 0.0004)
	for s: float in [-1.0, 1.0]:
		_hood_screw(k, plate * Kit.put(s * 0.054, 0, 0.0024, 0, 0, s * 25) * P.OUT)
	for j in 3:
		var key := plate * Kit.put((j - 1) * 0.030, -0.009, 0) * P.OUT
		k.lathe([[0.0108, 0.002], [0.0108, 0.003], [0.010, 0.0036], [0.007, 0.0036]], key, P.dark(k), 0.0, 20)
		k.lathe([[0.008, 0.003], [0.008, 0.0058], [0.007, 0.0068], [0.006, 0.007],
				[0.0055, 0.0066], [0.0, 0.0064]], key, P.brass(k), 0.0, 24)
		var mark := plate * Kit.put((j - 1) * 0.030, 0.011, 0.0028)
		var ink := P.m(k, &"plastic", Color("ffebbc"))
		if j == 0:
			k.lathe([[0.0048, 0], [0.0035, 0]], mark * Kit.put(0, 0.002, 0) * P.OUT, ink, 0.0, 18)
			for y: float in [-0.003, -0.005, -0.007]:
				k.box(Vector3(0.005, 0.001, 0.0003), mark * Kit.put(0, y, 0), ink, 0.0)
		else:
			var fan := mark * Kit.put(-0.003, 0, 0)
			k.lathe([[0.0015, 0], [0.0, 0]], fan * P.OUT, ink, 0.0, 10)
			for blade in 3:
				var turn := fan * Kit.put(0, 0, 0, 0, 0, blade * 120)
				k.quad(turn * Vector3(-0.0006, 0.001, 0), turn * Vector3(-0.004, 0.0048, 0),
						turn * Vector3(-0.0004, 0.0065, 0), turn * Vector3(0.0012, 0.001, 0), ink)
			for line in j:
				k.box(Vector3(0.0012, 0.006, 0.0003), mark * Kit.put(0.006 + line * 0.003, 0, 0), ink, 0.0)


# =====================================================================  what lies in the cupboards
static func _inside(k: Kit) -> void:
	var floor_y := KICK + 0.018
	# left: pots
	for p: Array in [[-5.76, floor_y, 0.30, 0.115, 0.16], [-5.48, floor_y, 0.27, 0.095, 0.12], [-5.72, 0.418, 0.27, 0.10, 0.075]]:
		k.lathe([[0.0, 0.0], [p[3], 0.0], [p[3], p[4]], [p[3] + 0.004, p[4] + 0.003], [p[3] - 0.002, p[4]], [p[3] - 0.002, 0.004], [0.0, 0.004]], Vector3(p[0], p[1], p[2]), P.m(k, &"brushed_metal"), 0.004, 28)
		for s: float in [-1.0, 1.0]: k.tube([Vector3(p[0] - 0.03, p[1] + p[4] * 0.8, p[2] + s * p[3]), Vector3(p[0], p[1] + p[4] * 0.8, p[2] + s * (p[3] + 0.035)), Vector3(p[0] + 0.03, p[1] + p[4] * 0.8, p[2] + s * p[3])], 0.004, P.HERE, P.m(k, &"brushed_metal"), true, 0, 6)
	# below the sink: bottles and a bucket
	var i := 0
	for c: Color in [Color(0.90, 0.75, 0.10), Color(0.20, 0.45, 0.75), Color(0.88, 0.88, 0.86), Color(0.75, 0.20, 0.18)]:
		k.lathe([[0.0, 0.0], [0.036, 0.0], [0.038, 0.01], [0.036, 0.15], [0.014, 0.20], [0.014, 0.225], [0.018, 0.226], [0.018, 0.25], [0.0, 0.25]], Vector3(-4.56 + i * 0.095, floor_y, 0.14 + 0.03 * (i % 2)), P.m(k, &"plastic", c), 0.004, 16)
		i += 1
	k.lathe([[0.0, 0.0], [0.095, 0.0], [0.125, 0.22], [0.130, 0.222], [0.121, 0.218], [0.092, 0.004], [0.0, 0.004]], Vector3(-3.90, floor_y, 0.28), P.m(k, &"plastic", Color(0.30, 0.42, 0.44)), 0.002, 28)
	# middle: plates and bowls
	for y in 7: k.lathe([[0.0, 0.0], [0.055, 0.0], [0.115, 0.014], [0.115, 0.017], [0.055, 0.004], [0.0, 0.004]], Vector3(-2.90, 0.418 + y * 0.0075, 0.25), P.m(k, &"porcelain"), 0.0012, 32)
	for y in 4: k.lathe([[0.0, 0.0], [0.035, 0.0], [0.072, 0.045], [0.075, 0.062], [0.071, 0.062], [0.066, 0.045], [0.0, 0.006]], Vector3(-2.52, 0.418 + y * 0.018, 0.24), P.m(k, &"glazed_ceramic", Color(0.55, 0.66, 0.70)), 0.0015, 28)
	k.lathe([[0.0, 0.0], [0.07, 0.0], [0.135, 0.12], [0.139, 0.121], [0.137, 0.115], [0.068, 0.006], [0.0, 0.006]], Vector3(-2.55, floor_y, 0.28), P.m(k, &"glazed_ceramic", Color(0.93, 0.86, 0.70)), 0.002, 36)
	# the open unit: a crate with potatoes, enamel pots above
	for s: float in [-1.0, 1.0]:
		for y in 3: P.board(k, Vector3(-2.21, floor_y + 0.012 + y * 0.062, 0.29 + s * 0.17 - 0.004), Vector3(-1.80, floor_y + 0.060 + y * 0.062, 0.29 + s * 0.17 + 0.004), P.m(k, &"birch"), 0.001)
		P.board(k, Vector3(-2.005 + s * 0.200 - 0.006, floor_y, 0.12), Vector3(-2.005 + s * 0.200 + 0.006, floor_y + 0.20, 0.46), P.m(k, &"birch"), 0.001)
	var r := RandomNumberGenerator.new()
	r.seed = 8
	for n in 26:
		var layer := n / 13
		var q := Vector3(-2.15 + (n % 13 % 5) * 0.072 + r.randf_range(-0.012, 0.012), floor_y + 0.055 + layer * 0.055 + r.randf_range(-0.01, 0.01), 0.17 + (n % 13 / 5) * 0.095 + r.randf_range(-0.012, 0.012))
		var skin := Color(0.62, 0.47, 0.30).lerp(Color(0.74, 0.60, 0.40), r.randf())
		k.sphere(Vector3(r.randf_range(0.030, 0.042), r.randf_range(0.025, 0.032), r.randf_range(0.026, 0.034)), Transform3D(Basis.from_euler(Vector3(r.randf(), r.randf() * 6.0, r.randf())), q), P.m(k, &"leather", skin), 12)


static func _crockery(k: Kit) -> void:
	k.frame = P.NORTH
	for y in 6: k.lathe([[0.0, 0.0], [0.055, 0.0], [0.108, 0.013], [0.108, 0.016], [0.055, 0.004], [0.0, 0.004]], Vector3(-5.69, LOW + 0.018 + y * 0.0075, 0.15), P.m(k, &"porcelain"), 0.0012, 32)
	for y in 4: k.lathe([[0.0, 0.0], [0.030, 0.0], [0.062, 0.035], [0.066, 0.055], [0.062, 0.055], [0.057, 0.035], [0.0, 0.006]], Vector3(-5.46, LOW + 0.018 + y * 0.016, 0.15), P.m(k, &"porcelain"), 0.0015, 28)
	for i in 4: k.lathe([[0.0, 0.0], [0.028, 0.0], [0.034, 0.11], [0.0325, 0.11], [0.027, 0.006], [0.0, 0.006]], Vector3(-5.72 + (i % 2) * 0.085, LOW + 0.250, 0.10 + 0.10 * (i / 2)), P.m(k, &"glass"), 0.0008, 24)
	for i in 3: k.lathe([[0.0, 0.0], [0.032, 0.0], [0.034, 0.003], [0.006, 0.008], [0.004, 0.075], [0.022, 0.092], [0.036, 0.125], [0.031, 0.180], [0.0298, 0.180], [0.0345, 0.125], [0.020, 0.094], [0.0, 0.088]], Vector3(-5.52 + (i % 2) * 0.09, LOW + 0.250, 0.09 + 0.09 * (i / 2.0)), P.m(k, &"glass"), 0.0008, 24)
	k.lathe([[0.0, 0.0], [0.05, 0.0], [0.085, 0.06], [0.080, 0.13], [0.050, 0.165], [0.055, 0.185], [0.051, 0.185], [0.046, 0.165], [0.074, 0.13], [0.0, 0.01]], Vector3(-5.66, LOW + 0.482, 0.15), P.m(k, &"glazed_ceramic", Color(0.46, 0.60, 0.66)), 0.002, 32)
	k.lathe([[0.0, 0.0], [0.06, 0.0], [0.11, 0.05], [0.112, 0.09], [0.107, 0.09], [0.10, 0.05], [0.0, 0.008]], Vector3(-5.47, LOW + 0.482, 0.15), P.m(k, &"porcelain"), 0.002, 32)
	# mugs behind the next door
	var i := 0
	for c: Color in [Color(0.80, 0.42, 0.30), Color(0.93, 0.90, 0.82), Color(0.36, 0.48, 0.52), Color(0.86, 0.70, 0.36), Color(0.93, 0.90, 0.82)]:
		_mug(k, Vector3(-2.97 + (i % 4) * 0.095, LOW + (0.018 if i < 4 else 0.25), 0.16), c)
		i += 1
	P.carton(k, &"cereal", &"cereal_side", Vector3(0.19, 0.205, 0.055), Kit.put(-2.86, LOW + 0.482, 0.16, 6), Color(0.09, 0.13, 0.30))
	# the treasure
	P.carton(k, &"treats_box", &"cereal_side", Vector3(0.17, 0.13, 0.06), Kit.put(-2.49, LOW + 0.383, 0.17, -8), Color(0.33, 0.18, 0.42))
	for x: float in [-2.33, -2.24]:
		P.card(k, &"treats", Kit.put(x, LOW + 0.383 + 0.085, 0.13 + (x + 2.34) * 0.4, 0, -8), Vector2(0.115, 0.165), 0.012)
		P.card(k, &"treats", Kit.put(x, LOW + 0.383 + 0.085, 0.128 + (x + 2.34) * 0.4, 180, 8), Vector2(0.115, 0.165), 0.012)
	for y in 3: for x in 2: _tin(k, Vector3(-2.545 + x * 0.088, LOW + 0.018 + y * 0.040, 0.075))


static func _tin(k: Kit, at: Vector3) -> void:
	k.lathe([[0.0, 0.0], [0.040, 0.0], [0.041, 0.002], [0.0395, 0.004], [0.0395, 0.035], [0.041, 0.037], [0.040, 0.039], [0.037, 0.037], [0.0, 0.037]], at, P.m(k, &"chrome"), 0.0006, 24)
	P.label(k, &"tin", 0.0398, 0.031, at + Vector3(0, 0.004, 0), -180, 180)


static func _mug(k: Kit, at: Vector3, c: Color) -> void:
	k.lathe([[0.0, 0.0], [0.033, 0.0], [0.039, 0.006], [0.040, 0.086], [0.0375, 0.089], [0.035, 0.086], [0.034, 0.010], [0.0, 0.008]], at, P.m(k, &"glazed_ceramic", c), 0.0015, 24)
	k.tube([at + Vector3(0.037, 0.072, 0), at + Vector3(0.060, 0.074, 0), at + Vector3(0.068, 0.049, 0), at + Vector3(0.058, 0.026, 0), at + Vector3(0.037, 0.020, 0)], 0.0050, P.HERE, P.m(k, &"glazed_ceramic", c), true, 0, 8)


# --- drawers ---
## The inner face of each side is 1 mm beyond the fill box, the outer face 15 mm.
## Keep the runners against the outside of the moving box and inside its side play.
static func _runners(k: Kit, b: AABB) -> void:
	var line := b.position.y + 0.016
	var edge := b.end.x + 0.015
	for s: float in [-1, 1]:
		k.box(Vector3(0.003, 0.020, 0.419), Vector3(s * (edge + 0.0015), line, -0.233),
			P.m(k, &"brass", Color(0.86, 0.83, 0.76)), 0.0)
		k.box(Vector3(0.004, 0.008, 0.394), Vector3(s * (edge + 0.003), line, -0.241),
			P.m(k, &"brass", Color(0.53, 0.51, 0.48)), 0.0)
		for z: float in [-0.422, -0.236, -0.057]:
			var stud := Kit.put(s * (edge + 0.005), line, z, 0, 0, -90 * s)
			k.lathe([[0.003,-0.0002], [0.0027,0.0008], [0,0.0008]], stud, P.brass(k), 0.0, 6)
		# Exposed end grain of the finger joints at the front and back.
		for z: float in [-0.0075, -0.4535]:
			k.box(Vector3(0.011, 0.001, 0.012), Vector3(s * (edge - 0.012), b.end.y - 0.00035, z),
				P.m(k, &"birch", Color(0.76, 0.68, 0.60)), 0.0)


## Six fitted bays and a crosswise space for the long serving pieces. Each setting
## is a pair of shallow nested stacks with the handles towards the pull.
static func _cutlery(k: Kit, b: AABB) -> void:
	_runners(k, b)
	var pitch := b.size.x / 6.0
	var left := b.size.x > 0.53
	var order := [1, 1, 2, 0, 3, 3] if left else [3, 0, 1, 2, 1, 3]
	var y := b.position.y
	var rail := -0.272
	var lining := Color(0.39, 0.47, 0.39) if left else Color(0.37, 0.44, 0.47)
	k.box(Vector3(b.size.x, 0.002, b.size.z), Vector3(0, y + 0.001, b.get_center().z),
		P.m(k, &"painted_wood", lining), 0.0)
	k.box(Vector3(b.size.x, 0.043, 0.007), Vector3(0, y + 0.0235, rail), P.m(k, &"birch"), 0.0007)
	for i in range(1, 6):
		var x := b.position.x + pitch * i
		k.box(Vector3(0.006, 0.043, b.end.z - rail - 0.0035), Vector3(x, y + 0.0235, (rail + 0.0035 + b.end.z) * 0.5),
			P.m(k, &"birch"), 0.0)
		k.box(Vector3(0.0063, 0.0012, b.end.z - rail), Vector3(x, y + 0.0445, (rail + b.end.z) * 0.5),
			P.m(k, &"birch", Color(0.89, 0.80, 0.71)), 0.0)
	for i in 6:
		var kind: int = order[i]
		var middle := b.position.x + pitch * (i + 0.5)
		for j in 4:
			var layer := j % 2
			var bias := -1.0 if j < 2 else 1.0
			var x := middle + bias * (0.0205 - layer * 0.0008)
			var turn := bias * (0.12 + 0.14 * layer) + 0.24 * sin(float(i * 5 + j))
			var z := b.end.z - 0.022 - 0.0035 * ((j - layer + i * 3) % 4) - 0.0018 * layer
			var p := Kit.put(x, y + 0.002 + layer * (0.006 if kind == 2 else 0.0039), z, turn)
			_flatware(k, p, kind, layer)
	# Two longer tools lie across the back of the tray, with space to reach the handles.
	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		var p := Kit.put(s * 0.135, y + 0.002, rail - 0.044 - i * 0.079, s * 90)
		_serving(k, p, i, left)


## A pressed bowl. Flatten the heel and give the upper lip a narrow bright rim.
static func _bowl(k: Kit, at: Transform3D, radius: float, deep: float, mat: Material, sides: int) -> void:
	var oval := Transform3D(Basis.from_scale(Vector3(1, 1, 1.54)), Vector3.ZERO)
	k.lathe([[0,0], [radius * 0.50,0], [radius,deep], [radius * 0.91,deep],
		[radius * 0.41,deep * 0.29], [0,deep * 0.29]], at * oval, mat, 0.0, sides)


## The forks keep open tine gaps, the two spoon sizes nest and the table knives
## have two brass rivets set into dark, rubbed wooden scales.
static func _flatware(k: Kit, p: Transform3D, kind: int, layer: int) -> void:
	var metal := P.m(k, &"chrome", Color(0.86, 0.86, 0.83) if layer == 0 else Color(0.99, 0.98, 0.96))
	if kind == 2:
		var body := p * Kit.put(0, 0.003, 0) * P.FLAT
		k.extrude([[-0.005,0], [0.007,0.002], [0.006,0.087], [-0.006,0.088], [-0.008,0.007]],
			0.006, body, P.m(k, &"birch", Color(0.45, 0.29, 0.21)), 0.0008)
		k.extrude([[-0.005,0.086], [0.005,0.086], [0.005,0.175], [0.004,0.190], [0.002,0.196],
			[-0.001,0.198], [-0.005,0.198], [-0.009,0.193], [-0.011,0.117]], 0.0018, body, P.m(k, &"chrome"), 0.00045)
		for v: float in [0.014, 0.072]:
			k.lathe([[0.00195,0], [0,0]], p * Kit.put(0, 0.00608, -v), P.brass(k), 0.0, 8)
		return
	var length := 0.117 if kind == 3 else 0.145
	var pitch := 0.0 if kind == 1 else 1.45
	var stem := p * Kit.put(0, 0.00195, 0, 0, pitch) * P.FLAT
	var flat := Transform3D(Basis.from_scale(Vector3(1, 1, 0.25)), Vector3.ZERO)
	k.lathe([[0,0], [0.006,0.0015], [0.0083,0.010], [0.007,0.032], [0.0032,length - 0.024],
		[0.0038,length]], stem * flat, metal, 0.0, 7 if layer == 0 else 8)
	if kind == 1:
		var tines := [[-0.003,0.140], [0.003,0.140], [0.011,0.155], [0.010,0.193],
			[0.008,0.193], [0.007,0.163], [0.0048,0.163], [0.004,0.193], [0.002,0.193],
			[0.0014,0.163], [-0.0014,0.163], [-0.002,0.193], [-0.004,0.193], [-0.0048,0.163],
			[-0.007,0.163], [-0.008,0.193], [-0.010,0.193], [-0.011,0.155]]
		k.extrude(tines, 0.0016, p * Kit.put(0, -0.008, 0, 0, 4.0) * P.FLAT, metal, 0.0003)
	else:
		var r := 0.013 if kind == 3 else 0.0157
		_bowl(k, p * Kit.put(0, 0, -length - 1.40 * r), r, 0.0064, metal, 9 if layer == 0 else 16)


static func _serving(k: Kit, p: Transform3D, i: int, wood: bool) -> void:
	var mat := P.m(k, &"birch", Color(0.81, 0.64, 0.50)) if wood else P.m(k, &"chrome")
	var grip := p * Kit.put(0, 0.005, 0, 0, 1.0) * P.FLAT
	k.lathe([[0,0], [0.009,0.003], [0.010,0.013], [0.005,0.145], [0.006,0.193]],
		grip * Transform3D(Basis.from_scale(Vector3(1, 1, 0.54)), Vector3.ZERO), mat, 0.0, 8)
	if i == 0:
		_bowl(k, p * Kit.put(0, 0, -0.225), 0.024, 0.010, mat, 18)
	else:
		var blade := [[-0.005,-0.005], [0.005,-0.005], [0.028,0.059], [0.023,0.072],
			[-0.023,0.072], [-0.028,0.059]]
		k.extrude(blade, 0.004, p * Kit.put(0, 0.008, -0.193, 0, -4.7) * P.FLAT, mat, 0.0006)


static func _baking(k: Kit, b: AABB) -> void:
	_tools(k, b, true)


## Five tools per drawer. A wider grip rests at the front, the working end at the
## back. The wire loops and grooved honey head lift their shafts slightly.
static func _tools(k: Kit, b: AABB, baking := false) -> void:
	_runners(k, b)
	var set_names := [&"paddle", &"whisk", &"dipper", &"palette", &"brush"] if baking else [&"spoon", &"slice", &"paddle", &"whisk", &"spoon"]
	for i in 5:
		var name: StringName = set_names[i]
		var x := b.position.x + b.size.x * (i + 0.5) / 5.0
		var z := b.end.z - 0.017 - 0.004 * ((i * 3) % 5)
		var pose := Kit.put(x, b.position.y, z, 0.84 * sin(5.3 * i + (1.3 if baking else 0.3)))
		var slope := 2.32 if name == &"whisk" else (1.55 if name == &"dipper" else 0.0)
		var along := pose * Kit.put(0, 0.009, 0, 0, slope)
		var length := 0.188 if name == &"whisk" else 0.217 + 0.007 * (i % 3)
		var honey := Color(0.91, 0.76, 0.58) if i == 0 else Color(0.77, 0.57, 0.40)
		var grip := P.m(k, &"birch", honey) if i % 2 == 0 else P.m(k, &"black_metal", Color(0.60, 0.66, 0.58))
		k.lathe([[0,0], [0.007,0.001], [0.0095,0.006], [0.0095,0.024], [0.007,0.103],
			[0.0057,length - 0.026], [0.006,length], [0,length]], along * P.FLAT, grip, 0.0, 8)
		var neck := along * Kit.put(0, 0, -length)
		k.lathe([[0.006,-0.018], [0.007,-0.017], [0.007,-0.008], [0.006,-0.007]],
			neck * P.FLAT, P.brass(k), 0.0, 8)
		match name:
			&"spoon":
				_bowl(k, pose * Kit.put(0, 0, -length - 0.029), 0.0217, 0.012, P.m(k, &"birch", honey), 18)
			&"paddle":
				k.extrude([[-0.005,-0.006], [0.005,-0.006], [0.021,0.027], [0.024,0.075],
					[0.020,0.08], [-0.021,0.08], [-0.023,0.075], [-0.020,0.027]],
					0.005, neck * Kit.put(0, 0, 0, 0, -4.6) * P.FLAT, P.m(k, &"birch", honey), 0.001)
			&"slice": _fish_slice(k, neck)
			&"whisk": _whisk(k, neck)
			&"dipper": _dipper(k, neck)
			&"brush": _pastry_brush(k, neck)
			&"palette":
				k.extrude([[-0.004,-0.004], [0.005,-0.004], [0.012,0.020], [0.012,0.078],
					[0.007,0.088], [-0.007,0.088], [-0.012,0.078], [-0.012,0.020]],
					0.002, neck * Kit.put(0, 0, 0, 0, -5.2) * P.FLAT, P.m(k, &"chrome"), 0.00035)


static func _fish_slice(k: Kit, neck: Transform3D) -> void:
	var face := neck * Kit.put(0, 0, 0, 0, -5.3)
	var mat := P.m(k, &"chrome")
	k.extrude([[-0.005,-0.004], [0.005,-0.004], [0.024,0.017], [0.024,0.022], [-0.024,0.022], [-0.024,0.017]],
		0.0026, face * P.FLAT, mat, 0.00045)
	for i in range(-2, 3):
		k.box(Vector3(0.005, 0.002, 0.052), face * Kit.put(i * 0.01075, 0, -0.047), mat, 0.0)
	k.box(Vector3(0.048, 0.0026, 0.011), face * Kit.put(0, 0, -0.077), mat, 0.0)


static func _whisk(k: Kit, neck: Transform3D) -> void:
	var steel := P.m(k, &"chrome")
	for i in 3:
		var loop := [Vector3(-0.001,0,0.002), Vector3(-0.0085,0,-0.026), Vector3(-0.015,0,-0.052),
			Vector3(-0.018,0,-0.068), Vector3(-0.019,0,-0.082), Vector3(-0.017,0,-0.096),
			Vector3(-0.013,0,-0.106), Vector3(-0.007,0,-0.112), Vector3(0,0,-0.114),
			Vector3(0.007,0,-0.112), Vector3(0.013,0,-0.106), Vector3(0.017,0,-0.096),
			Vector3(0.019,0,-0.082), Vector3(0.018,0,-0.068), Vector3(0.015,0,-0.052),
			Vector3(0.0085,0,-0.026), Vector3(0.001,0,0.002)]
		k.tube(loop, 0.00085, neck * Kit.put(0, 0, 0.0016 * i, 0, 0, 30 + 60 * i), steel, false, 0, 4)


static func _dipper(k: Kit, neck: Transform3D) -> void:
	var profile := [[0.005,-0.004], [0.007,0.009]]
	for i in 5:
		var y := 0.010 + i * 0.009
		var r := 0.016 - 0.0015 * absi(i - 2)
		profile.append_array([[r,y], [r,y + 0.005], [0.008,y + 0.006], [0.008,y + 0.008]])
	profile.append([0,0.055])
	k.lathe(profile, neck * P.FLAT, P.m(k, &"birch", Color(0.96, 0.77, 0.47)), 0.0, 10)


static func _pastry_brush(k: Kit, neck: Transform3D) -> void:
	k.box(Vector3(0.038, 0.014, 0.028), neck * Kit.put(0, 0, -0.011), P.m(k, &"chrome"), 0.0012)
	for i in 9:
		var shade := 0.915 + 0.078 * sin(i * 23.0)
		var locks := neck * Kit.put(0.00404 * (i - 4), -0.0016, -0.041, (4 - i) * 0.38, -4)
		k.box(Vector3(0.0039, 0.012, 0.037 + 0.0022 * cos(i * 4.2)), locks,
			P.m(k, &"birch", Color(shade, shade * 0.85, shade * 0.62)), 0.0)


## Six folded tea towels in their original places. A continuous profile picks out
## the rolled hems and the tuck between folds, instead of ballooning the top face.
static func _towels(k: Kit, b: AABB) -> void:
	_runners(k, b)
	var colors := [Color(0.90, 0.88, 0.82), Color(0.44, 0.52, 0.42), Color(0.75, 0.36, 0.28),
		Color(0.88, 0.80, 0.62), Color(0.38, 0.46, 0.55), Color(0.90, 0.88, 0.82)]
	for i in 6:
		var x := b.position.x + b.size.x * (i % 3 + 0.5) / 3.0
		var z := b.position.z + 0.11 + 0.20 * (i / 3)
		var at := Kit.put(x, b.position.y, z + 0.002 * sin(3.8 * i), 1.25 * cos(5.4 * i))
		var h := 0.047 + 0.002 * sin(4.6 * i)
		var w := b.size.x / 3.25
		var folds := [[-0.006,0], [0,0.005], [0,0.019], [-0.008,0.023], [-0.002,0.0245],
			[0,0.028], [0,h - 0.006], [-0.002,h - 0.002], [-0.006,h]]
		var cloth := P.m(k, &"cotton", colors[i])
		P.loft(k, Vector2(w, 0.186), 0.010, folds, at, cloth, 0.0, 2)
		# Match all twelve points of the upper ring. The central panel has a
		# little loft and a crease across the weave, held flat at the hems.
		var span := w * 0.5 - 0.010
		var rise := func(rx: float, rz: float) -> float:
			var fold := 0.0025 + 0.0022 * sin(67.0 * rz + 1.75 * i)
			var q := rx * 1.5 / span
			return fold * maxf(0.0, 1.0 - q * q) * maxf(0.0, 1.0 - rz * rz / (0.083 * 0.083))
		var cover := func(u: float, v: float) -> Vector3:
			var ix := roundi(u * 8.0) - 4
			var iz := roundi(v * 6.0) - 3
			var corner := 0.002828427 if absi(ix) == 4 and absi(iz) == 3 else 0.004
			var px := signi(ix) * (span + corner) if absi(ix) == 4 else span * ix / 3.0
			var pz := signi(iz) * (0.083 + corner) if absi(iz) == 3 else 0.0415 * iz
			var puff: float = rise.call(px, pz)
			return Vector3(px, h + puff, pz)
		k.sheet(8, 6, cover, at, cloth, Vector2(w, 0.174))
		# Contrasting selvedges roll over both ends of the fold.
		var stripe: Color = [colors[2], colors[0], colors[3], colors[1], colors[0], colors[4]][i]
		var course := [Vector2(-0.0932,0.028), Vector2(-0.0932,h - 0.006), Vector2(-0.0912,h - 0.0019),
			Vector2(-0.087,h + 0.0002), Vector2(-0.083,h + 0.0002), Vector2(-0.0415,h + 0.0002),
			Vector2(0,h + 0.0002), Vector2(0.0415,h + 0.0002), Vector2(0.083,h + 0.0002),
			Vector2(0.087,h + 0.0002), Vector2(0.0912,h - 0.0019),
			Vector2(0.0932,h - 0.006), Vector2(0.0932,0.028)]
		for side: float in [-1, 1]:
			for j in (3 if i % 2 == 0 else 2):
				var off := side * (0.0515 + j * 0.00675)
				var width := 0.008 if j == 0 else 0.0022
				var band := func(u: float, v: float) -> Vector3:
					var pt: Vector2 = course[roundi(v * 12.0)]
					var px := off + width * (u - 0.5) + 0.0013 * sin(32.0 * pt.x + i)
					return Vector3(px, pt.y, pt.x)
				k.sheet(1, 12, band, at, P.m(k, &"cotton", stripe), Vector2(width, 0.218))
		if i in [1, 3, 5]:
			k.box(Vector3(0.016, 0.007, 0.001), at * Kit.put(-0.015, 0.032, 0.093), P.m(k, &"cotton", P.CREAM), 0.0)


## Four cartons of kitchen wraps. The end flaps and a little printed sprig share
## the paper surface. A narrow partition keeps the nested biscuit cutters together.
static func _boxes(k: Kit, b: AABB) -> void:
	_runners(k, b)
	for i in 4:
		var c: Color = [Color(0.72, 0.30, 0.22), Color(0.30, 0.42, 0.36), Color(0.88, 0.78, 0.50), Color(0.86, 0.85, 0.82)][i]
		var at := Kit.put(b.position.x + 0.05 + i * 0.075, b.position.y, b.get_center().z + 0.009 * sin(i * 4.8), 1.3 * sin(i * 2.2))
		var ink := Color(0.27, 0.35, 0.30) if i > 1 else P.CREAM
		k.box(Vector3(0.05, 0.05, 0.30), at * Kit.put(0, 0.025, 0), P.m(k, &"paper", c), 0.001)
		k.box(Vector3(0.047, 0.001, 0.296), at * Kit.put(0, 0.0503, 0), P.m(k, &"paper", c.lightened(0.06)), 0.0)
		k.box(Vector3(0.046, 0.014, 0.001), at * Kit.put(0, 0.042, 0.150), P.m(k, &"paper", c.darkened(0.1)), 0.0)
		var label := at * Kit.put(0, 0.051, 0)
		var print_mat := P.m(k, &"paper", ink)
		for line: Vector2 in [Vector2(-0.126,0.004), Vector2(-0.120,0.0015), Vector2(-0.040,0.0015),
				Vector2(0.044,0.0015), Vector2(0.116,0.002), Vector2(0.126,0.009)]:
			var z := line.x
			var a := line.y * 0.5
			k.quad(label * Vector3(-0.022,0,z - a), label * Vector3(0.022,0,z - a),
				label * Vector3(0.022,0,z + a), label * Vector3(-0.022,0,z + a), print_mat)
		k.box(Vector3(0.0013,0.0004,0.057), label, print_mat, 0.0)
		for j in 4:
			var s := 1 if j % 2 == 0 else -1
			var z := 0.017 - j * 0.012
			var a := label * Vector3(0, 0, z)
			var d := Vector3(0.014 * s, 0, -0.013)
			var f := Vector3(-0.0037, 0, -0.004 * s)
			k.quad(a, a + d * 0.5 + f, a + d, a + d * 0.5 - f, print_mat)
	var x := b.end.x - 0.100
	var y := b.position.y
	k.box(Vector3(0.007, 0.052, b.size.z), Vector3(x - 0.096, y + 0.026, b.get_center().z), P.m(k, &"birch"), 0.0)
	for i in 3:
		_cutter(k, Kit.put(x, y, -0.155, 12 + i * 4), 0.072 - i * 0.023, true)
		_cutter(k, Kit.put(x, y, -0.335, -5), 0.063 - i * 0.021, false)


static func _cutter(k: Kit, at: Transform3D, radius: float, star: bool) -> void:
	var n := 10 if star else 22
	var section := [Vector2(0.0,0.0), Vector2(0.0,0.023), Vector2(0.001,0.025),
		Vector2(-0.001,0.025), Vector2(-0.001,0.0)]
	var strip := func(u: float, v: float) -> Vector3:
		var q: Vector2 = section[roundi(v * 4.0)]
		var r := radius * (0.53 if star and roundi(u * n) % 2 == 1 else 1.0) + q.x
		return Vector3(cos(u * TAU) * r, q.y, sin(u * TAU) * r)
	k.sheet(n, 4, strip, at, P.brass(k), Vector2(radius * TAU, 0.05))
