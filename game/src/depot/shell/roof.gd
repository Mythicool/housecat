extends RefCounted
## Eight trusses at y 11, the sheet of the roof with its skylight, lamps, pipes and trays. All of it hangs half in the dark.

const Steel := preload("res://src/depot/steel.gd")
const Walls := preload("res://src/depot/shell/walls.gd")
const Light := preload("res://src/depot/light.gd")
const DARK_LAMPS := [Vector3(-5.6, 10.3, 12.0), Vector3(5.6, 10.3, 12.0), Vector3(-5.6, 10.3, -11.0), Vector3(5.6, 10.3, -7.0), Vector3(-15.6, 10.3, 0.4), Vector3(15.8, 10.3, 9.6), Vector3(15.8, 10.3, -7.2), Vector3(-14.0, 10.3, 14.6), Vector3(0.6, 10.3, 16.6)]
const SKY := Color(0.50, 0.62, 0.82, 0.0)

var _paint: Material
var _bare: Material
var _rubber: Material
var _sheet: Material
var _glow: ShaderMaterial
var _sky: ShaderMaterial


func build(shell: Node3D) -> void:
	_paint = Steel.paint(Color.WHITE, 0.45)
	_bare = Steel.bare()
	_rubber = Steel.rubber()
	_sheet = Steel.own("wall")
	_glow = Steel.own("beam_lamp")
	_glow.set_shader_parameter("power", 26.0)
	_sky = Steel.own("beam_lamp")
	_sky.set_shader_parameter("power", 0.085)
	_sky.set_shader_parameter("spots", 1.0)
	var one := Kit.new()
	await shell.depot.call(&"aside", func() -> void: _truss(one))
	var places := []
	for z: float in Walls.COLUMNS: places.append(Transform3D(Basis.IDENTITY, Vector3(-39.0, 0, z)))
	Kit.spread(shell.depot.call(&"zone", &"roof"), "Trusses", one.mesh(), places, false).gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	await shell.draw("Roof", &"roof", _roof, false)
	await shell.draw("Lamps", &"roof", _lamps, false)
	await shell.draw("Pipes", &"roof", _pipes, false)
	var beams := []
	for z: float in Walls.COLUMNS: beams.append([Vector3(35.6, 0.20, 0.22), Vector3(0, 10.90, z)])
	shell.solid(&"roof", beams, &"metal")
	var l: Array = Light.LAMPS[&"stage"]
	shell.solid(&"roof", [[Vector3(0.54, 0.32, 0.54), l[0] + Vector3(0, 0.12, 0)]], &"metal")


## Along x, around z 0. The cat walks on its lower beam, 11 m above the floor.
func _truss(k: Kit) -> void:
	k.tint = Color("59636a")
	k.box(Vector3(35.6, 0.20, 0.20), Vector3(0, 10.90, 0), _paint, 0.008)
	k.box(Vector3(35.6, 0.16, 0.16), Vector3(0, 12.22, 0), _paint, 0.008)
	var bay := 35.6 / 24.0
	for i in 24:
		var x := -17.8 + i * bay
		var up := i % 2 == 0
		Steel.rail(k, Vector3(x, 11.0 if up else 12.14, 0), Vector3(x + bay, 12.14 if up else 11.0, 0), _paint, 0.075)
		if up: k.box(Vector3(0.34, 0.22, 0.014), Vector3(x, 11.02, 0.085), _paint, 0.002)
		else: k.box(Vector3(0.34, 0.20, 0.014), Vector3(x, 12.12, 0.085), _paint, 0.002)


func _roof(k: Kit) -> void:
	# two halves and the ends beside the skylight, seen from below
	for a: Array in [[-18.0, -1.5, -21.0, 21.0], [1.5, 18.0, -21.0, 21.0], [-1.5, 1.5, -21.0, -14.0], [-1.5, 1.5, 6.0, 21.0]]:
		k.quad(Vector3(a[0], 12.5, a[3]), Vector3(a[1], 12.5, a[3]), Vector3(a[1], 12.5, a[2]), Vector3(a[0], 12.5, a[2]), _sheet)
	k.tint = Color("6b7378")
	for i in 17:
		var x := -16.0 + i * 2.0
		if absf(x) > 1.0: k.box(Vector3(0.07, 0.17, 41.8), Vector3(x, 12.40, 0), _paint, 0.004)
	k.tint = SKY
	k.quad(Vector3(-1.5, 12.62, 6.0), Vector3(1.5, 12.62, 6.0), Vector3(1.5, 12.62, -14.0), Vector3(-1.5, 12.62, -14.0), _sky)
	k.tint = Color("4a5054")
	for i in 17: k.box(Vector3(3.0, 0.07, 0.04), Vector3(0, 12.58, -14.0 + i * 1.25), _paint, 0.003)
	for x: float in [-1.5, 0.0, 1.5]: k.box(Vector3(0.05, 0.16, 20.0), Vector3(x, 12.55, -4.0), _paint, 0.003)


func _lamps(k: Kit) -> void:
	for id: StringName in Light.LAMPS:
		if id == &"yard_lamp": continue
		var l: Array = Light.LAMPS[id]
		var c := Light.kelvin(l[2])
		_lamp(k, l[0], l[1], Color(c.r, c.g, c.b, 1.0))
	for p: Vector3 in DARK_LAMPS: _lamp(k, p, p + Vector3.DOWN, Color(0.006, 0.006, 0.006, 1.0))


## A round hall lamp on two chains: housing with ribs that cool it, a rim, and the glass.
func _lamp(k: Kit, at: Vector3, to: Vector3, color: Color) -> void:
	var was := k.frame
	var down := (to - at).normalized()
	k.frame = was * Transform3D(Basis(Quaternion(Vector3.DOWN, down)), at)
	k.tint = Color("34383b")
	k.lathe([[0.0, 0.03], [0.25, 0.03], [0.27, 0.0], [0.275, 0.05], [0.20, 0.10], [0.13, 0.14], [0.12, 0.25], [0.0, 0.26]], Kit.HERE, _paint, 0.004, 28)
	for i in 14: k.box(Vector3(0.09, 0.12, 0.006), Transform3D(Basis(Vector3.UP, TAU * i / 14.0), Vector3.ZERO) * Kit.put(0.165, 0.17, 0), _paint, 0.0)
	k.tint = color
	var glass := []
	for i in 28: glass.append(Vector3(cos(TAU * i / 28.0) * 0.245, 0.026, sin(TAU * i / 28.0) * 0.245))
	var v := PackedVector3Array([Vector3(0, 0.026, 0)])
	var n := PackedVector3Array([Vector3.DOWN])
	var t := PackedVector4Array([Vector4(1, 0, 0, 1)])
	var uv := PackedVector2Array([Vector2.ZERO])
	var tri := PackedVector3Array()
	for i in 28:
		v.append(glass[i])
		n.append(Vector3.DOWN)
		t.append(Vector4(1, 0, 0, 1))
		uv.append(Vector2(glass[i].x, glass[i].z))
		tri.append(Vector3(0, 1 + (i + 1) % 28, 1 + i))
		tri.append(Vector3(0, 1 + i, 1 + (i + 1) % 28))
	k.raw(_glow, k.frame, v, n, t, uv, tri)
	k.frame = was
	k.tint = Color.WHITE
	var top := 12.3
	for x: float in [-0.2, 0.2]: k.rod(at + Vector3(x, 0.10, 0), Vector3(at.x + x * 0.3, top, at.z), 0.004, _bare, 0)
	Steel.cable(k, [at + Vector3(0, 0.25, 0), at + Vector3(0.14, 0.6, 0.05), Vector3(at.x, top, at.z)], 0.014)


func _pipes(k: Kit) -> void:
	# red pipe of the sprinklers with a head every three metres
	k.tint = Color("9c2a20")
	k.rod(Vector3(4.4, 10.62, -20.8), Vector3(4.4, 10.62, 20.8), 0.045, _paint)
	k.rod(Vector3(4.4, 10.62, -19.6), Vector3(4.4, 0.4, -20.75), 0.045, _paint)
	for i in 13:
		var z := -18.0 + i * 3.0
		k.rod(Vector3(-12.0, 10.66, z), Vector3(14.0, 10.66, z), 0.017, _paint, 0)
		for j in 5: k.cylinder(0.012, 0.07, Vector3(-10.0 + j * 5.6, 10.58, z), _bare, 0.002)
	# two trays with cables that nobody has counted
	for x: float in [-6.4, 7.4]:
		k.tint = Color.WHITE
		for side: float in [-0.15, 0.15]: k.box(Vector3(0.012, 0.06, 41.0), Vector3(x + side, 10.45, 0), _bare, 0.002)
		for i in 82: k.box(Vector3(0.30, 0.012, 0.025), Vector3(x, 10.43, -20.4 + i * 0.5), _bare, 0.002)
		for i in 5:
			var line := []
			for j in 15: line.append(Vector3(x - 0.10 + i * 0.05 + 0.025 * sin(j * 2.1 + i), 10.455 + 0.012 * (i % 2), -20.5 + j * 2.93))
			Steel.cable(k, line, 0.022)
		for i in 7: k.rod(Vector3(x, 10.45, -18.0 + i * 6.0), Vector3(x, 12.3, -18.0 + i * 6.0), 0.005, _bare, 0)
	# the wide pipe that brings warm air, with a joint each 1.2 m
	k.tint = Color("a9aeb0")
	var lie := Basis(Vector3.BACK, PI * 0.5)
	k.cylinder(0.34, 30.0, Transform3D(lie, Vector3(15.0, 9.4, 18.4)), _bare, 0.01)
	for i in 25: k.cylinder(0.355, 0.05, Transform3D(lie, Vector3(14.9 - i * 1.22, 9.4, 18.4)), _bare, 0.008)
	for i in 5:
		var x := 12.0 - i * 6.0
		k.box(Vector3(0.7, 0.10, 0.30), Kit.put(x, 9.10, 18.2, 0, 30), _paint, 0.01)
		k.rod(Vector3(x + 1.0, 9.74, 18.4), Vector3(x + 1.0, 12.3, 18.4), 0.006, _bare, 0)
