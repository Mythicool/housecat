class_name PropShapesLiving
extends RefCounted
## Looks of the loose things in the living room. Origin: middle of the underside, front to -z.


static func build(k: Kit, kind: StringName, o: Dictionary) -> bool:
	var c: Color = o.get("color", Color(0.9, 0.88, 0.82))
	var at := k.frame
	match kind:
		&"cushion":
			var s: float = o.get("size", 0.42) if not o.get("size") is Vector3 else o.size.x
			_cushion(k, c, s, int(o.get("cover", 0)))
		&"book": _bound_book(k, o, c)
		&"remote": _remote(k)
		&"yarn_ball": _yarn(k, c)
		&"slipper": _slipper(k, c, o)
		&"sock": _sock(k, c, o)
		&"headphones": _headphones(k, o.get("hanging", false))
		&"camera": _camera(k)
		&"paper_sheet": _score_page(k, int(o.get("page", 0)))
		&"metronome": _metronome(k)
		&"record": _record(k)
		&"controller": _controller(k)
		&"dice": _dice(k, o.get("show_six", false))
		&"alarm_clock": _travel_clock(k, o.get("size") is Vector3 and o.size.y < 0.10)
		&"feather": _feather(k)
		_: return false
	return true


## Loose volumes only. Work with the book lying face up, +X across the
## boards, +Z from head to tail and the rounded back along the left.
static func _bound_book(k: Kit, o: Dictionary, c: Color) -> void:
	var s: Vector3 = o.get("size", Vector3(0.14, 0.024, 0.21))
	var upright: bool = o.get("upright", false)
	var title := String(o.get("title", ""))
	var stock := _book_stock(title, c, upright, s)
	var colour: Color = o.get("color", Color(stock[3]))
	var t := s.x if upright else s.y
	# The old six-point back sampled its deepest point at 0.2, not
	# 0.0. Keep the old box to the fraction of a millimetre, including
	# the 0.2 mm setback on the outer boards.
	var rise := 0.96 * minf(0.16 * t, 0.005)
	var w := (s.z if upright else s.x) + rise - 0.0002
	var h := s.y if upright else s.z
	var offset := -0.5 * (rise + 0.0002)
	var centre := Vector3(offset, 0.5 * t, 0)
	var axes := Basis.IDENTITY
	if upright:
		axes = Basis(Vector3.BACK, Vector3.LEFT, Vector3.DOWN)
		centre = Vector3(0, h * 0.5, offset)
	elif title in ["A Field Guide to Birds", "Winter Stories", "The Night Garden", "Letters Home"]:
		# These stacks were laid upside down to make the old spines legible.
		axes = Basis(Vector3.RIGHT, Vector3.DOWN, Vector3.FORWARD)
	elif title in ["Poems", "Old Gardens", "Home", "Winter walks", "Local birds",
			"Footpaths and bridleways", "Street atlas", "field notebook"]:
		# Put the binding along the room edge inside the same footprint.
		axes = Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT) if title in ["Poems", "Old Gardens", "Home"] else Basis(Vector3.FORWARD, Vector3.UP, Vector3.RIGHT)
		var swap := h
		h = w
		w = swap
	var save := k.frame
	var shift := k.shift
	k.shift = false
	k.frame = save * Transform3D(axes, centre - axes * Vector3(w * 0.5 - rise, 0, h * 0.5))
	var ink := ShaderMaterial.new()
	ink.shader = preload("res://shaders/house/bound_book.gdshader")
	ink.set_shader_parameter(&"upper_line", _book_letters(stock[0]))
	ink.set_shader_parameter(&"lower_line", _book_letters(stock[1]))
	ink.set_shader_parameter(&"motif", int(stock[2]))
	ink.set_shader_parameter(&"volume", int(title.get_slice(" ", 2)) if title.begins_with("office reference ") else 0)
	ink.set_shader_parameter(&"extent", Vector3(w - rise, t, h) * 1000.0)
	var linen := TexBaker.get_set(&"linen")
	ink.set_shader_parameter(&"cloth", linen.albedo)
	ink.set_shader_parameter(&"weave", linen.relief)

	var half := t * 0.5
	var edge := w - rise
	var inverse := k.frame.affine_inverse()
	# A shallow joint impressed into each board beside the spine. The
	# two return edges end beneath the wrapper, at the pasted endpaper.
	var profile := [[0.0, -0.00218], [0.0, -0.00039], [-0.00053, 0.0], [-0.0044, 0.0],
		[-0.0064, -0.00054], [-0.0078, -0.00054], [-0.0098, 0.0],
		[0.00045 - edge, 0.0], [-edge, -0.00046], [-edge, -0.00177],
		[0.00041 - edge, -0.00218], [-0.0001, -0.00218]]
	var pose := k.frame
	for sign_y: float in [1.0, -1.0]:
		k.tint = Color(colour, 1.0 if sign_y > 0 else 0.9)
		k.frame = pose * Transform3D(Basis.from_scale(Vector3(1, sign_y, 1)), Vector3.ZERO)
		k.trim(profile, [Vector3(0, half, 0), Vector3(0, half, h)], Vector3.UP, ink, false, 0)
	k.frame = pose
	var mesh: Kit.Buf = k._bufs[ink]
	for i in mesh.v.size():
		var p := inverse * mesh.v[i]
		mesh.uv[i] = Vector2(p.x, p.z) * 1000.0
	_binding_back(k, ink, colour, h, half, rise)
	_book_leaves(k, ink, edge, h, half, int(stock[2]))
	k.shift = shift
	k.frame = save
	k.tint = Color.WHITE


## Upper and lower lines of the title, cover design, and a cloth
## colour where a shelf has not already specified one.
static func _book_stock(title: String, c: Color, upright: bool, size: Vector3) -> Array:
	match title:
		"A Field Guide to Birds": return ["A FIELD", "GUIDE TO BIRDS", 0, "365955"]
		"Winter Stories": return ["WINTER", "STORIES", 1, "914c39"]
		"The Night Garden": return ["THE NIGHT", "GARDEN", 2, "ae783e"]
		"Letters Home": return ["LETTERS", "HOME", 3, "3d5269"]
		"Poems": return ["POEMS", "", 3, "8d4b47"]
		"Old Gardens": return ["OLD", "GARDENS", 2, "406352"]
		"Home": return ["HOME", "", 4, "33536a"]
		"Winter walks": return ["WINTER", "WALKS", 1, "345c65"]
		"Local birds": return ["LOCAL", "BIRDS", 0, "9a4c34"]
		"Footpaths and bridleways": return ["FOOTPATHS", "AND BRIDLEWAYS", 6, "596548"]
		"Street atlas": return ["STREET", "ATLAS", 5, "214967"]
		"unpacking inventory": return ["UNPACKING", "INVENTORY", 7, "835040"]
		"field notebook": return ["FIELD", "NOTEBOOK", 7, "395957"]
		"a novel, open since October": return ["SINCE", "OCTOBER", 2, "365951"]
	if title.begins_with("office reference "): return ["OFFICE", "REFERENCE", 8, "61513f"]
	if upright:
		if c.r > 0.65: return ["POCKET", "ATLAS", 5, "dfc99f"]
		if c.b > c.r: return ["AFTER THE", "FROST", 1, "243550"]
		if c.r > 0.5: return ["THE OLD", "HOUSE", 4, "884533"]
		return ["FLIGHT", "OF OWLS", 0, "613145"]
	if is_equal_approx(size.x, 0.17):
		if c.r > 0.65: return ["WILD", "THYME", 2, "e1cfad"]
		if c.r > c.b: return ["PAPER", "BOATS", 9, "995338"]
		return ["THE MOON", "DIAL", 5, "253556"]
	if is_equal_approx(size.x, 0.135): return ["A TIDAL", "YEAR", 9, "b34c2e"]
	if c.r > c.b: return ["THE RED", "ROOK", 0, "9f4235"]
	if c.g > c.b: return ["SINCE", "OCTOBER", 2, "34574d"]
	return ["HARBOUR", "LIGHTS", 10, "243954"]


## Three 30-bit integers of five six-bit character codes, plus the count.
static func _book_letters(line: String) -> Vector4i:
	var packed := Vector4i(0, 0, 0, mini(15, line.length()))
	for i in packed.w:
		var code := " ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.".find(line.substr(i, 1))
		packed[floori(i / 5.0)] |= maxi(0, code) << ((i % 5) * 6)
	return packed


## A hollow, cloth-covered spine with a woven headband visible between
## the covers. The cloth folds back onto the end of the page block.
static func _binding_back(k: Kit, ink: Material, c: Color, h: float, half: float, rise: float) -> void:
	var ends := [0.0, 0.00152, h - 0.00152, h]
	k.tint = Color(c, 0.8)
	var spine := func(u: float, v: float) -> Vector3:
		var a := 1.0 - 2.0 * v
		var z: float = ends[roundi(u * 3.0)]
		var depth := rise * (0.78 if z <= 0 or z >= h else 1.0)
		return Vector3(0.00022 - (depth + 0.00022) * (1.0 - a * a), a * (half - 0.00042), z)
	var buf: Kit.Buf = k._bufs[ink]
	var first := buf.v.size()
	k.sheet(3, 6, spine, Kit.HERE, ink, Vector2(h, 2 * half) * 1000.0)
	for i in range(first, buf.v.size()):
		buf.uv[i].x = float(ends[(i - first) % 4]) * 1000.0
	for tail: bool in [false, true]:
		k.tint = Color(c, 0.3)
		var fold := func(u: float, v: float) -> Vector3:
			var a := (1.0 - 2.0 * u) * (-1.0 if tail else 1.0)
			var z := 0.0031 if v > 0.5 else v * 0.00112
			var x := 0.00022 - (0.78 * rise + 0.00022) * (1.0 - a * a) if v < 0.5 else 0.00142
			return Vector3(x, a * (half - (0.00042 if v < 0.5 else 0.00213)), h - z if tail else z)
		k.sheet(6, 2, fold, Kit.HERE, ink, Vector2(2 * half, rise + 0.004) * 1000.0)


## A hollow fore edge, with a slight alternating inset at each gathering.
static func _book_leaves(k: Kit, ink: Material, edge: float, h: float, half: float, motif: int) -> void:
	var block := half - 0.00213
	var leaf := func(v: float) -> Vector2:
		var a := 1.0 - 2.0 * v
		return Vector2(edge - 0.00448 + 0.00129 * a * a + 0.00019 * (roundi(8 * v) % 2), block * a)
	k.tint = Color(0.96, 0.909, 0.796, 0.6)
	k.sheet(1, 8, func(u: float, v: float) -> Vector3:
		var p: Vector2 = leaf.call(v)
		return Vector3(p.x, p.y, lerpf(h - 0.003, 0.003, u)),
		Kit.HERE, ink, Vector2(h - 0.006, 2 * block) * 1000.0)
	for tail: bool in [false, true]:
		k.sheet(1, 8, func(u: float, v: float) -> Vector3:
			var p: Vector2 = leaf.call(v)
			return Vector3(lerpf(0.00018, p.x, u if tail else 1.0 - u), p.y, h - 0.003 if tail else 0.003),
			Kit.HERE, ink, Vector2(edge - 0.004, 2 * block) * 1000.0)
	if motif in [0, 2, 3, 7, 9]:
		# A narrow silk marker tucked back into the tail, forked at the tip.
		k.tint = Color(0.78, 0.35, 0.19, 0.4) if motif != 0 else Color(0.90, 0.72, 0.33, 0.4)
		var x := edge * 0.31
		var z := h - 0.00279
		for i in 2:
			var x0 := x + (i - 1) * 0.00355
			var a := -block * (0.62 if i == 0 else 0.41)
			var b := -block * (0.62 if i == 1 else 0.41)
			k.quad(Vector3(x0, block, z), Vector3(x0 + 0.00355, block, z),
				Vector3(x0 + 0.0047, b, z), Vector3(x0 + 0.00115, a, z), ink)


## Two cuts of cloth meet on a continuous piped seam. Work in the upright
## cover's coordinates, with the front facing +Y and its top towards +Z.
static func _throw_point(u: float, v: float, face: float, size: float, phase: float) -> Vector3:
	var a := cos(PI * u) * face
	var b := cos(PI * v)
	var x := absf(a)
	var z := absf(b)
	var corner := 0.0438 * pow(x * z, 12.0)
	var half := 0.5 * size
	var px := a * half * (1.0 - 0.052 * (1.0 - z * z) - corner)
	var pz := b * half * (1.0 - 0.053 * (1.0 - x * x) - corner)
	# Slightly twist the seam, flatten the middle, and pull folds towards
	# the corners, letting them die away as the filling comes under tension.
	var seam := 0.010 * a * b + 0.0052 * sin(a * 4.2 + phase) * cos(b * 3.9)
	seam += 0.006 * pow(z, 4) * sin(6.3 * a + 1.4 * phase)
	var puff := sqrt(maxf(0.0, (1.0 - pow(x, 2.56)) * (1.0 - pow(z, 2.56))))
	var diagonal := x - z + 0.054 * cos(a * 4.0 + phase + face)
	var gather := exp(-pow(diagonal / 0.115, 2)) * smoothstep(0.56, 0.94, maxf(x, z))
	var dip := exp(-5.1 * (a * a + b * b) - 1.08 * b)
	var fill := 1.0 - 0.046 * dip - 0.182 * gather
	fill += 0.028 * sin(3.75 * a + phase) * sin(4.9 * b - face)
	fill += pow(z, 5) * (0.071 * cos(17.0 * a + phase + b) + 0.03 * sin(28.0 * a + 8 * b))
	fill += pow(x, 5) * (0.067 * sin(19.0 * b - phase + a) + 0.035 * cos(24 * b + 6 * a))
	return Vector3(px, size * (seam + face * puff * 0.19 * fill), pz)


static func _throw_pipe(k: Kit, fabric: Material, points: PackedVector3Array, n: int, c: Color, size: float) -> void:
	var edge := PackedVector3Array()
	for i in n: edge.append(points[i])
	for i in n: edge.append(points[n + (n + 1) * i])
	for i in n: edge.append(points[points.size() - 1 - i])
	for i in n: edge.append(points[(n + 1) * (n - i)])
	var count := edge.size()
	var bead := func(u: float, v: float) -> Vector3:
		var i := roundi(u * count) % count
		var tangent := (edge[(i + 1) % count] - edge[i - 1]).normalized()
		var outside := Vector3.UP.cross(tangent).normalized()
		var top := tangent.cross(outside)
		return edge[i] + 0.00065 * outside + 0.00345 * (outside * cos(TAU * v) + top * sin(TAU * v))
	k.tint = Color(c, 0.5)
	k._grid(count, 6, bead, k.frame, fabric, Vector2.ZERO, Vector2(size * 4, 0.0217), false)


## The tape is measured across the actual returned triangles so that a
## crease at either end of the zip cannot lift it away from the cloth.
static func _zip_sample(back: Array, n: int, row: int, index: float, width: float, height: float) -> Vector3:
	var points: PackedVector3Array = back[0]
	var normals: PackedVector3Array = back[1]
	var a := row * (n + 1) + floori(index)
	var f := index - floorf(index)
	var b := a + ((n + 1) if width >= 0.0 else -(n + 1))
	var p := points[a].lerp(points[a + 1], f)
	var q := points[b].lerp(points[b + 1], f)
	var normal := normals[a].lerp(normals[a + 1], f).normalized()
	return p + (q - p).normalized() * absf(width) + normal * height


static func _throw_zip(k: Kit, fabric: Material, back: Array, n: int, c: Color, size: float) -> void:
	var start := roundi(n * 0.30)
	var row := 3 if n >= 18 else 2
	var span := n - 2 * start
	var tape := func(u: float, v: float) -> Vector3:
		var lift := 0.00061 if v > 0.0 and v < 1.0 else -0.00012
		return _zip_sample(back, n, row, start + span * u, (v - 0.5) * 0.010, lift)
	k.tint = Color(c.darkened(0.27), 0.5)
	k._grid(span * 2, 4, tape, k.frame, fabric, Vector2.ZERO, Vector2(size * 0.61, 0.010), false)
	var teeth := roundi(size * 96)
	var chain := func(u: float, v: float) -> Vector3:
		var peak := 0.00142 if roundi(u * teeth * 2) % 2 == 0 else 0.00089
		var index := start + span * u + (v - 0.5) * 0.015
		return _zip_sample(back, n, row, index, (v - 0.5) * 0.0031, peak if v == 0.5 else 0.00048)
	k.tint = Color("ad967240")
	k._grid(teeth * 2, 2, chain, k.frame, fabric, Vector2.ZERO, Vector2(size * 0.61, 0.0031), false)
	var metal: Kit.Buf = k._bufs[fabric]
	for i in 3 * (2 * teeth + 1):
		if (i % (2 * teeth + 1)) % 2 == 1: metal.c[metal.c.size() - 1 - i] = Color("745d4440")
	# A small sliding shoe and a wire pull, hung through the bridge.
	var at := float(n - start) - 0.28
	var p := _zip_sample(back, n, row, at, 0, 0)
	var across := (_zip_sample(back, n, row, at + 0.08, 0, 0) - p).normalized()
	var down := _zip_sample(back, n, row, at, 0.005, 0) - p
	var normal := down.cross(across).normalized()
	var saved := k.frame
	k.frame = saved * Transform3D(Basis(across, normal, across.cross(normal)), p)
	k.tint = Color("d8bd8f40")
	k.extrude([[-0.006, -0.0024], [0.002, -0.0035], [0.005, -0.0027],
		[0.005, 0.0027], [0.002, 0.0035], [-0.006, 0.0024]], 0.0019, Kit.put(0, 0.00155, 0, 0, -90), fabric, 0.00029)
	k.tube([Vector3(0, 0.002, -0.0021), Vector3(0, 0.005, -0.00155),
		Vector3(0, 0.005, 0.00155), Vector3(0, 0.002, 0.0021)], 0.00074, Kit.HERE, fabric, false, 0, 6)
	var pull := [Vector3(-0.002, 0.00342, 0), Vector3(0.002, 0.00342, 0),
		Vector3(0.0027, 0.00335, 0.001), Vector3(0.0029, 0.0019, 0.012),
		Vector3(0.0021, 0.00172, 0.0139), Vector3(-0.0021, 0.00172, 0.0139),
		Vector3(-0.0029, 0.0019, 0.012), Vector3(-0.0027, 0.00335, 0.001)]
	pull.append(pull[0])
	k.tube(pull, 0.00058, Kit.HERE, fabric, false, 0, 6)
	k.frame = saved


## A narrow, folded woven label passes over the cord and disappears into
## the join on the reverse. Follow the adjacent panel on both returns.
static func _throw_tab(k: Kit, fabric: Material, front: Array, back: Array, n: int, c: Color) -> void:
	var pts: PackedVector3Array = front[0]
	var row := roundi(0.34 * n)
	var anchor := row * (n + 1) + n
	var tangent := (pts[anchor + n + 1] - pts[anchor - n - 1]).normalized()
	var outside := Vector3.UP.cross(tangent).normalized()
	var top := tangent.cross(outside)
	var patch := func(u: float, v: float) -> Vector3:
		var to := n + 1 if u > 0.5 else -n - 1
		var f := absf(u - 0.5) * 0.024 / pts[anchor].distance_to(pts[anchor + to])
		var seam := pts[anchor].lerp(pts[anchor + to], f)
		var step := roundi(v * 12)
		if step >= 3 and step <= 9:
			var a := (step - 6) * PI / 6.0
			return seam + 0.00081 * outside + 0.00408 * (outside * cos(a) + top * sin(a))
		var cloth: PackedVector3Array = front[0] if v > 0.5 else back[0]
		var station := anchor if v > 0.5 else anchor - n
		var advance := -1 if v > 0.5 else 1
		# Include the first shoulder vertex. A straight chord from the piping to
		# the stitched end would sink through the panel halfway along the tag.
		var i := station + advance
		var shoulder := cloth[i].lerp(cloth[i + to], f)
		if step == 2 or step == 10:
			return seam.lerp(shoulder, 0.56) + outside * 0.00081
		if step == 1 or step == 11: return shoulder + outside * 0.00078
		i += advance
		var next := cloth[i].lerp(cloth[i + to], f)
		return shoulder + (next - shoulder).normalized() * 0.0055 + outside * 0.00048
	k.tint = Color("eee1c980")
	k._grid(8, 12, patch, k.frame, fabric, Vector2.ZERO, Vector2(0.024, 0.045), false)
	var label: Kit.Buf = k._bufs[fabric]
	for i in 117:
		var stripe := i % 9
		if stripe == 1 or stripe == 7: label.c[label.c.size() - 117 + i] = Color(c.darkened(0.18), 0.5)
		if stripe == 4 and i >= 81: label.c[label.c.size() - 117 + i] = Color("b66a4180")


static func _cushion(k: Kit, c: Color, size: float, cover: int) -> void:
	var saved := k.frame
	if cover < 2: k.frame = saved * Kit.put(0, 0, 0, 0, 180)
	# One surface. Vertex alpha distinguishes the two fabric panels (1),
	# cotton trim (0.5) and metalwork (0.25) without blending.
	var fabric := ShaderMaterial.new()
	fabric.shader = preload("res://shaders/house/cushion.gdshader")
	fabric.set_shader_parameter(&"cover", cover)
	var n := 20 if size >= 0.4 else (18 if size >= 0.37 else (17 if size >= 0.35 else 15))
	var phase := 2.197 * cover + 0.4
	var panels := []
	for face: float in [1.0, -1.0]:
		var sheet := func(u: float, v: float) -> Vector3:
			return _throw_point(u, v, face, size, phase)
		k.tint = c
		var side := 0.0 if face > 0 else 2.0
		var panel := k._grid(n, n, sheet, k.frame, fabric, Vector2(side, 0.0), Vector2.ONE, false)
		panels.append(panel)
		# The drawn-in sides consume less cloth per row than the broad centre.
		var buf: Kit.Buf = k._bufs[fabric]
		for i in range(buf.uv.size() - (n + 1) * (n + 1), buf.uv.size()):
			var uv := buf.uv[i] - Vector2(side, 0)
			var flat := Vector2(0.5 - 0.5 * cos(PI * uv.x), 0.5 - 0.5 * cos(PI * uv.y))
			buf.uv[i] = uv.lerp(flat, 0.46) + Vector2(side, 0)
	var cord := c.darkened(0.24 if cover in [0, 2, 4] else 0.16)
	_throw_pipe(k, fabric, panels[0][0], n, cord, size)
	_throw_tab(k, fabric, panels[0], panels[1], n, cord)
	_throw_zip(k, fabric, panels[1], n, c, size)
	k.frame = saved
	k.tint = Color.WHITE
	_throw_fit(k, size)


## Fit the nominal stuffed width plus the seam allowance. The lower face
## flattens slightly more than the upper one in the original soft proxy.
static func _throw_fit(k: Kit, size: float) -> void:
	var left := -0.502 * size - 0.00314
	var right := 0.502 * size + 0.00223
	var low := -0.195 * size + 0.0014
	var high := 0.201 * size
	_cloth_fit(k, Vector3(left, low, left), Vector3(right, high, right))


static func _album_ink(product: int) -> ShaderMaterial:
	var ink := ShaderMaterial.new()
	ink.shader = preload("res://shaders/house/album.gdshader")
	ink.set_shader_parameter(&"product", product)
	return ink


## On the piano the sheet pitches back towards the wall. Local +Z is the
## top of the page, and local +X is the reader's left. Leave the foot flat
## against the music rest while the shoulders curl out towards the reader.
static func _score_page(k: Kit, page: int) -> void:
	var ink := _album_ink(page)
	var phase := page * 2.19
	var sheet := func(s: float, t: float) -> Vector3:
		# Put more samples in the last few millimetres of each corner.
		var u := 0.5 - 0.5 * cos(PI * s)
		var v := 0.5 - 0.5 * cos(PI * t)
		var across := 2.0 * u - 1.0
		var tip := u if page != 1 else 1.0 - u
		var bow := 0.00016 * across * across * (1.0 + 0.45 * sin(v * 7.1 + phase))
		var crease := 0.000092 * exp(-pow((u + v * 0.06 - 0.51) / 0.048, 2))
		var curl := pow(tip, 9) * pow(1.0 - v, 5.0)
		var lift := lerpf(bow + crease, 0.00083, curl) * (1.0 - smoothstep(0.83, 0.995, v))
		return Vector3((0.5 - u) * 0.210, -0.00008 + lift, (0.5 - v) * 0.290)
	k.tint = Color.WHITE
	var points: PackedVector3Array = k._grid(14, 18, sheet, k.frame, ink, Vector2.ZERO, Vector2.ONE, false)[0]
	var print_buf: Kit.Buf = k._bufs[ink]
	for i in points.size():
		var p := points[i]
		print_buf.uv[i] = Vector2(0.5 - p.x / 0.210, 0.5 - p.z / 0.290)
	var thickness := Vector3(0, 0.00022, 0)
	var reverse := func(u: float, v: float) -> Vector3:
		return points[roundi(v * 18) * 15 + roundi(u * 14)] - thickness
	var stock := _finish(k, &"paper", Color(0.953, 0.921, 0.846))
	k._grid(14, 18, reverse, k.frame, stock, Vector2.ZERO, Vector2(0.210, 0.290), true)
	var boundary := PackedInt32Array()
	for i in 14: boundary.append(i)
	for i in 18: boundary.append(14 + 15 * i)
	for i in 14: boundary.append(points.size() - 1 - i)
	for i in 18: boundary.append(15 * (18 - i))
	k.tint = Color(0.822, 0.746, 0.633)
	for i in boundary.size():
		var a := points[boundary[i - 1]]
		var b := points[boundary[i]]
		k.quad(b, a, a - thickness, b - thickness, stock)
	k.tint = Color.WHITE


## The jacket is two leaves of board around the disc. Draw the label
## through a circular die cut and leave the sleeve open on the right.
static func _jacket_point(t: float, outer: float, front: bool) -> Vector3:
	var angle := TAU * t
	var d := (t - 0.5) * 8.0
	if absf(d) <= 1.0:
		angle = PI + PI * 0.25 * (0.52 * d + 0.48 * d * d * d)
	var radial := Vector3(cos(angle), 0, sin(angle))
	var edge := radial * (0.1569 / maxf(absf(radial.x), absf(radial.z)))
	if absf(d) <= 1.0:
		var notch := maxf(0.0, 1.0 - pow(edge.z / 0.047, 2))
		edge.x = -0.1575 + (0.045 if front else 0.016) * pow(notch, 1.5)
	return (radial * 0.065).lerp(edge, outer)


static func _jacket_leaf(k: Kit, front: bool) -> void:
	var ink := _album_ink(3 if front else 4)
	var stock := Mats.of(&"paper")
	var low := 0.00314 if front else 0.0
	var thick := 0.00046
	var surface := func(u: float, v: float) -> Vector3:
		return _jacket_point(u, v, front)
	for printed: bool in [true, false]:
		var top := front == printed
		var at := k.frame * Kit.put(0, low + (thick if top else 0.0), 0)
		k.tint = Color.WHITE if printed else Color(0.718, 0.62, 0.496)
		var points: PackedVector3Array = k._grid(80, 1, surface, at, ink if printed else stock,
			Vector2.ZERO, Vector2(0.69, 0.087), top)[0]
		if not printed: continue
		var buf: Kit.Buf = k._bufs[ink]
		var direction := -1.0 if front else 1.0
		var axis := k.frame.basis.x.normalized() * direction
		for i in points.size():
			var p := points[i]
			buf.uv[i] = Vector2(0.5 + direction * p.x / 0.315, 0.5 - p.z / 0.315)
			buf.t[i] = Vector4(axis.x, axis.y, axis.z, 1)
	var bore := func(u: float, v: float) -> Vector3:
		return _jacket_point(u, 0, front) + Vector3.UP * (low + thick * v)
	var opening := func(u: float, v: float) -> Vector3:
		return _jacket_point(0.375 + 0.25 * u, 1, front) + Vector3.UP * (low + thick * v)
	k.tint = Color(0.861, 0.768, 0.626)
	k._grid(80, 1, bore, k.frame, stock, Vector2.ZERO, Vector2(0.408, thick), true)
	k._grid(20, 1, opening, k.frame, stock, Vector2.ZERO, Vector2(0.34, thick), false)


static func _record(k: Kit) -> void:
	_jacket_leaf(k, false)
	_jacket_leaf(k, true)
	# Three rounded folds join the leaves. The narrower return on the reverse
	# makes it possible to take the vinyl by the rim through the thumb notch.
	var fold := [[0.15680, 0.00037], [0.1569, 0.0], [0.15721, 0.00007],
		[0.15743, 0.00028], [0.1575, 0.00060], [0.1575, 0.0030], [0.15743, 0.00332],
		[0.15721, 0.00353], [0.1569, 0.0036], [0.15680, 0.00323]]
	var paper := _finish(k, &"paper", Color("ae5330"))
	k.extrude(fold, 0.315, Kit.HERE, paper, 0)
	for s: float in [-1.0, 1.0]:
		k.tint = Color("a55031")
		k.extrude(fold, 0.3144, Kit.put(-0.0003, 0, 0, s * 90), paper, 0)
	# A pressed rim, raised labels and an open spindle hole on both sides.
	# This is the loose record only. The moving platter has its own pressing.
	var disc := _album_ink(5)
	k.tint = Color.WHITE
	k.lathe([[0.00365, 0.00180], [0.00365, 0.00055], [0.049, 0.00055], [0.04924, 0.00069],
		[0.147, 0.00069], [0.14955, 0.00046], [0.150, 0.00084], [0.150, 0.00274],
		[0.14955, 0.00302], [0.147, 0.00279], [0.04924, 0.00279], [0.049, 0.00293],
		[0.00365, 0.00293], [0.00365, 0.00180]], Kit.HERE, disc, 0.0, 72)
	var buf: Kit.Buf = k._bufs[disc]
	var local := k.frame.affine_inverse()
	var roll := deg_to_rad(-16.0)
	for i in buf.v.size():
		var p := local * buf.v[i]
		var direction := -1.0 if p.y >= 0.0018 else 1.0
		var axis := (k.frame.basis * Vector3(direction * cos(roll), 0, sin(roll))).normalized()
		buf.uv[i] = Vector2(0.5, 0.5) + Vector2(direction * p.x, -p.z).rotated(roll) / 0.300
		buf.t[i] = Vector4(axis.x, axis.y, axis.z, 1)


## Each face owns its four half-round edges and four corner patches.
## The adjoining faces meet on the same spherical normal all the way around.
static func _die_edge(k: Kit, at: Transform3D, ivory: Material) -> void:
	var half := 0.00585
	var bevel := 0.008 - half
	var patch := func(u: float, v: float) -> Vector3:
		var x := -half if u < 1.0 else half
		var d := Vector3(minf(u * 4.0 / 3.0 - 1.0, 0.0), 1, v)
		return Vector3(x, half, half) + d.normalized() * bevel
	k._grid(4, 3, patch, at, ivory, Vector2.ZERO, Vector2(0.014, 0.002), false)
	var buf: Kit.Buf = k._bufs[ivory]
	var normal_matrix := at.basis.inverse().transposed()
	for i in 20:
		var d := Vector3(minf(float(i % 5) / 3.0 - 1.0, 0.0), 1, floorf(i * 0.2) / 3.0)
		buf.n[buf.n.size() - 20 + i] = (normal_matrix * d).normalized()


static func _die_face(k: Kit, at: Transform3D, count: int) -> void:
	var ivory := _finish(k, &"gloss", Color(0.95, 0.94, 0.90))
	for i in 4: _die_edge(k, at * Kit.put(0, 0, 0, i * 90), ivory)
	var h := 0.00195
	for x in range(-1, 2):
		for z in range(-1, 2):
			var p := Vector3(x * h * 2.0, 0.008, z * h * 2.0)
			var marked := (x == 0 and z == 0 and count % 2 == 1) or (x != 0 and (count == 6 or (z != 0 and (count >= 4 or (count >= 2 and x == z)))))
			if not marked:
				k.quad(p + Vector3(-h, 0, -h), p + Vector3(h, 0, -h), p + Vector3(h, 0, h), p + Vector3(-h, 0, h), ivory)
				continue
			# The ivory goes down into each pip. The lacquer starts below that rolled lip.
			var recess := func(u: float, v: float) -> Vector3:
				var radial := Vector3(cos(TAU * u), 0, sin(TAU * u))
				var r := h / maxf(absf(radial.x), absf(radial.z))
				if v > 0.0: r = 0.00143 if v < 1.0 else 0.001235
				return p + radial * r - Vector3.UP * (0.00013 if v == 1.0 else 0.0)
			k._grid(16, 2, recess, at, ivory, Vector2.ZERO, Vector2(0.009, 0.001), false)
			k.lathe([[0.001235, -0.00013], [0.00081, -0.00031], [0, -0.00041]], p, _finish(k, &"gloss", Color(0.048, 0.052, 0.067)), 0.0, 16)
			k.tint = Color(0.95, 0.94, 0.90)


static func _dice(k: Kit, show_six: bool) -> void:
	var saved := k.frame
	# The whole die rolls a quarter turn. Opposing faces always add up to seven.
	var middle := saved * Kit.put(0, 0.008, 0, 0, 90 if show_six else 0)
	var poses := [Kit.put(0, 0, 0, 0, 90), Kit.put(0, 0, 0, 0, 0, -90), Transform3D.IDENTITY,
			Kit.put(0, 0, 0, 0, 180), Kit.put(0, 0, 0, 0, 0, 90), Kit.put(0, 0, 0, 0, -90)]
	for i in poses.size():
		k.frame = middle * poses[i]
		_die_face(k, k.frame, i + 1)
	k.frame = saved
	k.tint = Color.WHITE


static func _fibres(product: int) -> ShaderMaterial:
	var thread := ShaderMaterial.new()
	thread.shader = preload("res://shaders/house/fibres.gdshader")
	thread.set_shader_parameter(&"product", product)
	return thread


## Each winding crosses the one below, pressing its three strands into
## the underlying wool. Close the outside edges underneath the core.
static func _winding(k: Kit, thread: Material, poles: Array[Vector3], layer: int, c: Color, lint: Material, fine: bool) -> void:
	var axis := poles[layer]
	var a := axis.cross(Vector3.UP).normalized()
	var b := axis.cross(a)
	var phase := layer * 2.17
	var ball := Vector3(0, 0.038, 0)
	var wind := func(u: float, v: float) -> Vector3:
		var t := TAU * v + phase
		var side := (u - 0.5) * (0.355 + 0.013 * cos(t * 2.0 + phase))
		side += 0.017 * sin(2.0 * t + phase)
		var radial := (a * cos(t) + b * sin(t)) * cos(side) + axis * sin(side)
		var cover := 0.0
		for j in range(layer + 1, poles.size()):
			cover = maxf(cover, 1.0 - smoothstep(0.105, 0.237, absf(radial.dot(poles[j]))))
		var ridge := 0.5 - 0.5 * cos(u * TAU * 3)
		var radius := 0.03750 + 0.00083 * ridge - 0.00132 * cover
		radius += layer * 0.000047 + 0.00013 * sin(3.0 * t + u * 4.0)
		if u == 0 or u == 1: radius = 0.03512
		return ball + radial * radius
	k.tint = c.lightened(0.023 * (1.0 + sin(phase))) if layer % 2 else c.darkened(0.035 * (1.0 + cos(phase)))
	var across := 18 if fine else 6
	var around := 72 if fine else 22
	k._grid(across, around, wind, k.frame, thread, Vector2.ZERO, Vector2(3, 0.2375), false)
	var buf: Kit.Buf = k._bufs[thread]
	var start := buf.n.size() - (around + 1) * (across + 1)
	for i in across + 1:
		var finish := start + around * (across + 1) + i
		var n := (buf.n[start + i] + buf.n[finish]).normalized()
		buf.n[start + i] = n
		buf.n[finish] = n
	# A few short loops lift out of the outer yarn, returning to that same winding.
	if fine and layer >= 5:
		var rng := RandomNumberGenerator.new()
		rng.seed = 1381 + layer
		for i in 40:
			var u := ((i % 3) + rng.randf_range(0.32, 0.68)) / 3.0
			var v := (i + rng.randf()) / 40.0
			var length := rng.randf_range(0.006, 0.018)
			var drift := rng.randf_range(-0.071, 0.071)
			var loft := rng.randf_range(0.00024, 0.00087)
			var loop := []
			for j in 6:
				var f := j / 5.0
				var p: Vector3 = wind.call(u + f * drift, v + length * f)
				var high := loft * sin(f * PI) if j > 0 and j < 5 else -0.00065
				loop.append(p + (p - ball).normalized() * high)
			k.tint = c.lightened(rng.randf_range(0.045, 0.14))
			k.tube(loop, rng.randf_range(0.000039, 0.000084), Kit.HERE, lint, false, 0, 3)
		return
	if layer < 7: return
	for i in 3:
		var u := (i + 0.5) / 3.0
		var v := (2 + i * 7 + layer % 3) / 22.0
		var p: Vector3 = wind.call(u, v)
		var normal := (p - ball).normalized()
		var tangent := normal.cross(axis)
		var arc := [p - tangent * 0.00275 - normal * 0.0011,
			p - tangent * 0.0009 + normal * 0.00039,
			p + tangent * 0.00104 + axis * 0.00039 + normal * 0.00059,
			p + tangent * 0.00268 + axis * 0.00068 - normal * 0.00135]
		k.tint = c.lightened(0.084)
		k.tube(arc, 0.000115, Kit.HERE, lint, false, 0, 3)


## The large ball pays out its own moving strand. Both sizes share the
## same winding directions, colours and fit before adding the loose end.
static func wound_ball(k: Kit, c: Color, thread: Material, lint: Material, fine := false) -> void:
	k.tint = c.darkened(0.16)
	# Hide the ends of the underlying winding beneath the last turn.
	var yaw := 0.41 if c.b > c.r else 0.0
	k.sphere(0.03668, Kit.put(0, 0.038, 0, rad_to_deg(yaw), 90), thread, 48 if fine else 16)
	var buf: Kit.Buf = k._bufs[thread]
	for i in buf.uv.size():
		var uv := buf.uv[i]
		buf.uv[i] = Vector2(-uv.y * 273.0, uv.x)
		var tx := buf.t[i]
		var side := buf.n[i].cross(Vector3(tx.x, tx.y, tx.z)).normalized()
		buf.t[i] = Vector4(side.x, side.y, side.z, 1)
	var poles: Array[Vector3] = [Vector3(-0.28, 0.87, 0.42), Vector3(0.15, 0.25, 0.96), Vector3(0.59, -0.74, 0.33),
		Vector3(0.24, 0.96, -0.16), Vector3(-0.52, 0.31, 0.81), Vector3(0.57, 0.48, 0.76),
		Vector3(0.18, -0.89, 0.41), Vector3(0.83, 0.3, -0.47), Vector3(0.94, -0.36, 0.02)]
	var turn := Basis(Vector3.UP, yaw)
	for i in poles.size(): poles[i] = turn * poles[i].normalized()
	for i in poles.size(): _winding(k, thread, poles, i, c, lint, fine)
	# Fit the sphere before the strand, which never enlarges the rolling radius.
	_cloth_fit(k, Vector3(-0.038555, -0.00058, -0.038024), Vector3(0.038555, 0.076621, 0.038502))


static func _yarn(k: Kit, c: Color) -> void:
	var thread := _fibres(0)
	var shifted := k.shift
	k.shift = false
	wound_ball(k, c, thread, Mats.of(&"cotton"))
	var buf: Kit.Buf = k._bufs[thread]
	var trail := [Vector3(0.019, 0.014, 0.013), Vector3(0.023, 0.012, 0.017), Vector3(0.027, 0.0095, 0.020),
		Vector3(0.030, 0.0067, 0.024), Vector3(0.034, 0.0041, 0.028), Vector3(0.038, 0.0022, 0.031),
		Vector3(0.043, 0.0015, 0.033), Vector3(0.049, 0.0015, 0.034), Vector3(0.055, 0.0015, 0.033),
		Vector3(0.060, 0.0015, 0.030), Vector3(0.064, 0.0015, 0.025), Vector3(0.067, 0.0015, 0.019),
		Vector3(0.071, 0.0015, 0.014), Vector3(0.076, 0.0015, 0.0115), Vector3(0.082, 0.0015, 0.011),
		Vector3(0.087, 0.0015, 0.013), Vector3(0.090, 0.0015, 0.017), Vector3(0.091, 0.0015, 0.022),
		Vector3(0.090, 0.0015, 0.027), Vector3(0.090, 0.0015, 0.031), Vector3(0.092, 0.0015, 0.034),
		Vector3(0.096, 0.0015, 0.035), Vector3(0.100, 0.0015, 0.034), Vector3(0.103, 0.0015, 0.031)]
	k.tint = c
	var first := buf.v.size()
	# Round the little hook more finely than the straight run on the boards.
	var curl := trail.slice(0, 13)
	for i in range(13, 22):
		var p: Vector3 = trail[i]
		curl.append(p.lerp(trail[i - 1], 0.25))
		curl.append(p.lerp(trail[i + 1], 0.25))
	curl.append_array(trail.slice(22))
	k.tube(curl, 0.00148, Kit.HERE, thread, false, 1, 7)
	for i in range(first, buf.uv.size()):
		var uv := buf.uv[i]
		buf.uv[i] = Vector2(uv.y * 3.0 / (TAU * 0.00148), uv.x)
		var tx := buf.t[i]
		var side := Vector3(tx.x, tx.y, tx.z).cross(buf.n[i]).normalized()
		buf.t[i] = Vector4(side.x, side.y, side.z, -1)
	for i in 3:
		var tip := Vector3(0.10599 - i * 0.00047, 0.00046 + i * 0.00029, 0.0307 - i * 0.00142)
		k.tube([trail[-1], trail[-1].lerp(tip, 0.5) + Vector3(0, 0.00027, 0), tip],
			[0.00049, 0.00037, 0.00012], Kit.HERE, _finish(k, &"cotton", c), false, 0, 4)
	k.tint = Color.WHITE
	k.shift = shifted


static func _quill(t: float) -> Vector3:
	return Vector3(0.004 * sin(PI * t) - 0.005 * t * t, 0.0042 + 0.0199 * t * t, 0.07 - 0.16 * t)


## A barb starts at v on the shaft and sweeps towards the tip. The two
## vanes have different profiles and split in different places.
static func _barb(s: float, u: float, v: float) -> Vector3:
	var root := 0.134 + 0.866 * v
	var width := (0.019 + s * 0.0024) * sin(PI * pow(v, 0.775))
	width *= 1.0 + 0.026 * sin(v * 24.0 + s) + 0.015 * sin(v * 83.0 - s)
	var advance := u * (1.18 - 0.18 * u) * (1.0 - pow(v, 3)) * (0.121 + 0.017 * s)
	var p := _quill(root + advance)
	p.x += s * u * width
	p.y += u * width * (0.23 * u - 0.093 + s * 0.065 * cos(v * 7.0))
	p.y += 0.00071 * u * sin(v * 17.0 + s) * (1.0 - v)
	return p


static func _plumage(s: float, u: float, v: float) -> Color:
	var fair := Color(0.951, 0.921, 0.856)
	var f := v + u * (0.024 * s - 0.089) + 0.014 * sin(9.0 * u + v * 5.0)
	var bar := smoothstep(0.58, 0.634, f) * (1.0 - smoothstep(0.634, 0.677, f))
	bar += smoothstep(0.719, 0.772, f) * (1.0 - smoothstep(0.806, 0.872, f))
	var pale := 0.19 + 0.71 * smoothstep(0.02, 0.63, u)
	var tone := fair.lerp(Color(0.73, 0.586, 0.46), 0.28 * smoothstep(0.1, 0.95, f))
	tone = tone.lerp(Color(0.37, 0.309, 0.258), bar * pale * 0.84)
	return tone.darkened(0.075 * (1.0 - u) + 0.037 * sin(v * 84.0))


static func _vane(k: Kit, plume: Material, s: float, cuts: Array) -> void:
	for j in cuts.size() - 1:
		var a: Vector3 = cuts[j]
		var b: Vector3 = cuts[j + 1]
		var rows := maxi(3, roundi(46 * (b.x - a.x)))
		var surface := func(u: float, v: float) -> Vector3:
			var side := 1.0 - u if s > 0 else u
			var spread := lerpf(a.x, b.x, v)
			spread += a.y * smoothstep(a.z, 1.0, side) * pow(1.0 - v, 3)
			spread -= b.y * smoothstep(b.z, 1.0, side) * pow(v, 3)
			return _barb(s, side, spread)
		k.tint = Color(0.843, 0.791, 0.714)
		var first := (k._bufs[plume] as Kit.Buf).v.size() if k._bufs.has(plume) else 0
		k.sheet(4, rows, surface, Kit.HERE, plume, Vector2.ONE, 0.000132)
		var buf: Kit.Buf = k._bufs[plume]
		for i in range(first, first + 10 * (rows + 1)):
			var uv := buf.uv[i]
			var u := 1.0 - uv.x if s > 0 else uv.x
			var v := lerpf(a.x, b.x, uv.y)
			buf.uv[i] = Vector2(u, v)
			buf.c[i] = _plumage(s, u, v)
			if s > 0: buf.t[i] = -buf.t[i]


static func _feather(k: Kit) -> void:
	var shifted := k.shift
	k.shift = false
	var plume := _fibres(1)
	# Split positions, width of the cut and how far in it reaches.
	_vane(k, plume, -1, [Vector3(0.016, 0, 0), Vector3(0.093, 0.008, 0.16), Vector3(0.171, 0.007, 0.36),
		Vector3(0.337, 0.005, 0.68), Vector3(0.581, 0.011, 0.22), Vector3(0.628, 0.004, 0.46),
		Vector3(0.823, 0.006, 0.33), Vector3(0.999, 0, 0)])
	_vane(k, plume, 1, [Vector3(0.01, 0, 0), Vector3(0.087, 0.011, 0.12), Vector3(0.136, 0.006, 0.37),
		Vector3(0.287, 0.007, 0.41), Vector3(0.422, 0.012, 0.19), Vector3(0.704, 0.006, 0.45),
		Vector3(0.765, 0.003, 0.68), Vector3(0.999, 0, 0)])
	var points := []
	var radii := []
	for i in 21:
		var t := float(i) / 20.0
		points.append(_quill(t))
		radii.append(0.00012 + 0.00102 * pow(1.0 - t, 1.20))
	k.tube(points, radii, Kit.HERE, _finish(k, &"gloss", Color(0.83, 0.72, 0.535)), false, 1, 8)
	# Down at the root fans out in wisps of different lengths.
	for s: float in [-1.0, 1.0]:
		for i in 9:
			var phase := i * 1.81 + s
			var base := 0.095 + 0.0094 * i
			var breadth := 0.0062 + 0.00062 * i + 0.0024 * sin(phase)
			var wisp := func(u: float, v: float) -> Vector3:
				var t := base + u * (0.115 + 0.041 * cos(phase))
				var q := _quill(t)
				q.x += s * u * breadth * (1.4 - 0.4 * u)
				q.y += u * (0.00194 + 0.0013 * sin(phase) + 0.00118 * sin(6.0 * u + i))
				q.z += (v - 0.5) * (0.00013 + 0.00152 * sin(PI * (0.13 + 0.87 * u)))
				return q
			k.tint = Color(0.931, 0.898, 0.839).darkened(0.057 * sin(phase))
			for flip: bool in [false, true]:
				k._grid(6, 1, wisp, k.frame, plume, Vector2(0, base), Vector2(1.0, 0.005), flip)
	k.shift = shifted
	k.tint = Color.WHITE
	_cloth_fit(k, Vector3(-0.018956, 0.003, -0.09), Vector3(0.018956, 0.025133, 0.070006))


## One print surface per prop. The integer part of U selects an engraved legend,
## leaving a full cell for the pad shape. V increases towards the player.
static func _legends() -> ShaderMaterial:
	var ink := ShaderMaterial.new()
	ink.shader = preload("res://shaders/house/handset.gdshader")
	return ink


static func _finish(k: Kit, kind: StringName, colour: Color) -> Material:
	k.tint = colour
	return Mats.of(kind)


static func _key(k: Kit, ink: Material, at: Transform3D, id: int, colour: Color, radius: float, height: float, aspect := 1.0, sides := 16) -> void:
	var xf := at * Transform3D(Basis.from_scale(Vector3(aspect, 1.0, 1.0)), Vector3.ZERO)
	var first := (k._bufs[ink] as Kit.Buf).v.size() if k._bufs.has(ink) else 0
	k.tint = colour
	var b := minf(radius * 0.18, height * 0.35)
	k.lathe([[radius, -0.00025], [radius, height - b], [radius - b * 0.46, height - b * 0.20],
		[radius - b, height], [0, height]], xf, ink, 0, sides)
	var buf: Kit.Buf = k._bufs[ink]
	var local := (k.frame * xf).affine_inverse()
	for i in range(first, buf.v.size()):
		var p: Vector3 = local * buf.v[i]
		buf.uv[i] = Vector2(id + 0.5, 0.5) + Vector2(p.x, p.z) * (0.498 / radius)


static func _remote(k: Kit) -> void:
	var ink := _legends()
	var slate := Color("3e484f")
	var graphite := Color("242a30")
	var shadow := Color("10151b")
	var bright := Color("a7b0af")
	# Split case and the smoked window over the IR diode. The thin battery
	# cover and the front rubber foot lie on the original y=1.5 mm plane.
	k.slab(Vector3(0.042, 0.0074, 0.1643), 0.010, Vector3(0, 0.0059, 0.00035), _finish(k, &"plastic", graphite), 0.0031)
	k.slab(Vector3(0.0411, 0.002, 0.1634), 0.0096, Vector3(0, 0.0095, 0.00035), _finish(k, &"rubber", shadow), 0.00035)
	k.slab(Vector3(0.042, 0.0047, 0.1643), 0.010, Vector3(0, 0.01225, 0.00035), _finish(k, &"plastic", Color("29323b")), 0.0015)
	k.slab(Vector3(0.020, 0.0013, 0.0056), 0.0023, Kit.put(0, 0.0085, -0.08185, 0, -90), _finish(k, &"plastic", Color("2c131a")), 0.0004)
	k.slab(Vector3(0.031, 0.0012, 0.071), 0.004, Vector3(0, 0.00229, 0.036), _finish(k, &"plastic", Color("31383d")), 0.00032)
	k.slab(Vector3(0.025, 0.0011, 0.005), 0.002, Vector3(0, 0.00205, -0.066), _finish(k, &"rubber", shadow), 0.00028)
	for i in 3:
		k.box(Vector3(0.010, 0.00036, 0.00063), Vector3(0, 0.00168, 0.008 + i * 0.0017), &"rubber", 0)
	# Power, input and silence. Group the numeral bank above the thumb wheel.
	for j in 3:
		_key(k, ink, Kit.put((j - 1) * 0.0115, 0.0146, -0.067), 10 + j,
			Color("c43c31") if j == 0 else slate, 0.0041, 0.0026, 1.0, 16)
	for i in 12:
		var id: int = i + 1 if i < 9 else [13, 0, 15][i - 9]
		var x := (i % 3 - 1) * 0.0115
		var z := -0.052 + floorf(i / 3.0) * 0.011
		_key(k, ink, Kit.put(x, 0.0146, z), id, slate if id < 10 else graphite, 0.00346, 0.00205, 1.28)
	var center := Kit.put(0, 0.0146, 0.0044)
	k.lathe([[0.0161, -0.0002], [0.016, 0.0002], [0.0154, 0.00065], [0.0148, 0.00065], [0.0146, 0.0001]],
		center, _finish(k, &"plastic", bright), 0, 32)
	k.lathe([[0.0149, -0.00015], [0.0145, 0.00115], [0.014, 0.00145], [0.0066, 0.00145], [0.0062, 0.001], [0.0062, -0.0001]],
		center, _finish(k, &"rubber", graphite), 0, 32)
	for j in 4:
		var step := Vector2.UP.rotated(j * PI * 0.5) * 0.0103
		_key(k, ink, center * Kit.put(step.x, 0.00145, step.y), j + 16, graphite, 0.00335, 0.0004)
	_key(k, ink, center, 20, Color("46706d"), 0.0056, 0.0026, 1.0, 20)
	for s: float in [-1.0, 1.0]:
		var x := s * 0.0116
		k.slab(Vector3(0.0092, 0.002, 0.021), 0.0045, Vector3(x, 0.0154, 0.037), _finish(k, &"rubber", slate), 0.0006)
		for j in 2:
			_key(k, ink, Kit.put(x, 0.0164, 0.0315 + j * 0.011), (21 + j) if s < 0 else (16 + 2 * j), slate, 0.0039, 0.00064)
	_key(k, ink, Kit.put(0, 0.0146, 0.037), 14, graphite, 0.0042, 0.0019)
	for j in 3:
		var id: int = [24, 23, 25][j]
		_key(k, ink, Kit.put((j - 1) * 0.0115, 0.0146, 0.058), id, slate, 0.0038, 0.0021, 1.19)
	for i in 3:
		k.box(Vector3(0.016 - i * 0.002, 0.00032, 0.00054), Vector3(0, 0.01464, 0.069 + i * 0.00155),
			_finish(k, &"rubber", shadow), 0)
	k.tint = Color.WHITE


## Both halves of the mould use a common parting line. The palms drop
## towards the table, while the button wells stay on the flat upper deck.
static func _pad_layer(k: Kit, outline: Array, mat: Material, center: float, depth: float, bevel: float, inset := 1.0) -> void:
	var first := (k._bufs[mat] as Kit.Buf).v.size() if k._bufs.has(mat) else 0
	var at := Kit.put(0, center, 0, 0, -90) * Transform3D(Basis.from_scale(Vector3(inset, inset, 1)), Vector3.ZERO)
	k.extrude(outline, depth, at, mat, bevel)
	var buf: Kit.Buf = k._bufs[mat]
	for i in range(first, buf.v.size()):
		var p := buf.v[i]
		var u := clampf((p.z - 0.019) / 0.042, 0.0, 1.0)
		var blend := u * u * (3.0 - 2.0 * u)
		var drop := 0.005849 + 0.2 * (p.y - 0.010)
		var slope := drop * 6 * u * (1.0 - u) / 0.042
		var scale := 1.0 - 0.2 * blend
		buf.v[i] = Vector3(p.x, p.y - drop * blend, p.z)
		var normal := buf.n[i]
		normal.y /= scale
		normal.z += normal.y * slope
		buf.n[i] = normal.normalized()
		var t := buf.t[i]
		var along := Vector3(t.x, t.y * scale - t.z * slope, t.z).normalized()
		buf.t[i] = Vector4(along.x, along.y, along.z, t.w)


static func _thumbstick(k: Kit, at: Transform3D) -> void:
	k.lathe([[0.0116, -0.00015], [0.0114, 0.00085], [0.0105, 0.00115], [0.0098, 0.0011],
		[0.009, 0.00036], [0.0087, 0.0002], [0, 0.0002]], at, _finish(k, &"plastic", Color("232931")), 0, 24)
	k.lathe([[0.008, 0.00007], [0.0077, 0.00062], [0.006, 0.0015], [0.0048, 0.002], [0.0045, 0.0028],
		[0.0045, 0.0090]], at, _finish(k, &"plastic", Color("434f55")), 0, 20)
	k.lathe([[0.0044, 0.00795], [0.0076, 0.00865], [0.0084, 0.00955], [0.0085, 0.01095],
		[0.0079, 0.0117], [0.007, 0.012], [0.0061, 0.01172], [0.0052, 0.01093], [0, 0.0105]],
		at, _finish(k, &"rubber", Color("414b53")), 0, 24)


static func _controller(k: Kit) -> void:
	var ink := _legends()
	var dark := Color("20262e")
	var charcoal := Color("374149")
	var edge := [Vector2(0.024, 0.0355), Vector2(0.039, 0.035), Vector2(0.048, 0.032),
		Vector2(0.055, 0.028), Vector2(0.0605, 0.021), Vector2(0.065, 0.010), Vector2(0.071, -0.009),
		Vector2(0.076, -0.029), Vector2(0.078158, -0.046), Vector2(0.077, -0.056), Vector2(0.074, -0.062),
		Vector2(0.069, -0.0656), Vector2(0.0635, -0.066866), Vector2(0.058, -0.0658), Vector2(0.052, -0.062),
		Vector2(0.0475, -0.055), Vector2(0.041, -0.039), Vector2(0.036, -0.032), Vector2(0.030, -0.0275),
		Vector2(0.024, -0.0257), Vector2(0.017, -0.0248)]
	var outline := edge.duplicate()
	for i in range(edge.size() - 1, -1, -1):
		var p: Vector2 = edge[i]
		outline.append(Vector2(-p.x, p.y))
	_pad_layer(k, outline, _finish(k, &"rubber", Color("303840")), 0.018, 0.016, 0.0047)
	_pad_layer(k, outline, _finish(k, &"plastic", dark), 0.026, 0.0084, 0.0013, 0.986)
	_pad_layer(k, outline, _finish(k, &"plastic", Color("e5e1d6")), 0.033, 0.014, 0.0047)
	# Each trigger has a curved finger rest below a separate shoulder key.
	for s: float in [-1.0, 1.0]:
		var shoulder := Kit.put(s * 0.041, 0, -0.031665, -6.0 * s)
		k.slab(Vector3(0.024, 0.015, 0.014), 0.005, shoulder * Kit.put(0, 0.011651, 0), _finish(k, &"rubber", dark), 0.003)
		k.slab(Vector3(0.023, 0.0128, 0.0155), 0.0055, shoulder * Kit.put(0, 0.0262, 0), _finish(k, &"plastic", charcoal), 0.002)
		for j in 3:
			k.box(Vector3(0.013, 0.00065, 0.0007), shoulder * Kit.put(0, 0.0095 + j * 0.002, -0.007),
				_finish(k, &"rubber", charcoal), 0)
		_thumbstick(k, Kit.put(s * 0.022, 0.040, 0.008))
	# Charge socket and the recessed contact tongue at the nose.
	k.slab(Vector3(0.0135, 0.0014, 0.0055), 0.0026, Kit.put(0, 0.031, -0.0355, 0, -90), _finish(k, &"rubber", dark), 0.00032)
	k.box(Vector3(0.008, 0.00075, 0.0008), Vector3(0, 0.031, -0.0362), _finish(k, &"plastic", Color("949e9f")), 0)
	# The two control islands use the same pitch so a thumb can roll between them.
	var left := Kit.put(-0.041, 0.040, -0.011)
	var right := Kit.put(0.041, 0.040, -0.011)
	k.lathe([[0.015, -0.0003], [0.0148, 0.0005], [0.0139, 0.00085], [0, 0.00085]],
		left, _finish(k, &"plastic", Color("adb5b3")), 0, 28)
	var cross := []
	for i in 4:
		for corner: Vector2 in [Vector2(-0.0041, -0.0115), Vector2(-0.0029, -0.0127), Vector2(0.0029, -0.0127),
				Vector2(0.0041, -0.0115), Vector2(0.0041, -0.0041)]:
			cross.append(corner.rotated(PI * 0.5 * i))
	k.extrude(cross, 0.0043, left * Kit.put(0, 0.0028, 0, 0, -90), _finish(k, &"rubber", charcoal), 0.00075)
	for i in 4:
		var direction := Vector2.UP.rotated(i * PI * 0.5)
		var push := left * Kit.put(direction.x * 0.0084, 0.00495, direction.y * 0.0084)
		_key(k, ink, push, 16 + i, charcoal, 0.00318, 0.00026)
		var socket := right * Kit.put(direction.x * 0.0106, 0, direction.y * 0.0106)
		k.lathe([[0.00565, -0.0003], [0.00540, 0.00044], [0.00455, 0.00044]], socket, _finish(k, &"plastic", dark), 0, 20)
		var tint: Color = [Color("aa7625"), Color("c45d43"), Color("427a88"), Color("557e63")][i]
		_key(k, ink, socket, [29, 26, 28, 27][i], tint, 0.00476, 0.0051, 1.0, 20)
	_key(k, ink, Kit.put(0, 0.040, -0.013), 31, dark, 0.00475, 0.00125, 1.0, 20)
	for s: float in [-1.0, 1.0]:
		k.slab(Vector3(0.0082, 0.0024, 0.0043), 0.0021, Kit.put(0.0157 * s, 0.0408, -0.017, 12 * s),
			_finish(k, &"plastic", charcoal), 0.00052)
	for i in 5:
		k.lathe([[0.00072, -0.0002], [0.00055, 0.00015], [0, 0.00015]], Kit.put((i - 2) * 0.00255, 0.04, -0.0025),
			_finish(k, &"plastic", dark), 0, 8)
	k.tint = Color.WHITE


## Two continuous strips meet under the rolled edge of the strap. The
## hanging pair compresses to fit the 17 mm rubber saddle on the desk.
static func _headband(k: Kit, hanging: bool) -> void:
	var spring := [Vector2(0.0034, -0.0073), Vector2(0.0058, -0.0067), Vector2(0.0068, -0.0052),
		Vector2(0.0070, 0), Vector2(0.0068, 0.0052), Vector2(0.0058, 0.0067), Vector2(0.0034, 0.0073),
		Vector2(0.0018, 0.0060), Vector2(0.0018, -0.0060)]
	var pad := [Vector2(0.0032, -0.0062), Vector2(0.0032, 0.0062), Vector2(0.0015, 0.0075),
		Vector2(-0.0029, 0.0073), Vector2(-0.0057, 0.0056), Vector2(-0.0065, 0.0032),
		Vector2(-0.0065, -0.0032), Vector2(-0.0057, -0.0056), Vector2(-0.0029, -0.0073), Vector2(0.0015, -0.0075)]
	for layer in 2:
		var section: Array = spring if layer == 0 else pad
		var arch := func(u: float, v: float) -> Vector3:
			var q: Vector2 = section[roundi(u * section.size()) % section.size()]
			var a := PI * v
			var crown := sin(a)
			var outward := Vector3(0.069 * cos(a), 0, -0.0835 * crown).normalized()
			var centre := Vector3(0.0835 * cos(a), 0.031 - 0.019 * crown, -0.046 - 0.069 * crown)
			var width := q.y * (0.81 + 0.19 * crown)
			if not hanging: width *= 1.0 + 0.273 * crown
			return centre + Vector3.UP * width + outward * q.x * (0.49 + 0.51 * crown)
		var mat := _finish(k, &"plastic", Color("252934")) if layer == 0 else _finish(k, &"leather", Color("473934"))
		k.sheet(section.size(), 24, arch, Kit.HERE, mat, Vector2(0.039, 0.241))


static func _headphones(k: Kit, hanging: bool) -> void:
	var ink := _legends()
	var dark := Color("171c24")
	var steel := Color("b4b2ab")
	var warm := Color("cf9d66")
	_headband(k, hanging)
	for s: float in [-1.0, 1.0]:
		# Keep the original tilt. The rim of each cup just meets the surface.
		var cup := Kit.put(s * 0.080, 0.036, 0, 0, 0, 78.0 * s)
		k.lathe([[0, 0], [0.021, 0], [0.024, 0.00035], [0.026, 0.0006], [0.029, 0.0015],
			[0.033, 0.0036], [0.0352, 0.0059], [0.036, 0.008], [0.036, 0.0113],
			[0.0351, 0.012], [0.0351, 0.0147], [0.033, 0.0164], [0, 0.0164]],
			cup, _finish(k, &"plastic", Color("303641")), 0, 36)
		k.lathe([[0.024, 0.0005], [0.0244, -0.00002], [0.0251, 0.00006], [0.0255, 0.0008]],
			cup, _finish(k, &"brushed_metal", warm), 0, 36)
		k.lathe([[0.035, 0.0119], [0.03555, 0.01235], [0.03555, 0.0136], [0.035, 0.014]],
			cup, _finish(k, &"brushed_metal", steel), 0, 36)
		# A turned, rolled lip around a recessed, woven driver. Small gathers
		# break up the curve where the cloth is pulled into the opening.
		_key(k, ink, cup * Kit.put(0, 0.0164, 0), 30, Color("434345"), 0.021, 0.0026, 1.0, 32)
		var hide := _finish(k, &"leather", Color("413735"))
		var first := (k._bufs[hide] as Kit.Buf).v.size()
		k.lathe([[0.0208, 0.0162], [0.0338, 0.0157], [0.0359, 0.0177], [0.0372, 0.022],
			[0.0366, 0.0254], [0.0343, 0.0281], [0.0307, 0.02975], [0.0269, 0.03],
			[0.0237, 0.0291], [0.0208, 0.0267], [0.01945, 0.0237], [0.0192, 0.021], [0.0201, 0.0162]],
			cup, hide, 0, 40)
		var buf: Kit.Buf = k._bufs[hide]
		var local := cup.affine_inverse()
		for i in range(first, buf.v.size()):
			var p: Vector3 = local * buf.v[i]
			var r := Vector2(p.x, p.z).length()
			if r > 0.030: continue
			var a := atan2(p.z, p.x)
			var pinch := pow(0.5 + 0.5 * sin(13 * a + 2 * sin(5 * a) + s), 2)
			var compress := pinch * (1.0 - smoothstep(0.019, 0.030, r))
			p *= Vector3(1.0 + 0.038 * compress, 1.0 - 0.025 * compress, 1.0 + 0.038 * compress)
			buf.v[i] = cup * p
			buf.c[i] = k.tint.darkened(0.14 * compress)
		# Slide, metal leaf and the captive pin. The leaf bends inwards
		# alongside the case so it meets the pivot without cutting the disc.
		var joint := Kit.put(s * 0.0835, 0.031, -0.0465)
		k.slab(Vector3(0.0116, 0.0144, 0.0166), 0.0032, joint, _finish(k, &"plastic", dark), 0.0018)
		k.slab(Vector3(0.0124, 0.0149, 0.0025), 0.0012, joint * Kit.put(0, 0, -0.004),
			_finish(k, &"brushed_metal", warm), 0.0006)
		var arm := cup * Kit.put(-0.0021 * s, -0.0037, -0.020, 5.7 * s, -2.0)
		k.slab(Vector3(0.0082, 0.0029, 0.043), 0.0038, arm, _finish(k, &"brushed_metal", steel), 0.0007)
		k.lathe([[0, -0.0056], [0.008, -0.0056], [0.0095, -0.0051], [0.0105, -0.0043],
			[0.0105, -0.0008], [0.0095, 0.0004]], cup, _finish(k, &"plastic", dark), 0, 24)
		k.lathe([[0, -0.0062], [0.0057, -0.0062], [0.0066, -0.00545]], cup,
			_finish(k, &"brushed_metal", warm), 0, 24)
		k.box(Vector3(0.0054, 0.00045, 0.0008), cup * Kit.put(0, -0.00618, 0, s * 32), _finish(k, &"plastic", dark), 0)
	# Finer grain on thin glove leather than on the room upholstery.
	var leather: Kit.Buf = k._bufs[Mats.of(&"leather")]
	for i in leather.uv.size(): leather.uv[i] *= 3.4
	k.tint = Color.WHITE


## The optical axis is local +Y after tipping the lathe forward. Remap
## its rings into a single face-on print, including the curved objective.
static func _print_stock(k: Kit, product: int) -> ShaderMaterial:
	var ink := ShaderMaterial.new()
	ink.shader = preload("res://shaders/house/precision.gdshader")
	ink.set_shader_parameter(&"product", product)
	k.tint = Color.WHITE
	return ink


static func _printed_disk(k: Kit, at: Transform3D, product: int, radius: float, profile: Array) -> void:
	var ink := _print_stock(k, product)
	k.lathe(profile, at, ink, 0, 48)
	var buf: Kit.Buf = k._bufs[ink]
	var face := k.frame * at
	var local := face.affine_inverse()
	for i in buf.uv.size():
		var p: Vector3 = local * buf.v[i]
		buf.uv[i] = Vector2(0.5, 0.5) - Vector2(p.x, p.z) / (radius * 2.0)
		if product == 2:
			# Across the glass the normals converge on one optical centre.
			# In particular the triangles meeting at the pole share a normal.
			buf.n[i] = (face.basis * Vector3(p.x, p.y + 0.00983, p.z)).normalized()


## A fine turned grip between smooth shoulders. The tips of the stamped
## ribs stand proud of the underlying cylinder by a fraction of a millimetre.
static func _knurl(k: Kit, at: Transform3D, mat: Material, r: float, low: float, high: float, teeth: int) -> void:
	var ridge := func(u: float, v: float) -> Vector3:
		var a := TAU * u
		var radius := r + (0.00030 if roundi(u * teeth * 3.0) % 3 == 0 else 0.00007)
		if v <= 0.0 or v >= 1.0:
			radius = r - 0.00014
		else:
			v = 0.09 if v < 0.5 else 0.91
		return Vector3(cos(a) * radius, lerpf(low, high, v), sin(a) * radius)
	k.sheet(teeth * 3, 3, ridge, at, mat, Vector2(TAU * r, high - low))


static func _camera(k: Kit) -> void:
	var silver := Color("c7c7bd")
	var steel := Color("8c8c87")
	var ink := Color("1c2024")
	var rubber := Color("252627")
	var red := Color("bd3f29")
	var skin := _finish(k, &"leather", Color("252628"))
	k.slab(Vector3(0.132, 0.056, 0.036), 0.011, Vector3(0, 0.0335, 0), skin, 0.0012)
	var hide: Kit.Buf = k._bufs[skin]
	for i in hide.uv.size(): hide.uv[i] *= 3.6
	# The lower shoe retains the original contact plane, 1 mm below origin.
	k.slab(Vector3(0.134, 0.0073, 0.038), 0.0114, Vector3(0, 0.00265, 0), _finish(k, &"brushed_metal", silver), 0.001)
	k.slab(Vector3(0.134, 0.012, 0.0374), 0.0114, Vector3(0, 0.0668, -0.0003), &"brushed_metal", 0.0011)
	k.extrude(Kit.round_rect(0.133, 0.037, 0.011, 3), 0.0012, Kit.put(0, 0.0605, 0, 0, -90),
		_finish(k, &"plastic", ink), 0.0002)
	# Rangefinder and matching rear eyepiece, two strap lugs, hinge and latch.
	for s: float in [-1.0, 1.0]:
		var x := s * 0.045
		var w := 0.017 if s < 0 else 0.011
		k.slab(Vector3(w + 0.0028, 0.0026, 0.0092), 0.0018, Kit.put(x, 0.067, -0.019, 0, -90),
			_finish(k, &"plastic", ink), 0.0006)
		k.box(Vector3(w, 0.0068, 0.0015), Vector3(x, 0.067, -0.0199), _finish(k, &"plastic", Color("466170")), 0.0005)
		k.box(Vector3(w * 0.77, 0.00061, 0.0002), Vector3(x, 0.0691, -0.02065), _finish(k, &"brushed_metal", steel), 0)
		k.lathe([[0.0039, 0], [0.0039, 0.0025], [0.002, 0.0027], [0.002, 0.0049], [0.0034, 0.0052],
			[0.0034, 0.0065], [0.0031, 0.007], [0, 0.007]], Kit.put(s * 0.057, 0.052, -0.0167, 0, -90), &"brushed_metal", 0, 18)
		k.box(Vector3(0.0028, 0.051, 0.0018), Vector3(s * 0.056, 0.0335, 0.0178), _finish(k, &"plastic", ink), 0.0006)
	k.slab(Vector3(0.021, 0.003, 0.011), 0.0025, Kit.put(-0.045, 0.066, 0.01725, 0, 90),
		_finish(k, &"plastic", ink), 0.0005)
	k.box(Vector3(0.015, 0.0068, 0.00052), Vector3(-0.045, 0.066, 0.01874), _finish(k, &"plastic", Color("395669")), 0.00012)
	# Shutter speed dial and rewind wheel flank the accessory shoe.
	for s: float in [-1.0, 1.0]:
		var dial := Kit.put(0.042 * s, 0.0725, -0.0005)
		var r := 0.010 if s < 0 else 0.0086
		k.lathe([[r + 0.001, 0], [r + 0.001, 0.0012], [r, 0.0016], [r, 0.0059], [r - 0.0006, 0.0065], [r - 0.00115, 0.0065], [r - 0.0015, 0.00594], [0, 0.00594]],
			dial, _finish(k, &"brushed_metal", silver), 0, 24)
		_knurl(k, dial, Mats.of("brushed_metal"), r, 0.00165, 0.0058, 21)
		if s > 0:
			k.box(Vector3(0.011, 0.00075, 0.0029), dial * Kit.put(0, 0.00608, 0, 24), _finish(k, &"plastic", ink), 0)
		else:
			for j in 10:
				k.box(Vector3(0.00062, 0.0003, 0.00175), dial * Kit.put(0, 0, 0, 36 * j) * Kit.put(0, 0.00605, 0.0071),
					_finish(k, &"plastic", red if j == 0 else ink), 0)
	k.lathe([[0.0057, 0], [0.0057, 0.0014], [0.0042, 0.0017], [0.0042, 0.0049], [0.0035, 0.0054], [0, 0.0054]],
		Vector3(0.023, 0.0726, -0.008), _finish(k, &"brushed_metal", steel), 0, 18)
	k.box(Vector3(0.0205, 0.0019, 0.016), Vector3(0, 0.0735, 0.001), _finish(k, &"plastic", ink), 0.0005)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.0018, 0.0028, 0.015), Vector3(s * 0.0096, 0.0756, 0.001), _finish(k, &"brushed_metal", silver), 0.00042)
		k.box(Vector3(0.0039, 0.0009, 0.015), Vector3(s * 0.00855, 0.07695, 0.001), &"brushed_metal", 0.00026)
	# Bayonet, focus ring, thin aperture index and deep coated glass.
	var lens := Kit.put(0, 0.038, -0.018, 0, -90)
	k.lathe([[0.0279, -0.0008], [0.029, 0.0006], [0.029, 0.0049], [0.0284, 0.0056], [0.0259, 0.0056]],
		lens, _finish(k, &"brushed_metal", silver), 0, 40)
	k.lathe([[0.0266, 0.0053], [0.0266, 0.0082], [0.0275, 0.0088], [0.0275, 0.0201],
		[0.0261, 0.021], [0.0243, 0.021], [0.0243, 0.0263], [0.025, 0.027], [0.025, 0.0377],
		[0.0247, 0.038], [0.02425, 0.038], [0.02425, 0.0376]], lens, _finish(k, &"plastic", ink), 0, 48)
	_knurl(k, lens, _finish(k, &"plastic", rubber), 0.0275, 0.0092, 0.0196, 42)
	k.lathe([[0.0242, 0.022], [0.0248, 0.0225], [0.0248, 0.0258], [0.0242, 0.0262]],
		lens, _finish(k, &"brushed_metal", silver), 0, 40)
	k.lathe([[0.01975, 0.0375], [0.01965, 0.0379], [0.0192, 0.0379], [0.0185, 0.0369], [0.01825, 0.0319]],
		lens, _finish(k, &"plastic", ink), 0, 48)
	k.lathe([[0.0018, 0], [0.0018, 0.0007], [0, 0.001]], Vector3(0, 0.0666, -0.021),
		_finish(k, &"plastic", red), 0, 12)
	_printed_disk(k, lens, 3, 0.0247, [[0.0246, 0.03776], [0.0194, 0.03776]])
	_printed_disk(k, lens, 2, 0.0185, [[0.0185, 0.0321], [0.016, 0.0335], [0.011, 0.0349], [0.006, 0.03575], [0, 0.036]])


## The bedside version is fitted to a shorter box by PropLooks. Correct
## that scale outside the moving hands so they stay circular as they turn.
## In play ClockFace seats its dial forward of the parked hands and spindle.
static func clock_frame(compact: bool, live := false) -> Transform3D:
	var size := 0.029 / 0.037 if compact else 1.0
	var height := size * 0.115 / 0.085 if compact else 1.0
	return Transform3D(Basis.from_scale(Vector3(size, height, 1)), Vector3(0, 0.062, -0.02655 if live else -0.0238))


## 0 dial and bushing, 1 hour, 2 minute, 3 sweep. Each hand is drawn
## vertically about the local pivot so the house clock can drive it.
static func clock_part(k: Kit, part: int) -> void:
	var black := Color("20252d")
	var brass := Color("d6ae6d")
	var red := Color("ad3429")
	var axis := Kit.put(0, 0, 0, 0, -90)
	if part == 0:
		_printed_disk(k, axis, 0, 0.037, [[0.037, -0.00014], [0.037, 0], [0, 0]])
		k.lathe([[0.00077, 0], [0.00077, 0.00144], [0.0022, 0.00148], [0.0022, 0.00162],
			[0.0018, 0.0018], [0, 0.0018]], axis, _finish(k, &"brushed_metal", brass), 0, 18)
	elif part == 3:
		k.box(Vector3(0.00054, 0.0404, 0.00019), Vector3(0, 0.0128, -0.00124), _finish(k, &"plastic", red), 0)
		k.lathe([[0, 0.00111], [0.0018, 0.00111], [0.0018, 0.00137], [0, 0.00137]],
			Kit.put(0, -0.0068, 0) * axis, &"plastic", 0, 14)
	else:
		var w := 0.0021 if part == 1 else 0.00145
		var length := 0.0178 if part == 1 else 0.0282
		var z := -0.00036 if part == 1 else -0.0008
		k.extrude([[-w * 0.6, -0.004], [-w, 0], [-w * 0.83, length - 0.004], [0, length],
			[w * 0.83, length - 0.004], [w, 0], [w * 0.6, -0.004]], 0.00028,
			Vector3(0, 0, z), _finish(k, &"plastic", black), 0.00008)
		k.box(Vector3(w * 0.59, length - 0.010, 0.00008), Vector3(0, length * 0.5, z - 0.00015),
			_finish(k, &"brushed_metal", brass), 0)
	k.tint = Color.WHITE


static func _travel_clock(k: Kit, compact: bool) -> void:
	var gold := Color("d1a361")
	var dark := Color("56382d")
	var leather := _finish(k, &"leather", Color("834735"))
	# A leather clamshell with a narrow brass parting line and rolled welt.
	k.slab(Vector3(0.110, 0.022, 0.109), 0.011, Kit.put(0, 0.060, -0.011, 0, -90), leather, 0.0038)
	k.slab(Vector3(0.110, 0.017, 0.109), 0.011, Kit.put(0, 0.060, 0.0094, 0, -90), leather, 0.0038)
	k.slab(Vector3(0.108, 0.005, 0.107), 0.010, Kit.put(0, 0.060, 0.00045, 0, -90),
		_finish(k, &"brushed_metal", gold), 0.00055)
	var seam := []
	for p: Vector2 in Kit.round_rect(0.097, 0.096, 0.009, 5):
		seam.append(Vector3(p.x, 0.060 + p.y, -0.02192))
	k.trim([[0.0009, 0], [0.0004, 0.00038], [-0.0004, 0.00038], [-0.0009, 0]],
		seam, Vector3.FORWARD, _finish(k, &"leather", Color("ae694a")), true, 0)
	var skin: Kit.Buf = k._bufs[leather]
	for i in skin.uv.size(): skin.uv[i] *= 4.6
	for s: float in [-1.0, 1.0]:
		k.slab(Vector3(0.019, 0.0038, 0.026), 0.0035, Vector3(s * 0.035, 0.0044, -0.002),
			_finish(k, &"brushed_metal", gold), 0.0009)
		var wind := Kit.put(s * 0.017, 0.060, 0.0176, 0, 90)
		k.lathe([[0.0084, 0], [0.0084, 0.0011], [0.004, 0.00135], [0.004, 0.0021],
			[0.0063, 0.0024], [0.0063, 0.0045], [0.0059, 0.00478], [0, 0.00478]], wind, &"brushed_metal", 0, 18)
		k.box(Vector3(0.006, 0.00063, 0.0003), Kit.put(s * 0.017, 0.060, 0.02235, 0, 0, 22 * s),
			_finish(k, &"plastic", dark), 0)
	k.slab(Vector3(0.030, 0.003, 0.016), 0.003, Vector3(0, 0.1144, 0), _finish(k, &"brushed_metal", gold), 0.0007)
	k.slab(Vector3(0.024, 0.0023, 0.0105), 0.0018, Vector3(0, 0.11635, 0), _finish(k, &"plastic", dark), 0.00065)
	var home := k.frame
	var dial := clock_frame(compact)
	var rim := Transform3D(dial.basis, Vector3(0, 0.062, 0)) * Kit.put(0, 0, 0, 0, -90)
	k.lathe([[0.0435, 0.0217], [0.0433, 0.0231], [0.042, 0.0239], [0.042, 0.0247],
		[0.0427, 0.0255], [0.0427, 0.0266], [0.0413, 0.028], [0.0402, 0.02838],
		[0.0388, 0.0282], [0.0375, 0.0275], [0.0365, 0.0269], [0.0365, 0.0235], [0, 0.0235]],
		rim, _finish(k, &"brushed_metal", gold), 0, 48)
	k.lathe([[0.042, 0.02383], [0.04225, 0.02405], [0.04225, 0.02455], [0.04197, 0.02475]],
		rim, _finish(k, &"plastic", dark), 0, 48)
	# A loose clock without ClockFace shows 10:08:36.
	var turn := [0.0, (10.0 + 8.6 / 60.0) / 12.0, 8.6 / 60.0, 0.6]
	for i in 4:
		k.frame = home * dial * Transform3D(Basis(Vector3.BACK, TAU * turn[i]), Vector3.ZERO)
		clock_part(k, i)
	k.frame = home


static func _metronome(k: Kit) -> void:
	var gold := Color("d8ae68")
	var shadow := Color("573229")
	var black := Color("2a2422")
	var walnut := _finish(k, &"walnut", Color.WHITE)
	# Four flat sides keep the grain and the reflection running straight
	# up the taper. The same pitch sets the back of the tempo plate.
	var base := 0.068 / sqrt(2.0)
	var crown := 0.034 / sqrt(2.0)
	var pitch := rad_to_deg(atan2(base - crown, 0.181))
	var home := k.frame
	for i in 4:
		k.frame = home * Kit.put(0, 0, 0, 90 * i)
		k.quad(Vector3(crown, 0.205, -crown), Vector3(-crown, 0.205, -crown),
			Vector3(-base, 0.024, -base), Vector3(base, 0.024, -base), _finish(k, &"walnut", Color.WHITE))
		k.tube([Vector3(base, 0.0235, -base), Vector3(crown, 0.2055, -crown)], 0.00115,
			Kit.HERE, _finish(k, &"walnut", Color("aa896d")), false, 0, 6)
	k.frame = home
	var foot := 0.080 * sqrt(2.0)
	k.slab(Vector3(foot, 0.018, foot), 0.004, Vector3(0, 0.009, 0), _finish(k, &"walnut", Color.WHITE), 0.0024)
	k.slab(Vector3(0.106, 0.0038, 0.106), 0.003, Vector3(0, 0.0188, 0), _finish(k, &"brushed_metal", gold), 0.00085)
	k.slab(Vector3(0.102, 0.0054, 0.102), 0.0034, Vector3(0, 0.0224, 0), _finish(k, &"walnut", Color.WHITE), 0.0017)
	k.slab(Vector3(0.052, 0.0042, 0.052), 0.0018, Vector3(0, 0.204, 0), walnut, 0.00096)
	k.lathe([[0.034, 0.2055], [0.0315, 0.2085], [0.011, 0.219], [0, 0.222]], Kit.put(0, 0, 0, 45), walnut, 0, 4)
	var plate := Kit.put(0, 0.115, -base + 0.091 * tan(deg_to_rad(pitch)) - 0.0022, 0, pitch)
	k.slab(Vector3(0.0485, 0.003, 0.143), 0.004, plate * Kit.put(0, 0, 0.0021, 0, -90),
		_finish(k, &"walnut", shadow), 0.0011)
	k.slab(Vector3(0.044, 0.0011, 0.137), 0.0016, plate * Kit.put(0, 0, 0.00071, 0, -90),
		_finish(k, &"brushed_metal", gold), 0.00035)
	var scale_card := func(u: float, v: float) -> Vector3: return Vector3((0.5 - u) * 0.041, (0.5 - v) * 0.134, 0)
	k._grid(1, 1, scale_card, home * plate, _print_stock(k, 1), Vector2.ZERO, Vector2.ONE, false)
	# Captive stem and sliding weight are aligned to each other. Leave
	# a real air gap behind the pointer, all the way up the printed ruler.
	var arm := Kit.put(0.0038, 0.041, -0.055, 0, pitch, -6)
	k.box(Vector3(0.0035, 0.150, 0.0019), arm * Kit.put(0, 0.074, 0), _finish(k, &"brushed_metal", Color("b9b9af")), 0.00032)
	var bob := arm * Kit.put(0, 0.105, 0)
	k.slab(Vector3(0.0165, 0.0066, 0.0147), 0.0021, bob * Kit.put(0, 0, 0, 0, -90),
		_finish(k, &"brushed_metal", gold), 0.00096)
	k.box(Vector3(0.0154, 0.0011, 0.00045), bob * Kit.put(0, 0, -0.00324), _finish(k, &"plastic", Color("8a2c1e")), 0)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.0115, 0.00054, 0.00043), bob * Kit.put(0, s * 0.0046, -0.0033), _finish(k, &"plastic", shadow), 0)
	var hub := Kit.put(0.0038, 0.041, 0, 0, -90)
	k.lathe([[0.0084, 0.044], [0.0084, 0.0485], [0.0074, 0.0494], [0.0032, 0.0496], [0.0032, 0.0569],
		[0.0054, 0.0574], [0.0054, 0.05935], [0.0045, 0.0601], [0, 0.0601]],
		hub, _finish(k, &"brushed_metal", gold), 0, 20)
	k.box(Vector3(0.0058, 0.00083, 0.00068), Kit.put(0.0038, 0.041, -0.060263, 0, 0, -34), _finish(k, &"plastic", black), 0)
	# Winding key with two open lobes stays inside the width of the foot.
	var key := Kit.put(-0.041, 0.077, 0, 0, 0, 90)
	k.lathe([[0.007, -0.002], [0.007, 0.001], [0.0062, 0.002], [0.0026, 0.002], [0.0026, 0.013], [0, 0.013]],
		key, _finish(k, &"brushed_metal", gold), 0, 16)
	for s: float in [-1.0, 1.0]:
		var bow := []
		for i in 19:
			var a := TAU * i / 18.0
			bow.append(Vector3(0.0055 * sin(a), 0.0116, s * (0.0075 - 0.0062 * cos(a))))
		k.tube(bow, 0.00142, key, &"brushed_metal", false, 0, 7)
	k.tint = Color.WHITE


## The fabric colours and the knit coordinates travel with these props.
## Work in their natural proportions, then return to the old contact box
## before PropLooks applies the individual laundry and bedroom sizes.
static func _homespun(product: int) -> ShaderMaterial:
	var fabric := ShaderMaterial.new()
	fabric.shader = preload("res://shaders/house/homespun.gdshader")
	fabric.set_shader_parameter(&"product", product)
	return fabric


static func _cloth_fit(k: Kit, low: Vector3, high: Vector3) -> void:
	var a := Vector3.INF
	var b := -Vector3.INF
	for buf: Kit.Buf in k._bufs.values():
		for p in buf.v:
			a = a.min(p)
			b = b.max(p)
	var scale := (high - low) / (b - a)
	var fit := Transform3D(Basis.from_scale(scale), low - a * scale)
	for buf: Kit.Buf in k._bufs.values():
		buf.v = fit * buf.v
		for i in buf.n.size():
			buf.n[i] = (buf.n[i] / scale).normalized()
			var t := buf.t[i]
			var along := (Vector3(t.x, t.y, t.z) * scale).normalized()
			buf.t[i] = Vector4(along.x, along.y, along.z, t.w)


## A stocking laid on its side. The heel has extra material on the
## outside of the bend, with a few short compression folds on the instep.
## U starts along the underside. V runs from the closed toe to the cuff.
static func _sock_point(u: float, v: float, phase: float, lining := false) -> Vector3:
	var a := TAU * u
	var x := -sin(a)
	var toe := sqrt(1.0 - pow(maxf(1.0 - v / 0.145, 0.0), 2.0))
	var heel := exp(-pow((v - 0.543) / 0.107, 2.0))
	var bend := smoothstep(0.34, 0.73, v)
	var cuff := smoothstep(0.79, 0.855, v)
	var yaw := -0.23 + 0.61 * bend - 0.055 * cuff
	var centre := Vector3(0.014 - 0.052 * v + 0.13 * pow(maxf(v - 0.43, 0.0), 1.52),
		0, -0.084 + 0.214 * v)
	centre.z += smoothstep(0.90, 1.0, v) * (0.0017 * sin(2 * a + phase) + 0.0007 * cos(5 * a))
	var side := Vector3(cos(yaw), 0, -sin(yaw))
	var width := 0.0325 + 0.0028 * cos(11.5 * v + phase) - 0.0027 * cuff
	width += heel * (0.012 * maxf(-x, 0.0) - 0.007 * maxf(x, 0.0))
	var radius := lerpf(0.004, width, toe)
	var height := 0.0144 + 0.0038 * heel + 0.0061 * cuff
	var top := clampf((0.70 - cos(a)) / 1.70, 0, 1)
	var fold := sin(27.0 * v + 3.3 * x + phase) + 0.43 * cos(47.0 * v - 2.5 * x)
	var wrinkle := 0.0021 * fold + 0.0048 * heel * sin(49.0 * v - 1.2 * x + phase) * maxf(0.0, x)
	var y := lerpf(0.0046 - 0.0005 * cos(a), (height + wrinkle) * top, toe)
	y += toe * (0.00056 * (1.0 + cos(v * 30.0 + 1.2 * x + phase)) + 0.00165 * cuff * x * top)
	if lining:
		radius -= 0.0032
		y += 0.0031 * (1.0 - top * 2.0)
		# Let the two sides touch at the crease beyond the rib.
		y = lerpf(0.008, y, smoothstep(0.738, 0.82, v))
	return centre + side * radius * x + Vector3.UP * y


static func _sock(k: Kit, c: Color, o: Dictionary) -> void:
	var fabric := _homespun(2)
	var hand := -1.0 if o.get("side", "left") == "right" else 1.0
	var phase := 0.58 * hand + c.g * 3.2
	var frame := k.frame
	var turn := -PI * 0.5 if o.get("size") is Vector3 and o.size.x > o.size.z else 0.0
	# The short laundry-top instance is laid crosswise before fitting.
	var facing := Basis(Vector3.UP, turn) * Basis.from_scale(Vector3(hand, 1, 1))
	k.frame = frame * Transform3D(facing, Vector3.ZERO)
	# Bunch the first rows at the tight toe radius without adding rings.
	var outer := func(u: float, v: float) -> Vector3:
		var along := v * (1.0 - pow(maxf(0, 1.0 - v / 0.20), 2))
		return _sock_point(u, along, phase)
	k.tint = c
	k._grid(20, 30, outer, k.frame, fabric, Vector2.ZERO, Vector2.ONE, false)
	# Close the toe on the matching flattened ellipse.
	var toe := Kit.put(0.014, 0.0046, -0.084, rad_to_deg(-0.23), -90)
	var cap := toe * Transform3D(Basis.from_scale(Vector3(1, 1, 0.125)), Vector3.ZERO)
	var buf: Kit.Buf = k._bufs[fabric]
	var first := buf.uv.size()
	k.lathe([[0.004, 0], [0, 0.00028]], cap, fabric, 0, 20)
	for i in range(first, buf.uv.size()):
		buf.uv[i] = Vector2(0.5 + 0.02 * sin(TAU * (i - first) / 20.0), 0)
	var inside := func(u: float, v: float) -> Vector3: return _sock_point(u, 1.0 - 0.262 * v, phase, true)
	var lip := func(u: float, v: float) -> Vector3:
		var p: Vector3 = outer.call(u, 1.0)
		return p.lerp(inside.call(u, 0.0), v) + Vector3(0.0006, 0, 0.0017) * sin(PI * v)
	k._grid(20, 3, lip, k.frame, fabric, Vector2(0, 1), Vector2(1, -0.009), false)
	first = buf.v.size()
	k._grid(20, 5, inside, k.frame, fabric, Vector2(0, 0.991), Vector2(1, -0.262), false)
	for i in range(first, buf.v.size()):
		buf.c[i] = c.darkened(0.84 * (1.0 - smoothstep(0.729, 0.991, buf.uv[i].y)))
	k.frame = frame
	k.tint = Color.WHITE
	_cloth_fit(k, Vector3(-0.0429563, 0.00085214, -0.0868523), Vector3(0.0455642, 0.0257797, 0.135641))


## The lasts mirror the broad inner toe and the narrow waist, but the
## wear creases are different on the two slippers. The toe faces -Z.
static func _last(t: float, hand: float) -> Vector2:
	var mid := 0.0048 * exp(-pow((t - 0.073) / 0.14, 2.0)) - 0.0047 * smoothstep(0.28, 0.77, t)
	var width := 0.0468 - 0.0062 * smoothstep(0.26, 0.66, t)
	width += 0.0016 * exp(-pow((t - 0.82) / 0.115, 2.0))
	var end := maxf(maxf(0, 1.0 - t / 0.178), (t - 0.839) / 0.161)
	return Vector2(hand * mid, width * sqrt(maxf(0, 1.0 - end * end)))


static func _upper_point(u: float, v: float, hand: float, inside: bool) -> Vector3:
	var a := PI * u
	var x := -cos(a)
	var arch := pow(maxf(0, sin(a)), 0.81)
	# Begin on the curved toe welt. The lining starts inside that edge.
	var toe := 0.178 * (1.0 - sqrt(1.0 - 0.36 * x * x))
	var t := lerpf(toe, 0.515, v) + 0.086 * v * v * v * x * x + 0.015 * x * hand * v
	if inside: t += 0.024 * (1.0 - v) * (1.0 - v)
	var last := _last(t, hand)
	var h := 0.001 + 0.056 * pow(sin(1.52 * v), 0.53) + 0.0027 * v
	var fold := sin(15.0 * v + 2.1 * x + hand) + 0.44 * sin(28.0 * v - x * 3.2 + hand)
	h += 0.00215 * fold * sin(PI * v) + 0.0022 * sin(a * 2.0 + v + hand) * v
	var width := maxf(0.02808, last.y) - (0.0049 if inside else 0.0002)
	var y := 0.013 + (h - (0.0049 if inside else 0.0)) * arch
	return Vector3(last.x + x * width, y, 0.255 * (t - 0.5))


## A low rolled rim around the depressed footbed. One continuous mesh
## includes the side of the felt, the heel cup and its worn centre.
static func _footbed(k: Kit, rim: PackedVector3Array, plush: Material, wool: Color) -> void:
	# Relative radius, height, and inclination of the surface normal.
	var profile := [Vector3(0.97, 0.0107, -0.32), Vector3(0.989, 0.0144, 0.0),
		Vector3(0.978, 0.0185, 0.34), Vector3(0.932, 0.0218, 0.93), Vector3(0.86, 0.0224, 1.70),
		Vector3(0.77, 0.0213, 2.03), Vector3(0.63, 0.0195, 1.80), Vector3(0.38, 0.0189, PI * 0.5)]
	var n := rim.size()
	var v := PackedVector3Array()
	var normals := PackedVector3Array()
	var tangents := PackedVector4Array()
	var uv := PackedVector2Array()
	var tris := PackedVector3Array()
	for j in profile.size():
		var row: Vector3 = profile[j]
		for i in n:
			var p := rim[i]
			var edge := (rim[(i + 1) % n] - rim[i - 1]).normalized()
			var outward := Vector3(edge.z, 0, -edge.x)
			var normal := outward * cos(row.z) + Vector3.UP * sin(row.z)
			var q := p * row.x + Vector3.UP * row.y
			# Under the toe the plush is compressed between upper and sole.
			q.y = lerpf(minf(0.013, q.y), q.y, smoothstep(-0.124, -0.084, q.z))
			q.y += 0.0038 * smoothstep(0.030, 0.11, p.z) * exp(-pow((row.x - 0.90) / 0.12, 2.0))
			v.append(q)
			normals.append(normal)
			tangents.append(Vector4(edge.x, edge.y, edge.z, 1))
			uv.append(Vector2(q.x, q.z) + Vector2(outward.x, outward.z) * maxf(0, 0.020 - q.y))
			var a := n * j + i
			var b := n * j + (i + 1) % n
			if j < profile.size() - 1:
				tris.append(Vector3(a, b, b + n))
				tris.append(Vector3(a, b + n, a + n))
			else:
				tris.append(Vector3(a, b, n * profile.size()))
	v.append(Vector3(0, 0.0189, 0))
	normals.append(Vector3.UP)
	tangents.append(Vector4(1, 0, 0, 1))
	uv.append(Vector2.ZERO)
	k.tint = wool
	k.raw(plush, k.frame, v, normals, tangents, uv, tris)


static func _slipper(k: Kit, c: Color, o: Dictionary) -> void:
	var hand := 1.0 if o.get("side", "left") == "left" else -1.0
	var plush := _homespun(1)
	var upper := _homespun(0)
	var wool := Color("e1d3ba").lerp(c, 0.14)
	var outline := []
	var rim := PackedVector3Array()
	var welt := []
	for i in 44:
		var a := TAU * i / 44.0
		var t := 0.5 - 0.5 * cos(a)
		var last := _last(t, hand)
		var x := last.x + last.y * (1.0 if i < 22 else -1.0)
		var z := 0.255 * (t - 0.5)
		outline.append(Vector2(x, -z))
		rim.append(Vector3(x, 0, z))
		welt.append(Vector3(x, 0.0131 + 0.00035 * sin(3 * a + hand), z))
	welt.append(welt[0])
	var rubber := _finish(k, &"rubber", Color("392e28").lerp(c, 0.12))
	k.extrude(outline, 0.0115, Kit.put(0, 0.00655, 0, 0, -90), rubber, 0.0021)
	# Flat ridges support the sole. Leave the ends and the arch clear.
	for t: float in [0.092, 0.15, 0.208, 0.266, 0.324, 0.382, 0.715, 0.78, 0.845, 0.91]:
		var last := _last(t, hand)
		k.box(Vector3(last.y * 1.59, 0.00115, 0.0086), Kit.put(last.x, 0.000575, (t - 0.5) * 0.255, hand * 4), rubber, 0)
	_footbed(k, rim, plush, wool)
	k.tint = c.lightened(0.21)
	k.tube(welt, 0.00172, Kit.HERE, plush, false, 0, 6)
	# The upper disappears into the fleece at the toe. Its lining meets
	# the rolled binding while the space behind the instep stays hollow.
	var shell := func(u: float, v: float) -> Vector3: return _upper_point(u, v, hand, false)
	var lining := func(u: float, v: float) -> Vector3: return _upper_point(u, v, hand, true)
	k.tint = c
	k._grid(18, 16, shell, k.frame, upper, Vector2.ZERO, Vector2.ONE, false)
	k.tint = wool.darkened(0.16)
	k._grid(16, 12, lining, k.frame, plush, Vector2.ZERO, Vector2(0.15, 0.13), true)
	var cord := []
	var widths := []
	for i in 25:
		var u := i / 24.0
		var p: Vector3 = shell.call(u, 1.0)
		p = p.lerp(lining.call(u, 1.0), 0.50)
		p.y += 0.0024 * pow(absf(2.0 * u - 1), 7.0)
		cord.append(p)
		widths.append(0.0052 + 0.00041 * sin(17.0 * u + hand))
	k.tint = wool
	k.tube(cord, widths, Kit.HERE, plush, false, 1, 10)
	k.tint = Color.WHITE
	_cloth_fit(k, Vector3(-0.04986234, 0, -0.1275), Vector3(0.04986234, 0.07688094, 0.1275))
