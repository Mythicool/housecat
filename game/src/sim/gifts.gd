class_name Gifts
extends RefCounted
## What comes into the house for big plans: Robin buys it or leaves it lying around. give(id) builds it once, also when a saved life is opened again. Clothes only become free to choose, see dress().

const LIST := {
	"box": "a big box. Empty. Perfect", "box2": "another box, for the other end of the day", "toys": "new toys. Robin hopes you will play with them", "toys2": "more toys. Robin still hopes", "toys3": "a present for your presents",
	"tunnel": "a tunnel. It leads from here to there", "tunnel2": "a second tunnel. Now there is traffic", "perch": "a warm shelf above the office radiator", "tree": "a new cat tree in the bedroom, with a view",
	"hat": "a red hat. You did not ask for it", "crown": "a paper crown. About time", "collar_blue": "a blue collar, for a captain", "collar_green": "a green collar, like seaweed", "collar_gold": "a golden collar, bought with nerves", "collar_orange": "an orange collar. It can be seen from space", "collar_violet": "a violet collar, for a cat of influence", "collar_silver": "a silver collar, aerodynamic", "collar_black": "a black collar. No more questions",
	"collar_none": "no collar. Robin has given up",
}
const COLLARS := {&"red": Color(0.42, 0.105, 0.115), &"blue": Color(0.09, 0.17, 0.42), &"green": Color(0.08, 0.30, 0.17), &"gold": Color(0.62, 0.42, 0.10),
	&"orange": Color(0.72, 0.22, 0.03), &"violet": Color(0.24, 0.10, 0.40), &"silver": Color(0.52, 0.54, 0.57), &"black": Color(0.035, 0.035, 0.04)}
const DETAILS := preload("res://src/house/furniture/office_details.gd")

static var _worn: BoneAttachment3D
static var _told := false


## Once after all gifts of a moment: the light and the floor map of Robin look at the house again.
static func _tell_others() -> void:
	_told = false
	if World.light: World.light.call(&"refresh")
	if World.human and World.human.has_method(&"learn_house"): World.human.call(&"learn_house")


static func give(id: String) -> void:
	match id:
		"box": _box(&"living", 1)
		"box2": _box(&"hall", 2)
		"toys": _toys([&"toy_mouse", &"ball", &"spring", &"feather"])
		"toys2": _toys([&"yarn_ball", &"ball", &"toy_mouse", &"hair_tie", &"feather"])
		"toys3": _toys([&"rubber_duck", &"spring", &"spring", &"yarn_ball"])
		"tunnel": _tunnel(&"living", Color(0.20, 0.42, 0.48))
		"tunnel2": _tunnel(&"bedroom", Color(0.62, 0.30, 0.22))
		"perch": _perch()
		"tree": _tree()
		_: return
	if not _told: _tell_others.call_deferred()
	_told = true


# --- places ---

## A free place on the floor beside a wall. null when the room is full.
static func _place(room: StringName, wide: Vector3, turn: int) -> Variant:
	var r: Rect2 = Plan.ROOMS[room]
	var shape := BoxShape3D.new()
	shape.size = wide + Vector3(0.10, 0.0, 0.10)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.collision_mask = World.SOLID | World.L_PROPS | World.L_HUMAN | World.L_CAT
	var best: Variant = null
	var top := -INF
	var rnd := RandomNumberGenerator.new()
	rnd.seed = turn * 77
	for x in range(1, int(r.size.x / 0.2)):
		for z in range(1, int(r.size.y / 0.2)):
			var p := Vector3(r.position.x + x * 0.2, 0.0, r.position.y + z * 0.2)
			var side := minf(minf(p.x - r.position.x - wide.x * 0.5, r.end.x - p.x - wide.x * 0.5), minf(p.z - r.position.y - wide.z * 0.5, r.end.y - p.z - wide.z * 0.5))
			if side < 0.04 or _near_door(p, maxf(wide.x, wide.z) * 0.5 + 0.35): continue
			var score := rnd.randf() * 0.3 - side
			if score < top: continue
			q.transform.origin = p + Vector3.UP * (wide.y * 0.5 + 0.03)
			if not World.stage.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty(): continue
			top = score
			best = p
	return best


static func _near_door(p: Vector3, reach: float) -> bool:
	for o: Dictionary in Plan.OPENINGS.values():
		if o.kind == "window": continue
		var mid: float = (o.from + o.to) * 0.5
		var at := Vector3(mid, 0, o.at) if o.run == "x" else Vector3(o.at, 0, mid)
		if at.distance_to(p) < reach + (o.to - o.from) * 0.5: return true
	return false


static func _root(title: String, room: StringName) -> Node3D:
	var n := Node3D.new()
	n.name = title
	World.stage.add_child(n)
	if World.house and World.house.get("view"): World.house.view.attach(room, n)
	return n


static func _nest(at: Transform3D, words: String, wide: float) -> void:
	var n := Uses.Nest.new()
	n.spot = at
	n.prompt = words
	n.put_on(World.stage, at.origin + Vector3.UP * 0.05, wide)


# --- things ---

static func _box(room: StringName, turn: int) -> void:
	var at: Variant = _place(room, Vector3(0.60, 0.40, 0.56), turn)
	if at == null or World.get_tree().get_nodes_in_group(&"gift_box").size() >= 4: return
	var root := _root("GiftBox", room)
	root.add_to_group(&"gift_box")
	DETAILS._box(root, Transform3D(Basis(), at), Vector3(0.58, 0.36, 0.55), true)
	_nest(Transform3D(Basis(Vector3.UP, 0.7), (at as Vector3) + Vector3.UP * 0.02), "Curl up in the box", 0.42)


static func _toys(kinds: Array) -> void:
	var at: Variant = _place(&"living", Vector3(0.5, 0.2, 0.5), 5)
	if at == null: at = Vector3(-2.6, 0, 2.2)
	for i in kinds.size(): Props.make(kinds[i], Kit.put((at as Vector3).x + cos(i * 1.7) * 0.16, 0.03, (at as Vector3).z + sin(i * 1.7) * 0.16, i * 70.0), {}, false)


## Cloth over wire rings, 90 cm long. Thin boards all around it are the body, so a cat can walk through.
static func _tunnel(room: StringName, tint: Color) -> void:
	var at: Variant = _place(room, Vector3(0.44, 0.40, 1.0), 9)
	if at == null: return
	var root := _root("Tunnel", room)
	var k := Kit.new()
	k.frame = Transform3D(Basis(), at)
	var cloth := KitchenParts.m(k, &"cotton", tint)
	k.sheet(40, 48, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var r := 0.185 - 0.011 * absf(sin(v * PI * 6.0))
		return Vector3(sin(a) * r, maxf(0.19 - cos(a) * r, 0.006), (v - 0.5) * 0.92), Transform3D.IDENTITY, cloth, Vector2(1.16, 0.92), 0.003)
	for i in 7:
		var ring := []
		for j in 25: ring.append(Vector3(sin(j * TAU / 24.0) * 0.187, maxf(0.19 - cos(j * TAU / 24.0) * 0.187, 0.008), (i / 6.0 - 0.5) * 0.92))
		k.tube(ring, 0.0045, Transform3D.IDENTITY, KitchenParts.m(k, &"cotton", tint.darkened(0.45)))
	k.build(root, "Tunnel")
	for side: float in [-1.0, 1.0]: Kit.solid(root, Vector3(0.02, 0.24, 0.92), k.frame * Kit.put(side * 0.195, 0.18, 0), &"fabric", tint)
	Kit.solid(root, Vector3(0.24, 0.02, 0.92), k.frame * Kit.put(0, 0.375, 0), &"fabric", tint)
	_nest(Transform3D(Basis(), (at as Vector3) + Vector3.UP * 0.012), "Curl up in the tunnel", 0.30)


static func _perch() -> void:
	var root := _root("Perch", &"office")
	var k := Kit.new()
	var at := Transform3D(Basis(), Vector3(6.42, 0.70, -2.9))
	k.slab(Vector3(0.36, 0.022, 0.80), 0.05, at, KitchenParts.m(k, &"birch", Color.WHITE))
	k.pillow(Vector3(0.33, 0.06, 0.74), at * Kit.put(0, 0.012, 0), KitchenParts.m(k, &"knit", Color(0.72, 0.62, 0.50)))
	for z: float in [-0.3, 0.3]: k.box(Vector3(0.30, 0.03, 0.02), at * Kit.put(0.01, -0.03, z), KitchenParts.m(k, &"black_metal", Color.WHITE), 0.002)
	k.build(root, "Perch")
	var body := Kit.solid(root, Vector3(0.36, 0.06, 0.80), at * Kit.put(0, 0.015, 0), &"fabric", Color(0.72, 0.62, 0.50))
	body.set_meta("warm", true)
	_nest(at * Kit.put(-0.01, 0.05, 0), "Curl up on the warm shelf", 0.26)


## Two posts, three boards. 1.55 m high.
static func _tree() -> void:
	var at: Variant = _place(&"bedroom", Vector3(0.62, 1.7, 0.56), 3)
	if at == null: return
	var root := _root("NewCatTree", &"bedroom")
	var k := Kit.new()
	k.frame = Transform3D(Basis(), at)
	var plush := Color(0.56, 0.54, 0.50)
	for b: Array in [[0.0, 0.0, 0.60, 0.52], [0.09, 0.62, 0.38, 0.40], [-0.10, 1.10, 0.38, 0.42], [0.06, 1.52, 0.46, 0.44]]:
		var size := Vector3(b[2], 0.036, b[3])
		var p := Kit.put(b[0], float(b[1]) + 0.018, 0)
		k.slab(size, 0.05, p, KitchenParts.m(k, &"carpet", plush))
		Kit.solid(root, size, k.frame * p, &"carpet", plush)
	for s: Array in [[0.16, 0.036, 1.50], [-0.18, 0.036, 1.08]]:
		var high := float(s[2]) - float(s[1])
		var mid := Kit.put(s[0], float(s[1]) + high * 0.5, 0.0)
		k.cylinder(0.045, high, Kit.put(s[0], s[1], 0), KitchenParts.m(k, &"sisal", Color.WHITE))
		var body := Kit.solid(root, Vector3(0.08, high, 0.08), k.frame * mid, &"carpet", Color(0.70, 0.60, 0.42))
		body.add_to_group(&"climbable")
		body.set_meta("scratch", true)
	k.build(root, "NewCatTree")
	_nest(k.frame * Kit.put(0.06, 1.56, 0, 90), "Curl up on top of it all", 0.26)


# --- clothes ---

## collar: red blue green gold none. head: none hat crown.
static func dress(collar: StringName, head: StringName) -> void:
	if World.cat == null or not World.cat.has_meta("body"): return
	var b := World.cat.get_meta("body") as CatBody
	if b == null: return
	b.collar = collar != &"none"
	if COLLARS.has(collar): b._give(b.extras, {"collar_color": COLLARS[collar]})
	if is_instance_valid(_worn): _worn.queue_free()
	_worn = null
	if head == &"none": return
	_worn = BoneAttachment3D.new()
	b.skel.add_child(_worn)
	_worn.bone_name = "head"
	var k := Kit.new()
	if head == &"hat":
		var red := KitchenParts.m(k, &"cotton", Color(0.62, 0.05, 0.06))
		var wool := KitchenParts.m(k, &"terry", Color(0.96, 0.95, 0.92))
		var spine := []
		for i in 9: spine.append(Vector3(0.040 * pow(i / 8.0, 2.0), 0.056 * sin(i / 8.0 * 2.35), 0.030 * pow(i / 8.0, 2.0)))
		var thick := []
		for i in 9: thick.append(lerpf(0.030, 0.005, pow(i / 8.0, 0.8)))
		k.tube(spine, thick, HAT, red)
		var ring := []
		for i in 25: ring.append(Vector3(cos(i * TAU / 24.0) * 0.029, 0.002, sin(i * TAU / 24.0) * 0.029))
		k.tube(ring, 0.0075, HAT, wool)
		k.sphere(0.0105, HAT * Transform3D(Basis(), spine[8]), wool)
	else:
		var gold := KitchenParts.m(k, &"paper", Color(0.93, 0.70, 0.18))
		k.sheet(49, 6, func(u: float, v: float) -> Vector3:
			var tip := 0.018 + 0.016 * absf(fposmod(u * 7.0, 1.0) * 2.0 - 1.0)
			return Vector3(cos(u * TAU) * 0.033, v * tip, sin(u * TAU) * 0.033), HAT, gold, Vector2(0.2, 0.04), 0.0006)
	k.build(_worn, "Hat")
const HAT := Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0.985, 0.174), Vector3(0, -0.174, 0.985)), Vector3(0.0, 0.046, -0.028))
