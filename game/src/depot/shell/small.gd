extends RefCounted
## The small things that make it true. People were here until six o'clock: a broom, a vest on its hook, a cup with a dead tea bag, a clock that stands at five to three, and one paper star for Christmas.

const Steel := preload("res://src/depot/steel.gd")
const Carton := preload("res://src/depot/carton.gd")
const CAGES := [[-5.2, 20.1, 4.0, 2], [-4.35, 20.15, -3.0, 0], [-3.45, 20.05, 7.0, 3], [2.6, 20.1, -5.0, 1]]          ## x, z, turn, layers of cartons in it

var _paint: Material
var _bare: Material
var _rubber: Material
var _cloth: Material
var _china: Material
var _wood: Material
var _star: ShaderMaterial


func build(shell: Node3D) -> void:
	_paint = Steel.paint(Color.WHITE, 0.35)
	_bare = Steel.bare()
	_rubber = Steel.rubber()
	_cloth = Mats.of("cotton")
	_china = Mats.of("glazed_ceramic")
	_wood = Mats.of("birch")
	Carton.Shape.board("carton")
	_star = Steel.own("beam_lamp")
	_star.set_shader_parameter("power", 3.0)
	await shell.draw("Small", &"gate", _all)
	await shell.draw("Parked", &"gate", _parked)
	var parked := []
	for c: Array in CAGES: parked.append([Vector3(0.74, 1.72, 0.84), Kit.put(c[0], 0.86, c[1], c[2])])
	parked.append([Vector3(1.2, 1.30, 0.82), Vector3(11.0, 0.65, 20.0)])
	shell.solid(&"gate", parked, &"metal")
	shell.solid(&"gate", [[Vector3(1.3, 0.05, 0.42), Vector3(-10.95, 0.88, 20.6)], [Vector3(0.34, 0.6, 0.34), Vector3(4.6, 0.3, 20.55)]], &"wood")
	var gate: Node3D = shell.depot.call(&"zone", &"gate")
	Steel.sign(gate, "NO DOGS", Kit.put(-28.0 - 0.6, 2.2, 20.80, 180), Vector2(0.62, 0.20), Color(0.93, 0.92, 0.88), Color(0.52, 0.05, 0.035))


func _all(k: Kit) -> void:
	_extinguisher(k, Vector3(17.42, 0.62, 12.6))
	_extinguisher(k, Vector3(-17.42, 0.62, -3.2))
	_hose(k, Vector3(4.6, 1.45, 20.74))
	_broom(k)
	_table(k)
	_vest(k, Vector3(-10.3, 1.62, 20.78))
	_clock(k, Vector3(6.4, 6.1, -20.86))
	_paper_star(k, Vector3(2.35, 6.25, -16.95))
	# a box with switches at every second column, with its pipe up to the tray
	for z: float in [-13.125, -2.625, 7.875]:
		k.tint = Color("7f8688")
		k.box(Vector3(0.12, 0.42, 0.30), Vector3(17.52, 1.5, z), _paint, 0.012)
		k.rod(Vector3(17.55, 1.7, z), Vector3(17.55, 10.4, z), 0.014, _bare, 0)
		k.tint = Color("a51d16")
		k.cylinder(0.022, 0.03, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(17.47, 1.58, z)), _paint)


func _extinguisher(k: Kit, at: Vector3) -> void:
	k.tint = Color("a81a14")
	k.lathe([[0, 0], [0.070, 0], [0.076, 0.02], [0.076, 0.40], [0.055, 0.46], [0.022, 0.49], [0.022, 0.52], [0, 0.52]], at, _paint, 0.006, 24)
	k.tint = Color("202224")
	k.box(Vector3(0.05, 0.05, 0.03), at + Vector3(0, 0.54, 0), _paint, 0.006)
	k.box(Vector3(0.022, 0.014, 0.13), at + Vector3(0, 0.575, 0.04), _paint, 0.004)
	Steel.cable(k, [at + Vector3(0, 0.53, 0.02), at + Vector3(0, 0.50, 0.10), at + Vector3(0, 0.30, 0.10), at + Vector3(0, 0.12, 0.085)], 0.018)


func _hose(k: Kit, at: Vector3) -> void:
	k.tint = Color("a81a14")
	var lie := Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), at)
	k.lathe([[0, 0], [0.30, 0], [0.31, 0.012], [0.31, 0.022], [0.09, 0.03], [0.09, 0.17], [0.31, 0.178], [0.31, 0.188], [0.30, 0.20], [0, 0.20]], lie, _paint, 0.004, 36)
	for i in 5: _ring(k, at + Vector3(0, 0, -0.05 - i * 0.027), 0.255 - 0.006 * (i % 2), 0.013)
	Steel.cable(k, [at + Vector3(0.25, 0, -0.1), at + Vector3(0.27, -0.45, -0.1), at + Vector3(0.18, -0.75, -0.13), at + Vector3(0.05, -0.55, -0.16)], 0.025)


func _ring(k: Kit, at: Vector3, r: float, thick: float) -> void:
	var line := []
	for i in 25: line.append(at + Vector3(cos(TAU * i / 24.0) * r, sin(TAU * i / 24.0) * r, 0))
	k.tube(line, thick, Kit.HERE, _rubber, false, 0, 6)


func _broom(k: Kit) -> void:
	# it leans beside the switches, and its bristles have a side by now
	k.tint = Color("c79a5b")
	k.rod(Vector3(5.55, 0.10, 20.35), Vector3(5.72, 1.45, 20.78), 0.013, _wood)
	k.tint = Color("8f2c1e")
	var head := Kit.put(5.55, 0.10, 20.34, 4, -16)
	k.box(Vector3(0.42, 0.035, 0.065), head, _paint, 0.01)
	k.tint = Color("2f3438")
	for i in 40:
		var x := -0.20 + i * 0.0102
		k.rod(head * Vector3(x, -0.015, -0.015), head * Vector3(x * 1.08, -0.085, -0.03 + 0.008 * sin(i * 2.7)), 0.0035, _rubber, 0)
		k.rod(head * Vector3(x, -0.015, 0.015), head * Vector3(x * 1.08, -0.085, 0.004 + 0.008 * sin(i * 1.9)), 0.0035, _rubber, 0)


func _table(k: Kit) -> void:
	k.tint = Color("b08a58")
	k.box(Vector3(1.3, 0.03, 0.42), Vector3(-10.95, 0.89, 20.6), _wood, 0.004)
	k.tint = Color("70777a")
	for x: float in [-11.5, -10.4]: Steel.rail(k, Vector3(x, 0.875, 20.42), Vector3(x, 0.5, 20.78), _paint, 0.025)
	# the cup. The tea bag was a good idea in November
	var c := Vector3(-11.25, 0.905, 20.52)
	k.tint = Color("dfe0da")
	k.lathe([[0, 0.004], [0.030, 0], [0.036, 0.006], [0.039, 0.085], [0.0365, 0.087], [0.034, 0.012], [0, 0.010]], c, _china, 0.002, 24)
	k.tube([c + Vector3(0.038, 0.07, 0), c + Vector3(0.062, 0.062, 0), c + Vector3(0.060, 0.035, 0), c + Vector3(0.037, 0.025, 0)], 0.0045, Kit.HERE, _china)
	k.tint = Color("3a1d0c")
	k.lathe([[0, 0.020], [0.0345, 0.020]], c, _china, 0.0, 20)
	k.tint = Color("7a4a24")
	k.box(Vector3(0.030, 0.008, 0.026), c + Vector3(0.006, 0.024, 0.004), _cloth, 0.003)
	k.tint = Color("efe9da")
	k.rod(c + Vector3(0.004, 0.026, 0), c + Vector3(-0.0395, 0.087, 0.004), 0.0007, _cloth, 0)
	k.rod(c + Vector3(-0.0395, 0.087, 0.004), c + Vector3(-0.044, 0.045, 0.006), 0.0007, _cloth, 0)
	k.box(Vector3(0.0015, 0.022, 0.020), c + Vector3(-0.0445, 0.035, 0.006), _cloth, 0.0)
	# a list nobody has signed, and a pen on a string
	k.tint = Color("8a6239")
	k.box(Vector3(0.23, 0.004, 0.32), Kit.put(-10.85, 0.907, 20.58, 14), _paint, 0.002)
	k.tint = Color("e8e6de")
	k.box(Vector3(0.205, 0.0015, 0.285), Kit.put(-10.852, 0.9105, 20.585, 13), _cloth, 0.0)
	k.tint = Color("274a9a")
	k.rod(Vector3(-10.62, 0.910, 20.50), Vector3(-10.52, 0.910, 20.60), 0.004, _paint)


## It hangs by its collar: two shoulders, the open front between them, two silver bands.
func _vest(k: Kit, at: Vector3) -> void:
	k.tint = Color.WHITE
	k.tube([at + Vector3(0, 0.03, 0.02), at + Vector3(0, 0.02, -0.05), at + Vector3(0, 0.05, -0.065)], 0.005, Kit.HERE, _bare)
	# the back, seen between the open fronts and above them
	k.tint = Color("a9b114")
	k.sheet(16, 10, func(u: float, v: float) -> Vector3:
		var x := (0.5 - u) * 2.0
		var rim := lerpf(0.185, 0.215, smoothstep(0.0, 0.5, v)) - 0.040 * exp(-pow((v - 0.20) * 6.0, 2.0))
		return at + Vector3(x * rim, 0.012 - 0.065 * x * x * (1.0 - v) - 0.65 * v, -0.022 + 0.008 * sin(x * 9.0) * v), Kit.HERE, _cloth, Vector2(0.42, 0.66), 0.002)
	for side: float in [-1.0, 1.0]:
		var half := func(u: float, v: float) -> Vector3:
			# u from the open front to the side, v from the shoulder to the hem
			var front := lerpf(0.035, 0.012, v) + 0.030 * smoothstep(0.30, 0.0, v)
			var rim := lerpf(0.185, 0.225, smoothstep(0.0, 0.5, v)) - 0.045 * exp(-pow((v - 0.20) * 6.0, 2.0))
			var x := lerpf(front, rim, u) * (1.0 - 0.06 * v)
			var y := -0.01 - 0.055 * u * u * (1.0 - v) - 0.64 * v - 0.012 * sin(u * 7.0 + side)
			var fold := (0.014 * sin(u * 15.0 + side * 2.0 + v * 2.5) + 0.006 * sin(u * 37.0)) * smoothstep(0.0, 0.5, v)
			return at + Vector3(side * x, y, -0.050 + fold + 0.03 * u * u)
		for a: Array in [[0.0, 0.42, Color("d6e018")], [0.42, 0.51, Color("cfd3d4")], [0.51, 0.72, Color("d6e018")], [0.72, 0.81, Color("cfd3d4")], [0.81, 1.0, Color("d6e018")]]:
			k.tint = a[2]
			k.sheet(18, 7, func(u: float, v: float) -> Vector3: return half.call(1.0 - u if side > 0.0 else u, lerpf(a[0], a[1], v)), Kit.HERE, _cloth, Vector2(0.21, 0.66 * (a[1] - a[0])), 0.002)


func _clock(k: Kit, at: Vector3) -> void:
	var lie := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), at)
	k.tint = Color("2a2d30")
	k.lathe([[0, 0], [0.42, 0], [0.43, 0.01], [0.43, 0.06], [0.40, 0.065], [0.395, 0.045]], lie, _paint, 0.004, 48)
	k.tint = Color("e6e4dc")
	k.lathe([[0, 0.044], [0.398, 0.044]], lie, _paint, 0.0, 48)
	k.tint = Color("1b1c1e")
	for i in 12:
		var a := TAU * i / 12.0
		k.box(Vector3(0.022 if i % 3 else 0.034, 0.075, 0.004), Transform3D(Basis(Vector3.BACK, -a), at + Vector3(sin(a) * 0.335, cos(a) * 0.335, 0.047)), _paint, 0.0)
	# five to three
	for h: Array in [[TAU * (2.0 + 55.0 / 60.0) / 12.0, 0.20, 0.030], [TAU * 55.0 / 60.0, 0.31, 0.020]]:
		k.box(Vector3(h[2], h[1] + 0.06, 0.005), Transform3D(Basis(Vector3.BACK, -h[0]), at + Vector3(sin(h[0]), cos(h[0]), 0) * (h[1] * 0.5 - 0.03) + Vector3(0, 0, 0.055)), _paint, 0.0)


## Folded paper with seven points and a bulb in it, on a string in the window of the control room.
func _paper_star(k: Kit, at: Vector3) -> void:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := 14
	for side: float in [1.0, -1.0]:
		for i in c:
			var a := TAU * i / c
			var b := TAU * (i + 1) / c
			var p := at + Vector3(sin(a), cos(a), 0) * (0.34 if i % 2 == 0 else 0.135)
			var q := at + Vector3(sin(b), cos(b), 0) * (0.34 if i % 2 == 1 else 0.135)
			var top := at + Vector3(0, 0, 0.085 * side)
			var tri := [top, p, q] if side > 0.0 else [top, q, p]
			v.append_array(tri)
			var out: Vector3 = (tri[2] - tri[0]).cross(tri[1] - tri[0]).normalized()
			n.append_array([out, out, out])
	for i in range(0, v.size(), 3):
		# each fold lets another share of the light through
		var bright := 0.55 + 0.45 * absf(n[i].x * 0.8 + n[i].y * 0.6)
		k.tint = Color(1.0 * bright, 0.56 * bright, 0.22 * bright, 0.0)
		k.raw(_star, k.frame, v.slice(i, i + 3), n.slice(i, i + 3), PackedVector4Array([Vector4(1, 0, 0, 1), Vector4(1, 0, 0, 1), Vector4(1, 0, 0, 1)]), PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]), PackedVector3Array([Vector3(0, 1, 2)]))
	k.tint = Color("2a2a2a")
	k.rod(at + Vector3(0, 0.33, 0), Vector3(at.x, 6.9, at.z), 0.002, _rubber, 0)


# --- what stands by the wall until tomorrow ---

func _parked(k: Kit) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for c: Array in CAGES: _cage(k, Kit.put(c[0], 0, c[1], c[2]), c[3], rng)
	for i in 9: _pallet(k, Kit.put(11.0 + rng.randf_range(-0.03, 0.03), i * 0.144, 20.0 + rng.randf_range(-0.03, 0.03), rng.randf_range(-3.0, 3.0)))


## A cage on four wheels, open to the hall, with a shelf of wire and what the last tour has left in it.
func _cage(k: Kit, at: Transform3D, layers: int, rng: RandomNumberGenerator) -> void:
	var was := k.frame
	k.frame = was * at
	k.tint = Color("b9bec0")
	for x: float in [-0.35, 0.35]:
		for z: float in [-0.40, 0.40]:
			k.rod(Vector3(x, 0.17, z), Vector3(x, 1.72, z), 0.012, _bare)
			k.cylinder(0.055, 0.035, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(x + 0.0175, 0.055, z)), _rubber, 0.006)
			k.box(Vector3(0.06, 0.05, 0.05), Vector3(x, 0.135, z), _bare, 0.004)
		for i in 8: k.rod(Vector3(x, 0.17, -0.31 + i * 0.09), Vector3(x, 1.70, -0.31 + i * 0.09), 0.0035, _bare, 0)
		for y: float in [0.17, 0.55, 0.95, 1.35, 1.71]: k.rod(Vector3(x, y, -0.40), Vector3(x, y, 0.40), 0.006, _bare, 0)
	for i in 7: k.rod(Vector3(-0.26 + i * 0.088, 0.17, 0.40), Vector3(-0.26 + i * 0.088, 1.70, 0.40), 0.0035, _bare, 0)
	for y: float in [0.17, 0.95, 1.71]: k.rod(Vector3(-0.35, y, 0.40), Vector3(0.35, y, 0.40), 0.006, _bare, 0)
	k.tint = Color("4a6f8f")
	k.box(Vector3(0.70, 0.022, 0.80), Vector3(0, 0.175, 0), _paint, 0.004)
	var y := 0.187
	for i in layers:
		var s := Vector3(0.60, [0.45, 0.30, 0.42][i % 3], 0.45)
		Carton.into(k, Kit.put(rng.randf_range(-0.02, 0.02), y, rng.randf_range(0.0, 0.12), rng.randf_range(-6.0, 6.0)), s, {"seed": rng.randi() % 256})
		y += s.y
	k.frame = was


func _pallet(k: Kit, at: Transform3D) -> void:
	var was := k.frame
	k.frame = was * at
	k.tint = Color("a3865f")
	for i in 7: k.box(Vector3(1.2, 0.022, 0.095), Vector3(0, 0.133, -0.35 + i * 0.1167), _paint, 0.003)
	for z: float in [-0.35, 0.0, 0.35]:
		k.box(Vector3(1.2, 0.022, 0.095), Vector3(0, 0.011, z), _paint, 0.003)
		for x: float in [-0.53, 0.0, 0.53]: k.box(Vector3(0.14, 0.10, 0.09), Vector3(x, 0.072, z), _paint, 0.004)
	k.frame = was
