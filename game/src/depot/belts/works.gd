extends RefCounted
## Stationary steelwork and rollers. The two treads scroll by distance, not
## shader time, so a stopped line holds its seam precisely under the cat.

const Course := preload("res://src/depot/belts/course.gd")
const Steel := preload("res://src/depot/steel.gd")
const Depot := preload("res://src/depot/depot.gd")
const Carton := preload("res://src/depot/carton.gd")
const Contacts := preload("res://src/depot/floor_contacts.gd")
const STEP_SIZE := Vector3(1.27, 1.0, 1.06)

var _paint := Steel.paint(Color.WHITE, 0.65)
var _steel := Steel.bare()
var _rubber := Steel.rubber()
var _warning := Steel.stripes()
var _glow := Steel.screen(Color("ff7017"), 3.0)
var _bulb := Steel.screen(Color("83ffc7"), 1.6).duplicate() as ShaderMaterial
var _belt := Steel.own("belt")
var _posts := []
var _pusher: MeshInstance3D
var _time := 0.0
var _phase := Vector2.ZERO
var _moving := true


func build(depot: Node3D, route: Course) -> void:
	await depot.shell.draw("Conveyors", &"infeed", func(k: Kit) -> void:
		k.shift = false
		for line in route.lines: _section(k, line)
	)
	depot.shell.solid(&"infeed", _posts, &"metal")
	await depot.shell.draw("Spiral", &"tower", _tower)
	depot.shell.solid(&"tower", [[Vector3(0.51, 8.65, 0.51), Vector3(0, 4.325, -2)],
			[Vector3(1.6, 0.15, 1.6), Vector3(0, 8.725, -2)]], &"metal")
	depot.light.beacon(&"crown", Depot.at(0, 8.93, -2), Color("ff951d"))
	depot.light.fill(&"tower", Depot.at(0, 9.3, -2), Color("ff9741"), 5.0, 5.0)
	await depot.breath()
	var k := Kit.new()
	k.box(Vector3(0.09, 0.26, 0.86), Vector3.ZERO, _warning)
	k.box(Vector3(0.03, 0.22, 0.8), Vector3(-0.055, 0, 0), _rubber)
	k.rod(Vector3.ZERO, Vector3(1.1, 0, 0), 0.035, _steel)
	_pusher = k.build(depot.zone(&"infeed"), "Diverter", Transform3D(Basis.IDENTITY, Depot.at(-3.87, 1.155, 7)))
	k = Kit.new()
	k.tint = Steel.ORANGE
	k.box(Vector3(0.56, 0.33, 0.42), Depot.at(-3.42, 1.13, 7), _paint)
	k.box(Vector3(0.13, 1.03, 0.13), Depot.at(-3.42, 0.515, 7), _paint)
	k.tint = Color.WHITE
	k.cylinder(0.048, 0.071, Depot.at(-3.42, 1.29, 7), _glow)
	k.build(depot.zone(&"infeed"), "DiverterPost")
	Kit.solid(depot.zone(&"infeed"), Vector3(0.32, 1.3, 0.32), Depot.at(-3.42, 0.65, 7), &"metal")
	# A step to get back up from the floor, clear of the label bank and scanner arch.
	var size := STEP_SIZE
	var at := Transform3D(Basis.IDENTITY, Depot.at(-1.14, 0, 14.9))
	k = Kit.new()
	Carton.into(k, at, size, {"seed": 11, "hole": true, "worn": 0.7})
	k.build(depot.zone(&"infeed"), "Step")
	Kit.solid(depot.zone(&"infeed"), size, at.translated(Vector3.UP * 0.5), &"paper")
	var feet := Contacts.new()
	feet.setup(_posts.size() + 3)
	feet.put(0, at.origin, Vector2(size.x, size.z), 0.49)
	feet.put(1, Depot.MIDDLE + Course.CENTRE, Vector2(1.04, 1.04), 0.52, true)
	feet.put(2, Depot.at(0, 0, 5), Vector2(0.55, 0.55), 0.32, true)
	for i in _posts.size():
		feet.put(i + 3, Depot.MIDDLE + _posts[i][1], Vector2(0.194, 0.194), 0.215)
	depot.zone(&"infeed").add_child(feet)


func _section(k: Kit, line: Dictionary) -> void:
	var l: float = line.end - line.from
	var h := l * 0.5
	var mid := k.frame
	k.frame = mid * line.frame
	k.tint = Steel.DARK
	k.box(Vector3(1.01, 0.114, l - 0.06), Vector3(0, -0.07, 0), _paint, 0.008)
	k.tint = Color(1.0 if line.gear > 1.0 else 0.0, 0, 0)
	k.quad(Vector3(-0.5, 0, -h), Vector3(0.5, 0, -h), Vector3(0.5, 0, h), Vector3(-0.5, 0, h), _belt)
	k.tint.g = 1.0
	for sign_: float in [-1.0, 1.0]:
		var roller := func(u: float, v: float) -> Vector3:
			var a := TAU * v
			return Vector3(u - 0.5, -0.061 + cos(a) * 0.06, sign_ * h + sin(a) * 0.06)
		k.sheet(1, 16, roller, Vector3.ZERO, _belt, Vector2(1.0, TAU * 0.06))
		k.tint = Steel.YELLOW
		k.box(Vector3(0.049, 0.153, l - 0.05), Vector3(sign_ * 0.525, -0.056, 0), _paint, 0.005)
		k.tint = Steel.DARK
		k.box(Vector3(0.034, 0.022, l - 0.05), Vector3(sign_ * 0.546, -0.091, 0), _rubber, 0.003)
		for j in ceili(l / 1.15):
			var z := -h + 0.11 + j * 1.15
			k.tint = Color.WHITE
			k.cylinder(0.016, 0.012, Kit.put(0.549 * sign_, -0.045, z, 0, 0, -sign_ * 90), _steel)
		k.tint = Color(1.0 if line.gear > 1.0 else 0.0, 1, 0)
	# A short level transfer shares the drive and legs of its neighbours.
	if l < 1.0:
		k.frame = mid
		k.tint = Color.WHITE
		return
	k.tint = Steel.BLUE
	k.box(Vector3(0.32, 0.26, 0.43), Vector3(0.70, -0.13, -h + 0.66), _paint, 0.032)
	k.tint = Color.WHITE
	k.box(Vector3(0.019, 0.07, 0.31), Vector3(0.864, -0.09, -h + 0.66), _warning)
	k.cylinder(0.047, 0.067, Vector3(0.70, 0, -h + 0.66), _bulb)
	for j in 5:
		k.box(Vector3(0.032, 0.014, 0.17), Vector3(0.595 + j * 0.053, 0.003, -h + 0.5), _rubber, 0.002)
	k.frame = mid
	var pairs := maxi(1, ceili(l / 4.3))
	for j in pairs:
		var at: Vector3 = line.a.lerp(line.b, (float(j) + 0.5) / pairs)
		if at.x < -3 and absf(at.z - 7.0) < 0.7: at.z -= 0.91
		var axis: Vector3 = line.frame.basis.x
		var y := at.y - 0.195
		var a := at + axis * 0.455
		var b := at - axis * 0.455
		k.tint = Steel.BLUE
		for p: Vector3 in [a, b]:
			var base := Vector3(p.x, 0, p.z)
			_posts.append([Vector3(0.077, y, 0.077), base + Vector3.UP * y * 0.5])
			_stanchion(k, base, y)
		Steel.rail(k, a - Vector3.UP * 0.17, b - Vector3.UP * 0.17, _paint, 0.085)
		if y > 2.6:
			Steel.rail(k, a - Vector3.UP * 0.24, b - Vector3.UP * 1.35, _paint, 0.046)
			Steel.rail(k, b - Vector3.UP * 0.24, a - Vector3.UP * 1.35, _paint, 0.046)
	k.tint = Color.WHITE


func _stanchion(k: Kit, base: Vector3, height: float) -> void:
	var saved := k.frame
	k.frame = saved * Transform3D(Basis.IDENTITY, base)
	# The adjustment socket bridges the 68 mm between leg and bed.
	k.tint = Steel.BLUE
	k.box(Vector3(0.077, height, 0.077), Vector3.UP * height * 0.5, _paint)
	k.box(Vector3(0.090, 0.170, 0.090), Vector3.UP * (height - 0.010), _paint, 0.003)
	k.box(Vector3(0.19, 0.021, 0.19), Vector3.UP * 0.0175, _paint, 0.002)
	k.box(Vector3(0.096, 0.047, 0.096), Vector3.UP * 0.050, _paint, 0.003)
	k.tint = Color.WHITE
	k.box(Vector3(0.194, 0.007, 0.194), Vector3.UP * 0.0035, _rubber)
	for x: float in [-0.066, 0.066]:
		for z: float in [-0.066, 0.066]:
			Steel.bolt(k, Kit.put(x, 0.028, z), 0.023)
	# Stripes supplies both colours. Tinting the sleeve blue hid the yellow.
	k.box(Vector3(0.091, 0.27, 0.091), Vector3.UP * 0.22, _warning, 0.002)
	for y: float in [0.087, 0.352]:
		k.box(Vector3(0.093, 0.009, 0.093), Vector3.UP * y, _rubber)
	k.frame = saved
	k.tint = Steel.BLUE


func _tower(k: Kit) -> void:
	var c := Course.CENTRE
	k.tint = Color("d2d5ce")
	k.cylinder(0.32, 8.66, c, _paint, 0.009)
	k.cylinder(0.97, 0.15, c + Vector3.UP * 8.65, _paint, 0.018)
	k.tint = Steel.ORANGE
	k.cylinder(0.52, 0.29, c, _paint, 0.018)
	k.cylinder(0.99, 0.08, c + Vector3.UP * 8.67, _paint, 0.012)
	k.tint = Color.WHITE
	k.cylinder(0.59, 0.13, c + Vector3.UP * 8.8, _glow)
	k.sheet(4, 128, func(u: float, v: float) -> Vector3: return Course.curve(v, 2.5 - u), Vector3.ZERO, _steel, Vector2(1, Course.HELIX), 0.042)
	for r: float in [1.49, 2.51]:
		var inside := r < 2.0
		k.tint = Color("e2e3d9")
		k.sheet(1, 128, func(u: float, v: float) -> Vector3:
			return Course.curve(v, r) + Vector3.UP * (-0.095 + (u if inside else 1.0 - u) * 0.31),
			Vector3.ZERO, _paint, Vector2(0.31, Course.HELIX), 0.024)
		var rim := []
		for i in 129:
			var p := Course.curve(i / 128.0, r)
			rim.append(p + Vector3.UP * 0.22)
			if i % 8 == 0:
				k.tint = Steel.ORANGE
				Steel.rail(k, p + Vector3.DOWN * 0.1, p + Vector3.UP * 0.225, _paint, 0.054)
				k.tint = Color("e2e3d9")
		k.tint = Steel.YELLOW
		k.tube(rim, 0.022, Kit.HERE, _paint, false, 1, 7)
	for i in 16:
		var t := i / 16.0
		var p := Course.curve(t, 2.45) - Vector3.UP * 0.105
		var base := Vector3(c.x, p.y, c.z)
		k.tint = Color("babfbf")
		Steel.rail(k, base, p, _paint, 0.125)
		Steel.rail(k, base - Vector3.UP * 0.62, base.lerp(p, 0.71), _paint, 0.072)
		if i % 2 == 0:
			k.tint = Steel.ORANGE
			k.cylinder(0.355, 0.22, base - Vector3.UP * 0.09, _paint)


func shove() -> void:
	_time = Course.PUSH_CYCLE


func tick(v: float, dt: float) -> void:
	if v != 0.0:
		_phase = (_phase + Vector2(v, v * Course.FAST) * dt).posmod(2.4)
		_belt.set_shader_parameter("travel", _phase)
	if _moving != (v != 0.0):
		_moving = v != 0.0
		_bulb.set_shader_parameter("power", 1.6 if _moving else 0.03)
	if _time > 0.0 and _moving:
		_time = maxf(_time - dt, 0.0)
		_pusher.position.x = Depot.MIDDLE.x - 3.87 - 1.02 * smoothstep(0, 0.46, _time) * smoothstep(Course.PUSH_CYCLE, 0.52, _time)
