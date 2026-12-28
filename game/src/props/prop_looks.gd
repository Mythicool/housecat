class_name PropLooks
extends RefCounted
## Meshes and collision shapes of the loose things. Two things that look the same share them, so 360 things need about 200 meshes.

class Look:
	var mesh: ArrayMesh
	var fill: ArrayMesh              ## what is inside: tea, soil with a plant. null when there is nothing
	var shade: ArrayMesh             ## all parts in one, only for the shadow. null when the mesh has one part anyway
	var fill_shade: ArrayMesh
	var dark_v := PackedVector3Array()         ## the points of everything that throws a shadow, and three numbers for each triangle: RestingShadows puts many things into one mesh
	var dark_tri := PackedVector3Array()
	var dark_body := 0               ## so many of these points belong to the thing itself, the rest to what is inside
	var fit := Vector3.ONE           ## the mesh is drawn with this scale, so that it fills the size that the room asked for
	var box := AABB()                ## after fitting
	var shapes: Array = []           ## [Shape3D, Transform3D] ...
	var sight := 12.0                ## not drawn from farther away than this (metres)

const NOT_LOOKS := ["title", "worth", "hook", "inner_floor", "stands"]
const NAMED := [&"figure", &"carving", &"book"]          ## the title says which one it is
const THIN := 0.004              ## nothing collides with less than this thickness, or it falls through

static var _made := {}
static var _unknown := {}


static func of(kind: StringName, o: Dictionary) -> Look:
	var p := {}
	for n: Variant in o:
		if not String(n) in NOT_LOOKS or n == "title" and kind in NAMED: p[n] = o[n]
	var key := "%s|%s" % [kind, p]
	if not _made.has(key): _made[key] = _make(kind, o)
	return _made[key]


static func _make(kind: StringName, o: Dictionary) -> Look:
	var k := Kit.new()
	var f := Kit.new()
	var l := Look.new()
	if not _build(k, f, kind, o):
		if not _unknown.has(kind): push_warning("Props: nobody has drawn a \"%s\" yet, a box stands in for it" % kind)
		_unknown[kind] = true
		var s: Vector3 = o.size if o.get("size") is Vector3 else Vector3(0.06, 0.06, 0.06)
		k.box(s, Vector3(0, s.y * 0.5, 0), Mats.of("cardboard", o.get("color", Color(0.7, 0.6, 0.5))))
	l.mesh = k.mesh()
	l.fill = f.mesh()
	if l.fill.get_surface_count() == 0: l.fill = null
	l.shade = _shade(k, l)
	l.dark_body = l.dark_v.size()
	l.fill_shade = _shade(f, l)
	var b := l.mesh.get_aabb()
	if o.get("size") is Vector3 and not o.get("upright", false):
		var want: Vector3 = o.size
		for i in 3:
			var ratio := want[i] / maxf(b.size[i], 0.0005)
			if absf(ratio - 1.0) > 0.06: l.fit[i] = clampf(ratio, 0.2, 5.0)
	l.box = AABB(b.position * l.fit, b.size * l.fit)
	var long := l.box.get_longest_axis_size()
	l.sight = clampf(long * 90.0, 3.5, 16.0)
	l.shapes = _shapes(PropKinds.of(kind)[2], l, kind)
	return l


## A lamp draws every material of a thing again for its shadow. One plain mesh for all of them is enough. Glass throws none.
static func _shade(k: Kit, l: Look) -> ArrayMesh:
	var v := PackedVector3Array()
	var tri := PackedVector3Array()
	var parts := 0
	var dark := PackedVector3Array()
	for mat: Material in k._bufs:
		if mat.resource_name in [&"glass", &"frosted", &"dish_contact"]: continue
		var b: Kit.Buf = k._bufs[mat]
		var base := float(v.size())
		v.append_array(b.v)
		var here := Transform3D(Basis.IDENTITY, Vector3(base, base, base)) * b.tri
		tri.append_array(here)
		dark.append_array(RoomShadows.both_sides(here) if RoomShadows.is_two_sided(mat) else here)
		parts += 1
	l.dark_tri.append_array(Transform3D(Basis.IDENTITY, Vector3.ONE * l.dark_v.size()) * dark)
	l.dark_v.append_array(v)
	if parts < 2: return null
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_INDEX] = PackedInt32Array(Array(tri.to_byte_array().to_float32_array()))
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


static func _build(k: Kit, f: Kit, kind: StringName, o: Dictionary) -> bool:
	if kind == &"twigs":
		PropShapesKitchen.twigs(k, 1.0, o.get("holds", "twigs"))
		return true
	if kind == &"twig":
		PropShapesKitchen.twig(k, int(o.get("nr", 0)), o.get("holds", "twigs"))
		return true
	if kind == &"plant":
		PropPlants.grow(k, o.get("plant", "leaves"), o.get("size", 0.05) if not o.get("size") is Vector3 else 0.05, o)
		return true
	if PropShapesFigures.build(k, kind, o): return true
	if PropShapesLiving.build(k, kind, o): return true
	if PropShapesSecrets.build(k, kind, o): return true
	if PropShapesGadgets.build(k, kind, o): return true
	for path: String in ["res://src/props/shapes_wear.gd", "res://src/props/shapes_desk.gd", "res://src/props/set/shapes_set.gd", "res://src/goat/replay/cam_shape.gd", "res://src/goat/roll/plunger_shape.gd", "res://src/goat/visitors/tools_shape.gd", "res://src/goat/porch/snow_shapes.gd"]:
		if ResourceLoader.exists(path) and load(path).build(k, kind, o): return true
	return PropShapesKitchen.build(k, kind, o, f)


# --- what it collides with ---

static func _shapes(form: String, l: Look, kind: StringName) -> Array:
	var b := l.box
	var size := b.size.max(Vector3.ONE * THIN)
	var mid := b.get_center()
	mid.y = b.position.y + size.y * 0.5              # what is too thin grows upwards, so it does not start inside of the table
	match form:
		"round":
			var c := CylinderShape3D.new()
			c.radius = _foot(l)
			c.height = size.y
			return [[c, Transform3D(Basis.IDENTITY, Vector3(0, mid.y, 0) if kind != &"tape" else mid)]]
		"ball":
			var s := SphereShape3D.new()
			s.radius = minf(size.x, minf(size.y, size.z)) * 0.5
			return [[s, Transform3D(Basis.IDENTITY, mid if kind != &"yarn_ball" else Vector3(0.0, s.radius, 0.0))]]          # its loose end does not count, or the wool rolls about a point beside itself and through the floor
		"roll":
			var c := CylinderShape3D.new()
			var along := size.max_axis_index()
			c.height = size[along]
			c.radius = minf(size[(along + 1) % 3], size[(along + 2) % 3]) * 0.5
			var turn := Basis.IDENTITY
			if along == 0: turn = Basis(Vector3(0, 0, 1), PI * 0.5)
			elif along == 2: turn = Basis(Vector3(1, 0, 0), PI * 0.5)
			return [[c, Transform3D(turn, mid)]]
		"hollow": return _hollow(b, 0.86 if kind in [&"toothbrush_cup", &"pen_cup"] else 0.55)
		"crate": return _crate(b)
		"hull":
			var h := _hull(l)
			if h: return [[h, Transform3D.IDENTITY]]
		"soft": size = Vector3(size.x * 0.84, size.y * 0.80, size.z * 0.84)
	var s := BoxShape3D.new()
	s.size = size
	return [[s, Transform3D(Basis.IDENTITY, mid)]]


## The radius of a standing thing without its handle or leaves: the widest ring that is there on all sides.
static func _foot(l: Look) -> float:
	var b := l.box
	return maxf(minf(minf(b.end.x, -b.position.x), minf(b.end.z, -b.position.z)), 0.002)


static func _hull(l: Look) -> ConvexPolygonShape3D:
	var all := PackedVector3Array()
	for i in l.mesh.get_surface_count(): all.append_array(l.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX])
	if all.is_empty(): return null
	# the farthest point in 42 directions is enough, and it is faster for the physics than the exact hull
	var points := PackedVector3Array()
	for i in 42:
		var y := 1.0 - (i + 0.5) / 21.0
		var a := i * 2.39996
		var d := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
		var best := -INF
		var p := Vector3.ZERO
		for q in all:
			var x := q.dot(d)
			if x > best:
				best = x
				p = q
		p *= l.fit
		if not points.has(p): points.append(p)
	# flat feet: without them a hull of few points rocks on the table
	for x: float in [0.35, -0.35]:
		for z: float in [0.35, -0.35]: points.append(Vector3(l.box.get_center().x + l.box.size.x * x * 0.8, l.box.position.y, l.box.get_center().z + l.box.size.z * z * 0.8))
	var h := ConvexPolygonShape3D.new()
	h.points = points
	return h


## An open box: a floor and four walls, thicker than they look. The flaps are only drawn.
static func _crate(b: AABB) -> Array:
	var half := Vector2(PropShapesSecrets.CRATE.x, PropShapesSecrets.CRATE.z) * 0.5
	var high := PropShapesSecrets.CRATE.y
	var list := []
	var bottom := BoxShape3D.new()
	bottom.size = Vector3(half.x * 2.0, 0.012, half.y * 2.0)
	list.append([bottom, Transform3D(Basis.IDENTITY, Vector3(0, b.position.y + 0.006, 0))])
	for side: float in [-1.0, 1.0]:
		var wall := BoxShape3D.new()
		wall.size = Vector3(0.012, high, half.y * 2.0)
		list.append([wall, Transform3D(Basis.IDENTITY, Vector3(side * (half.x - 0.004), high * 0.5, 0))])
		wall = BoxShape3D.new()
		wall.size = Vector3(half.x * 2.0, high, 0.012)
		list.append([wall, Transform3D(Basis.IDENTITY, Vector3(0, high * 0.5, side * (half.y - 0.004)))])
	return list


## A bowl or a cup: a floor and ten boards around it, so that things can lie or lean in it. share: the foot, compared with the rim.
static func _hollow(b: AABB, share := 0.55) -> Array:
	var r := minf(b.size.x, b.size.z) * 0.5
	var low := r * share
	var list := []
	var c := CylinderShape3D.new()
	c.radius = low
	c.height = 0.010
	list.append([c, Transform3D(Basis.IDENTITY, Vector3(0, 0.005, 0))])
	var lean := atan2(r - low, b.size.y)
	for i in 10:
		var s := BoxShape3D.new()
		s.size = Vector3(TAU * r / 10.0 * 1.02, b.size.y / cos(lean), 0.007)
		var turn := Basis(Vector3.UP, TAU * i / 10.0)
		list.append([s, Transform3D(turn * Basis(Vector3.RIGHT, lean), turn * Vector3(0, b.size.y * 0.5, (r + low) * 0.5 - 0.004))])
	return list
