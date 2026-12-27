extends RefCounted
## Walls of folded sheet steel on a foot of concrete, columns, and the four doors of the gate: x -14 open, -8 and 8 shut, 14 open by 0.4 m.

const Steel := preload("res://src/depot/steel.gd")
const DOORS := [[-14.0, 3.55], [-8.0, 0.0], [8.0, 0.0], [14.0, 0.4]]          ## middle, how high it is open
const WIDE := 3.2
const HIGH := 3.5
const FOOT := 1.05
const PANEL := 0.5
const COLUMNS := [-18.375, -13.125, -7.875, -2.625, 2.625, 7.875, 13.125, 18.375]          ## z, the same as the trusses

var _sheet: Material
var _foot: Material
var _paint: Material
var _bare: Material
var _rubber: Material
var _stripes: Material
var _glass: Material


func build(shell: Node3D) -> void:
	_sheet = Steel.own("wall")
	_foot = Steel.concrete()
	_paint = Steel.paint(Color.WHITE, 0.5)
	_bare = Steel.bare()
	_rubber = Steel.rubber()
	_stripes = Steel.stripes()
	_glass = Steel.paint(Color(0.05, 0.06, 0.07), 0.0)
	await shell.draw("Walls", &"stage", _walls, false)
	await shell.draw("Columns", &"stage", _columns)
	await shell.draw("Doors", &"gate", _doors, false)
	_bodies(shell)
	for i in DOORS.size(): Steel.sign(shell.depot.call(&"zone", &"gate"), str(i + 1), Kit.put(-39.0 + DOORS[i][0], 4.25, 20.86, 180), Vector2(0.62, 0.62), Color(0.95, 0.94, 0.9), Color(0.05, 0.12, 0.22))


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
	for d: Array in DOORS:
		var x: float = d[0]
		var up: float = d[1]
		var count := int(HIGH / PANEL)
		for i in count:
			var y := up + (i + 0.5) * PANEL
			k.tint = Color("b9bcb8") if i != 0 else Color("a3a6a2")
			if up > HIGH - 0.2: k.box(Vector3(WIDE - 0.06, 0.045, PANEL - 0.008), Vector3(x, HIGH + 0.18, 20.5 - i * PANEL), _paint, 0.006)
			elif y < HIGH: _panel(k, x, y, i == 3)
			else: k.box(Vector3(WIDE - 0.06, 0.045, PANEL - 0.008), Vector3(x, HIGH + 0.18, 20.6 - (y - HIGH)), _paint, 0.006)
		# rails, seals of rubber, the spring above
		k.tint = Color("8f9496")
		for side: float in [-1.0, 1.0]:
			k.box(Vector3(0.05, HIGH + 0.15, 0.09), Vector3(x + side * WIDE * 0.5, (HIGH + 0.15) * 0.5, 20.80), _bare, 0.004)
			k.box(Vector3(0.05, 0.07, 3.3), Vector3(x + side * WIDE * 0.5, HIGH + 0.16, 19.15), _bare, 0.004)
			k.box(Vector3(0.16, HIGH, 0.10), Vector3(x + side * (WIDE * 0.5 - 0.05), HIGH * 0.5, 21.02), _rubber, 0.03)
			k.rod(Vector3(x + side * WIDE * 0.5, HIGH + 0.18, 17.6), Vector3(x + side * WIDE * 0.5, 5.6, 17.6), 0.008, _bare)
			k.box(Vector3(0.14, 1.0, 0.14), Vector3(x + side * (WIDE * 0.5 + 0.22), 0.5, 20.55), _stripes, 0.02)
		k.box(Vector3(WIDE, 0.18, 0.10), Vector3(x, HIGH - 0.04, 21.02), _rubber, 0.03)
		k.cylinder(0.075, WIDE - 0.3, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(x + WIDE * 0.5 - 0.15, HIGH + 0.42, 20.72)), _bare)
		k.rod(Vector3(x - WIDE * 0.5, HIGH + 0.42, 20.72), Vector3(x + WIDE * 0.5, HIGH + 0.42, 20.72), 0.016, _paint)
		# the plate in the floor that bridges the gap to the van
		k.tint = Color("6e7274")
		k.box(Vector3(2.0, 0.012, 2.3), Vector3(x, 0.004, 19.95), _paint, 0.003)
		for i in 9: for j in 7: k.box(Vector3(0.09, 0.003, 0.012), Kit.put(x - 0.84 + i * 0.21, 0.0115, 19.0 + j * 0.31, 45.0 if (i + j) % 2 else -45.0), _bare, 0.001)
		k.tint = Color.WHITE
		k.box(Vector3(0.24, 0.42, 0.12), Vector3(x + WIDE * 0.5 + 0.55, 1.75, 20.8), _paint, 0.012)
		for b: Array in [[Color("2c8f3c"), 1.86], [Color("222426"), 1.75], [Color("b3261c"), 1.64]]:
			k.tint = b[0]
			k.cylinder(0.026, 0.03, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(x + WIDE * 0.5 + 0.55, b[1], 20.74)), _paint)
		k.tint = Color.WHITE


func _panel(k: Kit, x: float, y: float, windows: bool) -> void:
	k.box(Vector3(WIDE - 0.06, PANEL - 0.008, 0.045), Vector3(x, y, 20.84), _paint, 0.007)
	for i in 3: k.box(Vector3(WIDE - 0.12, 0.012, 0.008), Vector3(x, y - 0.14 + i * 0.14, 20.816), _paint, 0.003)
	if not windows: return
	for i in 4:
		k.box(Vector3(0.58, 0.30, 0.03), Vector3(x - 1.14 + i * 0.76, y, 20.82), _rubber, 0.02)
		k.box(Vector3(0.52, 0.24, 0.03), Vector3(x - 1.14 + i * 0.76, y, 20.813), _glass, 0.012)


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
