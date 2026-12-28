extends RefCounted
## Old lost things that have grown: every kind of the game (PropKinds) six to eighteen times as big. Grain, weave and scratches keep their true size (close.gd), cups and plates stay round (fine_kit.gd).
##   const Giant := preload("res://src/under/giant.gd")
##   Giant.stand(self, &"dice", 12.0, Kit.put(30, 0.5, 4, 25))                         the cat climbs on it
##   Giant.into(k, &"coin", 10.0, Kit.put(31, 0.5, 4), {"dust": 0.9})                 scenery, merged into your Kit
##   Giant.loose(self, &"yarn_ball", 8.0, Kit.put(33, 0.5, 2), {"color": Color.RED})    it can be pushed, thrown and blown away
## at: the middle of the underside, in the space of the parent (loose and thing: of the world). o: the same options as for Props.make (color, title, size ..) and these of its own:
##   dust worn grime  0..1, see close.gd      exact  false: a simple body where the exact one would be used (stand)      kg  the weight (loose)
## Your own shapes in a Kit look like this too when you ask Giant.old("oak") for the material instead of "oak".

const Close := preload("res://src/under/close.gd")
const FineKit := preload("res://src/under/fine_kit.gd")
const MINE: Array[String] = ["dust", "worn", "grime", "felt", "exact", "kg"]
const EXACT_FORMS: Array[String] = ["hull", "hollow", "soft", "crate", "flat"]          ## the simple body of these is not what one sees
const FAR := 70.0
## These may be drawn with more corners. Many others count the points that a Kit has made and move single ones, so they need the usual number.
const FINE: Array[StringName] = [&"mug", &"plate", &"bowl", &"tin_can", &"wine_glass", &"lip_balm", &"button", &"paper_roll", &"egg"]          ## not the tumbler: _drink_flutes() in shapes_kitchen.gd counts on its 48 corners, with more of them its facets got wrong normals

class Look:
	var kind: StringName
	var times := 1.0
	var mesh: ArrayMesh
	var box := AABB()
	var shapes: Array = []          ## [Shape3D, Transform3D] ..., simple and convex
	var exact: ConcavePolygonShape3D
	var surf: StringName

static var _made := {}
static var _half := {}             ## what prepare() has drawn, until look() finishes it
static var _outside := {}          ## material -> true when its texture is measured in metres. Then the UV grows with the thing


## A material of the game as it looks down here, for your own shapes. grain: 2 = the pattern twice as big.
static func old(name: Variant, tint := Color.WHITE, grain := 1.0, o := {}) -> Material:
	return Close.of(name if name is Material else Mats.of(name, tint, grain), o)


## The same as look(), but in small bites, for building while somebody plays: await Giant.prepare(under, &"dice", 12.0, {"dust": 0.8}). After it stand, into and loose cost nearly nothing, and into may be called in under.aside().
static func prepare(under: Node3D, kind: StringName, times: float, o := {}) -> void:
	var p := _sorted(o)
	var key := _key(kind, times, p)
	if _made.has(key): return
	var small := PropLooks.of(kind, p[0])
	await under.call(&"breath")
	var k := _draw(kind, times, p[0], small)
	await under.call(&"breath")
	for mat: Material in k._bufs:
		_in_metres(mat)
		Close.of(mat, p[1])
		await under.call(&"breath")
	_half[key] = [small, k]
	await under.call(&"aside", func() -> void: look(kind, times, o))


## The options of the thing, and those of its skin.
static func _sorted(o: Dictionary) -> Array[Dictionary]:
	var plain := {}
	var skin := {}
	for n: Variant in o:
		if not String(n) in MINE: plain[n] = o[n]
		elif not String(n) in ["exact", "kg"]: skin[n] = o[n]
	return [plain, skin]


static func _key(kind: StringName, times: float, p: Array[Dictionary]) -> String: return "%s|%.3f|%s|%s" % [kind, times, p[0], p[1]]


static func _draw(kind: StringName, times: float, plain: Dictionary, small: PropLooks.Look) -> Kit:
	var k := _kit(kind, times)
	var inner := _kit(kind, times)
	if not PropLooks._build(k, inner, kind, plain): k.add(small.mesh, Kit.HERE)
	for mat: Material in inner._bufs: k._bufs[mat] = inner._bufs[mat]          # tea in the cup, soil in the pot
	return k


## Mesh and shapes of a thing that has grown. Everything below uses it, the same request gives the same Look.
static func look(kind: StringName, times: float, o := {}) -> Look:
	var p := _sorted(o)
	var key := _key(kind, times, p)
	if _made.has(key): return _made[key]
	var small: PropLooks.Look
	var k: Kit
	if _half.has(key):
		small = _half[key][0]
		k = _half[key][1]
		_half.erase(key)
	else:
		small = PropLooks.of(kind, p[0])
		k = _draw(kind, times, p[0], small)
	var l := Look.new()
	l.kind = kind
	l.times = times
	l.surf = StringName(PropKinds.of(kind)[1])
	l.mesh = _grown(k, small.fit * times, times, p[1])
	l.box = AABB(small.box.position * times, small.box.size * times)
	for s: Array in small.shapes: l.shapes.append([_shape(s[0], times), Transform3D((s[1] as Transform3D).basis, (s[1] as Transform3D).origin * times)])
	_made[key] = l
	return l


static func _kit(kind: StringName, times: float) -> Kit:
	if not kind in FINE: return Kit.new()
	var k := FineKit.new()
	k.times = times
	return k


static func _grown(k: Kit, by: Vector3, times: float, skin: Dictionary) -> ArrayMesh:
	var r := Kit.new()
	var grow := Transform3D(Basis.from_scale(by), Vector3.ZERO)
	for mat: Material in k._bufs:
		var b: Kit.Buf = k._bufs[mat]
		var uv := b.uv
		if _in_metres(mat): uv = Transform2D(0.0, Vector2(times, times), 0.0, Vector2.ZERO) * uv
		var m := Close.of(mat, skin)
		var base := (r._bufs[m] as Kit.Buf).v.size() if r._bufs.has(m) else 0
		r.raw(m, grow, b.v, b.n, b.t, uv, b.tri)
		var into: Kit.Buf = r._bufs[m]          # raw paints everything in the colour of the kit, but these points have their own
		for i in b.c.size(): into.c[base + i] = b.c[i]
	return r.mesh()


## Cloth, wood and paper of the house measure their texture in metres. The other shaders draw a label or a coin: that has to grow with the thing.
static func _in_metres(mat: Material) -> bool:
	if not _outside.has(mat):
		var m := mat as ShaderMaterial
		_outside[mat] = m != null and m.shader != null and (m.shader.code.contains("surface.gdshaderinc") or m.shader.code.contains("uniform vec2 tile"))
	return _outside[mat]


## A body with a scale does not work in Jolt, so the shape itself grows.
static func _shape(s: Shape3D, times: float) -> Shape3D:
	var r := s.duplicate() as Shape3D
	if r is BoxShape3D: (r as BoxShape3D).size *= times
	elif r is SphereShape3D: (r as SphereShape3D).radius *= times
	elif r is CylinderShape3D:
		(r as CylinderShape3D).height *= times
		(r as CylinderShape3D).radius *= times
	elif r is ConvexPolygonShape3D:
		var p := (s as ConvexPolygonShape3D).points
		for i in p.size(): p[i] *= times
		(r as ConvexPolygonShape3D).points = p
	return r


# --- for scenery ---

## Into your own Kit, merged with the rest. Returns the box around it, in the space of the kit.
static func into(k: Kit, kind: StringName, times: float, at: Transform3D, o := {}) -> AABB:
	var l := look(kind, times, o)
	var before := k.tint
	for s in l.mesh.get_surface_count():
		var a := l.mesh.surface_get_arrays(s)
		var m := l.mesh.surface_get_material(s)
		var tg: PackedFloat32Array = a[Mesh.ARRAY_TANGENT]
		var t := PackedVector4Array()
		t.resize(tg.size() / 4)
		var turn := (k.frame * at).basis
		for i in t.size():
			var q := (turn * Vector3(tg[i * 4], tg[i * 4 + 1], tg[i * 4 + 2])).normalized()
			t[i] = Vector4(q.x, q.y, q.z, tg[i * 4 + 3])
		var base := (k._bufs[m] as Kit.Buf).v.size() if k._bufs.has(m) else 0
		k.raw(m, k.frame * at, a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_NORMAL], t, a[Mesh.ARRAY_TEX_UV], _threes(a[Mesh.ARRAY_INDEX]))
		var colors: PackedColorArray = a[Mesh.ARRAY_COLOR]
		var buf: Kit.Buf = k._bufs[m]
		for i in colors.size(): buf.c[base + i] = colors[i] * before
	return at * l.box


static func _threes(idx: PackedInt32Array) -> PackedVector3Array:
	var r := PackedVector3Array()
	r.resize(idx.size() / 3)
	for i in r.size(): r[i] = Vector3(idx[i * 3], idx[i * 3 + 1], idx[i * 3 + 2])
	return r


# --- what the cat stands on ---

static func stand(parent: Node, kind: StringName, times: float, at: Transform3D, o := {}) -> StaticBody3D:
	var l := look(kind, times, o)
	var b := StaticBody3D.new()
	b.name = "Giant" + String(kind).to_pascal_case()
	b.collision_layer = World.L_FURNITURE
	b.collision_mask = 0
	b.transform = at.orthonormalized()
	var row := PropKinds.of(kind)
	if o.get("exact", row[2] in EXACT_FORMS or String(row[7]).contains("o")):
		if l.exact == null: l.exact = l.mesh.create_trimesh_shape()
		_add_shape(b, l.exact, Transform3D.IDENTITY)
	else: for s: Array in l.shapes: _add_shape(b, s[0], s[1])
	Kit.mark(b, l.surf)
	b.set_meta(&"dust", o.get("dust", 0.6))
	_show(b, l)
	parent.add_child(b)
	return b


static func _add_shape(b: CollisionObject3D, s: Shape3D, at: Transform3D) -> void:
	var c := CollisionShape3D.new()
	c.shape = s
	c.transform = at
	b.add_child(c)


static func _show(b: Node3D, l: Look) -> void:
	var i := MeshInstance3D.new()
	i.name = "Looks"
	i.mesh = l.mesh
	i.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	b.add_child(i)


## An invisible solid box. climb: claws hold on it.
static func block(parent: Node, size: Vector3, at: Variant, surf: StringName, climb := false) -> StaticBody3D:
	var b := Kit.solid(parent, size, at, surf)
	if climb: b.add_to_group(&"climbable")
	return b


# --- what moves ---

## Pushed, thrown, blown. It is a Prop, so paws, noses and noise know it, and it lives in World.props like all of them. Nothing breaks, it is much too thick for that.
## parent: only its place counts, at is in its space.
static func loose(parent: Node, kind: StringName, times: float, at: Transform3D, o := {}) -> RigidBody3D:
	var l := look(kind, times, o)
	var p := {}
	for n: Variant in o: p[n] = o[n]
	p["times"] = times
	_teach(kind, p, l)
	var here := (parent as Node3D).global_transform * at if parent is Node3D and parent.is_inside_tree() else at
	var b := Props.make(kind, here, p)
	b.breaks_at = 0.0
	b.can_carry = false
	b.holds = ""
	b.mass = float(o.get("kg", clampf(b.mass / pow(times, 1.4), 0.15, 9.0) if PropKinds.of(kind)[0] < 0.0 else clampf(b.mass * times * times, 0.15, 9.0)))
	b.gravity_scale = 0.4          # what is big seems to fall slowly
	b.angular_damp = 0.55
	b.linear_damp = 0.12
	b.set_meta(&"dust", o.get("dust", 0.6))
	b.set_meta(&"giant", times)
	RoomShadows.paint(b, 1)
	return b


## Prop asks PropLooks for its mesh and shapes, by kind and options. So it finds ours there.
static func _teach(kind: StringName, o: Dictionary, l: Look) -> void:
	var p := {}
	for n: Variant in o: if not String(n) in PropLooks.NOT_LOOKS or n == "title" and kind in PropLooks.NAMED: p[n] = o[n]
	var key := "%s|%s" % [kind, p]
	if PropLooks._made.has(key): return
	var r := PropLooks.Look.new()
	r.mesh = l.mesh
	r.box = l.box
	r.shapes = l.shapes
	r.sight = FAR
	PropLooks._made[key] = r


## An ordinary loose thing that belongs to this place: it breaks, it is carried, it can come home with the cat. o.times: up to 2.5.
static func thing(kind: StringName, at: Transform3D, o := {}) -> Prop:
	var times := clampf(o.get("times", 1.0), 0.2, 2.5)
	var p := o.duplicate()
	p.erase("times")
	if times != 1.0 and not p.get("size") is Vector3:
		var usual := PropLooks.of(kind, p).box.size
		p["size"] = usual * times
	var b := Props.make(kind, at, p)
	if PropKinds.of(kind)[0] > 0.0: b.mass *= times * times
	b.set_meta(&"under", true)
	RoomShadows.paint(b, 1)
	return b
