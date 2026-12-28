extends RefCounted
## The control room as a house in the house: its floor at 4.5, glass to the south, a balcony, a stair of steel, and the open den below it.

const Steel := preload("res://src/depot/steel.gd")
const STEPS := 24

var _paint: Material
var _bare: Material
var _rubber: Material
var _stripes: Material
var _glow: Material
var _wood: Material


func build(shell: Node3D) -> void:
	_paint = Steel.paint(Color.WHITE, 0.5)
	_bare = Steel.bare()
	_rubber = Steel.rubber()
	_stripes = Steel.stripes()
	_wood = Steel.concrete()
	var g := Steel.own("beam_lamp")
	g.set_shader_parameter("power", 3.2)
	_glow = g
	await shell.draw("Control", &"control", _room)
	await shell.draw("Stair", &"control", _stair)
	# One optical surface. The 4 cm collision pane stays in _bodies.
	var glass := Steel.own("control_glass")
	glass.resource_name = "glass"
	await shell.draw("Glass", &"control", func(k: Kit) -> void:
		k.quad(Vector3(3.9,6.9,-16.54), Vector3(-3.9,6.9,-16.54),
				Vector3(-3.9,5.0,-16.54), Vector3(3.9,5.0,-16.54), glass), false)
	_bodies(shell)
	Steel.sign(shell.depot.call(&"zone", &"control"), "CONTROL", Kit.put(-39.0, 7.12, -16.41), Vector2(1.7, 0.26), Color(0.93, 0.92, 0.88), Color(0.05, 0.12, 0.22))


func _room(k: Kit) -> void:
	# floor on beams, four legs
	k.tint = Color("5d666c")
	for z: float in [-20.8, -18.75, -16.62]: k.box(Vector3(9.0, 0.22, 0.12), Vector3(-0.5, 4.31, z), _paint, 0.004)
	for i in 7: k.box(Vector3(0.08, 0.14, 4.3), Vector3(-4.8 + i * 1.44, 4.35, -18.75), _paint, 0.003)
	for x: float in [-4.88, 3.88]: for z: float in [-16.65, -20.7]: Steel.post(k, Vector3(x, 0, z), 4.2, _paint, 0.14)
	k.tint = Color.WHITE
	for x: float in [-4.88, 3.88]: k.box(Vector3(0.18, 0.9, 0.18), Vector3(x, 0.5, -16.65), _stripes, 0.02)
	k.tint = Color("9aa0a2")
	k.box(Vector3(9.0, 0.04, 4.5), Vector3(-0.5, 4.44, -18.75), _paint, 0.002)
	k.tint = Color("54606a")
	k.box(Vector3(7.96, 0.035, 4.4), Vector3(0, 4.478, -18.75), _wood, 0.002)
	# walls of panels, sill and head of the long window
	k.tint = Color("c6cac8")
	k.box(Vector3(0.08, 2.8, 4.5), Vector3(3.96, 5.9, -18.75), _paint, 0.004)
	k.box(Vector3(0.08, 2.8, 0.75), Vector3(-3.96, 5.9, -20.62), _paint, 0.004)
	k.box(Vector3(0.08, 2.8, 2.55), Vector3(-3.96, 5.9, -17.77), _paint, 0.004)
	k.box(Vector3(0.08, 0.6, 1.2), Vector3(-3.96, 7.0, -19.65), _paint, 0.004)
	k.box(Vector3(8.0, 0.5, 0.08), Vector3(0, 4.75, -16.54), _paint, 0.004)
	k.box(Vector3(8.0, 0.42, 0.10), Vector3(0, 7.10, -16.54), _paint, 0.004)
	k.box(Vector3(7.9, 2.8, 0.05), Vector3(0, 5.9, -20.95), _paint, 0.004)
	k.tint = Color("d8dad6")
	k.box(Vector3(9.2, 0.10, 4.7), Vector3(-0.5, 7.35, -18.7), _paint, 0.01)
	k.tint = Color("3b4348")
	for i in 6: k.box(Vector3(0.06, 1.94, 0.09), Vector3(-3.95 + i * 1.58, 5.95, -16.54), _paint, 0.004)
	for y: float in [5.0, 6.9]: k.box(Vector3(7.96, 0.05, 0.12), Vector3(0, y, -16.54), _paint, 0.004)
	# two flat lamps in the ceiling
	k.tint = Color(0.78, 0.95, 1.0, 1.0)
	for x: float in [-2.0, 2.0]: k.box(Vector3(1.2, 0.02, 0.3), Vector3(x, 7.285, -18.6), _glow, 0.0)
	# a lamp in the den, amber behind wire
	k.tint = Color(1.0, 0.55, 0.20, 1.0)
	for x: float in [-2.4, 2.4]: k.box(Vector3(0.9, 0.03, 0.08), Vector3(x, 4.16, -17.4), _glow, 0.004)
	# the back of the den: boards that keep the warm air in
	k.tint = Color("6f6a62")
	for i in 8: k.box(Vector3(1.0, 2.9, 0.03), Vector3(-3.5 + i, 2.55, -20.80), _paint, 0.004)
	_railing(k, Vector3(-4.96, 4.5, -19.45), Vector3(-4.96, 4.5, -17.7))


func _railing(k: Kit, from: Vector3, to: Vector3) -> void:
	k.tint = Color("d3a11f")
	for y: float in [0.55, 1.05]: k.rod(from + Vector3(0, y, 0), to + Vector3(0, y, 0), 0.02, _paint)
	k.box(Vector3(absf(to.x - from.x) + 0.012, 0.10, absf(to.z - from.z) + 0.012), (from + to) * 0.5 + Vector3(0, 0.05, 0), _paint, 0.002)
	for i in 3: k.rod(from.lerp(to, i * 0.5), from.lerp(to, i * 0.5) + Vector3(0, 1.05, 0), 0.02, _paint)


func _stair(k: Kit) -> void:
	k.tint = Color("5d666c")
	var foot := Vector3(-10.0, 0, 0)
	var top := Vector3(-5.0, 4.5, 0)
	for z: float in [-20.85, -19.55]:
		k.box(Vector3(foot.distance_to(top) + 0.1, 0.24, 0.012), Transform3D(Basis(Vector3.BACK, atan2(4.5, 5.0)), (foot + top) * 0.5 + Vector3(0, -0.10, z)), _paint, 0.002)
		k.box(Vector3(0.10, 0.02, 0.10), Vector3(-9.95, 0.01, z), _paint, 0.003)
	k.tint = Color.WHITE
	for i in STEPS:
		var at := foot.lerp(top, (i + 0.5) / STEPS)
		for j in 5: k.box(Vector3(0.012, 0.03, 1.27), Vector3(at.x - 0.10 + j * 0.05, at.y + 0.06, -20.2), _bare, 0.0)
		for j in 5: k.box(Vector3(0.22, 0.03, 0.008), Vector3(at.x, at.y + 0.06, -20.80 + j * 0.30), _bare, 0.0)
		k.box(Vector3(0.03, 0.034, 1.27), Vector3(at.x - 0.12, at.y + 0.06, -20.2), _stripes, 0.003)
	k.tint = Color("d3a11f")
	for y: float in [0.55, 1.0]: k.rod(foot + Vector3(0, y, -19.55), top + Vector3(0, y, -19.55), 0.02, _paint)
	for i in 5:
		var p := foot.lerp(top, (i + 0.2) / 4.4)
		k.rod(p + Vector3(0, 0, -19.55), p + Vector3(0, 1.0, -19.55), 0.02, _paint)


func _bodies(shell: Node3D) -> void:
	var a := [[Vector3(9.0, 0.30, 4.5), Vector3(-0.5, 4.35, -18.75)], [Vector3(9.2, 0.12, 4.7), Vector3(-0.5, 7.36, -18.7)],
		[Vector3(0.10, 2.8, 4.5), Vector3(3.96, 5.9, -18.75)], [Vector3(0.10, 2.8, 0.75), Vector3(-3.96, 5.9, -20.62)], [Vector3(0.10, 2.8, 2.55), Vector3(-3.96, 5.9, -17.77)], [Vector3(0.10, 0.6, 1.2), Vector3(-3.96, 7.0, -19.65)],
		[Vector3(8.0, 0.55, 0.12), Vector3(0, 4.75, -16.54)], [Vector3(8.0, 0.42, 0.12), Vector3(0, 7.10, -16.54)]]
	for x: float in [-4.88, 3.88]: for z: float in [-16.65, -20.7]: a.append([Vector3(0.16, 4.2, 0.16), Vector3(x, 2.1, z)])
	# the stair is a slope for the cat: its body reaches the tips of the steps
	var long := Vector2(5.0, 4.5).length()
	a.append([Vector3(long + 0.2, 0.20, 1.3), Transform3D(Basis(Vector3.BACK, atan2(4.5, 5.0)), Vector3(-7.5, 2.25, -20.2) + Vector3(0.06, -0.05, 0))])
	shell.solid(&"control", a, &"metal")
	shell.solid(&"control", [[Vector3(7.9, 1.95, 0.04), Vector3(0, 5.95, -16.54)]], &"glass")
