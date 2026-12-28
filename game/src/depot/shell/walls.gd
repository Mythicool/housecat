extends RefCounted
## Walls of folded sheet steel on a foot of concrete, columns, and the four doors of the gate: x -14 open, -8 and 8 shut, 14 open by 0.4 m.

const Steel := preload("res://src/depot/steel.gd")
const DOORS := [[-14.0, 3.55], [-8.0, 0.0], [8.0, 0.0], [14.0, 0.4]]          ## middle, how high it is open
const WIDE := 3.2
const HIGH := 3.5
const FOOT := 1.05
const PANEL := 0.5
const SWITCH := WIDE * 0.5 + 0.55
const NUMBER_Y := 2.51         ## Clears the NO DOGS notice below number three.
const NUMBER_SIZE := Vector2(0.46, 0.304)
const COLUMNS := [-18.375, -13.125, -7.875, -2.625, 2.625, 7.875, 13.125, 18.375]          ## z, the same as the trusses

var _sheet: Material
var _foot: Material
var _paint: Material
var _bare: Material
var _rubber: Material
var _stripes: Material
var _pilot: Material


func build(shell: Node3D) -> void:
	_sheet = Steel.own("wall")
	_foot = Steel.concrete()
	_paint = Steel.paint(Color.WHITE, 0.5)
	_bare = Steel.bare()
	_rubber = Steel.rubber()
	_stripes = Steel.stripes()
	_pilot = Steel.screen(Color.WHITE, 1.8)
	await shell.draw("Walls", &"stage", _walls, false)
	await shell.draw("Columns", &"stage", _columns)
	await shell.draw("Doors", &"gate", _doors, false)
	_bodies(shell)
	# On the pier, where the raised shutter cannot hide the number.
	for i in DOORS.size():
		var at := Kit.put(-39.0 + DOORS[i][0] + SWITCH, NUMBER_Y, 20.809, 180)
		Steel.sign(shell.depot.call(&"zone", &"gate"), "%02d" % (i + 1), at, NUMBER_SIZE, Color("f4f1e3"), Color("183753"))


func _walls(k: Kit) -> void:
	folded(k, _sheet, Vector2(-18, 21), Vector2(-18, -21), FOOT, 12.5)
	folded(k, _sheet, Vector2(-18, -21), Vector2(18, -21), FOOT, 12.5)
	folded(k, _sheet, Vector2(18, -21), Vector2(18, 21), FOOT, 12.5)
	var from := 18.0
	for i in range(DOORS.size() - 1, -1, -1):
		var x: float = DOORS[i][0]
		folded(k, _sheet, Vector2(from, 21), Vector2(x + WIDE * 0.5, 21), FOOT, 12.5)
		folded(k, _sheet, Vector2(x + WIDE * 0.5, 21), Vector2(x - WIDE * 0.5, 21), HIGH, 12.5)
		from = x - WIDE * 0.5
	folded(k, _sheet, Vector2(from, 21), Vector2(-18, 21), FOOT, 12.5)
	k.grain = 0
	for x: float in [-17.94, 17.94]: for z in 7: k.box(Vector3(0.24, FOOT, 5.99), Vector3(x, FOOT * 0.5, -18.0 + z * 6.0), _foot, 0.012)
	for i in 6: k.box(Vector3(5.99, FOOT, 0.24), Vector3(-15.0 + i * 6.0, FOOT * 0.5, -20.94), _foot, 0.012)
	for a: Array in _between_doors(): k.box(Vector3(a[1] - a[0], FOOT, 0.24), Vector3((a[0] + a[1]) * 0.5, FOOT * 0.5, 20.94), _foot, 0.012)


static func _between_doors() -> Array:
	var list := []
	var from := -18.0
	for d: Array in DOORS:
		list.append([from, d[0] - WIDE * 0.5])
		from = d[0] + WIDE * 0.5
	list.append([from, 18.0])
	return list


## Sheet steel with ribs 25 cm apart. Seen from inside the way goes to the right, x and z of the hall.
static func folded(k: Kit, mat: Material, from: Vector2, to: Vector2, low: float, high: float) -> void:
	var way := (to - from).normalized()
	var length := from.distance_to(to)
	var out := Vector2(-way.y, way.x)          # into the hall
	if out.dot(-from - to) < 0.0: out = -out
	var steps := [[0.0, 0.0], [0.10, 0.0], [0.13, 0.04], [0.22, 0.04], [0.25, 0.0]]
	var line: Array[Vector2] = []
	var at := 0.0
	while at < length - 0.001:
		for s: Array in steps:
			if s[0] == 0.25: continue
			if at + s[0] < length: line.append(Vector2(at + s[0], s[1]))
		at += 0.25
	line.append(Vector2(length, 0.0))
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var t := PackedVector4Array()
	var uv := PackedVector2Array()
	var tri := PackedVector3Array()
	var w := Vector3(way.x, 0, way.y)
	for i in line.size() - 1:
		var a := from + way * line[i].x + out * line[i].y
		var b := from + way * line[i + 1].x + out * line[i + 1].y
		var face := (b - a).normalized()
		var turn := Vector2(-face.y, face.x)
		if turn.dot(out) < 0.0: turn = -turn
		var base := v.size()
		v.append_array([Vector3(a.x, low, a.y), Vector3(b.x, low, b.y), Vector3(b.x, high, b.y), Vector3(a.x, high, a.y)])
		for j in 4:
			n.append(Vector3(turn.x, 0, turn.y))
			t.append(Vector4(w.x, w.y, w.z, 1.0))
		uv.append_array([Vector2(line[i].x, low), Vector2(line[i + 1].x, low), Vector2(line[i + 1].x, high), Vector2(line[i].x, high)])
		var clockwise := (v[base + 1] - v[base]).cross(v[base + 2] - v[base]).dot(n[base]) < 0.0
		tri.append_array([Vector3(base, base + 1, base + 2), Vector3(base, base + 2, base + 3)] if clockwise else [Vector3(base, base + 2, base + 1), Vector3(base, base + 3, base + 2)])
	k.raw(mat, k.frame, v, n, t, uv, tri)


func _columns(k: Kit) -> void:
	k.tint = Color("5d666c")
	for z: float in COLUMNS:
		for side: float in [-1.0, 1.0]:
			var x := side * 17.72
			for f: Array in [[0.10, 0.22, 0.016], [-0.10, 0.22, 0.016]]: k.box(Vector3(f[2], 11.4, f[1]), Vector3(x + f[0], 5.7, z), _paint, 0.002)
			k.box(Vector3(0.20, 11.4, 0.012), Vector3(x, 5.7, z), _paint, 0.002)
			k.box(Vector3(0.36, 0.03, 0.36), Vector3(x, 0.015, z), _paint, 0.004)
	# what knocks against a column knocks against this first
	k.tint = Color.WHITE
	for z: float in COLUMNS.slice(1, 7):
		for side: float in [-1.0, 1.0]: k.box(Vector3(0.05, 0.55, 0.40), Vector3(side * 17.55, 0.30, z), _stripes, 0.012)


func _doors(k: Kit) -> void:
	var hall := k.frame
	for d: Array in DOORS:
		var x: float = d[0]
		var up: float = d[1]
		for i in int(HIGH / PANEL):
			var y := up + (i + 0.5) * PANEL
			if up >= HIGH:
				k.frame = hall * Kit.put(x, HIGH + 0.23, 20.43 - i * PANEL, 0, -90)
			elif y > HIGH:
				# Last section of the part-open door, pivoting around the bend.
				k.frame = hall * Kit.put(x, y - 0.25, 20.84, 0, -49) * Kit.put(0, 0.25, 0)
			else:
				k.frame = hall * Kit.put(x, y, 20.84)
			_panel(k, i)
		k.frame = hall
		for side: float in [-1.0, 1.0]:
			_guide(k, x + side * WIDE * 0.5, side)
			_guard(k, x + side * (WIDE * 0.5 + 0.22))
		_header(k, x)
		_controls(k, x + SWITCH, up)
		k.tint = Color.WHITE


## Each insulated leaf carries its two roller arms and a third hinge at mid-span.
func _panel(k: Kit, index: int) -> void:
	k.tint = Color("bfc5c2") if index else Color("9da6a7")
	k.box(Vector3(WIDE - 0.06, PANEL - 0.008, 0.045), Vector3.ZERO, _paint, 0.007)
	if index == 3:
		for i in 4:
			var x := -1.14 + i * 0.76
			k.tint = Color.WHITE
			k.box(Vector3(0.58, 0.30, 0.034), Vector3(x, 0, -0.027), _rubber, 0.016)
			k.tint = Color("202d35")
			k.box(Vector3(0.52, 0.24, 0.029), Vector3(x, 0, -0.034), _paint, 0.011)
			k.tint = Color("748085")
			k.box(Vector3(0.49, 0.008, 0.005), Vector3(x, -0.115, -0.049), _paint, 0.0)
	else:
		for y: float in [-0.115, 0.115]:
			k.box(Vector3(WIDE - 0.18, 0.022, 0.013), Vector3(0, y, -0.022), _paint, 0.005)
	k.tint = Color.WHITE
	if index == 0:
		# Flexible bottom edge and the manual lift handle.
		k.box(Vector3(WIDE - 0.08, 0.044, 0.067), Vector3(0, -0.228, 0), _rubber, 0.013)
		k.box(Vector3(WIDE - 0.08, 0.06, 0.012), Vector3(0, -0.18, -0.025), _bare, 0.003)
		k.box(Vector3(0.33, 0.10, 0.014), Vector3(0, 0, -0.028), _bare, 0.005)
		k.tube([Vector3(-0.13, 0, -0.032), Vector3(-0.125, 0, -0.083), Vector3(-0.09, 0, -0.095), Vector3(0.09, 0, -0.095), Vector3(0.125, 0, -0.083), Vector3(0.13, 0, -0.032)], 0.015, Kit.HERE, _rubber, false, 0, 8)
	else:
		k.box(Vector3(WIDE - 0.08, 0.014, 0.038), Vector3(0, -0.25, 0), _rubber, 0.0)
		_hinge(k, 0.0, -0.25)
	for side: float in [-1.0, 1.0]:
		var pin := -0.25 if index else -0.14
		k.tint = Color("8c9599")
		k.box(Vector3(0.09, 0.492, 0.008), Vector3(side * 1.478, 0, -0.026), _paint, 0.0)
		_hinge(k, side * 1.478, pin)
		k.tube([Vector3(side * 1.51, pin, -0.05), Vector3(side * 1.60, pin, -0.05)], 0.01, Kit.HERE, _bare, false, 0, 8)


func _hinge(k: Kit, x: float, y: float) -> void:
	k.tint = Color.WHITE
	k.box(Vector3(0.078, 0.149, 0.019), Vector3(x, y, -0.031), _bare, 0.0)
	k.tube([Vector3(x - 0.046, y, -0.05), Vector3(x + 0.046, y, -0.05)], 0.015, Kit.HERE, _bare, false, 1, 8)
	k.tint = Steel.DARK
	for end: float in [-0.047, 0.047]:
		k.box(Vector3(0.018, 0.018, 0.006), Vector3(x, y + end, -0.043), _paint, 0.0)
	k.tint = Color.WHITE


## Folded steel tracks follow the roller centres. The black strip behind is the weather seal.
func _guide(k: Kit, x: float, side: float) -> void:
	k.tint = Color.WHITE
	k.box(Vector3(0.16, HIGH, 0.10), Vector3(x - side * 0.05, HIGH * 0.5, 21.02), _rubber, 0.03)
	k.tint = Color("72808a")
	k.box(Vector3(0.135, 3.91, 0.16), Vector3(x + side * 0.078, 1.955, 20.88), _paint, 0.009)
	k.tint = Color.WHITE
	k.box(Vector3(0.075, 3.4, 0.086), Vector3(x + side * 0.018, 1.70, 20.79), _rubber, 0.003)
	k.box(Vector3(0.049, 3.4, 0.014), Vector3(x + side * 0.022, 1.70, 20.747), _bare, 0.004)
	k.box(Vector3(0.012, 3.4, 0.09), Vector3(x + side * 0.054, 1.70, 20.79), _bare, 0.0)
	for y: float in [0.21, 1.20, 2.20, 3.19]:
		k.box(Vector3(0.086, 0.078, 0.064), Vector3(x + side * 0.101, y, 20.774), _bare, 0.0)
		Steel.bolt(k, Kit.put(x + side * 0.102, y, 20.742, 0, -90), 0.031)
	# A circular elbow into the overhead rail, then a cantilever back to the wall.
	for j in 5:
		var a := (j + 0.5) * 18.0
		var bend := Kit.put(x + side * 0.02, 3.40, 20.51, 0, -a) * Kit.put(0, 0, 0.28)
		k.box(Vector3(0.078, 0.105, 0.086), bend, _bare, 0.0)
	k.box(Vector3(0.078, 0.086, 3.42), Vector3(x + side * 0.02, 3.68, 18.80), _bare, 0.005)
	k.box(Vector3(0.10, 0.15, 0.04), Vector3(x + side * 0.02, 3.68, 17.1), _rubber, 0.005)
	k.tint = Color("838d90")
	Steel.rail(k, Vector3(x + side * 0.048, 3.711, 17.29), Vector3(x + side * 0.048, 4.64, 20.99), _paint, 0.045)


func _header(k: Kit, x: float) -> void:
	k.tint = Color.WHITE
	k.box(Vector3(WIDE, 0.18, 0.10), Vector3(x, HIGH - 0.04, 21.02), _rubber, 0.03)
	k.rod(Vector3(x - 1.7, 3.92, 20.72), Vector3(x + 1.7, 3.92, 20.72), 0.023, _bare)
	for side: float in [-1.0, 1.0]:
		k.box(Vector3(0.034, 0.26, 0.35), Vector3(x + side * 1.62, 3.92, 20.82), _bare, 0.006)
		k.cylinder(0.105, 0.16, Kit.put(x + side * 1.59, 3.92, 20.72, 0, 0, side * 90.0), _bare, 0.005)
		k.cylinder(0.068, 1.06, Kit.put(x + side * 1.18, 3.92, 20.72, 0, 0, side * 90.0), _rubber, 0.0)
		for collar: float in [0.12, 1.24]:
			k.cylinder(0.076, 0.06, Kit.put(x + side * collar, 3.92, 20.72, 0, 0, side * 90.0), _bare, 0.0)


func _guard(k: Kit, x: float) -> void:
	k.tint = Steel.DARK
	k.box(Vector3(0.245, 0.023, 0.245), Vector3(x, 0.012, 20.55), _paint, 0.005)
	k.box(Vector3(0.162, 0.13, 0.162), Vector3(x, 0.084, 20.55), _paint, 0.009)
	k.tint = Color.WHITE
	for dx: float in [-0.093, 0.093]:
		for dz: float in [-0.093, 0.093]:
			Steel.bolt(k, Kit.put(x + dx, 0.023, 20.55 + dz), 0.031)
	k.box(Vector3(0.14, 0.72, 0.14), Vector3(x, 0.503, 20.55), _stripes, 0.015)
	k.tint = Color("f6b829")
	k.box(Vector3(0.144, 0.032, 0.144), Vector3(x, 0.164, 20.55), _paint, 0.004)
	k.box(Vector3(0.144, 0.141, 0.144), Vector3(x, 0.929, 20.55), _paint, 0.012)
	k.tint = Color("f2f1df")
	k.box(Vector3(0.147, 0.041, 0.147), Vector3(x, 0.9, 20.55), _paint, 0.006)


## Conduit feeds the control box from the drive end of the shaft. Only the fully
## raised shutter earns a green light, even though a cat fits under number four.
func _controls(k: Kit, x: float, up: float) -> void:
	k.tint = Color.WHITE
	k.tube([Vector3(x - 0.125, 1.81, 20.848), Vector3(x - 0.27, 1.81, 20.848),
			Vector3(x - 0.315, 1.86, 20.848), Vector3(x - 0.315, 3.86, 20.848),
			Vector3(x - 0.38, 3.92, 20.848), Vector3(x - 0.53, 3.92, 20.848)], 0.016, Kit.HERE, _bare, false, 0, 8)
	for y: float in [2.13, 3.48]:
		k.box(Vector3(0.075, 0.029, 0.153), Vector3(x - 0.315, y, 20.908), _bare, 0.004)
	k.lathe([[0.03, 0], [0.03, 0.014], [0.026, 0.015], [0.026, 0.038], [0.016, 0.04]], Kit.put(x - 0.13, 1.81, 20.848, 0, 0, 90), _bare, 0.0, 6)
	# Folded return around the enamel number, with a yellow lower lip.
	k.tint = Color("d7d9cb")
	k.box(Vector3(NUMBER_SIZE.x + 0.032, NUMBER_SIZE.y + 0.032, 0.15), Vector3(x, NUMBER_Y, 20.887), _paint, 0.009)
	k.tint = Steel.YELLOW
	k.box(Vector3(NUMBER_SIZE.x + 0.032, 0.032, 0.032), Vector3(x, NUMBER_Y - NUMBER_SIZE.y * 0.5 - 0.018, 20.824), _paint, 0.004)
	k.tint = Steel.DARK
	k.box(Vector3(0.261, 0.462, 0.185), Vector3(x, 1.75, 20.87), _paint, 0.014)
	k.tint = Color("e5e4d8")
	k.box(Vector3(0.255, 0.45, 0.041), Vector3(x, 1.75, 20.759), _paint, 0.009)
	k.tint = Color.WHITE
	for offset: float in [-0.101, 0.101]:
		for y: float in [1.55, 1.95]:
			Steel.bolt(k, Kit.put(x + offset, y, 20.738, 0, -90), 0.015)
	k.box(Vector3(0.18, 0.057, 0.025), Vector3(x, 1.91, 20.733), _rubber, 0.008)
	k.tint = Color(0.055, 1.0, 0.42) if up >= HIGH else Color(1.0, 0.30, 0.025)
	k.box(Vector3(0.134, 0.026, 0.015), Vector3(x, 1.91, 20.716), _pilot, 0.006)
	for side: float in [-1.0, 1.0]:
		var y := 1.765 + side * 0.048
		k.tint = Color.WHITE
		k.cylinder(0.043, 0.018, Kit.put(x, y, 20.74, 0, -90), _bare, 0.003)
		k.cylinder(0.034, 0.023, Kit.put(x, y, 20.724, 0, -90), _rubber, 0.003)
		for dx: float in [-1.0, 1.0]:
			k.box(Vector3(0.025, 0.009, 0.004), Kit.put(x + dx * 0.009, y, 20.7, 0, 0, -side * dx * 45.0), _paint, 0.0)
	k.tint = Color("ffd42c")
	k.cylinder(0.063, 0.016, Kit.put(x, 1.607, 20.741, 0, -90), _paint, 0.003)
	k.tint = Color("e62719")
	k.lathe([[0.022, 0], [0.022, 0.028], [0.044, 0.034], [0.044, 0.064], [0.039, 0.069], [0, 0.072]], Kit.put(x, 1.607, 20.725, 0, -90), _paint, 0.0, 16)


func _bodies(shell: Node3D) -> void:
	var all := [[Vector3(0.6, 14.0, 43.0), Vector3(-18.12, 7.0, 0)], [Vector3(0.6, 14.0, 43.0), Vector3(18.12, 7.0, 0)], [Vector3(37.0, 14.0, 0.6), Vector3(0, 7.0, -21.12)], [Vector3(37.0, 0.5, 43.0), Vector3(0, 12.75, 0)]]
	for a: Array in _between_doors(): all.append([Vector3(a[1] - a[0], 4.0, 0.6), Vector3((a[0] + a[1]) * 0.5, 2.0, 21.12)])
	all.append([Vector3(37.0, 9.0, 0.6), Vector3(0, 8.0, 21.12)])
	for i in [1, 2, 3]: all.append([Vector3(WIDE, 4.0, 0.4), Vector3(DOORS[i][0], 2.0 + (0.4 if i == 3 else 0.0), 21.0)])
	all.append([Vector3(WIDE, 1.0, 0.3), Vector3(14.0, 0.5, 21.6)])          # nobody gets out below the last door
	shell.solid(&"stage", all, &"metal", World.L_WORLD)
	var small := []
	for z: float in COLUMNS: for side: float in [-1.0, 1.0]: small.append([Vector3(0.32, 11.0, 0.40), Vector3(side * 17.7, 5.5, z)])
	for d: Array in DOORS: for side: float in [-1.0, 1.0]: small.append([Vector3(0.14, 1.0, 0.14), Vector3(d[0] + side * (WIDE * 0.5 + 0.22), 0.5, 20.55)])
	shell.solid(&"stage", small, &"metal")
