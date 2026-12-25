class_name KitchenParts
extends RefCounted
## Parts that many pieces of the kitchen share: colours, fronts, handles, moving doors and drawers, printed things, and a lathe for shapes with round corners.
## Everything is seen from the front: +x right, +y up, +z towards the person who stands before it, z = 0 is the wall. NORTH and WEST turn this into the room.

const TOP := 0.92                ## height of the stone
const STONE := 0.032             ## its thickness
const DEEP := 0.605              ## from the wall to its front edge
const FACE := 0.555              ## front of the carcass, the fronts lie on it
const THICK := 0.020             ## of the fronts
const KICK := 0.10               ## free height below the fronts
const RAIL := 0.056              ## width of the frame of a shaker front
const RECESS := 0.0095           ## depth of the panel below the rails
const NORTH := Transform3D(Basis.IDENTITY, Vector3(0, 0, -5.0))                                                          ## x is the x of the house
const WEST := Transform3D(Basis(Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0)), Vector3(-6.6, 0, -3.545))        ## x counts from the south end of the run to the corner

const SAGE := Color(0.63, 0.685, 0.575)
const WHITE := Color(0.975, 0.96, 0.925)
const CREAM := Color(0.965, 0.945, 0.885)
const PRINTS := "user://cache/kitchen/"
const HERE := Transform3D.IDENTITY
const OUT := Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0)), Vector3.ZERO)       ## a lathe that grows out of the wall (+z)

const FLAT := Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)), Vector3.ZERO)      ## lays down a shape that extrude draws upright

static var _print: ShaderMaterial
static var _stone: ShaderMaterial


## A material for the next parts. Its colour goes into the points of the mesh, not into the material, so a hundred colours of paint and clay still are one draw call.
static func m(k: Kit, name: StringName, tint := Color.WHITE, scale := 1.0) -> Material:
	k.tint = tint
	return Mats.of(name, Color.WHITE, scale)

static func paint(k: Kit) -> Material: return m(k, &"painted_wood", SAGE)
static func white(k: Kit) -> Material: return m(k, &"painted_wood", WHITE)
static func enamel(k: Kit) -> Material: return m(k, &"gloss", CREAM)
static func oak(k: Kit) -> Material: return m(k, &"oak", Color(0.86, 0.90, 0.98))
static func brass(k: Kit) -> Material: return m(k, &"brass", Color(0.93, 0.88, 0.80))
static func dark(k: Kit) -> Material: return m(k, &"plastic", Color(0.045, 0.045, 0.048))
## Polished more than the common stone, so that it mirrors window and lamp at night.
static func stone(k: Kit) -> Material:
	k.tint = Color.WHITE
	return _stone

static func black_glass(k: Kit) -> Material:
	k.tint = Color.WHITE
	return Mats.plain(Color(0.012, 0.012, 0.014), 0.05)


## Makes all materials before the worker threads build. Mats keeps them in a list that only one thread may fill.
static func warm() -> void:
	black_glass(Kit.new())
	if _stone == null:
		_stone = Mats.of(&"stone_counter").duplicate()
		_stone.set_shader_parameter("rough", 0.52)
	for n: String in ["stone_counter", "subway_tile", "oak", "walnut", "birch", "chrome", "brushed_metal", "black_metal", "porcelain", "gloss", "plastic", "rubber", "glass", "glazed_ceramic", "cotton",
			"linen", "terry", "paper", "cardboard", "wicker", "terracotta", "soil", "leaf", "brass", "copper", "cork", "painted_wood", "knit", "carpet", "sisal", "leather", "curtain"]: Mats.of(n)
	for n: Array in [["linen", 2.5], ["cotton", 2.0], ["knit", 1.6]]: Mats.of(n[0], Color.WHITE, n[1])


# =====================================================================  boxes
## A board between two corners.
static func board(k: Kit, a: Vector3, b: Vector3, mat: Variant, bevel := 0.0015) -> void:
	k.box(b - a, (a + b) * 0.5, mat, bevel)


## A solid box between two corners, in a turned frame.
static func solid(root: Node3D, f: Transform3D, a: Vector3, b: Vector3, surf: StringName, gi: Variant = null) -> StaticBody3D:
	return Kit.solid(root, b - a, f * Transform3D(HERE.basis, (a + b) * 0.5), surf, gi)


## A solid round board or post around `at`.
static func round_solid(root: Node3D, radius: float, height: float, at: Transform3D, surf: StringName, gi: Variant = null) -> void:
	var b := StaticBody3D.new()
	b.name = "Solid"
	b.collision_layer = World.L_FURNITURE
	b.collision_mask = 0
	b.transform = at
	var c := CollisionShape3D.new()
	var s := CylinderShape3D.new()
	s.radius = radius
	s.height = height
	c.shape = s
	b.add_child(c)
	Kit.mark(b, surf, gi, Vector3(radius * 1.72, height, radius * 1.72))
	root.add_child(b)


## A box that only the bounce light sees.
static func shade(root: Node3D, f: Transform3D, a: Vector3, b: Vector3, color: Color) -> void:
	var n := Node3D.new()
	n.transform = f * Transform3D(HERE.basis, (a + b) * 0.5)
	Kit.mark(n, &"wood", color, b - a)
	root.add_child(n)


# =====================================================================  meshes and their shadows
## Builds the visible mesh without a shadow, and a second one that only throws it: all materials in one surface, so sun, moon and lamps draw one thing instead of ten.
static func build(k: Kit, root: Node3D, title: String) -> MeshInstance3D:
	var seen := k.build(root, title, HERE, false)
	var v := PackedVector3Array()
	var tri := PackedVector3Array()
	var glass := Mats.of(&"glass")
	for mat: Material in k._bufs:
		if mat == glass or mat == _print: continue
		var b: Kit.Buf = k._bufs[mat]
		var base := float(v.size())
		v.append_array(b.v)
		tri.append_array(Transform3D(Basis.IDENTITY, Vector3(base, base, base)) * b.tri)
	_shadow(root, title + "Shadow", v, PackedInt32Array(Array(tri.to_byte_array().to_float32_array())))
	return seen


## The same for things that are boxes anyway (cabinets, machines): the solid boxes of the piece throw the shadow. Call it when all of them exist.
static func build_boxy(k: Kit, root: Node3D, title: String) -> MeshInstance3D:
	var v := PackedVector3Array()
	var idx := PackedInt32Array()
	for b in root.get_children():
		if not b is StaticBody3D or b is Leaf: continue
		var s := (b.get_child(0) as CollisionShape3D).shape as BoxShape3D
		if s == null: continue
		var n := v.size()
		for i in 8: v.append((b as Node3D).transform * (s.size * (Vector3(i & 1, (i >> 1) & 1, i >> 2) - Vector3.ONE * 0.5)))
		for i: int in [0, 1, 3, 0, 3, 2, 5, 4, 6, 5, 6, 7, 4, 0, 2, 4, 2, 6, 1, 5, 7, 1, 7, 3, 2, 3, 7, 2, 7, 6, 4, 5, 1, 4, 1, 0]: idx.append(n + i)
	_shadow(root, title + "Shadow", v, idx)
	return k.build(root, title, HERE, false)


static func _shadow(root: Node3D, title: String, v: PackedVector3Array, idx: PackedInt32Array) -> void:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var i := MeshInstance3D.new()
	i.name = title
	i.mesh = m
	i.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	if Kit.keep: i.set_meta(&"dark", [v, idx])
	root.add_child(i)


# =====================================================================  fronts and handles
## The front of a door: a frame with a sunk panel, made of one piece. (x, y) is its lower left corner, its back lies at z. flat: a plain board for drawers.
static func front(k: Kit, x: float, y: float, w: float, h: float, z: float, mat: Variant, flat := false) -> void:
	if flat:
		k.box(Vector3(w, h, THICK), Vector3(x + w * 0.5, y + h * 0.5, z + THICK * 0.5), mat, 0.0026)
		return
	# A small bead inside the rail catches the window. A dark joint separates it from the floating panel.
	var path := [Vector3(x, y, z), Vector3(x + w, y, z), Vector3(x + w, y + h, z), Vector3(x, y + h, z)]
	var panel := THICK - RECESS
	var paint_color := k.tint
	k.trim([[0.0, 0.0], [0.0, THICK], [0.009 - RAIL, THICK], [0.009 - RAIL, THICK - 0.0035],
		[0.006 - RAIL, THICK - 0.0035], [0.004 - RAIL, THICK - 0.002], [0.001 - RAIL, THICK - 0.003],
		[-RAIL, THICK - 0.006], [-RAIL, panel]], path, Vector3.BACK, mat, true, 0.0012)
	k.tint = paint_color.darkened(0.34)
	k.trim([[-RAIL, panel + 0.0006], [-RAIL - 0.0028, panel + 0.0006], [-RAIL - 0.0028, panel - 0.0002]], path, Vector3.BACK, mat, true, 0.0)
	k.tint = paint_color.darkened(0.045)
	k.box(Vector3(w - 0.001, h - 0.001, panel), Vector3(x + w * 0.5, y + h * 0.5, z + panel * 0.5), mat, 0.0)
	k.tint = paint_color


## A handle like half a shell, open below.
static func cup(k: Kit, at: Vector3) -> void:
	# The pressing sits on a tarnished backplate. The rolled lip is visible from the floor.
	k.extrude(Kit.round_rect(0.114, 0.038, 0.014, 4), 0.0026, at + Vector3(0, 0, 0.0012), m(k, &"brass", Color(0.57, 0.48, 0.39)), 0.0009)
	var mat := brass(k)
	var shell := func(u: float, v: float) -> Vector3:
		var s := u * 2.0 - 1.0
		var e := pow(maxf(1.0 - s * s, 0.0), 0.33)
		var a := v * PI * 0.5
		return at + Vector3(s * 0.044, 0.031 * (cos(a) * e - 0.5), 0.0245 * e * sin(a) + 0.0020)
	k.sheet(16, 6, shell, HERE, mat, Vector2(0.09, 0.05), 0.0014)
	var lip := []
	for i in 17: lip.append(shell.call(i / 16.0, 1.0))
	k.tube(lip, 0.0016, HERE, mat, false, 0, 6)
	for s: float in [-1.0, 1.0]:
		var screw := at + Vector3(s * 0.047, 0, 0.0024)
		k.sphere(Vector3(0.0039, 0.0039, 0.0017), screw, brass(k), 10)
		k.box(Vector3(0.005, 0.0008, 0.0006), Transform3D(Basis(Vector3.BACK, s * 0.74), screw + Vector3(0, 0, 0.0015)), m(k, &"brass", Color(0.25, 0.21, 0.17)), 0.0)


static func knob(k: Kit, at: Vector3) -> void:
	var face := Transform3D(OUT.basis, at)
	k.lathe([[0.0, -0.0001], [0.0175, -0.0001], [0.0175, 0.002], [0.015, 0.003], [0.013, 0.0018], [0.0, 0.0018]], face, m(k, &"brass", Color(0.68, 0.60, 0.50)), 0.0006, 18)
	k.lathe([[0.0, 0.001], [0.010, 0.001], [0.010, 0.003], [0.006, 0.0045], [0.0052, 0.011],
		[0.0125, 0.0165], [0.016, 0.0205], [0.016, 0.024], [0.0145, 0.025], [0.013, 0.0245],
		[0.011, 0.0275], [0.0, 0.0295]], face, brass(k), 0.001, 18)


## A bar on two posts. a and b lie on the front, out is how far the bar stands away from it.
static func bar(k: Kit, a: Vector3, b: Vector3, out: float, radius: float, mat: Variant) -> void:
	var d := (b - a).normalized()
	var o := Vector3(0, 0, out)
	k.rod(a + o, b + o, radius, mat, 1)
	for p: Vector3 in [a + d * 0.035, b - d * 0.035]:
		k.rod(p, p + o, radius * 0.72, mat, 0)
		k.lathe([[0.0, 0.0], [radius * 1.5, 0.0], [radius * 1.4, 0.003], [0.0, 0.0034]], Transform3D(OUT.basis, p), mat, 0.0008, 12)


# =====================================================================  things that move
## Small fronts throw a shadow only while they stand open. That saves a lot of drawing.
static func _looks(l: Leaf, k: Kit) -> void:
	var m := k.build(l, "Looks", HERE, false)
	l.opened.connect(func() -> void: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
	l.shut.connect(func() -> void: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)


## A shaker door that turns around its front edge, so it never touches its neighbour. left: the hinge is on the left. more(kit) adds other parts, built in the frame f.
static func door(root: Node3D, title: String, f: Transform3D, r: Rect2, z: float, left: bool, color: Color, more := Callable(), degrees := 112.0) -> Leaf:
	var hx := r.position.x if left else r.end.x
	var at := Kit.put(hx, r.position.y, z + THICK)
	var l := Leaf.hinge(root, title, f * at, Vector3.UP, -degrees if left else degrees, 1.5 + 9.0 * r.size.x * r.size.y)
	var k := Kit.new()
	k.frame = at.affine_inverse()
	var side := -1.0 if left else 1.0
	var kx := hx - side * (r.size.x - RAIL * 0.5)
	var low := r.position.y > 1.2                 # doors of wall cupboards have the knob at the bottom, others at the top
	var ky := r.position.y + (0.075 if low else r.size.y - 0.075)
	if more.is_valid(): more.call(k)
	else:
		front(k, r.position.x, r.position.y, r.size.x, r.size.y, z, m(k, &"painted_wood", color))
		knob(k, Vector3(kx, ky, z + THICK))
	_looks(l, k)
	l.solid(Vector3(r.size.x, r.size.y, THICK), Vector3(-side * r.size.x * 0.5, r.size.y * 0.5, -THICK * 0.5), &"wood", Mats.color(&"painted_wood", color) if r.size.x * r.size.y > 0.06 else null)
	l.handle = Vector3(kx - hx, ky - r.position.y, 0.03)
	l.latch = 0.22
	return l


## A drawer: a front with a cup handle and a box behind it. fill(kit, box) puts things into it, box: the free space inside.
static func drawer(root: Node3D, title: String, f: Transform3D, r: Rect2, z: float, color: Color, fill := Callable(), flat := true) -> Leaf:
	var at := Kit.put(r.get_center().x, r.position.y, z)
	var l := Leaf.slide(root, title, f * at, Vector3.BACK, 0.40, 2.6)
	var k := Kit.new()
	var w := r.size.x
	var h := r.size.y
	front(k, -w * 0.5, 0.0, w, h, 0.0, m(k, &"painted_wood", color), flat)
	# Tall pull-out rack spans both rails. Wide drawer pulls screw into the recessed panel itself.
	var mount := THICK if flat or w < RAIL * 2.0 + 0.120 else THICK - RECESS
	cup(k, Vector3(0, h * (0.52 if h < 0.2 else 0.73), mount))
	var inner := m(k, &"birch")
	var bw := w - 0.075
	var bh := minf(h - 0.045, 0.16)
	var d := 0.46
	var y := 0.022
	board(k, Vector3(-bw * 0.5, y, -d), Vector3(bw * 0.5, y + 0.010, -0.001), inner, 0.0)
	for s: float in [-1.0, 1.0]: board(k, Vector3(s * bw * 0.5 - 0.007, y, -d), Vector3(s * bw * 0.5 + 0.007, y + bh, -0.001), inner, 0.001)
	for bz: float in [-d, -0.014]: board(k, Vector3(-bw * 0.5, y, bz), Vector3(bw * 0.5, y + bh, bz + 0.013), inner, 0.001)
	if fill.is_valid(): fill.call(k, AABB(Vector3(-bw * 0.5 + 0.008, y + 0.010, -d + 0.014), Vector3(bw - 0.016, bh - 0.01, d - 0.03)))
	_looks(l, k)
	l.solid(Vector3(w, h, THICK), Vector3(0, h * 0.5, THICK * 0.5), &"wood", Mats.color(&"painted_wood", color) if w * h > 0.06 else null)
	l.solid(Vector3(bw, 0.012, d), Vector3(0, y + 0.006, -d * 0.5), &"wood")
	for s: float in [-1.0, 1.0]: l.solid(Vector3(0.014, bh, d), Vector3(s * bw * 0.5, y + bh * 0.5, -d * 0.5), &"wood")
	l.solid(Vector3(bw, bh, 0.013), Vector3(0, y + bh * 0.5, -d + 0.006), &"wood")
	l.handle = Vector3(0, h * 0.5, 0.03)
	return l


## Boards behind shut doors are asleep, else the cat sees places for a jump in there. They wake up when one of the doors opens, and stay awake while the cat is inside.
static func inside(doors: Array[Leaf], bodies: Array[StaticBody3D]) -> void:
	for b in bodies: b.collision_layer = 0
	for d in doors:
		d.opened.connect(func() -> void:
			for b in bodies: b.collision_layer = World.L_FURNITURE)
		d.shut.connect(func() -> void:
			for o in doors: if o.value > 0.0: return
			if World.cat:
				for b in bodies: if b.global_position.distance_to(World.cat.global_position) < 0.45: return
			for b in bodies: b.collision_layer = 0)


## Opens a door a little for the start. Leaf.place alone tells nobody.
static func ajar(l: Leaf, amount: float) -> void:
	l.place(amount)
	l.opened.emit()


# =====================================================================  shapes with round corners
## Like Kit.lathe, but around a rectangle with round corners: sinks, trays, boxes, basins. profile: [distance outwards from the outline, height], from the bottom to the top, hollow things go up
## outside and down inside. size: width and depth of the outline, radius of its corners in the plan. inner: (distance outwards of the inner wall, radius of its corners). lid: closes the last ring.
static func loft(k: Kit, size: Vector2, radius: float, profile: Array, at: Variant, mat: Variant, round := 0.003, steps := 5, lid := false, inner := Vector2.ZERO) -> void:
	var p := Kit._soften(Kit._points2(profile), round, false)
	var nr := Kit._profile_normals(p, false)
	var dirs := PackedVector2Array()
	var signs := PackedVector2Array()
	var along := PackedFloat32Array([0.0])
	var arc := radius * PI * 0.5 / steps
	for c in 4:
		for i in steps + 1:
			dirs.append(Vector2.from_angle(PI * 0.5 * (c + i / float(steps))))
			signs.append(Vector2(1.0 if c == 0 or c == 3 else -1.0, 1.0 if c < 2 else -1.0))
			along.append(along[-1] + (arc if i < steps else (size.y if c % 2 == 1 else size.x) - radius * 2.0))
	dirs.append(dirs[0])
	signs.append(signs[0])
	var n := dirs.size()
	var xf := k._xf(at)
	var off := k._offset()
	var v := PackedVector3Array()
	var nn := PackedVector3Array()
	var t := PackedVector4Array()
	var uv := PackedVector2Array()
	var tri := PackedVector3Array()
	var tans := PackedVector4Array()
	for d in dirs:
		var q := (xf.basis * Vector3(-d.y, 0, -d.x)).normalized()
		tans.append(Vector4(q.x, q.y, q.z, 1.0))
	var run := 0.0
	for j in p.size():
		if j > 0: run += p[j].distance_to(p[j - 1])
		var half := size * 0.5 + Vector2.ONE * p[j].x
		var r := radius + p[j].x
		if inner.x < 0.0 and p[j].x < inner.x * 0.5: r = inner.y + p[j].x - inner.x
		r = clampf(r, 0.0, minf(half.x, half.y))
		for i in n:
			var q := signs[i] * (half - Vector2(r, r)) + dirs[i] * r
			v.append(Vector3(q.x, p[j].y, -q.y))
			nn.append(Vector3(dirs[i].x * nr[j].x, nr[j].y, -dirs[i].y * nr[j].x))
			uv.append(Vector2(along[i], -run) + off)
		t.append_array(tans)
	for j in p.size() - 1:
		for i in n - 1:
			var a := j * n + i
			var b := a + n
			tri.append(Vector3(a, b + 1, a + 1))
			tri.append(Vector3(a, b, b + 1))
	if lid:
		var base := v.size()
		var last := (p.size() - 1) * n
		v.append(Vector3(0, p[-1].y, 0))
		for i in n: v.append(v[last + i])
		for i in n + 1:
			nn.append(Vector3.UP)
			uv.append(Vector2(v[base + i].x, v[base + i].z) + off)
			t.append(Vector4(1, 0, 0, 1))
		for i in n - 1: tri.append(Vector3(base, base + 2 + i, base + 1 + i))
	k.raw(mat, xf, v, nn, t, uv, tri)


## A profile for Kit.lathe with soft curves between its points, like wood from a turner.
static func turned(profile: Array, steps := 4) -> Array:
	var p := Kit._points2(profile)
	var out := []
	for i in p.size() - 1:
		var a := p[maxi(i - 1, 0)]
		var d := p[mini(i + 2, p.size() - 1)]
		var flat := absf(p[i].y - p[i + 1].y) < 0.0005            # a level step stays level
		for s in (1 if flat else steps): out.append(p[i].cubic_interpolate(p[i + 1], a if absf(a.y - p[i].y) > 0.0005 else p[i], d if absf(d.y - p[i + 1].y) > 0.0005 else p[i + 1], s / float(steps)))
	out.append(p[-1])
	return out


# =====================================================================  printed things
## Draws the picture with everything that is printed or written in the kitchen, once.
static func make_prints(host: Node) -> void:
	_print = ShaderMaterial.new()
	_print.shader = load("res://shaders/house/house.gdshader")
	_print.resource_name = "kitchen_print"
	var flat := Image.create(1, 1, false, Image.FORMAT_RGBA8)
	flat.set_pixel(0, 0, Color(0.5, 0.5, 0.62, 1.0))
	_print.set_shader_parameter("tex_relief", ImageTexture.create_from_image(flat))
	_print.set_shader_parameter("gain", 1000.0)
	_print.set_shader_parameter("shiny", 0.4)
	# Drawing takes 0.8 s, reading it back from the disk 0.1 s. An exported game has no source text, therefore the cells and the version are in the name too.
	var key := "%s%d.bin" % [PRINTS, hash([(load("res://src/house/furniture/kitchen_prints.gd") as GDScript).source_code, str(KitchenPrints.CELLS), ProjectSettings.get_setting("application/config/version", "")])]
	var i := _read_prints(key)
	if i == null: i = await _draw_prints(host, key)
	if i == null: return
	i.generate_mipmaps()
	_print.set_shader_parameter("tex_col", ImageTexture.create_from_image(i))


static func _read_prints(key: String) -> Image:
	var f := FileAccess.open_compressed(key, FileAccess.READ, FileAccess.COMPRESSION_ZSTD) if FileAccess.file_exists(key) else null
	var d := f.get_buffer(KitchenPrints.SIZE * KitchenPrints.SIZE * 3) if f else PackedByteArray()
	return Image.create_from_data(KitchenPrints.SIZE, KitchenPrints.SIZE, false, Image.FORMAT_RGB8, d) if d.size() == KitchenPrints.SIZE * KitchenPrints.SIZE * 3 else null


static func _draw_prints(host: Node, key: String) -> Image:
	var vp := SubViewport.new()
	vp.size = Vector2i.ONE * KitchenPrints.SIZE
	vp.disable_3d = true
	vp.msaa_2d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	vp.add_child(KitchenPrints.new())
	host.add_child(vp)
	await World.drawn()
	await World.drawn()
	var i := vp.get_texture().get_image()
	vp.queue_free()
	if i == null: return null
	i.convert(Image.FORMAT_RGB8)
	Keep.write(key, func(f: FileAccess) -> void: f.store_buffer(i.get_data()), true)
	Keep.only(key, "")
	return i


## Place of a printed thing in the picture, 0..1.
static func cell(name: StringName) -> Rect2:
	var r: Rect2 = KitchenPrints.CELLS[name][0]
	return Rect2(r.position / KitchenPrints.SIZE, r.size / KitchenPrints.SIZE)


## A printed sheet that looks to +z. at: its middle. size: ZERO = true size. curl: the lower edge comes forward by this much.
static func card(k: Kit, name: StringName, at: Variant, size := Vector2.ZERO, curl := 0.0) -> void:
	k.tint = Color.WHITE
	var c := cell(name)
	var s: Vector2 = size if size != Vector2.ZERO else KitchenPrints.CELLS[name][1]
	var f := func(u: float, v: float) -> Vector3: return Vector3((u - 0.5) * s.x, (0.5 - v) * s.y, curl * (pow(v, 2.4) + 0.25 * v * sin(u * PI)))
	k._grid(4 if curl > 0.0 else 1, 6 if curl > 0.0 else 1, f, k._xf(at), _print, c.position, c.size, false)


## A label around something round, from the angle a to b in degrees (0 = +z, 90 = +x), standing on `at`.
static func label(k: Kit, name: StringName, radius: float, height: float, at: Variant, a := -50.0, b := 50.0) -> void:
	k.tint = Color.WHITE
	var c := cell(name)
	var f := func(u: float, v: float) -> Vector3:
		var w := deg_to_rad(lerpf(a, b, u))
		return Vector3(sin(w) * radius, height * (1.0 - v), cos(w) * radius)
	k._grid(clampi(int((b - a) / 14.0), 4, 24), 1, f, k._xf(at), _print, c.position, c.size, false)


## A box with printed sides (cereals, treats): front to +z, the sides show `side`, top and bottom are plain.
static func carton(k: Kit, name: StringName, side: StringName, size: Vector3, at: Transform3D, plain: Color) -> void:
	k.box(size - Vector3(0.0006, 0.0, 0.0006), at * Kit.put(0, size.y * 0.5, 0), m(k, &"paper", plain), 0.0012)
	card(k, name, at * Kit.put(0, size.y * 0.5, size.z * 0.5), Vector2(size.x - 0.003, size.y - 0.003))
	card(k, side, at * Kit.put(size.x * 0.5, size.y * 0.5, 0, 90), Vector2(size.z - 0.003, size.y - 0.003))
	card(k, side, at * Kit.put(-size.x * 0.5, size.y * 0.5, 0, -90), Vector2(size.z - 0.003, size.y - 0.003))
