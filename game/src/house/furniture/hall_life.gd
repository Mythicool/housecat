class_name HallLife
extends Node3D
## Register the lamp after threading finishes; its evening hours respect manual light control.

var _next := 0.0


static func start(room: Node3D) -> void:
	var life := HallLife.new()
	life.name = "Life"
	room.add_child(life)
	life._lamp()
	life._hours()


func _lamp() -> void:
	var lamp := Node3D.new()
	lamp.name = "EntryTableLamp"
	lamp.transform = HallParts.CONSOLE * Kit.put(-0.34, HallParts.TOP, 0.14)
	add_child(lamp)
	var k := Kit.new()
	var brass := HallParts.m(k, &"brass")
	k.lathe([[0, 0], [0.065, 0], [0.068, 0.003], [0.068, 0.007], [0.065, 0.009],
		[0.062, 0.010], [0.061, 0.013], [0.052, 0.017], [0.036, 0.020], [0.026, 0.022],
		[0.021, 0.025], [0.019, 0.029], [0.019, 0.032], [0.013, 0.033], [0.012, 0.038],
		[0.009, 0.056], [0.008, 0.142], [0.011, 0.160], [0.014, 0.165], [0.014, 0.169],
		[0.011, 0.171], [0.007, 0.172], [0.007, 0.197]], Kit.HERE, brass, 0.0, 32)
	for i in 12:
		var a := i * TAU / 12.0
		var d := Vector3(sin(a), 0, cos(a))
		k.tube([d * 0.010 + Vector3.UP * 0.046, d * 0.009 + Vector3.UP * 0.056,
			d * 0.008 + Vector3.UP * 0.142, d * 0.010 + Vector3.UP * 0.158], 0.00075, Kit.HERE, brass, false, 0, 5)
	LivingTables._socket(k, brass, 0.201, 0.014, 0.222)
	LivingTables._shade(k, [[0.105, 0.180], [0.069, 0.345]], brass, 0.201, 0.014)
	k.sphere(Vector3(0.024, 0.032, 0.024), Vector3(0, 0.251, 0), Fixtures.glow_mat(Color(1.0, 0.90, 0.76)), 18)
	# Three wire spokes carry the finial just above the shade.
	for i in 3:
		var a := PI / 6.0 + i * TAU / 3.0
		k.tube([Vector3(0, 0.343, 0), Vector3(0.067 * cos(a), 0.344, 0.067 * sin(a))], 0.0013, Kit.HERE, brass, false, 0, 6)
	k.lathe([[0, 0.340], [0.007, 0.340], [0.007, 0.345], [0.004, 0.346], [0.004, 0.350],
		[0.007, 0.353], [0.007, 0.358], [0.004, 0.362], [0, 0.364]], Kit.HERE, brass, 0.0, 16)
	_pull_chain(k, brass)
	_flex(k)
	k.build(lamp, "BrassAndLinen")
	Kit.solid(lamp, Vector3(0.13, 0.017, 0.13), Kit.put(0, 0.0085, 0), &"metal", Mats.color("brass"))
	Kit.solid(lamp, Vector3(0.21, 0.165, 0.21), Kit.put(0, 0.2625, 0), &"fabric", Mats.color("linen", HallParts.CREAM))
	if World.light != null:
		World.light.add_lamp(&"entry_table", lamp, Color(1.0, 0.84, 0.61), 0.38, 3.8, Vector3(0, 0.245, 0))
		LivingShade.soften(&"entry_table", 35.0, 122.0)
		# This light is registered after LivingShade.trim() during room assembly.
		var bulb := World.light.lamps[&"entry_table"].light as OmniLight3D
		bulb.shadow_caster_mask &= ~LivingShade.LAYER


func _pull_chain(k: Kit, brass: Material) -> void:
	var end := Vector3(-0.024, 0.199, 0.006)
	k.tube([Vector3(0, 0.199, 0), end], 0.003, Kit.HERE, brass, false, 1, 8)
	k.tube([end, end + Vector3.DOWN * 0.087], 0.0006, Kit.HERE, brass, false, 0, 5)
	for i in 17:
		k.sphere(0.0016, end + Vector3.DOWN * (0.005 * (i + 1)), brass, 5)
	k.lathe([[0, -0.108], [0.0045, -0.107], [0.005, -0.104], [0.004, -0.099], [0.002, -0.086], [0, -0.086]], end, brass, 0.0, 10)


func _flex(k: Kit) -> void:
	# Run around the end of the console, clear of both drawer and back leg.
	var cable := HallParts.m(k, &"rubber", Color("43342a"))
	k.tube([Vector3(-0.048, 0.008, -0.039), Vector3(-0.079, 0.003, -0.055), Vector3(-0.16, 0.0025, -0.063),
		Vector3(-0.225, 0.0025, -0.065), Vector3(-0.236, -0.002, -0.065), Vector3(-0.241, -0.021, -0.065),
		Vector3(-0.242, -0.108, -0.065), Vector3(-0.228, -0.245, -0.065),
		Vector3(-0.174, -0.401, -0.066), Vector3(-0.102, -0.475, -0.071), Vector3(-0.041, -0.483, -0.076),
		Vector3(-0.003, -0.466, -0.080), Vector3(0, -0.427, -0.086), Vector3(0, -0.416, -0.103)],
		0.0024, Kit.HERE, cable, true, 0, 7)
	# Faceplate on the panelling behind the shelf, matching the house outlets.
	var plate := HallParts.m(k, &"painted_wood", Color("ede5d4"))
	k.extrude(Kit.round_rect(0.072, 0.117, 0.005), 0.009, Vector3(0, -0.436, -0.137), plate, 0.002)
	for y: float in [-0.4555, -0.4165]:
		k.extrude(Kit.round_rect(0.034, 0.028, 0.0095), 0.003, Vector3(0, y, -0.1315), plate, 0.0006)
	k.cylinder(0.0031, 0.0012, Kit.put(0, -0.436, -0.1327, 0, 90), HallParts.m(k, &"brass"), 0.0004)
	k.tint = Color("352a25")
	for side: float in [-1, 1]:
		k.box(Vector3(0.0022, 0.008, 0.001), Vector3(side * 0.0065, -0.452, -0.130), cable, 0.0)
	k.cylinder(0.0024, 0.001, Kit.put(0, -0.463, -0.1305, 0, 90), cable, 0.0)
	k.lathe([[0.012, 0], [0.013, 0.003], [0.012, 0.006], [0.012, 0.016], [0.010, 0.020],
		[0.005, 0.021], [0.004, 0.032], [0, 0.032]], Kit.put(0, -0.4165, -0.131, 0, 90), cable, 0.0, 16)
	for i in 3:
		k.cylinder(0.005, 0.0015, Kit.put(0, -0.4165, -0.108 + i * 0.003, 0, 90), cable, 0.0)


func _process(delta: float) -> void:
	_next -= delta
	if _next > 0:
		return
	_next = 1.0
	_hours()


func _hours() -> void:
	if World.light == null or World.clock == null or not World.light.automatic:
		return
	var hour: float = World.clock.hour
	World.light.switch(&"entry_table", hour >= 16.0 and hour < 22.8 or hour >= 6.5 and hour < 7.6)
