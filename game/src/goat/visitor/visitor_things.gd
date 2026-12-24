class_name VisitorThings
extends RefCounted
## What the man in the chimney brings with him: the sack, the presents, what he hides under, a treat for a loud cat, and the boot that he loses.
##   sack() -> Node3D (its opening is at +y)      present(at, nr) -> Prop      parcel_dress() box_dress() lampshade()       boot(at) -> Node3D with a nest

const PAPERS := [
	[Color(0.62, 0.07, 0.08), Color(0.93, 0.80, 0.42), Vector3(0.30, 0.20, 0.24)],
	[Color(0.10, 0.30, 0.20), Color(0.88, 0.86, 0.80), Vector3(0.22, 0.28, 0.22)],
	[Color(0.90, 0.86, 0.76), Color(0.66, 0.08, 0.09), Vector3(0.36, 0.13, 0.26)],
	[Color(0.18, 0.24, 0.42), Color(0.92, 0.90, 0.86), Vector3(0.12, 0.10, 0.12)]]
static var _looks := {}


## Burlap, 70 cm high, more round than tall, the edge turned over. The bottom is at the origin.
static func sack() -> Node3D:
	var root := Node3D.new()
	root.name = "Sack"
	if not _looks.has("sack"):
		var k := Kit.new()
		var cloth := KitchenParts.m(k, &"linen", Color(0.50, 0.37, 0.24))
		var ring := [[0.0, 0.02], [0.17, 0.0], [0.27, 0.05], [0.315, 0.16], [0.310, 0.29], [0.265, 0.42], [0.205, 0.51], [0.190, 0.56], [0.215, 0.615], [0.235, 0.640], [0.245, 0.625], [0.232, 0.585], [0.222, 0.560]]
		var body := func(u: float, v: float) -> Vector3:
			var f := v * (ring.size() - 1)
			var i := mini(int(f), ring.size() - 2)
			var a: Array = ring[i]
			var b: Array = ring[i + 1]
			var r := lerpf(a[0], b[0], f - i)
			var y := lerpf(a[1], b[1], f - i)
			var w := u * TAU
			var bulge := 0.020 * sin(w * 3.0 + y * 9.0) + 0.012 * sin(w * 5.0 - y * 14.0) + 0.030 * maxf(sin(w * 2.0 + 1.0), 0.0) * smoothstep(0.05, 0.2, y) * smoothstep(0.42, 0.25, y)
			var fold := 0.013 * sin(w * 14.0 + 2.0 * sin(w * 3.0)) * smoothstep(0.36, 0.54, y)
			r = r + (bulge + fold) * smoothstep(0.0, 0.12, r)
			return Vector3(cos(w) * r, y + 0.012 * sin(w * 2.0 + 0.5) * smoothstep(0.5, 0.62, y), -sin(w) * r)
		k.sheet(72, 48, body, Kit.HERE, cloth, Vector2(1.6, 1.0), 0.004)
		k.sheet(24, 3, func(u: float, v: float) -> Vector3: return Vector3(cos(u * TAU) * 0.215 * v, 0.40 + 0.05 * sin(u * TAU * 2.0) * v, -sin(u * TAU) * 0.215 * v), Kit.HERE, KitchenParts.m(k, &"linen", Color(0.10, 0.07, 0.05)), Vector2(0.4, 0.4))
		var cord := []
		for i in 33: cord.append(Vector3(cos(i * TAU / 32.0) * 0.203, 0.545 + 0.004 * sin(i * 1.3), sin(i * TAU / 32.0) * 0.203))
		k.tube(cord, 0.0065, Kit.HERE, KitchenParts.m(k, &"sisal", Color(0.80, 0.68, 0.48)))
		for e: Array in [[Vector3(0.0, 0.545, -0.21), Vector3(0.03, 0.47, -0.245), Vector3(0.02, 0.40, -0.275)], [Vector3(0.0, 0.545, -0.21), Vector3(-0.04, 0.49, -0.235), Vector3(-0.05, 0.43, -0.265)]]: k.tube(e, 0.006, Kit.HERE, KitchenParts.m(k, &"sisal", Color(0.80, 0.68, 0.48)))
		for p: Array in [[Vector3(-0.07, 0.56, 0.05), 0], [Vector3(0.08, 0.52, -0.06), 1], [Vector3(0.03, 0.50, 0.10), 3]]:
			_wrap(k, p[1], Transform3D(Basis.from_euler(Vector3(0.5, p[1] * 1.3, 0.35)), p[0]), 0.62)
		_looks.sack = k.mesh()
	var mi := MeshInstance3D.new()
	mi.name = "Look"
	mi.mesh = _looks.sack
	root.add_child(mi)
	return root


static func _wrap(k: Kit, nr: int, at: Transform3D, small := 1.0) -> void:
	var p: Array = PAPERS[nr % PAPERS.size()]
	var s: Vector3 = p[2] * small
	k.box(s, at * Kit.put(0, s.y * 0.5, 0), KitchenParts.m(k, &"paper", p[0]), 0.004)
	var silk := KitchenParts.m(k, &"velvet", p[1])
	k.box(Vector3(0.022 * sqrt(small), s.y + 0.0024, s.z + 0.0024), at * Kit.put(0, s.y * 0.5, 0), silk, 0.001)
	k.box(Vector3(s.x + 0.0024, s.y + 0.0024, 0.022 * sqrt(small)), at * Kit.put(0, s.y * 0.5, 0), silk, 0.001)
	for i in 6:                                  # loops of the bow
		var a := i * TAU / 6.0 + 0.3
		var out := Vector3(cos(a), 0, sin(a))
		var r := (0.060 if i % 2 == 0 else 0.045) * sqrt(small)
		k.tube([Vector3(0, s.y, 0), out * r * 0.6 + Vector3.UP * (s.y + r * 0.62), out * r + Vector3.UP * (s.y + r * 0.42), out * r * 0.5 + Vector3.UP * (s.y + 0.006), Vector3(0, s.y + 0.004, 0)], 0.0052 * sqrt(small), at, silk, true, 1, 6)


## A real thing: it can be pushed, thrown and sat on.
static func present(at: Transform3D, nr: int) -> Prop:
	var p := Props.make(&"box", at, {"size": PAPERS[nr % PAPERS.size()][2], "title": "present", "worth": 4})
	_dress(p, "present%d" % (nr % PAPERS.size()), func(k: Kit) -> void: _wrap(k, nr, Kit.HERE))
	return p


## Gives a thing other looks. Its shape for the hands and the floor stays.
static func _dress(p: Prop, id: String, make: Callable) -> void:
	if not _looks.has(id):
		var k := Kit.new()
		make.call(k)
		_looks[id] = k.mesh()
	for c in p.get_children(): if c is MeshInstance3D: (c as MeshInstance3D).visible = false
	var mi := MeshInstance3D.new()
	mi.name = "Look"
	mi.mesh = _looks[id]
	p.add_child(mi)


## A box as high as a man on his knees. He sits in it, and boots and beard do not quite fit.
static func box_dress() -> Node3D:
	var root := Node3D.new()
	root.name = "BigPresent"
	var k := Kit.new()
	var paper := KitchenParts.m(k, &"paper", Color(0.16, 0.36, 0.27))
	var silk := KitchenParts.m(k, &"velvet", Color(0.72, 0.07, 0.08))
	var s := Vector3(0.86, 0.92, 0.86)
	var h := s * 0.5
	for q: Array in [[0.0, Vector3(0, 0, -h.z)], [90.0, Vector3(-h.x, 0, 0)], [180.0, Vector3(0, 0, h.z)], [270.0, Vector3(h.x, 0, 0)]]:
		k.box(Vector3(s.x, s.y, 0.012), Transform3D(Basis(Vector3.UP, deg_to_rad(q[0])), (q[1] as Vector3) + Vector3.UP * h.y), paper, 0.004)
		k.box(Vector3(0.085, s.y + 0.003, 0.018), Transform3D(Basis(Vector3.UP, deg_to_rad(q[0])), (q[1] as Vector3) + Vector3.UP * h.y), silk, 0.002)
	k.box(Vector3(s.x + 0.03, 0.05, s.z + 0.03), Kit.put(0, s.y + 0.005, 0), paper, 0.006)
	k.box(Vector3(0.085, 0.055, s.z + 0.036), Kit.put(0, s.y + 0.006, 0), silk, 0.002)
	k.box(Vector3(s.x + 0.036, 0.055, 0.085), Kit.put(0, s.y + 0.006, 0), silk, 0.002)
	for i in 8:
		var a := i * TAU / 8.0
		var out := Vector3(cos(a), 0, sin(a))
		var r := 0.24 if i % 2 == 0 else 0.17
		k.tube([Vector3(0, s.y + 0.03, 0), out * r * 0.6 + Vector3.UP * (s.y + 0.03 + r * 0.62), out * r + Vector3.UP * (s.y + 0.03 + r * 0.40), out * r * 0.5 + Vector3.UP * (s.y + 0.04), Vector3(0, s.y + 0.03, 0)], 0.020, Kit.HERE, silk, true, 1, 8)
	k.build(root, "Look")
	return root


## The shade of a floor lamp, for a man who is a floor lamp. The origin is the head joint.
static func lampshade() -> Node3D:
	var root := Node3D.new()
	root.name = "Lampshade"
	var k := Kit.new()
	var cloth := KitchenParts.m(k, &"linen", Color(0.88, 0.80, 0.64))
	k.sheet(48, 2, func(u: float, v: float) -> Vector3:
		var r := lerpf(0.235, 0.150, v)
		return Vector3(cos(u * TAU) * r, lerpf(-0.055, 0.265, v), -sin(u * TAU) * r), Kit.HERE, cloth, Vector2(1.4, 0.34), 0.003)
	for e: Array in [[0.235, -0.055], [0.150, 0.265]]:
		var ring := []
		for i in 49: ring.append(Vector3(cos(i * TAU / 48.0) * float(e[0]), e[1], sin(i * TAU / 48.0) * float(e[0])))
		k.tube(ring, 0.005, Kit.HERE, KitchenParts.m(k, &"cotton", Color(0.55, 0.40, 0.24)))
	k.build(root, "Look")
	return root


## The cap that a cat has stolen: the same felt and wool as on his head.
static func cap(at: Transform3D) -> Prop:
	var p := Props.make(&"hat", at, {"color": Color(0.62, 0.05, 0.05), "title": "his cap"}, false)
	for c in p.get_children(): if c is MeshInstance3D: (c as MeshInstance3D).visible = false
	var m := VisitorBody.meshes()
	var mid := (m.cap as ArrayMesh).get_aabb().get_center()
	for k: String in ["cap", "cap_fuzz"]:
		var mi := MeshInstance3D.new()
		mi.name = k
		mi.mesh = m[k]
		mi.position = -mid + p.look.box.get_center()
		if k == "cap": mi.material_override = VisitorBody.cloth_mat()
		else:
			var f := ShaderMaterial.new()
			f.shader = load("res://shaders/human/hair.gdshader")
			VisitorBody._white(f)
			mi.material_override = f
		p.add_child(mi)
	return p


## A lump of coal: the best ball in the house, and it writes on everything.
static func coal(at: Transform3D) -> Prop:
	var p := Props.make(&"ball", at, {"size": Vector3(0.062, 0.062, 0.062), "color": Color(0.03, 0.03, 0.03), "title": "a lump of coal"}, false)
	_dress(p, "coal", func(k: Kit) -> void:
		k.sheet(14, 9, func(u: float, v: float) -> Vector3:
			var d := Vector3(cos(u * TAU) * sin(v * PI), cos(v * PI), -sin(u * TAU) * sin(v * PI))
			var r := 0.031 * (0.90 + 0.14 * absf(sin(d.x * 5.0 + 1.0) * cos(d.y * 4.0 - d.z * 3.0)) - 0.10 * absf(sin(d.z * 7.0 + d.y * 3.0)))
			return d * r, Kit.HERE, KitchenParts.m(k, &"terracotta", Color(0.035, 0.034, 0.036)), Vector2(0.2, 0.1)))
	return p


## Star, fish, heart: what he has in his pocket for loud cats.
static func treat(at: Vector3, v: Vector3) -> Prop:
	var p := Props.make(&"button", Transform3D(Basis(), at), {"size": Vector3(0.022, 0.009, 0.022), "color": Color(0.62, 0.40, 0.18), "title": "treat"}, false)
	p.linear_velocity = v
	p.angular_velocity = Vector3(randf_range(-8, 8), randf_range(-8, 8), randf_range(-8, 8))
	return p


## The boot that fell down behind him. It lies on its side for ever, and a cat fits in.
static func boot(at: Transform3D) -> Node3D:
	var root := Node3D.new()
	root.name = "OneBoot"
	root.add_to_group(&"one_boot")
	World.stage.add_child(root)
	root.global_transform = at
	if World.house and World.house.get("view"): World.house.view.attach(&"living", root)
	var mi := MeshInstance3D.new()
	mi.name = "Look"
	mi.mesh = VisitorBody.meshes().boot
	mi.material_override = VisitorBody.cloth_mat()
	(mi.material_override as ShaderMaterial).set_shader_parameter("soot", 0.45)
	mi.transform = Transform3D(Basis(Vector3.BACK, PI * 0.5).scaled(Vector3.ONE * 1.25), Vector3(0.24, 0.088, 0.02))
	root.add_child(mi)
	for b: Array in [[Vector3(0.44, 0.03, 0.20), Vector3(0.0, 0.015, 0.03)], [Vector3(0.10, 0.17, 0.34), Vector3(0.21, 0.085, -0.03)]]:
		Kit.solid(root, b[0], b[1], &"fabric", Color(0.06, 0.05, 0.05))
	var n := Uses.Nest.new()
	n.spot = root.global_transform * Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-0.02, 0.035, 0.02))
	n.prompt = "Sleep in the boot"
	n.put_on(root, Vector3(0.0, 0.08, 0.02), 0.26)
	return root
