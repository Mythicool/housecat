class_name Fixtures
extends RefCounted
## Things that belong to the walls and ceilings: radiators, light switches, sockets, ceiling lamps. Places are in Plan.

static func at_wall(p: Vector3, yaw: float, y := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), Vector3(p.x, y, p.z))


# =====================================================================  radiators
## The little moulded columns share one MultiMesh. Only plain column
## blanks and crossheads go into the room shadow mesh, with the same
## spaces between sections for low sunlight and for the two rows of feet.
static func radiators(root: Node3D) -> void:
	for room: StringName in Plan.RADIATORS:
		var r: Dictionary = Plan.RADIATORS[room]
		var f := at_wall(r.at, r.yaw)
		var size: Vector2 = r.size
		var step := 0.052
		var n := int(size.x / step)
		var paint := Mats.of("painted_wood", Color(0.96, 0.955, 0.94))
		var sec := Kit.new()
		_section(sec, size.y, paint)
		var places := []
		for i in n: places.append(f * Transform3D(Basis.IDENTITY, Vector3((i - (n - 1) * 0.5) * step, 0, -0.11)))
		Kit.spread(root, "Radiator_" + room, sec.mesh(), places, not Kit.keep)
		var k := Kit.new()
		k.frame = f * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.11))
		var x := n * step * 0.5
		var steel := Mats.of("chrome")
		var brass := Mats.of("brass")
		var stay_x := 0.0 if n % 2 == 0 else step * 0.5
		var stay := Kit.put(stay_x, size.y - 0.045, 0.11, 0, -90)
		k.lathe([[0.024, -0.001], [0.024, 0.005], [0.020, 0.007], [0.020, 0.012],
				[0.010, 0.017], [0.006, 0.020], [0.006, 0.111]], stay, paint, 0.0, 14)
		k.lathe([[0.006, 0.018], [0.010, 0.019], [0.010, 0.025], [0.006, 0.026]], stay, brass, 0.0, 6)
		for z: float in [-0.036, 0.036]:
			k.rod(Vector3(0.017 - x, 0.135, z), Vector3(x - 0.017, 0.135, z), 0.0075, paint, 0)
		for s: float in [-1.0, 1.0]:
			for z: float in [-0.036, 0.036]:
				k.lathe([[0.019, -0.001], [0.021, 0.003], [0.021, 0.007], [0.018, 0.010],
						[0.016, 0.0105], [0.014, 0.015], [0.0115, 0.028], [0.011, 0.049],
						[0.0125, 0.063], [0.016, 0.075], [0.018, 0.078], [0.018, 0.081],
						[0.015, 0.082], [0.014, 0.089], [0.015, 0.108]],
						Vector3(s * (x - step * 1.5), 0, z), paint, 0.0, 12)
			_radiator_end(k, s, x, size.y, paint, steel, brass)
		var feet: Kit.Buf = k._bufs[paint]
		for j in feet.v.size():
			if feet.v[j].y < 0.024:
				feet.c[j] *= Color("94816c").lerp(Color.WHITE, smoothstep(-0.003, 0.020, feet.v[j].y))
		var pipes := k.build(root, "Pipes_" + room)
		if Kit.keep: pipes.set_meta(&"kit", _heat_shadow(k.frame, n, step, size.y, paint))
		var body := Kit.solid(root, Vector3(n * step + 0.02, size.y, 0.15), f * Kit.put(0, size.y * 0.5, -0.11), &"metal", Color(0.9, 0.89, 0.87), World.L_FURNITURE)
		body.name = "Warm_" + room
		body.set_meta("warm", 1.0)


static func _heat_shadow(f: Transform3D, count: int, pitch: float, h: float, mat: Material) -> Kit:
	var k := Kit.new()
	k.frame = f
	var w := count * pitch
	var col := h - 0.155
	for i in count:
		var x := (i + 0.5) * pitch - w * 0.5
		for z: float in [-0.036, 0.036]:
			k.box(Vector3(0.030, col, 0.031), Vector3(x, 0.115 + col * 0.5, z), mat, 0.0)
		for y: float in [0.115, h - 0.040]:
			k.box(Vector3(0.041, 0.052, 0.116), Vector3(x, y, 0), mat, 0.0)
	for y: float in [0.120, h - 0.045]:
		k.box(Vector3(w + 0.016, 0.031, 0.031), Vector3(0, y, 0), mat, 0.0)
	for s: float in [-1.0, 1.0]:
		var pipe := s * (w * 0.5 + 0.060)
		k.box(Vector3(0.019, 0.12, 0.019), Vector3(pipe, 0.060, 0), mat, 0.0)
		k.box(Vector3(0.06, 0.024, 0.024), Vector3(pipe - 0.03 * s, 0.12, 0), mat, 0.0)
		if s > 0: k.box(Vector3(0.035, 0.070, 0.035), Vector3(pipe, 0.148, 0), mat, 0.0)
		for z: float in [-0.036, 0.036]:
			k.box(Vector3(0.025, 0.10, 0.025), Vector3(s * (w * 0.5 - pitch * 1.5), 0.05, z), mat, 0.0)
	return k


## Rounded crowns across both columns. Keep the ends of each open
## turning buried in the castings, with no folded tube rings at the join.
static func _section(k: Kit, h: float, mat: Material) -> void:
	for z: float in [-0.036, 0.036]:
		k.lathe([[0.018, 0.115], [0.020, 0.143], [0.019, 0.149], [0.017, 0.153],
				[0.016, 0.167], [0.016, h - 0.094], [0.017, h - 0.081], [0.019, h - 0.077],
				[0.020, h - 0.070], [0.018, h - 0.040]], Vector3(0, 0, z), mat, 0.0, 12)
	# Small raised fillet on the face, tapered into the shoulders.
	k.lathe([[0, 0.162], [0.003, 0.185], [0.003, h - 0.111], [0, h - 0.090]],
			Vector3(0, 0, -0.0515), mat, 0.0, 6)
	for y: float in [0.115, h - 0.040]:
		var head := Kit.put(0, y, 0, 0, 90) * Transform3D(Basis.from_scale(Vector3(1, 1, 1.42)), Vector3.ZERO)
		k.lathe([[0, -0.066], [0.010, -0.063], [0.017, -0.057], [0.0215, -0.047], [0.0235, -0.032],
				[0.0235, 0.032], [0.0215, 0.047], [0.017, 0.057], [0.010, 0.063], [0, 0.066]], head, mat, 0.0, 12)
	for y: float in [0.120, h - 0.045]:
		k.lathe([[0.017, -0.026], [0.017, 0.026]], Kit.put(0, y, 0, 0, 0, 90), mat, 0.0, 10)
	var buf: Kit.Buf = k._bufs[mat]
	for j in buf.v.size():
		var v := buf.v[j]
		var side := absf(v.x) / 0.0235
		var inside := smoothstep(-0.05, 0.045, v.z)
		buf.c[j] = Color.WHITE.lerp(Color("c1b6a6"), side * side * 0.54 + inside * 0.40)


## Bleed key, packed union and a short quarter-turn elbow. The centre
## lines at the wall, floor and lower hub stay fixed for every radiator.
static func _radiator_end(k: Kit, side: float, end: float, h: float, paint: Material, steel: Material, brass: Material) -> void:
	var plug := Kit.put(side * end, h - 0.045, 0, 0, 0, -90 * side)
	k.lathe([[0.017, -0.005], [0.022, -0.001], [0.022, 0.003], [0.021, 0.006],
			[0.018, 0.007], [0.016, 0.006], [0.014, 0.008], [0.0, 0.008]], plug, paint, 0.0, 16)
	k.lathe([[0.011, 0.007], [0.011, 0.013], [0.009, 0.014], [0.0, 0.014]],
			plug, brass if side < 0 else paint, 0.0, 6)
	if side < 0:
		k.lathe([[0.007, 0.013], [0.007, 0.019], [0.005, 0.020], [0.0048, 0.023], [0.0, 0.023]], plug, brass, 0.0, 12)
		_slot(k, plug * Kit.put(0, 0.0232, 0, 0, -90, 27), steel)
	var x := side * (end + 0.060)
	var elbow := [Vector3(side * (end - 0.002), 0.120, 0)]
	for j in 7:
		var t := j * PI / 12.0
		elbow.append(Vector3(x - side * 0.015 * (1.0 - sin(t)), 0.105 + 0.015 * cos(t), 0))
	# Finish the contact tint close to the floor instead of interpolating
	# it all the way up the riser to the elbow.
	elbow.append(Vector3(x, 0.021, 0))
	elbow.append(Vector3(x, -0.01, 0))
	k.tube(elbow, 0.0095, Kit.HERE, paint, false, 0, 12)
	var base := Vector3(x, 0, 0)
	k.tint = Color("d9c9b7")
	k.lathe([[0.026, -0.001], [0.027, 0.002], [0.026, 0.004], [0.022, 0.005],
			[0.021, 0.0065], [0.015, 0.007], [0.012, 0.010], [0.012, 0.012], [0.009, 0.012]], base, steel, 0.0, 18)
	k.tint = Color("69513c")
	k.lathe([[0.011, 0.0121], [0.009, 0.0123]], base, brass, 0.0, 12)
	k.tint = Color.WHITE
	var union := Kit.put(side * end, 0.120, 0, 0, 0, -90 * side)
	k.lathe([[0.018, -0.004], [0.020, 0.0], [0.020, 0.004], [0.014, 0.006]], union, paint, 0.0, 14)
	# The wrench flats have straight faces. Leave the small circular
	# shoulder visible between the two turned nuts.
	_hex(k, union, 0.018, 0.004, 0.016, brass)
	_hex(k, union, 0.016, 0.019, 0.031, brass)
	k.lathe([[0.012, 0.015], [0.012, 0.020]], union, steel, 0.0, 12)
	_hex(k, Kit.put(x, 0, 0), 0.015, 0.074, 0.087, steel)
	k.lathe([[0.012, 0.086], [0.011, 0.091], [0.009, 0.092]], base, steel, 0.0, 12)
	if side < 0.0: return
	k.lathe([[0.011, 0.090], [0.012, 0.096], [0.015, 0.099], [0.017, 0.114], [0.016, 0.130],
			[0.012, 0.136], [0.010, 0.138], [0.013, 0.141], [0.013, 0.146], [0.007, 0.148], [0.007, 0.165]], base, brass, 0.0, 14)
	# Fluted Bakelite grip. The cream dial carries a slotted nut.
	var grip := []
	for i in 32:
		var r := 0.0215 - 0.0025 * cos(i * PI * 0.5)
		grip.append(Vector2.from_angle(TAU * i / 32.0) * r)
	k.tint = Color("503732")
	k.extrude(grip, 0.021, Kit.put(x, 0.170, 0, 0, -90), paint, 0.0024)
	k.lathe([[0.017, 0.180], [0.016, 0.183], [0.013, 0.183], [0.012, 0.181]], base, paint, 0.0, 20)
	k.tint = Color("f0dab1")
	k.lathe([[0.013, 0.181], [0.012, 0.1825], [0.005, 0.1825]], base, paint, 0.0, 20)
	k.tint = Color.WHITE
	k.lathe([[0.006, 0.182], [0.006, 0.184], [0.005, 0.1855], [0.0, 0.1855]], base, brass, 0.0, 8)
	_slot(k, Kit.put(x, 0.1857, 0, 0, -90, 21), steel)


static func _hex(k: Kit, at: Transform3D, radius: float, a: float, b: float, mat: Material) -> void:
	var outline := []
	for i in 6: outline.append(Vector2.from_angle(PI * i / 3.0) * radius)
	k.extrude(outline, b - a, at * Kit.put(0, (a + b) * 0.5, 0, 0, -90), mat, 0.0011)


static func _slot(k: Kit, at: Transform3D, mat: Material) -> void:
	k.tint = Color("38302b")
	k.quad(at * Vector3(-0.003, 0.00055, 0), at * Vector3(0.003, 0.00055, 0),
			at * Vector3(0.003, -0.00055, 0), at * Vector3(-0.003, -0.00055, 0), mat)
	k.tint = Color.WHITE


# =====================================================================  switches and sockets
static func plates(root: Node3D) -> void:
	var k := Kit.new()
	var white := Mats.of("gloss", Color(0.95, 0.945, 0.92))
	var dark := Mats.of("plastic", Color(0.05, 0.05, 0.05))
	var steel := Mats.of("chrome")
	for s: Array in Plan.SWITCHES:
		k.frame = at_wall(s[0], s[1], 1.12)
		_faceplate(k, white)
		for y: float in [-0.030, 0.030]: _plate_screw(k, y, steel, dark)
		# A narrow rebate behind the toggle exposes the pivot when viewed
		# from the floor. The flat ridges on the nose catch the light.
		k.extrude(Kit.round_rect(0.015, 0.032, 0.003, 2), 0.002, Vector3(0, 0, -0.0065), white, 0.00065)
		k.extrude(Kit.round_rect(0.011, 0.028, 0.002, 2), 0.001, Vector3(0, 0, -0.0074), dark, 0.0003)
		var lever := Kit.put(0, 0.002, -0.010, 0, 26)
		k.extrude(Kit.round_rect(0.009, 0.021, 0.002, 2), 0.012, lever, white, 0.0017, true)
		for j in 3:
			k.box(Vector3(0.005, 0.0007, 0.0007), lever * Kit.put(0, -0.007 + j * 0.0017, -0.006), white, 0.0)
	for s: Array in Plan.SOCKETS:
		k.frame = at_wall(s[0], s[1], 0.29)
		_faceplate(k, white)
		_plate_screw(k, 0.0, steel, dark)
		for y: float in [-0.0195, 0.0195]:
			# Moulded duplex faces stand a little proud of the dark seam.
			k.tint = Color("aba191")
			k.extrude(Kit.round_rect(0.0355, 0.0295, 0.010, 4), 0.001, Vector3(0, y, -0.0058), white, 0.0003)
			k.tint = Color.WHITE
			k.extrude(Kit.round_rect(0.034, 0.028, 0.0095, 4), 0.003, Vector3(0, y, -0.0068), white, 0.001)
			for x: float in [-0.0065, 0.0065]:
				var half := 0.0041 if x > 0.0 else 0.0033
				var centre := Vector3(x, y + 0.0035, -0.00845)
				var mouth := []
				for sign_y: float in [1.0, -1.0]:
					for sign_x: float in [-sign_y, sign_y]:
						mouth.append(centre + Vector3(sign_x * 0.0011, sign_y * half, 0))
				k.tint = Color("c7bfb1")
				k.trim([[0.00085, -0.00025], [0.0005, 0.00025], [0.0, 0.00015]], mouth, Vector3.FORWARD, white, true, 0.0)
				k.tint = Color.WHITE
				k.quad(mouth[0], mouth[3], mouth[2], mouth[1], dark)
			k.extrude([[-0.0025, -0.0023], [0.0025, -0.0023], [0.0025, 0.0008], [0.0018, 0.002],
					[0, 0.0026], [-0.0018, 0.002], [-0.0025, 0.0008]], 0.0008, Vector3(0, y - 0.0075, -0.00815), dark, 0.0002)
	k.build(root, "Plates", Kit.HERE, false)


static func _faceplate(k: Kit, white: Material) -> void:
	k.extrude(Kit.round_rect(0.072, 0.117, 0.005, 4), 0.006, Vector3(0, 0, -0.003), white, 0.0023)
	var rim := []
	for p: Vector2 in Kit.round_rect(0.064, 0.109, 0.003, 2):
		rim.append(Vector3(-p.x, p.y, 0))
	k.trim([[0.001, 0.0057], [0.00035, 0.0065], [-0.00035, 0.0065], [-0.001, 0.0057]],
			rim, Vector3.FORWARD, white, true, 0.0)


static func _plate_screw(k: Kit, y: float, steel: Material, dark: Material) -> void:
	var screw := Kit.put(0, y, -0.006, 0, -90)
	k.tint = Color("998a78")
	k.lathe([[0.0041, -0.0002], [0.0037, 0.00015], [0.0027, 0.00010]], screw, steel, 0.0, 12)
	k.tint = Color.WHITE
	k.lathe([[0.0033, 0.0], [0.0031, 0.0006], [0.0026, 0.00085], [0.0, 0.00085]], screw, steel, 0.0, 12)
	_slot(k, Kit.put(0, y, -0.007, 180, 0, 14 + y * 620), dark)


# =====================================================================  ceiling lamps
const HOOK := -0.02              ## here the cords begin, below the ceiling
## Builds the lamps and gives them to the light module. All that hang on a cord can swing, see LampSwing: then the cup under the ceiling and the light stay, the cord and the shade are a node of their own.
static func ceiling_lamps(root: Node3D) -> void:
	for room: StringName in Plan.CEILING_LAMPS:
		var l: Dictionary = Plan.CEILING_LAMPS[room]
		var n := Node3D.new()
		n.name = "Lamp_" + room
		n.position = l.at
		root.add_child(n)
		var k := Kit.new()
		var glow := glow_mat(Color(1.0, 0.90, 0.76)) as ShaderMaterial
		# Leave the point light and the bare bulb alone. Milk glass has
		# a much larger luminous area than the bulb behind it.
		if l.look != "dome": glow.set_shader_parameter("power", 1.65)
		var brass := Mats.of("brass")
		var metal := Mats.of("black_metal")
		var y := -0.3
		var cup := brass if l.look != "paper" else Mats.of("painted_wood")
		k.tint = Color("dfcdba") if l.look != "paper" else Color.WHITE
		k.lathe([[0, -0.032], [0.010, -0.032], [0.012, -0.029], [0.012, -0.025],
				[0.031, -0.024], [0.037, -0.022], [0.045, -0.014], [0.049, -0.012],
				[0.054, -0.012], [0.057, -0.009], [0.058, -0.005], [0.056, 0.001]], Kit.HERE, cup, 0.0, 28)
		k.tint = Color.WHITE
		var shadow := Kit.new() if Kit.keep else null
		if shadow:
			shadow.lathe([[0, -0.027], [0.030, -0.027], [0.055, -0.009], [0.055, 0]], Kit.HERE, cup, 0.0, 14)
		var swing: LampSwing = null
		if l.look != "school":
			var canopy := k.build(n, "Cup")
			if shadow: canopy.set_meta(&"kit", shadow)
			k = Kit.new()
			k.frame = Kit.put(0, -HOOK, 0)
			swing = LampSwing.hang(n, room, HOOK, {"globe": -0.53, "drum": -0.425, "paper": -0.46, "dome": -0.59}[l.look], {"globe": 0.115, "drum": 0.23, "paper": 0.225, "dome": 0.18}[l.look])
		match l.look:
			"school":
				y = -0.17
				_fitter(k, brass, -0.078, 0.048, 0.056)
				k.lathe([[0.0, -0.245], [0.038, -0.244], [0.062, -0.240], [0.086, -0.231],
						[0.102, -0.220], [0.114, -0.201], [0.118, -0.185], [0.118, -0.165],
						[0.113, -0.153], [0.104, -0.141], [0.090, -0.130], [0.061, -0.107],
						[0.048, -0.095], [0.045, -0.088], [0.045, -0.074]], Kit.HERE, glow, 0.0, 36)
				if shadow:
					# Close the underside of the fitter. An open neck lets
					# the point source draw a white ring around the ceiling rose.
					shadow.lathe([[0, -0.086], [0.048, -0.086], [0.048, -0.064], [0.025, -0.050], [0.025, -0.022]], Kit.HERE, brass, 0.0, 14)
					shadow.lathe([[0, -0.245], [0.06, -0.240], [0.098, -0.222], [0.117, -0.18],
							[0.108, -0.14], [0.046, -0.09], [0.046, -0.072]], Kit.HERE, glow, 0.0, 22)
			"globe":
				y = -0.52
				k.rod(Vector3(0, HOOK, 0), Vector3(0, -0.42, 0), 0.005, brass, 0)
				_fitter(k, brass, -0.415, 0.039, 0.053)
				k.sphere(0.115, Vector3(0, -0.53, 0), glow)
			"drum":
				y = -0.42
				_drum(k, metal, glow)
			"paper":
				y = -0.46
				_lantern(k, metal)
			"dome":
				y = -0.60
				_dome(k, metal, glow)
		var body := k.build(n if swing == null else swing.shade, "Body")
		if swing: body.layers = LivingShade.LAYER
		elif shadow: body.set_meta(&"kit", shadow)
		if World.light: World.light.add_lamp(StringName("ceiling_" + room), n, Color(1.0, 0.905, 0.775), 1.0, 7.0, Vector3(0, y, 0))


## Spun brass fitter. The rolled edge laps the glass neck and three
## knurled set screws hold it beneath the canopy or pendant stem.
static func _fitter(k: Kit, brass: Material, y: float, r: float, length: float) -> void:
	k.tint = Color("bc9a77")
	k.lathe([[r - 0.006, -0.008], [r + 0.002, -0.008], [r + 0.004, -0.006],
			[r + 0.004, -0.003], [r, -0.001], [r, 0.010], [r - 0.002, 0.013],
			[r * 0.65, 0.018], [r * 0.53, 0.023], [r * 0.51, 0.031], [r * 0.47, 0.034],
			[0.012, 0.036], [0.012, length - 0.004], [0.009, length], [0.0, length]],
			Vector3(0, y, 0), brass, 0.0, 28)
	k.tint = Color.WHITE
	for j in 3:
		var pin := Kit.put(0, y + 0.005, 0, j * 120 + 22) * Kit.put(0, 0, r - 0.002, 0, 90)
		k.lathe([[0.002, 0], [0.002, 0.005], [0.004, 0.0055], [0.004, 0.009],
				[0.003, 0.0095], [0.0, 0.0095]], pin, brass, 0.0, 8)
		_slot(k, pin * Kit.put(0, 0.0097, 0, 0, -90, j * 67 + 26), brass)


## Three spokes seat the shade on the bulb holder. The lower hoop
## catches the edge of the opal diffuser just below its rolled binding.
static func _drum(k: Kit, metal: Material, glow: Material) -> void:
	k.rod(Vector3(0, HOOK, 0), Vector3(0, -0.36, 0), 0.003, metal, 0)
	var linen := shade_mat(Color(0.96, 0.90, 0.78)) as ShaderMaterial
	linen.set_shader_parameter("linen_bounds", Vector2(-0.54 - HOOK, -0.31 - HOOK))
	var cotton := Mats.of("cotton", Color(0.9, 0.85, 0.74))
	k.lathe([[0.230, -0.54], [0.230, -0.31]], Kit.HERE, linen, 0.0, 48)
	for e: float in [-0.54, -0.31]:
		k.lathe([[0.226, e - 0.003], [0.231, e - 0.0045], [0.233, e - 0.0025],
				[0.233, e + 0.0025], [0.231, e + 0.0045], [0.226, e + 0.003], [0.226, e - 0.003]],
				Kit.HERE, cotton, 0.0, 48)
	k.lathe([[0.011, -0.394], [0.018, -0.394], [0.020, -0.390], [0.020, -0.369],
			[0.022, -0.367], [0.022, -0.362], [0.017, -0.36], [0.014, -0.349],
			[0.008, -0.345], [0.007, -0.336], [0.0, -0.336]], Kit.HERE, metal, 0.0, 16)
	for j in 3:
		var p := Kit.put(0, 0, 0, j * 120 + 30)
		k.tube([Vector3(0.016, -0.364, 0), Vector3(0.064, -0.364, 0),
				Vector3(0.205, -0.310, 0), Vector3(0.229, -0.310, 0)], 0.002, p, metal, false, 0, 6)
	k.lathe([[0, -0.539], [0.084, -0.539], [0.201, -0.536], [0.229, -0.534]], Kit.HERE, glow, 0.0, 48)
	k.lathe([[0.224, -0.541], [0.2265, -0.539], [0.227, -0.534], [0.231, -0.533]],
			Kit.HERE, cotton, 0.0, 48)
	k.sphere(0.034, Vector3(0, -0.42, 0), glow, 20)


## Tensioned paper over a pair of wire hoops. A shallow three-arm
## spider spans the open neck and grips the cord above the shade.
static func _lantern(k: Kit, metal: Material) -> void:
	k.rod(Vector3(0, HOOK, 0), Vector3(0, -0.248, 0), 0.003, metal, 0)
	k.lathe([[0, -0.269], [0.012, -0.269], [0.014, -0.262], [0.014, -0.243],
			[0.010, -0.239], [0.007, -0.239], [0.006, -0.225], [0, -0.225]], Kit.HERE, metal, 0.0, 14)
	for e: float in [-0.671, -0.249]:
		k.lathe([[0.040, e - 0.001], [0.043, e - 0.002], [0.044, e + 0.001],
				[0.041, e + 0.002], [0.040, e - 0.001]], Kit.HERE, metal, 0.0, 24)
	for j in 3:
		k.tube([Vector3(0.011, -0.244, 0), Vector3(0.031, -0.244, 0), Vector3(0.042, -0.249, 0)],
				0.0015, Kit.put(0, 0, 0, j * 120 + 12), metal, false, 0, 6)
	var paper := shade_mat(Color(0.97, 0.95, 0.90)) as ShaderMaterial
	paper.set_shader_parameter("power", 4.0)
	paper.set_shader_parameter("lit_diffuse", 0.023)
	paper.set_shader_parameter("rib_shadow", 0.38)
	var p := []
	for i in 41:
		var t := PI * (0.06 + 0.88 * i / 40.0)
		p.append(Vector2(0.225 * sin(t) * (0.984 if i % 2 == 0 else 1.0), -0.46 - 0.215 * cos(t)))
	k.lathe(p, Kit.HERE, paper, 0.0, 40)
	# Pin the horizontal weave to the twenty folds instead of aliasing
	# a fine grid into broad ripples as the viewer moves past the shade.
	var cloth: Kit.Buf = k._bufs[paper]
	for j in 41:
		for i in 41:
			cloth.uv[j * 41 + i] = Vector2(TAU * 420.0 * i / 40.0, (j - 0.5) * PI) / 4200.0


## Rolled enamel rim, porcelain socket and black flex grip. The socket
## sinks into both the glass and the reflector under the fixed cord.
static func _dome(k: Kit, metal: Material, glow: Material) -> void:
	k.rod(Vector3(0, HOOK, 0), Vector3(0, -0.48, 0), 0.003, metal, 0)
	k.lathe([[0.018, -0.484], [0.018, -0.474], [0.013, -0.472], [0.013, -0.469],
			[0.010, -0.466], [0.008, -0.464], [0.007, -0.452], [0, -0.452]], Kit.HERE, metal, 0.0, 16)
	var enamel := Mats.of("gloss", Color(0.22, 0.30, 0.27))
	# The enamel sits centimetres from the bright point source. Let
	# the liner respond to the switch without burning out its curve.
	var china := glow_mat(Color.WHITE) as ShaderMaterial
	china.set_shader_parameter("strength", 0.0)
	china.set_shader_parameter("lit_diffuse", 0.010)
	k.lathe([[0.181, -0.662], [0.181, -0.666], [0.185, -0.668], [0.188, -0.665],
			[0.188, -0.661], [0.185, -0.658], [0.180, -0.625], [0.167, -0.598],
			[0.150, -0.575], [0.128, -0.557], [0.095, -0.535], [0.040, -0.515],
			[0.034, -0.509], [0.032, -0.489], [0.031, -0.480], [0.024, -0.476],
			[0.0, -0.476]], Kit.HERE, enamel, 0.0, 48)
	k.lathe([[0.0, -0.523], [0.040, -0.525], [0.093, -0.543], [0.146, -0.582],
			[0.175, -0.628], [0.183, -0.664]], Kit.HERE, china, 0.0, 48)
	k.lathe([[0, -0.559], [0.019, -0.559], [0.022, -0.556], [0.022, -0.549],
			[0.019, -0.546], [0.021, -0.531], [0.027, -0.528], [0.027, -0.519]], Kit.HERE, china, 0.0, 18)
	k.sphere(0.036, Vector3(0, -0.588, 0), glow, 22)


## A thing that shines when its lamp is on (bulbs, white glass). The light module sets the instance value `on`.
static func glow_mat(color: Color) -> Material:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/house/glow.gdshader")
	m.set_shader_parameter("light", color)
	m.set_shader_parameter("body", Color(0.93, 0.92, 0.90))
	return m


## Cloth or paper around a lamp: lit from inside, with the weave showing.
static func shade_mat(color: Color) -> Material:
	var m: ShaderMaterial = glow_mat(Color(1.0, 0.85, 0.66))
	m.set_shader_parameter("body", color)
	m.set_shader_parameter("strength", 0.34)
	m.set_shader_parameter("weave", 1.0)
	return m
