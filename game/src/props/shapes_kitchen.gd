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
			if inside == "honey":
				_honey(k, fill, s, not o.has("label"))
			else:
				fill.lathe([[0.0, 0.0045 * s], [0.0440 * s, 0.0065 * s], [0.0445 * s, 0.088 * s], [0.0, 0.092 * s]], H, P.m(fill, &"cork" if inside in COARSE else &"plaster", color), 0.002, 28)
			k.lathe(PropWalls.profile(w), H, "glass", 0.0015, 32)
			k.lathe(w.keep, H, P.m(k, &"birch"), 0.002, 28)
			if o.has("label"): P.label(k, StringName("label_" + o.label), 0.0484 * s, 0.040, Vector3(0, 0.036, 0), 140, 220)
		&"bottle": _bottle(k, PropWalls.of(kind, o), c)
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
		&"apple": _apple(k)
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
		&"orange": _orange(k)
		&"spoon": _spoon(k)
		&"knife": _butter_knife(k)
		&"milk_carton": _milk_carton(k)
		&"cereal_box": _cereal_box(k)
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


## All supplementary print panels use the same upright 0..1 coordinates.
## A card faces local +z, including when it turns to the back of the box.
static func _packaging(k: Kit, panel: int) -> ShaderMaterial:
	var ink := ShaderMaterial.new()
	ink.shader = preload("res://shaders/house/packaging.gdshader")
	ink.set_shader_parameter(&"panel", panel)
	k.tint = Color.WHITE
	return ink


static func _panel(k: Kit, ink: Material, face: Transform3D, size: Vector2) -> void:
	var card := func(u: float, v: float) -> Vector3:
		return Vector3((u - 0.5) * size.x, (0.5 - v) * size.y, 0)
	k.tint = Color.WHITE
	k._grid(1, 1, card, k.frame * face, ink, Vector2.ZERO, Vector2.ONE, false)


## PropLooks shares meshes across titles. Use the actual green, amber, red
## and pale bath-oil glass colours to select the corresponding labels.
static func _bottle(k: Kit, w: Dictionary, c: Color) -> void:
	var panel := 2 if c.g > c.r else 3
	if c.g > 0.37: panel = 5
	elif c.g < 0.15: panel = 4
	# Rounded heel and a shallow punt, then the straight body, shoulder
	# and neck following the same profile as the breakable wall.
	var glass := P.m(k, &"gloss", c)
	k.lathe([[0, 0.005], [0.015, 0.0037], [0.029, 0.0006], [0.034, 0], [0.036, 0],
		[0.0377, 0.0024], [0.038, 0.004], [0.038, 0.009], [0.03765, 0.0103],
		[0.038, 0.0125], [0.038, 0.161], [0.0377, 0.1705], [0.0353, 0.184],
		[0.030, 0.205], [0.0172, 0.2315], [0.014, 0.240], [0.0136, 0.251],
		[0.013, 0.287]], Kit.HERE, glass, 0.0, 32)
	# The narrow bead is blown into the glass below the rolled lip.
	k.tint = c.lightened(0.075)
	k.lathe([[0.013, 0.270], [0.0146, 0.2714], [0.0134, 0.2742],
		[0.0134, 0.276], [0.016, 0.2786], [0.016, 0.284],
		[0.0151, 0.2857], [0.013, 0.2865]], Kit.HERE, glass, 0.0, 24)
	var stopper := P.m(k, &"cork", Color(0.94, 0.86, 0.74))
	var first := (k._bufs[stopper] as Kit.Buf).uv.size() if k._bufs.has(stopper) else 0
	k.lathe(w.keep, Kit.HERE, stopper, 0.002, 24)
	# Narrow compression lines on the plug. Keep its top and bottom
	# where the separate whole cork settles when the bottle breaks.
	k.tint = Color(0.57, 0.44, 0.31)
	for y: float in [0.2905, 0.2929]:
		k.lathe([[0.01611, y], [0.01611, y + 0.0011]], Kit.HERE, stopper, 0.0, 24)
	# The small stoppers need a finer grain than the kitchen cork board.
	var cork: Kit.Buf = k._bufs[stopper]
	for i in range(first, cork.uv.size()):
		cork.uv[i] = cork.uv[i] * 4.1 + Vector2(0.039, 0.072) * panel
	# The two prints follow the same facets as their paper sleeve. The
	# paper edges retain the 38.6 mm radius used by the round collider.
	var stock := Color(0.94, 0.91, 0.80) if panel != 5 else Color(0.90, 0.94, 0.89)
	k.lathe([[0.0379, 0.059], [0.0386, 0.0592], [0.03836, 0.060],
		[0.03836, 0.130], [0.0386, 0.1308], [0.0379, 0.131]],
		Kit.HERE, P.m(k, &"paper", stock), 0.0, 32)
	var ink := _packaging(k, panel)
	var label := func(u: float, v: float) -> Vector3:
		var a := (u - 0.5) * PI * 0.625
		return Vector3(0.0386 * sin(a), 0.130 - 0.070 * v, 0.0386 * cos(a))
	var start := -45.0 if panel == 4 else 0.0
	for yaw: float in [start, start + 180.0]:
		k._grid(10, 1, label, k.frame * Kit.put(0, 0, 0, yaw), ink, Vector2.ZERO, Vector2.ONE, false)


## A half-open gable. The two fused layers touch along the rear of the
## fin and curl apart towards the pour end (-z).
static func _pinch(z: float) -> float:
	return 0.00042 + 0.00768 * smoothstep(0.009, 0.0346, -z)


static func _gusset(k: Kit, a: Vector3, b: Vector3, c: Vector3, side: float, paper: Material) -> void:
	# Divide the long fold in two, with the printed side facing out.
	if (c - a).cross(b - a).z * side > 0:
		k.quad(a, b, (b + c) * 0.5, c, paper)
	else:
		k.quad(a, c, (c + b) * 0.5, b, paper)


static func _milk_carton(k: Kit) -> void:
	var white := Color(0.97, 0.975, 0.95)
	var paper := P.m(k, &"paper", white)
	k.box(Vector3(0.0694, 0.1891, 0.06916), Vector3(0, 0.09495, 0.00012), paper, 0.00046)
	k.box(Vector3(0.0694, 0.00046, 0.0693), Vector3(0, 0.18927, 0.00005), paper, 0.0)
	# Lapped ends tucked across the underside.
	for s: float in [-1, 1]:
		var tab := [Vector2(-0.034, 0), Vector2(0.034, 0), Vector2(0.019, 0.0344), Vector2(-0.019, 0.0344)]
		k.extrude(tab, 0.0005, Kit.put(0, 0.00025, 0.03452 * s, 90 * (1 - s)) * P.FLAT, paper, 0.00008)
	var side := _packaging(k, 0)
	for s: float in [-1, 1]:
		P.card(k, &"milk", Kit.put(0, 0.095, 0.03485 * s + 0.00015, 90 * (1 - s)), Vector2(0.067, 0.187))
		_panel(k, side, Kit.put(s * 0.035, 0.095, 0, 90 * s), Vector2(0.067, 0.187))
		# The sloped roof and heat-sealed fin meet on the same fold.
		k.tint = white
		var roof := func(u: float, v: float) -> Vector3:
			var z := s * clampf((0.5 - u) * 0.0756, -0.0346, 0.0346)
			return Vector3(s * lerpf(_pinch(z), 0.0347, v), lerpf(0.222, 0.1894, v), z)
		k.sheet(12, 1, roof, Kit.HERE, paper, Vector2(0.0692, 0.047), 0.00042)
		var fin := func(u: float, v: float) -> Vector3:
			var z := s * clampf((0.5 - u) * 0.0756, -0.0346, 0.0346)
			return Vector3(s * _pinch(z), 0.238 - 0.016 * v, z)
		k.sheet(12, 1, fin, Kit.HERE, paper, Vector2(0.0692, 0.016), 0.00042)
		# Inward folds below the pouring lips and at the sealed end.
		var z := 0.0346 * s
		var a := Vector3(-0.0347, 0.1894, z)
		var b := Vector3(0.0347, 0.1894, z)
		var pocket := Vector3(0, 0.219, -0.028) if s < 0 else Vector3(0, 0.2218, 0.012)
		_gusset(k, a, b, pocket, s, paper)
		k.tint = Color(0.83, 0.87, 0.82)
		_gusset(k, a, pocket, Vector3(-_pinch(z), 0.222, z), s, paper)
		_gusset(k, b, pocket, Vector3(_pinch(z), 0.222, z), s, paper)
		# Double green stripe running below the ridge on each slope.
		k.tint = Color("37735a")
		for v: float in [0.73, 0.83]:
			var w := 0.058 if v < 0.8 else 0.021
			var above := Vector3(0.00011 * s, 0.00011, 0)
			for j in range(1, 11):
				var u := j / 12.0
				var t := (j + 1) / 12.0
				# Follow the diagonal between each pair of folded triangles.
				# A straight stripe would cut through the flare of the spout.
				var crest: Vector3 = roof.call(t, 0.0)
				var base: Vector3 = roof.call(u, 1.0)
				var upper := crest.lerp(base, v) + above
				var lower := crest.lerp(base, v + w) + above
				k.quad(roof.call(u, v) + above, upper, lower, roof.call(u, v + w) + above, paper)
				k.quad(upper, roof.call(t, v) + above, roof.call(t, v + w) + above, lower, paper)
	var mark := func(u: float, v: float) -> Vector3:
		var z := (u - 0.5) * 0.063
		return Vector3(-_pinch(z) - 0.00013, 0.236 - 0.012 * v, z)
	k._grid(10, 1, mark, k.frame, _packaging(k, 6), Vector2.ZERO, Vector2.ONE, false)


## A glued box with a real opening between the two long flaps. The liner
## remains in the box after the contents spill.
static func _cereal_box(k: Kit) -> void:
	var blue := Color("233c71")
	var paper := P.m(k, &"paper", blue)
	var ink := _packaging(k, 1)
	k.tint = blue
	# The printed faces remain at the limits of the original fitted box.
	for s: float in [-1, 1]:
		k.tint = blue
		k.box(Vector3(0.1894, 0.274, 0.0007), Vector3(0, 0.1375, 0.026725 * s + 0.000125), paper, 0.0)
		k.box(Vector3(0.0007, 0.274, 0.05275), Vector3(s * 0.09435, 0.1375, 0.000125), paper, 0.0)
		P.card(k, &"cereal_side", Kit.put(s * 0.095, 0.1375, 0.000125, s * 90), Vector2(0.052, 0.271))
	P.card(k, &"cereal", Kit.put(0, 0.1375, 0.0275), Vector2(0.187, 0.271))
	_panel(k, ink, Kit.put(0, 0.1375, -0.0272, 180), Vector2(0.187, 0.271))
	# Glued bottom and folded seam in the back corner.
	k.tint = blue
	k.box(Vector3(0.1892, 0.0008, 0.054), Vector3(0, 0.0004, 0.000125), paper, 0.0)
	k.tint = Color("182b54")
	k.box(Vector3(0.00082, 0.273, 0.0003), Vector3(-0.09412, 0.1375, -0.02702), paper, 0.0)
	k.box(Vector3(0.1879, 0.001, 0.0526), Vector3(0, 0.244, 0.000125), paper, 0.0)
	for s: float in [-1, 1]:
		k.tint = Color("d1c09e")
		var gusset := [Vector2(-0.0256, 0), Vector2(0.0256, 0), Vector2(0.021, 0.023),
			Vector2(0.016, 0.027), Vector2(-0.018, 0.027), Vector2(-0.023, 0.021)]
		k.extrude(gusset, 0.00058, Kit.put(s * 0.0942, 0.2734, 0, s * 90, -3) * P.FLAT, paper, 0.0001)
		# Two uneven lips of folded wax paper under the visible slit.
		k.tint = Color("efe7cf")
		k.sheet(18, 3, func(u: float, v: float) -> Vector3:
			var crimp := 0.00072 * cos(18 * PI * u)
			var rise := 0.0018 * sin(17 * u + s) + 0.0012 * cos(8 * u)
			var h := lerpf(0.244, 0.2685 + rise, sqrt(v)) + crimp
			var z := lerpf(0.022, 0.0017 + crimp, v) + 0.0007 * sin(21 * u)
			return Vector3(s * (0.5 - u) * 0.143, h, s * z),
			Kit.HERE, paper, Vector2(0.143, 0.032))
	# The tab has sprung free of the cutout. Its upper face reaches 280 mm.
	var tab := [Vector2(-0.0936, 0), Vector2(0.0936, 0), Vector2(0.092, 0.018),
		Vector2(0.088, 0.022), Vector2(0.022, 0.022), Vector2(0.022, 0.027), Vector2(0.024, 0.030),
		Vector2(0.020, 0.035), Vector2(-0.020, 0.035), Vector2(-0.024, 0.030),
		Vector2(-0.022, 0.027), Vector2(-0.022, 0.022), Vector2(-0.088, 0.022), Vector2(-0.092, 0.018)]
	var lip := [Vector2(-0.0935, 0), Vector2(0.0935, 0), Vector2(0.091, 0.023),
		Vector2(0.027, 0.023), Vector2(0.023, 0.019), Vector2(-0.023, 0.019),
		Vector2(-0.027, 0.023), Vector2(-0.091, 0.023)]
	var height := 0.280 - (0.035 - 0.00011) * sin(deg_to_rad(9)) - 0.00031 * cos(deg_to_rad(9))
	var hinge := Kit.put(0, height, -0.02655, 180, 9) * P.FLAT
	k.tint = blue
	k.extrude(tab, 0.00062, hinge, paper, 0.00011)
	k.extrude(lip, 0.00062, Kit.put(0, 0.2741, 0.02685, 0, 4) * P.FLAT, paper, 0.00011)
	k.tint = Color("15284c")
	k.box(Vector3(0.041, 0.0013, 0.00012), Kit.put(0, 0.2741, 0.02685, 0, 4) * P.FLAT * Kit.put(0, 0.012, 0.00036), paper, 0.0)
	k.tint = Color("ebbb60")
	for s: float in [-1, 1]:
		k.box(Vector3(0.012, 0.00145, 0.00012), hinge * Kit.put(0.0048 * s, 0.027, 0.00036, 0, 0, -29 * s), paper, 0.0)


## The old six-sided handles were 7.79416 mm high, centred 4 mm off the
## table. Keep the same underside, top, tip and heel for the prop hulls.
const REST := 0.00010292
const HEEL := 0.09449996


static func _spoon(k: Kit) -> void:
	# A deep, pressed oval with a bright rolled edge and a continuous
	# concave well. The narrow neck meets the underside of that edge.
	var metal := P.m(k, &"brushed_metal", Color(0.99, 0.98, 0.97))
	var start := (k._bufs[metal] as Kit.Buf).v.size() if k._bufs.has(metal) else 0
	var bowl := Transform3D(Basis.from_scale(Vector3(1, 1, 26.0 / 15.0)), Vector3(0, 0, -0.055))
	k.lathe([[0, REST], [0.003, REST], [0.007, 0.00112], [0.0115, 0.0037], [0.01465, 0.00665],
		[0.015, 0.00722], [0.01475, 0.0076], [0.01426, 0.00749], [0.011, 0.00465],
		[0.007, 0.00232], [0.003, 0.00128], [0, 0.00118]], bowl, metal, 0.0, 32)
	# The grain of the pressed steel follows the length of the spoon.
	# Polar lathe coordinates would pinch it into rings in the well.
	var steel: Kit.Buf = k._bufs[metal]
	var local := k.frame.affine_inverse()
	for i in range(start, steel.v.size()):
		var p := local * steel.v[i]
		steel.uv[i] = Vector2(p.z, -p.x)
		var along := k.frame.basis.z.slide(steel.n[i]).normalized()
		if not along.is_zero_approx(): steel.t[i] = Vector4(along.x, along.y, along.z, 1)
	# Flatten an arched blank. Let the heel and the bowl carry its weight.
	var blank := Transform3D(Basis.from_scale(Vector3(1, 0.4, 1)), Vector3.ZERO)
	var path := [Vector3(0, 0.00602, -0.0296), Vector3(0, 0.00656, -0.0277), Vector3(0, 0.00677708, -0.024),
		Vector3(0, 0.00677708, -0.020), Vector3(0, 0.0060, 0.006), Vector3(0, 0.0031, 0.046),
		Vector3(0, 0.0021, 0.066), Vector3(0, 0.00190292, 0.076), Vector3(0, 0.00190292, 0.084),
		Vector3(0, 0.00190292, HEEL - 0.0045)]
	for i in path.size(): path[i].y /= 0.4
	k.tube(path, [0.0022, 0.00255, 0.0028, 0.0026, 0.0025, 0.00335, 0.0041, 0.00445, 0.0045, 0.0045],
		blank, metal, false, 2, 12)
	# A stamped barley ear in the broad thumb rest.
	var dark := P.m(k, &"brushed_metal", Color(0.43, 0.40, 0.36))
	for i in 3:
		var z := 0.081 + 0.0026 * i
		for sign_x: float in [-1, 1]:
			var x := 0.00175 * sign_x
			var a := Vector3(0, 0.003735, z)
			var b := Vector3(x, 0.00359, z + 0.0017)
			var step := Vector3(0, 0, 0.00057)
			if sign_x > 0: k.quad(a, b, b + step, a + step, dark)
			else: k.quad(b, a, a + step, b + step, dark)


static func _butter_knife(k: Kit) -> void:
	# A blunt, off-centre tip and a long, curved spreading edge. The flat
	# of the blade and full part of the handle bridge the breakfast rim.
	var metal := P.m(k, &"brushed_metal")
	var blade := [Vector2(-0.0034, 0.011), Vector2(0.0032, 0.011), Vector2(0.0037, 0.019),
		Vector2(0.005, 0.023), Vector2(0.0074, 0.0255), Vector2(0.008, 0.030),
		Vector2(0.008, 0.058), Vector2(0.0076, 0.080), Vector2(0.0066, 0.090),
		Vector2(0.0051, 0.0953), Vector2(0.003, 0.0984), Vector2(0, 0.100),
		Vector2(-0.0033, 0.0997), Vector2(-0.006, 0.0978), Vector2(-0.0073, 0.094),
		Vector2(-0.008, 0.060), Vector2(-0.0077, 0.029), Vector2(-0.0068, 0.025),
		Vector2(-0.0043, 0.021), Vector2(-0.0035, 0.017)]
	k.extrude(blade, 0.00215, Kit.put(0, REST + 0.001075, 0) * P.FLAT, metal, 0.00074)
	var grip := Kit.put(0, 0.004, 0) * P.OUT * Transform3D(Basis.from_scale(Vector3(1, 1, 0.866018)), Vector3.ZERO)
	k.lathe([[0, -0.018], [0.0034, -0.018], [0.004, -0.016], [0.00425, -0.008],
		[0.0045, -0.0075], [0.0045, -0.005], [0.0042, -0.0047], [0, -0.0047]], grip, metal, 0.0, 12)
	k.lathe([[0.0041, -0.0051], [0.00435, -0.003], [0.00428, 0.008], [0.0045, 0.038],
		[0.0045, 0.049], [0.00408, 0.071], [0.00415, 0.086], [0.00432, 0.091],
		[0.0041, 0.093], [0.00335, HEEL], [0, HEEL]], grip, P.m(k, &"walnut", Color(1.05, 0.90, 0.78)), 0.0, 12)
	for z: float in [0.009, 0.074]:
		var height := 0.003827 if z < 0.04 else 0.00368
		var pin := P.m(k, &"brushed_metal", Color(1.0, 0.86, 0.62))
		k.lathe([[0, -height], [0.00091, -height], [0.00107, -height + 0.00014],
			[0.00107, height - 0.00014], [0.00091, height], [0, height]], Vector3(0, 0.004, z), pin, 0.0, 8)


static func _skin(k: Kit, citrus: bool) -> Material:
	var skin := ShaderMaterial.new()
	skin.shader = preload("res://shaders/house/fruit_skin.gdshader")
	skin.set_shader_parameter(&"citrus", citrus)
	k.tint = Color(1.0, 0.56, 0.08) if citrus else Color(0.66, 0.12, 0.07)
	return skin


## Five shallow lobes gather into the flower scar and the stalk recess.
## Keep the equator and the support ring of the softened apple profile.
static func _apple(k: Kit) -> void:
	var rings := [Vector2(0.0011, 0.0052), Vector2(0.0058, 0.0027), Vector2(0.0118, 0.00084161),
		Vector2(0.0178, 0.0022), Vector2(0.0248, 0.0066), Vector2(0.0304, 0.0136),
		Vector2(0.0343, 0.0235), Vector2(0.03603, 0.0358), Vector2(0.0354, 0.046),
		Vector2(0.0330, 0.055), Vector2(0.0288, 0.0617), Vector2(0.0225, 0.0658),
		Vector2(0.0159, 0.0674), Vector2(0.0107, 0.0664), Vector2(0.0057, 0.0636),
		Vector2(0.0021, 0.0596), Vector2(0.00085, 0.0586)]
	var steps := rings.size() - 1
	k.sheet(28, steps, func(u: float, v: float) -> Vector3:
		var ring: Vector2 = rings[roundi(v * steps)]
		var a := TAU * u
		var lobe := cos(a * 5.0 + 0.23) + 0.22 * cos(a * 3.0)
		var crown := smoothstep(0.049, 0.067, ring.y)
		var r := ring.x * (1.0 + 0.026 * lobe * (crown + 0.75 * (1.0 - smoothstep(0.005, 0.023, ring.y))))
		return Vector3(cos(a) * r, ring.y + 0.00145 * crown * lobe, sin(a) * r),
		Kit.HERE, _skin(k, false), Vector2(0.226, 0.118))
	var wood := P.m(k, &"walnut", Color(0.76, 0.62, 0.44))
	k.lathe([[0, 0.003], [0.00145, 0.004], [0.00165, 0.0055]], Kit.HERE, wood, 0.0, 8)
	k.tube([Vector3(0, 0.057, 0), Vector3(0, 0.0605, 0), Vector3(0.001, 0.065, 0),
		Vector3(0.0032, 0.074, 0), Vector3(0.004, 0.078, 0)],
		[0.0021, 0.00185, 0.00125, 0.00116, 0.0013], Kit.HERE, wood, false, 1, 5)


## The old 22-sided ellipsoid had slightly different x and z spans.
## Retain those widths, with a small navel below and a sunken green button.
static func _orange(k: Kit) -> void:
	var pose := Transform3D(Basis.from_scale(Vector3(1, 1, 0.98982144)), Vector3.ZERO)
	k.lathe([[0, 0.00155], [0.0018, 0.0005], [0.0045, 0], [0.0094, 0.00085],
		[0.0168, 0.0036], [0.0242, 0.0088], [0.0308, 0.0159], [0.0353, 0.0251],
		[0.0366234, 0.035], [0.0356, 0.044], [0.0326, 0.0527], [0.0269, 0.0602],
		[0.0204, 0.0651], [0.0133, 0.0684], [0.0088, 0.0691], [0.0052, 0.0684],
		[0.0026, 0.0668], [0, 0.0660]], pose, _skin(k, true), 0.0, 28)
	var olive := P.m(k, &"walnut", Color(0.79, 0.94, 0.33))
	k.lathe([[0.0029, 0.0663], [0.0032, 0.0674], [0.0016, 0.0687], [0.00145, 0.0697], [0, 0.070]],
		Kit.HERE, olive, 0.0, 9)
	for i in 5:
		var at := Kit.put(0, 0, 0, 72 * i + 6)
		var length := 0.0059 + sin(i * 2.31) * 0.0008
		var tip := 0.06847 + 0.16 * (length - 0.0052)
		k.quad(at * Vector3(-0.00034, tip, -length), at * Vector3(0.00034, tip, -length),
			at * Vector3(0.0018, 0.0678, -0.0017), at * Vector3(-0.0018, 0.0678, -0.0017), olive)


## The loose jar keeps its glass shell and removable birch lid. The
## meniscus and the air caught against the glass leave with its contents.
static func _honey(k: Kit, fill: Kit, scale: float, label: bool) -> void:
	var at := Transform3D(Basis.from_scale(Vector3.ONE * scale), Vector3.ZERO)
	var amber := P.m(fill, &"gloss", Color(0.83, 0.415, 0.055))
	fill.lathe([[0, 0.0045], [0.0435, 0.0065], [0.0444, 0.008], [0.04445, 0.088],
		[0.0444, 0.092], [0.0439, 0.0913], [0.0426, 0.0906], [0, 0.09045]], at, amber, 0.0, 32)
	fill.tint = Color(0.97, 0.63, 0.16)
	for i in 12:
		var turn := i * 147.3
		var y := 0.081 + 0.0056 * sin(i * 1.41) if i % 3 else 0.019 + 0.009 * cos(i * 1.61)
		var r := 0.00065 + 0.00037 * cos(i * 2.2)
		var pos := at * Kit.put(0, 0, 0, turn) * Kit.put(0, y, 0.04429)
		fill.sphere(Vector3(r, r * 1.12, r * 0.62), pos, amber, 6)
	fill.tint = Color.WHITE
	# Rolled mouth and two turned lines around the wooden cap.
	k.lathe([[0.0399, 0.126], [0.0412, 0.1267], [0.0414, 0.1286], [0.0399, 0.1294]],
		at, "glass", 0.0, 32)
	for y: float in [0.1367, 0.1455]:
		k.lathe([[0.04485, y], [0.04517, y + 0.0004], [0.04517, y + 0.0012], [0.04485, y + 0.0016]],
			at, P.m(k, &"birch", Color(0.57, 0.41, 0.25)), 0.0, 28)
	k.tint = Color.WHITE
	if not label: return
	var paper := ShaderMaterial.new()
	paper.shader = preload("res://shaders/house/honey_label.gdshader")
	var wrap := func(u: float, v: float) -> Vector3:
		var a := (u - 0.5) * PI * 0.5
		return Vector3(0.04816 * sin(a), 0.077 - 0.042 * v, minf(0.048, 0.04816 * cos(a)))
	k._grid(16, 1, wrap, k.frame * at, paper, Vector2.ZERO, Vector2.ONE, false)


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
