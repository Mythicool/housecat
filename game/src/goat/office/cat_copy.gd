class_name CatCopy
extends RefCounted
## What a cat looks like from below, pressed flat on a sheet of glass, in black and white: the picture on the paper. It is drawn once for each copy from the bones as they lie over the glass
## (shaders/goat/cat_copy.gdshader), and all sheets of this copy share it.
##   var c := CatCopy.new()     c.see(x, from, to)  again and again while the light goes by: what the light has passed is kept. A cat that walks off leaves half of itself
##   await c.develop(host)      c.tex               c.sheet(at) -> Prop             c.pack() / CatCopy.from(list)        what(): paw, sit, lie, loaf, stand, limp, nothing

const FIELD := Vector2(0.420, 0.297)             ## metres of glass on one sheet
const SIZE := Vector2i(592, 420)
const N := 32
const A4 := Vector3(0.297, 0.0005, 0.210)
## from, to, radius there (millimetres), kind: 0 fur, 1 front paw, 2 hind paw, 3 face
const PARTS := [["hips", "spine2", 52, 56, 0], ["spine2", "chest", 56, 52, 0], ["chest", "neck1", 50, 40, 0], ["neck1", "head", 36, 38, 0],
	["thigh_l", "shin_l", 34, 21, 0], ["shin_l", "hock_l", 18, 11, 0], ["hock_l", "foot_l", 10, 12, 0], ["thigh_r", "shin_r", 34, 21, 0], ["shin_r", "hock_r", 18, 11, 0], ["hock_r", "foot_r", 10, 12, 0],
	["upperarm_l", "forearm_l", 21, 15, 0], ["forearm_l", "hand_l", 13, 11, 0], ["upperarm_r", "forearm_r", 21, 15, 0], ["forearm_r", "hand_r", 13, 11, 0],
	["tail1", "tail3", 15, 14, 0], ["tail3", "tail5", 14, 13, 0], ["tail5", "tail7", 13, 12, 0], ["tail7", "tail8", 12, 8, 0],
	["hand_l", "toes_l", 12, 13, 1], ["hand_r", "toes_r", 12, 13, 1], ["hock_l", "foot_l", 12, 13, 2], ["hock_r", "foot_r", 12, 13, 2], ["head", "jaw", 38, 26, 3]]

static var _mesh: Mesh
static var _flat: ImageTexture

var a := PackedVector4Array()    ## for each part: x and y on the sheet (0..1), radius (metres), height above the glass
var b := PackedVector4Array()
var kinds := PackedFloat32Array()                ## -1: the light has not passed it, or it was too far away
var tex: ImageTexture
var mat: ShaderMaterial
var pose: StringName = &"nothing"
var _ids := PackedInt32Array()


func _init() -> void:
	a.resize(N)
	b.resize(N)
	kinds.resize(N)
	kinds.fill(-1.0)


## glass: the space of the glass, x along the long side, z to the front, y = 0 on it. from .. to: where the light was and is now, 0 .. 1 along x.
func see(glass: Transform3D, from: float, to: float) -> void:
	var skel := Office.skel()
	if skel == null: return
	if _ids.is_empty(): for p: Array in PARTS: _ids.append_array([skel.find_bone(p[0]), skel.find_bone(p[1])])
	var x := glass.affine_inverse() * skel.global_transform
	for i in PARTS.size():
		var p: Array = PARTS[i]
		var bone := skel.get_bone_global_pose(_ids[i * 2 + 1])
		var q := x * bone.origin
		var o := x * skel.get_bone_global_pose(_ids[i * 2]).origin
		if p[4] == 3:                                # the face looks along -z of the head
			var h := skel.get_bone_global_pose(_ids[i * 2])
			o = x * h.origin
			q = x * (h * Vector3(0, 0.0, -0.060))
		var u := 0.5 - q.x / FIELD.x
		if u < from or u >= to: continue
		var r0: float = p[2] * 0.001
		var r1: float = p[3] * 0.001
		var h0 := maxf(o.y - r0, 0.0)
		var h1 := maxf(q.y - (r1 if p[4] in [0, 3] else 0.014), 0.0)
		if absf(q.y) > 0.32 or q.y < -0.05 or absf(q.x) > 0.36 or absf(q.z) > 0.30:
			kinds[i] = -1.0
			continue
		# what is pressed gets wider
		a[i] = Vector4(0.5 - o.x / FIELD.x, 0.5 + o.z / FIELD.y, r0 * (1.0 + 0.30 * exp(-h0 * 40.0)), h0)
		b[i] = Vector4(u, 0.5 + q.z / FIELD.y, r1 * (1.0 + 0.30 * exp(-h1 * 40.0)), h1)
		kinds[i] = p[4]


## How much of a cat is on it, 0 .. 1.
func full() -> float:
	var n := 0
	for i in PARTS.size(): if kinds[i] >= 0.0 and b[i].w < 0.16 and b[i].x > 0.0 and b[i].x < 1.0 and b[i].y > 0.0 and b[i].y < 1.0: n += 1
	return n / float(PARTS.size())


## Draws it. Nobody has to wait: the sheets that are already there get the picture when it is done.
func develop(host: Node) -> void:
	_make_mat()
	if DisplayServer.get_name() == "headless": return          # a test without a window has no pictures
	var order := []
	for i in N: if kinds[i] >= 0.0: order.append(i)
	order.sort_custom(func(i: int, j: int) -> bool: return minf(a[i].w, b[i].w) - (0.02 if kinds[i] > 0.5 else 0.0) > minf(a[j].w, b[j].w) - (0.02 if kinds[j] > 0.5 else 0.0))          # the nearest one comes last
	var a2 := PackedVector4Array()
	var b2 := PackedVector4Array()
	var k2 := PackedFloat32Array()
	for i: int in order:
		a2.append(a[i])
		b2.append(b[i])
		k2.append(kinds[i])
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/goat/cat_copy.gdshader")
	m.set_shader_parameter("count", order.size())
	a2.resize(N)
	b2.resize(N)
	k2.resize(N)
	m.set_shader_parameter("a", a2)
	m.set_shader_parameter("b", b2)
	m.set_shader_parameter("kinds", k2)
	m.set_shader_parameter("grain", float(hash(a2) % 1000))
	var vp := SubViewport.new()
	vp.size = SIZE
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var r := ColorRect.new()
	r.size = SIZE
	r.material = m
	vp.add_child(r)
	host.add_child(vp)
	await World.drawn()
	await World.drawn()
	if not is_instance_valid(vp): return
	var i := vp.get_texture().get_image()
	vp.queue_free()
	if i == null or i.is_empty(): return
	i.convert(Image.FORMAT_L8)          # R8 would come back red
	i.convert(Image.FORMAT_RGB8)
	i.generate_mipmaps()
	tex = ImageTexture.create_from_image(i)
	mat.set_shader_parameter("tex_col", tex)


func _make_mat() -> void:
	if mat: return
	if _flat == null:
		var f := Image.create(1, 1, false, Image.FORMAT_RGBA8)
		f.set_pixel(0, 0, Color(0.5, 0.5, 0.62, 1.0))
		_flat = ImageTexture.create_from_image(f)
	var white := Image.create(1, 1, false, Image.FORMAT_RGB8)
	white.fill(Color(0.93, 0.93, 0.91))
	mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/house/house.gdshader")
	mat.resource_name = "cat_copy"
	mat.set_shader_parameter("tex_relief", _flat)
	mat.set_shader_parameter("tex_col", ImageTexture.create_from_image(white))
	mat.set_shader_parameter("gain", 1000.0)
	mat.set_shader_parameter("shiny", 0.4)


## A sheet with a small bend, printed on both sides, because nobody laughs about the back of a joke. y up, the lower edge of the picture at +z.
func look() -> MeshInstance3D:
	_make_mat()
	if _mesh == null:
		var k := Kit.new()
		var bend := func(u: float) -> float: return 0.010 * (1.0 - cos((u - 0.5) * 3.4)) + 0.0012 * sin(u * 23.0)
		k._grid(12, 2, func(u: float, v: float) -> Vector3: return Vector3((u - 0.5) * A4.x, 0.0010 + bend.call(u), (v - 0.5) * A4.z), Transform3D.IDENTITY, mat, Vector2.ZERO, Vector2.ONE, false)
		k._grid(12, 2, func(u: float, v: float) -> Vector3: return Vector3((0.5 - u) * A4.x, 0.0004 + bend.call(1.0 - u), (v - 0.5) * A4.z), Transform3D.IDENTITY, mat, Vector2.ZERO, Vector2.ONE, false)
		var n := Node3D.new()
		_mesh = k.build(n, "Sheet").mesh
		n.free()
	var i := MeshInstance3D.new()
	i.name = "Copy"
	i.mesh = _mesh
	i.material_override = mat
	i.visibility_range_end = 14.0
	return i


func sheet(at: Transform3D) -> Prop:
	var p := Props.make(&"paper", at, {"size": A4, "title": "photocopy of a cat", "worth": 0}, false)
	for c in p.get_children(): if c is MeshInstance3D: (c as MeshInstance3D).mesh = null
	p.add_child(look())
	p.set_meta("cat_copy", self)
	p.is_toy = true                              # nobody carries twenty sheets back to the printer, one by one
	p.set_meta("slips", true)
	return p


func pack() -> Array:
	var l := [[String(pose)]]
	for i in N:
		if kinds[i] < 0.0: continue
		l.append([i, kinds[i], a[i].x, a[i].y, a[i].z, a[i].w, b[i].x, b[i].y, b[i].z, b[i].w].map(func(v: Variant) -> float: return snappedf(float(v), 0.0001)))
	return l


static func from(l: Array) -> CatCopy:
	var c := CatCopy.new()
	for r: Variant in l:
		if r is Array and r.size() == 1: c.pose = StringName(str(r[0]))
		if not r is Array or r.size() != 10: continue
		var i := clampi(int(r[0]), 0, N - 1)
		c.kinds[i] = float(r[1])
		c.a[i] = Vector4(r[2], r[3], r[4], r[5])
		c.b[i] = Vector4(r[6], r[7], r[8], r[9])
	return c
