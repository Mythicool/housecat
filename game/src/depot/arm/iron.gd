extends RefCounted
## The joint axes are local X. All barrel and bolt lengths are measured from
## the mounting face, the rubber cups touch the load at hand-local y=0.
const Steel := preload("res://src/depot/steel.gd")
const Carton := preload("res://src/depot/carton.gd")
const ORANGE := Color("e56612")
const CHARCOAL := Color("30343b")
const LENGTH := 1.67
const MOUNT := Vector3(0, 1.03, 0)
const WRIST := Vector3(0, 0.39, 0)
var pivot: Node3D
var boom: Node3D
var link: Node3D
var head: Node3D
var hood: Node3D
var hand: StaticBody3D
var pedestal: StaticBody3D
var socket: Node3D
var lamp: MeshInstance3D
var _indicator: ShaderMaterial
var _lamp_color := Color("70dfad")
var _oil := Steel.paint(CHARCOAL)
var _paint := Steel.paint(ORANGE, 0.64)
var _angle := 0.0

func station(parent: Node3D) -> void:
	var k := Kit.new()
	var table := Vector3(-2, 0.94, 2)
	var top := Vector3(3.35, 0.12, 1.55)
	k.box(top, table, _oil, 0.025)
	k.box(Vector3(3.36, 0.025, 1.56), table + Vector3.UP * 0.048, Steel.bare(), 0.008)
	k.box(Vector3(3.30, 0.07, 0.01), table + Vector3.BACK * 0.778, Steel.stripes())
	Kit.solid(parent, top, table, &"metal")
	for x: float in [-3.52, -0.48]:
		for z: float in [1.4, 2.6]:
			var pos := Vector3(x, 0.44, z)
			k.box(Vector3(0.108, 0.88, 0.108), pos, Steel.paint(Steel.BLUE))
			k.box(Vector3(0.14, 0.08, 0.14), Vector3(x, 0.04, z), Steel.rubber())
			Kit.solid(parent, Vector3(0.108, 0.88, 0.108), pos, &"metal")
		k.box(Vector3(0.061, 0.105, 1.18), Vector3(x, 0.24, 2), _oil)
	for i in 11:
		Steel.roller(k, Kit.put(-0.91, 1.012, 1.35 + i * 0.123, 90), 0.116, 0.053)
	for i in 7:
		Carton.into(k, Kit.put(-3.07 + 0.018 * sin(i), 1.0 + 0.057 * i, 1.75, i - 3), Vector3(0.72, 0.056, 0.52), {"seed": 60 + i, "tape": false})
	Kit.solid(parent, Vector3(0.72, 0.399, 0.52), Vector3(-3.07, 1.2, 1.75), &"paper")
	k.box(Vector3(0.94, 0.075, 0.94), Vector3.UP * 0.0375, _oil, 0.024)
	for x: float in [-0.39, 0.39]:
		for z: float in [-0.39, 0.39]:
			Steel.bolt(k, Kit.put(x, 0.075, z), 0.07)
	k.lathe([[0,0.075],[0.43,0.075],[0.43,0.15],[0.35,0.2],[0.31,0.55],[0.36,0.57],[0.36,0.65],[0,0.65]], Kit.HERE, _paint, 0.014, 36)
	k.cylinder(0.35, 0.07, Vector3.UP * 0.64, Steel.bare())
	pedestal = Kit.solid(parent, Vector3(0.68, 1.12, 0.68), Vector3.UP * 0.56, &"metal")
	Steel.cable(k, [Vector3(0, 0.39, -0.30), Vector3(0, 0.07, -0.49), Vector3(0.27, 0.022, -0.64), Vector3(0.6, 0.022, -0.51), Vector3(0.66, 0.022, 0), Vector3(0.54, 0.022, 0.38), Vector3(-0.46, 0.022, 1.36)], 0.041)
	k.build(parent, "Bench")
	Steel.sign(parent, "04", Kit.put(-0.68, 0.933, 2.786), Vector2(0.143, 0.093))
	k = Kit.new()
	k.cylinder(0.33, 0.125, Vector3.DOWN * 0.33, _paint, 0.014)
	for side: float in [-1.0, 1.0]:
		k.box(Vector3(0.096, 0.43, 0.36), Vector3(0.205 * side, -0.111, 0), _paint, 0.04)
	pivot = k.build(parent, "Turntable")
	pivot.position = MOUNT


func beam(parent: Node3D, lower: bool) -> Node3D:
	var k := Kit.new()
	var w := 0.24 if lower else 0.19
	k.box(Vector3(w, LENGTH, w * 1.15), Vector3.UP * LENGTH * 0.5, _paint, 0.043)
	for side: float in [-1.0, 1.0]:
		k.box(Vector3(0.014, 0.87, 0.103), Vector3(side * (w * 0.5), 0.84, 0), _oil, 0.006)
		for i in 6:
			k.box(Vector3(0.013, 0.018, 0.084), Vector3(side * (w * 0.5 + 0.006), 0.51 + i * 0.035, 0), Steel.bare())
		var run := w * 0.74
		Steel.cable(k, [Vector3(0, 0.08, run), Vector3(side * 0.10, 0.32, run + 0.14), Vector3(side * 0.067, 0.55, run + 0.056), Vector3(side * 0.067, 1.24, run + 0.056), Vector3(side * 0.042, 1.46, run + 0.14), Vector3(0, 1.61, run)], 0.037)
	for y: float in [0.49, 1.26]:
		k.box(Vector3(w, 0.052, 0.144), Vector3(0, y, w * 0.74), _oil)
	_axle(k, 0, w)
	if not lower: _axle(k, LENGTH, 0.139)
	return k.build(parent, "Shoulder" if lower else "Forearm")


func _axle(k: Kit, y: float, radius: float) -> void:
	k.cylinder(radius, 0.54, Kit.put(0.27, y, 0, 0, 0, 90), _paint, 0.021)
	for side: float in [-1.0, 1.0]:
		var at := Kit.put(0.269 * side, y, 0, 0, 0, -90 * side)
		k.cylinder(radius * 0.85, 0.026, at, _oil)
		k.cylinder(radius * 0.55, 0.03, at, Steel.bare(), 0.005)
		k.cylinder(radius * 0.44, 0.036, at, _paint)
		for i in 6:
			var a := TAU * i / 6.0
			Steel.bolt(k, at.translated_local(Vector3(cos(a) * radius * 0.69, 0.026, sin(a) * radius * 0.69)), 0.022)


func gripper(parent: Node3D, arm: Node) -> void:
	hand = Kit.solid(parent, Vector3(0.48, 0.22, 0.36), Vector3.ZERO, &"metal")
	hand.get_child(0).position.y = 0.13
	hand.add_to_group(&"depot_arm")
	hand.set_meta(&"arm", arm)
	hand.name = "Vacuum"
	socket = Node3D.new()
	parent.add_child(socket)
	var k := Kit.new()
	k.box(Vector3(0.48, 0.134, 0.36), Vector3.UP * 0.175, _paint, 0.027)
	k.box(Vector3(0.44, 0.026, 0.34), Vector3.UP * 0.101, _oil)
	k.cylinder(0.095, 0.16, Vector3.UP * 0.24, Steel.bare())
	for x: float in [-0.149, 0.149]:
		for z: float in [-0.093, 0.093]:
			k.lathe([[0,0.014],[0.05,0],[0.063,0],[0.063,0.009],[0.026,0.04],[0.047,0.046],[0.022,0.059],[0.022,0.09],[0,0.09]], Vector3(x, 0, z), Steel.paint(Color("687077")), 0.003, 18)
	k.build(hand, "Cups")
	k = Kit.new()
	k.box(Vector3(0.33, 0.235, 0.26), Vector3.ZERO, _paint, 0.037)
	k.box(Vector3(0.31, 0.198, 0.06), Vector3.FORWARD * 0.116, _oil, 0.022)
	var at := Kit.put(0.023, 0, -0.14, 0, -90)
	k.cylinder(0.081, 0.049, at, Steel.bare(), 0.006)
	k.cylinder(0.071, 0.067, at, Steel.rubber(), 0.004)
	k.cylinder(0.056, 0.068, at, Steel.paint(Color("112540")))
	k.cylinder(0.024, 0.069, at, Steel.screen(Color("2693a9"), 0.65))
	k.cylinder(0.009, 0.071, at.translated_local(Vector3(0.021, 0, -0.023)), Steel.screen(Color("f3f7ff"), 2.2))
	head = k.build(hand, "Inspection")
	head.position = Vector3(0, 0.324, -0.227)
	k = Kit.new()
	_indicator = Steel.screen(_lamp_color, 2.1).duplicate() as ShaderMaterial
	k.cylinder(0.024, 0.01, Kit.put(-0.106, 0.013, -0.144, 0, -90), _indicator)
	lamp = k.build(head, "Ready", Kit.HERE, false)
	hood = Carton.open(head, Kit.put(0, -0.153, -0.016), Vector3(0.42, 0.329, 0.426), {"words": "04", "seed": 11, "tape": false})
	hood.body.collision_layer = 0
	hood.visible = false


func signal_light(color: Color, on: bool) -> void:
	lamp.visible = on
	if _lamp_color != color:
		_lamp_color = color
		_indicator.set_shader_parameter(&"tint", color)


## Equal-length links. The upper intersection keeps the elbow above the table.
func solve(to: Vector3, face: Vector3, tilt: float, dt: float, nod := 0.0, turn := 5.3) -> void:
	var delta := (to + WRIST - MOUNT).limit_length(2.0 * LENGTH - 0.01)
	var side := Vector3(-delta.z, 0, delta.x).normalized()
	if side.length_squared() < 0.5: side = Vector3.RIGHT
	var up := side.cross(delta).normalized()
	var elbow := MOUNT + delta * 0.5 + up * sqrt(maxf(LENGTH * LENGTH - delta.length_squared() * 0.25, 0.0))
	pivot.basis = Basis(side, Vector3.UP, side.cross(Vector3.UP))
	_align(boom, MOUNT, elbow, side)
	_align(link, elbow, MOUNT + delta, side)
	hand.position = MOUNT + delta - WRIST
	var gaze := face - hand.position
	var yaw := atan2(-gaze.x, -gaze.z)
	_angle = lerp_angle(_angle, yaw, 1.0 - exp(-dt * turn))
	hand.rotation.y = _angle
	var pitch := clampf(atan2(gaze.y - 0.32, maxf(0.15, Vector2(gaze.x, gaze.z).length())), -0.73, 0.47)
	head.rotation = head.rotation.lerp(Vector3(pitch + nod, clampf(angle_difference(_angle, yaw), -0.7, 0.7), tilt), 1.0 - exp(-dt * 10.0))


func _align(n: Node3D, from: Vector3, to: Vector3, side: Vector3) -> void:
	var axis := (to - from).normalized()
	n.transform = Transform3D(Basis(side, axis, side.cross(axis)), from)
