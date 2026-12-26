extends RefCounted
## Square oak uprights. Only the two by the ramp have a deep cap and
## paired bolts. The outdoor oak shader reads the low alpha as forged iron.


static func make(k: Kit, at: Transform3D, wood: Material, gate: bool) -> void:
	var top := Porch.DECK + Porch.RAIL
	var phase := at.origin.x * 8.5 + at.origin.z * 5.7
	k.frame = at
	k.tint = Color("d7d9da").lerp(Color.WHITE, 0.56 + 0.42 * sin(phase))
	var grain: Kit.Buf = k._bufs[wood]
	var first := grain.v.size()
	var rebate := 0.023 if gate else 0.0
	k.shift = false
	k.box(Vector3(0.092, Porch.RAIL + 0.366 - rebate, 0.092),
		Vector3(0, Porch.DECK + (Porch.RAIL - 0.234 - rebate) * 0.5, 0), wood, 0.005)
	k.shift = true
	# Centre one oak stave on the post, with a cooler damp foot.
	for j in range(first, grain.v.size()):
		grain.uv[j] += Vector2(fposmod(phase, 1.2), 0.05625)
		if grain.v[j].y < Porch.DECK: grain.c[j] *= Color("a6aaae")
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


## Fold the cap down to a bright hem. Both fit inside the 92 mm post.
static func _sleeve(k: Kit, wood: Material, top: float) -> void:
	k.tint = Color("45495066")
	k.extrude(Kit.round_rect(0.089, 0.089, 0.004, 1), 0.021,
		Kit.put(0, top + 0.0555, 0, 0, 90), wood, 0.0006)
	k.tint = Color("86857e66")
	k.extrude(Kit.round_rect(0.092, 0.092, 0.005, 1), 0.005,
		Kit.put(0, top + 0.044, 0, 0, 90), wood, 0.001)
	for x: float in [-0.026, 0.026]:
		k.lathe([[0.0035, -0.0003], [0.0034, 0.0008], [0, 0.0015]],
			Kit.put(x, top + 0.055, 0.0445, 0, 90), wood, 0.0, 7)


## Each tie holds two coach screws. Seat the dark washer under the head
## so the highest point remains 55 mm from the centre of the post.
static func _tie(k: Kit, wood: Material, y: float, direction: float) -> void:
	k.tint = Color("57575a66")
	k.extrude([[-0.014, -0.053], [0.014, -0.053], [0.024, -0.043], [0.024, -0.022],
		[0.021, 0], [0.024, 0.022], [0.024, 0.043], [0.014, 0.053],
		[-0.014, 0.053], [-0.024, 0.043], [-0.024, 0.022], [-0.021, 0],
		[-0.024, -0.022], [-0.024, -0.043]], 0.004,
		Vector3(0, y + direction * 0.030, 0.047), wood, 0.0009)
	for i in 2:
		var at := Kit.put(0, y + direction * 0.060 * i, 0.049, 0, 90)
		k.tint = Color("403f4066")
		k.lathe([[0.0145, -0.0004], [0.0145, 0.0013], [0.0136, 0.002], [0.008, 0.002]],
			at, wood, 0.0, 10)
		k.tint = Color("a49c8f66")
		k.lathe([[0.0105, 0.0016], [0.0105, 0.0046], [0.009, 0.006], [0, 0.006]],
			at, wood, 0.0, 6)
