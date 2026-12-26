extends RefCounted
## The tray and its joinery, in the same local frame as the roof and grain.


static func frame(k: Kit, wood: Material, finish: Material) -> void:
	# Cut the section across the post so all four faces have upright grain.
	k.extrude(Kit.round_rect(0.07, 0.07, 0.003, 2), 1.45, Kit.put(0, 0.70, 0, 0, -90), wood, 0.001, true)
	k.tint = Color("495457")
	k.extrude(Kit.round_rect(0.076, 0.24, 0.0), 0.076, Vector3(0, 0.055, 0), finish, 0.002, true)
	k.box(Vector3(0.082, 0.014, 0.082), Vector3(0, 0.171, 0), finish, 0.0)
	k.tint = Color("e6c7af")
	k.extrude(Kit.round_rect(0.108, 0.054, 0.0), 0.099, Vector3(0, 1.384, 0), wood, 0.003)

	# Three boards with a small easing on the underside of each sawn end.
	var plank := [[-0.20, 1.413], [-0.197, 1.410], [0.197, 1.410], [0.20, 1.413],
			[0.20, 1.430], [-0.20, 1.430]]
	k.tint = Color("eee2d8")
	k.extrude(plank, 0.110, Kit.HERE, wood, 0.0008)
	for s: float in [-1.0, 1.0]:
		k.tint = Color.WHITE
		k.extrude(plank, 0.105, Vector3(0, 0, 0.1075 * s), wood, 0.0008)
		_bracket(k, s, wood, finish)
		k.tint = Color("f5e8dc")
		k.extrude(Kit.round_rect(0.288, 0.026, 0.0), 0.016, Kit.put(s * 0.19, 1.442, 0, 90), wood, 0.0015)
		_lip(k, s, wood)
		# The robin grips the 14 mm dowel at y = 1.435. Hide its UV seam below.
		k.tint = Color.WHITE
		_turn(k, [[0, -0.174], [0.0055, -0.174], [0.007, -0.172], [0.007, 0.172],
				[0.0055, 0.174], [0, 0.174]], Kit.put(0, 1.428, 0.202 * s, 0, 0, -90), wood, 12)
		for x: float in [-0.13, 0.13]:
			# The top tenon fits inside the 26 mm tie. The foot is screwed
			# through the batten and deck, directly below the spindle.
			_screw(k, Kit.put(x, 1.394, s * 0.11, 0, 180), finish)
			k.tint = Color("f8eede")
			_turn(k, [[0.016, 0], [0.016, 0.029], [0.015, 0.032], [0.012, 0.034],
					[0.011, 0.037], [0.0125, 0.040], [0.0125, 0.043], [0.0096, 0.049],
					[0.0088, 0.172], [0.010, 0.181], [0.012, 0.184], [0.012, 0.188],
					[0.011, 0.192], [0.0128, 0.198], [0.0128, 0.226]],
					Kit.put(x, 1.429, s * 0.11, 90 * s), wood, 10)
			_screw(k, Kit.put(signf(x) * 0.19, 1.444, s * 0.159, 0, s * 90), finish)
	k.tint = Color.WHITE


static func _bracket(k: Kit, s: float, wood: Material, finish: Material) -> void:
	# Cut a knee out of diagonal stock, leaving a flat at each bearing.
	var knee := []
	for p: Vector2 in [Vector2(0.033, 1.232), Vector2(0.043, 1.234), Vector2(0.053, 1.242),
			Vector2(0.053, 1.263), Vector2(0.057, 1.276), Vector2(0.063, 1.292),
			Vector2(0.073, 1.311), Vector2(0.086, 1.330), Vector2(0.101, 1.345),
			Vector2(0.118, 1.356), Vector2(0.137, 1.365), Vector2(0.144, 1.369),
			Vector2(0.144, 1.396), Vector2(0.116, 1.396), Vector2(0.108, 1.377),
			Vector2(0.077, 1.348), Vector2(0.033, 1.293)]:
		knee.append(p.rotated(deg_to_rad(-52)))
	k.tint = Color("f5e4d2")
	k.extrude(knee, 0.031, Kit.put(0, 0, 0, 90 * (1.0 - s), 0, 52), wood, 0.0018)
	_screw(k, Kit.put(0.053 * s, 1.252, 0, 0, 0, -90 * s), finish)

	# A single batten crosses all three planks. Both ends rise beyond the
	# deck and are scooped out to cradle the underside of the perch.
	var end := [Vector2(0.15, 1.394), Vector2(0.174, 1.3985), Vector2(0.204, 1.407),
			Vector2(0.212, 1.413), Vector2(0.215, 1.420), Vector2(0.215, 1.425),
			Vector2(0.212, 1.428), Vector2(0.208, 1.428), Vector2(0.2063, 1.4236),
			Vector2(0.202, 1.4218), Vector2(0.1977, 1.4236), Vector2(0.196, 1.428),
			Vector2(0.192, 1.428), Vector2(0.188, 1.426), Vector2(0.18, 1.416), Vector2(0.172, 1.411)]
	var batten := end.duplicate()
	for i in range(end.size() - 1, -1, -1):
		batten.append(Vector2(-end[i].x, end[i].y))
	k.tint = Color("eddbc8")
	k.extrude(batten, 0.032, Kit.put(0.13 * s, 0, 0, -90), wood, 0.001)


## Red stain over the oak. The rolled top edge wears back to pale wood
## while the bottom of the board stays dark where it meets the deck.
static func _lip(k: Kit, s: float, wood: Material) -> void:
	var buf: Kit.Buf = k._bufs[wood]
	var first := buf.v.size()
	k.extrude([[0.143, 1.429], [0.157, 1.429], [0.159, 1.431], [0.159, 1.456],
			[0.158, 1.458], [0.156, 1.4595], [0.146, 1.4595], [0.143, 1.457], [0.142, 1.454]],
			0.396, Kit.put(0, 0, 0, -90 * s), wood, 0.001, true)
	var local := k.frame.affine_inverse()
	for i in range(first, buf.v.size()):
		var y := (local * buf.v[i]).y
		var red := Color("b36a64").lerp(Color("db8379"), smoothstep(1.429, 1.451, y))
		buf.c[i] = red.lerp(Color("eeb594"), smoothstep(1.456, 1.460, y))


## Kit wraps the U coordinate around a lathe. Rotate the UVs and relief
## together so the fibres follow the length of each turned blank.
static func _turn(k: Kit, profile: Array, at: Transform3D, wood: Material, sides: int) -> void:
	var buf: Kit.Buf = k._bufs[wood]
	var first := buf.v.size()
	k.lathe(profile, at, wood, 0.0, sides)
	for i in range(first, buf.v.size()):
		var uv := buf.uv[i]
		var t := buf.t[i]
		var along := buf.n[i].cross(Vector3(t.x, t.y, t.z))
		buf.uv[i] = Vector2(-uv.y, uv.x)
		buf.t[i] = Vector4(along.x, along.y, along.z, t.w)


static func _screw(k: Kit, at: Transform3D, finish: Material) -> void:
	k.tint = Color("71645a")
	k.lathe([[0.005, -0.0002], [0.004, 0.0009], [0, 0.0009]], at, finish, 0.0, 8)
	k.tint = Color("332e29")
	k.box(Vector3(0.006, 0.0006, 0.001), at * Kit.put(0, 0.0009, 0, at.origin.x * 240), finish, 0.0)
