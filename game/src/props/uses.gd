class_name Uses
extends RefCounted
## The ready things to use: bowls, spilled milk, scratching, cupboards, nests, the litter box, kneading. Uses.place() hangs them on what the rooms have built.

## what the cat likes to drink from a glass, a mug or the floor, and what it eats from the floor
const DRINKS: Array[StringName] = [&"water", &"milk", &"cereal", &"soup", &"egg"]
const SNACKS: Array[StringName] = [&"cereal", &"kibble", &"crumbs"]


static func place() -> void:
	var tree := World.get_tree()
	for n: Node3D in tree.get_nodes_in_group(&"food_bowl"): Bowl.new(n, &"eat", "Food").put_on(n, Vector3(0, 0.03, 0))
	for n: Node3D in tree.get_nodes_in_group(&"water_bowl"): Bowl.new(n, &"drink", "Water").put_on(n, Vector3(0, 0.04, 0))
	for n: Node3D in tree.get_nodes_in_group(&"litter"): Litter.new().put_on(n, Vector3(0, 0.06, 0), 0.16)
	for d: Dictionary in Plan.nests:
		var n := Nest.new()
		var at: Transform3D = d.at
		var h := World.ray(at.origin + Vector3.UP * 0.25, at.origin + Vector3.DOWN * 0.35)
		if not h.is_empty(): at.origin.y = (h.position as Vector3).y
		n.spot = at
		n.prompt = d.words
		if String(d.words).ends_with("the box"): n.rank = 1.4         # its walls can be scratched, but a box is for sleeping
		n.put_on(World.stage, at.origin + Vector3.UP * 0.05, d.wide)
	for n in _leaves(World.stage): Open.new(n)
	for d: Door in World.house.find_children("*", "Door", true, false) if World.house else []: if d.title != &"front": Hook.new(d)


static func _leaves(n: Node) -> Array[Leaf]:
	var list: Array[Leaf] = []
	if n is Leaf: list.append(n)
	for c in n.get_children(): list.append_array(_leaves(c))
	return list


# =====================================================================  eat and drink
## A bowl of the cat. It gets empty, a human calls fill().
class Bowl extends Interact:
	const LASTS := {&"eat": 16.0, &"drink": 40.0}      ## seconds until a full bowl is empty

	var left := 1.0
	var _looks: Node3D
	var _y := 0.0

	func _init(bowl: Node3D, what: StringName, looks: String) -> void:
		super()
		verb = what
		prompt = "Eat" if what == &"eat" else "Drink"
		rank = 1.6
		name = "Use"
		_looks = bowl.get_node_or_null(looks)

	func can(cat: Cat) -> bool:
		if left < 0.02: return false
		var s: Variant = Interact.around(cat, global_position)
		if s == null: return false
		spot = s
		return true

	func tick(_cat: Cat, dt: float) -> bool:
		time += dt
		if time < 0.35: return true
		var bit := dt / float(LASTS[verb])
		left = maxf(left - bit, 0.0)
		_show()
		Interact.give(&"food" if verb == &"eat" else &"water", bit * 2.0)
		return left > 0.0 and time < 12.0

	func fill(to := 1.0) -> void:
		left = to
		_show()
		Sfx.play(&"kibble" if verb == &"eat" else &"pour", global_position)

	func _show() -> void:
		if _looks == null: return
		_looks.visible = left > 0.02
		if verb == &"eat": _looks.scale = Vector3(lerpf(0.72, 1.0, left), maxf(left, 0.08), lerpf(0.72, 1.0, left))
		else: _looks.position.y = lerpf(-0.028, 0.0, left)


## A glass or a mug that somebody left standing.
class Sip extends Interact:
	var prop: Prop
	var _told := false

	func _init(p: Prop) -> void:
		super()
		prop = p
		verb = &"drink"
		prompt = "Drink from the " + String(p.kind).replace("_", " ")
		rank = 1.2
		put_on(p, Vector3(p.look.box.get_center().x, p.look.box.end.y, p.look.box.get_center().z), 0.06)

	func can(cat: Cat) -> bool:
		if prop.is_broken or prop.carried or prop.holds == "" or prop.global_basis.y.y < 0.9: return false
		var s: Variant = Interact.around(cat, prop.global_position)
		if s == null: return false
		spot = s
		return true

	func tick(_cat: Cat, dt: float) -> bool:
		time += dt
		if prop.is_broken or prop.holds == "" or prop.global_basis.y.y < 0.8: return false
		Interact.give(&"water", dt * 0.06)
		if time > 1.2 and not _told:
			_told = true
			Bus.mischief.emit(&"drank", prop, 4, prop.global_position)
		return time < 6.0


## Something tasty on the floor. The cat licks it up.
class Lick extends Interact:
	var mess: Node3D

	func _init(of: Node3D, what: StringName) -> void:
		super()
		mess = of
		verb = what
		prompt = "Lick it up" if what == &"drink" else "Eat it"
		rank = 1.3
		put_on(of, Vector3.ZERO, 0.16)

	func can(cat: Cat) -> bool:
		if mess is Puddle and (mess as Puddle).surf in [&"carpet", &"fabric"]: return false
		var p := (mess as Puddle).nearest(cat.global_position) if mess is Puddle else mess.global_position
		if mess is Grains: p.y = cat.ray(p + Vector3.UP * 0.05, p + Vector3.DOWN * 3.0).get("position", p).y
		var s: Variant = Interact.around(cat, p)
		if s == null: return false
		spot = s
		mouth = p
		return true

	func tick(_cat: Cat, dt: float) -> bool:
		time += dt
		if time < 0.35: return true
		Interact.give(&"water" if verb == &"drink" else &"food", dt * 0.05)
		return not mess.call(&"clean", dt * 0.055) and time < 14.0


# =====================================================================  claws and paws
## The surface in front of the cat, if it is marked with "scratch". CatUse keeps one of these and asks it all the time.
class Scratch extends Interact:
	var thing: Node3D                ## the solid body
	var piece: Node                  ## what carries the mark
	var at := Vector3.ZERO
	var normal := Vector3.BACK
	var _next := 0.0
	var _strokes := 0

	func _init() -> void:
		super()
		verb = &"scratch"
		prompt = "Scratch"
		rank = 1.1

	func can(cat: Cat) -> bool:
		var x := cat.global_transform
		var low := cat.ray(x * Vector3(0, 0.20, 0.02), x * Vector3(0, 0.20, -0.44))
		if low.is_empty() or absf((low.normal as Vector3).y) > 0.45: return false
		piece = Interact.marked(low.collider, &"scratch")
		if piece == null: return false
		var high := cat.ray(x * Vector3(0, 0.35, 0.02), x * Vector3(0, 0.35, -0.52))
		if high.is_empty(): return false
		thing = low.collider
		at = low.position
		normal = Vector3((low.normal as Vector3).x, 0.0, (low.normal as Vector3).z).normalized()
		var p := at + normal * 0.17
		p.y = cat.global_position.y
		var ground := cat.ray(p + Vector3.UP * 0.14, p + Vector3.DOWN * 0.10)          # a scratching post stands on a board
		if ground.is_empty(): return false
		p.y = (ground.position as Vector3).y
		spot = Transform3D(Basis(Vector3.UP, atan2(normal.x, normal.z)), p)
		return cat.finder._room_at(p + Vector3.UP * 0.005)

	func is_allowed() -> bool:
		return is_instance_valid(thing) and thing.is_in_group(&"climbable")

	func begin(cat: Cat) -> void:
		super(cat)
		_next = 0.30
		_strokes = 0

	func tick(cat: Cat, dt: float) -> bool:
		time += dt
		_next -= dt
		if not is_instance_valid(thing): return false
		if _next > 0.0: return time < 6.5
		_next = 0.40                                            # as often as the paws pull, see CatMotionActs
		_strokes += 1
		var across := Vector3.UP.cross(normal) * (0.04 if _strokes % 2 == 0 else -0.04)
		var q := Vector3(at.x, cat.global_position.y + 0.39, at.z) + across
		ClawMarks.add(q, normal)
		if piece.has_meta(&"claws"): LivingSofa.scratch(piece, 0.05)
		var tone: Variant = thing.get_meta(&"gi") if thing.has_meta(&"gi") else null
		Grains.burst(&"fluff", q + normal * 0.012, 4, 0.32, (tone as Color).lerp(Color.WHITE, 0.25) if tone is Color else Color(0.75, 0.72, 0.68))
		Interact.give(&"claws", 0.09)
		World.noise(q, 0.16, &"scratch", thing)
		if _strokes == 3:
			if is_allowed(): Bus.cute.emit(&"scratch_post", q, 0.4)
			else: Bus.mischief.emit(&"scratched", thing, 6, q)
		return time < 6.5


## A door or a drawer that is shut: the cat hooks a paw behind the edge and pulls, again and again, until it gives way.
class Open extends Interact:
	const WORDS := {&"drawer": "drawer", &"fridge": "refrigerator", &"wardrobe": "wardrobe", &"washer_door": "round door", &"oven": "oven", &"cupboard": "cupboard"}
	const PULL := 0.62               ## seconds from one pull to the next

	var leaf: Leaf
	var grip := Vector3.ZERO
	var _way := Vector3.FORWARD
	var _pulls := 0
	var _hit := false

	func _init(of: Leaf) -> void:
		super()
		leaf = of
		verb = &"open"
		prompt = "Open the %s" % WORDS.get(StringName(of.sound), "door")
		rank = 0.75
		put_on(of, of.handle, 0.12)
		position.y = _grip_height(of)

	## A cat takes the free edge as low as it can, not the handle of the people. Everything is measured in the space of the leaf.
	func _grip_height(of: Leaf) -> float:
		var low := INF
		for c in of.get_children():
			if c is CollisionShape3D and (c as CollisionShape3D).shape is BoxShape3D: low = minf(low, (c as CollisionShape3D).position.y - ((c as CollisionShape3D).shape as BoxShape3D).size.y * 0.5)
		return minf(of.handle.y, low + 0.16) if low < INF and absf(of.global_basis.y.y) > 0.9 else of.handle.y

	func can(cat: Cat) -> bool:
		if leaf.locked or leaf.amount > 0.10 or leaf.is_moving(): return false
		var axis := (leaf.global_basis * leaf._axis).normalized()
		grip = global_position
		_way = axis if leaf.slides else axis.cross(grip - leaf.global_position).normalized()
		if absf(_way.y) > 0.4: return false                        # a lid
		var to := cat.global_position - grip
		if to.dot(_way) < 0.02: return false                       # the cat is behind it
		var at := grip + _way * 0.27
		var h := cat.ray(Vector3(at.x, grip.y + 0.02, at.z), Vector3(at.x, grip.y - 0.36, at.z))
		if h.is_empty() or grip.y - (h.position as Vector3).y < 0.03: return false
		at.y = (h.position as Vector3).y
		if not cat.finder._room_at(at + Vector3.UP * 0.005): return false
		spot = Transform3D(Basis(Vector3.UP, atan2(_way.x, _way.z)), at)
		return true

	func begin(cat: Cat) -> void:
		super(cat)
		_pulls = 0
		_hit = false
		pose = &"stand"

	func tick(cat: Cat, dt: float) -> bool:
		time += dt
		var w := fposmod(time, PULL)
		var motion := cat.get_node_or_null("Motion") as CatMotion
		if motion: motion.paw_target = grip
		pose = &"swat" if w > 0.10 and w < 0.52 else &"stand"
		if w < 0.10: _hit = false
		if w > 0.28 and not _hit:
			_hit = true
			_pulls += 1
			leaf.pry(0.16 + 0.17 * _pulls)                         # it finds out how it works
			Sfx.impact(&"skin", World.surface(leaf, &"wood"), 0.9, grip, 0.1)
			World.noise(grip, 0.14, &"rattle", leaf)
		if leaf.amount > 0.05 and w > 0.5:
			Bus.mischief.emit(&"opened", leaf, 3, grip)
			return false
		return _pulls < 6 or w < 0.5

	func end(cat: Cat) -> void:
		pose = &""
		var motion := cat.get_node_or_null("Motion") as CatMotion
		if motion: motion.paw_target = null


## The box with the litter: dig, sit, cover it up.
class Litter extends Interact:
	const MOST := 14                 ## little heaps around the box, the oldest one goes first
	static var _dug: Array = []
	var _next := 0.0

	func _init() -> void:
		super()
		verb = &"litter"
		prompt = "Use the litter"
		rank = 1.1

	func can(cat: Cat) -> bool:
		var h := cat.ray(global_position + Vector3.UP * 0.2, global_position + Vector3.DOWN * 0.2)
		if h.is_empty(): return false
		spot = Transform3D(Basis(Vector3.UP, get_parent_node_3d().global_rotation.y), h.position)
		return true

	func tick(cat: Cat, dt: float) -> bool:
		time += dt
		pose = &"dig" if time < 2.6 or time > 5.4 else &"sit"
		_next -= dt
		if pose == &"dig" and _next <= 0.0:
			_next = 0.52
			var g := Grains.burst(&"litter", cat.global_transform * Vector3(0, 0.03, -0.12), 7, 0.55)
			g.add_to_group(&"mess")
			_dug = _dug.filter(func(o: Variant) -> bool: return is_instance_valid(o))
			_dug.append(g)
			if _dug.size() > MOST: (_dug.pop_front() as Node).queue_free()
		if time > 8.0: Interact.give(&"litter", 1.0)
		return time < 8.0


## A room door opens towards the room. A cat inside only pushes it shut, so it hooks a paw around the free edge and pulls. It stands beside the way of the leaf.
class Hook extends Interact:
	const PULLS := 3

	var door: Door
	var _pulls := 0

	func _init(of: Door) -> void:
		super()
		door = of
		verb = &"open"
		prompt = "Pull the door open"
		rank = 0.95
		put_on(World.stage, of.pose_at(0.0) * Vector3(of.wide, 0.12, 0.0), 0.16)

	func can(cat: Cat) -> bool:
		if door.locked or door.angle > 0.6 or absf(door.speed) > 0.1: return false
		var shut := door.pose_at(0.0)
		var into := door.pose_at(PI * 0.5).basis.x
		if (cat.global_position - shut.origin).dot(into) < 0.03: return false             # from outside the head opens it
		for beside: float in [0.17, 0.10]:
			var at := shut.origin + shut.basis.x * (door.wide + beside) + into * 0.24
			at.y = 0.0
			if not cat.finder._room_at(at + Vector3.UP * 0.005): continue
			var way := global_position - at
			spot = Transform3D(Basis(Vector3.UP, atan2(-way.x, -way.z)), at)
			return true
		return false

	func begin(cat: Cat) -> void:
		super(cat)
		_pulls = 0
		pose = &"stand"

	func tick(cat: Cat, dt: float) -> bool:
		time += dt
		var w := fposmod(time, Open.PULL)
		var motion := cat.get_node_or_null("Motion") as CatMotion
		if motion: motion.paw_target = global_position
		pose = &"swat" if w > 0.10 and w < 0.52 else &"stand"
		if w > 0.28 and _pulls < int(time / Open.PULL) + 1:
			_pulls += 1
			if _pulls < PULLS: door.open_to(rad_to_deg(door.angle) + 4.0)          # it rattles, then it comes
			else: door.open_to(72.0, 2.2)
			Sfx.impact(&"skin", &"wood", 0.9, global_position, 0.1)
			World.noise(global_position, 0.14, &"rattle", door)
		return time < Open.PULL * PULLS

	func end(cat: Cat) -> void:
		pose = &""
		var motion := cat.get_node_or_null("Motion") as CatMotion
		if motion: motion.paw_target = null


# =====================================================================  comfort
## A good place to sleep: a box, a basket, a bed. The rooms name them with Plan.nest().
class Nest extends Interact:
	func _init() -> void:
		super()
		verb = &"nap"
		prompt = "Curl up"
		rank = 0.9

	func can(cat: Cat) -> bool:
		var d := spot.origin - cat.global_position
		if absf(d.y) < 0.09 and not cat.acts.is_walled(spot.origin): return true
		return cat.finder.on_top(cat.global_position, spot.origin, null, Vector3(d.x, 0, d.z).normalized(), true, true) != null

	func tick(_cat: Cat, dt: float) -> bool:
		time += dt
		pose = &"loaf" if time < 2.2 else &"sleep"
		Interact.give(&"comfort", dt * 0.05)
		return true


## Milk tread on everything soft. CatUse offers it when nothing else is near.
class Knead extends Interact:
	var _next := 0.0

	func _init() -> void:
		super()
		verb = &"knead"
		prompt = "Knead"
		pose = &"knead"
		rank = 0.2

	func can(cat: Cat) -> bool:
		spot = cat.global_transform
		return cat.floor_surf == &"fabric" and absf(cat.speed) < 0.3

	func begin(cat: Cat) -> void:
		super(cat)
		_next = 1.5

	func tick(cat: Cat, dt: float) -> bool:
		time += dt
		_next -= dt
		if _next <= 0.0:
			_next = 1.15
			Sfx.play(&"knead", cat.global_transform * Vector3(0, 0.02, -0.12))
			Bus.cute.emit(&"knead", cat.global_position, 0.25)
			Interact.give(&"comfort", 0.05)
		return time < 16.0
