extends RefCounted
## Square oak uprights. Only the two by the ramp have a deep cap and
## paired bolts. The outdoor oak shader reads the low alpha as forged iron.


static func make(k: Kit, at: Transform3D, wood: Material, gate: bool) -> void:
	var top := Porch.DECK + Porch.RAIL
	var phase := at.origin.x * 8.5 + at.origin.z * 5.7
	k.frame = at
	k.tint = Color("d7d9da").lerp(Color.WHITE, 0.56 + 0.42 * sin(phase))
	k.shift = false
	if gate:
		_gate_oak(k, wood, phase, top)
	else:
		var grain: Kit.Buf = k._bufs[wood]
		var first := grain.v.size()
		k.box(Vector3(0.092, Porch.RAIL + 0.366, 0.092),
			Vector3(0, Porch.DECK + (Porch.RAIL - 0.234) * 0.5, 0), wood, 0.005)
		for j in range(first, grain.v.size()):
			grain.uv[j] += Vector2(fposmod(phase, 1.2), 0.05625)
			if grain.v[j].y < Porch.DECK: grain.c[j] *= Color("a6aaae")
	k.shift = true
	k.tint = Color("63666766")
	k.box(Vector3(0.092, 0.015, 0.092), Vector3(0, top + 0.0725, 0), wood, 0.002)
	if gate: _sleeve(k, wood, top)
	for y: float in [top - 0.066, Porch.DECK + 0.13]:
		if gate:
			_tie(k, wood, y, -1.0 if y > 0.5 else 1.0)
		else:
			k.tint = Color("53535966")
			k.box(Vector3(0.045, 0.045, 0.004), Vector3(0, y, 0.047), wood, 0.0)
			k.tint = Color("918b8266")
			k.lathe([[0.011, -0.001], [0.011, 0.004], [0.009, 0.006], [0, 0.006]],
				Kit.put(0, y, 0.049, 0, 90), wood, 0.0, 6)
	k.tint = Color.WHITE
	k.frame = Kit.HERE


## The grain runs unbroken from the buried foot into the metal cap.
## At the opening, meltwater wicks up the oak and runs down from the ties.
static func _gate_oak(k: Kit, wood: Material, phase: float, top: float) -> void:
	var grain: Kit.Buf = k._bufs[wood]
	var first := grain.v.size()
	var levels := [Porch.DECK - 0.30, Porch.DECK + 0.064, Porch.DECK + 0.132,
		Porch.DECK + 0.218, Porch.DECK + 0.38, top - 0.26, top - 0.11, top + 0.015, top + 0.043]
	# Four faces with a 5 mm rolled arris between them.
	var rim := PackedVector3Array()
	for i in 4:
		var turn := Basis(Vector3.UP, i * PI * 0.5)
		for p: Vector3 in [Vector3(-0.041, 0, 0.046), Vector3(0, 0, 0.046),
				Vector3(0.041, 0, 0.046), Vector3(0.04454, 0, 0.04454)]:
			rim.append(turn * p)
	var rows := levels.size()
	k.sheet(rows - 1, rim.size(), func(u: float, v: float) -> Vector3:
		var p := rim[roundi(v * rim.size()) % rim.size()]
		return p + Vector3.UP * float(levels[roundi(u * (rows - 1))]), Kit.HERE, wood)
	for i in rim.size() + 1:
		var edge := i % 4 == 3
		var wick := 0.030 * sin(i * 5.0 * PI / 8.0 + phase)
		var tint := k.tint.lerp(Color("ffeddb"), 0.46 if edge else 0.0)
		var normal := Vector3.BACK.rotated(Vector3.UP, (i / 4 + (0.5 if edge else 0.0)) * PI * 0.5)
		for j in rows:
			var idx := first + i * rows + j
			var y: float = levels[j]
			var damp := 1.0 - smoothstep(0.012, 0.17, y + wick)
			var drip := 1.0 - smoothstep(0.0, 0.20, top - y + wick)
			var stain := 0.27 * damp + 0.24 * drip
			if i == 1: stain += 0.19 * (1.0 - smoothstep(0.035, 0.19, absf(y - top + 0.14)))
			grain.n[idx] = k.frame.basis * normal
			grain.c[idx] = tint.darkened(stain)
			grain.uv[idx] = Vector2(y + fposmod(phase, 1.2), i * 0.028125 + 0.028125)
	# Both end faces sit inside the sleeve or below the decking.
	for end in 2:
		var pole := grain.v.size()
		var start := first + end * (rows - 1)
		grain.v.append(k.frame * Vector3(0, levels[end * (rows - 1)], 0))
		grain.n.append(Vector3.UP if end == 1 else Vector3.DOWN)
		grain.t.append(Vector4(1, 0, 0, 1))
		grain.uv.append(grain.uv[start])
		grain.c.append(grain.c[start])
		for i in rim.size():
			var a := start + i * rows
			grain.tri.append(Vector3(pole, a + rows * end, a + rows * (1 - end)))


## Fold the cap down to a bright hem. Both fit inside the 92 mm post.
static func _sleeve(k: Kit, wood: Material, top: float) -> void:
	k.tint = Color("43494d66")
	k.extrude(Kit.round_rect(0.089, 0.089, 0.004, 1), 0.021,
		Kit.put(0, top + 0.0555, 0, 0, 90), wood, 0.0006)
	k.tint = Color("96887866")
	k.extrude(Kit.round_rect(0.092, 0.092, 0.005, 1), 0.005,
		Kit.put(0, top + 0.044, 0, 0, 90), wood, 0.001)
	k.tint = Color("aa937766")
	for x: float in [-0.026, 0.026]:
		k.lathe([[0.0035, -0.0003], [0.0034, 0.0008], [0, 0.0015]],
			Kit.put(x, top + 0.055, 0.0445, 0, 90), wood, 0.0, 7)


## Each tie holds two coach screws. Seat the dark washer under the head
## so the highest point remains 55 mm from the centre of the post.
static func _tie(k: Kit, wood: Material, y: float, direction: float) -> void:
	k.tint = Color("55595c66")
	k.extrude([[-0.014, -0.053], [0.014, -0.053], [0.024, -0.043], [0.024, -0.022],
		[0.021, 0], [0.024, 0.022], [0.024, 0.043], [0.014, 0.053],
		[-0.014, 0.053], [-0.024, 0.043], [-0.024, 0.022], [-0.021, 0],
		[-0.024, -0.022], [-0.024, -0.043]], 0.004,
		Vector3(0, y + direction * 0.030, 0.047), wood, 0.0009)
	for i in 2:
		var at := Kit.put(0, y + direction * 0.060 * i, 0.049, 0, 90)
		# Each screw stops at a different turn. The washer darkens under
		# its head and retains a narrow warm edge around the outside.
		at.basis = at.basis.rotated(Vector3.BACK, 0.37 * i + y * 2.4 + k.frame.origin.z)
		k.tint = Color("302d2c66")
		k.lathe([[0.0145, -0.0004], [0.0145, 0.0013], [0.0136, 0.002], [0.008, 0.002]],
			at, wood, 0.0, 10)
		var iron: Kit.Buf = k._bufs[wood]
		for j in 11:
			iron.c[iron.c.size() - 22 + j] = Color("72554766")
		k.tint = Color("b7a08466")
		k.lathe([[0.0105, 0.0016], [0.0105, 0.0046], [0.009, 0.006], [0, 0.006]],
			at, wood, 0.0, 6)
		# The corners of the hexagon catch a little more light than its face.
		for j in 7:
			iron.c[iron.c.size() - 14 + j] = Color("ccb79966")
			iron.c[iron.c.size() - 7 + j] = Color("8b7c6f66")
