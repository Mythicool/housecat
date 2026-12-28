extends RefCounted
## Behind the open door: the back of a white van with its doors open, and a yard in deep snow below one sodium lamp. The ground lies 1 m lower, as at every ramp.

const Steel := preload("res://src/depot/steel.gd")
const Depot := preload("res://src/depot/depot.gd")
const Ground := preload("res://src/depot/shell/ground.gd")
const Deck := preload("res://src/depot/shell/dock_deck.gd")
const Lining := preload("res://src/depot/shell/van_lining.gd")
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
var _lens: Material
var _lining: Lining
var _deck: Deck


func build(shell: Node3D) -> void:
	_paint = Steel.paint(Color.WHITE, 0.25)
	_bare = Steel.bare()
	_rubber = Steel.rubber()
	_snow = Steel.own("yard")
	_glow = Steel.own("beam_lamp")
	_glow.set_shader_parameter("power", 7.0)
	_lens = Steel.own("tail_lens")
	_lining = Lining.new()
	_deck = Deck.new()
	await shell.draw("Levellers", &"gate", _deck.plates, false)
	await shell.draw("Van", &"gate", _van)
	await shell.draw("Yard", &"gate", _yard, false)
	var centre := Depot.at(X, 1.0, FROM + LONG * 0.5)
	Ground.flakes(shell, "Snowfall", 700, Vector3(-19.5, -1.0, 21.9), Vector3(11.0, 7.5, 13.0),
			{"shelter": centre, "half_size": Vector3(1.054, 1.095, LONG * 0.5)})
	# A cool pool at the step and a warmer light over the waiting parcel.
	shell.depot.light.fill(&"van_step", Depot.at(X, 1.80, Lining.LAMP_Z[0]), Lining.LAMP_TINT[0], 1.22, 3.05)
	shell.depot.light.fill(&"van_hold", Depot.at(X, 1.80, Lining.LAMP_Z[1]), Lining.LAMP_TINT[1], 1.03, 2.74)
	# Reflected light reaches the folded doors, the cat's back and the shelf.
	shell.depot.light.fill(&"van_bounce", Depot.at(X + 0.49, 1.19, 20.53), Color("e5ecff"), 0.31, 3.06)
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
	k.box(Vector3(2.04, 0.06, LONG), Vector3(X, HIGH + 0.07, mid), _paint, 0.02)
	k.tint = Color("b8bcbb")
	k.box(Vector3(2.0, HIGH, 0.05), Vector3(X, HIGH * 0.5, FROM + LONG - 0.05), _paint, 0.01)
	k.tint = Color.WHITE
	_lining.draw(k)
	var hall := k.frame
	k.frame = hall * Kit.put(X, 0, FROM)
	_deck.bed(k, LONG)
	_rear(k)
	k.frame = hall
	k.tint = Color.WHITE
	for x: float in [-0.7, 0.7]: k.cylinder(0.33, 0.22, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(X + x + 0.11, LOW + 0.33, FROM + 0.95)), _rubber, 0.03)


# Work in a frame at the centre of the rear step. The load opening has two
# lips, with the seal just inboard of the ridge of the steel pressing.
func _rear(k: Kit) -> void:
	k.tint = Color("e2e4df")
	k.box(Vector3(2.077, 0.168, 0.119), Vector3(0, 2.008, 0.032), _paint, 0.036)
	k.tint = Color.WHITE
	k.box(Vector3(1.865, 0.028, 0.043), Vector3(0, 1.926, 0.041), _rubber, 0.013)
	k.box(Vector3(2.112, 0.167, 0.19), Vector3(0, -0.109, -0.012), _rubber, 0.035)
	k.box(Vector3(0.346, 0.057, 0.03), Vector3(0, 2.032, -0.032), _rubber, 0.013)
	k.tint = Color("941108")
	k.box(Vector3(0.317, 0.036, 0.016), Vector3(0, 2.032, -0.045), _lens, 0.008)
	var centre := k.frame
	for s: float in [-1.0, 1.0]:
		k.tint = Color("d8ddd9")
		k.box(Vector3(0.134, 2.064, 0.121), Vector3(s * 0.978, 1.01, 0.033), _paint, 0.028)
		k.tint = Color.WHITE
		k.box(Vector3(0.032, 1.949, 0.04), Vector3(s * 0.91, 0.965, 0.042), _rubber, 0.014)
		k.box(Vector3(0.023, 1.94, 0.015), Vector3(s * 0.929, 0.961, -0.018), _rubber, 0.007)
		k.box(Vector3(0.073, 0.061, 0.021), Vector3(s * 0.827, 1.968, -0.029), _bare)
		k.tint = Color("e32413")
		k.box(Vector3(0.081, 0.041, 0.025), Vector3(s * 0.916, 2.031, -0.026), _lens, 0.011)
		_lights(k, s * 0.984)
		for y: float in [0.158, 1.073, 1.779]:
			_hinge(k, s, y)
		k.frame = centre * Kit.put(s * 1.188, 0, 0.507, s * -10.0)
		_door(k, s)
		k.frame = centre


func _lights(k: Kit, x: float) -> void:
	k.tint = Color.WHITE
	k.box(Vector3(0.112, 0.61, 0.07), Vector3(x, 0.602, -0.037), _rubber, 0.025)
	for y: float in [0.32, 0.884]:
		Steel.bolt(k, Kit.put(x, y, -0.072, 0, -90), 0.011)
	# From bottom to top: reflector, reverse, running light and indicator.
	for glass: Array in [[0.390, 0.086, "a91212"], [0.481, 0.082, "867974"],
			[0.648, 0.235, "e41409"], [0.818, 0.090, "cb5805"]]:
		k.tint = Color(glass[2])
		k.box(Vector3(0.089, glass[1], 0.045), Vector3(x, glass[0], -0.073), _lens, 0.017)


func _hinge(k: Kit, s: float, y: float) -> void:
	k.tint = Color("939796")
	k.box(Vector3(0.077, 0.105, 0.026), Vector3(s * 1.001, y, -0.032), _paint, 0.008)
	k.box(Vector3(0.097, 0.033, 0.033), Vector3(s * 1.056, y, -0.043), _paint, 0.006)
	k.tint = Color.WHITE
	for h: float in [-0.032, 0.032]:
		Steel.bolt(k, Kit.put(s * 0.999, y + h, -0.045, 0, -90), 0.016)
	k.cylinder(0.016, 0.132, Vector3(s * 1.092, y - 0.066, -0.043), _bare, 0.003)
	for h: float in [-0.054, 0.021]:
		k.cylinder(0.023, 0.033, Vector3(s * 1.092, y + h, -0.043), _paint, 0.003)
		k.box(Vector3(0.191, 0.029, 0.024), Kit.put(s * 1.173, y + h + 0.016, 0.005, -s * 30.0), _paint, 0.006)
	k.box(Vector3(0.077, 0.123, 0.05), Vector3(s * 1.257, y, 0.061), _bare, 0.007)
	for h: float in [-0.035, 0.035]:
		Steel.bolt(k, Kit.put(s * 1.257, y + h, 0.036, 0, -90), 0.016)


func _door(k: Kit, s: float) -> void:
	k.tint = Color("d8dbd8")
	k.box(Vector3(0.086, 1.948, 0.938), Vector3(0, 0.998, 0), _paint, 0.023)
	k.tint = Color.WHITE
	k.box(Vector3(0.042, 1.89, 0.026), Vector3(-s * 0.015, 1, -0.467), _rubber, 0.011)
	k.box(Vector3(0.088, 0.158, 0.869), Vector3(0, 0.126, 0.01), _rubber, 0.017)
	k.box(Vector3(0.088, 0.091, 0.856), Vector3(0, 0.942, 0.006), _rubber, 0.013)
	for y: float in [0.53, 1.45]:
		k.tint = Color("c6cbc8")
		k.box(Vector3(0.101, 0.59, 0.724), Vector3(0, y, 0), _paint, 0.041)
		k.tint = Color("d8dbd8")
		k.box(Vector3(0.116, 0.533, 0.668), Vector3(0, y, 0), _paint, 0.04)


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
