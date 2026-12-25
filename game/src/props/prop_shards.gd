class_name PropShards
extends RefCounted
## Pieces of broken glass and ceramics. They are cut from the real wall of the thing (PropWalls): every shard has the curve, the thickness, the inside and the rough edge of its place.
## The wall is rolled out flat, cut into cells around random points, and rolled up again. That takes some milliseconds, so every kind is cut once in the background and then only turned.

const MOST := 150                ## bodies of shards in the house. The oldest ones become still decoration
const STILL := 260               ## and after that many the oldest ones disappear
const LAYER := World.L_DEBRIS

class Piece:
	var mesh: ArrayMesh
	var shape: ConvexPolygonShape3D
	var center := Vector3.ZERO       ## place in the whole thing
	var mass := 0.01

static var _made := {}
static var _job := -1            ## the piece of work that is running in the background
static var _todo: Array = []
static var _running := false
static var _stop := false
static var is_ready := false     ## all kinds are cut, a break costs little from now on
static var _bodies: Array[RigidBody3D] = []
static var _still: Array[Node3D] = []
static var _skin: PhysicsMaterial
static var _bare := StandardMaterial3D.new()             ## stands in while a worker cuts, burst() puts the real ones on. Mats.of() is only for the main thread


## Cuts the pieces of these things, one after the other in the background. Things that were cut before cost nothing.
static func prepare(list: Array[Prop]) -> void:
	if World.web:                      # finished pieces, unpacked at the moment of the break. What is not in the pack is cut at that moment, never before: there is no thread for it
		if _packed.is_empty() and WebPack.has("shards"): _packed = WebPack.get_var("shards")
		list = []
		if _todo.is_empty():
			is_ready = true
			return
	for p in list:
		if p.breaks_at > 0.0 and not _made.has(_key(p)): _todo.append(p)
	if _running: return
	_running = true
	is_ready = false
	_stop = false
	while not _todo.is_empty():
		var next: Variant = _todo.pop_front()
		if not is_instance_valid(next) or _made.has(_key(next)): continue
		var p: Prop = next
		var key := _key(p)
		_mats(p)
		var kind := p.kind
		var wall := PropWalls.of(kind, p.options)
		var fit := _fit(p, wall)
		_job = WorkerThreadPool.add_task(func() -> void:
			var made := _cut(wall, fit, kind)
			_store.call_deferred(key, made), false, "shards")
		while not WorkerThreadPool.is_task_completed(_job):
			await World.get_tree().process_frame
			if _stop:
				_running = false
				return
		WorkerThreadPool.wait_for_task_completion(_job)
		_job = -1
		await World.get_tree().process_frame               # the pieces are stored at the end of the picture
	_running = false
	is_ready = true


## The house goes away. Without this the program can end while a thread still cuts, and that is a crash.
## The cutter reads a mesh back from the graphics card. Only the main thread can answer, so it must go on answering while it waits, or both wait for ever.
static func stop() -> void:
	_stop = true
	_todo.clear()
	if _job < 0: return
	while not WorkerThreadPool.is_task_completed(_job):
		RenderingServer.force_sync()
		OS.delay_msec(1)
	WorkerThreadPool.wait_for_task_completion(_job)
	_job = -1


## All pieces for the pack of the browser: key -> [[[arrays of every surface], points of the hull, center, mass], ...], squeezed.
static func pack() -> Dictionary:
	var out := {}
	for key: String in _made:
		var list := []
		for p: Piece in _made[key]:
			var faces := []
			for i in p.mesh.get_surface_count():
				var a := p.mesh.surface_get_arrays(i)
				faces.append([a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_NORMAL], a[Mesh.ARRAY_TANGENT], a[Mesh.ARRAY_TEX_UV], a[Mesh.ARRAY_COLOR], a[Mesh.ARRAY_INDEX]])
			list.append([faces, p.shape.points, p.center, p.mass])
		var b := var_to_bytes(list)
		out[key] = [b.size(), b.compress(FileAccess.COMPRESSION_ZSTD)]
	return out


static var _packed := {}

static func _unpack(key: String) -> void:
	var made: Array[Piece] = []
	for l: Array in bytes_to_var((_packed[key][1] as PackedByteArray).decompress(_packed[key][0], FileAccess.COMPRESSION_ZSTD)):
		var p := Piece.new()
		p.mesh = ArrayMesh.new()
		for f: Array in l[0]:
			var a := []
			a.resize(Mesh.ARRAY_MAX)
			for k: Array in [[Mesh.ARRAY_VERTEX, 0], [Mesh.ARRAY_NORMAL, 1], [Mesh.ARRAY_TANGENT, 2], [Mesh.ARRAY_TEX_UV, 3], [Mesh.ARRAY_COLOR, 4], [Mesh.ARRAY_INDEX, 5]]: a[k[0]] = f[k[1]]
			p.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		p.shape = ConvexPolygonShape3D.new()
		p.shape.points = l[1]
		p.center = l[2]
		p.mass = l[3]
		made.append(p)
	_made[key] = made


static func _store(key: String, made: Array[Piece]) -> void:
	_made[key] = made


static func _key(p: Prop) -> String:
	return "%s %s" % [p.kind, p.look.box.size.snappedf(0.002)]


static func _mats(p: Prop) -> Array[Material]:
	var w := PropWalls.of(p.kind, p.options)
	var c: Color = p.options.get("color", Color(0.90, 0.88, 0.82))
	var name: String = w.get("mat", "porcelain")
	var main := Mats.of(name) if name in ["glass", "porcelain"] else Mats.of(name, c)
	return [main, Mats.of(w.get("raw", "plaster"), Color(1.15, 1.10, 1.04)), Mats.of(w.get("keep_mat", w.get("mat", "porcelain")), Color.WHITE)]


## The looks may be stretched to a size that the room wanted, and some kinds have no wall of their own size.
static func _fit(p: Prop, w: Dictionary) -> Vector3:
	if not w.has("out"): return Vector3.ONE
	var r := 0.0
	var h := 0.0
	for q: Array in w.out:
		r = maxf(r, q[0])
		h = maxf(h, q[1])
	if w.has("keep"):
		for q: Array in w.keep:
			r = maxf(r, q[0])
			h = maxf(h, q[1])
	var s := p.look.box.size
	var f := PropLooks._foot(p.look)
	if p.kind == &"egg": return Vector3.ONE
	return Vector3(f / r, s.y / h if p.kind != &"plant_pot" else 1.0, f / r) if p.options.get("size") is Vector3 or p.kind in [&"figure", &"perfume", &"cotton_jar", &"toothbrush_cup", &"pen_cup"] else Vector3.ONE


# =====================================================================  the moment

## When its pieces are not cut yet (right after the start), they are cut next in the background, and the whole thing stays until they come, some pictures later.
static func burst(p: Prop, at: Vector3, speed: float) -> void:
	var key := _key(p)
	var flies := p.linear_velocity
	if _packed.has(key) and not _made.has(key): _unpack(key)
	if not _made.has(key):
		_todo.push_front(p)
		if not _running: prepare([])
		while _running and not _made.has(key): await World.get_tree().process_frame
		if not is_instance_valid(p) or not p.is_inside_tree() or not _made.has(key): return
	p.vanish()
	var mats := _mats(p)
	var f := p.global_transform
	var hit := f.affine_inverse() * at
	# the pattern is turned so that its small pieces lie where it was hit
	var turn := Basis(Vector3.UP, atan2(-hit.z, hit.x) if Vector2(hit.x, hit.z).length() > 0.005 else randf() * TAU)
	if p.kind == &"picture_frame": turn = Basis.IDENTITY
	var middle := p.center()
	var strong := clampf(speed / 3.5, 0.5, 1.8)
	if _skin == null:
		_skin = PhysicsMaterial.new()
		_skin.friction = 0.5
		_skin.bounce = 0.18
	for piece: Piece in _made[key]:
		var b := RigidBody3D.new()
		var c := CollisionShape3D.new()
		c.shape = piece.shape
		b.add_child(c)
		var m := MeshInstance3D.new()
		m.mesh = piece.mesh
		m.visibility_range_end = 9.0
		for i in mini(piece.mesh.get_surface_count(), 2): m.set_surface_override_material(i, mats[i] if piece.mass > 0.0 else mats[2])
		b.add_child(m)
		b.mass = maxf(absf(piece.mass), 0.002)
		b.collision_layer = LAYER
		b.collision_mask = World.L_WORLD | World.L_FURNITURE | World.L_PROPS | World.L_DEBRIS
		b.continuous_cd = true
		b.set_meta(&"surf", p.surf)
		b.set_meta(&"kind", p.kind)
		b.physics_material_override = _skin
		var x := f * Transform3D(turn, Vector3.ZERO) * Transform3D(Basis.IDENTITY, piece.center)
		b.transform = x.orthonormalized()
		var out := (x.origin - middle)
		out.y = absf(out.y) * 0.4
		var near := clampf(1.0 - x.origin.distance_to(at) / 0.14, 0.0, 1.0)
		b.linear_velocity = flies * 0.45 + out.normalized() * randf_range(0.25, 0.9) * strong * (0.6 + near) + Vector3.UP * randf_range(0.2, 1.0) * strong * (0.35 + near)
		b.angular_velocity = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 9.0 * strong
		b.add_to_group(&"shard")
		World.props.add_child(b)                                # last, so that the body enters the world once and finished
		_bodies.append(b)
	var dust := &"glass_dust" if p.surf == &"glass" or p.kind == &"picture_frame" else &"clay_dust"
	Props.later(func() -> void: Grains.burst(dust, at + Vector3.UP * 0.004, 30, 1.5 * strong))
	_limit()


## Old shards stop being bodies, very old ones disappear.
static func _limit() -> void:
	_bodies = _bodies.filter(func(b: Variant) -> bool: return is_instance_valid(b))
	while _bodies.size() > MOST:
		var b: RigidBody3D = _bodies.pop_front()
		b.freeze = true
		b.collision_layer = 0
		b.collision_mask = 0
		_still.append(b)
	_still = _still.filter(func(b: Variant) -> bool: return is_instance_valid(b))
	while _still.size() > STILL - MOST: _still.pop_front().queue_free()


static var _turn := 0

## A shard that fell out of the world would fall for ever.
static func forget_lost() -> void:
	if _bodies.is_empty(): return
	_turn = (_turn + 1) % _bodies.size()
	var b: Variant = _bodies[_turn]
	if is_instance_valid(b) and (b as Node3D).global_position.y < -1.0: (b as Node).queue_free()


## Shards near a place, for the broom of the human.
static func near(at: Vector3, reach: float) -> Array[Node3D]:
	var list: Array[Node3D] = []
	for n: Node in World.get_tree().get_nodes_in_group(&"shard"):
		if (n as Node3D).global_position.distance_to(at) < reach: list.append(n)
	return list


# =====================================================================  cutting

static func _cut(w: Dictionary, fit: Vector3, kind: StringName) -> Array[Piece]:
	var r := RandomNumberGenerator.new()
	r.seed = hash(kind)
	var list: Array[Piece] = []
	if w.has("pane"):
		var s: Vector2 = w.pane
		for cell: PackedVector2Array in _cells(Rect2(-s * 0.5, s), _scatter(Rect2(-s * 0.5, s), 13, r, Vector2(0.0, -s.y * 0.4)), false):
			list.append(_piece(cell, func(q: Vector2, inside: bool) -> Vector3: return Vector3(q.x, s.y * 0.5 + 0.015 + q.y, 0.001 if inside else -0.001), 0.02))
		return list
	if not w.has("out"): return list
	var out := _line(w.out, fit)
	var back := _line(w["in"], fit)
	# the part that is more floor than wall is cut as a disc, the rest as a band around it
	var long_out: float = out.long
	var split := 0.0
	for i in range(1, out.p.size()):
		var a: Vector2 = out.p[i - 1]
		var b: Vector2 = out.p[i]
		if absf(b.y - a.y) < absf(b.x - a.x) * 0.9 and a.x <= b.x: split = out.at[i] / long_out
		else: break
	var wide := 0.0
	for q: Vector2 in out.p: wide = maxf(wide, q.x)
	var area := long_out * wide * TAU * 0.8
	var count := clampi(roundi(area / 0.0022), 7, 20)
	if split > 0.02:
		var rim := split * long_out
		var box := Rect2(-Vector2.ONE * rim, Vector2.ONE * rim * 2.0)
		var n := clampi(roundi(PI * rim * rim / 0.0022), 2, 14)
		var points := _scatter(box, n, r, Vector2(rim * 0.7, 0))
		for i in points.size():
			if points[i].length() > rim * 0.92: points[i] = points[i].normalized() * rim * r.randf_range(0.3, 0.9)
		for cell in _cells(box, points, false):
			var round_cell := _clip_disc(cell, rim)
			if round_cell.size() < 3: continue
			list.append(_piece(round_cell, func(q: Vector2, inside: bool) -> Vector3:
				var v := clampf(q.length() / long_out, 0.0, 1.0)
				var s := _on(back if inside else out, v)
				var a := q.angle()
				return Vector3(cos(a) * s.x, s.y, sin(a) * s.x), 0.014))
	if split < 0.93:
		var mid_r := wide * 0.85
		var around := TAU * mid_r
		var box := Rect2(0.0, split * long_out, around, (1.0 - split) * long_out)
		var points := _scatter(box, maxi(count - (2 if split > 0.02 else 0), 5), r, Vector2(0.0, box.position.y + box.size.y * 0.25))
		for cell in _cells(box, points, true):
			list.append(_piece(cell, func(q: Vector2, inside: bool) -> Vector3:
				var s := _on(back if inside else out, clampf(q.y / long_out, 0.0, 1.0))
				var a := q.x / mid_r
				return Vector3(cos(a) * s.x, s.y, sin(a) * s.x), 0.014))
	if w.has("keep"):
		var k := Kit.new()
		k.lathe((w.keep as Array).map(func(q: Array) -> Array: return [q[0] * fit.x, q[1] * fit.y]), Kit.HERE, _bare, 0.001, 24)
		list.append(_whole(k.mesh()))
	if w.has("handle"):
		var k := Kit.new()
		k.tube(w.handle, 0.0052, Kit.HERE, _bare, true, 1)
		list.append(_whole(k.mesh()))
	return list


## A profile as points and the way along it.
static func _line(list: Array, fit: Vector3) -> Dictionary:
	var p := PackedVector2Array()
	var at := PackedFloat32Array()
	var long := 0.0
	for q: Array in list:
		var x := Vector2(q[0] * fit.x, q[1] * fit.y)
		if not p.is_empty(): long += x.distance_to(p[-1])
		p.append(x)
		at.append(long)
	return {"p": p, "at": at, "long": long}


static func _on(line: Dictionary, v: float) -> Vector2:
	var want: float = v * line.long
	var at: PackedFloat32Array = line.at
	var p: PackedVector2Array = line.p
	for i in range(1, p.size()):
		if want <= at[i]: return p[i - 1].lerp(p[i], (want - at[i - 1]) / maxf(at[i] - at[i - 1], 0.00001))
	return p[-1]


## Random points, closer together near the place of the hit.
static func _scatter(box: Rect2, count: int, r: RandomNumberGenerator, hit: Vector2) -> PackedVector2Array:
	var list := PackedVector2Array()
	var far := box.size.length() * 0.55
	for i in count:
		var best := Vector2.ZERO
		var top := -1.0
		for j in 8:
			var q := box.position + Vector2(r.randf(), r.randf()) * box.size
			var d := INF
			for o in list: d = minf(d, o.distance_to(q))
			d = minf(d, far) * (1.0 + 1.6 * clampf(1.0 - q.distance_to(hit) / far, 0.0, 1.0) * float(j % 3 == 0))
			if d > top:
				top = d
				best = q
		list.append(best)
	return list


## One cell around every point: everything that is nearer to it than to the others. wrap: the band is closed, its left side continues on the right.
static func _cells(box: Rect2, points: PackedVector2Array, wrap: bool) -> Array[PackedVector2Array]:
	var list: Array[PackedVector2Array] = []
	for i in points.size():
		var c := points[i]
		var left := c.x - box.size.x * 0.5 if wrap else box.position.x
		var cell := PackedVector2Array([Vector2(left, box.position.y), Vector2(left + box.size.x, box.position.y), Vector2(left + box.size.x, box.end.y), Vector2(left, box.end.y)])
		for j in points.size():
			for turn: float in ([-1.0, 0.0, 1.0] if wrap else [0.0]):
				var o := points[j] + Vector2(box.size.x * turn, 0)
				if o.distance_squared_to(c) < 0.0000001: continue
				cell = _half(cell, (c + o) * 0.5, (c - o).normalized())
				if cell.size() < 3: break
			if cell.size() < 3: break
		if cell.size() >= 3: list.append(cell)
	return list


## The part of a convex polygon on the side of n.
static func _half(cell: PackedVector2Array, at: Vector2, n: Vector2) -> PackedVector2Array:
	var made := PackedVector2Array()
	for i in cell.size():
		var a := cell[i]
		var b := cell[(i + 1) % cell.size()]
		var da := (a - at).dot(n)
		var db := (b - at).dot(n)
		if da >= 0.0: made.append(a)
		if (da >= 0.0) != (db >= 0.0): made.append(a.lerp(b, da / (da - db)))
	return made


static func _clip_disc(cell: PackedVector2Array, radius: float) -> PackedVector2Array:
	var made := cell
	for i in 18:
		var n := Vector2.from_angle(TAU * i / 18.0)
		made = _half(made, n * radius * cos(PI / 18.0), -n)
		if made.size() < 3: break
	return made


## Rolls a flat cell up. place(point, inside) gives the place on the outer or the inner side of the wall.
static func _piece(cell: PackedVector2Array, place: Callable, step: float) -> Piece:
	var mid := Vector2.ZERO
	for q in cell: mid += q / cell.size()
	# more points along the edge, so it follows the curve, and a jagged line
	var edge := PackedVector2Array()
	for i in cell.size():
		var a := cell[i]
		var b := cell[(i + 1) % cell.size()]
		var n := maxi(1, ceili(a.distance_to(b) / step))
		for j in n: edge.append(a.lerp(b, float(j) / n))
	var m := edge.size()
	var out := PackedVector3Array()
	var inner := PackedVector3Array()
	var center := Vector3.ZERO
	for q in edge:
		out.append(place.call(q, false))
		inner.append(place.call(q, true))
		center += (out[-1] + inner[-1]) / (2.0 * m)
	var p := Piece.new()
	p.center = center
	var smooth := SurfaceTool.new()
	smooth.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in 2:
		var ring := out if side == 0 else inner
		var half := PackedVector3Array()
		for q in edge: half.append(place.call(mid.lerp(q, 0.5), side == 1))
		var top: Vector3 = place.call(mid, side == 1)
		smooth.set_smooth_group(side + 1)
		for i in m:
			var j := (i + 1) % m
			for tri: Array in [[ring[i], ring[j], half[i]], [ring[j], half[j], half[i]], [half[i], half[j], top]]:
				if side == 1: tri.reverse()
				for v: Vector3 in tri:
					smooth.set_uv(Vector2(v.x + v.z, v.y) * 1.0)
					smooth.add_vertex(v - center)
	_finish(smooth, out, inner)
	p.mesh = smooth.commit()
	var raw := SurfaceTool.new()
	raw.begin(Mesh.PRIMITIVE_TRIANGLES)
	raw.set_smooth_group(-1)
	for i in m:
		var j := (i + 1) % m
		for v: Vector3 in [out[i], inner[i], out[j], out[j], inner[i], inner[j]]:
			raw.set_uv(Vector2(v.x + v.z, v.y))
			raw.add_vertex(v - center)
	raw.generate_normals()
	raw.generate_tangents()
	raw.commit(p.mesh)
	var hull := PackedVector3Array()
	var skip := maxi(1, m / 7)
	for i in range(0, m, skip):
		hull.append(out[i] - center)
		hull.append(inner[i] - center)
	var h := ConvexPolygonShape3D.new()
	h.points = hull
	p.shape = h
	var area := 0.0
	for i in range(1, m - 1): area += (out[i] - out[0]).cross(out[i + 1] - out[0]).length() * 0.5
	p.mass = maxf(area * 2400.0 * maxf(out[0].distance_to(inner[0]), 0.0015), 0.002)
	return p


static func _finish(s: SurfaceTool, _out: PackedVector3Array, _inner: PackedVector3Array) -> void:
	s.generate_normals()
	s.generate_tangents()


## A part that stays in one piece. Its mass is negative: it gets the third material.
static func _whole(mesh: ArrayMesh) -> Piece:
	var p := Piece.new()
	var b := mesh.get_aabb()
	p.center = b.get_center()
	var a := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	for i in v.size(): v[i] -= p.center
	a[Mesh.ARRAY_VERTEX] = v
	p.mesh = ArrayMesh.new()
	p.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	p.shape = p.mesh.create_convex_shape(true, true)
	p.mass = -maxf(b.size.x * b.size.y * b.size.z * 700.0, 0.01)
	return p
