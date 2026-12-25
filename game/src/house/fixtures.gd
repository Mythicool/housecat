class_name Fixtures
extends RefCounted
## Things that belong to the walls and ceilings: radiators, light switches, sockets, ceiling lamps. Places are in Plan.

static func at_wall(p: Vector3, yaw: float, y := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), Vector3(p.x, y, p.z))


# =====================================================================  radiators
## Old cast iron radiators, thick with white paint. Every section has two columns in depth.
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
		Kit.spread(root, "Radiator_" + room, sec.mesh(), places)
		var k := Kit.new()
		k.frame = f * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.11))
		var x := n * step * 0.5
		var steel := Mats.of("chrome")
		var brass := Mats.of("brass")
		for z: float in [-0.036, 0.036]: k.rod(Vector3(-x + 0.01, 0.135, z), Vector3(x - 0.01, 0.135, z), 0.008, paint)
		# Put the wall stay through a gap and cast feet under the second rib
		# from each end. The centre sections stay clear of the floor.
		var stay_x := 0.0 if n % 2 == 0 else step * 0.5
		k.lathe([[0.020, 0.0], [0.020, 0.015], [0.017, 0.018], [0.006, 0.022], [0.006, 0.111]],
				Kit.put(stay_x, size.y - 0.045, 0.11, 0, -90), paint, 0.0, 10)
		for s: float in [-1.0, 1.0]:
			for z: float in [-0.036, 0.036]:
				k.lathe([[0.020, 0.0], [0.020, 0.006], [0.017, 0.010], [0.012, 0.019],
						[0.010, 0.042], [0.013, 0.070], [0.018, 0.090], [0.017, 0.111]],
						Vector3(s * (x - step * 1.5), 0, z), paint, 0.0, 10)
			_radiator_end(k, s, x, size.y, paint, steel, brass)
		k.build(root, "Pipes_" + room)
		var body := Kit.solid(root, Vector3(n * step + 0.02, size.y, 0.15), f * Kit.put(0, size.y * 0.5, -0.11), &"metal", Color(0.9, 0.89, 0.87), World.L_FURNITURE)
		body.name = "Warm_" + room
		body.set_meta("warm", 1.0)


static func _radiator_end(k: Kit, side: float, end: float, h: float, paint: Material, steel: Material, brass: Material) -> void:
	var plug := Kit.put(side * end, h - 0.045, 0, 0, 0, -90 * side)
	k.lathe([[0.018, -0.002], [0.021, 0.001], [0.021, 0.006], [0.015, 0.009], [0.0, 0.009]], plug, paint, 0.0, 12)
	if side < 0.0:
		k.lathe([[0.009, 0.008], [0.009, 0.014], [0.006, 0.015], [0.006, 0.022], [0.0, 0.022]], plug, brass, 0.0, 6)
	# The pipe rises through an escutcheon, then turns into the lower hub.
	var x := side * (end + 0.060)
	k.tube([Vector3(side * end, 0.120, 0), Vector3(x - side * 0.015, 0.120, 0),
			Vector3(x, 0.105, 0), Vector3(x, -0.01, 0)], 0.0095, Kit.HERE, paint, true, 0)
	k.lathe([[0.0095, 0.0], [0.026, 0.0], [0.024, 0.006], [0.0095, 0.010]], Vector3(x, 0, 0), steel, 0.001)
	var union := Kit.put(side * end, 0.120, 0, 0, 0, -90 * side)
	k.lathe([[0.016, 0.0], [0.018, 0.002], [0.018, 0.013], [0.013, 0.015],
			[0.013, 0.018], [0.016, 0.019], [0.016, 0.029], [0.009, 0.032]], union, brass, 0.0, 6)
	k.lathe([[0.009, 0.074], [0.015, 0.076], [0.015, 0.088], [0.009, 0.090]], Vector3(x, 0, 0), steel, 0.0, 6)
	if side < 0.0: return
	k.lathe([[0.009, 0.090], [0.011, 0.093], [0.016, 0.108], [0.015, 0.132], [0.010, 0.139],
			[0.012, 0.142], [0.012, 0.146], [0.008, 0.148], [0.008, 0.161]], Vector3(x, 0, 0), brass, 0.0, 12)
	# Scalloped enamel grip and retaining nut, using the existing paint and brass.
	var grip := []
	for i in 24:
		grip.append(Vector2.from_angle(TAU * i / 24.0) * (0.019 if i % 3 == 0 else 0.023))
	k.tint = Color("4a3932")
	k.extrude(grip, 0.023, Kit.put(x, 0.170, 0, 0, -90), paint, 0.002)
	k.tint = Color.WHITE
	k.lathe([[0.008, 0.181], [0.008, 0.184], [0.006, 0.186], [0.0, 0.186]], Vector3(x, 0, 0), brass, 0.0, 6)


static func _section(k: Kit, h: float, mat: Material) -> void:
	var foot := 0.075
	for z: float in [-0.036, 0.036]:
		k.tube([Vector3(0, foot + 0.05, z), Vector3(0, foot + 0.09, z), Vector3(0, h - 0.10, z), Vector3(0, h - 0.055, z * 0.92)], [0.0205, 0.0160, 0.0160, 0.0205], Kit.HERE, mat, true, 0, 10)
	# hubs at the bottom and the top join the columns, in the shape of a flat egg
	k.sphere(Vector3(0.0235, 0.036, 0.066), Vector3(0, h - 0.040, 0), mat, 12)
	k.sphere(Vector3(0.0235, 0.034, 0.064), Vector3(0, foot + 0.040, 0), mat, 12)
	for y: float in [h - 0.045, foot + 0.045]: k.cylinder(0.017, 0.052, Transform3D(Basis(Vector3(0, 0, 1), PI * 0.5), Vector3(0.026, y, 0)), mat, 0.0)


# =====================================================================  switches and sockets
static func plates(root: Node3D) -> void:
	var k := Kit.new()
	var white := Mats.of("gloss", Color(0.95, 0.945, 0.92))
	var dark := Mats.of("plastic", Color(0.05, 0.05, 0.05))
	var steel := Mats.of("chrome")
	var flat := Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO)          # a slab that lies on the wall and looks into the room (-z)
	for s: Array in Plan.SWITCHES:
		k.frame = at_wall(s[0], s[1], 1.12)
		k.slab(Vector3(0.072, 0.006, 0.117), 0.005, Transform3D(flat.basis, Vector3(0, 0, -0.003)), white, 0.0025)
		k.box(Vector3(0.0105, 0.026, 0.004), Vector3(0, 0, -0.0068), white, 0.001)
		k.box(Vector3(0.0085, 0.021, 0.013), Transform3D(Basis(Vector3.RIGHT, 0.45), Vector3(0, 0.002, -0.0095)), white, 0.002)
		for y: float in [-0.030, 0.030]: k.cylinder(0.0032, 0.0012, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, y, -0.0058)), steel, 0.0004)
	for s: Array in Plan.SOCKETS:
		k.frame = at_wall(s[0], s[1], 0.29)
		k.slab(Vector3(0.072, 0.006, 0.117), 0.005, Transform3D(flat.basis, Vector3(0, 0, -0.003)), white, 0.0025)
		k.cylinder(0.0032, 0.0012, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0, -0.0058)), steel, 0.0004)
		for y: float in [-0.0195, 0.0195]:
			k.slab(Vector3(0.034, 0.003, 0.028), 0.0095, Transform3D(flat.basis, Vector3(0, y, -0.0068)), white, 0.001)
			for x: float in [-0.0065, 0.0065]: k.box(Vector3(0.0022, 0.0082 if x < 0.0 else 0.0066, 0.0008), Vector3(x, y + 0.0035, -0.0084), dark, 0.0)
			k.cylinder(0.0024, 0.0006, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, y - 0.0075, -0.0080)), dark, 0.0)
	k.build(root, "Plates", Kit.HERE, false)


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
		var glow := glow_mat(Color(1.0, 0.90, 0.76))
		var brass := Mats.of("brass")
		var y := -0.3                            # height of the light under the ceiling
		k.lathe([[0.0, -0.030], [0.030, -0.030], [0.052, -0.016], [0.058, 0.0], [0.0, 0.0]], Kit.HERE, brass if l.look != "paper" else Mats.of("painted_wood"), 0.003)
		var swing: LampSwing = null
		if l.look != "school":
			k.build(n, "Cup")
			k = Kit.new()
			k.frame = Kit.put(0, -HOOK, 0)
			swing = LampSwing.hang(n, room, HOOK, {"globe": -0.53, "drum": -0.425, "paper": -0.46, "dome": -0.59}[l.look], {"globe": 0.115, "drum": 0.23, "paper": 0.225, "dome": 0.18}[l.look])
		match l.look:
			"school":                              # white glass on a brass collar, close to the ceiling
				y = -0.17
				k.cylinder(0.030, 0.05, Vector3(0, -0.075, 0), brass, 0.002)
				k.lathe([[0.0, -0.245], [0.050, -0.243], [0.098, -0.222], [0.118, -0.180], [0.108, -0.140], [0.066, -0.105], [0.046, -0.085], [0.046, -0.072]], Kit.HERE, glow, 0.0)
			"globe":
				y = -0.52
				k.rod(Vector3(0, -0.02, 0), Vector3(0, -0.42, 0), 0.005, brass)
				k.cylinder(0.034, 0.045, Vector3(0, -0.435, 0), brass, 0.003)
				k.sphere(0.115, Vector3(0, -0.53, 0), glow)
			"drum":                                # linen shade, 46 cm wide
				y = -0.42
				k.rod(Vector3(0, -0.02, 0), Vector3(0, -0.40, 0), 0.003, Mats.of("black_metal"))
				var shade := shade_mat(Color(0.96, 0.90, 0.78))
				k.lathe([[0.230, -0.54], [0.230, -0.31]], Kit.HERE, shade, 0.0, 48)
				k.lathe([[0.228, -0.31], [0.228, -0.54]], Kit.HERE, shade, 0.0, 48)
				for e: float in [-0.54, -0.31]: k.lathe([[0.2265, e - 0.004], [0.2325, e - 0.004], [0.2325, e + 0.004], [0.2265, e + 0.004], [0.2265, e - 0.004]], Kit.HERE, Mats.of("cotton", Color(0.9, 0.85, 0.74)), 0.001, 48)
				k.lathe([[0.0, -0.528], [0.222, -0.528]], Kit.HERE, glow, 0.0, 40)
				k.sphere(0.034, Vector3(0, -0.42, 0), glow, 12)
			"paper":                               # round paper lantern with thin rings
				y = -0.46
				k.rod(Vector3(0, -0.02, 0), Vector3(0, -0.22, 0), 0.003, Mats.of("black_metal"))
				var p := []
				for i in 41:
					var t := PI * (0.06 + 0.88 * i / 40.0)
					p.append(Vector2(0.225 * sin(t) * (1.0 - 0.018 * (0.5 + 0.5 * cos(TAU * i / 2.0))), -0.46 - 0.215 * cos(t)))
				k.lathe(p, Kit.HERE, shade_mat(Color(0.97, 0.95, 0.90)), 0.0, 40)
			"dome":                                # enamel dome, white inside
				y = -0.60
				k.rod(Vector3(0, -0.02, 0), Vector3(0, -0.47, 0), 0.003, Mats.of("black_metal"))
				var out := [[0.185, -0.665], [0.180, -0.625], [0.150, -0.575], [0.095, -0.535], [0.040, -0.515], [0.032, -0.480], [0.0, -0.476]]
				k.lathe(out, Kit.HERE, Mats.of("gloss", Color(0.22, 0.30, 0.27)), 0.001, 48)
				var ins := []
				for q: Array in [[0.0, -0.523], [0.040, -0.525], [0.093, -0.543], [0.146, -0.582], [0.175, -0.628], [0.184, -0.665]]: ins.append(q)
				k.lathe(ins, Kit.HERE, Mats.of("gloss"), 0.0, 48)
				k.sphere(0.036, Vector3(0, -0.588, 0), glow, 12)
		var body := k.build(n if swing == null else swing.shade, "Body")
		if swing: body.layers = LivingShade.LAYER          # it moves, so it throws no shadow for lamps: each of them would draw all of its shadows again
		if World.light: World.light.add_lamp(StringName("ceiling_" + room), n, Color(1.0, 0.905, 0.775), 1.0, 7.0, Vector3(0, y, 0))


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
