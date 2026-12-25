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
	# A shallow rebate catches the two millimetres of clearance on all
	# four edges. The seal sits behind the wood, clear of the glazing.
	var e := 0.045
	var x := w * 0.5 - e
	var rim := [Vector3(x, e, FRAME_Z), Vector3(x, h - e, FRAME_Z),
			Vector3(-x, h - e, FRAME_Z), Vector3(-x, e, FRAME_Z)]
	k.trim([[e, -0.0375], [e, 0.0375], [0.020, 0.0375], [0.018, 0.040],
			[0.015, 0.041], [0.012, 0.039], [0.011, 0.0375], [0.002, 0.0375],
			[0.0, 0.0355], [0.0, -0.011], [-0.011, -0.011], [-0.011, -0.024],
			[0.0, -0.024], [0.0, -0.0375], [e, -0.0375]], rim, Vector3.BACK, white, true, 0.0008)
	var n := 1 if w < 0.9 else 2
	var iw := (w - e * 2.0) / n
	var ih := h - e * 2.0
	# Seat the weather strip just below the arrises. The deep, pale
	# sides of an empty joint pick up a bright glint from the snow.
	k.tint = Color("aea292")
	k.trim([[0.001, 0.0342], [-0.0045, 0.0342]], rim, Vector3.BACK, white, true, 0.0)
	if n == 2:
		var z := FRAME_Z + 0.034
		k.quad(Vector3(-0.004, h - e, z), Vector3(0.004, h - e, z),
				Vector3(0.004, e, z), Vector3(-0.004, e, z), white)
		k.box(Vector3(0.027, ih + 0.003, 0.012), Vector3(0, h * 0.5, FRAME_Z - 0.016), white, 0.0)
	k.tint = Color.WHITE
	var milk := name == &"bath_north"
	var cols := maxi(1, roundi(iw / 0.44))
	var rows := maxi(1, roundi(ih / 0.52))
	var size := Vector2(iw - 0.004, ih - 0.004)
	var shade := _window_shadow(k.frame, w, h, e, white)
	for i in n:
		var c := Vector3(-x + iw * (i + 0.5), h * 0.5, FRAME_Z + 0.012)
		_sash(k, root, c, size, 0.044, white, cols, rows, milk)
		if shade: _shadow_sash(shade, c, size, cols, rows, white)
	var brass := Mats.of("brass", Color(0.94, 0.90, 0.84))
	for i in n:
		var side := -1.0 if i == 0 else 1.0
		for y: float in [e + 0.16, h - e - 0.16]:
			_hinge(k, x * side, y, side, brass)
	var hx := 0.022 if n == 2 else x - 0.022
	var hy := clampf(1.25 - o.sill, 0.18, h * 0.5)
	var latch := Kit.put(hx, hy, FRAME_Z + 0.0345)
	_fastener(k, latch, brass, n == 2)
	if shade:
		shade.box(Vector3(0.030, 0.116, 0.008), latch, white, 0.0)
		shade.box(Vector3(0.017, 0.118, 0.015), latch * Kit.put(0.006, -0.055, 0.035), white, 0.0)
		shade.box(Vector3(0.016, 0.017, 0.036), latch * Kit.put(0, 0, 0.018), white, 0.0)
	_sill(k, w, white)
	# stone sill outside with a cushion of snow
	k.box(Vector3(w + 0.10, 0.05, 0.17), Transform3D(Basis(Vector3.RIGHT, 0.10), Vector3(0, -0.018, -0.265)), Mats.of("marble", Color(0.72, 0.71, 0.69)), 0.006)
	_snow_cushion(k, w, name.hash())
	var window_node := k.build(root, "Window_" + name)
	if shade: window_node.set_meta(&"kit", shade)
	k = Kit.new()
	k.frame = f
	Shell.casing(k, HERE, w, o.sill + 0.008, o.head, 0.0, white)
	k.build(root, "Casing_" + name)
	Kit.solid(root, Vector3(w + 0.22, 0.032, 0.13 + SILL_OUT), f * Kit.put(0, o.sill - 0.008, (SILL_OUT - 0.13) * 0.5), &"wood", null, World.L_WORLD).name = "SillBoard_" + name
	Kit.solid(root, Vector3(w, h, 0.03), f * Kit.put(0, o.sill + h * 0.5, FRAME_Z), &"glass", null, World.L_WORLD).name = "Glass_" + name

const HERE := Transform3D.IDENTITY
const HINGE := [
	[0, -0.040], [0.004, -0.039], [0.0065, -0.036], [0.0065, -0.014],
	[0.005, -0.013], [0.0065, -0.012], [0.0065, 0.012], [0.005, 0.013],
	[0.0065, 0.014], [0.0065, 0.035], [0.008, 0.036], [0.008, 0.038],
	[0.005, 0.040], [0, 0.041]
]


## The fixed and free leaves meet at the pin. Only the rolled edges of
## the leaves show above the mortise, behind alternating knuckles.
static func _hinge(k: Kit, x: float, y: float, side: float, brass: Material) -> void:
	k.tint = Color("ac865f")
	for dy: float in [-0.0245, 0.0245]:
		k.box(Vector3(0.012, 0.020, 0.007), Vector3(x + side * 0.005, y + dy, FRAME_Z + 0.037), brass, 0.0)
	k.box(Vector3(0.014, 0.022, 0.010), Vector3(x - side * 0.006, y, FRAME_Z + 0.035), brass, 0.0)
	k.tint = Color.WHITE
	k.lathe(HINGE, Vector3(x, y, FRAME_Z + 0.042), brass, 0.0, 8)


## The shoulder of the screw sits just below the plate. The screwdriver
## slot is on the little flat at the crown.
static func _screw(k: Kit, at: Transform3D, metal: Material) -> void:
	k.tint = Color("dcd6ca")
	k.lathe([[0.0036, -0.0003], [0.0036, 0.0003], [0.0029, 0.0011], [0, 0.0011]],
			at * Kit.put(0, 0, 0, 0, 90), metal, 0.0, 8)
	k.tint = Color("4c4036")
	k.quad(at * Vector3(-0.0027, 0.00045, 0.00125), at * Vector3(0.0027, 0.00045, 0.00125),
			at * Vector3(0.0027, -0.00045, 0.00125), at * Vector3(-0.0027, -0.00045, 0.00125), metal)
	k.tint = Color.WHITE


## The sprung tongue bridges the meeting stiles and tucks under the
## turned lip of the keep. The lever curves back towards the window.
static func _fastener(k: Kit, at: Transform3D, brass: Material, paired: bool) -> void:
	k.tint = Color("aa8664")
	k.extrude(Kit.round_rect(0.032, 0.120, 0.012, 3), 0.004, at * Kit.put(0, 0, 0.0015), brass, 0.0008, true)
	k.tint = Color("e6d6bb")
	k.extrude(Kit.round_rect(0.027, 0.115, 0.010, 3), 0.003, at * Kit.put(0, 0, 0.0045), brass, 0.001, true)
	for s: float in [-1.0, 1.0]:
		_screw(k, at * Kit.put(0, s * 0.044, 0.006, 0, 0, s * 33.0 + 8.0), brass)
	if paired:
		var keep := at * Kit.put(-0.043, 0, 0)
		k.tint = Color("cfb38d")
		k.extrude(Kit.round_rect(0.024, 0.068, 0.008, 2), 0.005, keep * Kit.put(0, 0, 0.002), brass, 0.001, true)
		for s: float in [-1.0, 1.0]:
			_screw(k, keep * Kit.put(0, s * 0.023, 0.0045, 0, 0, s * 22.0 - 7.0), brass)
		k.tint = Color("b58e68")
		k.extrude(Kit.round_rect(0.042, 0.012, 0.004, 2), 0.005, at * Kit.put(-0.021, 0, 0.0095), brass, 0.001)
		k.tint = Color.WHITE
		k.extrude([[-0.009, 0.003], [-0.003, 0.003], [-0.003, 0.0125], [0.009, 0.0125],
				[0.009, 0.016], [-0.005, 0.016], [-0.009, 0.013]], 0.021,
				keep * Kit.put(0, 0, 0, 0, 90), brass, 0.001)
	var spindle := at * Kit.put(0, 0, 0, 0, 90)
	k.tint = Color("966b4c")
	k.lathe([[0.012, 0.005], [0.012, 0.007], [0.010, 0.008], [0.010, 0.013], [0.008, 0.014]], spindle, brass, 0.0, 12)
	k.tint = Color.WHITE
	k.lathe([[0.008, 0.012], [0.0115, 0.0135], [0.0115, 0.016], [0.008, 0.018], [0.007, 0.018]], spindle, brass, 0.0, 12)
	k.tube([Vector3(0, 0, 0.015), Vector3(0, 0, 0.024), Vector3(0.001, -0.003, 0.031),
			Vector3(0.002, -0.010, 0.036), Vector3(0.003, -0.022, 0.039),
			Vector3(0.006, -0.045, 0.040), Vector3(0.008, -0.072, 0.038),
			Vector3(0.008, -0.086, 0.036), Vector3(0.007, -0.097, 0.033),
			Vector3(0.006, -0.103, 0.031), Vector3(0.005, -0.107, 0.030),
			Vector3(0.005, -0.109, 0.030), Vector3(0.005, -0.110, 0.030)],
			[0.0075, 0.0075, 0.008, 0.008, 0.007, 0.0062, 0.007, 0.0085, 0.010,
			0.009, 0.007, 0.004, 0.0], at, brass, false, 0, 10)


## A bullnose runs continuously up the jambs and across the head. Its
## outer lip just covers the joint with the casing.
static func _lining(k: Kit, w: float, h: float, mat: Material, bottom: bool) -> void:
	var d := absf(FRAME_Z) - 0.03
	var y := 0.006 if bottom else 0.0
	var x := w * 0.5
	var rim := [Vector3(x, y, 0), Vector3(x, h, 0), Vector3(-x, h, 0), Vector3(-x, y, 0)]
	k.trim([[0.002, -d], [0.002, 0.0], [0.006, 0.0], [0.006, 0.006],
			[0.003, 0.008], [-0.001, 0.008], [-0.004, 0.005], [-0.005, 0.002],
			[-0.014, 0.002], [-0.016, 0.0], [-0.016, -d], [0.002, -d]],
			rim, Vector3.BACK, mat, false, 0.0007)


static func _sill(k: Kit, w: float, mat: Material) -> void:
	var over := Shell.CASING + 0.022
	# The back edge sits in a rebate under the fixed frame. Keep the
	# bearing surface at sill + 8 mm all the way to the front roundover.
	var x := w * 0.5
	var out := [Vector2(-x + 0.002, 0.140), Vector2(-x + 0.002, 0.0), Vector2(-x - over, 0.0),
			Vector2(-x - over, -SILL_OUT + 0.013), Vector2(-x - over + 0.004, -SILL_OUT + 0.004),
			Vector2(-x - over + 0.013, -SILL_OUT), Vector2(x + over - 0.013, -SILL_OUT),
			Vector2(x + over - 0.004, -SILL_OUT + 0.004), Vector2(x + over, -SILL_OUT + 0.013),
			Vector2(x + over, 0.0), Vector2(x - 0.002, 0.0), Vector2(x - 0.002, 0.140)]
	k.extrude(out, 0.030, Kit.put(0, -0.007, 0, 0, -90), mat, 0.006)
	var l := x + Shell.CASING
	var apron := [Vector3(-l, -0.022, 0.0), Vector3(l, -0.022, 0.0)]
	k.trim([[0.077, 0.0], [0.077, 0.011], [0.074, 0.015], [0.069, 0.016],
			[0.065, 0.012], [0.058, 0.014], [0.022, 0.014], [0.021, 0.018],
			[0.014, 0.019], [0.005, 0.028], [0.0, 0.028], [0.0, 0.0]], apron, Vector3.BACK, mat)
	# A small ovolo and a fine painted fillet under the projecting nose.
	k.tint = Color("e1d8cc")
	apron = [Vector3(-l + 0.002, -0.022, 0.0), Vector3(l - 0.002, -0.022, 0.0)]
	k.trim([[0.009, 0.022], [0.009, 0.030], [0.006, 0.033], [0.003, 0.034],
			[-0.001, 0.034], [-0.001, 0.022]], apron, Vector3.BACK, mat, false, 0.0006)
	k.trim([[0.057, 0.012], [0.056, 0.0155], [0.053, 0.0155], [0.052, 0.012]],
			apron, Vector3.BACK, mat, false, 0.0005)
	k.tint = Color.WHITE


## ShadowCells reads these straight sections in place of all of the
## turned hardware and mouldings. Leave the actual glass openings clear.
static func _window_shadow(f: Transform3D, w: float, h: float, e: float, mat: Material) -> Kit:
	if not Kit.keep: return null
	var shade := Kit.new()
	shade.frame = f
	for s: float in [-1.0, 1.0]:
		shade.box(Vector3(e, h, 0.075), Vector3(s * (w - e) * 0.5, h * 0.5, FRAME_Z), mat, 0.0)
		shade.box(Vector3(0.016, h, 0.135), Vector3(s * (w - 0.016) * 0.5, h * 0.5, -0.066), mat, 0.0)
	for y: float in [e * 0.5, h - e * 0.5]:
		shade.box(Vector3(w, e, 0.075), Vector3(0, y, FRAME_Z), mat, 0.0)
	shade.box(Vector3(w, 0.016, 0.135), Vector3(0, h - 0.008, -0.066), mat, 0.0)
	shade.box(Vector3(w + 0.22, 0.030, SILL_OUT + 0.13), Vector3(0, -0.007, (SILL_OUT - 0.13) * 0.5), mat, 0.0)
	shade.box(Vector3(w + Shell.CASING * 2.0, 0.077, 0.016), Vector3(0, -0.0605, 0.008), mat, 0.0)
	shade.box(Vector3(w + 0.10, 0.05, 0.17), Transform3D(Basis(Vector3.RIGHT, 0.10), Vector3(0, -0.018, -0.265)), mat, 0.0)
	shade.box(Vector3(w, 0.032, 0.086), Vector3(0, 0.016, -0.275), mat, 0.0)
	return shade


static func _shadow_sash(shade: Kit, c: Vector3, size: Vector2, cols: int, rows: int, mat: Material) -> void:
	var g := size - Vector2.ONE * 0.088
	for s: float in [-1.0, 1.0]:
		shade.box(Vector3(0.046, size.y + 0.004, 0.045), c + Vector3(s * (g.x * 0.5 + 0.023), 0, 0), mat, 0.0)
		shade.box(Vector3(g.x, 0.046, 0.045), c + Vector3(0, s * (g.y * 0.5 + 0.023), 0), mat, 0.0)
		shade.box(Vector3(0.010, g.y, 0.009), c + Vector3(s * (g.x * 0.5 - 0.005), 0, 0.004), mat, 0.0)
		shade.box(Vector3(g.x, 0.010, 0.009), c + Vector3(0, s * (g.y * 0.5 - 0.005), 0.004), mat, 0.0)
	for i in range(1, cols):
		var p := c + Vector3(-g.x * 0.5 + g.x * i / cols, 0, 0)
		shade.box(Vector3(0.021, g.y, 0.030), p, mat, 0.0)
		shade.box(Vector3(0.041, g.y, 0.009), p + Vector3(0, 0, 0.004), mat, 0.0)
	for j in range(1, rows):
		var p := c + Vector3(0, -g.y * 0.5 + g.y * j / rows, 0)
		shade.box(Vector3(g.x, 0.021, 0.029), p, mat, 0.0)
		shade.box(Vector3(g.x, 0.041, 0.009), p + Vector3(0, 0, 0.004), mat, 0.0)


## One frame with bars and a pane of glass per field.
static func _sash(k: Kit, root: Node3D, c: Vector3, size: Vector2, rail: float, mat: Material, cols: int, rows: int, milk := false, deep := 0.045, bottom := 0.0) -> void:
	var b := maxf(rail, bottom)
	var gw := size.x - rail * 2.0
	var gh := size.y - rail - b
	# Shoulder the rails into the stiles, with the grain running the
	# length of each member. The shallow arris leaves a fine joint.
	for s: float in [-1.0, 1.0]:
		k.extrude(Kit.round_rect(rail, size.y, 0.0), deep, c + Vector3(s * (size.x - rail) * 0.5, 0, 0), mat, 0.002, true)
	k.extrude(Kit.round_rect(gw + 0.002, rail, 0.0), deep, c + Vector3(0, (size.y - rail) * 0.5, 0), mat, 0.002)
	k.extrude(Kit.round_rect(gw + 0.002, b, 0.0), deep, c + Vector3(0, -(size.y - b) * 0.5, 0), mat, 0.002)
	var mid := c + Vector3(0, (b - rail) * 0.5, 0)
	var aperture := [mid + Vector3(gw, -gh, 0) * 0.5, mid + Vector3(gw, gh, 0) * 0.5,
			mid + Vector3(-gw, gh, 0) * 0.5, mid + Vector3(-gw, -gh, 0) * 0.5]
	var face := deep * 0.5
	k.trim([[0.009, face - 0.001], [0.008, face + 0.0015], [0.006, face + 0.0025],
			[0.004, face + 0.0025], [0.001, face + 0.0015], [0.0, face - 0.003]],
			aperture, Vector3.BACK, mat, true, 0.0)
	for i in range(1, cols):
		k.extrude(Kit.round_rect(0.021, gh + 0.004, 0.0), 0.030, mid + Vector3(-gw * 0.5 + gw * i / cols, 0, 0), mat, 0.003, true)
	for j in range(1, rows):
		k.extrude(Kit.round_rect(gw + 0.004, 0.021, 0.0), 0.029, mid + Vector3(0, -gh * 0.5 + gh * j / rows, 0), mat, 0.003)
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
		k.trim([[0.002, 0.012], [-0.001, 0.012], [-0.0035, 0.011], [-0.0045, 0.009],
				[-0.0055, 0.006], [-0.007, 0.0045], [-0.007, 0.002]], rim, Vector3.BACK, mat, true, 0.0)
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
		# Tuck the thin edges into the sloping marble before its roundover.
		var z := lerpf(-0.341, -0.205, v)
		var bed := -0.018 + 0.025 / cos(0.10) - tan(0.10) * (z + 0.265) - 0.002
		return Vector3(x, bed + (0.022 + 0.030 * (0.5 + 0.5 * n.get_noise_1d(x))) * pow(bump, 0.6) * edge, z)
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
	var clear := w - e * 2.0
	var j := clear * 0.5
	k.trim([[e, -0.065], [e, 0.065], [0.018, 0.065], [0.014, 0.068],
			[0.010, 0.065], [0, 0.065], [0, -0.065], [e, -0.065]],
			[Vector3(j, 0, FRAME_Z), Vector3(j, h - e, FRAME_Z), Vector3(-j, h - e, FRAME_Z),
			Vector3(-j, 0, FRAME_Z)], Vector3.BACK, white, false, 0.0015)
	k.box(Vector3(w, 0.022, 0.30), Vector3(0, 0.005, -0.15), "oak", 0.004)
	_tracks(k, clear, h - e, steel)
	var size := Vector2((w - e * 2.0 + 0.06) * 0.5, h - e - 0.024)
	var x := w * 0.5 - e - size.x * 0.5
	_sash(k, root, Vector3(x, 0.022 + size.y * 0.5, FRAME_Z - 0.025), size, SASH, white, 1, 1, false, 0.040, 0.125)
	_shoe(k, Vector3(x, 0.022, FRAME_Z - 0.025), size.x, steel, white)
	# Brush pile on the fixed meeting stile fills the gap between the
	# two overlapping leaves, just short of the moving pane's back.
	k.tint = Color("635a52")
	k.box(Vector3(0.013, size.y - 0.020, 0.015), Vector3(x - (size.x - SASH) * 0.5,
			0.022 + size.y * 0.5, FRAME_Z + 0.002), steel, 0.0)
	k.tint = Color.WHITE
	Shell.casing(k, HERE, w, 0.0, h, 0.0, white)
	k.build(root, "Slider_" + name)
	Kit.solid(root, Vector3(size.x + e, h, 0.08), f * Kit.put(x + e * 0.5, h * 0.5, FRAME_Z), &"glass", null, World.L_WORLD).name = "Glass_" + name
	for s: float in [-1.0, 1.0]: Kit.solid(root, Vector3(e, h, 0.13), f * Kit.put(s * (w - e) * 0.5, h * 0.5, FRAME_Z), &"wood", null, World.L_WORLD).name = "Post_" + name
	Kit.solid(root, Vector3(w, 0.10, 0.13), f * Kit.put(0, h + 0.0, FRAME_Z), &"wood", null, World.L_WORLD).name = "Lintel_" + name
	leaves[name] = _sliding(root, f * Kit.put(-x, 0.022, FRAME_Z + 0.030), size, white, steel)


## Recessed steel tracks on the oak threshold, with a bright rolling
## surface between the two lower, darker flanges.
static func _tracks(k: Kit, span: float, top: float, steel: Material) -> void:
	var x := span * 0.5
	for z: float in [FRAME_Z - 0.025, FRAME_Z + 0.030]:
		var bed := [Vector3(-x, 0, z), Vector3(x, 0, z)]
		k.tint = Color("86827e")
		k.trim([[0.023, 0.015], [0.023, 0.018], [0.019, 0.019], [0.017, 0.0175],
				[-0.017, 0.0175], [-0.020, 0.019], [-0.023, 0.018], [-0.023, 0.015]],
				bed, Vector3.UP, steel, false, 0.0004)
		k.tint = Color("dbd8ce")
		k.trim([[0.006, 0.017], [0.005, 0.019], [0.0035, 0.019], [0.0035, 0.022],
				[0.0025, 0.023], [-0.0025, 0.023], [-0.0035, 0.022], [-0.0035, 0.019],
				[-0.005, 0.019], [-0.006, 0.017]], bed, Vector3.UP, steel, false, 0.0)
		k.tint = Color("aaa7a0")
		k.trim([[-0.025, top + 0.001], [-0.025, top - 0.011], [-0.022, top - 0.011],
				[-0.022, top - 0.001], [0.022, top - 0.001], [0.022, top - 0.011],
				[0.025, top - 0.011], [0.025, top + 0.001]],
				bed, Vector3.UP, steel, false, 0.0006)
	# Leave the slotted fixings accessible on the room side of the track.
	k.tint = Color("b2a999")
	k.box(Vector3(span, 0.003, 0.018), Vector3(0, 0.0165, FRAME_Z + 0.061), steel, 0.0)
	for i in 9:
		_screw(k, Kit.put(lerpf(-x + 0.048, x - 0.048, i * 0.125), 0.018,
				FRAME_Z + 0.061, i * 47.0, -90), steel)


## A brush seal just skims the flange. Both bottom rails have a small
## rounded drip moulding under the glazing.
static func _shoe(k: Kit, base: Vector3, width: float, steel: Material, white: Material) -> void:
	k.tint = Color("514943")
	k.box(Vector3(width - 0.002, 0.005, 0.008), base + Vector3(0, -0.0018, 0.0125), steel, 0.0)
	k.tint = Color("eee8df")
	var x := width * 0.5 - SASH
	k.trim([[-0.096, 0.019], [-0.096, 0.024], [-0.099, 0.025], [-0.104, 0.024],
			[-0.105, 0.022], [-0.110, 0.022], [-0.114, 0.019]],
			[base + Vector3(-x, 0, 0), base + Vector3(x, 0, 0)], Vector3.BACK, white, false, 0.0007)
	k.tint = Color.WHITE


## The half that slides. Its own space: the middle of its lower edge, seen from the room it slides to the right, the garden lies at -z.
static func _sliding(root: Node3D, at: Transform3D, size: Vector2, white: Material, steel: Material) -> Leaf:
	var l := Leaf.slide(root, "GlassDoor", at, Vector3.RIGHT, size.x - SASH * 2.0, 8.0)          # it runs on rollers, so it feels light
	var k := Kit.new()
	_sash(k, l, Vector3(0, size.y * 0.5, 0), size, SASH, white, 1, 1, false, 0.040, 0.125)
	var x := size.x * 0.5 - SASH * 0.5                  # the handle is in the middle of the door. The other edge, where the gap opens, is behind the curtain
	_shoe(k, Vector3.ZERO, size.x, steel, white)
	# Adjustment ports at the foot of each stile travel with the door.
	for s: float in [-1.0, 1.0]:
		var port := Kit.put(x * s, 0.034, 0.020)
		k.tint = Color("8f8479")
		k.lathe([[0.010, -0.0004], [0.010, 0.001], [0.008, 0.0025], [0.006, 0.001], [0, 0.001]],
				port * Kit.put(0, 0, 0, 0, 90), steel, 0.0, 10)
		_screw(k, port * Kit.put(0, 0, 0.001, 0, 0, s * 41), steel)
	_pull(k, Kit.put(x, 0.998, 0.020), steel)
	k.build(l, "Looks")
	l.solid(Vector3(size.x, size.y, 0.040), Vector3(0, size.y * 0.5, 0), &"glass")
	l.handle = Vector3(x, 0.998, 0.062)
	l.sound = &"slider"
	l.loud = 0.35
	l.locked = true
	return l


## A pressed backplate with a dark gasket, bushed sockets and a grip
## with a slightly fuller centre. Keep the existing handle point.
static func _pull(k: Kit, at: Transform3D, steel: Material) -> void:
	k.tint = Color("6b6060")
	k.extrude(Kit.round_rect(0.041, 0.216, 0.015, 3), 0.004, at * Kit.put(0, 0, 0.0015), steel, 0.001, true)
	k.tint = Color("b8b4ae")
	k.extrude(Kit.round_rect(0.037, 0.212, 0.014, 4), 0.006, at * Kit.put(0, 0, 0.0055), steel, 0.0015, true)
	for s: float in [-1.0, 1.0]:
		_screw(k, at * Kit.put(0, s * 0.093, 0.0085, 0, 0, s * 28.0 - 13.0), steel)
		k.tint = Color("ded8d0")
		k.lathe([[0.013, 0.008], [0.013, 0.010], [0.011, 0.012],
				[0.010, 0.012], [0.010, 0.015], [0.007, 0.016]],
				at * Kit.put(0, s * 0.070, 0, 0, 90), steel, 0.0, 12)
		k.tint = Color.WHITE
		k.tube([Vector3(0, s * 0.070, 0.014), Vector3(0, s * 0.070, 0.028),
				Vector3(0, s * 0.068, 0.035), Vector3(0, s * 0.064, 0.040),
				Vector3(0, s * 0.058, 0.043), Vector3(0, s * 0.049, 0.043)],
				0.0075, at, steel, false, 0, 10)
	k.tint = Color("9f9285")
	k.lathe([[0.007, -0.053], [0.0095, -0.051], [0.010, -0.049],
			[0.0095, -0.046], [0.009, -0.044], [0.010, 0], [0.009, 0.044],
			[0.0095, 0.046], [0.010, 0.049], [0.0095, 0.051], [0.007, 0.053]],
			at * Kit.put(0, 0, 0.043), steel, 0.0, 12)
	k.tint = Color.WHITE
