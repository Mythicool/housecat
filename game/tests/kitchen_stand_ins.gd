class_name KitchenStandIns
extends RefCounted
## Simple looks for the loose things of the kitchen, until the props module makes real bodies. Only for pictures: they do not move.

const P := preload("res://src/house/furniture/kitchen_parts.gd")


static func place(parent: Node3D) -> void:
	var by := {}
	for t: Dictionary in Plan.loose:
		if Plan.room_at((t.at as Transform3D).origin) != &"kitchen" and absf((t.at as Transform3D).origin.z + 1.0) > 0.4: continue
		var at: Vector3 = (t.at as Transform3D).origin
		var part := "%d_%d" % [int(at.x / 2.5), int(at.y > 1.0)]
		if not by.has(part): by[part] = Kit.new()
		var k: Kit = by[part]
		k.frame = t.at
		thing(k, t.kind, t.options)
	for part: String in by: (by[part] as Kit).build(parent, "Loose_" + part)


static func thing(k: Kit, kind: StringName, o: Dictionary) -> void:
	var c: Color = o.get("color", Color(0.9, 0.88, 0.82))
	var H := Kit.HERE
	match kind:
		&"glass":
			k.lathe([[0.0, 0.0], [0.030, 0.0], [0.032, 0.002], [0.0365, 0.118], [0.0350, 0.1185], [0.0305, 0.010], [0.0, 0.009]], H, "glass", 0.0008, 40)
			if o.has("holds"):
				k.lathe([[0.0, 0.0095], [0.0300, 0.0105], [0.0338, 0.084], [0.0, 0.0838]], H, "glass", 0.0004, 40)
		&"wine_glass": k.lathe([[0.0, 0.0], [0.034, 0.0], [0.034, 0.002], [0.006, 0.006], [0.0036, 0.020], [0.0036, 0.080], [0.012, 0.090], [0.036, 0.118], [0.041, 0.150], [0.034, 0.205], [0.0330, 0.205], [0.0400, 0.150], [0.035, 0.119], [0.0, 0.092]], H, "glass", 0.0008, 36)
		&"mug":
			k.lathe([[0.0, 0.0], [0.034, 0.0], [0.040, 0.006], [0.041, 0.088], [0.0385, 0.091], [0.036, 0.088], [0.035, 0.010], [0.0, 0.008]], H, P.m(k, &"glazed_ceramic", c), 0.0015, 32)
			k.tube([Vector3(0.038, 0.074, 0), Vector3(0.062, 0.076, 0), Vector3(0.070, 0.050, 0), Vector3(0.060, 0.026, 0), Vector3(0.038, 0.020, 0)], 0.0052, H, P.m(k, &"glazed_ceramic", c), true, 0)
			if o.has("holds"): k.lathe([[0.0, 0.066], [0.0355, 0.066]], H, P.m(k, &"gloss", Color(0.10, 0.05, 0.025)))
		&"bowl":
			var r: float = o.get("size", 0.08)
			k.lathe([[0.0, 0.0], [r * 0.45, 0.0], [r * 0.47, 0.006], [r * 0.93, r * 0.40], [r, r * 0.62], [r - 0.004, r * 0.625], [r * 0.89, r * 0.42], [r * 0.42, 0.011], [0.0, 0.009]], H, P.m(k, &"glazed_ceramic", c), 0.0015, 40)
			if o.get("holds") == "cereal": k.lathe([[0.0, r * 0.44], [r * 0.90, r * 0.43]], H, P.m(k, &"gloss", Color(0.95, 0.93, 0.88)))
		&"plate":
			var r: float = float(o.get("size", 0.2)) * 0.5
			k.lathe([[0.0, 0.0], [r * 0.58, 0.0], [r, 0.014], [r, 0.0165], [r * 0.60, 0.005], [0.0, 0.005]], H, P.m(k, &"porcelain"), 0.0012, 44)
		&"bread": k.extrude(Kit.round_rect(0.092, 0.085, 0.026), 0.014, Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), Vector3(0, 0.007, 0)), P.m(k, &"cork", Color(1.0, 0.86, 0.60)), 0.003)
		&"apple":
			k.lathe([[0.0, 0.006], [0.012, 0.0], [0.030, 0.012], [0.037, 0.036], [0.031, 0.060], [0.016, 0.068], [0.004, 0.061], [0.0, 0.058]], H, P.m(k, &"gloss", Color(0.66, 0.12, 0.07)), 0.004, 24)
			k.rod(Vector3(0, 0.058, 0), Vector3(0.004, 0.078, 0), 0.0013, P.m(k, &"walnut"))
		&"orange": k.sphere(Vector3(0.037, 0.035, 0.037), Vector3(0, 0.035, 0), P.m(k, &"leather", Color(1.0, 0.56, 0.08)), 22)
		&"egg": k.lathe([[0.0, 0.0], [0.010, 0.002], [0.0185, 0.012], [0.0215, 0.024], [0.0180, 0.040], [0.009, 0.053], [0.0, 0.056]], Kit.put(0, 0.0205, -0.026, 0, 90), P.m(k, &"plastic", Color(0.88, 0.70, 0.55)), 0.004, 20)
		&"jar":
			var s: float = o.get("size", 1.0)
			var fill := {"flour": Color(0.95, 0.93, 0.88), "sugar": Color(0.97, 0.97, 0.95), "rice": Color(0.93, 0.90, 0.80), "oats": Color(0.80, 0.68, 0.48), "pasta": Color(0.90, 0.72, 0.36), "coffee": Color(0.20, 0.11, 0.06), "tea": Color(0.22, 0.17, 0.09), "salt": Color(0.96, 0.96, 0.95),
				"honey": Color(0.75, 0.42, 0.06), "beans": Color(0.42, 0.13, 0.10), "lentils": Color(0.75, 0.38, 0.16), "nuts": Color(0.60, 0.40, 0.24), "corn": Color(0.93, 0.70, 0.18)}
			k.lathe([[0.0, 0.004], [0.044 * s, 0.004], [0.044 * s, 0.088 * s], [0.0, 0.092 * s]], H, P.m(k, &"cork" if o.get("holds") in ["oats", "pasta", "nuts", "beans", "lentils", "corn", "coffee", "tea"] else &"paper", fill.get(o.get("holds"), c)), 0.003, 28)
			k.lathe([[0.0, 0.0], [0.046 * s, 0.0], [0.048 * s, 0.005], [0.048 * s, 0.110 * s], [0.040 * s, 0.124 * s], [0.040 * s, 0.132 * s]], H, "glass", 0.002, 32)
			k.lathe([[0.0, 0.132 * s], [0.044 * s, 0.132 * s], [0.045 * s, 0.134 * s], [0.045 * s, 0.150 * s], [0.042 * s, 0.153 * s], [0.0, 0.153 * s]], H, P.m(k, &"birch"), 0.002, 28)
			if o.has("label"): P.label(k, StringName("label_" + o.label), 0.0484 * s, 0.040, Vector3(0, 0.036, 0), 140, 220)
		&"spoon", &"knife":
			k.rod(Vector3(0, 0.004, 0.09), Vector3(0, 0.0035, -0.03), [0.0045, 0.0025], P.m(k, &"chrome"), 2)
			k.sphere(Vector3(0.015 if kind == &"spoon" else 0.008, 0.0035, 0.026 if kind == &"spoon" else 0.045), Vector3(0, 0.004, -0.055), P.m(k, &"chrome"), 12)
		&"milk_carton":
			P.carton(k, &"milk", &"milk", Vector3(0.070, 0.190, 0.070), H, Color(0.93, 0.95, 0.95))
			k.extrude([Vector2(-0.035, 0), Vector2(0.035, 0), Vector2(0.002, 0.032), Vector2(0.002, 0.048), Vector2(-0.002, 0.048), Vector2(-0.002, 0.032)], 0.069, Kit.put(0, 0.190, 0), P.m(k, &"paper", Color(0.93, 0.95, 0.95)), 0.001)
		&"cereal_box": P.carton(k, &"cereal", &"cereal_side", Vector3(0.19, 0.28, 0.055), H, Color(0.12, 0.21, 0.42))
		&"sponge":
			k.slab(Vector3(0.105, 0.022, 0.068), 0.008, Vector3(0, 0.011, 0), P.m(k, &"cork", Color(1.0, 0.92, 0.35)), 0.003)
			k.slab(Vector3(0.105, 0.007, 0.068), 0.008, Vector3(0, 0.0255, 0), P.m(k, &"carpet", Color(0.20, 0.42, 0.22)), 0.001)
		&"plant_pot":
			if o.get("plant") in ["basil", "chives", "parsley"]: KitchenPlants.herb(k, ["basil", "chives", "parsley"].find(o.plant))
			else:
				var s: float = o.get("size", 0.05)
				k.lathe([[0.0, 0.0], [s * 0.72, 0.0], [s * 0.95, s * 1.5], [s * 1.05, s * 1.5], [s * 1.05, s * 1.8], [s * 0.95, s * 1.8], [s * 0.9, s * 1.4], [0.0, s * 1.35]], H, P.m(k, &"glazed_ceramic", Color(0.90, 0.88, 0.82)), 0.0015, 28)
				k.lathe([[0.0, s * 1.55], [s * 0.93, s * 1.55]], H, P.m(k, &"soil"))
				if o.get("plant") == "cactus":
					k.sphere(Vector3(s * 0.55, s * 1.0, s * 0.55), Vector3(0, s * 2.3, 0), P.m(k, &"leaf", Color(0.75, 0.90, 0.60)), 16)
				else:
					for i in 26:
						var t := Kit.put(0, s * 1.6, 0, i * 137.5) * Kit.put(0, 0.01, 0, 0, 62.0 - i * 1.6)
						k.sheet(2, 8, func(u: float, v: float) -> Vector3:
							var w := 1.0 - v
							return Vector3((u - 0.5) * 0.030 * sin(PI * clampf(w * 0.93 + 0.07, 0, 1)) , -0.10 * w * w, -0.17 * w), t, P.m(k, &"leaf", Color(0.8, 1.0, 0.65)), Vector2(0.03, 0.17))
		&"candle":
			k.lathe([[0.0, 0.0], [0.046, 0.0], [0.050, 0.004], [0.046, 0.007], [0.018, 0.008], [0.016, 0.022], [0.0135, 0.022], [0.0135, 0.010], [0.0, 0.010]], H, P.brass(k), 0.001, 28)
			k.lathe([[0.0, 0.010], [0.0115, 0.010], [0.0112, 0.150], [0.008, 0.152], [0.0, 0.149]], H, P.m(k, &"plastic", c), 0.002, 18)
			k.rod(Vector3(0, 0.149, 0), Vector3(0.001, 0.159, 0), 0.0009, P.dark(k))
		&"figure":
			k.sphere(Vector3(0.028, 0.024, 0.038), Vector3(0, 0.026, 0), P.m(k, &"porcelain"), 20)
			k.sphere(Vector3(0.013, 0.016, 0.013), Vector3(0, 0.054, -0.026), P.m(k, &"porcelain"), 14)
			k.sphere(Vector3(0.004, 0.008, 0.009), Vector3(0, 0.071, -0.026), P.m(k, &"gloss", Color(0.75, 0.10, 0.06)), 10)
			k.sphere(Vector3(0.006, 0.020, 0.012), Transform3D(Basis(Vector3.RIGHT, 0.7), Vector3(0, 0.050, 0.036)), P.m(k, &"porcelain"), 12)
		&"snow_globe":
			k.lathe([[0.0, 0.0], [0.036, 0.0], [0.038, 0.004], [0.030, 0.024], [0.0, 0.024]], H, P.m(k, &"walnut"), 0.002, 28)
			k.sphere(0.036, Vector3(0, 0.054, 0), "glass", 30)
			k.lathe([[0.0, 0.024], [0.026, 0.026], [0.018, 0.034], [0.0, 0.037]], H, P.m(k, &"snow"), 0.002, 20)
			k.lathe([[0.012, 0.036], [0.0, 0.074]], H, P.m(k, &"leaf", Color(0.35, 0.55, 0.35)), 0.0, 10)
		&"vase":
			k.lathe([[0.0, 0.0], [0.030, 0.0], [0.048, 0.030], [0.050, 0.070], [0.030, 0.125], [0.021, 0.150], [0.026, 0.168], [0.023, 0.168], [0.018, 0.150], [0.026, 0.125], [0.045, 0.070], [0.0, 0.008]], H, P.m(k, &"glazed_ceramic", c), 0.0015, 36)
			var r := RandomNumberGenerator.new()
			r.seed = 9
			for i in 7:
				var a := i * 2.4
				var d := Vector3(cos(a), 0, sin(a))
				var pts := [Vector3(0, 0.02, 0) - d * 0.012, d * 0.012 + Vector3(0, 0.165, 0), d * r.randf_range(0.04, 0.08) + Vector3(0, r.randf_range(0.26, 0.32), 0), d * r.randf_range(0.09, 0.15) + Vector3(0, r.randf_range(0.36, 0.50), 0)]
				k.tube(pts, [0.0026, 0.0024, 0.0018, 0.0010], H, P.m(k, &"bark", Color(1.5, 1.2, 1.0)), true, 0, 5)
				for j in 6:
					var q: Vector3 = (pts[2] as Vector3).lerp(pts[3], j / 5.0) + Vector3(r.randf_range(-0.008, 0.008), 0, r.randf_range(-0.008, 0.008))
					k.sphere(0.0062, q, P.m(k, &"gloss", Color(0.72, 0.08, 0.05)), 8)
		&"magazine":
			for i in 3: k.box(Vector3(0.21, 0.0022, 0.29), Kit.put(0.001 * i, 0.0012 + i * 0.0024, 0, i * 1.2 - 1.0), P.m(k, &"paper", Color(0.90, 0.89, 0.85)), 0.0003)
			for i in 9: k.box(Vector3(0.086 if i > 0 else 0.18, 0.0002, 0.006 if i > 0 else 0.02), Vector3(-0.048 + 0.096 * (i % 2) if i > 0 else 0.0, 0.0073, -0.115 + (i / 2) * 0.030 + (0.02 if i > 0 else 0.0)), P.m(k, &"paper", Color(0.35, 0.35, 0.35)), 0.0)
		&"glasses":
			for s: float in [-1.0, 1.0]:
				var ring := []
				for i in 17: ring.append(Vector3(s * 0.034 + 0.024 * cos(TAU * i / 16.0), 0.022 + 0.020 * sin(TAU * i / 16.0), 0))
				k.tube(ring, 0.0014, H, P.dark(k), false, 0, 6)
				k.tube([Vector3(s * 0.058, 0.026, 0), Vector3(s * 0.062, 0.027, 0.06), Vector3(s * 0.060, 0.018, 0.13)], 0.0013, H, P.dark(k), true, 1, 6)
			k.rod(Vector3(-0.010, 0.026, 0), Vector3(0.010, 0.026, 0), 0.0014, P.dark(k))
		&"keys":
			var ring := []
			for i in 17: ring.append(Vector3(0.015 * cos(TAU * i / 16.0), 0.002, 0.015 * sin(TAU * i / 16.0)))
			k.tube(ring, 0.0010, H, P.m(k, &"chrome"), false, 0, 5)
			for i in 3: k.box(Vector3(0.010, 0.002, 0.052), Kit.put(0, 0.0025 + i * 0.001, 0, i * 50 + 10) * Kit.put(0, 0, 0.038), P.brass(k) if i == 1 else P.m(k, &"chrome"), 0.0005)
		&"letter":
			k.box(Vector3(0.220, 0.0012, 0.110), Vector3(0, 0.0006, 0), P.m(k, &"paper"), 0.0)
			k.box(Vector3(0.022, 0.0003, 0.026), Vector3(0.092, 0.0013, -0.036), P.m(k, &"paper", Color(0.72, 0.30, 0.24)), 0.0)
			for i in 3: k.box(Vector3(0.060, 0.0002, 0.0016), Vector3(0.020, 0.0013, 0.004 + i * 0.010), P.m(k, &"paper", Color(0.15, 0.17, 0.30)), 0.0)
		&"pen": k.rod(Vector3(0, 0.005, -0.070), Vector3(0, 0.005, 0.070), [0.0022, 0.0045], P.m(k, &"gloss", Color(0.10, 0.18, 0.42)), 1)
		&"phone": k.slab(Vector3(0.074, 0.008, 0.152), 0.010, Vector3(0, 0.004, 0), P.black_glass(k), 0.002)
		&"bottle": k.lathe([[0.0, 0.0], [0.036, 0.0], [0.038, 0.004], [0.038, 0.170], [0.030, 0.205], [0.014, 0.240], [0.013, 0.290], [0.016, 0.292], [0.016, 0.305], [0.0, 0.305]], H, P.m(k, &"gloss", c), 0.003, 28)
		&"picture_frame":
			k.box(Vector3(0.15, 0.19, 0.012), Kit.put(0, 0.096, 0, 0, 10), P.m(k, &"oak"), 0.003)
			P.card(k, &"polaroid", Kit.put(0, 0.096, -0.0068, 0, 10) * Kit.put(0, 0, 0, 180), Vector2(0.115, 0.150))
		&"toy_mouse":
			k.sphere(Vector3(0.019, 0.016, 0.034), Vector3(0, 0.016, 0), P.m(k, &"terry", Color(0.45, 0.45, 0.47)), 16)
			for s: float in [-1.0, 1.0]: k.sphere(Vector3(0.009, 0.009, 0.002), Vector3(s * 0.012, 0.030, -0.018), P.m(k, &"terry", Color(0.80, 0.55, 0.55)), 10)
			k.tube([Vector3(0, 0.010, 0.032), Vector3(0.014, 0.004, 0.055), Vector3(-0.008, 0.003, 0.085), Vector3(0.012, 0.003, 0.110)], 0.0018, H, P.m(k, &"terry", Color(0.80, 0.55, 0.55)), true, 1, 5)
		&"ball":
			k.sphere(0.021, Vector3(0, 0.021, 0), P.m(k, &"plastic", Color(0.86, 0.32, 0.16)), 20)
		&"hair_tie", &"spring":
			var ring := []
			for i in 25: ring.append(Vector3(0.020 * cos(TAU * i / 24.0), 0.003 + (0.0 if kind == &"hair_tie" else 0.03 * i / 24.0), 0.018 * sin(TAU * i / 24.0)))
			k.tube(ring, 0.0026, H, P.m(k, &"cotton", Color(0.25, 0.20, 0.42)), false, 0, 6)
		_: k.box(Vector3(0.05, 0.05, 0.05), Vector3(0, 0.025, 0), P.m(k, &"plastic", Color(0.5, 0.5, 0.5)))
	k.tint = Color.WHITE
