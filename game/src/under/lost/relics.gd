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
	var perch := Giant.stand(under.call(&"zone", &"vinyl"), &"coin", 10.0, f)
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
				piece(k, BRICK)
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
	if in_hall:
		Props.leave_room(p)
		p.visible = true
	return p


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
	k.lathe([[0.008, 0.0], [0.009, 0.003], [0.015, 0.003], [0.015, 0.0], [0.008, 0.0]], Vector3(0, 0, -0.019), m, 0.0004, 28)
	k.box(Vector3(0.008, 0.003, 0.044), Vector3(0, 0.0015, 0.015), m, 0.0004)
	k.box(Vector3(0.0012, 0.0006, 0.034), Vector3(-0.002, 0.003, 0.017), m, 0.0002)
	for i in 4:
		var w := 0.004 if i == 2 else 0.0025
		k.box(Vector3(w, 0.0028, 0.003), Vector3(0.0038 + w * 0.5, 0.0015, 0.016 + i * 0.006), m, 0.0003)


static func ring(k: Kit) -> void:
	var m := Mats.plain(GOLD, 0.22, 0.89)
	k.lathe([[0.010, 0.0004], [0.010, 0.0038], [0.0107, 0.0043], [0.012, 0.0038], [0.0123, 0.002], [0.012, 0.0005], [0.010, 0.0004]], Kit.HERE, m, 0.00035, 40)
	k.sphere(Vector3(0.003, 0.0026, 0.003), Vector3(0.012, 0.0025, 0), m, 12)
	k.sphere(Vector3(0.0021, 0.0022, 0.0021), Vector3(0.013, 0.0033, 0), Mats.plain(Color("4c98a7"), 0.1, 0.46), 8)
