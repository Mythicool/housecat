extends RefCounted
## Keep the glass separate so the porch switch can light both sets of bulbs.


static func make(root: Node3D, at: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = "PorchLights"
	root.add_child(n)
	_lantern(n, at)
	_string(n)
	return n


static func _lantern(n: Node3D, at: Vector3) -> void:
	var k := Kit.new()
	k.frame = Transform3D(Basis.IDENTITY, at)
	var metal := Garden.mat(&"", Color.WHITE, 0.5)
	var black := Color("181b1e5c")
	var brass := Color("b082485c")
	var centre := Vector3(0, 0, 0.105)
	# Stepped backplate and a crook turned down onto the crown.
	k.tint = black
	k.box(Vector3(0.085, 0.20, 0.012), Vector3(0, 0.02, 0.006), metal, 0.004)
	k.box(Vector3(0.065, 0.176, 0.010), Vector3(0, 0.02, 0.016), metal, 0.004)
	k.tube([Vector3(0, 0.064, 0.017), Vector3(0, 0.113, 0.041),
		Vector3(0, 0.158, 0.076), Vector3(0, 0.158, 0.099), Vector3(0, 0.136, 0.105)],
		0.007, Kit.HERE, metal, true, 0, 8)
	# Rolled shade, drip edge and matching lower pan.
	k.lathe([[0, 0.093], [0.065, 0.085], [0.078, 0.084], [0.081, 0.087],
		[0.081, 0.092], [0.075, 0.096], [0.040, 0.112], [0.024, 0.130],
		[0.013, 0.130], [0.013, 0.142], [0, 0.142]], centre, metal, 0.0, 20)
	k.lathe([[0, -0.113], [0.021, -0.110], [0.045, -0.101], [0.055, -0.098],
		[0.055, -0.088], [0.052, -0.084], [0.028, -0.084], [0.020, -0.070],
		[0, -0.070]], centre, metal, 0.0, 20)
	for i in 6:
		var radial := Vector3(cos(i * TAU / 6.0), 0, sin(i * TAU / 6.0))
		k.tube([centre + radial * 0.049 + Vector3.DOWN * 0.090,
			centre + radial * 0.068 + Vector3.UP * 0.090], 0.0032, Kit.HERE, metal, false, 0, 6)
	k.tint = brass
	for y: float in [-0.050, 0.090]:
		k.lathe([[0.005, 0], [0.005, 0.002], [0, 0.004]], Kit.put(0, y, 0.020, 0, 90), metal, 0.0, 8)
	k.lathe([[0.015, 0.130], [0.018, 0.132], [0.018, 0.136], [0.012, 0.138]], centre, metal, 0.0, 16)
	k.lathe([[0.054, -0.095], [0.056, -0.094], [0.056, -0.091], [0.054, -0.090]], centre, metal, 0.0, 20)
	# The globe's neck sits inside the lip of the brass socket.
	k.lathe([[0.018, -0.071], [0.018, -0.065], [0.015, -0.063], [0.015, -0.044],
		[0.018, -0.043], [0.018, -0.038], [0, -0.038]], centre, metal, 0.0, 16)
	k.build(n, "Lantern")
	var g := Kit.new()
	g.frame = k.frame
	g.lathe([[0.012, -0.040], [0.013, -0.030], [0.024, -0.009], [0.027, 0.005],
		[0.025, 0.021], [0.018, 0.033], [0.009, 0.039], [0, 0.041]],
		centre, Fixtures.glow_mat(Color(1.0, 0.72, 0.42)), 0.0, 16)
	g.build(n, "Bulb", Kit.HERE, false)


static func _string(n: Node3D) -> void:
	var wire := Kit.new()
	var rubber := Garden.mat(&"", Color.WHITE, 0.0)
	var spots := []
	var top := Porch.DECK + Porch.RAIL - 0.045
	var centre := Vector3((Porch.X0 + Porch.X1) * 0.5, 0, (Porch.Z0 + Porch.Z1) * 0.5)
	for side: Array in PorchMake.sides():
		var a: Vector3 = side[0]
		var b: Vector3 = side[1]
		var way := (b - a).normalized()
		var inward := Vector3.UP.cross(way)
		if inward.dot(centre - a) < 0.0: inward = -inward
		var length := a.distance_to(b)
		var spans := maxi(roundi(length / 1.55), 1) # same posts as PorchMake.rail
		var count := int(length / 0.14) + 1
		var points := []
		var last := Vector3.ZERO
		for i in spans + 1:
			# Shift end clips away from the crossing rail at the corners.
			var pin := a.lerp(b, i / float(spans)) + inward * 0.051 + Vector3.UP * top
			if i == 0: pin += way * 0.031
			if i == spans: pin -= way * 0.031
			wire.tint = Color("8867455c")
			wire.box(Vector3(0.014, 0.012, 0.014), pin - inward * 0.001, rubber, 0.0)
			if i > 0:
				var bulbs := roundi(count * i / float(spans)) - roundi(count * (i - 1.0) / spans)
				var sag := last.distance_to(pin) * 0.044
				wire.tint = Color("1d3029")
				for j in bulbs:
					var u := (j + 0.5) / bulbs
					var p := last.lerp(pin, u) + Vector3.DOWN * (4.0 * sag * u * (1.0 - u))
					points.append(p)
					# Tilt the whole fitting about its cable joint.
					var tilt := Basis(way, 0.29 * sin(spots.size() * 2.4))
					var fitting := Transform3D(tilt, p)
					wire.lathe([[0, -0.009], [0.006, -0.010], [0.006, -0.007],
						[0.0034, 0.001], [0, 0.002]], fitting, rubber, 0.0, 5)
					spots.append(fitting.translated_local(Vector3.DOWN * 0.016))
			points.append(pin)
			last = pin
		wire.tint = Color("0b150f")
		wire.tube(points, 0.0022, Kit.HERE, rubber, false, 0, 5)
	wire.build(n, "Wire", Kit.HERE, false)
	var bulb := Kit.new()
	bulb.lathe([[0, -0.011], [0.0048, -0.008], [0.0062, -0.002], [0.0058, 0.004], [0.0038, 0.008]],
		Kit.HERE, Fixtures.glow_mat(Color(1.0, 0.66, 0.33)), 0.0, 6)
	Kit.spread(n, "Bulbs", bulb.mesh(), spots, false)
