class_name Shell
extends RefCounted
## Walls, floors, ceilings, skirting, crown moulding, door and window casings, all from the numbers in Plan.
## A room is a ring of corners with the room on the right hand side of the walk. Every edge of the ring is one wall face, seen from inside.

const HALF := Plan.INNER * 0.5
const ARCH_R := 0.22             ## round corners of the open passages
const LIP := 0.011               ## round edge of plaster corners
const CASING := 0.088            ## width of the wooden frame around doors and windows
const SKIRT := [
	[0.0, 0.0], [0.0165, 0.0], [0.0165, 0.077], [0.015, 0.081], [0.011, 0.083],
	[0.011, 0.087], [0.016, 0.089], [0.016, 0.094], [0.010, 0.102], [0.009, 0.109],
	[0.012, 0.113], [0.012, 0.119], [0.008, 0.124], [0.0, 0.124]
]
const SHOE := [
	[0.016, -0.001], [0.030, -0.001], [0.030, 0.002], [0.032, 0.0035], [0.031, 0.008],
	[0.028, 0.013], [0.023, 0.0165], [0.019, 0.0175], [0.016, 0.0175]
]
const PLINTH := [
	[-0.002, -0.002], [0.032, -0.002], [0.034, 0.004], [0.034, 0.013], [0.032, 0.017],
	[0.028, 0.021], [0.027, 0.025], [0.027, 0.120], [0.025, 0.124], [0.025, 0.128],
	[0.029, 0.132], [0.031, 0.136], [0.031, 0.140], [0.029, 0.143], [0.029, 0.147],
	[0.026, 0.150], [-0.002, 0.150]
]
const DADO := [
	[0.0, 0.117], [0.001, 0.117], [0.001, 0.808], [0.009, 0.808], [0.011, 0.814],
	[0.009, 0.819], [0.009, 0.848], [0.013, 0.857], [0.013, 0.864], [0.009, 0.868],
	[0.014, 0.873], [0.014, 0.882], [0.011, 0.886], [0.0, 0.886]
]
const PANEL_BEAD := [
	[0.023, 0.0], [0.023, 0.008], [0.021, 0.011], [0.016, 0.011], [0.014, 0.009],
	[0.009, 0.010], [0.005, 0.014], [0.001, 0.012], [0.0, 0.0]
]
# A pitched lower bevel keeps the bright underside visible as a continuous
# edge at shelf height. The flat return used to break into dashes.
const CROWN := [[-0.001, -0.0785], [0.007, -0.073], [0.009, -0.066], [0.018, -0.058], [0.031, -0.038], [0.050, -0.020], [0.058, -0.012], [0.070, -0.009], [0.070, 0.0]]
const FRAME := [[CASING, 0.0], [CASING, 0.020], [CASING - 0.012, 0.022], [CASING - 0.020, 0.0165], [0.022, 0.0135], [0.014, 0.016], [0.006, 0.0135], [0.004, 0.0]]
# Backband, ogee and a narrow bead on the inner edge of the door trim.
const DOOR_FRAME := [
	[CASING, -0.002], [CASING, 0.019], [0.085, 0.022], [0.077, 0.022], [0.074, 0.020],
	[0.074, 0.017], [0.071, 0.017], [0.068, 0.019], [0.065, 0.018], [0.062, 0.015],
	[0.057, 0.0135], [0.024, 0.012], [0.020, 0.013], [0.018, 0.015], [0.015, 0.016],
	[0.011, 0.014], [0.010, 0.0115], [0.006, 0.0115], [0.004, 0.009], [0.004, -0.002]
]

var root: Node3D
var spaces := {}                 ## name -> PackedVector2Array of corners (x, z)


func build(parent: Node3D) -> void:
	root = parent
	_find_spaces()
	for s: StringName in spaces: _space(s)
	_passages()
	_outside()
	_solids()


## Corners of every room at the face of its walls. Hall and entry are one space without a wall between them.
func _find_spaces() -> void:
	for r: StringName in Plan.ROOMS:
		if r == &"hall" or r == &"entry": continue
		var q := inner_rect(r)
		spaces[r] = PackedVector2Array([q.position, Vector2(q.end.x, q.position.y), q.end, Vector2(q.position.x, q.end.y)])
	var h := inner_rect(&"hall")
	var e: Rect2 = Plan.ROOMS[&"entry"]
	var w := e.position.x + HALF
	var o := e.end.x - HALF
	spaces[&"hall"] = PackedVector2Array([h.position, Vector2(h.end.x, h.position.y), h.end, Vector2(o, h.end.y), Vector2(o, e.end.y), Vector2(w, e.end.y), Vector2(w, h.end.y), Vector2(h.position.x, h.end.y)])


## The free space of a room between its wall faces.
static func inner_rect(room: StringName) -> Rect2:
	var r: Rect2 = Plan.ROOMS[room]
	var b := Plan.BOUNDS
	var l := 0.0 if is_equal_approx(r.position.x, b.position.x) else HALF
	var t := 0.0 if is_equal_approx(r.position.y, b.position.y) else HALF
	var rr := 0.0 if is_equal_approx(r.end.x, b.end.x) else HALF
	var bb := 0.0 if is_equal_approx(r.end.y, b.end.y) else HALF
	return Rect2(r.position.x + l, r.position.y + t, r.size.x - l - rr, r.size.y - t - bb)


## Openings in the wall face from a to b: [start, end, opening, name], sorted, in metres from a.
static func holes(a: Vector2, b: Vector2) -> Array:
	var along_x := absf(b.x - a.x) > absf(b.y - a.y)
	var line := a.y if along_x else a.x
	var from := a.x if along_x else a.y
	var dir := signf((b.x - a.x) if along_x else (b.y - a.y))
	var length := a.distance_to(b)
	var out := []
	for n: StringName in Plan.OPENINGS:
		var o: Dictionary = Plan.OPENINGS[n]
		if (o.run == "x") != along_x or absf(o.at - line) > HALF + 0.01: continue
		var s := (float(o.from) - from) * dir
		var e := (float(o.to) - from) * dir
		if maxf(s, e) < 0.0 or minf(s, e) > length: continue
		out.append([minf(s, e), maxf(s, e), o, n])
	out.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	return out


func _space(name: StringName) -> void:
	var ring: PackedVector2Array = spaces[name]
	var k := Kit.new()
	k.shift = false
	var paint := Mats.of("plaster", Plan.PAINT[name])
	var white := Mats.of("painted_wood")
	var m := ring.size()
	var floor_mat := Mats.of(Plan.FLOORS.get(name, &"oak_floor"))
	_flat(k, name, 0.0, floor_mat, true)
	_flat(k, name, Plan.CEIL, Mats.of("plaster", Color(0.965, 0.96, 0.945)), false)
	var path: Array = []                      # skirting: runs of points between the doors
	var runs: Array = []
	var returns := {}                         # cut ends exposed at an open arch
	for i in m:
		var a := ring[i]
		var b := ring[(i + 1) % m]
		var hs := holes(a, b)
		var before := _turn(ring, i)          # -1 corner of the room, +1 corner that sticks out
		var after := _turn(ring, i + 1)
		_face(k, a, b, hs, paint, LIP if before > 0 else 0.0, LIP if after > 0 else 0.0)
		if after > 0: _round_corner(k, b, (b - a).normalized(), (ring[(i + 2) % m] - b).normalized(), paint)
		var d := (b - a).normalized()
		if path.is_empty(): path.append(a)
		for h: Array in hs:
			if h[2].sill > 0.0: continue
			var arch: bool = h[2].kind == "arch"
			var gap := LIP if arch else CASING - 0.004
			var left: Vector2 = a + d * (h[0] - gap)
			var right: Vector2 = a + d * (h[1] + gap)
			if arch:
				returns[left] = true
				returns[right] = true
			path.append(left)
			runs.append(path)
			path = [right]
		path.append(b)
	if not runs.is_empty():                   # the last run goes on where the first one began
		path.pop_back()
		runs[0] = path + runs[0]
	else:
		path.pop_back()
		runs.append(path)
	for r: Array in runs:
		var pts := []
		for p: Vector2 in r: pts.append(Vector3(p.x, 0.0, p.y))
		if pts.size() == 2 and pts[0].distance_to(pts[1]) < 0.01: continue
		var closed := r.size() == m and runs.size() == 1
		var rail := _returned(pts, returns.has(r[0]), returns.has(r[-1]))
		k.trim(SKIRT, rail, Vector3.UP, white, closed)
		var shoe: Kit.Buf = k._bufs[white]
		var start := shoe.c.size()
		k.trim(SHOE, rail, Vector3.UP, white, closed, 0.00065)
		_foot_paint(shoe, start)
		if name == &"hall": _panelling(k, pts, rail, white)
	var top := []
	for p in ring: top.append(Vector3(p.x, Plan.CEIL, p.y))
	k.trim(CROWN, top, Vector3.UP, white, true)
	var node := k.build(root, "Shell_" + name)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # thick boxes throw the shadow instead (_solids), so no light can slip through a corner


## At an arch the mouldings turn back into the plaster. The longest
## projection is the shoe, so its mitre just reaches the rounded corner.
static func _returned(pts: Array, first: bool, last: bool) -> Array:
	if not first and not last: return pts
	var rail := pts.duplicate()
	if first:
		var d := (pts[1] as Vector3).direction_to(pts[0])
		rail[0] -= d * 0.032
		rail.push_front(rail[0] + d.cross(Vector3.UP) * 0.002)
	if last:
		var d := (pts[-2] as Vector3).direction_to(pts[-1])
		rail[-1] -= d * 0.032
		rail.append(rail[-1] - d.cross(Vector3.UP) * 0.002)
	return rail


## The slight dirt line on the turned-under rim fades out by the crown
## of the shoe. It stays on the one painted-wood surface.
static func _foot_paint(buf: Kit.Buf, start: int) -> void:
	for j in range(start, buf.c.size()):
		buf.c[j] *= Color("a29685").lerp(Color.WHITE, smoothstep(-0.002, 0.009, buf.v[j].y))


## The hall and entry share one painted dado. The rail returns at each
## opening and stays within the 15 mm gap behind the coat rack and console.
static func _panelling(k: Kit, pts: Array, rail: Array, white: Material) -> void:
	k.tint = Color("c0cabc")
	k.trim(DADO, rail, Vector3.UP, white)
	k.tint = Color("d2d9ca")
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var length := a.distance_to(b)
		if length < 0.32: continue
		var along := (b - a) / length
		var normal := along.cross(Vector3.UP)
		# The open chest lid folds almost flat against the wall. Leave the
		# backing smooth there and distribute the fields on either side.
		var chest := HallParts.CHEST.origin - a
		var spans := [Vector2(0.0, length)]
		var x := chest.dot(along)
		if absf(chest.dot(normal)) < 0.03 and x > 0.38 and x < length - 0.38:
			spans = [Vector2(0.0, x - 0.38), Vector2(x + 0.38, length)]
		# Centre the socket by the umbrella stand in the flat stile between
		# two fields. The panels either side keep their original height.
		for socket: Array in Plan.SOCKETS:
			var off: Vector3 = socket[0] - a
			if absf(off.dot(normal)) > 0.002: continue
			var at := off.dot(along)
			for j in spans.size():
				var room: Vector2 = spans[j]
				if at < room.x + 0.32 or at > room.y - 0.32: continue
				spans[j] = Vector2(room.x, at)
				spans.insert(j + 1, Vector2(at, room.y))
				break
		for span: Vector2 in spans:
			var run := span.y - span.x
			if run < 0.32: continue
			var count := maxi(1, roundi(run / 0.57))
			for j in count:
				var left := a + along * (span.x + run * j / count + 0.067)
				var right := a + along * (span.x + run * (j + 1) / count - 0.067)
				var low := Vector3.UP * 0.198
				var high := Vector3.UP * 0.738
				k.trim(PANEL_BEAD, [right + low, right + high, left + high, left + low], normal, white, true, 0.0)
	k.tint = Color.WHITE


static func _turn(ring: PackedVector2Array, i: int) -> float:
	var m := ring.size()
	var a := ring[(i - 1 + m) % m]
	var b := ring[i % m]
	var c := ring[(i + 1) % m]
	return -signf((b - a).cross(c - b))       # y goes south, so a right turn (room corner) has a positive cross product


## One wall face with its holes, as a grid of fields that share all corners. Seen from the room, s runs from left to right.
func _face(k: Kit, a: Vector2, b: Vector2, hs: Array, mat: Material, cut_a: float, cut_b: float, bottom := 0.0) -> void:
	var d := (b - a).normalized()
	var length := a.distance_to(b)
	var xs := [cut_a, length - cut_b]
	var ys := [bottom, Plan.CEIL]
	var cuts := []                            # [s0, s1, y0, y1, round]
	for h: Array in hs:
		var arch: bool = h[2].kind == "arch"
		var grow := LIP if arch else 0.0
		var c := [h[0] - grow, h[1] + grow, h[2].sill, h[2].head + grow, arch]
		cuts.append(c)
		xs.append_array([c[0], c[1]])
		ys.append_array([c[2], c[3]])
		if arch:
			xs.append_array([c[0] + ARCH_R + LIP, c[1] - ARCH_R - LIP])
			ys.append(c[3] - ARCH_R - LIP)
	xs = _unique(xs)
	ys = _unique(ys)
	var nrm := Vector3(-d.y, 0.0, d.x)        # to the right of the walk
	var at := func(s: float, y: float) -> Vector3: return Vector3(a.x + d.x * s, y, a.y + d.y * s)
	var v := PackedVector3Array()
	var tri := PackedVector3Array()
	var w := xs.size()
	for y: float in ys: for x: float in xs: v.append(at.call(x, y))
	for j in ys.size() - 1: for i in w - 1:
		var mid := Vector2((xs[i] + xs[i + 1]) * 0.5, (ys[j] + ys[j + 1]) * 0.5)
		var open := false
		for c: Array in cuts:
			if mid.x > c[0] and mid.x < c[1] and mid.y > c[2] and mid.y < c[3]: open = true
		if open: continue
		var q := j * w + i                    # lower left
		tri.append(Vector3(q + w, q + w + 1, q + 1))
		tri.append(Vector3(q + w, q + 1, q))
	for c: Array in cuts:                     # the plaster above the round corners of a passage
		if not c[4]: continue
		var r := ARCH_R + LIP
		for side in 2:
			var cx: float = c[0] + r if side == 0 else c[1] - r
			var base := v.size()
			v.append(at.call(c[0] if side == 0 else c[1], c[3]))
			for i in 13:
				var t := PI * 0.5 * i / 12.0
				v.append(at.call(cx - r * cos(t) if side == 0 else cx + r * cos(t), c[3] - r + r * sin(t)))
			for i in 12:
				if side == 0: tri.append(Vector3(base, base + i + 2, base + i + 1))
				else: tri.append(Vector3(base, base + i + 1, base + i + 2))
	var n := PackedVector3Array()
	n.resize(v.size())
	n.fill(nrm)
	var t4 := PackedVector4Array()
	t4.resize(v.size())
	t4.fill(Vector4(d.x, 0.0, d.y, 1.0))
	var uv := PackedVector2Array()
	var u0 := a.x * 0.7 + a.y * 1.3
	for p in v: uv.append(Vector2((p.x - a.x) * d.x + (p.z - a.y) * d.y + u0, -p.y))
	k.raw(mat, Kit.HERE, v, n, t4, uv, tri)


static func _unique(list: Array) -> Array:
	list.sort()
	var out := []
	for x: float in list:
		if out.is_empty() or x - out[-1] > 1e-4: out.append(x)
	return out


## A plaster corner that sticks out into the room, with a rounded edge.
func _round_corner(k: Kit, p: Vector2, d0: Vector2, d1: Vector2, mat: Material) -> void:
	var c := p - d0 * LIP + d1 * LIP          # middle of the rounding
	var f := func(u: float, w: float) -> Vector3:
		var t := u * PI * 0.5
		var o := (-d1 * cos(t) + d0 * sin(t)) * LIP
		return Vector3(c.x + o.x, (1.0 - w) * Plan.CEIL, c.y + o.y)
	k.sheet(4, 1, f, Kit.HERE, mat, Vector2(LIP * 1.6, Plan.CEIL))


## Floor or ceiling of a space.
func _flat(k: Kit, name: StringName, y: float, mat: Material, up: bool) -> void:
	var rects: Array[Rect2] = []
	if name == &"hall":
		var h := inner_rect(&"hall")
		var ring: PackedVector2Array = spaces[name]
		var w := ring[5].x
		var o := ring[4].x
		var z := h.end.y
		rects = [Rect2(h.position.x, h.position.y, w - h.position.x, h.size.y), Rect2(w, h.position.y, o - w, h.size.y), Rect2(o, h.position.y, h.end.x - o, h.size.y), Rect2(w, z, o - w, ring[4].y - z)]
	else: rects = [inner_rect(name)]
	for r in rects: _plate(k, r, y, mat, up)


static func _plate(k: Kit, r: Rect2, y: float, mat: Material, up: bool) -> void:
	var a := Vector3(r.position.x, y, r.position.y)
	var b := Vector3(r.end.x, y, r.position.y)
	var c := Vector3(r.end.x, y, r.end.y)
	var d := Vector3(r.position.x, y, r.end.y)
	if up: k.quad(a, b, c, d, mat, Vector2(a.x, a.z) + Vector2(20.0, 20.0))
	else: k.quad(d, c, b, a, mat, Vector2(d.x, -d.z) + Vector2(20.0, 20.0))


# =====================================================================  passages, casings
func _passages() -> void:
	var k := Kit.new()
	var shade := Kit.new() if Kit.keep else null
	var white := Mats.of("painted_wood")
	for name: StringName in Plan.OPENINGS:
		var o: Dictionary = Plan.OPENINGS[name]
		var outer := is_outer(o)
		var f := frame(o)
		match o.kind:
			"arch":
				_reveal(k, o, f, shade)
				_threshold(k, o, f, shade)
			"door", "front":
				_jamb(k, o, f, white, shade)
				casing(k, f, width(o), 0.0, o.head, HALF if not outer else 0.0, white)
				if not outer: casing(k, f * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO), width(o), 0.0, o.head, HALF, white)
				_threshold(k, o, f, shade)
	var casing_node := k.build(root, "Casings")
	if shade: casing_node.set_meta(&"kit", shade)


static func is_outer(o: Dictionary) -> bool:
	return absf(o.at) > 4.99 if o.run == "x" else absf(o.at) > 6.59


## A frame in the middle of the opening on the floor, on the line of the wall. x runs along the wall to the right, z points out of the wall:
## for outer walls into the house, for inner walls to the south or to the east.
static func frame(o: Dictionary) -> Transform3D:
	var mid := (float(o.from) + float(o.to)) * 0.5
	var z := Vector3.ZERO
	if o.run == "x": z = Vector3(0, 0, -1.0 if o.at > 4.99 else 1.0)
	else: z = Vector3(-1.0 if o.at > 6.59 else 1.0, 0, 0)
	return Transform3D(Basis(Vector3.UP.cross(z), Vector3.UP, z), Vector3(mid, 0, o.at) if o.run == "x" else Vector3(o.at, 0, mid))


static func width(o: Dictionary) -> float:
	return float(o.to) - float(o.from)


## Plaster inside of a round passage: up on one side, over the top, down on the other, with soft edges on both faces of the wall.
func _reveal(k: Kit, o: Dictionary, f: Transform3D, shade: Kit) -> void:
	var w := width(o) * 0.5
	var pts := []                              # [point, normal into the opening]
	pts.append([Vector2(w, 0.0), Vector2(-1, 0)])
	for i in 13:
		var t := PI * 0.5 * i / 12.0
		pts.append([Vector2(w - ARCH_R + ARCH_R * cos(t), o.head - ARCH_R + ARCH_R * sin(t)), Vector2(-cos(t), -sin(t))])
	for i in 13:
		var t := PI * 0.5 * (1.0 + i / 12.0)
		pts.append([Vector2(-w + ARCH_R + ARCH_R * cos(t), o.head - ARCH_R + ARCH_R * sin(t)), Vector2(-cos(t), -sin(t))])
	pts.append([Vector2(-w, 0.0), Vector2(1, 0)])
	var prof := []                             # [distance into the wall, depth, normal in, normal along the depth]
	for i in 5:
		var t := PI * 0.5 * i / 4.0
		prof.append([LIP * (1.0 - sin(t)), HALF - LIP * (1.0 - cos(t)), sin(t), cos(t)])
	for i in 5:
		var t := PI * 0.5 * i / 4.0
		prof.append([LIP * (1.0 - cos(t)), -HALF + LIP * (1.0 - sin(t)), cos(t), -sin(t)])
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var t4 := PackedVector4Array()
	var uv := PackedVector2Array()
	var tri := PackedVector3Array()
	var run := 0.0
	for j in pts.size():
		var p: Vector2 = pts[j][0]
		var q: Vector2 = pts[j][1]
		if j > 0: run += p.distance_to(pts[j - 1][0])
		var td := f.basis * Vector3(q.y, -q.x, 0.0)          # along the way: up, over the top, down
		for i in prof.size():
			var c: Array = prof[i]
			v.append(Vector3(p.x - q.x * c[0], p.y - q.y * c[0], c[1]))
			n.append(Vector3(q.x * c[2], q.y * c[2], c[3]))
			uv.append(Vector2(run, c[1]))
			t4.append(Vector4(td.x, td.y, td.z, 1.0))
	var c := prof.size()
	for j in pts.size() - 1: for i in c - 1:
		var a := j * c + i                    # seen from inside the passage, on its right side: front edge right, back edge left, next row above
		tri.append(Vector3(a + c + 1, a + c, a))
		tri.append(Vector3(a + c + 1, a, a + 1))
	var room := Plan.room_at(f * Vector3(0, 0, 0.3))
	var plaster := Mats.of("plaster", Plan.PAINT[room])
	k.raw(plaster, f, v, n, t4, uv, tri)
	if shade:
		# Follow the full arch. A single chamfer on either side is enough
		# for casting shadows at the rounded lip.
		var edge := []
		for pair: Array in pts:
			var p: Vector2 = pair[0]
			edge.append(f * Vector3(p.x, p.y, 0))
		shade.trim([[LIP, HALF], [0.0, HALF - LIP], [0.0, LIP - HALF], [LIP, -HALF]],
				edge, f.basis.z, plaster, false, 0.0)


## The saddle reaches under both rounded plaster returns. Between equal
## floors the planks simply continue with the same world-space grain.
func _threshold(k: Kit, o: Dictionary, f: Transform3D, shade: Kit) -> void:
	var a: StringName = Plan.FLOORS.get(Plan.room_at(f * Vector3(0, 0, 0.3)), &"oak_floor")
	var b: StringName = Plan.FLOORS.get(Plan.room_at(f * Vector3(0, 0, -0.3)), &"oak_floor")
	var w := width(o) + (2.0 * LIP if o.kind == "arch" else 0.0)
	var x := w * 0.5
	var line := [f * Vector3(-x, 0, 0), f * Vector3(x, 0, 0)]
	var brass := Mats.of("brass", Color(0.94, 0.90, 0.84))
	if is_outer(o):
		# Solid oak below the weather bar. Fall away from the door on the
		# garden side and turn the brass over the exposed inside edge.
		k.trim([[0.0, -0.004], [0.0, 0.014], [-0.005, 0.018], [-0.099, 0.018],
				[-0.115, 0.016], [-0.293, 0.010], [-0.300, 0.005], [-0.300, -0.004]],
				line, Vector3.UP, "oak", false, 0.0014)
		k.tint = Color("c9b796")
		k.trim([[-0.001, 0.002], [0.002, 0.002], [0.002, 0.014], [-0.002, 0.0175], [-0.005, 0.0175]],
				[f * Vector3(0.026 - x, 0, 0), f * Vector3(x - 0.026, 0, 0)], Vector3.UP, brass, false, 0.0006)
		for j in 4:
			_screw(k, f * Kit.put((j / 3.0 - 0.5) * (w - 0.19), 0.008, 0.002, 0, 0, 21 * j - 8), brass)
		if shade: shade.box(Vector3(w, 0.018, 0.30), f * Kit.put(0, 0.008, -0.15), "oak", 0.0)
		return
	if a == b:
		var k2 := Kit.new()
		k2.shift = false
		var c0 := f * Vector3(-x, 0, -HALF)
		var c1 := f * Vector3(x, 0, HALF)
		var r := Rect2(minf(c0.x, c1.x), minf(c0.z, c1.z), absf(c1.x - c0.x), absf(c1.z - c0.z))
		_plate(k2, r, 0.0, Mats.of(a), true)
		k2.build(root, "Sill").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return
	# Soft rolled edges, a narrow quirk on each shoulder and a worn
	# middle. Even the screw heads sit below the original 10 mm crown.
	var oak := Mats.of("oak")
	var start: int = k._bufs[oak].c.size() if k._bufs.has(oak) else 0
	k.trim([[0.080, -0.002], [0.079, 0.002], [0.070, 0.006], [0.061, 0.008],
			[0.057, 0.008], [0.055, 0.007], [0.052, 0.009], [0.032, 0.009],
			[0.023, 0.010], [-0.023, 0.010], [-0.032, 0.009], [-0.052, 0.009],
			[-0.055, 0.007], [-0.057, 0.008], [-0.061, 0.008], [-0.070, 0.006],
			[-0.079, 0.002], [-0.080, -0.002]], line, Vector3.UP, oak, false, 0.00065)
	var strip: Kit.Buf = k._bufs[oak]
	for j in range(start, strip.c.size()):
		var z := absf((strip.v[j] - f.origin).dot(f.basis.z))
		var worn := Color.WHITE.lerp(Color("e1c9b2"), smoothstep(0.027, 0.075, z))
		strip.c[j] = Color("977962").lerp(worn, smoothstep(0.0, 0.002, absf(z - 0.055)))
	var count := maxi(2, ceili(w / 0.58))
	for j in count:
		var u := lerpf(0.11 - x, x - 0.11, j / float(count - 1))
		for s: float in [-1.0, 1.0]:
			_screw(k, f * Kit.put(u, 0.009, 0.042 * s, 0, -90, 33 * s + 31 * j), brass)
	if shade: shade.box(Vector3(w, 0.010, 0.13), f * Kit.put(0, 0.004, 0), oak, 0.0)


## Slotted countersunk brass head. The slot is on the flat centre.
static func _screw(k: Kit, at: Transform3D, brass: Material) -> void:
	k.tint = Color("d8c7ad")
	k.lathe([[0.004, -0.0004], [0.0033, 0.00055], [0.0, 0.00055]],
			at * Kit.put(0, 0, 0, 0, 90), brass, 0.0, 8)
	k.tint = Color("503b2a")
	k.quad(at * Vector3(-0.003, 0.0005, 0.00075), at * Vector3(0.003, 0.0005, 0.00075),
			at * Vector3(0.003, -0.0005, 0.00075), at * Vector3(-0.003, -0.0005, 0.00075), brass)
	k.tint = Color.WHITE


## Each lining turns the two head corners continuously. Extend both edges
## 8 mm behind the painted casing so the plaster cut cannot show sky
## through the rounded edge of a board.
func _jamb(k: Kit, o: Dictionary, f: Transform3D, mat: Material, shade: Kit) -> void:
	var x := width(o) * 0.5
	var outer := is_outer(o)
	var half := Plan.OUTER * 0.5 if outer else HALF
	var z := -half if outer else 0.0
	var h: float = o.head
	var path := [f * Vector3(x, 0, z), f * Vector3(x, h, z), f * Vector3(-x, h, z), f * Vector3(-x, 0, z)]
	var edge := half + 0.0015
	k.trim([[0.008, 0.0], [0.008, edge], [-0.023, edge], [-0.026, edge - 0.003],
			[-0.026, 0.003 - edge], [-0.023, -edge], [0.008, -edge], [0.008, -0.005]],
			path, f.basis.z, mat, false, 0.001)
	# The stop is 12 mm proud of the 26 mm lining on the far side of
	# the leaf. The door still swings about the original hinge line.
	var side := 1.0 if outer or Plan.room_at(f * Vector3(0, 0, 0.3)) == o.into else -1.0
	var face := (0.0 if outer else HALF) * side
	var zs := face - side * 0.062
	for j in path.size(): path[j] += f.basis.z * (zs - z)
	k.tint = Color("f7f4ed")
	k.trim([[-0.024, 0.016], [-0.035, 0.016], [-0.038, 0.013], [-0.038, -0.013],
			[-0.035, -0.016], [-0.024, -0.016]], path, f.basis.z, mat, false, 0.0012)
	k.tint = Color.WHITE
	if outer:
		k.tint = Color("524a40")
		k.trim([[-0.027, 0.015], [-0.028, 0.0225], [-0.035, 0.0225], [-0.036, 0.015]],
				path, f.basis.z, mat, false, 0.00085)
		k.tint = Color.WHITE
	else:
		var end := Vector3(o.to, 0, o.at) if o.run == "x" else Vector3(o.at, 0, o.to)
		var latch := signf((end - f.origin).dot(f.basis.x)) * (1.0 if o.hinge == "from" else -1.0)
		_strike(k, f * Kit.put(latch * (x - 0.026), 0.963, face - side * 0.019, -90 * latch), latch * side)
	if shade:
		# Keep the exact clear opening in the shadow mesh. Leave off
		# paint beads, screws and the strike hidden against the lining.
		_shadow_u(shade, f, x, h, 0.026, z, half * 2.0, mat)
		_shadow_u(shade, f, x - 0.026, h - 0.026, 0.012, zs, 0.032, mat)
		for s: float in ([1.0] if outer else [-1.0, 1.0]):
			var wall := 0.0 if outer else HALF * s
			_shadow_u(shade, f, x + CASING, h + CASING, CASING - 0.004, wall + s * 0.009, 0.018, mat)
			for hand: float in [-1.0, 1.0]:
				shade.box(Vector3(0.090, 0.15, 0.028), f * Kit.put(hand * (x + 0.047), 0.075, wall + s * 0.014), mat, 0.0)


static func _shadow_u(k: Kit, f: Transform3D, x: float, h: float, thick: float, z: float, depth: float, mat: Material) -> void:
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(thick, h, depth), f * Kit.put(s * (x - thick * 0.5), h * 0.5, z), mat, 0.0)
	k.box(Vector3(2.0 * (x - thick), thick, depth), f * Kit.put(0, h - thick * 0.5, z), mat, 0.0)


## Match the lever spindle on the moving door. The turned lip curls
## around the leading edge of the jamb, away from the closed leaf.
static func _strike(k: Kit, at: Transform3D, hand: float) -> void:
	var brass := Mats.of("brass", Color(0.94, 0.90, 0.84))
	# Punch the slot through the face and return the brass into the
	# darker pocket. Both contours follow the same corner divisions.
	var rim := []
	var slot := []
	for p: Vector2 in Kit.round_rect(0.037, 0.089, 0.0045, 2):
		rim.append(at * Vector3(p.x, p.y, 0.00125))
	for p: Vector2 in Kit.round_rect(0.017, 0.029, 0.0025, 2):
		slot.append(at * Vector3(p.x, p.y, 0.00125))
	for j in rim.size():
		k.quad(rim[j], rim[j - 1], slot[j - 1], slot[j], brass)
	k.trim([[0.0005, -0.0015], [0.0005, -0.0005], [0.0, 0.0]], rim, at.basis.z, brass, true, 0.0)
	var along := at.basis.y * 0.019 * hand
	k.trim([[0.022, -0.001], [0.025, -0.004], [0.026, -0.003], [0.023, 0.0],
			[0.0195, 0.0013], [0.016, 0.0008]], [at.origin - along, at.origin + along],
			at.basis.z, brass, false, 0.0004)
	k.tint = Color("d6bf9f")
	k.trim([[0.0, 0.0], [-0.0012, -0.00045], [-0.0015, -0.00125]], slot, at.basis.z, brass, true, 0.0)
	k.tint = Color("604937")
	k.quad(at * Vector3(-0.009, 0.015, 0.00025), at * Vector3(0.009, 0.015, 0.00025),
			at * Vector3(0.009, -0.015, 0.00025), at * Vector3(-0.009, -0.015, 0.00025), brass)
	for s: float in [-1.0, 1.0]:
		_screw(k, at * Kit.put(0, s * 0.033, 0.00125, 0, 0, 17 * s - 9), brass)


## Moulded frame around an opening, on the face of the wall that looks along +z of f.
static func casing(k: Kit, f: Transform3D, w: float, sill: float, head: float, face: float, mat: Material) -> void:
	var x := w * 0.5
	var door := is_zero_approx(sill)
	if door:
		# Round the cut ends as well as the face of the plinth. The foot
		# sits below the finish floor and the architrave seats in its cap.
		sill = 0.149
		for s: float in [-1.0, 1.0]:
			var start: int = k._bufs[mat].c.size() if k._bufs.has(mat) else 0
			k.extrude(PLINTH, 0.090, f * Kit.put(s * (x + 0.047), 0, face, -90), mat, 0.0014)
			_foot_paint(k._bufs[mat], start)
	var pts := []
	for p: Vector2 in [Vector2(x, sill), Vector2(x, head), Vector2(-x, head), Vector2(-x, sill)]: pts.append(f * Vector3(p.x, p.y, face))
	if door: k.trim(DOOR_FRAME, pts, f.basis.z, mat, false, 0.00085)
	else: k.trim(FRAME, pts, f.basis.z, mat)


# =====================================================================  outside and solid boxes
## The brick front of the house with holes for windows, and the snow roof. Only seen through glass and from the porch.
func _outside() -> void:
	var b := Plan.BOUNDS.grow(Plan.OUTER)
	var k := Kit.new()
	k.shift = false
	var brick := Mats.of("brick", Color(0.93, 0.90, 0.88))
	var ring := [b.position, Vector2(b.position.x, b.end.y), b.end, Vector2(b.end.x, b.position.y)]       # the other way around: the garden is on the right
	for i in 4:
		var a: Vector2 = ring[i]
		var c: Vector2 = ring[(i + 1) % 4]
		var d := (c - a).normalized()
		var inward := Vector2(d.y, -d.x) * Plan.OUTER
		var hs := []
		for h: Array in holes(a + inward, c + inward): hs.append(h)
		# The garden is below the floor. Continue the same courses of
		# brick past the snowline, including below the door thresholds.
		_face(k, a, c, hs, brick, 0.0, 0.0, Garden.GROUND - 0.16)
	# round the holes: brick on the outer 10 cm, the window frame stands behind it
	for name: StringName in Plan.OPENINGS:
		var o: Dictionary = Plan.OPENINGS[name]
		if not is_outer(o): continue
		var f := frame(o)
		var w := width(o) * 0.5
		var z0 := -Plan.OUTER
		var z1 := -Plan.OUTER + 0.11
		var p := func(x: float, y: float, z: float) -> Vector3: return f * Vector3(x, y, z)
		k.quad(p.call(-w, o.head, z1), p.call(-w, o.head, z0), p.call(-w, o.sill, z0), p.call(-w, o.sill, z1), brick)
		k.quad(p.call(w, o.head, z0), p.call(w, o.head, z1), p.call(w, o.sill, z1), p.call(w, o.sill, z0), brick)
		k.quad(p.call(-w, o.head, z1), p.call(w, o.head, z1), p.call(w, o.head, z0), p.call(-w, o.head, z0), brick)
	k.build(root, "Bricks").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Thick boxes for walls, floor and ceiling: the cat stands on them, they throw the shadows, and the bounce light is made from them.
func _solids() -> void:
	var shade := Kit.new()
	var dark := StandardMaterial3D.new()
	var pull := 0.008                          # the shadow boxes stay a little inside the plaster
	for w: Dictionary in Plan.WALLS:
		for p: Array in wall_pieces(w):        # [from, to, bottom, top]
			var t := Plan.OUTER if w.outer else Plan.INNER
			var at: float = w.at + (signf(w.at) * t * 0.5 if w.outer else 0.0)
			var mid: float = (p[0] + p[1]) * 0.5
			var size := Vector3(p[1] - p[0], p[3] - p[2], t) if w.run == "x" else Vector3(t, p[3] - p[2], p[1] - p[0])
			var pos := Vector3(mid, (p[2] + p[3]) * 0.5, at) if w.run == "x" else Vector3(at, (p[2] + p[3]) * 0.5, mid)
			Kit.solid(root, size, pos, &"stone", null, World.L_WORLD)
			# bounce light: thin boxes, one per side and room, each in the colour of its room
			var nrm := Vector3(0, 0, 1) if w.run == "x" else Vector3(1, 0, 0)
			var cuts := [p[0], p[1]]
			for c: Dictionary in Plan.WALLS:
				if c.run != w.run and c.at > p[0] + 0.1 and c.at < p[1] - 0.1: cuts.append(c.at)
			cuts.sort()
			for i in cuts.size() - 1:
				for s: float in [-1.0, 1.0]:
					var half := size
					half[0 if w.run == "x" else 2] = cuts[i + 1] - cuts[i]
					half[2 if w.run == "x" else 0] = t * 0.5
					var here := pos + nrm * s * t * 0.25
					here[0 if w.run == "x" else 2] = (cuts[i] + cuts[i + 1]) * 0.5
					var room := Plan.room_at(Vector3(here.x, 0, here.z) + nrm * s * (t * 0.25 + 0.1))
					_gi(half, here, Mats.color("brick") if room == &"outside" else Mats.color("plaster", Plan.PAINT[room]), room)
			var shrink := Vector3(0.0, 0.0, pull * 2.0) if w.run == "x" else Vector3(pull * 2.0, 0.0, 0.0)
			shade.box(size - shrink, pos, dark, 0.0)
	for r: StringName in Plan.ROOMS:
		var m: StringName = Plan.FLOORS.get(r, &"oak_floor")
		# floors reach under the walls so there is no gap at the doors
		var full: Rect2 = (Plan.ROOMS[r] as Rect2)
		var body := Kit.solid(root, Vector3(full.size.x, 1.0, full.size.y), Vector3(full.get_center().x, -0.5, full.get_center().y), Mats.surf(m), null, World.L_WORLD)          # thick: a small ball that something heavy presses into a thin floor comes out below
		body.name = "Floor_" + r
		_gi(Vector3(full.size.x, 0.2, full.size.y), Vector3(full.get_center().x, -0.1, full.get_center().y), Mats.color(m), r)
		_gi(Vector3(full.size.x, 0.2, full.size.y), Vector3(full.get_center().x, Plan.CEIL + 0.1, full.get_center().y), Color(0.93, 0.925, 0.91), r)
	# the rooms end at the wall line. In the glass door and the front door a ball rolls farther, onto this
	Kit.solid(root, Vector3(13.8, 1.0, 10.6), Vector3(0, -0.503, 0), &"wood", null, World.L_WORLD).name = "Foundation"
	Kit.solid(root, Vector3(14.0, 0.3, 11.0), Vector3(0, Plan.CEIL + 0.15, 0), &"wood", null, World.L_WORLD).name = "Ceiling"
	shade.box(Vector3(13.8, 0.3, 10.6), Vector3(0, Plan.CEIL + 0.158, 0), dark, 0.0)
	shade.box(Vector3(13.8, 0.3, 10.6), Vector3(0, -0.158, 0), dark, 0.0)
	var n := shade.build(root, "Shade")
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY


func _gi(size: Vector3, at: Vector3, color: Color, room: StringName) -> void:
	var n := Node3D.new()
	n.name = "Bounce"
	n.position = at
	Kit.mark(n, &"stone", color, size)
	n.set_meta("room", room)
	root.add_child(n)


## The solid parts of a wall around its openings: [from, to, bottom, top]. Ends reach into the crossing walls.
static func wall_pieces(w: Dictionary) -> Array:
	var ext: float = Plan.OUTER if w.outer else HALF
	var a: float = w.from - ext
	var b: float = w.to + ext
	var list := []
	for n: StringName in Plan.OPENINGS:
		var o: Dictionary = Plan.OPENINGS[n]
		if o.run == w.run and is_equal_approx(o.at, w.at) and o.from >= w.from - 0.01 and o.to <= w.to + 0.01: list.append(o)
	list.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return p.from < q.from)
	var out := []
	var x := a
	for o: Dictionary in list:
		if o.from > x: out.append([x, o.from, 0.0, Plan.CEIL])
		out.append([o.from, o.to, o.head, Plan.CEIL])
		if o.sill > 0.0: out.append([o.from, o.to, 0.0, o.sill])
		x = o.to
	if b > x: out.append([x, b, 0.0, Plan.CEIL])
	return out
