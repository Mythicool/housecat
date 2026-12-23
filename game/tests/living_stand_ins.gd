extends RefCounted
## Simple looks for the loose things of the living room, until the props module makes real bodies. Only for pictures: they do not move.

static func place(parent: Node3D) -> void:
	var old := parent.get_node_or_null(^"StandIns")
	if old: old.free()
	var root := Node3D.new()
	root.name = "StandIns"
	parent.add_child(root)
	var kitchen: GDScript = load("res://tests/kitchen_stand_ins.gd") if ResourceLoader.exists("res://tests/kitchen_stand_ins.gd") else null
	var by := {}
	for t: Dictionary in Plan.loose:
		var p: Vector3 = (t.at as Transform3D).origin
		if Plan.room_at(p) != &"living" and p.x > -6.6 and p.z < 5.0: continue
		var part := "%d_%d" % [int(p.x / 2.2), int(p.z / 2.2)]
		if not by.has(part): by[part] = LivingKit.new()
		var k: LivingKit = by[part]
		k.frame = t.at
		if not _own(k, t.kind, t.options) and kitchen: kitchen.call(&"thing", k, t.kind, t.options)
		k.tint = Color.WHITE
	for part: String in by: (by[part] as LivingKit).place(root, "Loose_" + part)


static func _own(k: Kit, kind: StringName, o: Dictionary) -> bool:
	var c: Color = o.get("color", Color(0.9, 0.88, 0.82))
	var at := k.frame
	match kind:
		&"cushion":
			var s: float = o.size
			k.pillow(Vector3(s, s * 0.38, s), Kit.HERE, Mats.of(o.get("cloth", "linen"), c), 0.0035)
		&"book":
			var s: Vector3 = o.size
			LivingBooks.book(k, Kit.put(s.x * 0.5, s.y * 0.5, 0, 90) * Transform3D(Basis(Vector3(0, 0, 1), PI * 0.5), Vector3(s.z * 0.5, 0, 0)), Vector3(s.y, s.z, s.x), c)
		&"remote":
			k.slab(Vector3(0.042, 0.014, 0.165), 0.010, Vector3(0, 0.0085, 0), Mats.of("plastic", Color(0.06, 0.06, 0.065)), 0.004)
			for i in 21: k.cylinder(0.0036, 0.0022, Vector3((i % 3 - 1) * 0.0115, 0.0150, -0.060 + (i / 3) * 0.0155), Mats.of("rubber", Color(0.30, 0.30, 0.31) if i != 0 else Color(0.8, 0.1, 0.08)), 0.0006)
		&"picture_frame":
			var s: float = o.size
			var f := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(12.0)), Vector3(0, 0, 0.0))
			LivingWalls.picture(k, f * Kit.put(0, s * 0.5 + 0.004, 0), [0, 2, 4, 5][int(at.origin.x * 37.0 + at.origin.z * 91.0) & 3], Vector2(s * 0.62, s * 0.80), Mats.of("oak", Color(0.7, 0.6, 0.5)) if s > 0.17 else Mats.of("brass"), 0.008, 0.012)
			k.box(Vector3(0.05, s * 0.75, 0.004), Kit.put(0, s * 0.36, 0.045, 0, -16), Mats.of("cardboard", Color(0.4, 0.35, 0.3)), 0.001)
		&"yarn_ball":
			var n := RandomNumberGenerator.new()
			n.seed = 4
			var wool := Mats.of("cotton", c)
			k.sphere(0.036, Vector3(0, 0.038, 0), wool, 20)
			for i in 26:
				var axis := Vector3(n.randf_range(-1, 1), n.randf_range(-1, 1), n.randf_range(-1, 1)).normalized()
				var a := axis.cross(Vector3.UP).normalized()
				var b := axis.cross(a)
				var ring := []
				for j in 25: ring.append(Vector3(0, 0.038, 0) + (a * cos(TAU * j / 24.0) + b * sin(TAU * j / 24.0)) * 0.0372 + axis * n.randf_range(-0.004, 0.004))
				k.tube(ring, 0.0015, Kit.HERE, wool, false, 0, 5)
			k.tube([Vector3(0.03, 0.01, 0.02), Vector3(0.08, 0.0016, 0.05), Vector3(0.14, 0.0016, 0.01), Vector3(0.22, 0.0016, 0.07), Vector3(0.33, 0.0016, 0.03)], 0.0015, Kit.HERE, wool, true, 1, 5)
		&"slipper":
			var felt := Mats.of("terry", c)
			k.slab(Vector3(0.088, 0.014, 0.255), 0.042, Vector3(0, 0.007, 0), Mats.of("rubber", Color(0.2, 0.17, 0.15)), 0.004)
			k.sheet(14, 10, func(u: float, v: float) -> Vector3:
				var a := PI * u
				var z := -0.122 + v * 0.135
				var w := 0.044 * sqrt(clampf(1.0 - pow(maxf(0.35 - v, 0.0) / 0.36, 2.0), 0.0, 1.0))
				return Vector3(cos(a) * w * 1.02, 0.012 + sin(a) * (0.030 + 0.030 * v), z), Kit.HERE, felt, Vector2(0.14, 0.14), 0.005)
			k.slab(Vector3(0.080, 0.008, 0.245), 0.038, Vector3(0, 0.017, 0), Mats.of("carpet", Color(0.86, 0.80, 0.70)), 0.003)
		&"sock": k.sheet(10, 10, func(u: float, v: float) -> Vector3: return Vector3((u - 0.5) * 0.085, 0.008 + 0.010 * sin(u * 9.0 + v * 4.0) * sin(v * 7.0) + 0.008, (v - 0.5) * 0.17 + 0.05 * u * v), Kit.HERE, Mats.of("knit", c, 0.35), Vector2(0.1, 0.18), 0.006)
		&"headphones":
			var black := Mats.of("plastic", Color(0.07, 0.07, 0.075))
			var arc := []
			for i in 13: arc.append(Vector3(0.082 * cos(PI * i / 12.0), 0.012, -0.095 * sin(PI * i / 12.0) - 0.02))
			k.tube(arc, 0.007, Kit.HERE, black, true, 1, 8)
			for s: float in [-1.0, 1.0]: k.cylinder(0.036, 0.030, Kit.put(s * 0.080, 0.036, 0.0, 0, 0, 78.0 * s), Mats.of("leather", Color(0.12, 0.11, 0.11)), 0.009)
		&"camera":
			k.box(Vector3(0.132, 0.078, 0.036), Vector3(0, 0.039, 0), Mats.of("leather", Color(0.10, 0.10, 0.10)), 0.004)
			for y: float in [0.071, 0.007]: k.box(Vector3(0.134, 0.016, 0.038), Vector3(0, y, 0), Mats.of("brushed_metal"), 0.004)
			k.lathe([[0.0, 0.0], [0.029, 0.0], [0.029, 0.018], [0.025, 0.020], [0.025, 0.038], [0.021, 0.038], [0.019, 0.030], [0.0, 0.028]], Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0.038, -0.018)), Mats.of("black_metal"), 0.001)
		&"paper_sheet":
			k.box(Vector3(0.21, 0.0006, 0.29), Vector3(0, 0, 0), Mats.of("paper", Color(0.97, 0.95, 0.89)), 0.0)
			for i in 40: k.box(Vector3(0.175, 0.0003, 0.0006), Vector3(0, 0.0005, -0.115 + (i / 5) * 0.030 + (i % 5) * 0.0036), Mats.plain(Color(0.2, 0.19, 0.18), 0.8), 0.0)
			for i in 90: k.box(Vector3(0.0036, 0.0003, 0.0028), Vector3(-0.080 + (i % 12) * 0.0145 + 0.003 * sin(i * 2.3), 0.0006, -0.113 + (i / 12) * 0.030 + 0.0018 * ((i * 7) % 8)), Mats.plain(Color(0.1, 0.1, 0.1), 0.8), 0.0)
		&"metronome":
			var wood := Mats.of("walnut")
			for i in 1: k.lathe([[0.075, 0.0], [0.080, 0.004], [0.080, 0.018], [0.068, 0.024], [0.034, 0.205], [0.0, 0.222]], Transform3D(Basis(Vector3.UP, PI * 0.25)), wood, 0.002, 4)
			k.box(Vector3(0.004, 0.15, 0.002), Kit.put(0.012, 0.115, -0.048, 0, 9, -6), Mats.of("chrome"), 0.0005)
			k.box(Vector3(0.016, 0.014, 0.006), Kit.put(0.019, 0.155, -0.040, 0, 9, -6), Mats.of("brass"), 0.001)
		&"record":
			k.box(Vector3(0.315, 0.0032, 0.315), Vector3(0, 0.0016, 0), Mats.of("paper", Color(0.72, 0.40, 0.22)), 0.0005)
			k.lathe([[0.095, 0.0034], [0.0, 0.0034]], Kit.HERE, Mats.of("paper", Color(0.93, 0.86, 0.68)), 0.0, 40)
			k.lathe([[0.050, 0.0036], [0.0, 0.0036]], Kit.put(0.03, 0, 0.03), Mats.of("paper", Color(0.16, 0.26, 0.30)), 0.0, 40)
		&"controller":
			var white := Mats.of("plastic", Color(0.90, 0.90, 0.90))
			k.slab(Vector3(0.10, 0.030, 0.060), 0.028, Vector3(0, 0.028, -0.01), white, 0.012)
			for s: float in [-1.0, 1.0]:
				k.tube([Vector3(s * 0.045, 0.028, -0.012), Vector3(s * 0.060, 0.025, 0.018), Vector3(s * 0.064, 0.016, 0.055)], [0.020, 0.018, 0.012], Kit.HERE, white, true, 2, 12)
				k.cylinder(0.008, 0.012, Vector3(s * 0.022, 0.040, 0.008), Mats.of("rubber", Color(0.12, 0.12, 0.12)), 0.002)
		&"dice":
			k.box(Vector3.ONE * 0.016, Vector3(0, 0.008, 0), Mats.of("gloss", Color(0.95, 0.94, 0.90)), 0.0022)
			for q: Vector2 in [Vector2(-1, -1), Vector2(1, 1), Vector2.ZERO]: k.sphere(Vector3(0.0014, 0.0004, 0.0014), Vector3(q.x * 0.0042, 0.016, q.y * 0.0042), Mats.plain(Color(0.05, 0.05, 0.05)), 6)
		&"alarm_clock":
			k.box(Vector3(0.11, 0.115, 0.045), Vector3(0, 0.060, 0), Mats.of("leather", Color(0.45, 0.24, 0.13)), 0.012)
			k.lathe([[0.0, 0.0], [0.040, 0.0], [0.043, 0.003], [0.043, 0.006], [0.040, 0.007], [0.038, 0.004], [0.0, 0.004]], Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0.062, -0.0215)), Mats.of("brass"), 0.0005)
			k.cylinder(0.037, 0.0006, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0.062, -0.0258)), Mats.of("paper", Color(0.96, 0.94, 0.86)), 0.0)
			for a: float in [-0.9, 0.55]: k.box(Vector3(0.0022, 0.026, 0.0008), Transform3D(Basis(Vector3(0, 0, 1), a), Vector3(-sin(a) * 0.012, 0.062 + cos(a) * 0.012, -0.0270)), Mats.plain(Color(0.05, 0.05, 0.05)), 0.0)
		&"feather":
			k.tint = Color(0.92, 0.90, 0.86)
			k.sheet(8, 12, func(u: float, v: float) -> Vector3: return Vector3((u - 0.5) * 0.038 * sin(PI * pow(v * 0.92 + 0.06, 0.8)), 0.003 + 0.018 * v * v + 0.004 * absf(u - 0.5) * 2.0, 0.07 - v * 0.16), Kit.HERE, Mats.of("cotton"), Vector2(0.04, 0.16), 0.0006)
			k.tint = Color.WHITE
		_: return false
	return true
