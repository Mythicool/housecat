extends RefCounted
## The wrapping stays identical on the shelf. Inside, each toy has its own
## footprint, including the five successively smaller cartons.
const Steel := preload("res://src/depot/steel.gd")
const GOODS := [&"button", &"bell", &"motor", &"paper", &"nest"]
const TITLES := ["a little STOP button", "a service bell", "the smallest mover", "packing peanuts", "a smaller box"]
const SMALL := Vector3(0.121, 0.081, 0.088)
const SIZES := [Vector3(0.126, 0.058, 0.118), Vector3(0.116, 0.084, 0.116),
	Vector3(0.14, 0.056, 0.18), Vector3(0.122, 0.063, 0.092), SMALL]
const RED := Color("c82a23")
const CREAM := Color("fff2cd")


class TinySeat extends Uses.Nest:
	func can(cat: Cat) -> bool:
		var p := get_parent() as Prop
		if not p.rests() or p.global_basis.y.y < 0.85: return false
		spot = Transform3D(Basis(Vector3.UP, cat.yaw), global_position)
		return super(cat)

	func begin(cat: Cat) -> void:
		super(cat)
		Bus.trick.emit(&"depot_fits", "It fits.", 15, global_position)


## The normal parcel has 55 mm arrows and a 20 mm curled corner. Shrink
## those with the board. Keep the small parcel's bounds and physics shapes
## and use a separate Depot look so other rooms retain their own wrapping.
static func _wrapped(at: Transform3D, size: Vector3, title: String) -> Prop:
	var options := {"size": size, "depot": "miniature", "title": title}
	var look := PropLooks.of(&"parcel", options)
	var printed := PropLooks.of(&"parcel", {"size": SMALL * 3.0})
	if look.mesh != printed.mesh:
		look.mesh = printed.mesh
		look.shade = printed.shade
		look.dark_v = printed.dark_v
		look.dark_tri = printed.dark_tri
		look.dark_body = printed.dark_body
		look.fit = size / printed.mesh.get_aabb().size
	return Props.make(&"parcel", at, options)


static func wrap(i: int, at: Transform3D) -> Prop:
	var p := _wrapped(at, SMALL, "a small surprise")
	p.mass = 0.047
	p.can_carry = true
	p.breaks_at = 0.0
	# The house automatically sticks a full-size FRAGILE ticket on a parcel.
	# A tiny gift must not start the sticky-paw minigame when it is unwrapped.
	p.set_meta(&"peeled", true)
	p.set_meta(&"surprise", i)
	return p


static func open(i: int, at: Transform3D, depth: int) -> Prop:
	var size: Vector3 = SIZES[i]
	var title: String = TITLES[i]
	if i == 4:
		size *= pow(0.775, depth)
		title = "a ring box" if depth == 5 else "a smaller box (%d/5)" % depth
	var p := _wrapped(at, size, title) if i == 4 and depth < 5 else Props.make(&"parcel", at, {"size": size, "title": title})
	p.mass = [0.18, 0.15, 0.19, 0.04, 0.027][i]
	p.can_carry = true
	p.breaks_at = 0.0
	p.set_meta(&"peeled", true)
	if i != 2:
		p.axis_lock_angular_x = true
		p.axis_lock_angular_z = true
		p.linear_damp = 1.1
	p.set_meta(&"depot_gift", i)
	p.set_meta(&"depth", depth)
	if i == 4 and depth < 5: return p
	for child in p.get_children():
		if child is MeshInstance3D: child.hide()
	match i:
		0: _stop(p)
		1: _chime(p)
		3: _spill_box(p)
		4: _ring_box(p, size)
	return p


static func _stop(p: Prop) -> void:
	var k := Kit.new()
	k.box(Vector3(0.126, 0.021, 0.118), Vector3.UP * 0.0105, Steel.stripes(), 0.006)
	k.box(Vector3(0.12, 0.006, 0.112), Vector3.UP * 0.023, Steel.paint(Steel.YELLOW), 0.002)
	k.cylinder(0.047, 0.01, Vector3.UP * 0.026, Steel.rubber())
	for x: float in [-0.05, 0.05]:
		for z: float in [-0.042, 0.042]:
			k.cylinder(0.0036, 0.0018, Vector3(x, 0.026, z), Steel.bare())
	k.build(p, "Switch")
	k = Kit.new()
	k.lathe([[0,0.029],[0.029,0.029],[0.029,0.039],[0.046,0.042],[0.046,0.055],[0.042,0.058],[0,0.058]], Kit.HERE, Mats.of("gloss", RED), 0.0018, 32)
	var button := k.build(p, "Press")
	Steel.sign(button, "STOP", Kit.put(0, 0.0583, 0, 0, -90), Vector2(0.065, 0.026), CREAM, RED)
	k = Kit.new()
	k.cylinder(0.004, 0.003, Vector3(0, 0.026, 0.05), Steel.screen(Color("77ffaf"), 1.8))
	k.build(p, "Ready")


static func _chime(p: Prop) -> void:
	var k := Kit.new()
	k.lathe([[0,0],[0.055,0],[0.058,0.006],[0.056,0.012],[0.045,0.017],[0,0.017]], Kit.HERE, Steel.paint(Steel.BLUE), 0.002, 32)
	k.lathe([[0.05,0.018],[0.054,0.019],[0.052,0.025],[0.048,0.041],[0.037,0.055],[0.021,0.064],[0.01,0.066],[0,0.066]], Kit.HERE, Mats.of("brass"), 0.003, 32)
	k.cylinder(0.010, 0.003, Vector3.UP * 0.066, Steel.rubber())
	k.build(p, "Bell")
	k = Kit.new()
	k.cylinder(0.004, 0.018, Vector3.UP * 0.062, Steel.bare())
	k.cylinder(0.015, 0.006, Vector3.UP * 0.078, Steel.paint(Steel.ORANGE))
	k.build(p, "Press")


static func _spill_box(p: Prop) -> void:
	var k := Kit.new()
	var card := Mats.of("cardboard", Color("bd8752"))
	k.box(Vector3(0.122, 0.003, 0.092), Vector3.UP * 0.0015, card)
	for side: float in [-1, 1]:
		k.box(Vector3(0.003, 0.062, 0.092), Vector3(0.0595 * side, 0.032, 0), card)
		k.box(Vector3(0.116, 0.062, 0.003), Vector3(0, 0.032, 0.0445 * side), card)
		k.box(Vector3(0.116, 0.002, 0.032), Kit.put(0, 0.057, 0.060 * side, 0, side * 22), card)
	k.build(p, "Empty")
	Steel.sign(p, "FOAM", Kit.put(0, 0.034, 0.0463), Vector2(0.069, 0.027), Steel.BLUE, CREAM)


static func _ring_box(p: Prop, size: Vector3) -> void:
	var k := Kit.new()
	var felt := Mats.of("velvet", Color("763049"))
	k.box(size * Vector3(1, 0.8, 1), Vector3.UP * size.y * 0.4, felt, 0.002)
	k.box(size * Vector3(1, 0.12, 1), Kit.put(0, size.y * 1.21, -size.z * 0.61, 0, -77), felt, 0.001)
	k.lathe([[0.008,0],[0.0098,0],[0.0098,0.003],[0.008,0.003],[0.008,0]], Vector3.UP * size.y * 0.8, Mats.of("brass"), 0.0006, 24)
	k.sphere(0.0027, Vector3(0, size.y * 0.8 + 0.003, 0.009), Steel.screen(CREAM, 0.75))
	k.build(p, "JustRight")
	var seat := TinySeat.new()
	seat.prompt = "If I fits"
	seat.rank = 1.8
	seat.put_on(p, Vector3.UP * size.y, 0.12)


static func push(p: Prop) -> void:
	var cap := p.get_node(^"Press") as Node3D
	var t := cap.create_tween()
	t.tween_property(cap, "position:y", -0.009, 0.045)
	t.tween_property(cap, "position:y", 0.0, 0.23).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
