extends RefCounted
## Roof joinery and rainwater fittings. Build once on the garden, after
## Garden._roof has made the gutter shell, downpipe and hanging ice.

# Match the roof boards in Garden._roof. Garden.EAVES locates the falling
# slab in the porch game and sits lower than the visible metalwork.
const OVER := 0.55
const RISE := 0.42
const SOFFIT := Plan.CEIL + 0.020
const ZINC := Color(0.51, 0.55, 0.57)
const FOLD := Color(0.66, 0.68, 0.68)
const IRON := Color(0.34, 0.37, 0.38)
const ENAMEL := Color(0.86, 0.85, 0.82)


static func build(root: Node3D) -> void:
	var wall := Plan.BOUNDS.grow(Plan.OUTER).end
	var edge := wall + Vector2(OVER, OVER)
	var wood := Garden.mat(&"painted_wood", Color.WHITE, 0.0, 0.82)
	var metal := Garden.mat(&"brushed_metal", Color.WHITE, 0.0, 0.68)
	var k := Kit.new()
	_ledger(k, wall, wood)
	for side: float in [-1.0, 1.0]:
		# Out is +z in both runs. The gutter section starts against the
		# face of the white board, 12 mm above the soffit.
		k.frame = Kit.put(0, SOFFIT + 0.012, side * (edge.y + 0.022), 90 * (1.0 - side))
		_boards(k, edge.x, wood, metal)
		_gutter(k, edge.x, metal)
		k.frame = Kit.HERE
		_gable(k, edge, side, wood, metal)
	_downpipe(k, wall, metal)
	_patina(k._bufs[metal])
	k.build(root, "WinterEaves", Kit.HERE, false)
	_rime(root, edge.y)


# Cover the open joint between the brick course and soffit. The quirk
# under the rounded edge follows the cornice all the way round the house.
static func _ledger(k: Kit, wall: Vector2, wood: Material) -> void:
	var path := []
	for p: Vector2 in [Vector2(-wall.x, wall.y), wall, Vector2(wall.x, -wall.y), -wall]:
		path.append(Vector3(p.x, SOFFIT, p.y))
	k.tint = Color(0.72, 0.71, 0.67)
	k.trim([[-0.009, -0.079], [0.012, -0.079], [0.018, -0.074], [0.018, -0.048],
			[0.022, -0.043], [0.022, -0.014], [0.030, 0.008]], path, Vector3.UP, wood, true, 0.0)
	k.tint = ENAMEL
	k.trim([[0.016, -0.046], [0.030, -0.046], [0.033, -0.042], [0.033, -0.034],
			[0.031, -0.032], [0.035, -0.023], [0.042, -0.016], [0.055, -0.012],
			[0.058, -0.009], [0.058, 0.006]], path, Vector3.UP, wood, true, 0.0)


static func _boards(k: Kit, half: float, wood: Material, metal: Material) -> void:
	# Recessed backing in the three long open seams of the board ceiling.
	k.tint = Color(0.40, 0.38, 0.34)
	k.box(Vector3(2.0 * half - 0.008, 0.009, 0.527), Vector3(0, -0.002, -0.295), wood, 0.0)
	# Drip bead on the bottom arris of the fascia.
	k.tint = ENAMEL
	k.trim([[-0.050, -0.008], [-0.050, -0.017], [-0.046, -0.020], [-0.032, -0.020],
			[-0.026, -0.027], [-0.007, -0.027], [-0.003, -0.023], [-0.003, -0.012]],
			[Vector3(0.004 - half, 0, 0), Vector3(half - 0.004, 0, 0)], Vector3.UP, wood, false, 0.0)
	# Painted cover fillets over the board ends. Two flush nail heads per joint.
	for bay in range(-7, 8, 2):
		var x := (bay + 0.5) * (half - 0.107) / 8.0
		k.tint = Color(0.79, 0.78, 0.74)
		k.trim([[-0.026, -0.009], [-0.026, -0.021], [-0.020, -0.026], [0.020, -0.026],
				[0.026, -0.021], [0.026, -0.009]],
				[Vector3(x, 0, -0.043), Vector3(x, 0, -0.522)], Vector3.UP, wood, false, 0.0)
		k.tint = Color(0.63, 0.61, 0.54)
		for z: float in [-0.11, -0.43]:
			k.lathe([[0, -0.0272], [0.004, -0.027], [0.0048, -0.025]],
					Vector3(x, 0, z), metal, 0.0, 6)


static func _gable(k: Kit, edge: Vector2, side: float, wood: Material, metal: Material) -> void:
	# The overhang has a horizontal return at the foot of the brick
	# triangle. Close the slot behind it before fitting the rake boards.
	k.frame = Kit.put(side * edge.x, SOFFIT, 0, side * 90.0)
	var h := edge.y
	var peak := RISE * h
	k.tint = Color(0.71, 0.70, 0.67)
	k.box(Vector3(h * 2.0, 0.150, 0.041), Vector3(0, 0.065, -OVER - 0.002), wood, 0.0)
	k.tint = Color(0.77, 0.76, 0.73)
	k.extrude([[-h, 0.116], [0, peak + 0.116], [h, 0.116], [h, 0.140], [0, peak + 0.140], [-h, 0.140]],
			OVER + 0.004, Vector3(0, 0, -OVER * 0.5), wood, 0.0)
	k.tint = ENAMEL
	k.extrude([[-h, 0.017], [0, peak + 0.017], [h, 0.017], [h, 0.168], [0, peak + 0.168], [-h, 0.168]],
			0.034, Vector3(0, 0, -0.005), wood, 0.002)
	var rake := [Vector3(-h, 0.051, 0), Vector3(0, peak + 0.051, 0), Vector3(h, 0.051, 0)]
	k.tint = Color(0.78, 0.77, 0.74)
	k.trim([[0.014, 0.008], [0.014, 0.018], [0.010, 0.022], [0.002, 0.022], [-0.002, 0.017], [-0.002, 0.008]],
			rake, Vector3.BACK, wood, false, 0.0)
	# The end grain of the soffit sits under a shallow sloping zinc sill.
	var run := [Vector3(-h, 0, 0), Vector3(h, 0, 0)]
	k.tint = ENAMEL
	k.trim([[-0.038, 0.001], [-0.038, -0.011], [-0.031, -0.018], [0.008, -0.018],
			[0.015, -0.012], [0.015, 0.046], [-0.022, 0.056], [-0.022, 0.003]],
			run, Vector3.UP, wood, false, 0.0)
	k.tint = ZINC
	k.trim([[0.010, 0.038], [0.023, 0.038], [0.023, 0.047], [-0.025, 0.061], [-0.029, 0.011], [-0.021, 0.005]],
			run, Vector3.UP, metal, false, 0.0)
	# Short transverse blocking under the sloping returns.
	k.tint = Color(0.82, 0.81, 0.77)
	for r in range(-3, 3):
		var z := (r + 0.5) * h / 3.0
		k.box(Vector3(0.069, 0.069, OVER), Kit.put(z, 0.087 + RISE * (h - absf(z)), -0.5 * OVER,
				0, 0, -signf(z) * rad_to_deg(atan(RISE))), wood, 0.0)
	k.frame = Kit.HERE


static func _gutter(k: Kit, half: float, metal: Material) -> void:
	# Rolled rim and the fine swage just below it. The latter remains
	# visible where the south roof snow curls right over the rim.
	k.tint = FOLD
	for p: Vector3 in [Vector3(0.007, 0.107, 0.081), Vector3(0.0035, 0.061, 0.076)]:
		k.tube([Vector3(-half, p.y, p.z), Vector3(half, p.y, p.z)], p.x, Kit.HERE, metal, false, 0, 9)
	k.tint = ZINC
	k.trim([[-0.004, 0.086], [0.008, 0.086], [0.008, 0.118], [0.028, 0.116],
			[0.025, 0.122], [-0.016, 0.142]], [Vector3(-half, 0, 0), Vector3(half, 0, 0)], Vector3.UP, metal, false, 0.0)
	# Stop ends close the open trough and turn back over the fascia.
	for s: float in [-1.0, 1.0]:
		k.tint = ZINC
		k.extrude([[-0.018, -0.004], [0.004, -0.004], [0.056, 0.016], [0.083, 0.064],
				[0.089, 0.108], [0.086, 0.115], [-0.018, 0.115]], 0.009,
				Kit.put(s * (half + 0.002), 0, 0, -90), metal, 0.0015)
		k.tint = FOLD
		k.box(Vector3(0.014, 0.006, 0.106), Vector3(s * (half + 0.003), 0.114, 0.033), metal, 0.0)
		k.tint = IRON
		k.lathe([[0.006, 0], [0.005, 0.003], [0, 0.004]], Kit.put(s * (half + 0.006), 0.087, -0.007,
				0, 0, -90 * s), metal, 0.0, 8)
	# Flat bar cradles under the trough, hooked over the bead.
	var cradle := [[-0.008, -0.009], [0.003, -0.009], [0.058, 0.013], [0.086, 0.064],
			[0.093, 0.110], [0.089, 0.119], [0.073, 0.119], [0.069, 0.106], [0.075, 0.105],
			[0.078, 0.110], [0.083, 0.107], [0.075, 0.066], [0.050, 0.022], [-0.008, 0.003]]
	for i in range(-8, 8):
		var x := (i + 0.5) * (half - 0.107) / 8.0
		k.tint = IRON.lerp(ZINC, 0.24 + 0.14 * sin(i * 2.1))
		k.trim(cradle, [Vector3(x - 0.014, 0, 0), Vector3(x + 0.014, 0, 0)], Vector3.UP, metal, false, 0.0)
		k.tint = FOLD
		k.lathe([[0.005, -0.002], [0.0048, 0.001], [0, 0.0025]],
				Kit.put(x, 0.044, 0.075, 0, 119), metal, 0.0, 7)
	# Sliding joint sleeves, the darker seal nipped between raised seams.
	var lap := [[-0.004, -0.005], [0.055, 0.016], [0.083, 0.065], [0.087, 0.105],
			[0.080, 0.106], [0.075, 0.068], [0.049, 0.022], [-0.004, 0.004]]
	for x: float in [-5.41, -1.64, 1.64, 5.41]:
		k.tint = Color(0.55, 0.60, 0.59)
		k.trim(lap, [Vector3(x - 0.045, 0, 0), Vector3(x + 0.045, 0, 0)], Vector3.UP, metal, false, 0.0)
		for dx: float in [-0.034, 0.0, 0.034]:
			var a := Vector3(x + dx, -0.002, 0.002)
			k.tint = IRON if dx == 0.0 else FOLD
			k.trim(lap, [a - Vector3.RIGHT * 0.003, a + Vector3.RIGHT * 0.003], Vector3.UP, metal, false, 0.0)


static func _downpipe(k: Kit, wall: Vector2, metal: Material) -> void:
	# Origin on the pipe centreline where it passes the house corner.
	k.frame = Kit.put(-wall.x - 0.080, 0, wall.y + 0.050)
	var mouth := Vector3(0, SOFFIT + 0.020, OVER)
	var upper := Vector3(0, SOFFIT - 0.080, OVER - 0.030)
	var lower := Vector3(0, SOFFIT - 0.320, 0.020)
	var neck := Vector3(0, SOFFIT - 0.480, 0)
	var run := (lower - upper).normalized()
	# A pressed sump is lapped over the outlet. Its flat bottom accepts
	# the inclined round spigot under the otherwise curved trough.
	var seat := Vector3(0, SOFFIT + 0.012, OVER - 0.028)
	k.tint = ZINC
	k.trim([[-0.022, -0.025], [0.075, -0.025], [0.089, -0.009], [0.092, 0.050],
			[0.085, 0.074], [0.078, 0.074], [0.064, 0.052], [0.038, 0.023], [-0.022, 0.012]],
			[seat - Vector3.RIGHT * 0.074, seat + Vector3.RIGHT * 0.074], Vector3.UP, metal, false, 0.0)
	k.tint = FOLD
	k.box(Vector3(0.150, 0.007, 0.009), seat + Vector3(0, 0.050, 0.091), metal, 0.0)
	for x: float in [-0.057, 0.057]:
		k.lathe([[0.006, -0.002], [0.005, 0.001], [0, 0.003]], Kit.put(x, seat.y + 0.018, seat.z + 0.091, 0, 90), metal, 0.0, 8)
	# The stock pipe keeps its original route through both swan-neck bends.
	k.tint = IRON
	k.lathe([[0.040, -0.034], [0.050, -0.023], [0.054, -0.010], [0.054, 0.004]],
			mouth + Vector3(0, -0.033, -0.006), metal, 0.0, 16)
	k.tint = ZINC
	k.tube([mouth.lerp(upper, 0.18), mouth.lerp(upper, 0.63), upper, upper + run * 0.045,
			upper + run * 0.085, upper + run * 0.090], [0.047, 0.046, 0.047, 0.044, 0.042, 0.034],
			Kit.HERE, metal, false, 0, 14)
	var leg := (neck - lower).normalized()
	k.tube([lower - run * 0.090, lower - run * 0.086, lower - run * 0.044, lower, lower + leg * 0.044,
			lower + leg * 0.083, lower + leg * 0.087], [0.033, 0.042, 0.043, 0.049, 0.045, 0.042, 0.033],
			Kit.HERE, metal, false, 0, 14)
	k.tint = FOLD
	for pair: Array in [[upper, run], [lower, -run], [lower, leg]]:
		var p: Vector3 = pair[0]
		var d: Vector3 = pair[1]
		k.tube([p + d * 0.069, p + d * 0.073, p + d * 0.079, p + d * 0.083],
				[0.040, 0.046, 0.046, 0.040], Kit.HERE, metal, false, 0, 14)
	# Locked seam follows a facet of the straight ten-sided pipe.
	k.tint = Color(0.55, 0.57, 0.55)
	k.tube([Vector3(-0.022, -0.105, 0.030), Vector3(-0.022, neck.y, 0.030)], 0.0021, Kit.HERE, metal, false, 0, 6)
	k.tint = ZINC
	k.lathe([[0.035, -0.040], [0.041, -0.036], [0.042, -0.012], [0.045, -0.008],
			[0.045, 0.002], [0.041, 0.005], [0.035, 0.011]], neck, metal, 0.0, 14)
	for y: float in [1.88, 0.82, 0.094]:
		_wall_clip(k, y, metal)
	# Cast iron socket continues below the snow and darkens at the foot.
	var foot := Vector3(0, Garden.GROUND + 0.31, 0)
	k.tint = Color(0.25, 0.28, 0.29)
	k.lathe([[0.055, -0.316], [0.054, -0.090], [0.058, -0.068], [0.064, -0.058],
			[0.064, -0.009], [0.068, -0.006], [0.068, 0.004], [0.063, 0.010], [0.035, 0.010]], foot, metal, 0.0, 18)
	k.tint = Color(0.44, 0.43, 0.38)
	k.lathe([[0.062, -0.058], [0.066, -0.054], [0.066, -0.050], [0.062, -0.048]], foot, metal, 0.0, 18)
	k.tint = Color(0.38, 0.40, 0.39)
	k.lathe([[0.054, 0.007], [0.051, 0.013], [0.047, 0.016], [0.043, 0.034], [0.036, 0.035]],
			foot, metal, 0.0, 16)
	k.frame = Kit.HERE


static func _wall_clip(k: Kit, y: float, metal: Material) -> void:
	# The drain runs outside both wall planes. A folded corner plate and
	# diagonal lug support the split hoop, with one fixing on each face.
	k.tint = IRON
	k.trim([[-0.002, -0.023], [0.004, -0.023], [0.008, -0.019],
			[0.008, 0.019], [0.004, 0.023], [-0.002, 0.023]],
			[Vector3(0.080, y, -0.144), Vector3(0.080, y, -0.050), Vector3(0.174, y, -0.050)],
			Vector3.UP, metal, false, 0.0)
	k.box(Vector3(0.072, 0.025, 0.019), Kit.put(0.058, y, -0.035, 31), metal, 0.0)
	for at: Transform3D in [Kit.put(0.072, y, -0.121, 0, 0, 90), Kit.put(0.151, y, -0.042, 0, 90)]:
		k.tint = ZINC
		k.lathe([[0.012, -0.001], [0.012, 0.002], [0.007, 0.003]], at, metal, 0.0, 10)
		k.tint = Color(0.51, 0.46, 0.39)
		k.lathe([[0.0085, 0.002], [0.0085, 0.008], [0, 0.0085]], at, metal, 0.0, 6)
	k.tint = IRON
	k.lathe([[0.035, -0.020], [0.043, -0.020], [0.046, -0.017], [0.046, 0.017],
			[0.043, 0.020], [0.035, 0.020]], Vector3(0, y, 0), metal, 0.0, 16)
	for s: float in [-1.0, 1.0]:
		k.tint = ZINC
		k.box(Vector3(0.024, 0.027, 0.013), Vector3(s * 0.054, y, 0), metal, 0.0)
		k.tint = Color(0.39, 0.35, 0.31)
		k.lathe([[0, -0.011], [0.0075, -0.011], [0.0075, 0.007], [0.008, 0.010], [0, 0.011]],
				Kit.put(s * 0.056, y, 0, 0, 90), metal, 0.0, 6)


# Pale water marks on exposed zinc and darker oxidation on the iron
# fittings near the ground. Keep both finishes on the same metal surface.
static func _patina(b: Kit.Buf) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 193
	noise.frequency = 31.0
	for i in b.v.size():
		var p := b.v[i]
		var stain := noise.get_noise_3d(p.x, p.y * 0.28, p.z)
		var c := b.c[i]
		if p.y < 0.15:
			c = c.lerp(Color(0.39, 0.30, 0.23), clampf(0.11 + 0.56 * stain, 0.0, 0.52))
		else:
			c = c.lerp(Color(0.74, 0.78, 0.77), clampf(0.29 * stain, 0.0, 0.17))
		b.c[i] = c * Color(1.0 + 0.14 * stain, 1.0 + 0.10 * stain, 1.0 + 0.07 * stain)


# The short film left behind after a thaw shares the exact open edge of
# each drop. Only its top edge spreads along the folded underside of the zinc.
static func _rime(root: Node3D, half: float) -> void:
	var k := Kit.new()
	for i in 3:
		var row := root.get_node_or_null("Icicles%d" % i) as MultiMeshInstance3D
		if row == null: continue
		var mm := row.multimesh
		var ice := mm.mesh.surface_get_material(0)
		# Garden._icicles ends each lathe on a nine-sided ring, with a
		# repeated last vertex for the seam. Keep its tilt and rotation.
		var vertices: PackedVector3Array = mm.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var rim := vertices.slice(vertices.size() - 10, vertices.size() - 1)
		for j in mm.instance_count:
			var at := row.transform * mm.get_instance_transform(j)
			var edge := at * rim
			var p := at.origin
			var drift := at.basis.x.length() * 0.68 * sin(p.x * 42.3)
			var spread := 1.20 + 0.23 * cos(p.x * 31.7)
			k.sheet(9, 2, func(u: float, v: float) -> Vector3:
				var q := edge[roundi(u * 9.0) % 9]
				if v == 1.0: return q
				var z := clampf(0.038 + 0.006 * sin(q.x * 54.0) + 0.35 * (q.z - p.z), 0.025, 0.055)
				var rise := maxf(z * 0.020 / 0.052, 0.020 + (z - 0.052) * 0.046 / 0.026)
				var bond := Vector3(p.x + (q.x - p.x) * spread + drift, SOFFIT + 0.016 + rise, half + 0.022 + z)
				if v == 0.0: return bond
				var turn := q.lerp(bond, 0.08)
				turn.y = lerpf(q.y, bond.y, 0.36)
				return turn, Kit.HERE, ice)
			# A slightly recessed break face stays visible after this icicle falls.
			k.lathe([[0, 0.0015 / at.basis.y.length()], [rim[0].x, 0]], at, ice, 0.0, 9)
	if not k._bufs.is_empty(): k.build(root, "GutterRime", Kit.HERE, false)
