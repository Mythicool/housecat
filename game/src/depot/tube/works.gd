extends RefCounted
## Rounded bends and the support bands share the carriage's measured path.

const Steel := preload("res://src/depot/steel.gd")
const Depot := preload("res://src/depot/depot.gd")

var glass := Steel.acrylic(Color(0.74, 0.92, 1.0, 0.08))
var metal := Steel.bare()
var yellow := Steel.paint(Steel.YELLOW)
var blue := Steel.paint(Steel.BLUE)
var black := Steel.rubber()
var glow := Steel.screen(Color("ffad32"), 2.4)
var hazard := Steel.stripes()


func build(depot: Node3D, entry: Vector3, muzzle: Vector3) -> Curve3D:
	var pipe := Curve3D.new()
	pipe.bake_interval = 0.16
	var points := [entry, Vector3(2.4, 9.5, 12), Vector3(16, 9.5, 12), Vector3(16, 9.5, -11), muzzle]
	pipe.add_point(entry)
	for i in range(1, 4):
		var a: Vector3 = points[i]
		var incoming := a.direction_to(points[i - 1])
		var outgoing := a.direction_to(points[i + 1])
		pipe.add_point(a + incoming * 1.25, Vector3.ZERO, -incoming * 0.69)
		pipe.add_point(a + outgoing * 1.25, -outgoing * 0.69)
	pipe.add_point(muzzle)
	var sections := []
	var braces := []
	for i in 161: sections.append(pipe.sample_baked(pipe.get_baked_length() * i / 160.0))
	for i in 36:
		var s := pipe.get_baked_length() * (float(i) + 0.35) / 36.0
		var at := pipe.sample_baked(s)
		var dir := at.direction_to(pipe.sample_baked(s + 0.04))
		braces.append(Transform3D(Basis.looking_at(dir, Vector3.FORWARD if absf(dir.y) > 0.95 else Vector3.UP), at))
	await depot.shell.draw("PneumaticGlass", &"roof", func(k: Kit) -> void:
		k.tube(sections, 0.35, Kit.HERE, glass, false, 0, 24), false)
	await depot.shell.draw("PneumaticSupports", &"roof", func(k: Kit) -> void:
		for t: Transform3D in braces:
			var ring := t * Kit.put(0, 0, 0.06, 0, -90)
			k.lathe([[0.344, 0], [0.386, 0], [0.386, 0.12], [0.344, 0.12]], ring, metal, 0.007, 24)
			k.lathe([[0.384, 0.04], [0.39, 0.04], [0.39, 0.08], [0.384, 0.08]], ring, yellow, 0.004, 24)
			k.box(Vector3(0.12, 0.12, 0.13), t.translated_local(Vector3.RIGHT * 0.38), blue)
			if t.origin.y > 9.05:
				k.rod(t.origin + Vector3.UP * 0.38, Vector3(t.origin.x, 11.25, t.origin.z), 0.022, metal)
		_intake(k, entry)
		var end := Kit.put(muzzle.x + 1.4, 9.04, muzzle.z, 0, 0, 90)
		k.lathe([[0.35, 0], [0.41, 0], [0.44, 1], [0.54, 1.28], [0.54, 1.43], [0.43, 1.43], [0.35, 0.03]], end, blue, 0.018, 32)
		k.lathe([[0.44, 0.53], [0.45, 0.53], [0.45, 0.88], [0.44, 0.88]], end, hazard, 0.004, 32)
		k.lathe([[0.53, 1.3], [0.55, 1.3], [0.55, 1.37], [0.54, 1.37]], end, glow, 0.003, 32)
	)
	# The amber diffuser lights the liner, the floor and whatever gets posted.
	depot.light.fill(&"intake", Depot.MIDDLE + entry - Vector3.UP * 0.61, Color("ffc274"), 0.72, 1.65).light_specular = 0.09
	return pipe


func _intake(k: Kit, entry: Vector3) -> void:
	var hall := k.frame
	k.frame = hall.translated_local(entry)
	# A rolled lip holds the diffuser between two steel beads. The steel lining
	# continues right up to the clear bore, even when seen straight from below.
	k.lathe([[0.61, -0.52], [0.565, -0.46], [0.405, -0.14], [0.373, -0.04]], Kit.HERE, yellow, 0.014, 64)
	k.tint = Color("cad1d4")
	k.lathe([[0.347, 0.0], [0.35, -0.065], [0.373, -0.15], [0.502, -0.409],
			[0.5, -0.421], [0.514, -0.433], [0.53, -0.465], [0.57, -0.53],
			[0.57, -0.58], [0.58, -0.59]], Kit.HERE, metal, 0.005, 64)
	k.tint = Color.WHITE
	k.lathe([[0.568, -0.59], [0.617, -0.59], [0.617, -0.52], [0.568, -0.52]], Kit.HERE, glow, 0.009, 64)
	k.lathe([[0.568, -0.58], [0.568, -0.596], [0.587, -0.596], [0.594, -0.58]], Kit.HERE, black, 0.006, 64)
	k.lathe([[0.61, -0.592], [0.625, -0.592], [0.625, -0.58], [0.61, -0.58]], Kit.HERE, metal, 0.003, 64)
	k.lathe([[0.582, -0.531], [0.625, -0.531], [0.625, -0.506], [0.588, -0.492],
			[0.578, -0.482]], Kit.HERE, metal, 0.005, 64)
	for i in 8:
		var turn := Kit.put(0, 0, 0, 45.0 * i + 22.5)
		k.box(Vector3(0.038, 0.086, 0.016), turn * Kit.put(0, -0.551, 0.62), metal, 0.003)
		Steel.bolt(k, turn * Kit.put(0, -0.519, 0.628, 0, 90), 0.019)
		# Riveted lap joints follow the one-in-two slope of the shell.
		var seam := turn * Kit.put(0, -0.30, 0.486, 0, -26.565)
		k.tint = Color("e8e6df")
		k.box(Vector3(0.032, 0.33, 0.006), seam, yellow, 0.0015)
		k.tint = Color.WHITE
		for h: float in [-0.128, 0.128]:
			k.lathe([[0.01, 0], [0.01, 0.003], [0.006, 0.007], [0, 0.008]],
					seam * Kit.put(0, h, 0.003, 0, 90), metal, 0.0, 8)
		_chevrons(k, i * PI / 4.0)
	# Split retaining flange. Nothing reaches the first pressure ring at +0.20.
	k.lathe([[0.35, -0.066], [0.446, -0.066], [0.446, -0.038], [0.35, -0.038]], Kit.HERE, yellow, 0.004, 48)
	k.lathe([[0.35, -0.039], [0.436, -0.039], [0.436, -0.024], [0.35, -0.024]], Kit.HERE, black, 0.002, 48)
	k.lathe([[0.35, -0.025], [0.446, -0.025], [0.446, 0.006], [0.394, 0.006],
			[0.394, 0.154], [0.347, 0.154], [0.347, 0.0]], Kit.HERE, blue, 0.006, 48)
	k.lathe([[0.365, 0.144], [0.401, 0.144], [0.401, 0.165], [0.349, 0.165]], Kit.HERE, metal, 0.004, 48)
	for i in 12:
		var turn := Kit.put(0, 0, 0, i * 30.0 + 15.0)
		Steel.bolt(k, turn * Kit.put(0, -0.066, 0.418, 0, 180), 0.028)
		Steel.bolt(k, turn * Kit.put(0, 0.006, 0.418), 0.026)
	for side: float in [-1.0, 1.0]:
		_support(k, side, entry.y)
	_feed(k)
	k.frame = hall


func _feed(k: Kit) -> void:
	# Flexible power lead leaves the rigid conduit behind the blue upright.
	var socket := Kit.put(0, 0, 0, 112.5) * Kit.put(0, -0.59, 0.613, 0, 180)
	k.lathe([[0.024, 0], [0.024, 0.02], [0.018, 0.02], [0.018, 0.036],
			[0.011, 0.04]], socket, metal, 0.002, 8)
	var plug := Kit.put(0.7, -1.29, -0.087)
	k.box(Vector3(0.08, 0.095, 0.08), plug, blue, 0.01)
	k.cylinder(0.021, 0.026, plug * Kit.put(0, 0.047, 0), metal)
	k.tube([plug.origin + Vector3.UP * 0.066,
			Vector3(0.7, -1.14, -0.087), Vector3(0.7, -0.865, -0.087),
			Vector3(0.68, -0.785, -0.135), socket.origin + Vector3.DOWN * 0.137,
			socket.origin + Vector3.DOWN * 0.036], 0.011, Kit.HERE, black, true, 0, 8)
	for y: float in [-1.14, -0.865]:
		k.box(Vector3(0.038, 0.021, 0.045), Vector3(0.7, y, -0.081), metal, 0.005)


func _chevrons(k: Kit, yaw: float) -> void:
	# Follow the taper with narrow facets so the ink lies against the paint.
	for tip: float in [-0.196, -0.302]:
		var line: Array[Vector3] = []
		for i in range(-3, 4):
			var a := yaw + 0.07 * i
			var y := tip - 0.023 * absi(i)
			for h: float in [y, y - 0.045]:
				var r := 0.337 - 0.5 * h
				line.append(Vector3(sin(a) * r, h, cos(a) * r))
		for i in range(0, 12, 2):
			k.quad(line[i], line[i + 2], line[i + 3], line[i + 1], black)


func _support(k: Kit, side: float, height: float) -> void:
	var foot := Vector3(0.7 * side, -height, 0)
	k.box(Vector3(0.27, 0.014, 0.27), foot + Vector3.UP * 0.007, black)
	k.box(Vector3(0.26, 0.027, 0.26), foot + Vector3.UP * 0.027, blue, 0.006)
	for x: float in [-0.092, 0.092]:
		for z: float in [-0.092, 0.092]:
			Steel.bolt(k, Kit.put(foot.x + x, foot.y + 0.04, z), 0.036)
	k.lathe([[0.096, 0.04], [0.096, 0.068], [0.08, 0.088], [0.08, 0.24],
			[0.065, 0.251]], foot, metal, 0.006, 24)
	k.lathe([[0.076, 0.10], [0.082, 0.10], [0.082, 0.218], [0.076, 0.218]], foot, hazard, 0.002, 24)
	# Bent rather than two capped tubes meeting at a square corner.
	k.tube([foot + Vector3.UP * 0.24, Vector3(foot.x, -0.06, 0), Vector3(foot.x, -0.02, 0),
			Vector3(0.687 * side, 0.03, 0), Vector3(0.65 * side, 0.067, 0),
			Vector3(0.60 * side, 0.08, 0), Vector3(0.38 * side, 0.08, 0)], 0.065, Kit.HERE, blue, false, 0, 20)
	k.lathe([[0.06, 0], [0.08, 0], [0.08, 0.037], [0.065, 0.045]],
			Kit.put(0.39 * side, 0.08, 0, 0, 0, -90.0 * side), metal, 0.004, 24)
