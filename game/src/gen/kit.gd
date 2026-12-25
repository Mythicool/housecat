class_name Kit
extends RefCounted
## Builds furniture out of simple parts. Metres, +y up, things face -z. Every edge gets a small bevel, because real things have no perfect edges.
## A complete piece of furniture with a lamp (tests/t_still.gd builds exactly this one, and a sofa, a blanket, a rug, books, a mug and a plant):
##
##   static func night_stand(root: Node3D, at: Transform3D) -> void:
##       var k := Kit.new()
##       k.frame = at                                                                       # everything is built around this place
##       k.slab(Vector3(0.46, 0.024, 0.38), 0.02, Vector3(0, 0.50, 0), "oak")               # top with round corners
##       k.box(Vector3(0.40, 0.16, 0.32), Vector3(0, 0.41, 0), "oak")                       # body
##       k.box(Vector3(0.36, 0.12, 0.016), Vector3(0, 0.41, -0.163), "oak")                 # front of the drawer
##       k.sphere(0.012, Vector3(0, 0.41, -0.182), "brass")
##       for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:  # legs, thinner at the foot
##           k.tube([Vector3(c.x * 0.17, 0.34, c.y * 0.13), Vector3(c.x * 0.20, 0, c.y * 0.15)], [0.016, 0.010], Kit.HERE, "oak")
##       k.build(root, "NightStand")                                                        # one mesh, one surface per material
##       # What the cat stands on, how it sounds (surf), and which colour it throws back into the room (gi). Use some boxes instead of one big one where there is
##       # room below: then the cat fits under it and it gets dark there. Kit.put keeps the turn of `at`, a plain Vector3 would lose it.
##       Kit.solid(root, Vector3(0.46, 0.18, 0.38), at * Kit.put(0, 0.42, 0), &"wood", Mats.color("oak"))
##       # A lamp is a node of its own. Its shade and bulb use the glow materials of Fixtures, the light module lets them shine.
##       var lamp := Node3D.new()
##       lamp.transform = at * Kit.put(0.08, 0.512, 0.06)
##       root.add_child(lamp)
##       var l := Kit.new()
##       l.lathe([[0, 0], [0.05, 0], [0.052, 0.008], [0.012, 0.02], [0.009, 0.17], [0, 0.17]], Kit.HERE, "brass")   # profile [radius, height], from the bottom to the top
##       for shade: Array in [[[0.10, 0.15], [0.065, 0.29]], [[0.064, 0.29], [0.099, 0.15]]]: l.lathe(shade, Kit.HERE, Fixtures.shade_mat(Color(0.95, 0.89, 0.77)))   # outside, inside
##       l.build(lamp, "Lamp")
##       World.light.add_lamp(&"night_stand", lamp, Color(1.0, 0.88, 0.72), 0.45, 4.0, Vector3(0, 0.21, 0))         # colour, 1 = a 60 watt bulb, reach, place of the bulb
##       World.light.switch(&"night_stand", true)
##
## Furniture that is built in the boot steps 300 to 389 is found by the bounce light by itself. After building or adding `gi` boxes later: World.light.refresh().
## Boxes that move (doors, a pushed chair) or disappear are noticed without a call.
##
## at: Transform3D or just a Vector3. Kit.put(x, y, z, yaw) makes one with a turn in degrees. mat: a name for Mats.of or any Material.
## frame: all parts are placed inside this transform. Change it to build the same thing at another place.
## tint: colour of the next parts, multiplied with the material. Many colours (books!) then still are one draw call.
## Textures have their true size. The grain of wood follows the longest side of a part. Every part starts at another place of the texture.

const HERE := Transform3D.IDENTITY
const GOLDEN := Vector2(0.7548777, 0.5698403)

var frame := Transform3D.IDENTITY
var tint := Color.WHITE
var grain := -1                   ## axis of the grain for box and slab: 0 x, 1 y, 2 z, -1 the longest side
var shift := true                 ## false: textures start at the origin (tiles, bricks)
static var keep := false          ## while the rooms are built: a node remembers its kit, so that RoomShadows can put all shadows of a room into one mesh
var _bufs: Dictionary:            ## Material -> Buf
	get:
		if not _later.is_empty(): _work()
		return _done
var _done := {}
var _parts := 0

class Buf:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var t := PackedVector4Array()
	var uv := PackedVector2Array()
	var c := PackedColorArray()
	var tri := PackedVector3Array()    # three vertex numbers as floats: a Transform3D can shift them all at once, a script loop is ten times slower


## A transform from a place and turns in degrees.
static func put(x: float, y: float, z: float, yaw := 0.0, pitch := 0.0, roll := 0.0) -> Transform3D:
	return Transform3D(Basis.from_euler(Vector3(deg_to_rad(pitch), deg_to_rad(yaw), deg_to_rad(roll))), Vector3(x, y, z))


# =====================================================================  parts
## A box around its middle. bevel -1 = 3 mm or less for thin things, 0 = sharp.
func box(size: Vector3, at: Variant, mat: Variant, bevel := -1.0) -> void:
	if lazy and _wait(box, [size, at, mat, bevel]): return
	var b := clampf(0.003 if bevel < 0.0 else bevel, 0.0, minf(size.x, minf(size.y, size.z)) * (0.24 if bevel < 0.0 else 0.499))
	var xf := _xf(at)
	var g := grain if grain >= 0 else size.max_axis_index()
	var off := _offset()
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var t := PackedVector4Array()
	var uv := PackedVector2Array()
	var tri := PackedVector3Array()
	var h := size * 0.5
	var inner := h - Vector3(b, b, b)
	var cells := 1 if b == 0.0 else 3
	var k := cells + 1
	for f in 6:
		var axis := f >> 1
		var sgn := 1.0 if (f & 1) == 0 else -1.0
		# u runs along the grain when the grain lies in this face
		var au := g if g != axis else (2 if axis == 1 else (axis + 2) % 3)
		var av := 3 - axis - au
		var nn := Vector3.ZERO
		nn[axis] = sgn
		var ud := Vector3.ZERO
		ud[au] = 1.0
		var vd := ud.cross(nn)            # seen from the front: u to the right, v down
		var vs: float = vd[av]
		var tan := xf.basis * ud
		tan = tan.normalized()
		var base := v.size()
		for j in k:
			var tv := (-1.0 if j < k >> 1 else 1.0) * vs
			var ov := (j == 0 or j == k - 1) and b > 0.0
			for i in k:
				var su := -1.0 if i < k >> 1 else 1.0
				var ou := (i == 0 or i == k - 1) and b > 0.0
				var p := Vector3.ZERO
				p[axis] = sgn * inner[axis]
				p[au] = su * inner[au]
				p[av] = tv * inner[av]
				var q := nn
				if ou: q[au] = su
				if ov: q[av] = tv
				q = q.normalized()
				p += q * b
				v.append(p)
				n.append(q)
				uv.append(Vector2(p[au], p[av] * vs) + off)
		var ft := PackedVector4Array()
		ft.resize(k * k)
		ft.fill(Vector4(tan.x, tan.y, tan.z, 1.0))
		t.append_array(ft)
		for j in cells: for i in cells:
			var a := base + j * k + i
			tri.append(Vector3(a, a + 1, a + k + 1))
			tri.append(Vector3(a, a + k + 1, a + k))
	raw(mat, xf, v, n, t, uv, tri)


## Turned on a lathe: points [radius, height] from the bottom to the top. Hollow things go up outside and down inside. round: radius of the corners.
func lathe(profile: Array, at: Variant, mat: Variant, round := 0.0015, sides := 0) -> void:
	if lazy and _wait(lathe, [profile, at, mat, round, sides]): return
	var p := _soften(_points2(profile), round, false)
	var far := 0.0
	for q in p: far = maxf(far, q.x)
	var m := sides if sides > 0 else clampi(int(sqrt(far) * 110.0), 10, 72)
	var xf := _xf(at)
	var nr := _profile_normals(p, false)
	var off := _offset()
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var t := PackedVector4Array()
	var uv := PackedVector2Array()
	var tri := PackedVector3Array()
	var ring := PackedVector2Array()
	for i in m + 1: ring.append(Vector2(cos(TAU * i / m), -sin(TAU * i / m)))
	var tans := PackedVector4Array()
	for i in m + 1:
		var td := (xf.basis * Vector3(ring[i].y, 0.0, -ring[i].x)).normalized()
		tans.append(Vector4(td.x, td.y, td.z, 1.0))
	var along := 0.0
	for j in p.size():
		if j > 0: along += p[j].distance_to(p[j - 1])
		for i in m + 1:
			var r := ring[i]
			v.append(Vector3(r.x * p[j].x, p[j].y, r.y * p[j].x))
			n.append(Vector3(r.x * nr[j].x, nr[j].y, r.y * nr[j].x))
			uv.append(Vector2(TAU * far * i / m, -along) + off)
		t.append_array(tans)
	for j in p.size() - 1:
		for i in m:
			var a := j * (m + 1) + i
			var b := a + m + 1
			if p[j].x > 1e-5: tri.append(Vector3(a, b + 1, a + 1))
			if p[j + 1].x > 1e-5: tri.append(Vector3(a, b, b + 1))
	raw(mat, xf, v, n, t, uv, tri)


## A round bar standing on `at`.
func cylinder(radius: float, height: float, at: Variant, mat: Variant, bevel := 0.0015) -> void:
	lathe([[0, 0], [radius, 0], [radius, height], [0, height]], at, mat, minf(bevel, minf(radius, height) * 0.4))


func sphere(radius: Variant, at: Variant, mat: Variant, sides := 0) -> void:
	var r: Vector3 = radius if radius is Vector3 else Vector3.ONE * float(radius)
	var big := maxf(r.x, maxf(r.y, r.z))
	var m := sides if sides > 0 else clampi(int(sqrt(big) * 110.0), 8, 64)
	var p := []
	for i in m / 2 + 1: p.append(Vector2(sin(PI * i / (m / 2)), -cos(PI * i / (m / 2))) * big)
	lathe(p, _xf(at, false) * Transform3D(Basis.from_scale(r / big), Vector3.ZERO), mat, 0.0, m)


## A round bar along points. radius: one number or one per point. Three or more points are joined by a smooth curve (smooth = false keeps the corners). cap: 0 open, 1 flat, 2 round.
func tube(points: Array, radius: Variant, at: Variant, mat: Variant, smooth := true, cap := 1, sides := 0) -> void:
	if lazy and _wait(tube, [points, radius, at, mat, smooth, cap, sides]): return
	var src := PackedVector3Array(points)
	var rad := PackedFloat32Array()
	for i in src.size():
		if radius is float or radius is int: rad.append(float(radius))
		else: rad.append(float(radius[mini(i, radius.size() - 1)]))
	var p := src
	var r := rad
	if smooth and src.size() > 2:
		p = PackedVector3Array()
		r = PackedFloat32Array()
		var last := src.size() - 1
		for i in last:
			var a := src[maxi(i - 1, 0)]
			var b := src[i]
			var c := src[i + 1]
			var d := src[mini(i + 2, last)]
			var bend := (b - a).angle_to(c - b) + (c - b).angle_to(d - c) if a != b and c != d else 1.0
			var steps := clampi(int(bend * 5.0) + 2, 2, 9)
			for s in steps:
				var f := s / float(steps)
				p.append(b.cubic_interpolate(c, a, d, f))
				r.append(lerpf(rad[i], rad[i + 1], f))
		p.append(src[last])
		r.append(rad[last])
	var big := 0.0
	for x in r: big = maxf(big, x)
	var m := sides if sides > 0 else clampi(int(sqrt(big) * 90.0), 5, 32)
	# rings: [centre, direction, radius, lean of the normal along the bar]
	var rings := []
	var count := p.size()
	for i in count:
		var d := (p[mini(i + 1, count - 1)] - p[maxi(i - 1, 0)]).normalized()
		var lean := 0.0
		var dl := p[mini(i + 1, count - 1)].distance_to(p[maxi(i - 1, 0)])
		if dl > 1e-6: lean = (r[maxi(i - 1, 0)] - r[mini(i + 1, count - 1)]) / dl
		rings.append([p[i], d, r[i], lean])
	if cap > 0:
		var ends := [[rings.size() - 1, 1.0], [0, -1.0]]
		for e: Array in ends:
			var o: Array = rings[e[0]]
			var extra := []
			if cap == 2:
				for s in [0.38, 0.71, 0.92, 1.0]: extra.append([o[0] + o[1] * e[1] * o[2] * s, o[1], o[2] * sqrt(maxf(1.0 - s * s, 0.0)), e[1] * s / maxf(sqrt(1.0 - s * s), 0.02)])
			else:
				var b := minf(o[2] * 0.3, 0.0015)
				extra = [[o[0] + o[1] * e[1] * b * 0.6, o[1], o[2] - b * 0.4, e[1]], [o[0] + o[1] * e[1] * b, o[1], o[2] - b, e[1] * 40.0], [o[0] + o[1] * e[1] * b, o[1], 0.0, e[1] * 40.0]]
			if e[1] > 0.0: rings.append_array(extra)
			else:
				extra.reverse()
				rings = extra + rings
	var xf := _xf(at)
	var off := _offset()
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var t := PackedVector4Array()
	var uv := PackedVector2Array()
	var tri := PackedVector3Array()
	var side: Vector3 = (rings[0][1] as Vector3).cross(Vector3.UP if absf(rings[0][1].y) < 0.9 else Vector3.RIGHT).normalized()
	var along := 0.0
	for j in rings.size():
		var c: Vector3 = rings[j][0]
		var d: Vector3 = rings[j][1]
		if j > 0: along += c.distance_to(rings[j - 1][0])
		side = (side - d * side.dot(d)).normalized()
		var up := d.cross(side)
		var lean: float = rings[j][3]
		for i in m + 1:
			var a := TAU * i / m
			var o := side * cos(a) + up * sin(a)
			var td := (xf.basis * (d - o * lean)).normalized()          # along the bar, and over its ends
			v.append(c + o * float(rings[j][2]))
			n.append((o + d * lean).normalized())
			uv.append(Vector2(along, a * big) + off)
			t.append(Vector4(td.x, td.y, td.z, 1.0))
	for j in rings.size() - 1:
		for i in m:
			var a := j * (m + 1) + i
			var b := a + m + 1
			tri.append(Vector3(a, b, b + 1))
			tri.append(Vector3(a, b + 1, a + 1))
	raw(mat, xf, v, n, t, uv, tri)


## A straight round bar between two points.
func rod(a: Vector3, b: Vector3, radius: Variant, mat: Variant, cap := 1) -> void:
	tube([a, b], radius, HERE, mat, false, cap)


## A flat shape with thickness. outline: Vector2 points in the xy plane, any direction. It is drawn out along z, around the middle.
func extrude(outline: Array, depth: float, at: Variant, mat: Variant, bevel := 0.002, turn_grain := false) -> void:
	if lazy and _wait(extrude, [outline, depth, at, mat, bevel, turn_grain]): return
	var o := PackedVector2Array(_points2(outline))
	if Geometry2D.is_polygon_clockwise(o): o.reverse()
	var b := minf(bevel, depth * 0.45)
	var xf := _xf(at)
	var off := _offset()
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var t := PackedVector4Array()
	var uv := PackedVector2Array()
	var tri := PackedVector3Array()
	var m := o.size()
	var en := PackedVector2Array()
	for i in m: en.append(((o[(i + 1) % m] - o[i]).normalized()).rotated(-PI * 0.5))
	var inset := PackedVector2Array()
	var vn := PackedVector2Array()
	for i in m:
		var s := en[i] + en[i - 1]
		var l := s.length_squared()
		vn.append(s.normalized() if l > 1e-6 else en[i])
		inset.append(o[i] - (s * (2.0 / l) * b if l > 0.3 else vn[i] * b))
	var hz := depth * 0.5
	# the sides: every edge has its own points, so corners stay hard and curves are smooth
	var run := 0.0
	var tz := (xf.basis * Vector3.FORWARD).normalized()
	for i in m:
		var j := (i + 1) % m
		var na := vn[i] if en[i].dot(en[i - 1]) > 0.8 else en[i]
		var nb := vn[j] if en[i].dot(en[j]) > 0.8 else en[i]
		var len := o[i].distance_to(o[j])
		var td := xf.basis * Vector3(o[j].x - o[i].x, o[j].y - o[i].y, 0.0).normalized()
		var base := v.size()
		for r in 4:
			var pa := inset[i] if r == 0 or r == 3 else o[i]
			var pb := inset[j] if r == 0 or r == 3 else o[j]
			var z: float = [hz, hz - b, b - hz, -hz][r]
			var nz: float = [1.0, 0.0, 0.0, -1.0][r]
			var w := 0.0 if nz != 0.0 else 1.0
			v.append(Vector3(pa.x, pa.y, z))
			v.append(Vector3(pb.x, pb.y, z))
			n.append(Vector3(na.x * w, na.y * w, nz))
			n.append(Vector3(nb.x * w, nb.y * w, nz))
			if turn_grain:
				uv.append(Vector2(-z, -run) + off)
				uv.append(Vector2(-z, -run - len) + off)
				var tt := tz if nz == 0.0 else (xf.basis * Vector3(en[i].x, en[i].y, 0.0) * nz).normalized()      # over the bevel the way goes outside, then down
				for _q in 2: t.append(Vector4(tt.x, tt.y, tt.z, 1.0))
			else:
				uv.append(Vector2(run, -z) + off)
				uv.append(Vector2(run + len, -z) + off)
				for _q in 2: t.append(Vector4(td.x, td.y, td.z, 1.0))
		for r in 3:
			var a := base + r * 2
			tri.append(Vector3(a, a + 1, a + 3))
			tri.append(Vector3(a, a + 3, a + 2))
		run += len
	# front and back
	var cut := Geometry2D.triangulate_polygon(inset)
	for s: float in [1.0, -1.0]:
		var base := v.size()
		var ud := Vector3(s, 0, 0) if not turn_grain else Vector3(0, 1, 0)
		var td := (xf.basis * ud).normalized()
		for q in inset:
			v.append(Vector3(q.x, q.y, hz * s))
			n.append(Vector3(0, 0, s))
			uv.append((Vector2(q.x * s, -q.y) if not turn_grain else Vector2(q.y, q.x * s)) + off)
			t.append(Vector4(td.x, td.y, td.z, 1.0))
		for i in range(0, cut.size(), 3):
			var a := cut[i]
			var c := cut[i + 1]
			var d := cut[i + 2]
			var cw := (inset[c] - inset[a]).cross(inset[d] - inset[a]) < 0.0
			if cw == (s > 0.0): tri.append(Vector3(base + a, base + c, base + d))
			else: tri.append(Vector3(base + a, base + d, base + c))
	raw(mat, xf, v, n, t, uv, tri)


## A board lying flat (x by z, thickness y) with round corners.
func slab(size: Vector3, radius: float, at: Variant, mat: Variant, bevel := 0.003) -> void:
	var long_z := size.z > size.x if grain < 0 else grain == 2
	extrude(round_rect(size.x, size.z, radius), size.y, _xf(at, false) * Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), Vector3.ZERO), mat, bevel, long_z)


## Outline of a rectangle with round corners, for extrude. steps: points per corner.
static func round_rect(w: float, h: float, r: float, steps := 6) -> Array:
	r = minf(r, minf(w, h) * 0.4999)
	if r <= 0.0005: return [Vector2(-w, -h) * 0.5, Vector2(w, -h) * 0.5, Vector2(w, h) * 0.5, Vector2(-w, h) * 0.5]
	var out := []
	for c in 4:
		var m := Vector2((w * 0.5 - r) * (1.0 if c == 0 or c == 3 else -1.0), (h * 0.5 - r) * (1.0 if c < 2 else -1.0))
		for i in steps + 1: out.append(m + Vector2.from_angle(PI * 0.5 * (c + i / float(steps))) * r)
	return out


## Draws a profile along a line of points, with clean mitres: skirting, picture frames, crown moulding, handles of drawers.
## profile: points (distance to the right hand side of the walk, height along `up`), listed so that the outside is on the right: for a skirting from the floor up. closed: the line is a ring.
func trim(profile: Array, path: Array, up: Vector3, mat: Variant, closed := false, round := 0.0012) -> void:
	if lazy and _wait(trim, [profile, path, up, mat, closed, round]): return
	var p := _soften(_points2(profile), round, false)
	var nr := _profile_normals(p, false)
	var xf := _xf(HERE)
	var off := _offset()
	var m := path.size()
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var t := PackedVector4Array()
	var uv := PackedVector2Array()
	var tri := PackedVector3Array()
	var arc := PackedFloat32Array([0.0])
	for i in range(1, p.size()): arc.append(arc[-1] + p[i].distance_to(p[i - 1]))
	var segs := m if closed else m - 1
	var sides := PackedVector3Array()
	for i in segs: sides.append(((path[(i + 1) % m] as Vector3) - (path[i] as Vector3)).normalized().cross(up).normalized())
	var run := 0.0
	for i in segs:
		var a: Vector3 = path[i]
		var b: Vector3 = path[(i + 1) % m]
		var len := a.distance_to(b)
		var d := (b - a) / len
		var s := sides[i]
		var sa := _miter(s, sides[i - 1]) if closed or i > 0 else s
		var sb := _miter(s, sides[(i + 1) % segs]) if closed or i < segs - 1 else s
		var td := (xf.basis * d).normalized()
		var base := v.size()
		for j in p.size():
			var q := p[j]
			var pa := a + sa * q.x + up * q.y
			var pb := b + sb * q.x + up * q.y
			var nn := s * nr[j].x + up * nr[j].y
			v.append(pa)
			v.append(pb)
			n.append(nn)
			n.append(nn)
			uv.append(Vector2(run + (pa - a).dot(d), -arc[j]) + off)
			uv.append(Vector2(run + (pb - a).dot(d), -arc[j]) + off)
			t.append(Vector4(td.x, td.y, td.z, 1.0))
			t.append(Vector4(td.x, td.y, td.z, 1.0))
		for j in p.size() - 1:
			var c := base + j * 2
			tri.append(Vector3(c, c + 3, c + 1))
			tri.append(Vector3(c, c + 2, c + 3))
		run += len
	if not closed:
		var flat := PackedVector2Array(p)
		var cut := Geometry2D.triangulate_polygon(flat)
		for e in 2:
			var at: Vector3 = path[0] if e == 0 else path[-1]
			var s := sides[0] if e == 0 else sides[-1]
			var nn := up.cross(s) * (-1.0 if e == 0 else 1.0)
			var td := (xf.basis * s).normalized()
			var base := v.size()
			for q in flat:
				v.append(at + s * q.x + up * q.y)
				n.append(nn)
				uv.append(q + off)
				t.append(Vector4(td.x, td.y, td.z, 1.0))
			for i in range(0, cut.size(), 3):
				var x := v[base + cut[i]]
				var y := v[base + cut[i + 1]]
				var z := v[base + cut[i + 2]]
				if (y - x).cross(z - x).dot(nn) < 0.0: tri.append(Vector3(base + cut[i], base + cut[i + 1], base + cut[i + 2]))
				else: tri.append(Vector3(base + cut[i], base + cut[i + 2], base + cut[i + 1]))
	raw(mat, xf, v, n, t, uv, tri)


## A cushion lying flat: size.x by size.z, size.y thick. plump: how full it is. piping: a cord along the seam (0 = none, else its radius). border: height of a side band, 0 for a throw pillow,
## about 60 % of the thickness for the seat of a sofa.
func pillow(size: Vector3, at: Variant, mat: Variant, piping := 0.0, border := 0.0, plump := 1.0, piping_mat: Variant = null) -> void:
	if lazy and _wait(pillow, [size, at, mat, piping, border, plump, piping_mat]): return
	var xf := _xf(at)
	var off := _offset()
	var m := clampi(int(maxf(size.x, size.z) / 0.018), 14, 40)
	var hs := Vector2(size.x, size.z) * 0.5
	var noise := FastNoiseLite.new()
	noise.seed = _parts * 71 + 5
	noise.frequency = 1.0
	var top := (size.y - border) * 0.5
	var rim := func(a: float, b: float) -> Vector2:
		# the middle of each side is pulled in by the filling, the corners stick out a little
		var px := a * hs.x * (1.0 - (0.055 if border == 0.0 else 0.012) * (1.0 - b * b) * plump)
		var pz := b * hs.y * (1.0 - (0.055 if border == 0.0 else 0.012) * (1.0 - a * a) * plump)
		return Vector2(px, pz)
	var ps := 5.0 if border > 0.0 else 2.6
	for s: float in [1.0, -1.0]:
		var f := func(u: float, w: float) -> Vector3:
			var a := u * 2.0 - 1.0
			var b := w * 2.0 - 1.0
			var q: Vector2 = rim.call(a, b)
			var fa := 1.0 - pow(absf(a), ps)
			var fb := 1.0 - pow(absf(b), ps)
			var y := pow(maxf(fa * fb, 0.0), 0.5 if border == 0.0 else 0.42)
			var near := pow(maxf(absf(a), absf(b)), 6.0)
			var seam := absf(a) < absf(b)
			var along := q.x if seam else q.y
			var pull := noise.get_noise_2d(along * 26.0, s * 9.0 + (3.0 if seam else 7.0)) * near * (1.0 - pow(maxf(absf(a), absf(b)), 30.0))
			var soft := noise.get_noise_3d(q.x * 7.0, s * 4.0, q.y * 7.0)
			var fold := noise.get_noise_2d((q.x + q.y) * 11.0, (q.x - q.y) * 3.0 + s * 5.0)
			y = y * plump * (1.0 + 0.10 * soft) + 0.16 * pull * y + 0.05 * fold * y
			return Vector3(q.x, s * (border * 0.5 + top * y), q.y)
		_grid(m, m, f, xf, mat, off + Vector2(0.4 * s, 0.0), Vector2(size.x, size.z), s < 0.0)
	var loop := []
	for e in 4: for i in m:
		var f := i / float(m) * 2.0 - 1.0
		var ab: Vector2 = [Vector2(f, -1), Vector2(1, f), Vector2(-f, 1), Vector2(-1, -f)][e]
		loop.append(rim.call(ab.x, ab.y))
	if border > 0.0:
		var c := loop.size()
		var side := func(u: float, w: float) -> Vector3:
			var i := int(round(u * c)) % c
			var q: Vector2 = loop[i]
			var bulge := 1.0 + 0.012 * sin(w * PI) * plump
			return Vector3(q.x * bulge, border * (0.5 - w), q.y * bulge)
		_grid(c, 4, side, xf, mat, off, Vector2((size.x + size.z) * 2.0, border), true)
	if piping > 0.0:
		var heights: Array = [0.0] if border == 0.0 else [border * 0.5, -border * 0.5]
		for y: float in heights:
			var pts := []
			for q: Vector2 in loop: pts.append(Vector3(q.x, y, q.y) * Vector3(1.004, 1, 1.004))
			pts.append(pts[0])
			tube(pts, piping, at, piping_mat if piping_mat != null else mat, false, 0, 7)


## A free surface: f(u, v) gives the place for u and v in 0..1. size: its width and height in metres for the texture. Seen from the front, u goes right and v goes down.
## thick: gives cloth and rugs a back and an edge. Without it the surface has one side only (use a material without culling, or call it twice).
func sheet(nu: int, nv: int, f: Callable, at: Variant, mat: Variant, size := Vector2.ONE, thick := 0.0) -> void:
	if lazy and _wait(sheet, [nu, nv, f, at, mat, size, thick]): return
	var xf := _xf(at)
	var off := _offset()
	var pts := _grid(nu, nv, f, xf, mat, off, size, false)
	if thick <= 0.0: return
	var v: PackedVector3Array = pts[0]
	var n: PackedVector3Array = pts[1]
	var w := nu + 1
	var back := func(u: float, q: float) -> Vector3:
		var i := int(round(q * nv)) * w + int(round(u * nu))
		return v[i] - n[i] * thick
	_grid(nu, nv, back, xf, mat, off, size, true)
	var edge := PackedInt32Array()
	for i in nu: edge.append(i)
	for i in nv: edge.append(i * w + nu)
	for i in nu: edge.append(nv * w + nu - i)
	for i in nv: edge.append((nv - i) * w)
	var c := edge.size()
	var rim := func(u: float, q: float) -> Vector3:
		var i := edge[int(round(u * c)) % c]
		return v[i] - n[i] * thick * q
	_grid(c, 1, rim, xf, mat, off, Vector2((size.x + size.y) * 2.0, thick), true)


## A flat piece with four corners, seen from the front: top left, top right, bottom right, bottom left. uv: the texture place of the first corner in metres, right is +u, down is +v.
func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, mat: Variant, uv := Vector2.ZERO) -> void:
	var r := (b - a).normalized()
	var n := (d - a).cross(r).normalized()
	var down := r.cross(n)
	var v := PackedVector3Array([a, b, c, d])
	var tx := PackedVector2Array()
	for p in v: tx.append(Vector2((p - a).dot(r), (p - a).dot(down)) + uv)
	var xf := _xf(HERE)
	var w := (xf.basis * r).normalized()
	var t := PackedVector4Array()
	t.resize(4)
	t.fill(Vector4(w.x, w.y, w.z, 1.0))
	raw(mat, xf, v, PackedVector3Array([n, n, n, n]), t, tx, PackedVector3Array([Vector3(0, 1, 2), Vector3(0, 2, 3)]))


## Adds another mesh, for example one from a ready-made shape. mat: null keeps the materials of the mesh.
func add(mesh: Mesh, at: Variant, mat: Variant = null) -> void:
	var xf := _xf(at)
	for s in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
		var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV] if a[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
		if uv.is_empty(): uv.resize(v.size())
		var tg: PackedFloat32Array = a[Mesh.ARRAY_TANGENT] if a[Mesh.ARRAY_TANGENT] != null else PackedFloat32Array()
		var t := PackedVector4Array()
		for i in v.size():
			var q := Vector3.RIGHT if tg.is_empty() else Vector3(tg[i * 4], tg[i * 4 + 1], tg[i * 4 + 2])
			q = (xf.basis * q).normalized()
			t.append(Vector4(q.x, q.y, q.z, 1.0 if tg.is_empty() else tg[i * 4 + 3]))
		var tri := PackedVector3Array()
		for i in range(0, idx.size(), 3): tri.append(Vector3(idx[i], idx[i + 1], idx[i + 2]))
		raw(mat if mat != null else mesh.surface_get_material(s), xf, v, a[Mesh.ARRAY_NORMAL], t, uv, tri)


# =====================================================================  results
func mesh() -> ArrayMesh:
	var m := ArrayMesh.new()
	for mat: Material in _bufs:
		var b: Buf = _bufs[mat]
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = b.v
		a[Mesh.ARRAY_NORMAL] = b.n
		a[Mesh.ARRAY_TANGENT] = b.t.to_byte_array().to_float32_array()
		a[Mesh.ARRAY_TEX_UV] = b.uv
		a[Mesh.ARRAY_COLOR] = b.c
		a[Mesh.ARRAY_INDEX] = PackedInt32Array(Array(b.tri.to_byte_array().to_float32_array()))
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		m.surface_set_material(m.get_surface_count() - 1, mat)
	return m


## One node with everything in it. shadow: false for small things that nobody misses the shadow of.
func build(parent: Node, name := "Kit", at := HERE, shadow := true) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.name = name
	i.mesh = mesh()
	i.transform = at
	i.gi_mode = GeometryInstance3D.GI_MODE_DISABLED        # bounce light comes from the solid boxes, not from the detailed mesh
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if keep and shadow: i.set_meta(&"kit", self)
	if parent: parent.add_child(i)
	return i


## The same mesh many times in one draw call.
static func spread(parent: Node, name: String, what: Mesh, places: Array, shadow := true) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = what
	mm.instance_count = places.size()
	for i in places.size(): mm.set_instance_transform(i, places[i])
	var n := MultiMeshInstance3D.new()
	n.name = name
	n.multimesh = mm
	n.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	return n


## A solid box: the cat stands on it and light bounces off it. surf: what it sounds and feels like. gi: average colour, or null when it should not throw light back (small things).
static func solid(parent: Node, size: Vector3, at: Variant, surf: StringName, gi: Variant = null, layer := World.L_FURNITURE) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.name = "Solid"
	b.collision_layer = layer
	b.collision_mask = 0
	b.transform = at if at is Transform3D else Transform3D(Basis.IDENTITY, at)
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	c.shape = s
	b.add_child(c)
	mark(b, surf, gi, size)
	parent.add_child(b)
	return b


## Writes the metadata that steps, claws and light read. size: the box that stands for the thing in the bounce light, around the origin of the node.
static func mark(body: Node3D, surf: StringName, gi: Variant = null, size := Vector3.ZERO) -> void:
	body.set_meta("surf", surf)
	if gi is Color and size != Vector3.ZERO:
		body.set_meta("gi", gi)
		body.set_meta("gi_size", size)
		body.add_to_group("gi")


# =====================================================================  parts that wait (web pack)
# The browser has one slow thread. There, and while the pack is written, a part is only noted down. When somebody asks for the points (mesh, _bufs), the kinds of its parts are the name
# under which the finished points lie in the pack, and among those of one name eight sums over all numbers find the right one. The sums may differ a little: the last digit of a sine is not the same on every
# computer (in Chrome 258 of 700 were not found while the name was made of the numbers). What is not there (a thing that is different each time) is simply worked out. So nothing can be wrong, only slow.
static var asked := [0, 0]        ## how many were in the pack, how many not
static var _pack: Variant
var lazy := World.web or WebBake.on
var _later: Array[Array] = []     ## [function, arguments, frame, tint, grain, shift]
var _shape := PackedInt32Array()          ## functions, yes and no, how many, which material
var _numbers := PackedFloat32Array()
var _named := []

func _init() -> void:
	lazy = lazy and (get_script() as Script).resource_path == "res://src/gen/kit.gd"          # the others look at their points while they build

## The house stands: the finished points are no longer needed.
static func empty_pack() -> void: _pack = {}

func _wait(what: Callable, args: Array) -> bool:
	_shape.append(hash(what.get_method()))
	for i in args.size():
		var v: Variant = args[i]
		if v is Array or typeof(v) >= TYPE_PACKED_BYTE_ARRAY: args[i] = v.duplicate()         # the caller may go on with it
		if v is StringName or v is String:
			args[i] = Mats.of(v)
			v = args[i]
		_feed(v)
	for v: Variant in [frame, tint, grain, shift]: _feed(v)
	_later.append([what, args, frame, tint, grain, shift])
	return true

func _feed(v: Variant) -> void:
	match typeof(v):
		TYPE_NIL: _shape.append(-7)
		TYPE_BOOL, TYPE_INT: _shape.append(hash(int(v)))
		TYPE_FLOAT: _numbers.append(v)
		TYPE_VECTOR2: _numbers.append_array([v.x, v.y])
		TYPE_VECTOR3: _numbers.append_array([v.x, v.y, v.z])
		TYPE_COLOR: _numbers.append_array([v.r, v.g, v.b])
		TYPE_TRANSFORM3D: for a: Vector3 in [v.basis.x, v.basis.y, v.basis.z, v.origin]: _numbers.append_array([a.x, a.y, a.z])
		TYPE_ARRAY:
			_shape.append(v.size())
			for e: Variant in v: _feed(e)
		TYPE_CALLABLE: for at: Vector2 in [Vector2.ZERO, Vector2(1, 0), Vector2(0.31, 0.43), Vector2(0.5, 0.5), Vector2(0.77, 0.86), Vector2(0.2, 1.0)]: _feed(v.call(at.x, at.y))
		TYPE_OBJECT:
			var i := _named.find(v)
			if i < 0:
				i = _named.size()
				_named.append(v)
			_shape.append(i)
		TYPE_PACKED_FLOAT32_ARRAY: _numbers.append_array(v)
		TYPE_PACKED_VECTOR2_ARRAY, TYPE_PACKED_VECTOR3_ARRAY, TYPE_PACKED_VECTOR4_ARRAY, TYPE_PACKED_COLOR_ARRAY: _numbers.append_array(v.to_byte_array().to_float32_array())
		_: _shape.append(hash(v))


## Eight sums over all numbers, four at a time.
func _sums() -> Array[Vector4]:
	var n := _numbers.duplicate()
	while n.size() % 4: n.append(0.0)
	var a := Vector4.ZERO
	var b := Vector4.ZERO
	var i := 0
	for v in n.to_byte_array().to_vector4_array():
		i += 1
		if i & 1: a += v * (1.0 + (i % 7) * 0.31)
		else: b += v * (1.0 + (i % 7) * 0.31)
	return [a, b]

func _work() -> void:
	var list := _later.duplicate()
	_later.clear()
	var name := "%x_%d" % [hash(_shape), _numbers.size()]
	var sums := _sums()
	if World.web:
		if _pack == null: _pack = WebPack.get_var("kits") if WebPack.has("kits") else {}
		var best: Variant = null
		var off := 0.0003 + 0.000002 * (_numbers.size() + sums[0].length() + sums[1].length())
		for k: Array in _pack.get(name, []):
			var d: float = (sums[0] - k[0]).length() + (sums[1] - k[1]).length()
			if d <= off:
				best = k
				off = d
		if best != null:
			asked[0] += 1
			var d: Dictionary = bytes_to_var((best[3] as PackedByteArray).decompress(best[2], FileAccess.COMPRESSION_ZSTD))
			_parts = d.parts
			_done.clear()
			for e: Array in d.list:
				var b := Buf.new()
				b.v = e[1]
				b.n = e[2]
				b.t = e[3]
				b.uv = e[4]
				b.c = e[5]
				b.tri = e[6]
				_done[_named[e[0]]] = b
			return
		asked[1] += 1
	var now := [frame, tint, grain, shift]
	lazy = false
	for l: Array in list:
		frame = l[2]
		tint = l[3]
		grain = l[4]
		shift = l[5]
		(l[0] as Callable).callv(l[1])
	frame = now[0]
	tint = now[1]
	grain = now[2]
	shift = now[3]
	lazy = true
	if not WebBake.on: return
	var out := []
	for m: Variant in _done:
		var b: Buf = _done[m]
		out.append([_named.find(m), b.v, b.n, b.t, b.uv, b.c, b.tri])
	WebBake.keep_kit(name, sums, {"parts": _parts, "list": out})


# =====================================================================  inside
func _xf(at: Variant, framed := true) -> Transform3D:
	var t: Transform3D = at if at is Transform3D else Transform3D(Basis.IDENTITY, at as Vector3)
	return frame * t if framed else t

func _offset() -> Vector2:
	_parts += 1
	return (GOLDEN * float(_parts)).posmod(1.0) * 7.0 if shift else Vector2.ZERO

## Adds finished points. t: direction of +u, w is 1 when v goes down seen from the front. tri: three vertex numbers each, clockwise seen from the front.
func raw(mat: Variant, xf: Transform3D, v: PackedVector3Array, n: PackedVector3Array, t: PackedVector4Array, uv: PackedVector2Array, tri: PackedVector3Array) -> void:
	if lazy and _wait(raw, [mat, xf, v, n, t, uv, tri]): return
	var m: Material = mat if mat is Material else Mats.of(mat)
	if not _bufs.has(m): _bufs[m] = Buf.new()
	var b: Buf = _bufs[m]
	var base := float(b.v.size())
	b.v.append_array(xf * v)
	var nb := xf.basis
	if not nb.get_scale().abs().is_equal_approx(Vector3.ONE):
		nb = nb.inverse().transposed()
		var nn := Transform3D(nb, Vector3.ZERO) * n
		for i in nn.size(): nn[i] = nn[i].normalized()
		b.n.append_array(nn)
	else: b.n.append_array(Transform3D(nb, Vector3.ZERO) * n)
	b.uv.append_array(uv)
	var c := PackedColorArray()
	c.resize(v.size())
	c.fill(tint)
	b.c.append_array(c)
	var move := Transform3D(Basis.IDENTITY, Vector3(base, base, base))
	if xf.basis.determinant() < 0.0:        # a mirrored part: turn the triangles around
		move.basis = Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(1, 0, 0))
		for i in t.size(): t[i].w = -t[i].w
	b.t.append_array(t)
	b.tri.append_array(move * tri)


## A grid of nu by nv fields over f(u, v). Returns [points, normals] before the transform.
func _grid(nu: int, nv: int, f: Callable, xf: Transform3D, mat: Variant, off: Vector2, size: Vector2, flip: bool) -> Array:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var w := nu + 1
	for j in nv + 1:
		for i in w:
			v.append(f.call(i / float(nu), j / float(nv)))
			uv.append(Vector2(i / float(nu) * size.x, j / float(nv) * size.y) + off)
	var n := PackedVector3Array()
	var t := PackedVector4Array()
	var sgn := -1.0 if flip else 1.0
	var ring := v[0].is_equal_approx(v[nu]) and v[nv * w].is_equal_approx(v[nv * w + nu])
	for j in nv + 1:
		for i in w:
			var a := v[j * w + (i - 1 if i > 0 else (nu - 1 if ring else 0))]
			var b := v[j * w + (i + 1 if i < nu else (1 if ring else nu))]
			var c := v[maxi(j - 1, 0) * w + i]
			var d := v[mini(j + 1, nv) * w + i]
			var du := b - a
			n.append((d - c).cross(du).normalized() * sgn)
			var td := (xf.basis * du).normalized()
			t.append(Vector4(td.x, td.y, td.z, sgn))
	var tri := PackedVector3Array()
	for j in nv:
		for i in nu:
			var a := j * w + i
			if flip:
				tri.append(Vector3(a, a + w + 1, a + 1))
				tri.append(Vector3(a, a + w, a + w + 1))
			else:
				tri.append(Vector3(a, a + 1, a + w + 1))
				tri.append(Vector3(a, a + w + 1, a + w))
	raw(mat, xf, v, n, t, uv, tri)
	return [v, n]


static func _miter(s: Vector3, other: Vector3) -> Vector3:
	var d := s.dot(other)
	return (s + other) / (1.0 + d) if d > -0.9 else s

static func _points2(list: Array) -> Array[Vector2]:
	var r: Array[Vector2] = []
	for p: Variant in list: r.append(p if p is Vector2 else Vector2(p[0], p[1]))
	return r

## Rounds the corners of a profile.
static func _soften(p: Array[Vector2], round: float, closed: bool) -> Array[Vector2]:
	if round <= 0.0: return p
	var out: Array[Vector2] = []
	var m := p.size()
	for i in m:
		if not closed and (i == 0 or i == m - 1):
			out.append(p[i])
			continue
		var a := p[i - 1]
		var b := p[i]
		var c := p[(i + 1) % m]
		var ab := (a - b)
		var cb := (c - b)
		if ab.length() < 1e-6 or cb.length() < 1e-6: continue
		var turn := absf(ab.angle_to(-cb))
		var r := minf(round, minf(ab.length(), cb.length()) * 0.45)
		if turn < 0.45:
			out.append(b)
			continue
		var s := b + ab.normalized() * r
		var e := b + cb.normalized() * r
		out.append(s)
		if turn > 1.0:
			out.append(b.lerp((s + e) * 0.5, 0.42))
		out.append(e)
	return out

## Normals of a profile. Long pieces win over short ones, so flat areas stay flat beside a round corner. The right hand side of the walk is outside.
static func _profile_normals(p: Array[Vector2], closed: bool) -> Array[Vector2]:
	var r: Array[Vector2] = []
	var m := p.size()
	for i in m:
		var a := p[i] - p[i - 1] if i > 0 or closed else Vector2.ZERO
		var b := p[(i + 1) % m] - p[i] if i < m - 1 or closed else Vector2.ZERO
		var la := a.length()
		var lb := b.length()
		var s := (a * la if la > 0.0 else Vector2.ZERO) + (b * lb if lb > 0.0 else Vector2.ZERO)
		r.append(Vector2(s.y, -s.x).normalized())
	return r
