extends RefCounted
## Broken things in their own big pieces. The saw of the house (PropShards) cuts them out of the real wall of the thing, so a broken mug is that mug, with its curve, its colour and its raw edge.
##   await Pieces.prepare(desk, &"mug", o)          cuts them beside the game. desk has breath() and aside(work), as the place itself
##   Pieces.of(&"mug", o)                           the pieces, large ones first. [] = this kind has no wall that breaks
##   Pieces.fling(parent, &"mug", o, 10.0, at)      they fly apart, with a weight, and the cat climbs on what comes to rest
##   Pieces.lay(...)                                they lie still, one mesh for all of them

const Giant := preload("res://src/under/giant.gd")
const MOST := 9                  ## of one thing. The crumbs stay upstairs

class Set:
	var list: Array = []                       ## PropShards.Piece
	var skins: Array[Material] = []            ## wall, raw edge, and what stayed in one piece

static var _made := {}


static func _key(kind: StringName, o: Dictionary) -> String: return "%s|%s" % [kind, o]


static func prepare(desk: Node, kind: StringName, o: Dictionary) -> void:
	var key := _key(kind, o)
	if _made.has(key): return
	var s := Set.new()
	var wall := PropWalls.of(kind, o)
	if wall.has("out"):          # the glass of a picture frame is a pane, and the frame itself does not break
		var p := Prop.new()
		p.setup(kind, o)
		var fit := PropShards._fit(p, wall)
		var mats := PropShards._mats(p)
		p.free()
		await Giant.age(desk, mats, {"dust": 0.35})
		for m in mats: s.skins.append(Giant.old(m, Color.WHITE, 1.0, {"dust": 0.35}))
		await desk.call(&"aside", func() -> void: s.list = PropShards._cut(wall, fit, kind))
		s.list.sort_custom(func(a: Variant, b: Variant) -> bool: return a.mesh.get_aabb().size.length() > b.mesh.get_aabb().size.length())
		s.list = s.list.slice(0, MOST)
	_made[key] = s


static func of(kind: StringName, o: Dictionary) -> Array:
	var s: Set = _made.get(_key(kind, o))
	return s.list if s else []


static func _skin(s: Set, piece: Variant, surface: int) -> Material: return s.skins[surface] if piece.mass > 0.0 else s.skins[2]


## The same shape, grown and turned. A body with a scale does not work in Jolt.
static func _shape(piece: Variant, x: Transform3D) -> ConvexPolygonShape3D:
	var h := ConvexPolygonShape3D.new()
	h.points = x * (piece.shape as ConvexPolygonShape3D).points
	return h


## Out of the whole thing at this place. They come to rest within some seconds, then settle() makes ground of them.
static func fling(parent: Node, kind: StringName, o: Dictionary, times: float, at: Transform3D) -> Array[RigidBody3D]:
	var out: Array[RigidBody3D] = []
	var s: Set = _made.get(_key(kind, o))
	if s == null: return out
	var grow := Transform3D(Basis.from_scale(Vector3.ONE * times), Vector3.ZERO)
	var skin := PhysicsMaterial.new()
	skin.friction = 0.7
	skin.bounce = 0.12
	for piece: Variant in s.list:
		var b := RigidBody3D.new()
		b.name = "Piece"
		b.collision_layer = 0
		b.collision_mask = World.SOLID
		b.mass = 1.2
		b.gravity_scale = 0.5
		b.angular_damp = 1.1
		b.linear_damp = 0.25
		b.physics_material_override = skin
		var c := CollisionShape3D.new()
		c.shape = _shape(piece, grow)
		b.add_child(c)
		var m := MeshInstance3D.new()
		m.mesh = piece.mesh
		m.transform = grow
		m.visibility_range_end = 24.0
		for i in piece.mesh.get_surface_count(): m.set_surface_override_material(i, _skin(s, piece, i))
		b.add_child(m)
		Kit.mark(b, &"glass" if kind in [&"glass", &"wine_glass", &"bottle", &"jar"] else &"ceramic")
		b.set_meta(&"dust", 0.3)
		b.transform = at.orthonormalized().translated_local(piece.center * times)
		var way: Vector3 = at.basis * (piece.center * Vector3(1, 0, 1))
		b.linear_velocity = way.normalized() * randf_range(0.7, 1.9) + Vector3.UP * randf_range(0.5, 1.7)
		b.angular_velocity = Vector3(randf_range(-2, 2), randf_range(-2, 2), randf_range(-2, 2))
		parent.add_child(b)
		out.append(b)
	return out


## Ground from now on, and claws hold on it.
static func settle(b: RigidBody3D) -> void:
	b.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	b.freeze = true
	b.collision_layer = World.L_FURNITURE
	b.add_to_group(&"climbable")


## How a piece lies on a floor: the outside of its curve up, its lowest point at y = 0.
static func _lying(piece: Variant, times: float, turn: float) -> Transform3D:
	var p := (piece.shape as ConvexPolygonShape3D).points
	var n := Vector3.ZERO
	if piece.mass > 0.0:          # the points are outside, inside, outside ..
		for i in range(0, p.size() - 3, 2): n += (p[i] as Vector3).cross(p[i + 2])
		n += p[p.size() - 2].cross(p[0])
	if n.length_squared() < 1e-12: n = [Vector3.RIGHT, Vector3.UP, Vector3.BACK][(piece.mesh as ArrayMesh).get_aabb().get_shortest_axis_index()]
	n = n.normalized()
	if n.dot(piece.center * Vector3(1, 0, 1)) < 0.0: n = -n
	var up := Basis(Quaternion(n, Vector3.UP)) if n.dot(Vector3.UP) > -0.999 else Basis(Vector3.RIGHT, PI)
	var b := (Basis(Vector3.UP, turn) * up).scaled(Vector3.ONE * times)
	var low := INF
	for q in p: low = minf(low, (b * q).y)
	return Transform3D(b, Vector3(0.0, -low, 0.0))


## All pieces around a place on the floor. wide: how far they reach. body: null = nobody can stand on them.
static func lay(desk: Node, k: Kit, body: StaticBody3D, kind: StringName, o: Dictionary, times: float, at: Vector3, wide: float, luck: float) -> void:
	var s: Set = _made.get(_key(kind, o))
	if s == null: return
	var places: Array[Transform3D] = []
	for i in s.list.size():
		var a := luck + i * 2.39996
		var x := _lying(s.list[i], times, a * 1.7)
		x.origin += at + Vector3(cos(a), 0.0, sin(a)) * wide * sqrt((i + 0.3) / s.list.size())
		places.append(x)
		if body == null: continue
		var c := CollisionShape3D.new()
		c.shape = _shape(s.list[i], x)
		body.add_child(c)
	await desk.call(&"aside", func() -> void:
		for i in s.list.size():
			var mesh: ArrayMesh = s.list[i].mesh
			for f in mesh.get_surface_count():
				var a := mesh.surface_get_arrays(f)
				var t := PackedVector4Array()
				t.resize((a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
				t.fill(Vector4(1, 0, 0, 1))
				var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] else PackedInt32Array(range(t.size()))
				k.raw(_skin(s, s.list[i], f), places[i], a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_NORMAL], t, Transform2D(0.0, Vector2.ONE * times, 0.0, Vector2.ZERO) * (a[Mesh.ARRAY_TEX_UV] as PackedVector2Array), Giant._threes(idx)))
