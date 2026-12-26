class_name PropShapesKitchen
extends RefCounted
## Looks of the loose things in the kitchen and of everything that breaks. Origin: middle of the underside, front to -z.
## k gets the thing itself, fill gets what is inside (it disappears when it is spilled).

const P := preload("res://src/house/furniture/kitchen_parts.gd")


static func build(k: Kit, kind: StringName, o: Dictionary, fill: Kit) -> bool:
	var c: Color = o.get("color", Color(0.9, 0.88, 0.82))
	var H := Kit.HERE
	match kind:
		&"glass", &"wine_glass", &"cup":
			var w := PropWalls.of(kind, o)
			k.lathe(PropWalls.profile(w), H, "glass", 0.0008, 40)
			if w.has("keep"): k.lathe(w.keep, H, "glass", 0.0008, 32)
			if o.has("holds"): fill.lathe([[0.0, 0.0095], [0.0302, 0.0105], [0.0338, 0.084], [0.0, 0.0838]] if kind == &"glass" else [[0.0, 0.094], [0.034, 0.120], [0.0385, 0.148], [0.0, 0.148]], H, _liquid(o.holds), 0.0004, 40)
		&"mug":
			var w := PropWalls.of(kind, o)
			_banded(k, PropWalls.profile(w), 2, [0.765, 0.793, 0.825, 0.836], c, &"glazed_ceramic", 32, 0.0015)
			k.tube(w.handle, 0.0052, H, P.m(k, &"glazed_ceramic", c), true, 0)
			if o.has("holds"):
				fill.lathe([[0.03585, 0.0667], [0.03495, 0.066], [0, 0.066]], H, _liquid(o.holds), 0.0, 32)
		&"bowl":
			var w := PropWalls.of(kind, o)
			var r: float = w.out[-1][0]
			if o.get("holds", "") == "cereal":
				_banded(k, PropWalls.profile(w), 3, [0.41, 0.55, 0.64, 0.70], c, &"glazed_ceramic", 40, 0.0015)
			else:
				k.lathe(PropWalls.profile(w), H, P.m(k, &"glazed_ceramic", c), 0.0015, 40)
			match o.get("holds", ""):
				"cereal": _cereal(fill, r)
				"nuts":
					var n := RandomNumberGenerator.new()
					n.seed = 5
					for i in 26:
						var a := n.randf() * TAU
						var d := sqrt(n.randf()) * r * 0.70
						fill.sphere(Vector3(0.0085, 0.0075, 0.0105) * n.randf_range(0.85, 1.15), Kit.put(cos(a) * d, r * (0.24 + 0.16 * (d / r)) + n.randf() * 0.010, sin(a) * d, n.randf() * 360.0, n.randf() * 60.0), P.m(fill, &"walnut", Color(1.5, 1.2, 0.9)), 9)
				"rings and earrings":
					for i in 5:
						var ring := []
						for j in 17: ring.append(Vector3(0.0085 * cos(TAU * j / 16.0), 0.0085 * sin(TAU * j / 16.0), 0))
						fill.tube(ring, 0.0011, Kit.put(0.018 * cos(i * 2.1), 0.020 + 0.002 * i, 0.018 * sin(i * 2.1), i * 50, 65), P.brass(fill) if i % 2 == 0 else P.m(fill, &"chrome"), false, 0, 5)
		&"plate":
			# The breakfast plate has a raised centre. Its 14.7 mm seat meets
			# the bread's resting plane without changing the foot or rim.
			var walls := PropWalls.of(kind, o)
			var radius: float = walls.out[-1][0]
			if is_equal_approx(radius, 0.095) or is_equal_approx(radius, 0.105):
				walls["in"] = [[0, 0.0147], [radius * 0.625, 0.0147], [radius * 0.73, 0.012],
					[radius * 0.86, 0.013], [radius, 0.0165]]
			_banded(k, PropWalls.profile(walls), 3, [0.21, 0.34, 0.46, 0.51],
				Color.WHITE, &"porcelain", 44, 0.0012)
		&"jar":
			var w := PropWalls.of(kind, o)
			var s: float = w.out[-1][1] / 0.132
			var inside: String = o.get("holds", "")
			var color: Color = FILLS.get(inside, Color(0.90, 0.88, 0.82))
			fill.lathe([[0.0, 0.0045 * s], [0.0440 * s, 0.0065 * s], [0.0445 * s, 0.088 * s], [0.0, 0.092 * s]], H, P.m(fill, &"cork" if inside in COARSE else &"plaster", color), 0.002, 28)
			k.lathe(PropWalls.profile(w), H, "glass", 0.0015, 32)
			k.lathe(w.keep, H, P.m(k, &"birch"), 0.002, 28)
			if o.has("label"): P.label(k, StringName("label_" + o.label), 0.0484 * s, 0.040, Vector3(0, 0.036, 0), 140, 220)
		&"bottle":
			var w := PropWalls.of(kind, o)
			k.lathe([[0.0, 0.0], [0.036, 0.0], [0.038, 0.004], [0.038, 0.170], [0.030, 0.205], [0.014, 0.240], [0.013, 0.287]], H, P.m(k, &"gloss", c), 0.003, 28)
			k.lathe(w.keep, H, P.m(k, &"cork", Color(0.8, 0.7, 0.55)), 0.002, 20)
			k.lathe([[0.0386, 0.060], [0.0386, 0.130]], H, P.m(k, &"paper", Color(0.93, 0.90, 0.80)), 0.0, 28)
		&"vase":
			var w := PropWalls.of(kind, o)
			var s: float = w.out[-1][1] / 0.168
			k.lathe(PropWalls.profile(w), H, P.m(k, &"glazed_ceramic", c), 0.0015, 36)
			if o.has("holds"): twigs(fill, s, o.holds)
		&"plant_pot":
			var w := PropWalls.of(kind, o)
			k.lathe(PropWalls.profile(w), H, P.m(k, &"glazed_ceramic", o.get("color", Color(0.90, 0.88, 0.82))), 0.0015, 28)
			PropPlants.grow(fill, String(o.get("plant", "leaves")), (w.out[3][0] as float) / 1.05, o)
		&"paper":
			if o.get("text", "") == "half printed page" and not o.get("crumpled", false):
				# Same outline and fitted thickness as the stack of paper and
				# relief ink. The marks are now part of the sheet's one surface.
				var page := ShaderMaterial.new()
				page.shader = preload("res://shaders/house/print_test.gdshader")
				k.box(Vector3(0.21, 0.00075, 0.14), Vector3(0, 0.000375, 0), page, 0.0)
			elif o.get("crumpled", false):
				var n := FastNoiseLite.new()
				n.seed = 3
				n.frequency = 26.0
				n.fractal_octaves = 2
				k.sheet(26, 18, func(u: float, v: float) -> Vector3:
					var d := Vector3(cos(TAU * u) * sin(PI * v), cos(PI * v), sin(TAU * u) * sin(PI * v))
					return Vector3(0, 0.031, 0) + d * (0.031 + 0.011 * n.get_noise_3dv(d * 0.05)), H, P.m(k, &"paper", Color(0.97, 0.96, 0.92)), Vector2(0.2, 0.1))
			else:
				var s: Vector3 = o.size if o.get("size") is Vector3 else Vector3(0.21, 0.0004, 0.297)
				var high := maxf(float(o.get("sheets", 1)) * 0.0001, 0.0005)
				k.box(Vector3(s.x, high, s.z), Vector3(0, high * 0.5, 0), P.m(k, &"paper", Color(0.98, 0.97, 0.94)), 0.0)
				var ink := P.m(k, &"paper", Color(0.16, 0.17, 0.20))
				var r := RandomNumberGenerator.new()
				r.seed = hash(o.get("text", "page"))
				k.box(Vector3(s.x * r.randf_range(0.25, 0.5), 0.0001, 0.005), Vector3(-s.x * 0.18, high + 0.0002, -s.z * 0.40), ink, 0.0)
				for i in 26:
					if i % 7 == 6: continue
					var wide := s.x * (0.78 if (i + 1) % 7 != 6 else r.randf_range(0.2, 0.6))
					k.box(Vector3(wide, 0.0001, 0.0017), Vector3(-s.x * 0.39 + wide * 0.5, high + 0.0002, -s.z * 0.34 + i * s.z * 0.028), ink, 0.0)
		&"figure":
			var white := P.m(k, &"porcelain")
			k.sphere(Vector3(0.024, 0.024, 0.030), Vector3(0, 0.026, 0.004), white, 20)
			k.sphere(Vector3(0.013, 0.015, 0.013), Vector3(0, 0.062, -0.017), white, 14)
			k.tube([Vector3(0, 0.040, -0.008), Vector3(0, 0.056, -0.016)], [0.013, 0.009], H, white, true, 0, 12)
			for side: float in [-1.0, 1.0]:
				k.sphere(Vector3(0.0035, 0.007, 0.0025), Vector3(side * 0.008, 0.076, -0.015), white, 8)
				k.rod(Vector3(side * 0.009, 0.024, -0.020), Vector3(side * 0.009, 0.002, -0.024), 0.0042, white, 2)
				k.sphere(0.0013, Vector3(side * 0.005, 0.064, -0.0292), P.dark(k), 6)
			k.tube([Vector3(0, 0.016, 0.030), Vector3(0.012, 0.010, 0.036), Vector3(0.022, 0.008, 0.026)], [0.005, 0.003], H, white, true, 2, 8)
		&"snow_globe":
			var w := PropWalls.of(kind, o)
			k.lathe(w.keep, H, P.m(k, &"walnut"), 0.002, 28)
			k.lathe(PropWalls.profile(w), H, "glass", 0.0, 30)
			fill.lathe([[0.0, 0.024], [0.026, 0.026], [0.018, 0.034], [0.0, 0.037]], H, P.m(fill, &"snow"), 0.002, 20)
			for i in 3: fill.lathe([[0.012 - 0.003 * i, 0.036 + 0.011 * i], [0.0, 0.052 + 0.011 * i]], H, P.m(fill, &"leaf", Color(0.35, 0.55, 0.35)), 0.0, 10)
		&"egg":
			var shell := ShaderMaterial.new()
			shell.shader = preload("res://shaders/house/egg_shell.gdshader")
			k.tint = Color(0.88, 0.70, 0.55)
			k.lathe(PropWalls.of(kind, o).out, Kit.put(0, 0.0205, -0.028, 0, 90), shell, 0.0, 36)
		&"picture_frame":
			var v: Variant = o.get("size", 0.19)
			var h: float = v.y if v is Vector3 else v
			var wide: float = v.x if v is Vector3 else h * 0.78
			var f := Kit.put(0, h * 0.5 + 0.003, 0, 0, 10)
			var bar := minf(wide, h) * 0.11
			var wood := P.m(k, &"oak", o.get("color", Color(0.75, 0.62, 0.50)))
			for side: float in [-1.0, 1.0]:
				k.box(Vector3(bar, h, 0.013), f * Kit.put(side * (wide - bar) * 0.5, 0, 0), wood, 0.002)
				k.box(Vector3(wide - bar * 2.0, bar, 0.013), f * Kit.put(0, side * (h - bar) * 0.5, 0), wood, 0.002)
			k.box(Vector3(wide - bar, h - bar, 0.004), f * Kit.put(0, 0, 0.003), P.m(k, &"cardboard", Color(0.5, 0.42, 0.34)), 0.0)
			P.card(k, &"polaroid", f * Kit.put(0, 0, -0.0005, 180), Vector2(wide - bar * 2.0, h - bar * 2.0))
			fill.box(Vector3(wide - bar * 2.0, h - bar * 2.0, 0.0015), f * Kit.put(0, 0, -0.003), "glass", 0.0)
			k.box(Vector3(0.028, h * 0.72, 0.003), Kit.put(0, h * 0.35, 0.030, 0, -14), P.m(k, &"cardboard", Color(0.35, 0.30, 0.26)), 0.001)
		&"magazine":
			var s: Vector3 = o.size if o.get("size") is Vector3 else Vector3(0.21, 0.007, 0.28)
			var cover: Color = o.get("color", [Color(0.62, 0.22, 0.17), Color(0.20, 0.33, 0.40), Color(0.80, 0.62, 0.30)][String(o.get("title", "")).length() % 3])
			for i in 3: k.box(Vector3(s.x, s.y * 0.30, s.z), Kit.put(0.001 * i, s.y * (0.16 + 0.31 * i), 0, i * 0.7 - 0.7), P.m(k, &"paper", Color(0.92, 0.91, 0.87)), 0.0003)
			k.box(Vector3(s.x, 0.0003, s.z), Kit.put(0.002, s.y * 0.94, 0, 0.7), P.m(k, &"paper", cover), 0.0)
			k.box(Vector3(s.x * 0.72, 0.0003, s.z * 0.13), Kit.put(0.002, s.y * 0.94 + 0.0003, -s.z * 0.37, 0.7), P.m(k, &"paper", Color(0.95, 0.93, 0.86)), 0.0)
			for i in 4: k.box(Vector3(s.x * (0.42 - 0.05 * i), 0.0003, 0.005), Kit.put(-s.x * 0.22, s.y * 0.94 + 0.0003, s.z * (0.16 + 0.055 * i), 0.7), P.m(k, &"paper", Color(0.95, 0.93, 0.86)), 0.0)
		&"bread": _bread(k, o)
		&"apple":
			k.lathe([[0.0, 0.006], [0.012, 0.0], [0.030, 0.012], [0.037, 0.036], [0.031, 0.060], [0.016, 0.068], [0.004, 0.061], [0.0, 0.058]], H, P.m(k, &"gloss", Color(0.66, 0.12, 0.07)), 0.004, 24)
			k.rod(Vector3(0, 0.058, 0), Vector3(0.004, 0.078, 0), 0.0013, P.m(k, &"walnut"))
		&"cucumber":
			var green := P.m(k, &"leather", Color(0.20, 0.46, 0.11))
			var spine := []                                    # 27 cm along z, bent a little, with a pale end and the rest of the flower at the other one
			var thick := []
			for i in 15:
				var u := i / 14.0
				spine.append(Vector3(0.010 * sin(u * PI), 0.0225 + 0.002 * sin(u * PI), lerpf(-0.133, 0.133, u)))
				thick.append(0.0225 * pow(maxf(sin(PI * clampf(u * 0.93 + 0.035, 0.0, 1.0)), 0.0), 0.32))
			k.tube(spine, thick, H, green, true, 2, 20)
			var r := RandomNumberGenerator.new()
			r.seed = 7
			for i in 9:                                        # pale lines along the skin
				var a := TAU * i / 9.0
				var line := []
				for j in range(2, 12): line.append((spine[j] as Vector3) + Vector3(cos(a), sin(a), 0) * (float(thick[j]) + 0.0001))
				k.tube(line, 0.0011, H, P.m(k, &"leather", Color(0.46, 0.62, 0.22)), true, 1, 5)
			for i in 46:                                       # warts
				var j := r.randi_range(1, 13)
				var a := r.randf() * TAU
				k.sphere(Vector3(0.0021, 0.0021, 0.0021), (spine[j] as Vector3) + Vector3(cos(a) * float(thick[j]), sin(a) * float(thick[j]), r.randf_range(-0.009, 0.009)), P.m(k, &"leather", Color(0.27, 0.48, 0.15)), 6)
			k.cylinder(0.006, 0.010, Kit.put(0.0, 0.0225, 0.128, 0, 90), P.m(k, &"cork", Color(0.62, 0.66, 0.36)), 0.001)
		&"orange": k.sphere(Vector3(0.037, 0.035, 0.037), Vector3(0, 0.035, 0), P.m(k, &"leather", Color(1.0, 0.56, 0.08)), 22)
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
		&"candle":
			k.lathe([[0.0, 0.0], [0.046, 0.0], [0.050, 0.004], [0.046, 0.007], [0.018, 0.008], [0.016, 0.022], [0.0135, 0.022], [0.0135, 0.010], [0.0, 0.010]], H, P.brass(k), 0.001, 28)
			k.lathe([[0.0, 0.010], [0.0115, 0.010], [0.0112, 0.150], [0.008, 0.152], [0.0, 0.149]], H, P.m(k, &"plastic", c), 0.002, 18)
			k.rod(Vector3(0, 0.149, 0), Vector3(0.001, 0.159, 0), 0.0009, P.dark(k))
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
		_: return false
	k.tint = Color.WHITE
	return true


## A slice lies on the counter with the crown toward -z. Preserve its original
## 92 x 14 x 85 mm box. The toaster launches it by turning it about x.
static func _bread(k: Kit, o: Dictionary) -> void:
	var baked := ShaderMaterial.new()
	baked.shader = preload("res://shaders/house/toast_crumb.gdshader")
	baked.set_shader_parameter(&"loose", true)
	baked.set_shader_parameter(&"burnt", o.get("burnt", false))
	baked.set_shader_parameter(&"buttered", o.get("buttered", false))
	var bitten: bool = o.get("bitten", false)
	var shift := k.shift
	k.shift = false
	# A pinched shoulder below the uneven crown. Start and end on the
	# right edge, where the breakfast slice has a bite through the crust.
	var edge := [Vector2(40.3, 6), Vector2(40.7, 10), Vector2(43.8, 13.8), Vector2(46, 20),
		Vector2(45.6, 26.2), Vector2(43, 31.4), Vector2(37.8, 35.1), Vector2(27.1, 39.4),
		Vector2(14, 41.8), Vector2(-2.6, 42.5), Vector2(-14, 41.3), Vector2(-22.8, 41.2),
		Vector2(-33.3, 37.5), Vector2(-41.2, 32.5), Vector2(-44.7, 27.5), Vector2(-46, 20.6),
		Vector2(-44.6, 15), Vector2(-40.4, 10), Vector2(-39.9, 5), Vector2(-41.6, -36.3),
		Vector2(-40.3, -40.6), Vector2(-38.5, -42.5), Vector2(37.7, -42.5),
		Vector2(40.7, -40), Vector2(41.6, -35), Vector2(41.2, -26)]
	var crumb := []
	for i in edge.size():
		var p: Vector2 = edge[i] * 0.001
		edge[i] = p
		crumb.append(p * Vector2(0.914, 0.882) + Vector2(0, 0.001))
	if bitten:
		for q: Vector2 in [Vector2(34, -21.4), Vector2(30.8, -18.4), Vector2(30.4, -15.1),
				Vector2(31.7, -13.6), Vector2(28.5, -12.6), Vector2(26.4, -9.3), Vector2(26.9, -5.6),
				Vector2(29.5, -3.4), Vector2(28.9, -1.7), Vector2(30.2, 2.4), Vector2(33.7, 5.6)]:
			crumb.append(q * 0.001)
	k.tint = Color(0.78, 0.53, 0.26)
	k.extrude(crumb, 0.014, Kit.put(0, 0.007, 0) * P.FLAT, baked, 0.00027)
	k.tint = Color(0.36, 0.168, 0.057)
	_crust(k, baked, edge, crumb, bitten)
	k.shift = shift


## Wrap just the browned edge. The two faces and any exposed tooth marks
## belong to the same solid crumb, with no second crust inside the notch.
static func _crust(k: Kit, baked: Material, edge: Array, crumb: Array, bitten: bool) -> void:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var t := PackedVector4Array()
	var uv := PackedVector2Array()
	var tri := PackedVector3Array()
	var run := 0.0
	var count := edge.size()
	var steps := count - 1 if bitten else count
	for i in steps + 1:
		var j := i % count
		var p: Vector2 = edge[j]
		if i > 0: run += p.distance_to(edge[j - 1])
		var d := p.direction_to(edge[(j + 1) % count]) if i != steps or not bitten else Vector2.ZERO
		if i > 0 or not bitten: d += (edge[j - 1] as Vector2).direction_to(p)
		d = d.normalized()
		var outward := Vector3(d.y, 0, d.x)
		for h in 6:
			var q := p.lerp(crumb[j], [1.12, 0.33, 0, 0, 0.33, 1.12][h])
			v.append(Vector3(q.x, [0.00036, 0.00036, 0.0018, 0.0122, 0.01364, 0.01364][h], -q.y))
			n.append(Vector3.DOWN if h < 2 else (Vector3.UP if h > 3 else outward))
			t.append(Vector4(d.x, 0, -d.y, 1))
			uv.append(Vector2(run, -[0.0, 0.0029, 0.0048, 0.0152, 0.0171, 0.020][h]))
			if h == 5 or i == steps: continue
			var a := i * 6 + h
			tri.append(Vector3(a, a + 1, a + 6))
			tri.append(Vector3(a + 1, a + 7, a + 6))
	if bitten:
		var end := steps * 6
		for i in range(1, 5):
			tri.append(Vector3(0, i + 1, i))
			tri.append(Vector3(end, end + i, end + i + 1))
	k.raw(baked, k.frame, v, n, t, uv, tri)


## Two lines of slip fired into a straight part of the wall. Splitting the
## original profile on the line keeps the handle, rim, foot and shard profiles.
static func _banded(k: Kit, profile: Array, start: int, lines: Array, glaze: Color,
		skin: StringName, sides: int, rounding: float) -> void:
	var a: Array = profile[start]
	var b: Array = profile[start + 1]
	var pale := glaze.v > 0.84
	var slip := Color(0.24, 0.42, 0.42) if pale else Color(0.94, 0.87, 0.70)
	var honey := Color(0.77, 0.52, 0.28) if pale else Color(0.92, 0.69, 0.42)
	var piece := profile.slice(0, start + 1)
	for i in lines.size():
		var q := [lerpf(a[0], b[0], lines[i]), lerpf(a[1], b[1], lines[i])]
		piece.append(q)
		k.lathe(piece, Kit.HERE, P.m(k, skin, [glaze, slip, glaze, honey][i]), rounding, sides)
		piece = [q]
	piece.append_array(profile.slice(start + 1))
	k.lathe(piece, Kit.HERE, P.m(k, skin, glaze), rounding, sides)


## Little honey crescents like the ones on the Moon Crunch box. Both ends
## dip under the milk. They share its surface and disappear with the spill.
static func _cereal(fill: Kit, r: float) -> void:
	var milk := P.m(fill, &"gloss", Color(0.95, 0.94, 0.90))
	var level := r * 0.43
	fill.lathe([[r * 0.897, r * 0.443], [r * 0.874, level], [0, level]], Kit.HERE, milk, 0.0, 40)
	var rng := RandomNumberGenerator.new()
	rng.seed = 313
	for i in 26:
		var phi := i * 2.39996 + rng.randf_range(-0.034, 0.034)
		var d := sqrt((i + 0.33) / 26.0) * r * 0.755
		var at := Kit.put(d * cos(phi), level, d * sin(phi), rng.randf() * 360.0)
		var size := r * rng.randf_range(0.85, 1.07)
		var dip := 0.009 * (1.0 - cos(i * 2.14))
		var tilt := 0.009 * sin(i * 1.18)
		fill.tint = Color(0.81, 0.47, 0.17).lerp(Color(1.0, 0.77, 0.36), rng.randf())
		fill.sheet(9, 3, func(u: float, v: float) -> Vector3:
			var turn := lerpf(0.64, TAU - 0.64, u)
			var roll := PI * (v * 1.20 - 0.10)
			var arc := 0.076 + 0.038 * cos(roll)
			var h := 0.039 * sin(roll) - 0.043 * pow(2.0 * u - 1.0, 8.0) - dip + tilt * sin(turn)
			return Vector3(arc * cos(turn), h, arc * sin(turn)) * size,
			at, milk, Vector2(0.38, 0.14) * size)
	fill.tint = Color.WHITE


const FILLS := {"flour": Color(0.95, 0.93, 0.88), "sugar": Color(0.97, 0.97, 0.95), "rice": Color(0.93, 0.90, 0.80), "oats": Color(0.80, 0.68, 0.48), "pasta": Color(0.90, 0.72, 0.36), "coffee": Color(0.20, 0.11, 0.06), "tea": Color(0.24, 0.17, 0.09),
	"honey": Color(0.75, 0.42, 0.06), "beans": Color(0.42, 0.13, 0.10), "lentils": Color(0.75, 0.38, 0.16), "nuts": Color(0.60, 0.40, 0.24), "corn": Color(0.93, 0.70, 0.18), "buttons": Color(0.55, 0.45, 0.50), "shells": Color(0.92, 0.84, 0.74)}
const COARSE := ["oats", "pasta", "nuts", "beans", "lentils", "corn", "coffee", "tea", "buttons", "shells"]


static func _liquid(what: String) -> Material:
	match what:
		"water", "glitter": return Mats.of("glass")
		"milk": return Mats.of("gloss", Color(0.95, 0.94, 0.90))
		"wine": return Mats.of("gloss", Color(0.20, 0.012, 0.03))
		"tea": return Mats.of("gloss", Color(0.24, 0.10, 0.03))
	return Mats.of("gloss", Color(0.09, 0.045, 0.022))


## Twigs with red berries, fir twigs or dry flowers for a vase of the size s. They also lie on the floor when the vase is gone.
## One of the twigs, lying: the thick end at +z, the tip at -z, bent to the side.
static func twig(k: Kit, i: int, what: String) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 31 + i * 7
	var bark := P.m(k, &"bark", Color(1.5, 1.2, 1.0))
	var side := 1.0 if i % 2 == 0 else -1.0
	var pts := [Vector3(0, 0.004, 0.21), Vector3(side * 0.012, 0.004, 0.06), Vector3(side * r.randf_range(0.03, 0.05), 0.005, -0.06), Vector3(side * r.randf_range(0.07, 0.12), 0.006, -r.randf_range(0.15, 0.24))]
	k.tube(pts, [0.0026, 0.0024, 0.0018, 0.0010], Kit.HERE, bark, true, 0, 5)
	for j in (18 if what.contains("fir") else 6):
		var q: Vector3 = (pts[2] as Vector3).lerp(pts[3], j / (17.0 if what.contains("fir") else 5.0))
		if what.contains("fir"):
			for turn: float in [-1.0, 1.0]: k.rod(q, q + Vector3(turn * 0.013, 0.002, -0.011), [0.0010, 0.0004], P.m(k, &"leaf", Color(0.35, 0.55, 0.38)), 0)
		else: k.sphere(0.0062 if not what.contains("dry") else 0.0085, q + Vector3(r.randf_range(-0.008, 0.008), 0.003, r.randf_range(-0.008, 0.008)), P.m(k, &"gloss" if not what.contains("dry") else &"cork", Color(0.72, 0.08, 0.05) if not what.contains("dry") else Color(0.95, 0.80, 0.62)), 8)


static func twigs(k: Kit, s: float, what: String) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 9
	var bark := P.m(k, &"bark", Color(1.5, 1.2, 1.0))
	for i in 7:
		var a := i * 2.4
		var d := Vector3(cos(a), 0, sin(a))
		var pts := [Vector3(0, 0.02, 0) - d * 0.012, d * 0.012 + Vector3(0, 0.165, 0), d * r.randf_range(0.04, 0.08) + Vector3(0, r.randf_range(0.26, 0.32), 0), d * r.randf_range(0.09, 0.15) + Vector3(0, r.randf_range(0.36, 0.50), 0)]
		for j in 4: pts[j] = (pts[j] as Vector3) * s
		k.tube(pts, [0.0026, 0.0024, 0.0018, 0.0010], Kit.HERE, bark, true, 0, 5)
		for j in (18 if what.contains("fir") else 6):
			var q: Vector3 = (pts[2] as Vector3).lerp(pts[3], j / (17.0 if what.contains("fir") else 5.0))
			if what.contains("fir"):
				for side: float in [-1.0, 1.0]: k.rod(q, q + (d.rotated(Vector3.UP, side * 1.3) * 0.016 + Vector3(0, 0.010, 0)) * s, [0.0010, 0.0004], P.m(k, &"leaf", Color(0.35, 0.55, 0.38)), 0)
			else: k.sphere(0.0062 if not what.contains("dry") else 0.0085, q + Vector3(r.randf_range(-0.008, 0.008), 0, r.randf_range(-0.008, 0.008)), P.m(k, &"gloss" if not what.contains("dry") else &"cork", Color(0.72, 0.08, 0.05) if not what.contains("dry") else Color(0.95, 0.80, 0.62)), 8)
