extends RefCounted
## Five hand-sized things. The key, ring and puzzle piece use the ordinary keys, coin and button physics.
## Give only these three their own meshes. A button in the house keeps the same look it had before.
const Giant := preload("res://src/under/giant.gd")
const IDS := ["sock", "puzzle", "key", "ring", "letter"]
const KINDS := [&"sock", &"button", &"keys", &"coin", &"letter"]
const TITLES := ["the other sock", "the last piece", "the spare key", "a gold ring", "the unopened letter"]
const BLUE := Color("366675")
const BRICK := Color("b75038")
const GOLD := Color("ffcb6a")
const BEACH := Vector2(31.8, 19.1)
const BOOK := {"size": Vector3(0.175, 0.049, 0.231), "title": "All my letters", "color": BLUE}

static func places(under: Node3D) -> Dictionary:
	var dunes: Node = under.call(&"part", &"dunes")
	var vinyl: Node = under.call(&"part", &"vinyl")
	var cliffs: Node = under.call(&"part", &"cliffs")
	var sock_y: float = dunes.land.at(33.7, -14.6) if dunes else 0.5
	var ring_y: float = 0.46 + vinyl.coins.deep(BEACH) if vinyl else 0.5
	# A single coin sticking out of the bed keeps the little ring clear of the decorative coins.
	var f := Kit.put(BEACH.x, ring_y, BEACH.y)
	# The ordinary coin's minimum collision thickness also grows tenfold.
	# On this single perch the ring should rest on the recessed die instead.
	var perch := Giant.stand(under.call(&"zone", &"vinyl"), &"coin", 10.0, f, {"exact": true})
	perch.name = "RingPerch"
	var top := Giant.look(&"coin", 10.0).box.end.y
	perch.position.y += 0.094 - top
	# The dust is above the solid floor. The letter was tucked inside this book, just behind the pan.
	var cover := Kit.put(43.55, 0.50, 4.02, 25)
	Giant.stand(under.call(&"zone", &"cliffs"), &"book", 3.6, cover, BOOK)
	var cover_top := cover.origin.y + Giant.look(&"book", 3.6, BOOK).box.end.y
	return {
		"sock": Kit.put(33.7, sock_y + 0.012, -14.6, 18),
		"puzzle": Kit.put(43.56, 3.616 if vinyl else 0.51, 13.02, 38),
		"key": Kit.put(45.1, 15.206 if cliffs else 0.51, -1.7, 67),
		"ring": Kit.put(BEACH.x, ring_y + 0.096, BEACH.y, 23),
		"letter": Kit.put(43.55, cover_top + 0.003, 4.02, -22),
	}


static func options(id: String) -> Dictionary:
	match id:
		"sock": return {"color": BRICK}
		"letter": return {"color": Color("e8d8b4")}
	var o := {"lost": id}
	var key := "%s|%s" % [KINDS[IDS.find(id)], o]
	if not PropLooks._made.has(key):
		var k := Kit.new()
		match id:
			"puzzle":
				# An 8 mm cork back keeps the enamel face above the record's 6 mm embossed label.
				k.box(Vector3(0.032, 0.008, 0.032), Vector3(0, 0.004, 0), Mats.of("birch"), 0.0006)
				k.frame = Kit.put(0, 0.008, 0)
				piece(k, BLUE)          # a bit of the sky, see the line of Robin
			"key": spare(k)
			"ring": ring(k)
		var look := PropLooks.Look.new()
		look.mesh = k.mesh()
		look.box = look.mesh.get_aabb()
		look.sight = 11.0
		var shape := BoxShape3D.new()
		shape.size = look.box.size.max(Vector3.ONE * 0.005)
		look.shapes = [[shape, Transform3D(Basis.IDENTITY, Vector3(0, shape.size.y * 0.5, 0))]]
		PropLooks._made[key] = look
	return o


static func make(id: String, at: Transform3D, in_hall: bool) -> Prop:
	var n := IDS.find(id)
	var o := options(id)
	o["title"] = TITLES[n]
	var p := Giant.thing(KINDS[n], at, o) if in_hall else Props.make(KINDS[n], at, o)
	p.set_meta(&"lost", id)
	p.breaks_at = 0.0
	p.is_toy = true
	if p.kind in [&"coin", &"button"]: p.kind = &"keepsake"          # the robot vacuum eats coins and buttons, and what it has eaten is gone for good
	if in_hall:
		Props.leave_room(p)
		p.visible = true
	return p


## A shallow projection reaches the wood and the relief on the coin.
## Leave light in the hole of the bow and in the centre of the ring.
static func contact(parent: Node3D, id: String) -> Decal:
	var key := id == "key"
	var h := 128 if key else 64
	var image := Image.create(64, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in 64:
			# Millimetres from the prop origin, at the scale of the teeth.
			var p := Vector2(x + 0.5 - 32.0, y + 0.5 - h * 0.5) * 0.68
			var gap := absf(p.length() - 11.15) - 1.30
			if key:
				gap = absf((p + Vector2(0, 19)).length() - 11.5) - 3.5
				var stem := (p - Vector2(0.6, 15.5)).abs() - Vector2(3.8, 19.5)
				gap = minf(gap, stem.max(Vector2.ZERO).length() + minf(maxf(stem.x, stem.y), 0.0))
			else:
				gap = minf(gap, (p - Vector2(12.15, 0)).length() - 2.85)
			var alpha := 0.52 * smoothstep(2.0, -0.4, gap) + 0.24 * smoothstep(5.0, -0.4, gap)
			image.set_pixel(x, y, Color(0.06, 0.034, 0.022, alpha))
	image.generate_mipmaps()
	var d := Decal.new()
	d.name = id.capitalize() + "Contact"
	d.texture_albedo = ImageTexture.create_from_image(image)
	d.size = Vector3(64.0 * 0.00068, 0.012, h * 0.00068)
	d.upper_fade = 0.20
	d.lower_fade = 0.48
	d.normal_fade = 0.35
	d.distance_fade_enabled = true
	d.distance_fade_begin = 1.6
	d.distance_fade_length = 1.4
	d.visible = false
	parent.add_child(d)
	return d


## A five-point flash in the enamel. It moves with the thing even when the record is turning.
static func glint(parent: Node3D) -> MeshInstance3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(3.0, 2.3, 1.2)
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var k := Kit.new()
	var outline := []
	for i in 10:
		var a := TAU * i / 10.0
		outline.append(Vector2(sin(a), cos(a)) * (0.062 if i % 2 == 0 else 0.011))
	k.extrude(outline, 0.001, Kit.HERE, mat, 0.0)
	var m := k.build(parent, "Glimmer", Kit.HERE, false)
	m.visible = false
	return m


static func piece(k: Kit, colour: Color) -> void:
	# Opposite edges have complementary tabs so these same pieces fit together on the coffee table.
	var outline := []
	for i in 4:
		var start := Vector2(-0.020, -0.020)
		var a := PI * 0.5 * i
		var side := -1.0 if i < 2 else 1.0
		outline.append(start.rotated(a))
		for j in 9:
			var t := lerpf(-2.48, 2.48, j / 8.0)
			outline.append(Vector2(sin(t) * 0.004, -0.020 + side * (cos(t) + 0.8) * 0.004).rotated(a))
	k.extrude(outline, 0.004, Kit.put(0, 0.002, 0, 0, -90), Mats.of("paper", colour), 0.00028)


static func spare(k: Kit) -> void:
	var m := Mats.of("brass")
	var at := Vector3(0, 0, -0.019)
	# The bow fits the same numbered hook upstairs. Walk the section
	# from the underside up the outer wall and back down the bore.
	k.lathe([[0.008, 0.0], [0.015, 0.0], [0.015, 0.003], [0.009, 0.003], [0.008, 0.0]], at, m, 0.0004, 40)
	var tint := k.tint
	k.tint = Color("84603d")
	k.lathe([[0.0130, 0.00296], [0.0129, 0.003028], [0.01250, 0.003028], [0.0124, 0.00296]], at, m, 0.0, 40)
	k.tint = tint
	# One bevel follows the shoulder, all four cuts and the lead-in at
	# the tip. These are millimetres in the plane of the key.
	var blade := []
	for q: Vector2 in [Vector2(-4, -7), Vector2(4, -7), Vector2(4, -3), Vector2(5.4, -1.2),
			Vector2(5.4, 2.1), Vector2(4.0, 2.6), Vector2(4, 13.6),
			Vector2(6.3, 15.2), Vector2(6.3, 16.6), Vector2(3.1, 19),
			Vector2(5.8, 21.2), Vector2(5.8, 22.8), Vector2(4.2, 24.5),
			Vector2(7.8, 27.4), Vector2(7.8, 28.7), Vector2(3.5, 31.1),
			Vector2(6.1, 33.0), Vector2(6.1, 34.0), Vector2(2.0, 37.0),
			Vector2(-2, 37), Vector2(-4, 34.5), Vector2(-4, 2.6), Vector2(-5.4, 2.1),
			Vector2(-5.4, -1.2), Vector2(-4, -3)]:
		blade.append(Vector2(q.x, -q.y) * 0.001)
	k.extrude(blade, 0.00292, Kit.put(0, 0.0015, 0, 0, -90), m, 0.00031)
	for x: float in [-0.00270, -0.00055]:
		k.box(Vector3(0.00074, 0.0006, 0.034), Vector3(x, 0.003, 0.017), m, 0.00019)
	k.tint = Color("684631")
	k.box(Vector3(0.00141, 0.0002, 0.0336), Vector3(-0.001625, 0.00294, 0.017), m, 0.000075)
	k.tint = tint


static func ring(k: Kit) -> void:
	var m := Mats.plain(GOLD, 0.22, 0.89)
	k.lathe([[0.010, 0.0004], [0.012, 0.0005], [0.0123, 0.002], [0.012, 0.0038],
		[0.0107, 0.0043], [0.010, 0.0038], [0.010, 0.0004]], Kit.HERE, m, 0.00035, 40)
	# A hollow setting leaves the crown of the stone clear of the gold.
	var at := Vector3(0.01215, 0, 0)
	k.lathe([[0.0018, -0.0001], [0.00268, 0.0004], [0.00295, 0.0028], [0.00288, 0.0041],
		[0.00265, 0.00431], [0.00219, 0.00431], [0.00210, 0.00055], [0.0018, -0.0001]], at, m, 0.00012, 24)
	var silver := Mats.plain(Color("ede6d8"), 0.21, 0.88)
	k.lathe([[0.00265, 0.00407], [0.00280, 0.00424], [0.00267, 0.00451],
		[0.00228, 0.00455], [0.00220, 0.00409]], at, silver, 0.00007, 24)
	var stone := Mats.plain(Color.WHITE, 0.12, 0.34)
	var tint := k.tint
	var colours := [Color("36b9bb"), Color("18515d"), Color("73dece"), Color("257a87"), Color("164553")]
	for i in 10:
		var a := TAU * i / 10.0
		var b := TAU * (i + 1) / 10.0
		var u := Vector3(cos(a), 0, sin(a))
		var v := Vector3(cos(b), 0, sin(b))
		var bottom := at + Vector3.UP * 0.00431
		var top := at + Vector3.UP * 0.00550
		k.tint = colours[i % colours.size()]
		k.quad(bottom + u * 0.00240, bottom + v * 0.00240, top + v * 0.00132, top + u * 0.00132, stone)
	k.tint = Color("217787")
	k.lathe([[0.00132, 0.00532], [0.00132, 0.00550], [0.0, 0.00550]], at, stone, 0.0, 10)
	k.tint = tint
