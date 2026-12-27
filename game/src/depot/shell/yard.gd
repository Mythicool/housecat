extends RefCounted
## Behind the open door: the back of a white van with its doors open, and a yard in deep snow below one sodium lamp. The ground lies 1 m lower, as at every ramp.

const Steel := preload("res://src/depot/steel.gd")
const Ground := preload("res://src/depot/shell/ground.gd")
const X := -14.0                               ## the middle of the van
const FROM := 21.32                            ## its rear edge
const LONG := 3.4                              ## of its hold
const HALF := 0.92
const HIGH := 1.95
const LOW := -1.0

var _paint: Material
var _bare: Material
var _rubber: Material
var _snow: Material
var _glow: ShaderMaterial


func build(shell: Node3D) -> void:
	_paint = Steel.paint(Color.WHITE, 0.25)
	_bare = Steel.bare()
	_rubber = Steel.rubber()
	_snow = Steel.own("yard")
	_glow = Steel.own("beam_lamp")
	_glow.set_shader_parameter("power", 7.0)
	await shell.draw("Van", &"gate", _van)
	await shell.draw("Yard", &"gate", _yard, false)
	Ground.flakes(shell, "Snowfall", 700, Vector3(-19.5, -1.0, 21.9), Vector3(11.0, 7.5, 13.0))
	var w := [[Vector3(2.0, 0.3, LONG + 0.35), Vector3(X, -0.15, FROM + LONG * 0.5 - 0.17)], [Vector3(2.0, 0.12, LONG), Vector3(X, HIGH + 0.06, FROM + LONG * 0.5)], [Vector3(2.0, 2.2, 0.12), Vector3(X, 1.0, FROM + LONG)]]
	for side: float in [-1.0, 1.0]: w.append([Vector3(0.14, HIGH, LONG), Vector3(X + side * (HALF + 0.07), HIGH * 0.5, FROM + LONG * 0.5)])
	shell.solid(&"gate", w, &"metal")
	# beside and above the van stands air that nobody can pass
	var air := [[Vector3(3.4, 2.0, 0.2), Vector3(X, HIGH + 1.12, FROM + 0.1)]]
	for side: float in [-1.0, 1.0]: air.append([Vector3(0.6, 4.0, 0.2), Vector3(X + side * 1.38, 2.0, FROM + 0.1)])
	shell.solid(&"gate", air, &"metal")


func _van(k: Kit) -> void:
	var mid := FROM + LONG * 0.5
	k.tint = Color("e4e6e4")
	for side: float in [-1.0, 1.0]:
		k.box(Vector3(0.05, HIGH + 0.45, LONG), Vector3(X + side * (HALF + 0.10), HIGH * 0.5 - 0.12, mid), _paint, 0.02)
		k.box(Vector3(0.14, HIGH + 0.2, 0.07), Vector3(X + side * (HALF + 0.05), HIGH * 0.5, FROM + 0.02), _paint, 0.02)
		# the rear doors stand wide open, flat against the sides
		k.box(Vector3(0.05, HIGH, 0.90), Kit.put(X + side * (HALF + 0.30), HIGH * 0.5 + 0.02, FROM + 0.52, side * -9.0), _paint, 0.02)
		k.tint = Color("8d1510")
		k.box(Vector3(0.09, 0.42, 0.03), Vector3(X + side * (HALF + 0.05), 0.55, FROM - 0.025), _paint, 0.012)
		k.tint = Color("23272a")
		k.box(Vector3(0.04, 0.55, LONG - 0.2), Vector3(X + side * (HALF - 0.02), 0.32, mid), _paint, 0.004)          # plywood that has been kicked for years
		k.tint = Color("e4e6e4")
	k.box(Vector3(2.04, 0.06, LONG), Vector3(X, HIGH + 0.07, mid), _paint, 0.02)
	k.box(Vector3(2.0, 0.16, 0.07), Vector3(X, HIGH + 0.02, FROM + 0.02), _paint, 0.02)
	k.tint = Color("b8bcbb")
	k.box(Vector3(1.9, HIGH, 0.05), Vector3(X, HIGH * 0.5, FROM + LONG - 0.05), _paint, 0.01)
	k.tint = Color("5d5a54")
	k.box(Vector3(1.86, 0.03, LONG), Vector3(X, -0.012, mid), _paint, 0.002)
	k.tint = Color.WHITE
	for i in 7: k.box(Vector3(0.02, 0.005, LONG - 0.1), Vector3(X - 0.78 + i * 0.26, 0.004, mid), _bare, 0.001)
	k.box(Vector3(1.9, 0.14, 0.12), Vector3(X, -0.10, FROM - 0.02), _rubber, 0.02)
	for x: float in [-0.7, 0.7]: k.cylinder(0.33, 0.22, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(X + x + 0.11, LOW + 0.33, FROM + 0.95)), _rubber, 0.03)
	# straps on the wall
	Steel.cable(k, [Vector3(X - HALF + 0.03, 1.5, FROM + 1.1), Vector3(X - HALF + 0.05, 1.05, FROM + 1.25), Vector3(X - HALF + 0.03, 1.45, FROM + 1.5)], 0.03)


func _yard(k: Kit) -> void:
	k.sheet(50, 26, _land, Kit.HERE, _snow, Vector2(50, 20))
	# the lamp on its mast
	k.tint = Color("3a4044")
	k.tube([Vector3(-18.2, LOW, 28.9), Vector3(-18.2, 5.2, 28.9), Vector3(-17.8, 5.75, 28.75), Vector3(-16.9, 5.80, 28.6)], [0.075, 0.055, 0.045, 0.04], Kit.HERE, _paint)
	k.box(Vector3(0.62, 0.12, 0.24), Vector3(-16.75, 5.80, 28.58), _paint, 0.03)
	k.tint = Color(1.0, 0.52, 0.16, 0.0)
	k.box(Vector3(0.46, 0.03, 0.17), Vector3(-16.72, 5.73, 28.58), _glow, 0.01)
	# a fence, and houses across the street where somebody is still awake
	k.tint = Color("2a2e31")
	for i in 22: k.box(Vector3(0.05, 1.7, 0.05), Vector3(-29.0 + i * 1.5, LOW + 0.85, 34.6), _paint, 0.0)
	for y: float in [0.4, 0.62]: k.box(Vector3(33.0, 0.03, 0.03), Vector3(-13.0, y, 34.6), _paint, 0.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for i in 6:
		var x := -30.0 + i * 6.3
		var h := rng.randf_range(5.0, 8.5)
		k.tint = Color(0.050, 0.055, 0.075)
		k.box(Vector3(5.9, h, 0.5), Vector3(x, LOW + h * 0.5, 40.6), _paint, 0.0)
		k.tint = Color(0.40, 0.43, 0.50)
		k.box(Vector3(6.1, 0.22, 0.8), Vector3(x, LOW + h + 0.1, 40.5), _paint, 0.06)
		for j in 4:
			if rng.randf() > 0.42: continue
			k.tint = Color(0.16, 0.10, 0.045, 0.0) if rng.randf() < 0.7 else Color(0.05, 0.09, 0.13, 0.0)
			k.box(Vector3(0.7, 0.95, 0.04), Vector3(x - 2.0 + j * 1.3, LOW + rng.randf_range(1.6, h - 1.2), 40.33), _glow, 0.0)


static func _land(u: float, v: float) -> Vector3:
	var x := lerpf(-34.0, 20.0, u)
	var z := lerpf(21.25, 41.0, v)
	var y := LOW + 0.10 * sin(x * 0.7 + z * 0.31) * sin(z * 0.53) + 0.45 * smoothstep(30.0, 35.0, z)
	var rut := absf(absf(x - X - 0.0) - 0.78)
	if rut < 0.6: y -= 0.10 * (1.0 - smoothstep(0.1, 0.6, rut))
	return Vector3(x, y, z)
