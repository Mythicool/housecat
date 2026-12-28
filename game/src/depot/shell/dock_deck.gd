extends RefCounted
## The hinged lip rests on the van sill only at the open bay. The deck, its
## rails and the apron lie within a few millimetres of the existing walk plane.

const Steel := preload("res://src/depot/steel.gd")
const Walls := preload("res://src/depot/shell/walls.gd")
const PIVOT := 20.71
const START := 18.83
const BED := 0.002

var _steel := Steel.bare()
var _rubber := Steel.rubber()
var _tread := Steel.own("dock_plate")
var _floor := Steel.own("cargo_deck")


func plates(k: Kit) -> void:
	var hall := k.frame
	for door: Array in Walls.DOORS:
		k.frame = hall * Kit.put(door[0], 0.0, 0.0)
		_plate(k, door[1] > Walls.HIGH)
	k.frame = hall
	k.tint = Color.WHITE


func _plate(k: Kit, open: bool) -> void:
	# A recessed perimeter, with a fixed angle on each side of the leveller.
	k.tint = Color.WHITE
	k.box(Vector3(2.07, 0.032, 2.01), Vector3(0, -0.012, 19.77), _rubber)
	k.box(Vector3(2.06, 0.021, 0.032), Vector3(0, -0.003, START - 0.044), _steel, 0.003)
	for side: float in [-1.0, 1.0]:
		k.box(Vector3(0.042, 0.023, 1.93), Vector3(side * 1.009, -0.004, 19.772), _steel, 0.003)
		for z: float in [18.905, 19.768, 20.628]: _stud(k, side * 1.009, 0.0075, z)
	_tread_piece(k, 0.975, START, PIVOT - 0.023)
	# Interleaved knuckles across the width of the hinge.
	k.tint = Color.WHITE
	k.rod(Vector3(-0.975, -0.012, PIVOT), Vector3(0.975, -0.012, PIVOT), 0.018, _rubber)
	for i in 13:
		var x := (i - 6) * 0.148
		k.tint = Color("a4a5a2") if i % 2 else Color("ccccca")
		k.rod(Vector3(x - 0.071, -0.012, PIVOT), Vector3(x + 0.071, -0.012, PIVOT), 0.025, _steel)
	if not open: return
	_tread_piece(k, 0.855, PIVOT + 0.022, 21.375)
	k.tint = Color.WHITE
	k.box(Vector3(1.71, 0.012, 0.029), Vector3(0, 0.005, 21.386), _steel, 0.003)
	for x: float in [-0.72, -0.26, 0.26, 0.72]: _stud(k, x, 0.010, 21.335)


func _tread_piece(k: Kit, half: float, start: float, end: float) -> void:
	k.tint = Color("838480")
	k.box(Vector3(2.0 * half, 0.055, end - start), Vector3(0, -0.019, (start + end) * 0.5), _steel, 0.004)
	# Red stores the half width for the yellow paint on each edge.
	k.tint = Color(half, 1.0, 1.0)
	k.quad(Vector3(-half, 0.010, start), Vector3(half, 0.010, start),
			Vector3(half, 0.010, end), Vector3(-half, 0.010, end), _tread, Vector2(-half, start - PIVOT))


func _stud(k: Kit, x: float, y: float, z: float) -> void:
	k.tint = Color("818485")
	k.lathe([[0.014, 0], [0.010, 0.002], [0.0, 0.002]], Kit.put(x, y, z), _steel, 0.0, 10)
	k.tint = Color.WHITE
	k.lathe([[0.004, 0.0024], [0.0, 0.0024]], Kit.put(x, y, z), _rubber, 0.0, 6)


## Origin of this frame is the centre of the rear sill.
func bed(k: Kit, depth: float) -> void:
	k.tint = Color.WHITE
	k.box(Vector3(2.03, 0.068, depth), Vector3(0, BED - 0.034, depth * 0.5), _floor, 0.003)
	k.box(Vector3(1.87, 0.028, 0.13), Vector3(0, -0.008, 0.029), _steel)
	for side: float in [-1.0, 1.0]:
		# Seal the plywood to the floor, with drain channels inside the flange.
		k.box(Vector3(0.075, 0.049, depth), Vector3(side * 0.971, 0.021, depth * 0.5), _rubber, 0.005)
		k.box(Vector3(0.037, 0.009, depth - 0.2), Vector3(side * 0.92, 0.002, depth * 0.5), _steel)
		var x := side * 0.643
		k.box(Vector3(0.062, 0.008, depth - 0.30), Vector3(x, 0.001, depth * 0.5), _rubber, 0.002)
		for dx: float in [-0.021, 0.021]:
			k.box(Vector3(0.020, 0.009, depth - 0.305), Vector3(x + dx, 0.002, depth * 0.5), _steel, 0.002)
		for i in 32:
			var z := depth * 0.5 + (i - 15.5) * 0.096
			k.box(Vector3(0.032, 0.003, 0.056), Vector3(x, 0.0047, z), _steel, 0.0)
			if i % 5 == 0: _stud(k, x, 0.0063, z)
		for z: float in [0.22, 1.41, 2.96]: _anchor(k, x + 0.158 * side, z)


func _anchor(k: Kit, x: float, z: float) -> void:
	k.tint = Color.WHITE
	k.lathe([[0.063, 0.001], [0.060, 0.006], [0.047, 0.006], [0.045, 0.003]], Kit.put(x, 0, z), _steel, 0.0, 16)
	k.cylinder(0.047, 0.004, Vector3(x, 0, z), _rubber, 0.0)
	var centre := Vector3(x, 0.006, z)
	var loop := []
	for p: Vector2 in Kit.round_rect(0.055, 0.057, 0.015, 3):
		loop.append(centre + Vector3(p.x, 0, p.y))
	loop.append(loop[0])
	k.tube(loop, 0.004, Kit.HERE, _steel, true, 0, 7)
	k.box(Vector3(0.031, 0.012, 0.017), centre + Vector3(0, 0, 0.029), _steel)
