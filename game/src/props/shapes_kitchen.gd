class_name PropShapesKitchen
extends RefCounted
## Looks of the loose things in the kitchen and of everything that breaks. Origin: middle of the underside, front to -z.
## k gets the thing itself, fill gets what is inside (it disappears when it is spilled).

const P := preload("res://src/house/furniture/kitchen_parts.gd")


static func build(k: Kit, kind: StringName, o: Dictionary, fill: Kit) -> bool:
	var c: Color = o.get("color", Color(0.9, 0.88, 0.82))
	var H := Kit.HERE
	match kind:
		&"glass", &"wine_glass": _drink(k, fill, kind, o)
		&"cup":
			var w := PropWalls.of(kind, o)
			k.lathe(PropWalls.profile(w), H, "glass", 0.0008, 40)
			if w.has("keep"): k.lathe(w.keep, H, "glass", 0.0008, 32)
			if o.has("holds"): fill.lathe([[0.0, 0.094], [0.034, 0.120], [0.0385, 0.148], [0.0, 0.148]], H, _liquid(o.holds), 0.0004, 40)
		&"mug":
			var w := PropWalls.of(kind, o)
			_banded(k, PropWalls.profile(w), 2, [0.765, 0.793, 0.825, 0.836], c, &"glazed_ceramic", 32, 0.0015)
			k.tube(w.handle, 0.0052, H, P.m(k, &"glazed_ceramic", c), true, 0)
			if o.has("holds"):
				fill.lathe([[0.03585, 0.0667], [0.03495, 0.066], [0, 0.066]], H, _liquid(o.holds), 0.0, 32)
		&"bowl": _bowls(k, fill, o, c)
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
			var id := JAR_CONTENTS.find(inside)
			if id >= 0:
				_preserve(k, fill, w, s, id)
			else:
				if inside == "honey":
					_honey(k, fill, s, not o.has("label"))
				else:
					fill.lathe([[0.0, 0.0045 * s], [0.0440 * s, 0.0065 * s], [0.0445 * s, 0.088 * s], [0.0, 0.092 * s]], H, P.m(fill, &"plaster", Color(0.90, 0.88, 0.82)), 0.002, 28)
				k.lathe(PropWalls.profile(w), H, "glass", 0.0015, 32)
				k.lathe(w.keep, H, P.m(k, &"birch"), 0.002, 28)
				if o.has("label"): P.label(k, StringName("label_" + o.label), 0.0484 * s, 0.040, Vector3(0, 0.036, 0), 140, 220)
		&"bottle": _bottle(k, PropWalls.of(kind, o), c)
		&"vase":
			var w := PropWalls.of(kind, o)
			var s: float = w.out[-1][1] / 0.168
			_vase(k, w, c, o.get("motif", 0))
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
			_snow_globe(k, fill, PropWalls.of(kind, o), o.get("scene_id", 0))
		&"egg":
			var shell := ShaderMaterial.new()
			shell.shader = preload("res://shaders/house/egg_shell.gdshader")
			k.tint = Color(0.88, 0.70, 0.55)
			k.lathe(PropWalls.of(kind, o).out, Kit.put(0, 0.0205, -0.028, 0, 90), shell, 0.0, 36)
		&"picture_frame": _keepsake(k, fill, o)
		&"magazine": _periodical(k, o)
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
		&"candle": _candle(k, c)
		&"glasses": preload("res://src/props/frames.gd").glasses(k, o)
		&"keys": preload("res://src/props/frames.gd").keys(k, o)
		&"letter": preload("res://src/props/correspondence.gd").letter(k, o)
		&"pen": preload("res://src/props/correspondence.gd").pen(k, o)
		&"phone": preload("res://src/props/correspondence.gd").phone(k, o)
		&"toy_mouse":
			_toy_mouse(k, o.get("coat", o.get("color", Color(0.45, 0.45, 0.47))))
			_toy_fit(k, Vector3(-0.02056, 0, -0.034), Vector3(0.041119, 0.039, 0.145308))
		&"ball":
			_bell_ball(k, o.get("color", Color(0.86, 0.32, 0.16)))
		&"hair_tie":
			_hair_tie(k, o.get("braid", o.get("color", Color(0.25, 0.20, 0.42))))
			_toy_fit(k, Vector3(-0.0226, 0.000748, -0.0206), Vector3(0.045173, 0.004503, 0.0412))
		&"spring":
			_toy_spring(k, o.get("color", Color(0.25, 0.20, 0.42)))
			_toy_fit(k, Vector3(-0.022555, 0.000824, -0.020497), Vector3(0.045127, 0.034672, 0.040912))
		_: return false
	k.tint = Color.WHITE
	return true


## One shell, with the original contact ring, usable well and shard profile.
## Colour and slip are fired into the same surface.
static func _bowls(k: Kit, fill: Kit, o: Dictionary, c: Color) -> void:
	var w := PropWalls.of(&"bowl", o)
	var r: float = w.out[-1][0]
	var holds: String = o.get("holds", "")
	var motif := 5
	if holds == "cereal": motif = 0
	elif is_equal_approx(r, 0.13): motif = 1
	elif holds == "nuts": motif = 2
	elif holds == "rings and earrings": motif = 3
	elif o.has("flat_well"): motif = 4
	var clay := ShaderMaterial.new()
	clay.shader = preload("res://shaders/house/dishware.gdshader")
	clay.resource_name = "glazed_ceramic"
	clay.set_shader_parameter(&"motif", motif)
	clay.set_shader_parameter(&"radius", r)
	var skin := TexBaker.get_set(&"glazed_ceramic")
	if not skin.is_empty():
		clay.set_shader_parameter(&"tex_col", skin.albedo)
		clay.set_shader_parameter(&"tex_relief", skin.relief)
	var shift := k.shift
	k.shift = false
	k.tint = c
	k.lathe(PropWalls.profile(w), Kit.HERE, clay, 0.0015, 40)
	k.shift = shift
	k.tint = Color.WHITE
	var shell: Kit.Buf = k._bufs[clay]
	clay.set_shader_parameter(&"circumference", shell.uv[40].x)
	if holds == "cereal":
		_cereal(fill, r)
	elif holds in ["nuts", "rings and earrings"]:
		var well := Kit._soften(Kit._points2(w["in"]), 0.0015, false)
		var saved := fill.frame
		fill.frame = saved * Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3.ZERO)
		if holds == "nuts": _bowl_nuts(fill, well, r)
		else: _bowl_jewellery(fill, well)
		fill.frame = saved
		fill.tint = Color.WHITE


## Place each piece against the turned facets. A ring or earring often
## spans more than one sector, so use the actual lowest point over the dish.
static func _bowl_seat(fill: Kit, first: Dictionary, well: Array[Vector2]) -> void:
	var rise := -INF
	for m: Material in fill._bufs:
		var b: Kit.Buf = fill._bufs[m]
		for i in range(first.get(m, 0), b.v.size()):
			var p := Vector2(b.v[i].x, b.v[i].z)
			rise = maxf(rise, _bowl_height(p, well) - b.v[i].y)
	for m: Material in fill._bufs:
		var b: Kit.Buf = fill._bufs[m]
		for i in range(first.get(m, 0), b.v.size()): b.v[i].y += rise
		first[m] = b.v.size()


static func _bowl_height(p: Vector2, well: Array[Vector2]) -> float:
	var a := fposmod(p.angle(), TAU / 40.0) - PI / 40.0
	var d := p.length() * cos(a) / cos(PI / 40.0)
	for j in range(1, well.size()):
		if d > well[j].x: continue
		var u := inverse_lerp(well[j - 1].x, well[j].x, d)
		return lerpf(well[j - 1].y, well[j].y, u)
	return well[-1].y


## The light lost between a small object and the glazed clay falls
## inside a shadow texel. Keep the contact with the detachable contents
## so it leaves with them, including when the dish is broken.
static func _bowl_contact() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.resource_name = "dish_contact"
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	# Only attenuate light. Even a dark tint gives the rings a halo at night.
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.disable_fog = true
	mat.vertex_color_use_as_albedo = true
	return mat


static func _bowl_contact_patch(fill: Kit, first: Dictionary, well: Array[Vector2], mat: Material,
		at: Transform3D, radii: Vector2, hollow := false) -> void:
	var n := 22 if hollow else 12
	fill.sheet(n, 3, func(u: float, v: float) -> Vector3:
		var t := lerpf(0.42 if hollow else 0.005, 1.0, v)
		var pt := at * Vector3(cos(TAU * u) * t * radii.x, 0, -sin(TAU * u) * t * radii.y)
		pt.y = _bowl_height(Vector2(pt.x, pt.z) * 0.001, well) * 1000.0 + 0.12
		return pt, Kit.HERE, mat)
	var b: Kit.Buf = fill._bufs[mat]
	var start: int = first.get(mat, 0)
	var opacity := [0.0, 0.27, 0.31, 0.0] if hollow else [0.80, 0.65, 0.37, 0.0]
	for row in 4:
		for col in n + 1:
			b.c[start + row * (n + 1) + col] = Color(0, 0, 0, opacity[row])
	first[mat] = b.v.size()


static func _bowl_rest(x: float, z: float, degrees: float, grade: float) -> Transform3D:
	var up := (Vector3.UP + Vector3(-x, 0, -z).normalized() * grade).normalized()
	return Transform3D(Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, deg_to_rad(degrees)), Vector3(x, 0, z))


## Kind, centre in the well in mm, rotation and size. Leave little gaps
## between the kernels and let the outer ones tip up the side of the dish.
const BOWL_MIX := [
	[0, 0, 0.1, 81, 0.95], [1, -18.1, -7.2, 11, 0.98], [1, -0.7, -19.7, 5, 1.02],
	[2, -12.1, 16.9, 123, 0.94], [0, 17, -11.7, 35, 0.9], [1, 7.3, 18.5, 57, 1.02],
	[0, -33, 6.1, 110, 0.95], [2, -18.4, -28, 53, 1.0], [1, 21.2, 6.7, 297, 0.97],
	[2, -34.6, -13.8, 150, 0.87], [0, 3.2, -40.4, 133, 0.99], [1, -2.1, 34.7, 112, 0.98],
	[0, -37.6, -35.1, 201, 0.91], [2, -30.1, 26.5, 168, 0.89], [1, 22.8, -30.4, 31, 1.01],
	[1, -52.6, -0.3, 160, 0.99], [2, 24.7, 25.9, 214, 0.88], [1, -19, -47.8, 218, 0.93],
	[0, -53.7, -22.3, 101, 0.93], [1, 38.1, -9.6, 239, 1.05], [2, -50.6, 20.5, 7, 0.95],
	[1, -17.2, 44.2, 83, 0.98], [0, 15.3, 45.6, 29, 0.99], [1, 39.3, 10.1, 344, 1.03],
	[2, -5.7, -59.2, 231, 0.89], [0, 20.3, -55.2, 157, 0.97]]


static func _bowl_nuts(fill: Kit, well: Array[Vector2], radius: float) -> void:
	var shell := ShaderMaterial.new()
	shell.shader = preload("res://shaders/house/dishware.gdshader")
	shell.set_shader_parameter(&"motif", 6)
	shell.set_shader_parameter(&"radius", radius)
	var first := {}
	var contact := _bowl_contact()
	var scale := radius / 0.085
	for i in BOWL_MIX.size():
		var q: Array = BOWL_MIX[i]
		var which: int = q[0]
		var grade := lerpf(0.056, 0.65, smoothstep(31, 45, Vector2(q[1], q[2]).length()))
		var at := _bowl_rest(q[1] * scale, q[2] * scale, q[3], grade)
		at.basis = at.basis.scaled(Vector3.ONE * float(q[4]) * scale)
		var dark := Color(["995025", "80391a", "d69950"][which])
		var pale := Color(["c97f3e", "ad5826", "f8d997"][which])
		fill.tint = Color(dark.lerp(pale, 0.5 + 0.48 * sin(i * 13.918)), 0.2 + 0.3 * which)
		var sides := 10
		var roll := 8.0 * cos(0.87 * i)
		if which == 0:
			# The almond has one pointed end and a flattened cross section.
			var squash := Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.70)), Vector3.ZERO)
			fill.lathe([[0, -10.2], [4.6, -8.7], [6.49, -4.4], [6.83, -0.3],
				[5.52, 4.43], [2.8, 8.3], [0, 10.95]], at * Kit.put(0, 0, 0, 0, 90, roll) * squash, shell, 0, sides)
		elif which == 1:
			# A flat basal scar and a narrow beak break the hazelnut's outline.
			sides = 11
			fill.lathe([[0, -7.18], [4.17, -6.84], [7.05, -4.35], [8.05, -0.62],
				[7.32, 3.41], [5.1, 6.49], [2.21, 7.63], [0, 8.87]],
				at * Kit.put(0, 0, 0, 0, 87.0 + 6 * roll), shell, 0, sides)
		else:
			var path := []
			for angle: int in [-127, -121, -104, -78, -52, -26, 0, 26, 52, 78, 104, 121, 127]:
				var a := deg_to_rad(angle)
				path.append(Vector3(5.58 * cos(a), 0.92 * sin(2 * a), 5.46 * sin(a)))
			sides = 6
			fill.tube(path, [0.01, 1.78, 2.89, 3.5, 3.95, 4.24, 4.36, 4.37, 4.36, 3.91, 3.15, 1.74, 0.01],
				at * Kit.put(0, 0, 0, 0, roll), shell, false, 0, sides)
		var b: Kit.Buf = fill._bufs[shell]
		var start: int = first.get(shell, 0)
		var rows := (b.v.size() - start) / (sides + 1)
		for j in range(start, b.v.size()):
			var col := (j - start) % (sides + 1)
			var row := (j - start) / (sides + 1)
			b.uv[j] = Vector2(float(col) / sides, float(row) / (rows - 1))
		_bowl_seat(fill, first, well)
		var radii: Vector2 = [Vector2(9.4, 13.5), Vector2(11.0, 11.0), Vector2(10.0, 11.5)][which]
		if which == 2: at = at * Kit.put(1.3, 0, 0)
		_bowl_contact_patch(fill, first, well, contact, at, radii)


static func _bowl_jewellery(fill: Kit, well: Array[Vector2]) -> void:
	var metal := Mats.plain(Color.WHITE, 0.235, 1.0)
	var stone := Mats.plain(Color.WHITE, 0.16, 0.28)
	var first := {}
	var contact := _bowl_contact()
	# The two hooks lie in different directions beside three worn bands.
	var pieces := [Vector3(-22, 5, 18), Vector3(0.7, 11.5, 10), Vector3(-8.2, -12.6, 53),
		Vector3(20.5, 10.2, 16), Vector3(22.2, -14.5, 149)]
	for i in pieces.size():
		var pose: Vector3 = pieces[i]
		var at := _bowl_rest(pose.x, pose.y, pose.z, 0.04535)
		if i < 3: _bowl_ring(fill, at, metal, stone, i)
		else: _bowl_drop(fill, at, metal, stone)
		_bowl_seat(fill, first, well)
		if i < 3:
			_bowl_contact_patch(fill, first, well, contact, at, Vector2.ONE * (12.0 if i == 1 else 11.4), true)
		else:
			_bowl_contact_patch(fill, first, well, contact, at * Kit.put(0, 0, 7.1), Vector2(5.3, 7.0))
			_bowl_contact_patch(fill, first, well, contact, at * Kit.put(1.2, 0, -4.7), Vector2(3.8, 6.2))


static func _bowl_ring(k: Kit, at: Transform3D, metal: Material, stone: Material, style: int) -> void:
	var silver := style == 2
	var band := Color("d6dfdf") if silver else Color("f8bf6c")
	k.tint = band
	var width := 4.5 if style == 1 else (2.0 if silver else 2.95)
	var r := 8.55 if style == 1 else 8.04
	var outer := r + (1.28 if silver else 1.94)
	k.lathe([[r + 0.25, 0], [outer - 0.43, 0], [outer, 0.46], [outer + 0.08, width * 0.46],
		[outer, width - 0.46], [outer - 0.43, width], [r + 0.25, width], [r, width - 0.31],
		[r, 0.3], [r + 0.25, 0]], at, metal, 0, 24)
	if style == 1:
		k.tint = Color("bd7254")
		k.lathe([[r + 1.22, width - 0.03], [r + 1.14, width + 0.063],
			[r + 0.64, width + 0.063], [r + 0.57, width - 0.03]], at, metal, 0, 24)
	elif silver:
		for i in range(-2, 3):
			var claw := at * Kit.put(0, 0, 0, 11.6 * i) * Kit.put(0, 1.87, -8.92)
			k.tint = Color("3b7580") if i % 2 else Color("c0ebea")
			k.lathe([[0.79, 0], [0.84, 0.33], [0.53, 0.84], [0, 0.91]], claw, stone, 0, 7)
	else:
		# A raised, tilted bezel seats the oval garnet on the shoulder.
		var setting := at * Kit.put(0, 2.67, -9.67, 0, -49)
		setting.basis = setting.basis * Basis.from_scale(Vector3(1.19, 1, 0.90))
		k.lathe([[0, -1.0], [2.30, -0.84], [2.94, 0.18], [3.18, 0.82],
			[3.01, 1.10], [2.61, 1.12], [0, 0.8]], setting, metal, 0, 14)
		_bowl_garnet(k, setting, stone)


static func _bowl_garnet(k: Kit, at: Transform3D, stone: Material) -> void:
	var garnet := Color("951f38")
	for j in 12:
		var a := Vector3(cos(j * TAU / 12), 0, -sin(j * TAU / 12))
		var b := Vector3(cos((j + 1) * TAU / 12), 0, -sin((j + 1) * TAU / 12))
		k.tint = garnet.lerp(Color("d54954"), 0.34 + 0.30 * sin(5.83 * j))
		k.quad(at * (a * 2.86 + Vector3.UP * 0.94), at * (a * 1.73 + Vector3.UP * 2.15),
			at * (b * 1.73 + Vector3.UP * 2.15), at * (b * 2.86 + Vector3.UP * 0.94), stone)
	k.tint = garnet
	k.lathe([[1.73, 2.15], [0, 2.15]], at, stone, 0, 12)


static func _bowl_drop(k: Kit, at: Transform3D, metal: Material, stone: Material) -> void:
	var gold := Color("efb35f")
	k.tint = gold
	var hook := [Vector3(2.3, 0.45, 0.7), Vector3(3.6, 0.50, -4.6), Vector3(3.8, 0.49, -7.1),
		Vector3(3.67, 0.50, -7.91), Vector3(3.37, 0.51, -8.7), Vector3(2.91, 0.53, -9.35),
		Vector3(2.31, 0.54, -9.83), Vector3(1.55, 0.56, -10.07), Vector3(0.8, 0.57, -10.11),
		Vector3(0.09, 0.60, -9.96), Vector3(-0.53, 0.64, -9.61), Vector3(-1.01, 0.67, -9.03),
		Vector3(-1.31, 0.70, -8.32), Vector3(-1.38, 0.8, -6.56),
		Vector3(-0.52, 1.03, -3.65), Vector3(0, 1.26, -1.1)]
	k.tube(hook, 0.37, at, metal, false, 1, 5)
	k.tint = Color("f4e2d1")
	k.sphere(Vector3.ONE * 1.46, at * Kit.put(-0.46, 1.49, -3.72), stone, 10)
	k.tint = gold
	k.lathe([[1.09, -0.31], [1.52, -0.31], [1.74, 0], [1.51, 0.32], [1.09, 0.32],
		[1.09, -0.31]], at * Kit.put(0, 1.31, 0), metal, 0, 10)
	var cap := at * Kit.put(0, 1.81, 1.28, 0, 77)
	k.lathe([[0, -0.34], [0.55, 0], [0.54, 0.9], [1.48, 1.54], [1.95, 2.41],
		[1.86, 2.66], [0, 2.58]], cap, metal, 0, 10)
	k.tint = Color("278e86")
	k.lathe([[0, 2.1], [1.61, 2.45], [2.41, 4.06], [3.37, 6.49], [3.49, 7.82],
		[2.79, 9.72], [1.31, 10.77], [0, 11.02]], cap, stone, 0, 11)


## Drinking glasses keep the shatter profile's contact, shoulders, well and
## rim. The stem and bowl are one continuous skin, with no internal caps.
static func _drink(k: Kit, fill: Kit, kind: StringName, o: Dictionary) -> void:
	var w := PropWalls.of(kind, o)
	var stem := kind == &"wine_glass"
	var crystal := _crystal(1 if stem else 0)
	var shift := k.shift
	k.shift = false     # register the polished arrises to their cut panels
	if stem:
		k.lathe([[0, 0.00094], [0.026, 0.00065], [0.0312, 0], [0.0332, 0],
			[0.0338, 0.00025], [0.034, 0.00085], [0.034, 0.00128], [0.03379, 0.0018],
			[0.0328, 0.00217], [0.009, 0.00557], w.keep[3], [0.0051, 0.00765],
			[0.00428, 0.01215], w.keep[4], [0.0036, 0.059], [0.00395, 0.066],
			[0.0048, 0.06825], [0.00631, 0.06985], [0.00665, 0.07125],
			[0.00625, 0.07271], [0.0046, 0.07451], [0.00383, 0.07648], w.keep[5],
			[0.00468, 0.08435], w.keep[6], w.out[1], [0.0196, 0.0968],
			[0.0306, 0.1097], w.out[2], [0.039, 0.131], [0.04072, 0.143], w.out[3],
			[0.0406, 0.159], [0.03754, 0.184], [0.03406, 0.2045],
			[0.03394, 0.2048], [0.03356, 0.205], [0.03316, 0.20487], [0.033, 0.2045],
			[0.03648, 0.184], [0.03955, 0.159], w["in"][2], [0.03964, 0.143],
			[0.038, 0.131], w["in"][1], [0.02945, 0.111], [0.0172, 0.1007],
			[0.0087, 0.0945], w["in"][0]], Kit.HERE, crystal, 0.0, 40)
	else:
		# The heel rests on a narrow annulus. The inside is smooth, even
		# below the cut panels, so the water can reach the wall all round.
		var profile := [[0, 0.00108], [0.024, 0.00072], [0.027, 0.00059], [0.02835, 0],
			[0.02968, 0], [0.03041, 0.00041], [0.03179, 0.00179], w.out[2],
			[0.03212, 0.005], [0.03225, 0.0085], [0.03243, 0.013],
			[0.03398, 0.053], [0.03421, 0.059], [0.03464, 0.070],
			[0.03645, 0.1167], [0.036472, 0.11746], [0.03636, 0.1179],
			[0.03606, 0.11821], [0.03574, 0.1183], [0.03538, 0.11823],
			[0.03512, 0.11798], [0.035, 0.1175], [0.03056, 0.0115],
			[0.03044, 0.01047], [0.02955, 0.010], w["in"][0]]
		k.lathe(profile, Kit.HERE, crystal, 0.0, 48)
		_drink_flutes(k._bufs[crystal], profile.size())
	k.shift = shift
	if o.has("holds"): _drink_fill(fill, stem, o.holds)


static func _crystal(form: int) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/house/drink.gdshader")
	mat.resource_name = "glass"
	mat.set_shader_parameter(&"form", form)
	var smudge := TexBaker.get_set(&"smudge")
	if not smudge.is_empty():
		mat.set_shader_parameter(&"tex_relief", smudge.relief)
		mat.set_shader_parameter(&"tile", smudge.tile)
	return mat


## Eight shallow thumb cuts with arched ends. Carry the new tangents and
## normals across the seam so the room reflections bend with the facets.
static func _drink_flutes(b: Kit.Buf, rows: int) -> void:
	# FineKit adds sides to giant tumblers. This material belongs to just one
	# unrounded lathe, so each profile point has a ring with one duplicate seam.
	var stride := b.v.size() / rows
	var sides := stride - 1
	var cut: Array[float] = [0.00032, 0.00064, 0.00054, 0.0]
	for i in stride:
		var angle := TAU * (i % sides) / sides
		var depth := 0.5 - 0.5 * cos(8.0 * angle)
		var arch := sqrt(depth)
		var radial := Vector3(cos(angle), 0, -sin(angle))
		for row in range(9, 13):
			var a := row * stride + i
			var y := b.v[a].y
			if row == 9: y += 0.0016 * (1.0 - arch)
			if row >= 11: y += 0.014 * (arch - 0.45)
			var r := 0.032 + (y - 0.002) * 0.0045 / 0.116 - cut[row - 9] * depth
			b.v[a] = radial * r + Vector3.UP * y
	for row in range(8, 14):
		var first := row * stride
		for i in stride:
			var a := first + i
			var du := (b.v[first + (i + 1) % sides] - b.v[first + (i + sides - 1) % sides]).normalized()
			var lo := (b.v[a] - b.v[a - stride]).normalized()
			var hi := (b.v[a + stride] - b.v[a]).normalized()
			var n := du.cross(lo + hi).normalized()
			var radial := Vector3(b.v[a].x, 0, b.v[a].z).normalized()
			# Preserve the bite of each facet between samples.
			var around := Vector3.UP.cross(radial)
			n = (n + 0.82 * around * around.dot(n)).normalized()
			var t := du.slide(n).normalized()
			b.n[a] = n
			b.t[a] = Vector4(t.x, t.y, t.z, 1.0)


## The entire liquid, including the rolled edge and remnants of crema,
## lives on the detachable fill mesh. Keep its angles in step with the wall.
static func _drink_fill(fill: Kit, stem: bool, what: String) -> void:
	var water := what == "water"
	var coffee := what == "coffee"
	var mat: Material = _crystal(2) if water else (Mats.of(&"gloss") if coffee else _liquid(what))
	var sides := 40 if stem else 48
	var y := 0.148 if stem else 0.0838
	var radius := 0.03978 if stem else 0.03353
	var profile := [[0, 0.094], [0.0085, 0.0948], [0.017, 0.10095], [0.02921, 0.1112],
		[0.03484, 0.11914], [0.03781, 0.131], [0.03949, 0.143]] if stem else [
		[0, 0.00916], [0.0294, 0.01015], [0.03035, 0.01155]]
	profile.append_array([[radius - 0.00005, y - 0.001], [radius, y + 0.00086],
		[radius - 0.00032, y + 0.00039], [radius - 0.00102, y + 0.00010],
		[radius - 0.0025, y], [0, y]])
	var old := fill.tint
	if coffee: fill.tint = Color("30190f")
	fill.lathe(profile, Kit.HERE, mat, 0.0, sides)
	if coffee: _drink_crema(fill, mat, sides, profile.size(), y, radius)
	fill.tint = old


static func _drink_crema(fill: Kit, mat: Material, sides: int, rows: int, y: float, r: float) -> void:
	var b: Kit.Buf = fill._bufs[mat]
	for i in sides + 1:
		var a := TAU * i / sides
		var patch := smoothstep(-0.66, 0.9, sin(a * 3.0 - 0.8) + 0.49 * cos(a * 7.0) + 0.27 * sin(a * 13.0))
		var idx := (rows - 5) * (sides + 1) + i
		b.c[idx] = Color("71391c")
		b.c[idx + sides + 1] = Color("6d3417").lerp(Color("c99150"), patch)
		b.c[idx + 2 * (sides + 1)] = Color("381c0f").lerp(Color("af6e39"), patch)
		b.c[idx + 3 * (sides + 1)] = Color("26140c")
	# A few tiny domes cling to the fading patches at the waterline.
	for bead: Vector3 in [Vector3(0.61, 0.00148, 0.00052), Vector3(0.64, 0.00132, 0.0003),
			Vector3(0.59, 0.00092, 0.00027), Vector3(2.72, 0.00117, 0.00043),
			Vector3(2.75, 0.00142, 0.00029), Vector3(4.81, 0.00125, 0.00038)]:
		var p := Vector3(cos(bead.x), 0, -sin(bead.x)) * (r - bead.y)
		fill.tint = Color("b67c45")
		fill.lathe([[bead.z, 0], [bead.z * 0.76, bead.z * 0.64], [0, bead.z * 0.85]],
			p + Vector3.UP * (y - 0.00004), mat, 0, 7)


## The caption chooses the cut of the stock and the stain. The outside
## dimensions, 10 degree lean and removable pane match the loose frame.
static func _keepsake(k: Kit, fill: Kit, o: Dictionary) -> void:
	var v: Variant = o.get("size", 0.19)
	var h: float = v.y if v is Vector3 else v
	var wide: float = v.x if v is Vector3 else h * 0.78
	var bar := minf(wide, h) * 0.11
	var f := Kit.put(0, h * 0.5 + 0.003, 0, 0, 10)
	var glass := Vector2(wide, h) - Vector2.ONE * (2.0 * bar)
	fill.box(Vector3(glass.x, glass.y, 0.0015), f * Kit.put(0, 0, -0.003), _crystal(3), 0.0)
	var stock: Array = { # moulding, stain and photograph
		"a holiday": [0, "ac6641", 0],
		"the cat, much younger": [1, "607c70", 1],
		"two people laughing": [0, "643b32", 2],
		"a house by the sea": [2, "5c8196", 3],
		"robin and the cat": [2, "dd985b", 4],
		"a cat in a snowy garden": [0, "37584e", 5],
		"a summer at the lake": [0, "593934", 6],
		"the cat as a kitten": [2, "e4c28f", 7],
		"two people in snow": [1, "c2b7a2", 8],
	}.get(o.get("picture", ""), [0, "996344", 0])
	var cut: int = stock[0]
	var stain: Color = o.get("color", Color(stock[1]))
	var wood := Mats.of(&"painted_wood" if cut == 1 or stock[1] in ["5c8196", "37584e"] else &"birch")
	var metal := Mats.of(&"brass")
	var saved := k.frame
	var shift := k.shift
	k.frame = saved * f
	_keepsake_rails(k, wood, metal, Vector2(wide, h), bar, cut, stain)
	_keepsake_back(k, wood, metal, wide, h, bar)
	# A bevel cut in the mount leaves nearly the whole pane for the print.
	var x := glass.x * 0.5
	var y := glass.y * 0.5
	k.tint = Color("fff3dc")
	k.trim([[0.0003, 0.00043], [0.0003, 0.00181], [-0.00144, 0.00181],
		[-0.00204, 0.00112]], [Vector3(-x, y, 0), Vector3(x, y, 0),
		Vector3(x, -y, 0), Vector3(-x, -y, 0)], Vector3.FORWARD, wood, true, 0)
	k.tint = Color.WHITE
	k.shift = false
	var paper := glass - Vector2.ONE * 0.00367
	k.sheet(1, 1, func(u: float, v_down: float) -> Vector3:
		return Vector3((0.5 - u) * paper.x, (0.5 - v_down) * paper.y, -0.00108),
		Kit.HERE, _keepsake_print(stock[2]))
	k.shift = shift
	k.frame = saved
	_keepsake_easel(k, wood, metal, f, wide, h)
	k.tint = Color.WHITE


## The path follows the outer arris. Each profile returns behind the
## rebate for the backing board. The grain turns at each mitre.
static func _keepsake_rails(k: Kit, wood: Material, metal: Material, size: Vector2, b: float, cut: int, stain: Color) -> void:
	var x := size.x * 0.5
	var y := size.y * 0.5
	var path := [Vector3(-x, y, 0), Vector3(x, y, 0), Vector3(x, -y, 0), Vector3(-x, -y, 0)]
	var rail := [[-0.61 * b, -0.00628], [-0.57 * b, -0.0065], [-0.0012, -0.0065],
		[-0.00041, -0.00619], [0, -0.00527], [0, 0.0045], [-0.00058, 0.00591], [-0.002, 0.0065]]
	match cut:
		1: # A pair of fine reeds on painted stock.
			rail.append_array([[-0.22 * b, 0.0065], [-0.29 * b, 0.0058], [-0.31 * b, 0.0051],
				[-0.35 * b, 0.0051], [-0.42 * b, 0.00589], [-0.48 * b, 0.00604],
				[-0.54 * b, 0.00589], [-0.62 * b, 0.00478], [-0.74 * b, 0.00432]])
		2: # Wide flat face, with a chamfer on the sight edge.
			rail.append_array([[-0.52 * b, 0.0065], [-0.58 * b, 0.00638], [-0.75 * b, 0.00432]])
		_: # Rolled edge, cove and a gilt slip.
			rail.append_array([[-0.21 * b, 0.0065], [-0.28 * b, 0.00614], [-0.35 * b, 0.00521],
				[-0.44 * b, 0.00443], [-0.58 * b, 0.00391], [-0.69 * b, 0.00394]])
	rail.append_array([[-0.78 * b, 0.00432], [-0.88 * b, 0.00474], [-0.96 * b, 0.00468],
		[-b, 0.00411], [-b, -0.00033], [-0.98 * b, -0.00063], [-0.61 * b, -0.00063], [-0.61 * b, -0.00628]])
	k.tint = stain
	k.trim(rail, path, Vector3.FORWARD, wood, true, 0)
	k.tint = Color("e9bd93") if cut == 0 else Color("ffe7bd")
	k.trim([[-0.77 * b, 0.00423], [-0.81 * b, 0.00491], [-0.87 * b, 0.00515],
		[-0.93 * b, 0.00502], [-0.96 * b, 0.00456]], path, Vector3.FORWARD, metal, true, 0)
	if cut == 0:
		k.trim([[-0.34 * b, 0.00528], [-0.36 * b, 0.00541], [-0.40 * b, 0.00503],
			[-0.42 * b, 0.00451]], path, Vector3.FORWARD, metal, true, 0)
	elif cut == 2:
		# Two inlaid square pegs across each of the four corner joints.
		for s: float in [-1.0, 1.0]:
			for t: float in [-1.0, 1.0]:
				k.tint = stain.darkened(0.38)
				for i in 2:
					var p := Vector3(s * (x - b * (0.34 if i == 0 else 0.86)),
						t * (y - b * (0.86 if i == 0 else 0.34)), -0.00648)
					k.box(Vector3(0.0021, 0.0021, 0.00037), p, wood, 0)


## Fibreboard, dark paper seal, and four pivoting turn buttons.
static func _keepsake_back(k: Kit, wood: Material, metal: Material, w: float, h: float, bar: float) -> void:
	var back := Vector2(w, h) - Vector2.ONE * (1.22 * bar)
	k.tint = Color("594539")
	k.box(Vector3(back.x + 0.0003, back.y + 0.0003, 0.00489), Vector3(0, 0, 0.00192), wood, 0)
	k.tint = Color("776052")
	k.box(Vector3(back.x - 0.0016, back.y - 0.0016, 0.00104), Vector3(0, 0, 0.00468), wood, 0)
	k.tint = Color("f9eaca")
	k.box(Vector3(w - 2 * bar, h - 2 * bar, 0.00053), Vector3(0, 0, -0.00072), wood, 0)
	for s: float in [-1.0, 1.0]:
		for t: float in [-1.0, 1.0]:
			var x := (w * 0.5 - bar * 0.39) * s
			var y := h * 0.28 * t
			k.tint = Color("cda37c")
			k.box(Vector3(0.012, 0.0044, 0.00074), Vector3(x - 0.0036 * s, y, 0.00681), metal, 0)
			k.box(Vector3(0.00176, 0.0044, 0.00158), Vector3(x - 0.00872 * s, y, 0.00591), metal, 0)
			_keepsake_screw(k, metal, Kit.put(x, y, 0.00712, 0, 0, x * 419 + y * 151))


## Shallow slotted brass screws, facing the back (+Z).
static func _keepsake_screw(k: Kit, metal: Material, at: Transform3D) -> void:
	k.tint = Color("fff3d8")
	k.lathe([[0.00143, 0], [0.00112, 0.00046], [0, 0.00046]],
		at * Kit.put(0, 0, 0, 0, 90), metal, 0, 8)
	k.tint = Color("4b392b")
	k.box(Vector3(0.00191, 0.00031, 0.00013), at * Kit.put(0, 0, 0.00047), metal, 0)


static func _keepsake_easel(k: Kit, wood: Material, metal: Material, f: Transform3D, w: float, h: float) -> void:
	# The limits of the original 14 degree bevelled leg also set the box
	# collider. The front feet and the easel share the shelf plane.
	var lean := deg_to_rad(14.0)
	var ground := 0.0
	var reach := 0.03 + (0.36 * h - 0.001) * sin(lean) + 0.0015 * cos(lean)
	k.tint = Color("c39974")
	for s: float in [-1.0, 1.0]:
		k.lathe([[0, 0], [0.00328, 0], [0.00365, 0.00081], [0.0029, 0.00232], [0.00394, 0.00323],
			[0.00394, 0.00576]], Vector3(0.36 * w * s, ground, -0.5 * h * sin(deg_to_rad(10.0))), metal, 0, 8)
	var joint := f * Kit.put(0, h * 0.18, 0.00756)
	# A fixed leaf on the back board and a moving tongue on the leg.
	k.box(Vector3(0.024, 0.0103, 0.00106), joint * Kit.put(0, 0.00554, -0.00191), metal, 0)
	k.tube([Vector3(-0.013, 0, 0), Vector3(0.013, 0, 0)], 0.00163, joint, metal, false, 1, 8)
	k.tint = Color("fbe7bc")
	k.lathe([[0.00158, -0.005], [0.00195, -0.00468], [0.00195, 0.00468], [0.00158, 0.005]],
		joint * Kit.put(0, 0, 0, 0, 0, -90), metal, 0, 8)
	for s: float in [-1.0, 1.0]:
		_keepsake_screw(k, metal, joint * Kit.put(s * 0.0079, 0.0065, -0.00143, 0, 0, s * 37))

	var toe := Vector3(0, ground, reach - 0.0018)
	var axis := toe.direction_to(joint.origin)
	# Correct the two extremities for the leg's 0.45 mm edge break.
	toe.y -= axis.z * 0.00135
	toe.z = reach - axis.y * 0.0018 - axis.z * 0.00045
	axis = toe.direction_to(joint.origin)
	toe.y = ground - axis.z * 0.00135
	toe.z = reach - axis.y * 0.0018 - axis.z * 0.00045
	var leg := Transform3D(Basis(Vector3.RIGHT, axis, Vector3.RIGHT.cross(axis)), toe)
	var length := toe.distance_to(joint.origin)
	k.tint = Color("523b31")
	k.extrude([[-0.015, 0], [0.015, 0], [0.017, 0.002], [0.017, 0.010],
		[0.0117, length - 0.009], [0.0109, length - 0.00124],
		[-0.0109, length - 0.00124], [-0.0117, length - 0.009], [-0.017, 0.010], [-0.017, 0.002]],
		0.0036, leg, wood, 0.00045, true)
	k.tint = Color("c39974")
	k.box(Vector3(0.00947, 0.00986, 0.00073), leg * Kit.put(0, length - 0.0054, 0.00193), metal, 0)
	_keepsake_screw(k, metal, leg * Kit.put(0, length - 0.0074, 0.00223, 0, 0, 12))

	# A short cloth stay limits how far the stand can open. Its ends
	# disappear beneath little brass cleats at the panel and the leg.
	var start := f * Kit.put(0, -0.26 * h, 0.00532)
	var end := leg * Kit.put(0, length * 0.34, -0.00178)
	var run := start.origin.direction_to(end.origin)
	var strap := Transform3D(Basis(Vector3.RIGHT, run.cross(Vector3.RIGHT), run), start.origin.lerp(end.origin, 0.5))
	k.tint = Color("805242")
	k.box(Vector3(0.0085, 0.00079, start.origin.distance_to(end.origin)), strap, wood, 0)
	k.tint = Color("cda37c")
	for clip: Transform3D in [start, end]:
		k.box(Vector3(0.011, 0.00236, 0.00104), clip, metal, 0)


static func _keepsake_print(id: int) -> ShaderMaterial:
	var ink := ShaderMaterial.new()
	ink.shader = preload("res://shaders/house/keepsake.gdshader")
	ink.set_shader_parameter(&"picture_id", id)
	return ink


## The turned foot keeps the original contact circle. The brass socket
## closes the gap above the wood and seats the unmodified shatter shell.
static func _snow_globe(k: Kit, fill: Kit, w: Dictionary, scene_id: int) -> void:
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://shaders/house/snow_scene.gdshader")
	paint.set_shader_parameter(&"scene_id", scene_id)
	var front := Kit.put(0, 0, 0, 180.0 if scene_id == 3 else 0.0)
	k.lathe([[0, 0], [0.0357, 0], [0.03677, 0.00074], [0.0372572, 0.00218],
		[0.03705, 0.00372], [0.0361, 0.00478], [0.03354, 0.00594], [0.03312, 0.00684],
		[0.03116, 0.00738], [0.03116, 0.01755], [0.03325, 0.01839], [0.03378, 0.01946],
		[0.03352, 0.02093], [0.03274, 0.02173], [0.03126, 0.02203], [0.0299, 0.024], [0, 0.024]],
		Kit.HERE, P.m(k, &"walnut", Color("b78a73"), 0.46), 0.0, 28)
	k.tint = Color(1, 1, 1, 0.25)
	k.lathe([[0.03155, 0.007], [0.03155, 0.018]], front, paint, 0, 36)
	var band: Kit.Buf = k._bufs[paint]
	for i in 37:
		band.uv[i] = Vector2(i / 36.0, 0)
		band.uv[i + 37] = Vector2(i / 36.0, 1)
	k.tint = MINI_GOLD
	k.lathe([[0.02492, 0.02349], [0.02512, 0.02432], [0.02492, 0.02493],
		[0.02409, 0.02539], [0.02381, 0.02672], [0.02204, 0.02543],
		[0.01866, 0.02504], [0.01839, 0.0239]], front, paint, 0, 28)
	k.tint = Color.WHITE
	k.lathe(PropWalls.profile(w), Kit.HERE, &"glass", 0.0, 30)

	# Model the little diorama in millimetres. Every piece belongs to the
	# same fill surface, so it disappears with the glitter when spilled.
	var saved := fill.frame
	fill.frame = saved * front * Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3.ZERO)
	_snow_bank(fill, paint, scene_id)
	match scene_id:
		1: _clock_village(fill, paint)
		2: _snow_train(fill, paint)
		3: _lookout(fill, paint)
		_: _cabin_scene(fill, paint)
	_snow_flecks(fill, paint, scene_id)
	fill.frame = saved
	fill.tint = Color.WHITE


# Alpha on this opaque painted surface selects the finish. The paint,
# enamel, warm windows and separate flakes all share one material.
const MINI_WHITE := Color(0.97, 0.98, 1.0, 0.75)
const MINI_GOLD := Color(1.0, 0.84, 0.49, 0.35)
const MINI_LIT := Color(1.0, 0.75, 0.33, 0.50)
const MINI_WOOD := Color("663631")
const MINI_SLATE := Color("324b5b")


static func _snow_bank(k: Kit, mat: Material, scene_id: int) -> void:
	k.tint = MINI_WHITE
	k.lathe([[0, 23.88], [18.54, 23.88], [19.46, 26.92], [24.99, 32.68],
		[25.62, 34.7], [24.58, 36.36], [14.4, 36.86], [0, 36.46]],
		Kit.HERE, mat, 0, 20)
	var bed: Kit.Buf = k._bufs[mat]
	for i in bed.v.size():
		var row := floori(i / 21.0)
		var a := (i % 21) * TAU / 20.0 + scene_id * 0.8
		if row <= 3: bed.c[i] = Color(0.66, 0.79, 0.91, 0.75)
		if row >= 4 and row <= 6 and (scene_id != 2 or row == 4):
			var drift := 0.71 * sin(3 * a + 0.7) + 0.45 * cos(5 * a)
			bed.v[i].y += drift * (0.00024 if row == 6 else 0.00079)


## Suspend the glitter along the sides and overhead, inside the glass.
static func _snow_flecks(k: Kit, mat: Material, scene_id: int) -> void:
	for i in 18:
		var a := i * 2.39996 + scene_id * 1.3
		var b := -0.43 + 1.63 * ((7 * i + 5) % 18) / 17.0
		var radius := 30.7 + 0.82 * sin(a)
		var p := Vector3(cos(a) * cos(b), sin(b), sin(a) * cos(b)) * radius
		var r := 0.34 + 0.096 * (i % 4)
		k.tint = Color(1, 0.84, 0.54, 0) if i % 4 == 1 else Color(0.92, 0.97, 1, 0)
		k.lathe([[0, -r], [r, 0], [0, r]], p + Vector3.UP * 54, mat, 0, 4)


static func _mini_pine(k: Kit, mat: Material, x: float, z: float, height: float) -> void:
	var f := Kit.put(x, 35.4, z, x * 19) * Transform3D(Basis.from_scale(Vector3.ONE * (height / 28.0)), Vector3.ZERO)
	var b: Kit.Buf = k._bufs[mat]
	var first := b.v.size()
	k.tint = Color("194d42")
	k.lathe([[1.36, 0], [1.36, 4.15], [6.4, 4.15], [5.98, 6.38],
		[5.41, 7.55], [3.16, 12.5], [5.67, 10.3], [5.21, 12.68],
		[4.69, 13.94], [2.38, 18.81], [4.13, 17.3], [3.61, 20.46], [0, 28]],
		f, mat, 0, 7)
	for i in range(first, b.v.size()):
		var row := floori((i - first) / 8.0)
		var a := TAU * ((i - first) % 8) / 7.0
		if row < 2: b.c[i] = MINI_WOOD
		elif row in [4, 5, 8, 9, 12]: b.c[i] = Color("e5f1f8")
		elif row in [3, 7, 11]:
			b.c[i] = Color("317869") if cos(a * 3 + x + row) > 0 else Color("1b554c")
			b.v[i].y += 0.00069 * sin(x + 3 * a + row)


## A raised sash, dark surround and two crossing muntins, facing -Z.
static func _mini_window(k: Kit, mat: Material, at: Transform3D, w: float, h: float) -> void:
	var save := k.frame
	k.frame = save * at
	k.tint = MINI_SLATE
	k.box(Vector3(w, h, 0.47), Kit.HERE, mat, 0)
	k.tint = MINI_LIT
	_mini_rect(k, mat, w * 0.79, h * 0.78, -0.244)
	k.tint = MINI_WOOD
	_mini_rect(k, mat, 0.29, h * 0.80, -0.29)
	_mini_rect(k, mat, w * 0.8, 0.32, -0.30)
	k.frame = save


static func _mini_rect(k: Kit, mat: Material, w: float, h: float, z: float) -> void:
	var x := w * 0.5
	var y := h * 0.5
	k.quad(Vector3(x, y, z), Vector3(-x, y, z), Vector3(-x, -y, z), Vector3(x, -y, z), mat)


static func _mini_chalet(k: Kit, mat: Material, at: Transform3D, size: float, stain: Color) -> void:
	var save := k.frame
	k.frame = save * at * Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3.ZERO)
	k.tint = stain
	k.extrude([[-10, 0], [10, 0], [10, 14], [0, 21], [-10, 14]], 16, Kit.HERE, mat, 0.18)
	for s: float in [-1.0, 1.0]:
		k.tint = MINI_WOOD
		k.box(Vector3(15.38, 1.1, 19.52), Kit.put(5.82 * s, 16.98, 0, 0, 0, -35 * s), mat, 0)
		k.tint = MINI_WHITE
		k.box(Vector3(15.65, 1.62, 19.86), Kit.put(5.75 * s, 18.52, 0, 0, 0, -35 * s), mat, 0)
		_mini_window(k, mat, Kit.put(s * 6.15, 8.8, -8.08), 4.43, 5.42)
		_mini_window(k, mat, Kit.put(s * 10.08, 8.05, -1, -90 * s), 5.9, 5.16)
		k.tint = MINI_WHITE
		k.box(Vector3(5.36, 0.65, 0.85), Kit.put(s * 6.15, 6, -8.22), mat, 0)
	k.tint = MINI_WOOD
	k.box(Vector3(4.8, 9.9, 0.56), Kit.put(0, 5.18, -8.02), mat, 0)
	k.box(Vector3(3.26, 9.25, 3.02), Kit.put(5.84, 20.95, 3.73), mat, 0)
	k.tint = MINI_LIT
	k.box(Vector3(2.86, 2.44, 0.25), Kit.put(0, 7.77, -8.27), mat, 0)
	k.tint = MINI_GOLD
	k.sphere(0.47, Vector3(1.41, 5, -8.34), mat, 4)
	k.tint = MINI_WHITE
	k.box(Vector3(4.12, 1.42, 3.8), Kit.put(5.84, 25.82, 3.73), mat, 0)
	k.box(Vector3(6.14, 2.2, 2.85), Kit.put(0, 1.5, -9), mat, 0)
	_mini_window(k, mat, Kit.put(0, 15.15, -8.14), 3.65, 4.06)
	k.frame = save


static func _cabin_scene(k: Kit, mat: Material) -> void:
	_mini_chalet(k, mat, Kit.put(2.65, 35.36, 3.3, -10), 1.06, Color("af3733"))
	_mini_pine(k, mat, -15.2, 8.7, 31.6)
	_mini_pine(k, mat, 19.8, -3, 20.6)
	_mini_pine(k, mat, -18, -3.2, 17.4)
	# A little snowman with a crooked hat, a knitted scarf and twig arms.
	var save := k.frame
	k.frame = save * Kit.put(-9.74, 36.13, -13, -14)
	k.tint = MINI_WHITE
	k.sphere(4.35, Vector3(0, 3.11, 0), mat, 8)
	k.sphere(3.13, Vector3(0.19, 9.11, 0), mat, 8)
	k.tint = MINI_SLATE
	k.lathe([[0, 0], [3.62, 0], [3.62, 0.73], [2.42, 0.73], [2.17, 3.54], [0, 3.54]],
		Kit.put(0.55, 11.34, 0, 0, 0, -12), mat, 0, 8)
	for s: float in [-1.0, 1.0]:
		k.sphere(0.46, Vector3(0.21 + s * 1.04, 9.79, -2.74), mat, 4)
		k.tube([Vector3(2.49 * s, 4.5, 0), Vector3(5.57 * s, 6.34, 0.16),
			Vector3(6.39 * s, 8.07 + 0.72 * s, 0.25)], [0.39, 0.28, 0.14], Kit.HERE, mat, false, 0, 4)
	for i in 2: k.sphere(0.52, Vector3(0, 2.6 + 1.63 * i, -4.02), mat, 4)
	k.tint = Color("f58d2a")
	k.lathe([[0.69, 0], [0, 2.38]], Kit.put(0.22, 8.92, -2.62, 0, -90), mat, 0, 6)
	k.tint = Color("ce3536")
	k.lathe([[2.38, 5.82], [3.49, 6.19], [3.21, 7.19], [2.12, 7.47]], Kit.HERE, mat, 0, 8)
	k.box(Vector3(1.58, 3.14, 0.84), Kit.put(1.36, 5.29, -3.4, 0, -27, 16), mat, 0)
	k.frame = save * Kit.put(12.35, 35, -13, 23)
	k.tint = MINI_WOOD
	for x in [-6, -2, 2, 6]:
		k.box(Vector3(1.32, 6.41, 1.28), Kit.put(x, 3.19, 0), mat, 0)
	k.box(Vector3(13.7, 1.36, 1.16), Kit.put(0, 4.64, -0.84), mat, 0)
	k.tint = MINI_WHITE
	k.box(Vector3(13.94, 0.76, 1.51), Kit.put(0, 5.62, -0.84), mat, 0)
	k.frame = save


static func _clock_village(k: Kit, mat: Material) -> void:
	_mini_chalet(k, mat, Kit.put(-11.91, 35.42, -1.9, 14), 0.62, Color("d79041"))
	_mini_chalet(k, mat, Kit.put(12.7, 35.53, -3.25, -12), 0.68, Color("4d8694"))
	_mini_pine(k, mat, -12, 13.7, 25.72)
	_mini_pine(k, mat, 18.05, -11.4, 15.2)
	var save := k.frame
	k.frame = save * Kit.put(0, 35, 7.5)
	k.tint = Color("cd694e")
	k.box(Vector3(10.05, 24, 9.42), Kit.put(0, 12, 0), mat, 0)
	k.tint = MINI_WOOD
	k.box(Vector3(4.7, 9, 0.65), Kit.put(0, 5.68, -4.88), mat, 0)
	k.box(Vector3(10.62, 1.61, 10.2), Kit.put(0, 23.47, 0), mat, 0)
	k.tint = MINI_WHITE
	k.box(Vector3(11.05, 0.95, 10.4), Kit.put(0, 24.52, 0), mat, 0)
	k.box(Vector3(6, 0.92, 1.31), Kit.put(0, 10.48, -5.05), mat, 0)
	# A dial inset in a gilt bezel, with hands at ten past four.
	k.tint = MINI_GOLD
	k.lathe([[3.88, 0], [3.88, 0.73], [3.38, 0.94], [0, 0.94]],
		Kit.put(0, 17.2, -4.64, 0, -90), mat, 0, 12)
	k.tint = MINI_WHITE
	k.lathe([[3.36, 0], [0, 0.02]], Kit.put(0, 17.2, -5.62, 0, -90), mat, 0, 12)
	k.tint = MINI_SLATE
	k.box(Vector3(0.58, 3.04, 0.27), Kit.put(-1.19, 17.93, -5.72, 0, 0, 60), mat, 0)
	k.box(Vector3(0.57, 2.23, 0.28), Kit.put(-0.78, 16.59, -5.75, 0, 0, -54), mat, 0)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.69, 0.35, 0.16), Kit.put(2.73 * s, 17.2, -5.68), mat, 0)
		k.box(Vector3(0.35, 0.69, 0.16), Kit.put(0, 17.2 + 2.73 * s, -5.68), mat, 0)
	k.tint = MINI_GOLD
	k.sphere(0.49, Vector3(0, 17.2, -5.84), mat, 4)
	k.tint = MINI_LIT
	k.box(Vector3(7.17, 5.36, 7.24), Kit.put(0, 27.44, 0), mat, 0)
	k.tint = MINI_SLATE
	for x: float in [-3.54, 3.54]:
		for z: float in [-3.54, 3.54]:
			k.box(Vector3(1.28, 6.6, 1.25), Kit.put(x, 27.82, z), mat, 0)
	k.lathe([[0, 29.9], [7.56, 29.9], [7.56, 30.79], [4.95, 32.3], [0, 42]],
		Kit.put(0, 0, 0, 45), mat, 0, 4)
	k.tint = MINI_WHITE
	k.lathe([[0, 30.94], [7.46, 30.94], [5.4, 32.37], [1.41, 38.84]],
		Kit.put(0, 0, 0, 45), mat, 0, 4)
	k.tint = MINI_GOLD
	k.sphere(1.59, Vector3(0, 42.1, 0), mat, 6)
	k.frame = save


## Follow the two slopes of the snow shelf. Both ends and the outer
## edges turn under the snow, leaving a ribbon of ice between drifts.
static func _frozen_brook(k: Kit, mat: Material) -> void:
	var banks := [-5.14, -3.54, -2.78, 0.0, 2.78, 3.6, 5.21]
	var lift := [-0.47, 0.83, 0.19, 0.17, 0.19, 0.77, -0.47]
	var course := [-23.97, -21.58, -15.24, -9.37, -3.3, 1.86, 8.3, 14.76, 20.25]
	var stream := func(u: float, v: float) -> Vector3:
		var col := roundi(6 * u)
		var row := roundi(8 * v)
		var z: float = course[row]
		var width := 0.92 + 0.13 * cos(0.53 * z)
		if row == 0 or row == 8: width *= 0.33
		var x := 1.74 * sin((z + 3.3) * 0.26) + float(banks[col]) * width
		var r := Vector2(x, z).length()
		var y := 36.46 + 0.4 * minf(1, r / 14.4) - 0.5 * maxf(0, r - 14.4) / 10.18
		if col == 1 or col == 5: y += 0.29 * sin(z + col)
		if row == 0 or row == 8: y -= 1.59
		return Vector3(x, y + float(lift[col]), z)
	var b: Kit.Buf = k._bufs[mat]
	var first := b.v.size()
	k.tint = Color("6fb4ce")
	k.sheet(6, 8, stream, Kit.HERE, mat, Vector2(0.01, 0.044))
	for i in range(first, b.v.size()):
		var col := (i - first) % 7
		if col < 2 or col > 4: b.c[i] = Color("f1f6fa")
		elif col == 3: b.c[i] = Color("9ed7ec")


static func _snow_train(k: Kit, mat: Material) -> void:
	_mini_pine(k, mat, -12.6, 11.04, 29.6)
	_mini_pine(k, mat, 9.83, 12.66, 33.2)
	_frozen_brook(k, mat)
	var save := k.frame
	k.frame = save * Kit.put(0, 35.11, -3.3)
	var arch := [[-22, 0]]
	for mid in [-14, 0, 14]:
		arch.append([mid - 5.94, 0])
		for i in 7:
			var a := i * PI / 6.0
			arch.append([mid - 5.94 * cos(a), 4.54 + 5.94 * sin(a)])
		arch.append([mid + 5.94, 0])
	arch.append_array([[22, 0], [22, 13.48], [-22, 13.48]])
	k.tint = Color("a56348")
	k.extrude(arch, 8.12, Kit.HERE, mat, 0.16)
	k.tint = MINI_WHITE
	k.box(Vector3(45.1, 1.06, 9.3), Kit.put(0, 13.82, 0), mat, 0)
	k.tint = MINI_SLATE
	for face in [-1, 1]:
		k.box(Vector3(44.2, 0.62, 0.72), Kit.put(0, 14.62, 3 * face), mat, 0)
	for x in [-21, -7, 7, 21]:
		k.box(Vector3(2.21, 0.87, 8.71), Kit.put(x, 4.83, 0), mat, 0)
	# A steam engine and a single carriage above three open arches.
	k.frame = k.frame * Kit.put(0, 14.74, 0)
	k.tint = MINI_SLATE
	k.box(Vector3(29.29, 1.05, 3.26), Kit.put(0, 2.38, 0), mat, 0)
	k.lathe([[0, 0], [2.46, 0], [3.12, 0.48], [3.12, 10.6]],
		Kit.put(-12.56, 6.1, 0, 0, 0, -90), mat, 0, 8)
	k.lathe([[1.38, 0], [1.07, 2], [1.83, 4.03], [0, 4.03]],
		Kit.put(-10.12, 8.7, 0), mat, 0, 6)
	k.tint = Color("ba3331")
	k.box(Vector3(7.64, 8.36, 7.53), Kit.put(1.11, 7.29, 0), mat, 0)
	k.box(Vector3(18.91, 0.96, 7.22), Kit.put(-4.64, 3.13, 0), mat, 0)
	k.tint = Color("296354")
	k.box(Vector3(10.9, 6.95, 7.33), Kit.put(12.22, 6.48, 0), mat, 0)
	k.tint = MINI_WHITE
	k.box(Vector3(8.56, 1.02, 8.51), Kit.put(1.11, 11.69, 0), mat, 0)
	k.box(Vector3(11.76, 0.94, 8.19), Kit.put(12.22, 10.18, 0), mat, 0)
	for s: float in [-1.0, 1.0]:
		var yaw := 0.0 if s < 0 else 180.0
		_mini_window(k, mat, Kit.put(1, 7.76, 3.8 * s, yaw), 4.5, 4.85)
		for x in [9, 12, 15]: _mini_window(k, mat, Kit.put(x, 7.15, 3.71 * s, yaw), 2.4, 4)
		for x in [-10, -5, 1, 9, 15]:
			var axle := Kit.put(x, 1.98, s * 2.26, yaw, -90)
			k.tint = MINI_SLATE
			k.lathe([[1.99, 0], [1.99, 1.6], [0, 1.6]], axle, mat, 0, 7)
			k.tint = MINI_GOLD
			k.lathe([[0.86, 1.68], [0, 1.72]], axle, mat, 0, 6)
	k.tint = MINI_LIT
	k.sphere(1.02, Vector3(-12.36, 6.14, 0), mat, 6)
	for i in 3:
		k.tint = Color("c0d7df").lightened(i * 0.12)
		k.sphere(1.65 + 0.5 * i, Vector3(-10.1 + 1.34 * i, 14.5 + 3.13 * i, 0), mat, 6)
	k.frame = save


static func _lookout(k: Kit, mat: Material) -> void:
	# Two ridges of cold blue rock behind a timber fire lookout.
	for peak: Vector4 in [Vector4(-7.65, 11.21, 11, 44.75), Vector4(9.08, 12.85, 9.56, 34)]:
		var r := peak.z
		var h := peak.w
		var b: Kit.Buf = k._bufs[mat]
		var first := b.v.size()
		k.tint = MINI_SLATE
		k.lathe([[r, 0], [r * 0.94, h * 0.19], [r * 0.65, h * 0.48],
			[r * 0.49, h * 0.62], [r * 0.26, h * 0.81], [0, h]],
			Vector3(peak.x, 35, peak.y), mat, 0, 8)
		for i in range(first, b.v.size()):
			var row := floori((i - first) / 9.0)
			var f := (i - first) % 9
			var a := TAU * f / 8.0
			var rough := sin(3 * a + peak.x)
			var rise := (b.v[i].y - 0.035) / (h * 0.001)
			b.v[i] += k.frame.basis * Vector3(3.34 * rise, 0, 0)
			if row == 2 or row == 3:
				b.v[i].y += 0.0041 * rough
			if row >= 3: b.c[i] = Color("ecf4fe")
			elif row == 2: b.c[i] = Color("8eacbf") if rough > 0 else Color("577689")
			else: b.c[i] = Color("344b65") if f % 2 == 0 else Color("546678")
	_mini_pine(k, mat, -15.2, -2, 29.6)
	_mini_pine(k, mat, -9.2, -11.45, 18.6)
	_mini_pine(k, mat, 18.56, 2.15, 21.6)

	var save := k.frame
	k.frame = save * Kit.put(4.31, 35, -5.1, -12)
	k.tint = MINI_WOOD
	for s: float in [-1.0, 1.0]:
		for t: float in [-1.0, 1.0]:
			k.box(Vector3(1.62, 17.51, 1.62), Kit.put(5.35 * s, 8.56, 4.63 * t, 0, -6 * t, 6 * s), mat, 0)
			k.box(Vector3(1.19, 17.97, 0.96), Kit.put(0, 9.41, (4.86 + 0.26 * s) * t, 0, 0, s * 37), mat, 0)
	k.tint = MINI_GOLD
	for t: float in [-1.0, 1.0]:
		k.sphere(0.76, Vector3(0, 9.41, 5.52 * t), mat, 4)
	k.tint = MINI_WOOD
	k.box(Vector3(16.73, 1.17, 15.18), Kit.put(0, 17.02, 0), mat, 0)
	k.tint = Color("b54231")
	k.box(Vector3(12.55, 10.56, 11.6), Kit.put(0, 22.4, 0), mat, 0)
	for i in 4:
		var d := 5.8 if i % 2 == 0 else 6.28
		_mini_window(k, mat, Kit.put(0, 0, 0, i * 90) * Kit.put(0, 23.37, -d), 9.89, 5.51)
	k.tint = MINI_SLATE
	k.lathe([[0, 27.15], [11.41, 27.15], [11.41, 28.64], [0, 36.37]],
		Kit.put(0, 0, 0, 45), mat, 0, 4)
	k.tint = MINI_WHITE
	k.lathe([[0, 28.14], [11.64, 28.7], [11.21, 29.95], [0, 37.51]],
		Kit.put(0, 0, 0, 45), mat, 0, 4)
	k.box(Vector3(16.82, 0.73, 15.42), Kit.put(0, 17.91, 0), mat, 0)
	k.tint = MINI_GOLD
	k.box(Vector3(0.56, 7.26, 0.56), Kit.put(0, 40.42, 0), mat, 0)
	k.tint = Color("d03b2a")
	k.extrude([[0, 40.45], [7.12, 42.62], [0, 44.06]], 0.45, Kit.HERE, mat, 0.12)
	k.frame = save


## Keep the shard profile, including its rolled lip and inner return.
## Three narrow beads of slip sit on the foot, neck and beneath the rim.
static func _vase(k: Kit, w: Dictionary, colour: Color, motif: int) -> void:
	var glaze := ShaderMaterial.new()
	glaze.shader = preload("res://shaders/house/vase_glaze.gdshader")
	glaze.set_shader_parameter(&"motif", motif)
	var height: float = w.out[-1][1]
	var scale := height / 0.168
	var sides := 36
	k.tint = colour
	k.lathe(PropWalls.profile(w), Kit.HERE, glaze, 0.0015, sides)
	var clay: Kit.Buf = k._bufs[glaze]
	var body := clay.v.size()
	# Each bead starts and ends just inside the glaze. The returned wall
	# remains continuous behind the shallow relief.
	for turn: Vector3 in [Vector3(0.007, 0.0342, 0.6), Vector3(0.135, 0.0264, -0.36),
			Vector3(0.163, 0.024611, 0.27778)]:
		var foot := turn.x < 0.010
		var bead := []
		for p: Vector2 in [Vector2(-1.0, -0.36), Vector2(-0.65, 0.54), Vector2(0, 0.82),
				Vector2(0.60, 0.53), Vector2(1.0, -0.32)]:
			var y := p.x * (0.00215 if foot else 0.00147)
			bead.append(Vector2(turn.y + turn.z * y + p.y * 0.001, turn.x + y) * scale)
		k.lathe(bead, Kit.HERE, glaze, 0, sides)
	var inside := false
	for j in range(0, clay.v.size(), sides + 1):
		if j == body: inside = false
		var y := clay.v[j].y
		if j > 0 and j < body and y < clay.v[j - 1].y - 0.000001: inside = true
		var tint := colour
		tint.a = 0.0 if inside else 1.0
		for i in sides + 1:
			clay.uv[j + i] = Vector2(float(i) / sides, y / height)
			clay.c[j + i] = tint


## A low turned chamberstick. The drip pan, recessed channel, moulded
## socket and well are a single brass turning around the original foot.
static func _candle(k: Kit, colour: Color) -> void:
	var brass := P.brass(k)
	k.lathe([[0, 0], [0.0446, 0], [0.046, 0.00032], [0.0469, 0.00107], [0.047, 0.00202],
		[0.04864, 0.00265], [0.0496835, 0.00398], [0.04954, 0.00523], [0.04861, 0.00658],
		[0.04735, 0.00696], [0.04548, 0.00571], [0.04355, 0.00498], [0.0264, 0.00536],
		[0.0241, 0.00584], [0.0222, 0.0074], [0.02092, 0.00761], [0.0203, 0.00848],
		[0.0209, 0.00954], [0.02041, 0.01047], [0.01828, 0.01151], [0.01523, 0.01676],
		[0.01546, 0.01848], [0.01705, 0.01986], [0.01708, 0.0211], [0.01612, 0.022],
		[0.01245, 0.022], [0.01162, 0.02109], [0.01162, 0.010], [0, 0.010]],
		Kit.HERE, brass, 0.0, 28)
	var cup: Kit.Buf = k._bufs[brass]
	for i in cup.v.size():
		var row := floori(i / 29.0)
		if row in [4, 11, 16, 21, 26, 27]: cup.c[i] = Color("a0876c")
		elif row in [7, 9, 17, 23, 24]: cup.c[i] = Color("fff3cb")

	# The cooled wax has pulled down around the wick. Sink the rim a
	# little at each pour and lean the normal into the scallops.
	var wax := P.m(k, &"plastic", colour)
	k.lathe([[0, 0.010], [0.0115, 0.010], [0.01146, 0.0221], [0.01125, 0.137],
		[0.01118, 0.147], [0.01105, 0.1507], [0.01044, 0.15165], [0.00906, 0.152],
		[0.0077, 0.15127], [0.00634, 0.14949], [0.00442, 0.14812], [0.0019, 0.14758],
		[0, 0.14751]], Kit.HERE, wax, 0.0, 24)
	var stick: Kit.Buf = k._bufs[wax]
	var phase := fmod(11.0 * colour.r + 17.0 * colour.b, TAU)
	for i in stick.v.size():
		var row := floori(i / 25.0)
		var a := TAU * (i % 25) / 24.0 + phase
		var weight := smoothstep(3, 6, row) * (1.0 - smoothstep(8, 11, row))
		var lip := 0.00092 * cos(3 * a) + 0.00042 * sin(5 * a + 0.2) - 0.00189
		var slope := -0.00276 * sin(3 * a) + 0.0021 * cos(5 * a + 0.2)
		stick.v[i].y += weight * lip
		var p := stick.v[i]
		var tangent := Vector3(p.z, 0, -p.x)
		var n := stick.n[i]
		stick.n[i] = (n - tangent * weight * slope * n.y / maxf(0.00001, tangent.length_squared())).normalized()
		if row in [0, 1, 2, 11, 12]: stick.c[i] = colour.darkened(0.17)
		elif row >= 5 and row <= 8: stick.c[i] = colour.lightened(0.11)
	# A narrow runnel with a full bead at its lower end. The roots
	# disappear into the low points of the uneven lip.
	for j in 3:
		var length: float = [0.029, 0.009, 0.0165][j]
		var pour := (2 * j + 1) * PI / 3.0
		var edge := 0.14919 + 0.00042 * sin(5 * pour + 0.2)
		var at := Kit.put(0, edge, 0, rad_to_deg(pour - phase))
		var fat := 0.84 if j == 1 else 1.0
		var bend := 0.00074 * sin(phase + 2.26 * j)
		k.tint = colour.lightened(0.044)
		k.tube([Vector3(0.00956, -0.00073, 0), Vector3(0.01047, -0.00103, 0),
			Vector3(0.01096, -0.00265, 0),
			Vector3(0.01104, -length * 0.52, bend), Vector3(0.01116, -length + 0.002, bend * 0.46),
			Vector3(0.01131, -length, 0), Vector3(0.01115, -length - 0.00108, 0),
			Vector3(0.01027, -length - 0.00174, 0)], [0.00037, 0.00115 * fat, 0.00122 * fat, 0.00087 * fat,
			0.00104 * fat, 0.00142 * fat, 0.00106 * fat, 0.00032 * fat], at, wax, false, 0, 8)

	# The final section retains the measured tip and lean of the old wick.
	var wick := stick.v.size()
	k.tint = Color("382a24")
	k.tube([Vector3(0, 0.1469, 0), Vector3(-0.00066, 0.1505, 0), Vector3(-0.00047, 0.153, 0),
		Vector3(0.00076, 0.1566, 0), Vector3(0.00093, 0.1583, 0), Vector3(0.001, 0.159, 0)],
		[0.00104, 0.00094, 0.00077, 0.00067, 0.00098, 0.00090], Kit.HERE, wax, false, 1, 7)
	for i in range(wick, stick.v.size()):
		var y := stick.v[i].y
		if y < 0.1501: stick.c[i] = Color("8c6443")
		elif y > 0.1581:
			var fleck := 0.5 + 0.5 * cos((i - wick) % 8 * TAU * 3.0 / 7.0)
			if i >= stick.v.size() - 8: fleck = 0.28
			stick.c[i] = Color("30221f").lerp(Color("a69b91"), fleck * 0.72)
			stick.v[i].y -= 0.00014 * (1.0 - fleck) * (1.0 - smoothstep(0.1591, 0.1593, y))


## The two side panels meet along a tucked, hand-stitched spine. Each
## row gives distance from centre, half width, belly and back in mm.
static func _toy_mouse(k: Kit, colour: Color) -> void:
	var cloth := P.m(k, &"terry", colour, 0.37)
	var rows := [Vector4(-31.6, 1.32, 11.9, 14.6), Vector4(-29.4, 5.0, 8, 17.4),
		Vector4(-26, 8.5, 5.8, 20.7), Vector4(-22, 11.5, 4.4, 24.0),
		Vector4(-17, 14.2, 3.2, 26.6), Vector4(-11, 16.6, 0.62, 28.6),
		Vector4(-5, 18.1, 0, 30.3), Vector4(2, 18.92, 0, 31.7),
		Vector4(8, 19, 0, 32.2), Vector4(14, 18.1, 0.21, 31.2),
		Vector4(20, 16.3, 1.28, 29.25), Vector4(25, 13.3, 2.42, 26.85),
		Vector4(29.5, 9.5, 4.6, 23), Vector4(32, 5.65, 7.25, 19.4),
		Vector4(33, 1.6, 10.4, 13.6)]
	var panel := func(u: float, v: float) -> Vector3:
		var row: Vector4 = rows[roundi(v * (rows.size() - 1))]
		var y := lerpf(row.z, row.w, 0.5 + 0.5 * cos(TAU * u))
		if u == 0.0 or u == 1.0: y -= 0.58
		return Vector3(row.y * sin(TAU * u), y, row.x) * 0.001
	k.sheet(20, rows.size() - 1, panel, Kit.HERE, cloth, Vector2(0.097, 0.073))
	var felt: Kit.Buf = k._bufs[cloth]
	for j in felt.v.size():
		var column := j % 21
		if column == 0 or column == 20: felt.c[j] = colour.darkened(0.26)
		elif column >= 7 and column <= 13: felt.c[j] = colour.lightened(0.43)
	# A few interrupted stitches across the tuck.
	k.tint = Color("e4cfb0")
	for j in range(2, 13):
		var row: Vector4 = rows[j]
		var h := row.w * 0.001
		var z := row.x * 0.001
		var rise := 0.0003 * (float(rows[j + 1].w) - float(rows[j - 1].w)) * 0.1
		k.tube([Vector3(-0.00146, h - 0.001 - rise, z - 0.00044),
			Vector3(-0.0009, h - 0.00024 - rise, z - 0.00034),
			Vector3(0.00085, h - 0.00024 + rise, z + 0.00034),
			Vector3(0.00146, h - 0.001 + rise, z + 0.00044)], 0.00029, Kit.HERE, cloth, false, 0, 4)
	for s: float in [-1.0, 1.0]:
		_mouse_ear(k, cloth, colour, s)
		_mouse_face(k, cloth, colour, s)
		for rear in [false, true]:
			var paw := Kit.put(s * (0.0138 if rear else 0.0112), 0.00364,
				0.016 if rear else -0.018, s * (14 if rear else -16))
			k.tint = Color("d89489")
			# Flatten the stuffed sole into a contact patch. Keep the
			# visible toes and the low samples of the carry hull together.
			var first := felt.v.size()
			k.sphere(Vector3(0.00455, 0.00531, 0.00665), paw, cloth, 8)
			for i in range(first, felt.v.size()):
				var pad := felt.v[i]
				pad.y = maxf(0.0, pad.y)
				felt.v[i] = pad
			k.tint = Color("97565a")
			for toe: float in [-0.0011, 0.0011]:
				var end := 1.0 if rear else -1.0
				k.tube([Vector3(toe, 0.00455, end * 0.0034), Vector3(toe, 0.0036, end * 0.00495),
					Vector3(toe, 0.00054, end * 0.00659)], [0.00016, 0.00029, 0.00014], paw, cloth, false, 0, 4)
	k.tint = Color("a94f56")
	k.sphere(Vector3(0.00255, 0.00212, 0.00218), Vector3(0, 0.0132, -0.03182), cloth, 10)
	# Retain the soft S bend and reach of the tail used by the carry hull.
	k.tint = Color("d5928b")
	k.sphere(Vector3(0.0032, 0.0031, 0.0038), Vector3(0.0002, 0.0116, 0.032), cloth, 8)
	var tail := [Vector3(0, 0.0104, 0.032), Vector3(0.0108, 0.0041, 0.044),
		Vector3(0.014, 0.0026, 0.055), Vector3(0.003, 0.0021, 0.069),
		Vector3(-0.008, 0.002, 0.085), Vector3(-0.0024, 0.0021, 0.098),
		Vector3(0.012, 0.003, 0.110)]
	var start := felt.v.size()
	k.tube(tail, [0.00224, 0.00204, 0.00189, 0.0018, 0.00174, 0.0017, 0.00161], Kit.HERE, cloth, true, 2, 6)
	for i in range(start, felt.v.size()):
		var t := (i - start) / 7.0
		var twist := 0.5 + 0.5 * cos(TAU * (t * 0.35 + ((i - start) % 7) / 6.0))
		felt.c[i] = Color("c4787e").lerp(Color("edb3a5"), twist)


static func _mouse_ear(k: Kit, cloth: Material, colour: Color, s: float) -> void:
	var felt: Kit.Buf = k._bufs[cloth]
	var start := felt.v.size()
	var pink := Color("ce777b")
	var rows := [pink, pink, Color("e79491"), Color("f2b7a7"), colour.lightened(0.36),
		colour.lightened(0.14), colour, colour, colour]
	# Turn the soft rim outward. The rear folds tuck into the head.
	var mount := Kit.put(s * 0.01205, 0.0301, -0.0177, -23 * s, 96 + 4 * s)
	k.lathe([[0, -0.00026], [0.00336, -0.00055], [0.0056, -0.00129], [0.0065, -0.00229],
		[0.00755, -0.00246], [0.0089, -0.0011], [0.0088, 0.00075],
		[0.0068, 0.00193], [0, 0.00236]], mount, cloth, 0.0, 16)
	# Cut the pink fronts from flat fabric and pinch the roots inward
	# under the stuffing. Radial mapping puckers at the centre of the cup.
	var local := mount.inverse()
	for i in range(start, felt.v.size()):
		var p := local * felt.v[i]
		var fold := maxf(0.0, p.z - 0.001)
		felt.uv[i] = Vector2(p.x, p.z)
		felt.c[i] = rows[floori((i - start) / 17.0)]
		felt.v[i] = mount * (p + Vector3(-s * 0.51, 0.08, 0.16) * fold)


static func _mouse_face(k: Kit, cloth: Material, colour: Color, s: float) -> void:
	k.tint = colour.lightened(0.61)
	k.sphere(Vector3(0.00394, 0.004, 0.00385), Vector3(s * 0.00316, 0.01142, -0.02819), cloth, 10)
	var eye := Vector3(s * 0.00852, 0.01928, -0.02366)
	k.sphere(0.00212, eye, P.m(k, &"gloss", Color("261d21")), 10)
	k.sphere(0.00051, eye + Vector3(0.00068 * s, 0.00110, -0.00152), P.m(k, &"gloss", Color("f3e6ce")), 6)
	k.tint = Color("633d42")
	k.tube([Vector3(0, 0.0128, -0.0323), Vector3(s * 0.00066, 0.01049, -0.03096),
		Vector3(s * 0.00219, 0.00989, -0.03166), Vector3(s * 0.0037, 0.01067, -0.03154)],
		0.00026, Kit.HERE, cloth, false, 0, 5)
	for j in 3:
		var a := float(j - 1)
		k.tint = Color("51414a")
		k.tube([Vector3(s * 0.0056, 0.01157 + 0.00094 * a, -0.030),
			Vector3(s * 0.0109, 0.0118 + 0.00188 * a, -0.03118),
			Vector3(s * (0.0181 - 0.0014 * a * a), 0.01074 + 0.00446 * a, -0.02918)],
			[0.00038, 0.00025, 0.00008], Kit.HERE, cloth, false, 0, 4)


## Two injection-moulded cages, clipped together around a loose jingle.
## The centre of the joining bead and the two poles define the roll.
static func _bell_ball(k: Kit, colour: Color) -> void:
	var centre := Kit.put(0, 0.021, 0)
	var plastic := P.m(k, &"plastic", colour)
	k.lathe([[0.01844, -0.00285], [0.0204, -0.00285], [0.02092, -0.00223], [0.021, -0.00044],
		[0.02064, 0], [0.021, 0.00044], [0.02092, 0.00223], [0.0204, 0.00285],
		[0.01844, 0.00285], [0.01844, -0.00285]], centre, plastic, 0.0, 28)
	var shell: Kit.Buf = k._bufs[plastic]
	for i in shell.v.size():
		var row := floori(i / 29.0)
		if row == 4: shell.c[i] = colour.darkened(0.45)
		elif row >= 2 and row <= 6: shell.c[i] = Color("ffcc69")
	# Round the visible edges of the ribs. The slot mouths flare slightly,
	# then narrow at the hub. Room light can pass right through both walls.
	var lip := [Vector2(-1, -0.42), Vector2(-0.86, 0), Vector2(0, 0), Vector2(0.86, 0),
		Vector2(1, -0.42), Vector2(1, -1.88), Vector2(0, -1.88),
		Vector2(-1, -1.88), Vector2(-1, -0.42)]
	var rib := func(u: float, v: float) -> Vector3:
		var q: Vector2 = lip[roundi(u * 8)]
		var lat := lerpf(0.095, 1.124, v)
		var turn := q.x * (0.335 - 0.111 * sin(PI * v)) + 0.162 * v
		var r := (21.0 + q.y) * 0.001
		# Rebate both ends into the wall so the ribs do not poke through
		# the back of the bead or the inside of the cap.
		if v == 0.0 or v == 1.0: r = 0.02044 + 0.00052 * q.y
		return Vector3(cos(turn) * cos(lat), sin(lat), sin(turn) * cos(lat)) * r
	for side: float in [-1.0, 1.0]:
		var mount := centre * Transform3D(Basis.from_scale(Vector3(1, side, 1)), Vector3.ZERO)
		k.tint = colour if side > 0 else colour.lerp(Color("c33e31"), 0.52)
		k.lathe([[0, 0.01872], [0.0077, 0.01716], [0.01118, 0.01574],
			[0.01125, 0.01764], [0.0092, 0.01887], [0.005, 0.02035], [0, 0.021]],
			mount, plastic, 0.0, 24)
		var first := shell.v.size()
		for i in 7:
			var yaw := (i + (0.5 if side < 0 else 0.0)) * 360.0 / 7.0
			k.sheet(8, 6, rib, mount * Kit.put(0, 0, 0, yaw), plastic, Vector2(0.021, 0.024))
		for i in range(first, shell.v.size()):
			if (i - first) % 9 in [5, 6, 7]: shell.c[i] = k.tint.darkened(0.4)
	var bell := Kit.put(0, 0.01381, 0, 12, 0, 29)
	var bronze := P.m(k, &"brass", Color("ffec96"))
	k.lathe([[0, -0.0116], [0.004, -0.01095], [0.008, -0.00864], [0.0106, -0.0048],
		[0.0113, -0.00143], [0.01181, -0.0007], [0.0111, 0], [0.01181, 0.0007],
		[0.0113, 0.0013], [0.0106, 0.0048], [0.008, 0.0086], [0.004, 0.01095], [0, 0.0116]],
		bell, bronze, 0.0, 16)
	var metal: Kit.Buf = k._bufs[bronze]
	for i in range(6 * 17, 7 * 17): metal.c[i] = Color("7a3a20")
	var loop := []
	for j in 9:
		var a := j * PI / 8.0
		loop.append(Vector3(0.0028 * cos(a), 0.01074 + 0.00327 * sin(a), 0))
	k.tube(loop, 0.00079, bell, bronze, false, 0, 5)
	k.tint = Color("45281a")
	for i in 4:
		var eye := bell * Kit.put(0, 0, 0, i * 90) * Kit.put(0, 0.0055, 0.01, 0, -28)
		k.sphere(Vector3(0.00145, 0.00145, 0.00062), eye, bronze, 6)


## A continuous three-ply cord. A sewn binding at +X hides its return.
static func _hair_tie(k: Kit, colour: Color) -> void:
	var cotton := Mats.of(&"cotton", Color.WHITE, 0.52)
	var thread := [colour, colour.lightened(0.32), colour.lightened(0.12)]
	for i in 3:
		k.tint = thread[i]
		var strand := []
		for j in 65:
			var a := TAU * j / 64.0
			var twist := 8.0 * a + TAU * i / 3.0
			var pinch := 1.0 - 0.2 * smoothstep(0.978, 1.0, cos(a))
			var spread := 0.00118 * cos(twist) * pinch
			strand.append(Vector3((0.02 + spread) * cos(a), 0.003 + 0.00113 * sin(twist) * pinch,
				(0.018 + spread) * sin(a)))
		k.tube(strand, 0.00131, Kit.HERE, cotton, false, 0, 6)
	k.tint = colour.lightened(0.16)
	var yarn: Kit.Buf = k._bufs[cotton]
	var first := yarn.v.size()
	k.lathe([[0.00168, -0.00333], [0.00251, -0.00333], [0.00269, -0.00289],
		[0.00251, -0.00254], [0.00255, -0.00216], [0.00255, 0.00216],
		[0.00251, 0.00254], [0.00269, 0.00289], [0.00251, 0.00333],
		[0.00168, 0.00333], [0.00168, -0.00333]], Kit.put(0.0199, 0.003, 0, 0, 90), cotton, 0.0, 10)
	for i in range(first, yarn.v.size()):
		if floori((i - first) / 11.0) in [2, 7]: yarn.c[i] = Color("deacc6")


## Five turns of enamelled wire. Wind the ends flat so the bottom
## turn has a bearing arc. Each cut end is inside a pressed ferrule.
static func _toy_spring(k: Kit, colour: Color) -> void:
	var wire := []
	for i in 141:
		var turns := i / 28.0
		var a := turns * TAU
		var edge := minf(turns, 5.0 - turns)
		var rise := 0.00492 * clampf((edge - 0.56) / 0.44, 0.0, 1.0)
		rise += 0.01018 * maxf(0, edge - 1.0) / 1.5
		var h := rise if turns <= 2.5 else 0.0302 - rise
		wire.append(Vector3(0.02036 * cos(a), 0.00304 + h, 0.01827 * sin(a)))
	var enamel := P.m(k, &"gloss", colour)
	k.tube(wire, 0.00216, Kit.HERE, enamel, false, 0, 8)
	var coil: Kit.Buf = k._bufs[enamel]
	for i in coil.v.size():
		var s := clampf((coil.v[i].y - 0.002) / 0.032, 0.0, 1.0)
		coil.c[i] = colour.lerp(Color("9770c7"), 0.35 * s)
	for end in [0, 140]:
		var sign_ := 1.0 if end == 0 else -1.0
		var ferrule := Kit.put(0, 0, 0, -7.1 * sign_, 90 * sign_)
		ferrule.origin = wire[end]
		k.tint = colour.lightened(0.25)
		var start := coil.v.size()
		k.lathe([[0, -0.00171], [0.00152, -0.00158], [0.00223, -0.00082],
			[0.0023, 0.00064], [0.00223, 0.00101], [0.0023, 0.0014],
			[0.0023, 0.00218], [0.00205, 0.00258]], ferrule, enamel, 0.0, 10)
		for i in range(start, coil.v.size()):
			if floori((i - start) / 11.0) == 4: coil.c[i] = Color("ecbd88")


## PropLooks passes a fresh Kit for a loose item. Keep its original
## envelope before the smaller hall sizes and convex hull are derived.
static func _toy_fit(k: Kit, low: Vector3, size: Vector3) -> void:
	var first: Kit.Buf = k._bufs.values()[0]
	var box := AABB(first.v[0], Vector3.ZERO)
	for b: Kit.Buf in k._bufs.values():
		for p: Vector3 in b.v: box = box.expand(p)
	var gain := size / box.size
	var move := Transform3D(Basis.from_scale(gain), low - box.position * gain)
	for b: Kit.Buf in k._bufs.values():
		b.v = move * b.v
		for j in b.n.size(): b.n[j] = (b.n[j] / gain).normalized()


## All five covers are printed upright, with their spines at -x and
## the top line of the title at -z. Retain the old 0.7 degree skew and
## support planes of the paper stack, including both sizes in the hall.
static func _periodical(k: Kit, o: Dictionary) -> void:
	var s: Vector3 = o.size if o.get("size") is Vector3 else Vector3(0.21, 0.007, 0.28)
	var id: int = {"winter": 0, "garden": 1, "news": 2, "spring": 3, "walk": 4}.get(o.get("edition", ""), 0)
	var spine: Color = o.get("color", Color(["233c52", "245341", "c9bda1", "cb694f", "c38a36"][id]))
	var paper := P.m(k, &"paper", spine)
	var ink := ShaderMaterial.new()
	ink.shader = preload("res://shaders/house/periodical.gdshader")
	ink.set_shader_parameter(&"product", id)
	var u := [0.0, 0.011, 0.025, 0.047, 0.77, 0.915, 1.0]
	var v := [0.0, 0.092, 0.32, 0.73, 0.915, 1.0]
	if id == 2: v = [0.0, 0.095, 0.29, 0.47, 0.509, 0.527, 0.57, 0.78, 0.94, 1.0]
	if id == 4:
		u[-2] = 1.0 - 0.024 / s.x
		v[-2] = 1.0 - 0.024 / s.z
	var cols := u.size() - 1
	var rows := v.size() - 1
	var coords := PackedVector2Array()
	for z: float in v:
		for x: float in u: coords.append(Vector2(x, z))
	if id == 4: coords[-1] = coords[-2].lerp(coords[-cols - 2], 0.5)
	# Run the cross-sections closer together at the crease and hinge.
	var cover := func(x: float, z: float) -> Vector3:
		var uv := coords[roundi(x * cols) + roundi(z * rows) * (cols + 1)]
		return _folio(s, id, uv)
	k.tint = Color.WHITE
	k._grid(cols, rows, cover, k.frame, ink, Vector2.ZERO, Vector2.ONE, false)
	var print_face: Kit.Buf = k._bufs[ink]
	print_face.uv = coords
	k.tint = spine
	k.quad(_folio_base(s, 0, 0), _folio_base(s, 0, 1), _folio_base(s, 1, 1), _folio_base(s, 1, 0), paper)
	for edge in 4:
		_page_edges(k, paper, s, id, spine, edge, u if edge % 2 == 0 else v)
	if id != 2: _binding(k, paper, s, id)
	if id == 4: _turn_down(k, paper, s, id, Vector2(u[-2], v[-2]))


static func _folio_base(s: Vector3, u: float, v: float) -> Vector3:
	var p := Vector3((u - 0.5) * s.x, 0.01 * s.y, (v - 0.5) * s.z)
	return Vector3.RIGHT * 0.002 + p.rotated(Vector3.UP, deg_to_rad(0.7))


static func _folio(s: Vector3, id: int, uv: Vector2) -> Vector3:
	var u := uv.x
	var v := uv.y
	var p := _folio_base(s, u, v)
	p.y = s.y * 0.94 + 0.00045
	var toe := smoothstep(0.77, 1.0, u)
	var curl := toe * smoothstep(0.73, 1.0, v)
	if id == 2:
		# The pressed area under the glasses is 6.6 mm high. A faint
		# second fold crosses it and the uncut outer fold springs back.
		var press := smoothstep(0, 0.047, u) * (1.0 - smoothstep(0.78, 1.0, v))
		var crease := maxf(1.0 - absf(v - 0.509) * 26.0, 0.0)
		crease *= 0.08 + 0.92 * smoothstep(0.56, 1.0, absf(2.0 * u - 1.0))
		p.y -= 0.00043 * press + 0.00056 * crease + 0.00041 * curl
		p.x -= toe * (0.0018 + v * 0.0024 + 0.00055 * cos(v * 13.0))
		p.z -= smoothstep(0.78, 1.0, v) * (0.0037 + u * 0.0018)
	else:
		var hinge := maxf(1.0 - absf(u - 0.025) * 71.0, 0.0)
		p.y -= 0.00048 * (1.0 - smoothstep(0, 0.011, u)) + 0.00034 * hinge
		# The corner rises off the curled leaf below, without lifting
		# the centre or intruding into the next issue on the shelf.
		if id == 4:
			p.y -= curl * 0.00085
		else:
			p.y -= 0.00084 * sin(curl * PI) + 0.00011 * curl
		p.x -= curl * (0.0004 if id == 4 else 0.0011)
		p.z -= curl * 0.0012
	return p


## One continuous edge per side. Narrow, recessed lines separate the
## signatures. The newspaper's two halves are more loosely registered.
static func _page_edges(k: Kit, paper: Material, s: Vector3, id: int, spine: Color, edge: int, axis: Array) -> void:
	var levels := [0.0, 0.041, 0.069, 0.254, 0.278, 0.311, 0.50, 0.532, 0.57, 0.79, 0.816, 0.855, 0.947, 0.974, 1.0]
	var shifts := [0.0, 0.0, 0.42, 0.23, 0.56, 0.16, 0.28, 0.67, 0.33, 0.24, 0.53, 0.27, 0.31, 0.0, 0.0]
	var folds := [0.0, 0.52, 0.68, 0.99, 1.0, 0.98, 0.45, 0.23, 0.54, 0.93, 0.91, 0.86, 0.51, 0.37, 0.0]
	var leaf := Color("e2d5b9") if id == 2 else Color("efe6d5")
	var cols := axis.size() - 1
	var rows := levels.size() - 1
	var body: Kit.Buf = k._bufs[paper]
	var start := body.v.size()
	var side := func(x: float, y: float) -> Vector3:
		var col := roundi(x * cols)
		var row := roundi(y * rows)
		var along: float = axis[col if edge < 2 else cols - col]
		var uv := Vector2(along, 0)
		match edge:
			1: uv = Vector2(1, along)
			2: uv = Vector2(along, 1)
			3: uv = Vector2(0, along)
		var t: float = levels[row]
		var low := _folio_base(s, uv.x, uv.y)
		var high := _folio(s, id, uv)
		var p := low.lerp(high, t)
		if id == 2:
			var overlap := smoothstep(0.49, 0.578, t)
			p.x = lerpf(low.x, high.x, overlap)
			p.z = lerpf(low.z, high.z, overlap)
		var gap := float(shifts[row]) * (0.0018 if id == 2 else 0.00092)
		var skew := 1.0 + 0.33 * sin(row * 1.12 + uv.y * 2.46 + uv.x + id)
		p.x -= gap * skew * uv.x
		p.z += gap * skew * (1.0 - 2.0 * uv.y)
		# A single stitched spine, or two folded sections with a
		# narrow recess between them and a pinch at the cross-fold.
		if uv.x == 0.0:
			var depth := sqrt(4.0 * t * (1.0 - t))
			if id == 2:
				var pinch := 1.0 - smoothstep(0.0, 0.057, absf(uv.y - 0.509))
				depth = float(folds[row]) * (1.0 - 0.17 * pinch)
			p.x -= (0.002 - 0.0003 * sin(deg_to_rad(0.7))) * depth
		return p
	k._grid(cols, rows, side, k.frame, paper, Vector2.ZERO, Vector2(s.z if edge % 2 else s.x, s.y), false)
	for j in rows + 1:
		var c := leaf
		if edge == 3 and id == 2:
			c = leaf.lightened(0.14) if j > 7 else leaf
			if j == 6 or j == 7: c = spine.darkened(0.31)
		elif j in [0, 1, 13, 14] or edge == 3:
			c = spine
		elif j in [4, 7, 10]:
			c = leaf.darkened(0.39 if j == 7 else 0.23)
		elif j in [2, 8, 12]:
			c = leaf.darkened(0.094)
		for i in cols + 1:
			var wear := 0.0
			if i == 0 or i == cols: wear = 0.12 if edge == 3 else 0.04
			body.c[start + j * (cols + 1) + i] = c.lightened(wear)


## Staple ends disappear back through the fold. A light upper facet
## catches the eye on the otherwise dark edge, even at table height.
static func _binding(k: Kit, paper: Material, s: Vector3, id: int) -> void:
	var body: Kit.Buf = k._bufs[paper]
	var first := body.v.size()
	for mid: float in [0.24, 0.76]:
		var wire := []
		for q: Vector2 in [Vector2(-0.0067, 0.00155), Vector2(-0.0062, 0.00210),
				Vector2(0.0062, 0.00210), Vector2(0.0067, 0.00155)]:
			var v := mid + q.x / s.z
			var p := _folio_base(s, 0, v).lerp(_folio(s, id, Vector2(0, v)), 0.5)
			wire.append(p - Vector3.RIGHT * q.y)
		k.tube(wire, 0.00019, Kit.HERE, paper, false, 0, 5)
	for i in range(first, body.v.size()):
		body.c[i] = Color("736f67").lerp(Color("e4e0cf"), 0.5 + 0.5 * body.n[i].y)


## The exposed page and turned-down corner share a single diagonal.
static func _turn_down(k: Kit, paper: Material, s: Vector3, id: int, corner: Vector2) -> void:
	var a := _folio(s, id, Vector2(1, corner.y))
	var b := _folio(s, id, Vector2(corner.x, 1))
	var mid := _folio(s, id, corner.lerp(Vector2.ONE, 0.5))
	var tip := _folio(s, id, corner) + Vector3.UP * 0.00022
	k.tint = Color("ebdcc0")
	k.quad(_folio(s, id, Vector2.ONE), b, mid, a, paper)
	k.tint = Color("f7eddc")
	k.quad(tip, a, mid, b, paper)
	# A couple of the lines printed on the inside now face outwards.
	k.tint = Color("938779")
	for i in 3:
		var t := 0.12 + 0.14 * i
		var start := tip.lerp(b, t).lerp(a, 0.10) + Vector3.UP * 0.00004
		var end := tip.lerp(b, t).lerp(a, 0.36) + Vector3.UP * 0.00004
		var down := tip.direction_to(b) * 0.00037
		k.quad(start, end, end + down, start + down, paper)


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


## Product order is shared by the paper labels and the grain material.
const JAR_CONTENTS := ["flour", "sugar", "rice", "oats", "pasta", "coffee", "tea", "salt",
	"beans", "lentils", "nuts", "corn", "soda crystals", "buttons", "shells"]
const JAR_TINT := ["f0dfc1", "f5ede0", "ecdaba", "d7ae76", "ebb848", "693d28", "675631", "eee6d8",
	"944730", "db803b", "ba804e", "e8a630", "d2e3e6", "a18a76", "e8cdb0"]


## Work in mm inside the original shell. The glaze and paper belong to
## the vessel. Everything on the other side of the glass uses fill alone.
static func _preserve(k: Kit, fill: Kit, w: Dictionary, s: float, id: int) -> void:
	var at := Transform3D(Basis.from_scale(Vector3.ONE * (0.001 * s)), Vector3.ZERO)
	k.lathe(PropWalls.profile(w), Kit.HERE, "glass", 0.0015, 32)
	k.lathe([[39.91, 126.0], [41.1, 126.8], [41.35, 128.7], [39.91, 129.6]], at, "glass", 0.0, 32)
	_jar_lid(k, at, id)
	if id <= 12:
		var ink := ShaderMaterial.new()
		ink.shader = preload("res://shaders/house/preserve.gdshader")
		ink.set_shader_parameter(&"product", id)
		# These angles land on the glass facets. The four larger jars
		# on the open shelf are progressively rotated towards the right.
		var pantry := id in [8, 9, 10, 11]
		var yaw := 0.0 if id == 12 else PI
		if pantry: yaw -= (id - 8) * PI / 16.0
		var arc := 6 if pantry else 8
		var height := 30.0 if pantry else (44.0 if id == 12 else 40.0)
		var wrap := func(u: float, v: float) -> Vector3:
			var a := yaw + (u - 0.5) * arc * PI / 16.0
			# The paper sits proud of the facets, within the original box.
			return Vector3(48.25 * sin(a), 55.0 + (0.5 - v) * height, clampf(48.25 * cos(a), -48.0, 48.0))
		k._grid(arc * 2, 1, wrap, k.frame * at, ink, Vector2.ZERO, Vector2.ONE, false)
	_jar_fill(fill, at, id)


## Two turned rebates, one stained around the grip, the other a fine
## dark pinstripe on the crown. The bearing and top match w.keep.
static func _jar_lid(k: Kit, at: Transform3D, id: int) -> void:
	var birch := P.m(k, &"birch")
	var trim := Color(["486678", "ad653e", "6d8258", "c99343"][id % 4])
	if id >= 12: trim = Color("5c8287") if id < 14 else Color("bd7761")
	var start := (k._bufs[birch] as Kit.Buf).v.size() if k._bufs.has(birch) else 0
	k.lathe([[0, 132], [43.75, 132], [45, 134], [45, 136.8], [44.46, 137.4],
		[44.46, 139.25], [45, 139.85], [45, 149.3], [44.4, 150.9], [42, 153]], at, birch, 0.0, 28)
	k.lathe([[42, 153], [37.4, 153], [36.75, 152.45], [36, 152.45], [35.35, 153], [0, 153]], at, birch, 0.0, 28)
	var b: Kit.Buf = k._bufs[birch]
	for i in range(start, b.v.size()):
		var row := (i - start) / 29
		if row in [4, 5]: b.c[i] = trim
		elif row in [12, 13]: b.c[i] = Color("8c5c38")
		if row >= 10:
			var p := b.v[i]
			b.uv[i] = Vector2(p.x, p.z) * 1.72 + Vector2(0.14 * id, 0.42)
		else:
			# Use the same physical grain scale on all jar sizes.
			b.uv[i] = b.uv[i] * at.basis.x.length() * 1.72
	k.tint = Color.WHITE


## Each batch has a slightly different depth and slope. The same
## height function seats the individual pieces against the grain bed.
static func _mound(p: Vector2, id: int) -> float:
	var plane := 82.0 + 4.0 * sin(1.7 * id) + p.dot(Vector2.from_angle(id * 2.13)) * 0.094
	var wave := sin(0.117 * p.x - id) * cos(0.112 * p.y + id * 0.47)
	return plane + 4.3 * (1.0 - p.length_squared() / 1936.0) + wave * (0.68 if id < 2 else 1.5)


static func _jar_fill(fill: Kit, at: Transform3D, id: int) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/house/grains.gdshader")
	mat.set_shader_parameter(&"product", id)
	var colour := Color(JAR_TINT[id])
	# Leave space for a partial layer of real pieces under the glass.
	var r: float = [44.1, 44.1, 43.05, 43.05, 40.9, 41.8, 42.8, 44.1,
		41.5, 42.75, 40.8, 41.6, 42.25, 39.8, 39.65][id]
	var shoulder := 0.65 + (44.1 - r) * 0.48
	var crest := r - shoulder
	fill.tint = colour
	fill.lathe([[0, 4.4], [r - 0.4, 6.4], [r, 9], [r, 80 - shoulder], [crest, 82]], at, mat, 0.0, 24)
	fill.tint = Color(colour, 0.75)
	fill.lathe([[crest, 82], [r * 0.74, 84], [r * 0.4, 85.6], [0, 86.3]], at, mat, 0.0, 24)
	# UVs run around the sides, then straight across the cut surface.
	# Duplicate the crest ring at the UV break to keep the two separate.
	var b: Kit.Buf = fill._bufs[mat]
	var unit := at.basis.x.length()
	for i in b.v.size():
		var p := b.v[i] / unit
		var xz := Vector2(p.x, p.z)
		if p.y > 70.0:
			var a := xz.angle()
			var rim := (sin(7.0 * a + id) + cos(11.0 * a - id)) * 0.135 * (44.1 - r)
			xz *= 1.0 + rim * xz.length() / (r * r)
			p.x = xz.x
			p.z = xz.y
		if i >= 125:
			p.y = _mound(xz, id)
			var dx := _mound(xz + Vector2.RIGHT, id) - _mound(xz + Vector2.LEFT, id)
			var dz := _mound(xz + Vector2.DOWN, id) - _mound(xz + Vector2.UP, id)
			b.n[i] = Vector3(-dx, 2.0, -dz).normalized()
			b.uv[i] = Vector2.ONE * 0.5 + xz / 88.0
		else:
			if p.y > 70.0: p.y += _mound(xz, id) - 82.0
			b.uv[i] = Vector2((i % 25) / 24.0, clampf((p.y - 6.0) / (_mound(xz, id) - 6.0), 0.0, 1.0))
		b.v[i] = p * unit
	var rng := RandomNumberGenerator.new()
	rng.seed = 4207 + id
	if id >= 13:
		_keepsakes(fill, at, mat, id, rng, r)
	else:
		_kernels(fill, at, mat, id, colour, rng, r)
	fill.tint = Color.WHITE


## At the wall, each piece turns against the packed grains at its own
## angle. Keep the deep end of the tubes and the underside of the
## kernels inside the pile. The slight lean is visible from the side.
static func _kernels(fill: Kit, at: Transform3D, mat: Material, id: int, colour: Color,
		rng: RandomNumberGenerator, r: float) -> void:
	if id == 0: return
	var size: Vector3 = [Vector3.ZERO, Vector3(1.5, 1.3, 1.2), Vector3(1.25, 1.5, 3.9),
		Vector3(2.8, 1.4, 4.3), Vector3(3, 7.5, 3), Vector3(4.1, 2.9, 5.8),
		Vector3(1.7, 2.5, 5.5), Vector3(1.2, 1.6, 1.6), Vector3(3.9, 3.5, 6.1),
		Vector3(3.5, 1.5, 3.4), Vector3(5.6, 4.8, 7.9), Vector3(3.9, 3.1, 5.0),
		Vector3(2.1, 3.6, 3.5)][id]
	var count: int = [0, 14, 23, 21, 10, 20, 24, 13, 17, 26, 13, 19, 19][id]
	var wall: int = [0, 0, 19, 22, 11, 16, 28, 0, 20, 25, 19, 21, 20][id]
	var scatter := minf(42.0 - size[size.max_axis_index()], r - 3.0)
	var b: Kit.Buf = fill._bufs[mat]
	for i in count + wall:
		var first := b.v.size()
		var a := i * 2.39996 + rng.randf_range(-0.09, 0.09)
		var here: Transform3D
		if i < count:
			var p := Vector2.from_angle(a) * sqrt((i + 0.43) / count) * scatter
			var centre := _mound(p, id) - 0.20
			here = at * Kit.put(p.x, centre, p.y, rng.randf() * 360, rng.randf_range(-16, 16), rng.randf_range(-9, 9))
		else:
			# Bias the relief towards the exposed side, above and below the print.
			var yaw := 180.0 if id != 12 else 0.0
			if id in [8, 9, 10, 11]: yaw -= (id - 8) * 11.25
			var turn := rad_to_deg(wrapf(a, -PI, PI)) * 0.58
			var h: float
			if absf(turn) < 42.0:
				h = rng.randf_range(16.5, 31.0) if i % 2 else rng.randf_range(74, 78)
			else:
				h = lerpf(16.5, 75.0, fposmod(i * 0.2762, 1.0))
			var peak := _mound(Vector2.from_angle(PI * 0.5 - deg_to_rad(yaw + turn)) * r, id)
			h = minf(h, peak - 3.75)
			here = at * Kit.put(0, h, 0, yaw + turn) * Kit.put(0, 0, r - 0.15, 0, rng.randf_range(79, 101))
			here *= Kit.put(0, 0, 0, rng.randf() * 360.0)
		var grain := here * Transform3D(Basis.from_scale(size * rng.randf_range(0.82, 1.13)), Vector3.ZERO)
		var hue := colour.darkened(rng.randf_range(0.0, 0.16)).lightened(rng.randf_range(0.0, 0.11))
		fill.tint = Color(hue, 0.25)
		if id == 4:
			# Short tubes of pasta, showing the open end above the pile.
			var tube := here * Kit.put(0, -0.9, 0, 0, rng.randf_range(55, 78))
			fill.lathe([[3, -6.0], [3, 7.5], [1.86, 7.5]], tube, mat, 0.0, 7)
			fill.tint = Color(hue.darkened(0.54), 0.25)
			fill.lathe([[1.86, 7.5], [1.86, -5.0]], tube, mat, 0.0, 7)
		elif id in [1, 7, 11, 12]:
			fill.lathe([[0.95, -0.8], [1, 0.42], [0.66, 1], [0, 1]], grain, mat, 0.0, 4)
		elif id == 6:
			# Rolled, broken leaves.
			fill.sheet(2, 2, func(u: float, v: float) -> Vector3:
				return Vector3((u * 2.0 - 1.0) * (0.41 + sin(PI * v)), 0.53 * u + 0.39 * sin(PI * v) - v, 2.0 * v - 1.0),
				grain, mat)
		else:
			fill.lathe([[1, -0.64], [0.86, 0.45], [0, 1]], grain, mat, 0.0, 6)
			if id == 5 or id == 8:
				# A dark crease in roasted coffee, an ivory eye on kidney beans.
				fill.tint = Color(Color("382017") if id == 5 else Color("f5d597"), 0.25)
				var length := 0.73 if id == 5 else 0.32
				fill.sheet(1, 4, func(u: float, v: float) -> Vector3:
					var z := length * (2.0 * v - 1.0)
					var x := 0.12 * (u * 2.0 - 1.0) + 0.075 * sin(TAU * v)
					return Vector3(x, 1.016 - maxf(absf(x) + absf(z) * 0.57735, absf(z) * 1.1547) * 0.6395, z),
					grain, mat)
		if i >= count: _under_glass(b, first, at.basis.x.length())


## Move the whole piece inward to clear the narrowest facet of the
## 44.5 mm inner wall. Its tilt and shading stay intact.
static func _under_glass(b: Kit.Buf, first: int, unit: float) -> void:
	var outer := 0.0
	var centre := Vector2.ZERO
	for i in range(first, b.v.size()):
		var xz := Vector2(b.v[i].x, b.v[i].z)
		outer = maxf(outer, xz.length_squared())
		centre += xz
	var inset := sqrt(outer) - 44.06 * unit
	if inset <= 0.0: return
	var shift := centre.normalized() * inset * 1.055
	for i in range(first, b.v.size()):
		b.v[i] -= Vector3(shift.x, 0, shift.y)


## Keep a layer of real, overlapping pieces against the glass for parallax.
## The gap at the back is filled by the same patterned bed as the top.
static func _keepsakes(fill: Kit, at: Transform3D, mat: Material, id: int, rng: RandomNumberGenerator, r: float) -> void:
	var buttons := id == 13
	var count := 45 if buttons else 38
	var top := 12 if buttons else 10
	var b: Kit.Buf = fill._bufs[mat]
	for i in count:
		var first := b.v.size()
		var turn := i * 137.508 + rng.randf_range(-4, 4)
		var size := rng.randf_range(0.81, 1.11)
		var place: Transform3D
		if i < top:
			var p := Vector2.from_angle(deg_to_rad(turn)) * sqrt((i + 0.5) / top) * 32.0
			var lift := rng.randf_range(-0.35, 0.70) if buttons else 0.68
			place = Kit.put(p.x, _mound(p, id) + lift, p.y, turn, rng.randf_range(-13, 13))
		else:
			var peak := _mound(Vector2.from_angle(PI * 0.5 - deg_to_rad(turn)) * r, id)
			var t := fposmod(i * 0.2762 + rng.randf_range(-0.03, 0.03), 1.0)
			var h := lerpf(18.8, peak - 2.5, t)
			var d := r + rng.randf_range(0.37, 1.25)
			place = Kit.put(0, h, 0, turn) * Kit.put(0, 0, d, 0, rng.randf_range(72, 108))
		place = at * place * Kit.put(0, 0, 0, rng.randf() * 360.0)
		if buttons:
			var c := Color(["5c8287", "a06946", "e2c49c", "849883", "eddabb", "a34832"][rng.randi_range(0, 5)])
			fill.tint = Color(c, 0.5)
			_sewing_button(fill, place, mat, size)
		else:
			fill.tint = Color(Color("c08266").lerp(Color("fff0cf"), rng.randf()), 0.25)
			_scallop(fill, place, mat, size)
		_under_glass(b, first, at.basis.x.length())


static func _sewing_button(fill: Kit, at: Transform3D, mat: Material, size: float) -> void:
	var b: Kit.Buf = fill._bufs[mat]
	var first := b.v.size()
	var radius := size * 7.6
	fill.lathe([[0, -2.0], [radius * 0.95, -2.0], [radius, 1.97], [radius * 0.77, 1.40], [0, 1.40]], at, mat, 0.0, 10)
	# The printed holes face the same way as this particular button.
	for i in range(first, b.uv.size()):
		var ring := (i - first) / 11
		var u := (i - first) % 11
		var r: float = [0.0, 0.95, 1.0, 0.77, 0.0][ring]
		b.uv[i] = Vector2.ONE * 0.5 + Vector2.from_angle(-TAU * u / 10.0) * (0.5 * r)


static func _scallop(fill: Kit, at: Transform3D, mat: Material, size: float) -> void:
	var b: Kit.Buf = fill._bufs[mat]
	var first := b.v.size()
	var fan := func(u: float, v: float) -> Vector3:
		var rib := cos(TAU * 5 * u)
		var a := (u - 0.5) * 1.96
		var row := roundi(v * 3)
		var r: float = [2.3, 8.2, 12.2 + 0.53 * rib, 11.7 + 0.53 * rib][row]
		# Fold the fluted lip back into the heap at the sides and front.
		var arch: float = [-2.4, 2.48 + 0.72 * rib, 0.57 + 0.46 * rib, -3.95][row]
		arch = lerpf(arch, -3.95, pow(absf(u * 2 - 1), 5.0))
		return Vector3(sin(a) * r, arch, cos(a) * r - 6.25) * size
	fill.sheet(10, 3, fan, at, mat)
	for i in range(first, b.v.size()):
		var pale := (i - first) / 11 == 2 or (i - first) % 11 % 2 == 0
		b.c[i] = fill.tint.lightened(0.22) if pale else fill.tint.darkened(0.08)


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
	if what.contains("lavender"):
		_lavender(k, pts, 1.0, i, r)
		return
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
		if what.contains("lavender"):
			_lavender(k, pts, s, i, r)
			continue
		k.tube(pts, [0.0026, 0.0024, 0.0018, 0.0010], Kit.HERE, bark, true, 0, 5)
		for j in (18 if what.contains("fir") else 6):
			var q: Vector3 = (pts[2] as Vector3).lerp(pts[3], j / (17.0 if what.contains("fir") else 5.0))
			if what.contains("fir"):
				for side: float in [-1.0, 1.0]: k.rod(q, q + (d.rotated(Vector3.UP, side * 1.3) * 0.016 + Vector3(0, 0.010, 0)) * s, [0.0010, 0.0004], P.m(k, &"leaf", Color(0.35, 0.55, 0.38)), 0)
			else: k.sphere(0.0062 if not what.contains("dry") else 0.0085, q + Vector3(r.randf_range(-0.008, 0.008), 0, r.randf_range(-0.008, 0.008)), P.m(k, &"gloss" if not what.contains("dry") else &"cork", Color(0.72, 0.08, 0.05) if not what.contains("dry") else Color(0.95, 0.80, 0.62)), 8)


## A dried spike follows the same four stem anchors as a berry twig.
## Six pairs of phase/width samples use the original flower jitter so
## all seven stems keep their authored directions on the shelf.
static func _lavender(k: Kit, pts: Array, scale: float, index: int, r: RandomNumberGenerator) -> void:
	var sage := Color("b5bfac") if index % 2 == 0 else Color("c0c3a7")
	var herb := P.m(k, &"leaf", sage)
	k.tube(pts, [0.0026, 0.0024, 0.0018, 0.0010], Kit.HERE, herb, true, 0, 5)
	var reach: Vector3 = pts[2] - pts[1]
	var axis := reach.normalized()
	var across := axis.cross(Vector3.RIGHT if absf(axis.x) < 0.9 else Vector3.UP).normalized()
	for j in 4:
		var t := 0.16 + 0.23 * j
		var root := (pts[1] as Vector3).cubic_interpolate(pts[2], pts[0], pts[3], t)
		var out := across.rotated(axis, index * 1.9 + j * 2.51)
		var side := axis.cross(out)
		var length := scale * (0.048 - j * 0.006)
		var blade := func(u: float, v: float) -> Vector3:
			var furl := sin(PI * v)
			return root + length * (axis * v + out * (v * 0.58 - v * v * 0.21
				+ absf(u - 0.5) * 0.061 * furl) + side * (u - 0.5) * (0.008 + 0.182 * furl))
		k.tint = sage.lightened(0.05 * j)
		k.sheet(2, 3, blade, Kit.HERE, herb, Vector2(0.004, length))

	var tip: Vector3 = pts[3]
	var run: Vector3 = tip - pts[2]
	var up := run.normalized()
	var tall := minf(0.059 * scale, run.length() * 0.88)
	var rose := Color("8466a4").lerp(Color("6663ac"), 0.5 + 0.45 * sin(index * 3.8))
	var bloom := P.m(k, &"cotton", rose, 0.42)
	# Opposite buds spring from each node, alternating up the actual
	# curve of the stalk. The paired petals close in towards the tip.
	for j in 6:
		var h := j / 6.0
		var width := r.randf_range(0.0058, 0.0071) * sqrt(scale) * (1.0 - 0.55 * h * h)
		var angle := r.randf_range(-0.23, 0.23) + 1.67 * j + index
		var spoke := across.slide(up).normalized().rotated(up, angle)
		var t := 1.0 - tall * (1.0 - h) / run.length()
		var node := (pts[2] as Vector3).cubic_interpolate(tip, pts[1], tip, t)
		for s: float in [-1.0, 1.0]:
			var lean := (up + spoke * s * (0.47 - 0.28 * h)).normalized()
			var at := Transform3D(Basis(Quaternion(Vector3.UP, lean)), node)
			var size := tall * (0.246 + 0.015 * sin(angle) * s)
			k.tint = rose.lightened(0.14 + 0.08 * cos(angle) * s)
			k.lathe([[0, 0], [0.56 * width, 0.47 * size], [0.45 * width, 0.78 * size],
				[0, size]], at, bloom, 0.0, 4)
