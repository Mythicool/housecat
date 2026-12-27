extends RefCounted
## Cardboard, the main thing of this place. No two cartons look the same (seed), but all share one material (shaders/depot/carton.gdshaderinc).
##   Carton.loose(Transform3D(Basis.IDENTITY, Depot.at(0, 0, 4)), &"middle")                         an ordinary loose Prop that can be shoved
##   Carton.into(k, at, Vector3(0.6, 0.45, 0.45), {"worn": 0.8})                                     scenery in your own Kit. The body is yours
##   var m = Carton.many(zone, &"small", 200); m.set_one(0, at, {"seed": 7}); m.hide_one(0)          hundreds in one draw
##   var b = Carton.open(zone, at, Vector3(0.5, 0.35, 0.4)); b.flaps(1.0)                            one that the cat fits in
## `at` is always the middle of its bottom. Long side along x, tape along x.
## o: tint Color (over the brown), tape bool (true), label &"white" &"fragile" &"torn" &"none" (without it the seed decides), worn 0..1, wet 0..1 (four steps each), hole bool, words String, seed 0..255.

const Steel := preload("res://src/depot/steel.gd")
const Shape := preload("res://src/depot/carton_shape.gd")
const Many := preload("res://src/depot/carton_many.gd")
const Open := preload("res://src/depot/carton_open.gd")
const SIZE := {&"small": Vector3(0.30, 0.20, 0.22), &"middle": Vector3(0.45, 0.30, 0.35), &"large": Vector3(0.60, 0.45, 0.45), &"flat": Vector3(0.50, 0.08, 0.40), &"tall": Vector3(0.40, 0.90, 0.40)}
const MASS := {&"small": 0.4, &"middle": 0.8, &"large": 1.6, &"flat": 0.5, &"tall": 1.1}


# --- the four kinds ---

static func loose(at: Transform3D, size: StringName, o := {}) -> Prop:
	var p := Shape.full(o, 24)
	var s: Vector3 = SIZE[size]
	var key := {"depot": "%s %s" % [size, Shape.key(p) + str(p.tint) + p.words + str(p.seed)]}
	var name := "%s|%s" % [&"parcel", key]
	if not PropLooks._made.has(name):
		var k := Kit.new()
		into(k, Transform3D.IDENTITY, s, p)
		var look := PropLooks.Look.new()
		look.mesh = k.mesh()
		look.box = AABB(Vector3(-s.x * 0.5, 0, -s.z * 0.5), s)
		look.sight = 70.0                      # the hall is 42 m long
		var shape := BoxShape3D.new()
		shape.size = s
		look.shapes = [[shape, Transform3D(Basis.IDENTITY, Vector3(0, s.y * 0.5, 0))]]
		PropLooks._made[name] = look
	key["title"] = "a parcel"
	var b := Props.make(&"parcel", at, key)
	b.mass = MASS[size]
	b.breaks_at = 0.0
	b.set_meta(&"depot", size)
	Props.leave_room(b)                        # it belongs to no room of the house, so none of them hides it
	b.visible = true
	RoomShadows.paint(b, 1)
	return b


static func into(k: Kit, at: Transform3D, size: Vector3, o := {}) -> void:
	var p := Shape.full(o)
	var part := Shape.part(size, p)
	var was := k.tint
	k.tint = Color(p.tint, p.seed / 255.0)
	k.raw(Shape.board("carton"), k.frame * at, part[0], part[1], Shape.turned(part[2], k.frame.basis * at.basis), part[3], part[4])
	k.tint = was
	if p.words != "":
		var s := Vector2(size.x * 0.72, size.y * 0.34)
		var f := size.z * 0.5 + 0.0015
		var m := Steel.words(p.words, s, Shape.INK, Color.TRANSPARENT, 0.0, 0.5)
		k.raw(m, k.frame * at, PackedVector3Array([Vector3(-s.x * 0.5, size.y * 0.5 + s.y * 0.5, f), Vector3(s.x * 0.5, size.y * 0.5 + s.y * 0.5, f), Vector3(s.x * 0.5, size.y * 0.5 - s.y * 0.5, f), Vector3(-s.x * 0.5, size.y * 0.5 - s.y * 0.5, f)]),
			PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK]), Shape.turned(PackedVector4Array([Vector4(1, 0, 0, 1), Vector4(1, 0, 0, 1), Vector4(1, 0, 0, 1), Vector4(1, 0, 0, 1)]), k.frame.basis * at.basis),
			PackedVector2Array([Vector2.ZERO, Vector2(1, 0), Vector2.ONE, Vector2(0, 1)]), PackedVector3Array([Vector3(0, 1, 2), Vector3(0, 2, 3)]))


static func many(parent: Node3D, size: StringName, count: int) -> Node3D:
	var m := Many.new()
	m.name = "Cartons" + String(size).capitalize()
	m.setup(SIZE[size], count)
	parent.add_child(m)
	return m


static func open(parent: Node3D, at: Transform3D, size: Vector3, o := {}) -> Node3D:
	var b := Open.new()
	b.name = "OpenCarton"
	b.transform = at
	b.setup(size, Shape.full(o))
	parent.add_child(b)
	return b
