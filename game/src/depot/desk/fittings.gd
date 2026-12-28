extends RefCounted
## Everything stationary shares the desk mesh. Each moving key still has
## just two surfaces, including the grip ribs and the sockets for its lamps.

const Steel := preload("res://src/depot/steel.gd")
const ENAMEL := Color("71928c")
const INK := Color("263439")
const PAPER := Color("fff1cf")
const COFFEE := Color("452413")
# The finished floor is at 4.4955 m, 4.5 mm below the walk collision.
const FLOOR := -0.8045
const SEAT_FLOOR := FLOOR + 0.32
var _paint := Steel.paint(Color.WHITE, 0.18)
var _chrome := Steel.bare()
var _rubber := Steel.rubber()
var _ivory := Steel.screen(Color("ffedbd"), 1.1)
var _contacts := ShaderMaterial.new()


func _foot(k: Kit, width: float, depth: float, radius: float, coffee_ring := false) -> void:
	var x := width * 0.5 + (0.09 if coffee_ring else 0.06)
	var z := depth * 0.5 + (0.09 if coffee_ring else 0.06)
	k.tint = Color(width, depth, 2 * radius, 1.0 if coffee_ring else 0.0)
	k.quad(Vector3(-x,0.0008,-z), Vector3(x,0.0008,-z),
			Vector3(x,0.0008,z), Vector3(-x,0.0008,z), _contacts, Vector2(-x,-z))
	k.tint = Color.WHITE


func _rim(k: Kit, size: Vector2, radius: float, profile: Array, mat: Material) -> void:
	var loop: Array[Vector3] = []
	for p: Vector2 in Kit.round_rect(size.x, size.y, radius, 4):
		loop.append(Vector3(p.x, 0, -p.y))
	k.trim(profile, loop, Vector3.UP, mat, true, 0.0)


func _screw(k: Kit, at: Transform3D) -> void:
	k.lathe([[0.009,0],[0.009,0.001],[0.007,0.002],[0,0.002]], at, _chrome, 0.0, 12)
	k.box(Vector3(0.011,0.001,0.002), at * Kit.put(0,0.002,0,27), _rubber, 0)


func desk(k: Kit, panel: Vector3) -> void:
	_contacts.shader = load("res://src/depot/desk/contacts.gdshader")
	k.tint = ENAMEL
	k.slab(panel, 0.05, Vector3(0,-0.055,0), _paint, 0.008)
	k.tint = Color.WHITE
	_rim(k, Vector2(panel.x, panel.z), 0.05,
			[[0,-0.089],[0.004,-0.084],[0.004,-0.055],[0,-0.05]], _rubber)
	_rim(k, Vector2(panel.x, panel.z), 0.05,
			[[0,-0.043],[0.002,-0.041],[0.002,-0.034],[0,-0.032]], _chrome)
	for side: float in [-1, 1]:
		k.frame = Kit.put(side * 1.64,0,0)
		k.tint = ENAMEL
		k.box(Vector3(0.135,0.69,0.82), Vector3(0,-0.455,0), _paint, 0.014)
		k.tint = Color.WHITE
		k.box(Vector3(0.149,0.05,0.84), Vector3(0,FLOOR + 0.025,0), _rubber, 0.009)
		for z: float in [-0.451, 0.451]:
			_screw(k, Kit.put(side * 0.126,0,z))
		k.frame = k.frame * Kit.put(0,FLOOR,0)
		_foot(k, 0.149, 0.84, 0.009)
	k.frame = Kit.HERE


func key(k: Kit, cap: Kit, at: Vector3, colour: Color, index: int) -> void:
	k.frame = Transform3D(Basis.IDENTITY, at)
	_foot(k, 0.635, 0.7, 0.044)
	k.slab(Vector3(0.635,0.017,0.7), 0.044, Vector3.ZERO, _rubber)
	_rim(k, Vector2(0.619,0.683), 0.044,
			[[0,0.008],[0,0.01],[-0.002,0.012],[-0.008,0.012],[-0.01,0.008]], _chrome)
	k.frame = Kit.HERE
	cap.tint = colour.darkened(0.28)
	cap.slab(Vector3(0.59,0.036,0.65), 0.04, Vector3(0,-0.002,0), _paint, 0.006)
	cap.tint = colour.lightened(0.075)
	cap.slab(Vector3(0.568,0.012,0.628), 0.037, Vector3(0,0.014,0), _paint, 0.004)
	cap.tint = colour.darkened(0.15)
	for z: float in [-0.257, 0.257]:
		for j in range(-1,2):
			cap.box(Vector3(0.4,0.005,0.01), Vector3(0,0.021,z + j * 0.02), _paint, 0.002)
	for j in index + 1:
		var x := (j - index * 0.5) * 0.092
		cap.tint = INK
		cap.slab(Vector3(0.055,0.005,0.166), 0.012, Vector3(x,0.021,0.102), _paint, 0.002)
		cap.tint = Color.WHITE
		cap.slab(Vector3(0.038,0.006,0.15), 0.006, Vector3(x,0.023,0.102), _ivory, 0.002)


func display(k: Kit, at: Transform3D) -> void:
	k.frame = at
	k.box(Vector3(1.64,0.235,0.064), Vector3.ZERO, _rubber, 0.017)
	# A bent sheet surrounds the readout. The speaker grilles sit beside
	# its ends so even the longest recorded message keeps the full width.
	k.tint = ENAMEL
	k.box(Vector3(2.07,0.245,0.072), Vector3(0,0,-0.013), _paint, 0.015)
	k.tint = Color.WHITE
	for sign_x: float in [-1,1]:
		for y: float in [-0.09,0.09]:
			_screw(k, Kit.put(sign_x * 0.998,y,0.023,0,90))
		for row in range(-4,5):
			k.box(Vector3(0.135 - absf(row) * 0.009,0.009,0.005),
					Vector3(sign_x * 0.909,row * 0.019,0.022), _rubber, 0.002)
	k.frame = Kit.HERE


func microphone(k: Kit, lamp: Material) -> void:
	k.frame = Kit.put(-1.59,0,0.115)
	_foot(k, 0.268, 0.268, 0.134)
	k.lathe([[0.134,0],[0.136,0.009],[0.135,0.014],[0,0.014]], Kit.HERE, _rubber)
	k.lathe([[0.134,0.013],[0.134,0.019],[0.127,0.022]], Kit.HERE, _chrome)
	k.tint = Color("455258")
	k.lathe([[0.131,0.019],[0.118,0.04],[0,0.04]], Kit.HERE, _paint, 0.004)
	k.tint = Color.WHITE
	for x: float in [-0.09,0.09]: _screw(k, Kit.put(x,0.04,-0.03))
	k.cylinder(0.031,0.006, Vector3(0,0.04,-0.066), _chrome)
	k.cylinder(0.026,0.008, Vector3(0,0.04,-0.066), _rubber)
	k.cylinder(0.021,0.01, Vector3(0,0.044,-0.066), lamp, 0.003)
	Steel.cable(k, [Vector3(0,0.018,0.113), Vector3(0,0.008,0.199),
			Vector3(0.07,0.008,0.241), Vector3(0.2,0.008,0.218), Vector3(0.22,0.003,0.27)], 0.014)
	k.cylinder(0.025,0.007, Vector3(0.22,0,0.27), _rubber)
	k.frame = k.frame * Kit.put(0,0.04,0.04,-29)
	k.lathe([[0.039,0],[0.037,0.008],[0.026,0.015],[0.021,0.041],[0,0.041]], Kit.HERE, _chrome)
	# The flexible metal jacket bends with the neck. One continuous tube
	# also keeps the last ring seated in the collar of the capsule.
	var spine := []
	var widths := []
	for i in 73:
		var u := i / 72.0
		spine.append(Vector3(0,0.038,0).bezier_interpolate(Vector3(0,0.174,0),
				Vector3(0,0.23,0), Vector3(0,0.23,-0.107), u))
		widths.append(0.0135 if i % 3 else 0.012)
	k.tube(spine, widths, Kit.HERE, _chrome, false, 0, 12)
	k.frame = k.frame * Kit.put(0,0.23,-0.083,0,-92)
	k.lathe([[0,0],[0.018,0],[0.019,0.025],[0.042,0.054],[0.043,0.088],
			[0.039,0.105],[0.024,0.114],[0,0.116]], Kit.HERE, _rubber, 0.002, 24)
	k.lathe([[0.02,0.014],[0.02,0.021],[0.018,0.022]], Kit.HERE, lamp)
	k.lathe([[0.036,0.044],[0.046,0.05],[0.046,0.055],[0.041,0.056]], Kit.HERE, _chrome)
	k.tube([Vector3(0,0.054,-0.045), Vector3(0,0.086,-0.045), Vector3(0,0.109,-0.035),
			Vector3(0,0.122,0), Vector3(0,0.109,0.035), Vector3(0,0.086,0.045),
			Vector3(0,0.054,0.045)], 0.004, Kit.HERE, _chrome, true, 0, 8)
	# Parallel guard bars wrap around the foam, leaving dark slots.
	for i in 7:
		var y := (i - 3.0) * 0.011
		var r := sqrt(0.045 * 0.045 - y * y)
		var edge := 0.12 - y * y * 12.0
		k.tube([Vector3(-r,0.054,y), Vector3(-r,0.086,y), Vector3(-r * 0.74,edge - 0.007,y),
				Vector3(0,edge,y), Vector3(r * 0.74,edge - 0.007,y), Vector3(r,0.086,y),
				Vector3(r,0.054,y)], 0.003, Kit.HERE, _chrome, true, 0, 6)
	k.frame = Kit.HERE


func coffee(k: Kit) -> void:
	k.frame = Kit.put(1.57,0,0.19,32)
	_foot(k, 0.082, 0.082, 0.041, true)
	k.tint = PAPER
	k.lathe([[0.041,0],[0.042,0.004],[0.041,0.008],[0.062,0.164],[0.065,0.166],
			[0.065,0.17],[0.063,0.172],[0.06,0.171],[0.056,0.137]], Kit.HERE, _paint, 0.001, 40)
	k.tint = Color("217175")
	k.lathe([[0.046,0.045],[0.048,0.045],[0.059,0.124],[0.056,0.125]], Kit.HERE, _paint, 0, 40)
	k.tint = Color("f48b35")
	for y: float in [0.037,0.13]:
		var r := 0.041 + (y - 0.008) * 0.1346 + 0.0005
		k.lathe([[r,y],[r + 0.0005,y + 0.004]], Kit.HERE, _paint, 0, 40)
	# Print a split bean on the tapered sleeve. Its curved seam leaves
	# a sliver of the dark paper visible between the two halves.
	k.tint = PAPER
	for side: float in [-1,1]:
		var bean := func(u: float, v: float) -> Vector3:
			# Leave a narrow end to each half so the sheet has a tangent
			# at its tips and cannot be mistaken for a closed cylinder.
			v = 0.004 + v * 0.992
			var y := 0.085 + 0.026 * cos(PI * v)
			var r := 0.049 + (y - 0.045) * 0.13924
			var seam := 0.06 * sin(TAU * v)
			var x := lerpf(seam + side * 0.029, side * 0.34, u if side > 0 else 1.0 - u)
			var a := x * sin(PI * v) + (v - 0.5) * 0.31
			return Vector3(-r * sin(a), y, -r * cos(a))
		k.sheet(4,18,bean,Kit.HERE,_paint,Vector2(0.018,0.052))
	k.tint = COFFEE
	k.lathe([[0.059,0.161],[0,0.161]], Kit.HERE, _paint, 0, 40)
	k.tint = Color("bf8345")
	k.lathe([[0.0595,0.163],[0.056,0.1613],[0.054,0.1611]], Kit.HERE, _paint, 0, 40)
	for i in 19:
		var a := i * 0.115
		var r := 0.054 - 0.003 * sin(i * 5.3)
		var size := 0.0025 + 0.001 * sin(i * 2.1)
		k.sphere(Vector3(size,0.0008,size), Vector3(r * cos(a),0.161,r * sin(a)), _paint, 6)
	k.tint = Color.WHITE
	k.frame = Kit.HERE


func swivel(k: Kit) -> void:
	# The seat still tops out at the collider. Bent rails run behind
	# the tilted back and under the pan, clear of the cat's landing.
	k.slab(Vector3(0.61,0.095,0.56), 0.08, Vector3.ZERO, _rubber, 0.022)
	k.tint = ENAMEL
	_rim(k, Vector2(0.61,0.56), 0.08,
			[[0,0.01],[0.002,0.011],[0.002,0.015],[0,0.016]], _paint)
	k.tint = Color.WHITE
	k.frame = Kit.put(0,0.34,-0.277,0,84)
	k.slab(Vector3(0.56,0.077,0.46), 0.084, Vector3.ZERO, _rubber, 0.022)
	k.tint = ENAMEL
	_rim(k, Vector2(0.56,0.46), 0.084,
			[[0,0],[0.002,0.001],[0.002,0.005],[0,0.006]], _paint)
	k.tint = Color("344a4e")
	k.slab(Vector3(0.516,0.018,0.414), 0.071, Vector3(0,-0.04,0), _paint, 0.008)
	k.tint = Color.WHITE
	k.frame = Kit.HERE
	for x: float in [-0.151,0.151]:
		k.tube([Vector3(x,-0.047,-0.067), Vector3(x,-0.053,-0.251),
				Vector3(x,-0.025,-0.298), Vector3(x,0.18,-0.311),
				Vector3(x,0.303,-0.324)], 0.015, Kit.HERE, _chrome, true, 1, 10)
		for y: float in [0.184,0.284]:
			var mount := Kit.put(x,y,-0.31 - (y - 0.18) * 0.105,0,-96)
			k.cylinder(0.026,0.017,mount,_rubber)
			_screw(k, mount * Kit.put(0,0.017,0))
	k.box(Vector3(0.37,0.046,0.25), Vector3(0,-0.059,-0.037), _rubber, 0.013)
	k.rod(Vector3(0,-0.066,0), Vector3(0.27,-0.094,0), 0.009, _chrome)
	k.box(Vector3(0.086,0.024,0.057), Vector3(0.276,-0.094,0), _rubber, 0.011)
	k.cylinder(0.028,0.19,Vector3(0,-0.258,0),_chrome)
	k.lathe([[0,-0.41],[0.061,-0.401],[0.064,-0.334],[0.042,-0.317],
			[0.042,-0.204],[0,-0.204]], Kit.HERE, _rubber, 0.004, 20)
	for i in 5:
		k.frame = Kit.put(0,0,0,72.0 * i)
		k.rod(Vector3(0,-0.355,-0.04), Vector3(0,-0.38,-0.31), [0.029,0.02], _chrome)
		k.cylinder(0.016,0.052,Vector3(0,-0.43,-0.31),_rubber)
		for side: float in [-1,1]:
			var axle := Kit.put(0.009 * side,SEAT_FLOOR + 0.04,-0.321,0,0,-90 * side)
			k.lathe([[0,0],[0.037,0],[0.04,0.003],[0.04,0.021],[0.037,0.024],[0,0.024]],
					axle,_rubber,0,16)
			k.lathe([[0.016,0.024],[0.015,0.026],[0,0.026]],axle,_chrome,0,12)
		k.frame = k.frame * Kit.put(0,SEAT_FLOOR,-0.321)
		_foot(k, 0.066, 0.025, 0.012)
	k.frame = Kit.HERE
