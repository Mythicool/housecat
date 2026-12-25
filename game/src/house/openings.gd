class_name Openings
extends RefCounted
## Windows and the glass door to the porch: frames, bars, sills, handles and panes. Everything is placed in the frame of the opening (Shell.frame): z = 0 is the inner face
## of the wall, the garden lies at -z.

const FRAME_Z := -0.165          ## the glass stands here
const SILL_OUT := 0.045          ## how far the sill board reaches into the room


static func window(root: Node3D, name: StringName, o: Dictionary) -> void:
	var f := Shell.frame(o)
	var w := Shell.width(o)
	var h: float = o.head - o.sill
	var white := Mats.of("painted_wood")
	var k := Kit.new()
	k.frame = f * Transform3D(Basis.IDENTITY, Vector3(0, o.sill, 0))
	_lining(k, w, h, white, true)
	# fixed frame
	var e := 0.045
	for s: float in [-1.0, 1.0]: k.box(Vector3(e, h, 0.075), Vector3(s * (w - e) * 0.5, h * 0.5, FRAME_Z), white, 0.003)
	for y: float in [e * 0.5, h - e * 0.5]: k.box(Vector3(w - e * 2.0, e, 0.075), Vector3(0, y, FRAME_Z), white, 0.003)
	var n := 1 if w < 0.9 else 2
	var iw := (w - e * 2.0) / n
	var ih := h - e * 2.0
	var milk := name == &"bath_north"
	for i in n:
		var c := Vector3(-w * 0.5 + e + iw * (i + 0.5), e + ih * 0.5, FRAME_Z + 0.012)
		_sash(k, root, c, Vector2(iw - 0.004, ih - 0.004), 0.044, white, maxi(1, roundi(iw / 0.44)), maxi(1, roundi(ih / 0.52)), milk)
	# Mortised hinges leave only the knuckles and ends of the pins exposed.
	var brass := Mats.of("brass", Color(0.94, 0.90, 0.84))
	for i in n:
		var x := (w * 0.5 - e) * (-1.0 if i == 0 else 1.0)
		for y: float in [e + 0.16, h - e - 0.16]:
			k.lathe(HINGE, Vector3(x, y, FRAME_Z + 0.040), brass, 0.0, 8)
	var hx := 0.022 if n == 2 else w * 0.5 - e - 0.022
	var hy := clampf(1.25 - o.sill, 0.18, h * 0.5)
	var latch := Kit.put(hx, hy, FRAME_Z + 0.036)
	k.slab(Vector3(0.026, 0.006, 0.115), 0.010, latch * Kit.put(0, 0, 0, 0, 90), brass, 0.0015)
	for y: float in [-0.044, 0.044]:
		k.lathe([[0.0038, 0.0], [0.0034, 0.001], [0, 0.0016]], latch * Kit.put(0, y, 0.0028, 0, 90), brass, 0.0, 8)
	k.lathe([[0.012, 0.002], [0.012, 0.006], [0.009, 0.008], [0.008, 0.012], [0.006, 0.012]], latch * Kit.put(0, 0, 0, 0, 90), brass, 0.0006, 12)
	k.tube([Vector3(0, 0, 0.008), Vector3(0, 0, 0.026), Vector3(0, -0.03, 0.034), Vector3(0, -0.09, 0.031), Vector3(0, -0.113, 0.032)], [0.0075, 0.0075, 0.0072, 0.0058, 0.008], latch, brass, true, 2)
	_sill(k, w, white)
	# stone sill outside with a cushion of snow
	k.box(Vector3(w + 0.10, 0.05, 0.17), Transform3D(Basis(Vector3.RIGHT, 0.10), Vector3(0, -0.018, -0.265)), Mats.of("marble", Color(0.72, 0.71, 0.69)), 0.006)
	_snow_cushion(k, w, name.hash())
	k.build(root, "Window_" + name)
	k = Kit.new()
	k.frame = f
	Shell.casing(k, HERE, w, o.sill + 0.008, o.head, 0.0, white)
	k.build(root, "Casing_" + name)
	Kit.solid(root, Vector3(w + 0.22, 0.032, 0.13 + SILL_OUT), f * Kit.put(0, o.sill - 0.008, (SILL_OUT - 0.13) * 0.5), &"wood", null, World.L_WORLD).name = "SillBoard_" + name
	Kit.solid(root, Vector3(w, h, 0.03), f * Kit.put(0, o.sill + h * 0.5, FRAME_Z), &"glass", null, World.L_WORLD).name = "Glass_" + name

const HERE := Transform3D.IDENTITY
const HINGE := [
	[0, -0.039], [0.005, -0.038], [0.007, -0.035], [0.007, -0.002],
	[0.005, 0.0], [0.007, 0.002], [0.007, 0.035], [0.008, 0.036], [0.008, 0.038], [0, 0.039]
]


## Boards that cover the wall inside of the hole.
static func _lining(k: Kit, w: float, h: float, mat: Material, _bottom: bool) -> void:
	var d := absf(FRAME_Z) - 0.03
	for s: float in [-1.0, 1.0]: k.box(Vector3(0.018, h, d), Vector3(s * (w * 0.5 - 0.007), h * 0.5, -d * 0.5 + 0.002), mat, 0.002)
	k.box(Vector3(w, 0.018, d), Vector3(0, h - 0.007, -d * 0.5 + 0.002), mat, 0.002)


static func _sill(k: Kit, w: float, mat: Material) -> void:
	var d := 0.13 + SILL_OUT
	var over := Shell.CASING + 0.022
	# the board has ears: it is wider in front of the wall than inside the hole
	var x := w * 0.5
	var out := [Vector2(-x + 0.002, 0.13), Vector2(-x + 0.002, 0.0), Vector2(-x - over, 0.0), Vector2(-x - over, -SILL_OUT + 0.012), Vector2(-x - over + 0.012, -SILL_OUT), Vector2(x + over - 0.012, -SILL_OUT), Vector2(x + over, -SILL_OUT + 0.012), Vector2(x + over, 0.0), Vector2(x - 0.002, 0.0), Vector2(x - 0.002, 0.13)]
	k.extrude(out, 0.030, Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), Vector3(0, -0.007, 0)), mat, 0.007)

	# The apron runs left to right, so the first coordinate points down.
	# Walk the profile from the foot up for the moulding to face the room.
	k.trim([[0.077, 0.0], [0.077, 0.011], [0.074, 0.015], [0.069, 0.016],
			[0.065, 0.012], [0.058, 0.014], [0.022, 0.014], [0.021, 0.018],
			[0.014, 0.019], [0.005, 0.028], [0.0, 0.028], [0.0, 0.0]],
			[Vector3(-x - Shell.CASING, -0.022, 0.0), Vector3(x + Shell.CASING, -0.022, 0.0)], Vector3.BACK, mat)


## One frame with bars and a pane of glass per field.
static func _sash(k: Kit, root: Node3D, c: Vector3, size: Vector2, rail: float, mat: Material, cols: int, rows: int, milk := false, deep := 0.045, bottom := 0.0) -> void:
	var b := maxf(rail, bottom)
	for s: float in [-1.0, 1.0]: k.box(Vector3(rail, size.y, deep), c + Vector3(s * (size.x - rail) * 0.5, 0, 0), mat, 0.004)
	k.box(Vector3(size.x - rail * 2.0 + 0.002, rail, deep), c + Vector3(0, (size.y - rail) * 0.5, 0), mat, 0.004)
	k.box(Vector3(size.x - rail * 2.0 + 0.002, b, deep), c + Vector3(0, -(size.y - b) * 0.5, 0), mat, 0.004)
	var gw := size.x - rail * 2.0
	var gh := size.y - rail - b
	var mid := c + Vector3(0, (b - rail) * 0.5, 0)
	for i in range(1, cols): k.box(Vector3(0.021, gh + 0.004, 0.030), mid + Vector3(-gw * 0.5 + gw * i / cols, 0, 0), mat, 0.006)
	for j in range(1, rows): k.box(Vector3(gw + 0.004, 0.021, 0.0296), mid + Vector3(0, -gh * 0.5 + gh * j / rows, 0), mat, 0.006)
	for i in cols: for j in rows:
		var p := mid + Vector3(-gw * 0.5 + gw * (i + 0.5) / cols, -gh * 0.5 + gh * (j + 0.5) / rows, 0)
		pane(root, k.frame * Transform3D(Basis.IDENTITY, p), Vector2(gw / cols, gh / rows), milk)
		# Bars straddle the boundary of two panes. Fit a mitred bead to the
		# exposed opening, allowing half the bar width on internal edges.
		var left := p.x - gw * 0.5 / cols + (0.0105 if i > 0 else 0.0)
		var right := p.x + gw * 0.5 / cols - (0.0105 if i < cols - 1 else 0.0)
		var low := p.y - gh * 0.5 / rows + (0.0105 if j > 0 else 0.0)
		var high := p.y + gh * 0.5 / rows - (0.0105 if j < rows - 1 else 0.0)
		var rim := [Vector3(right, low, p.z), Vector3(right, high, p.z), Vector3(left, high, p.z), Vector3(left, low, p.z)]
		k.trim([[0.003, 0.011], [-0.002, 0.011], [-0.007, 0.006], [-0.007, 0.002]], rim, Vector3.BACK, mat, true, 0.0)
		# A narrow putty line seats the glass. Vertex tint keeps it in the same surface.
		k.tint = Color("998d7b")
		k.trim([[-0.007, 0.002], [-0.010, 0.0015], [-0.010, -0.001]], rim, Vector3.BACK, mat, true, 0.0)
		k.tint = Color.WHITE


## A sheet of window glass, the garden behind it at -z. UV: metres from the lower left corner, UV2: size of the pane, so the frost knows where the corners are.
static func pane(root: Node3D, at: Transform3D, size: Vector2, milk := false) -> void:
	_panes.append([root, at, size, milk])

static var _panes: Array = []

## All panes of the house become one mesh.
static func finish_panes(root: Node3D) -> void:
	var by_root := {}
	for p: Array in _panes:
		var key := [p[0], p[3]]
		if not by_root.has(key): by_root[key] = []
		by_root[key].append(p)
	_panes.clear()
	for key: Array in by_root:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for p: Array in by_root[key]:
			var at: Transform3D = p[1]
			var s: Vector2 = p[2]
			for q: Vector2 in [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 1), Vector2(1, 0), Vector2(0, 0)]:
				st.set_uv(q * s)
				st.set_uv2(s)
				st.set_normal(at.basis.z)
				st.set_tangent(Plane(at.basis.x, 1.0))
				st.add_vertex(at * Vector3((q.x - 0.5) * s.x, (q.y - 0.5) * s.y, 0))
		var m := MeshInstance3D.new()
		m.name = "Panes"
		m.mesh = st.commit()
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/house/window.gdshader")
		mat.set_shader_parameter("milk", 1.0 if key[1] else 0.0)
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		(key[0] as Node3D).add_child(m)


static func _snow_cushion(k: Kit, w: float, id: int) -> void:
	var n := FastNoiseLite.new()
	n.seed = id
	n.frequency = 6.0
	var f := func(u: float, v: float) -> Vector3:
		var x := (u - 0.5) * (w + 0.04)
		var edge := minf(minf(u, 1.0 - u) * 14.0, 1.0)
		var bump := sin(PI * clampf(v, 0.0, 1.0))
		return Vector3(x, 0.004 + (0.022 + 0.030 * (0.5 + 0.5 * n.get_noise_1d(x))) * pow(bump, 0.6) * edge, lerpf(-0.355, -0.205, v))
	k.sheet(28, 8, f, HERE, "snow", Vector2(w, 0.15))


## The big glass door to the porch: a fixed half and a half that slides (leaves[name], a Leaf). It is locked until somebody has built a place behind it (src/goat/porch).
static var leaves := {}

const SASH := 0.066              ## width of the wood round the panes of the glass door

static func slider(root: Node3D, name: StringName, o: Dictionary) -> void:
	var f := Shell.frame(o)
	var w := Shell.width(o)
	var h: float = o.head
	var white := Mats.of("painted_wood")
	var steel := Mats.of("brushed_metal")
	var k := Kit.new()
	k.frame = f
	_lining(k, w, h, white, false)
	var e := 0.05
	for s: float in [-1.0, 1.0]: k.box(Vector3(e, h, 0.13), Vector3(s * (w - e) * 0.5, h * 0.5, FRAME_Z), white, 0.003)
	k.box(Vector3(w - e * 2.0, e, 0.13), Vector3(0, h - e * 0.5, FRAME_Z), white, 0.003)
	k.box(Vector3(w, 0.022, 0.30), Vector3(0, 0.005, -0.15), "oak", 0.004)
	for z: float in [-0.025, 0.030]: k.box(Vector3(w - e * 2.0, 0.008, 0.007), Vector3(0, 0.019, FRAME_Z + z), steel, 0.001)
	var size := Vector2((w - e * 2.0 + 0.06) * 0.5, h - e - 0.024)
	var x := w * 0.5 - e - size.x * 0.5
	_sash(k, root, Vector3(x, 0.022 + size.y * 0.5, FRAME_Z - 0.025), size, SASH, white, 1, 1, false, 0.040, 0.125)
	Shell.casing(k, HERE, w, 0.0, h, 0.0, white)
	k.build(root, "Slider_" + name)
	Kit.solid(root, Vector3(size.x + e, h, 0.08), f * Kit.put(x + e * 0.5, h * 0.5, FRAME_Z), &"glass", null, World.L_WORLD).name = "Glass_" + name
	for s: float in [-1.0, 1.0]: Kit.solid(root, Vector3(e, h, 0.13), f * Kit.put(s * (w - e) * 0.5, h * 0.5, FRAME_Z), &"wood", null, World.L_WORLD).name = "Post_" + name
	Kit.solid(root, Vector3(w, 0.10, 0.13), f * Kit.put(0, h + 0.0, FRAME_Z), &"wood", null, World.L_WORLD).name = "Lintel_" + name
	leaves[name] = _sliding(root, f * Kit.put(-x, 0.022, FRAME_Z + 0.030), size, white, steel)


## The half that slides. Its own space: the middle of its lower edge, seen from the room it slides to the right, the garden lies at -z.
static func _sliding(root: Node3D, at: Transform3D, size: Vector2, white: Material, steel: Material) -> Leaf:
	var l := Leaf.slide(root, "GlassDoor", at, Vector3.RIGHT, size.x - SASH * 2.0, 8.0)          # it runs on rollers, so it feels light
	var k := Kit.new()
	_sash(k, l, Vector3(0, size.y * 0.5, 0), size, SASH, white, 1, 1, false, 0.040, 0.125)
	var x := size.x * 0.5 - SASH * 0.5                  # the handle is in the middle of the door. The other edge, where the gap opens, is behind the curtain
	k.slab(Vector3(0.034, 0.008, 0.20), 0.012, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, 0.998, 0.024)), steel, 0.002)
	k.tube([Vector3(x, 0.928, 0.026), Vector3(x, 0.933, 0.058), Vector3(x, 0.998, 0.066), Vector3(x, 1.063, 0.058), Vector3(x, 1.068, 0.026)], 0.007, HERE, steel, true, 1)
	k.build(l, "Looks")
	l.solid(Vector3(size.x, size.y, 0.040), Vector3(0, size.y * 0.5, 0), &"glass")
	l.handle = Vector3(x, 0.998, 0.062)
	l.sound = &"slider"
	l.loud = 0.35
	l.locked = true
	return l
