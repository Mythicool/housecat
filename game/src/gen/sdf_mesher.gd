class_name SdfMesher
extends RefCounted
## Turns a distance function written in GLSL into a smooth mesh on the graphics card, with colours, fur direction and bone weights.
##
##   var m := SdfMesher.new(load("res://shaders/cat/shape.gdshaderinc").code, 40)
##   var arrays := m.mesh({"bounds": AABB(...), "cell": 0.002, "fine": [["y", 0.0, 0.03, 0.001]], "triangles": 30000})
##   var dots := m.dots({...})            # the same points without triangles, scattered evenly: roots for hair
##   m.free_all()
##
## The shape text is plain GLSL with two functions. Lengths are metres, the inside is negative. The helpers of sdf_mesher_lib are there.
##   float map(vec3 p)
##   void paint(inout Point o)   reads o.p o.n, may set o.along (lie of the fur) o.color o.custom0 o.custom1 o.uv, adds to weight_of[bone]
## paint must not call map (that doubles the compile time). It gets "sky" (0 in a furrow .. 1 open), "soft" (a normal without small folds) and
## the numbers that map left in more[].
## One text can hold several shapes: PART is the number given as "part" (0, 1, ...), one compiled program serves them all.

const PASSES := preload("res://src/gen/sdf_mesher.gdshaderinc")
const LIB := preload("res://src/gen/sdf_mesher_lib.gdshaderinc")
const ROOM := 1 << 21            ## most vertices of one raw mesh
const SKY := 0.005               ## how far above the skin "sky" looks, metres
const SOFT := 0.007              ## "soft" is the normal of the shape seen over this distance, small folds vanish in it

static var _rd: RenderingDevice  ## one device of our own for all meshers, so nothing waits for the picture

var _head := ""
var _pipes := {}                 ## pass number -> [shader, pipeline]
var _bufs: Array[RID] = []
var log_text := ""               ## how long every step took
var failed := false


## bones: how many bones paint may give weight to. extras: how many numbers map leaves in more[].
func _init(shape: String, bones := 1, extras := 1) -> void:
	_extras = maxi(extras, 1)
	_head = "#define BONES %d\n#define MORE %du\n%s\n" % [maxi(bones, 1), _extras, LIB.code] \
		+ "struct Point { vec3 p; vec3 n; vec3 along; vec4 color; vec4 custom0; vec4 custom1; vec4 uv; };\n" \
		+ "float weight_of[BONES];\nfloat more[MORE];\nfloat sky = 1.0;\nvec3 soft;\nint part_ = 0;\n#define PART part_\n" + shape + "\n"
	if _rd == null: _rd = RenderingServer.create_local_rendering_device()


func free_all() -> void:
	for p: Array in _pipes.values(): _rd.free_rid(p[0])
	_pipes.clear()


## Gives the arrays of a mesh (see Mesh.ARRAY_*). spec: bounds, cell, fine (list of [axis, from, to, cell]), triangles (0 = keep all), error (metres).
## part: which shape of the text. detail: list of {bounds, cell, triangles, error}, up to 4 boxes that get their own finer grid, and
## boxes in boxes. The pieces overlap a little at the borders.
func mesh(spec: Dictionary) -> Array:
	var list: Array[Dictionary] = []
	_pieces(spec, spec.get("part", 0), list)
	var jobs: Array[int] = []
	for s in list:
		s.raw = _surface(s, 0.0, true)
		if failed: break
		var want: int = s.get("triangles", 0)
		if want <= 0 or s.raw[1].size() <= want * 3: continue
		jobs.append(WorkerThreadPool.add_task(func() -> void: s.raw = simplify(s.raw[0], s.raw[1], want, s.get("error", 0.0004)), true))      # beside the next surface
	var t0 := Time.get_ticks_usec()
	for j in jobs: WorkerThreadPool.wait_for_task_completion(j)
	_note("wait for simplify", t0)
	if failed: return []
	var all := []
	for s in list:
		var a := paint(s.raw[0], s.part)
		if failed: return []
		a[Mesh.ARRAY_INDEX] = s.raw[1]
		all = a if all.is_empty() else joined(all, a)
	return all


## The boxes of a mesh in one list, the rough one first. Every box leaves out the finer boxes inside it.
func _pieces(spec: Dictionary, part: int, list: Array[Dictionary]) -> void:
	var s := spec.duplicate()
	var inner: Array = spec.get("detail", [])
	s.part = part
	s.erase("detail")
	s.holes = inner.map(func(d: Dictionary) -> AABB: return (d.bounds as AABB).grow(-1.6 * float(spec.cell)))
	list.append(s)
	for d: Dictionary in inner: _pieces(d, part, list)


## Points spread over the surface, one for each cell of the grid that the surface crosses.
func dots(spec: Dictionary) -> Array:
	var raw := _surface(spec, spec.get("scatter", 1.0), false)
	return [] if failed else paint(raw[0], spec.get("part", 0))


## Moves points onto the surface, each along the slope of the shape.
func settle(pos: PackedVector3Array, part := 0, step := 0.0002) -> PackedVector3Array:
	_step = step
	_part = part
	var v4 := PackedVector4Array()
	for p in pos: v4.append(Vector4(p.x, p.y, p.z, 0.004))
	var vb := _buffer(v4.size() * 16, v4.to_byte_array())
	_settle(vb, v4.size(), 12)
	if failed: return _clear([]) as PackedVector3Array
	var out := PackedVector3Array()
	for p in _rd.buffer_get_data(vb).to_vector4_array(): out.append(Vector3(p.x, p.y, p.z))
	_clear([])
	return out


## Fewer triangles, the shape stays within the error (metres).
static func simplify(pos: PackedVector3Array, ids: PackedInt32Array, triangles: int, error: float) -> Array:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = pos
	a[Mesh.ARRAY_INDEX] = ids
	var st := SurfaceTool.new()
	st.create_from_arrays(a)
	var box := AABB(pos[0], Vector3.ZERO)
	for i in range(0, pos.size(), 97): box = box.expand(pos[i])
	var less := st.generate_lod(error / maxf(box.get_longest_axis_size(), 0.001), mini(triangles * 3, ids.size()))
	var to := PackedInt32Array()
	to.resize(pos.size())
	var kept := PackedVector3Array()
	var n := 0
	for i in less.size():
		var v := less[i]
		if to[v] == 0:
			kept.append(pos[v])
			n += 1
			to[v] = n
		less[i] = to[v] - 1
	return [kept, less]


## Colours, directions and bone weights at any points of the surface.
func paint(pos: PackedVector3Array, part := 0) -> Array:
	var t0 := Time.get_ticks_usec()
	_part = part
	var n := pos.size()
	var v4 := PackedVector4Array()
	v4.resize(n)
	for i in n: v4[i] = Vector4(pos[i].x, pos[i].y, pos[i].z, 0.0)
	var vb := _buffer(n * 16, v4.to_byte_array())
	var rb := _buffer(n * 34 * 4)
	var sb := _buffer(n * 20)
	var kb := _buffer(n * (_extras + 1) * 4)
	var wide_a := _buffer(n * 20)
	var wide_b := _buffer(n * 20)
	_ask(vb, wide_a, n, kb, SOFT)
	_ask(vb, wide_b, n, kb, -SOFT)
	_ask(vb, sb, n, kb, _step)
	_run(1, {0: vb, 1: sb, 3: vb, 7: kb}, Vector4i(256, 256, ceili(n / 65536.0), n), Vector4(SKY, _step, 0, 0), Vector3i(64, 64, ceili(n / 262144.0)), 2)
	_run(5, {1: sb, 3: vb, 6: rb, 7: kb, 8: wide_a, 9: wide_b}, Vector4i(0, 0, 0, n), Vector4(0, _step, 0, 0), Vector3i(ceili(n / 64.0), 1, 1))
	if failed: return _clear([])
	var b := _rd.buffer_get_data(rb)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	var q := n * 16
	a[Mesh.ARRAY_VERTEX] = b.slice(0, n * 12).to_vector3_array()
	a[Mesh.ARRAY_NORMAL] = b.slice(n * 12, n * 24).to_vector3_array()
	var at := n * 24
	a[Mesh.ARRAY_TANGENT] = b.slice(at, at + q).to_float32_array()
	a[Mesh.ARRAY_COLOR] = b.slice(at + q, at + q * 2).to_color_array()
	a[Mesh.ARRAY_CUSTOM0] = b.slice(at + q * 2, at + q * 3).to_float32_array()
	a[Mesh.ARRAY_CUSTOM1] = b.slice(at + q * 3, at + q * 4).to_float32_array()
	a[Mesh.ARRAY_WEIGHTS] = b.slice(at + q * 4, at + q * 5).to_float32_array()
	a[Mesh.ARRAY_BONES] = b.slice(at + q * 5, at + q * 6).to_int32_array()
	_note("paint %d" % n, t0)
	return _clear(a)


## Two meshes in one.
static func joined(a: Array, b: Array) -> Array:
	var n: int = a[Mesh.ARRAY_VERTEX].size()
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	for k in Mesh.ARRAY_MAX:
		if a[k] == null or b[k] == null: continue
		var both: Variant = a[k].duplicate()
		if k == Mesh.ARRAY_INDEX:
			for i: int in b[k]: both.append(i + n)
		else:
			both.append_array(b[k])
		out[k] = both
	return out


## The format flags that go with these arrays: custom0 and custom1 hold four floats each.
static func flags() -> int:
	return (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)


## Keeps the result of a slow maker in user://cache. key: everything that changes the result, for example all shader texts.
static func kept(title: String, key: String, make: Callable) -> Variant:
	var v: Variant = held(title, key)
	if v == null:
		v = make.call()
		hold(title, key, v)
	return v


## The kept result or null. May be called from any thread, like hold.
static func held(title: String, key: String) -> Variant:
	if World.web: return WebPack.get_var(title)              # the browser has no script texts and no card that could make it: the pack knows it by its name alone
	if WebBake.on: WebBake.used[title] = _place(title, key)
	var f := FileAccess.open(_place(title, key), FileAccess.READ)
	var v: Variant = f.get_var() if f else null
	return null if v is Dictionary and v.is_empty() or v is PackedByteArray and v.is_empty() else v          # an empty shape comes from a start without a graphics card


static func hold(title: String, key: String, v: Variant) -> void:
	var file := _place(title, key)
	Keep.write(file, func(f: FileAccess) -> void: f.store_var(v))
	Keep.only(file, title + "_")


## The programs of the mesher are part of every name: whoever changes them gets new shapes.
static func _place(title: String, key: String) -> String: return "user://cache/%s_%s.bin" % [title, (key + PASSES.code + LIB.code).md5_text().left(12)]


# --- the work ---
var _step := 0.0002
var _part := 0
var _extras := 1

func _surface(spec: Dictionary, scatter: float, faces: bool) -> Array:
	var t0 := Time.get_ticks_usec()
	var box: AABB = spec.bounds
	var xs := _axis("x", box.position.x, box.end.x, spec)
	var ys := _axis("y", box.position.y, box.end.y, spec)
	var zs := _axis("z", box.position.z, box.end.z, spec)
	var g := Vector4i(xs.size(), ys.size(), zs.size(), 0)
	var total := g.x * g.y * g.z
	_step = spec.get("step", 0.0002)
	_part = spec.get("part", 0)
	var line := PackedFloat32Array()
	line.append_array(xs)
	line.append_array(ys)
	line.append_array(zs)
	var holes: Array = spec.get("holes", [])
	for i in 4:
		var h: AABB = holes[i] if i < holes.size() else AABB(Vector3.ONE * 9e9, Vector3.ZERO)
		line.append_array([h.position.x, h.position.y, h.position.z, h.end.x, h.end.y, h.end.z])
	var ab := _buffer(line.size() * 4, line.to_byte_array())
	var fb := _buffer(total * 4)
	var cb := _buffer(total * 4)
	var room := clampi(total / 4, 4096, ROOM)              # large buffers cost time, and a surface never crosses a quarter of the cells
	var vb := _buffer(room * 16)
	var zero := PackedByteArray()
	zero.resize(16)
	var nb := _buffer(16, zero)
	var kb := _buffer(16)
	var groups := Vector3i(ceili(g.x / 4.0), ceili(g.y / 4.0), ceili(g.z / 4.0))
	_run(1, {0: ab, 1: fb, 3: vb, 7: kb}, g, Vector4.ZERO, groups)
	_run(2, {0: ab, 1: fb, 2: cb, 3: vb, 5: nb}, g, Vector4(scatter, 0, 0, room), groups)
	var ib := RID()
	if faces:
		ib = _buffer(room * 24)
		_run(3, {1: fb, 2: cb, 4: ib, 5: nb}, g, Vector4(0, 0, 0, room * 6), groups)
	if failed: return _clear([])
	var count := _rd.buffer_get_data(nb).to_int32_array()
	if count[0] == 0 or count[0] > room or count[1] > room * 6:
		push_error("SdfMesher: %d vertices, %d indices in a grid of %s" % [count[0], count[1], g])
		failed = true
		return _clear([])
	_settle(vb, count[0], 5)
	if failed: return _clear([])
	var p4 := _rd.buffer_get_data(vb, 0, count[0] * 16).to_vector4_array()
	var pos := PackedVector3Array()
	pos.resize(p4.size())
	for i in p4.size(): pos[i] = Vector3(p4[i].x, p4[i].y, p4[i].z)
	var ids := _rd.buffer_get_data(ib, 0, count[1] * 4).to_int32_array() if faces else PackedInt32Array()
	_note("surface %d x %d x %d, %d vertices, %d triangles" % [g.x, g.y, g.z, count[0], count[1] / 3], t0)
	return _clear([pos, ids])


func _settle(vertices: RID, n: int, turns: int) -> void:
	var sb := _buffer(n * 20)
	var kb := _buffer(n * (_extras + 1) * 4)
	for turn in turns:
		_ask(vertices, sb, n, kb, _step)
		_run(4, {1: sb, 3: vertices}, Vector4i(0, 0, 0, n), Vector4(0, _step, 0, 0), Vector3i(ceili(n / 64.0), 1, 1))


## Distances around every vertex: five for each, into the buffer "to".
func _ask(vertices: RID, to: RID, n: int, known: RID, step: float) -> void:
	var g := Vector4i(256, 256, ceili(n * 5 / 65536.0), n)
	_run(1, {0: vertices, 1: to, 3: vertices, 7: known}, g, Vector4(0, step, 0, 0), Vector3i(64, 64, ceili(g.z / 4.0)), 1)


## The grid lines of one axis. They stand closer together where "fine" says so.
func _axis(axis: String, from: float, to: float, spec: Dictionary) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var x := from
	while x < to:
		out.append(x)
		var s: float = spec.cell
		for f: Array in spec.get("fine", []):
			if f[0] == axis: s = minf(s, f[3] + 0.18 * maxf(maxf(f[1] - x, x - f[2]), 0.0))
		x += s
	out.append(x)
	out.append(x + spec.cell)
	return out


func _run(pass_no: int, buffers: Dictionary, grid: Vector4i, misc: Vector4, groups: Vector3i, ask := 0) -> void:
	if failed or not _pipe(pass_no): return
	var list: Array[RDUniform] = []
	for binding: int in buffers:
		var u := RDUniform.new()
		u.uniform_type = RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER
		u.binding = binding
		u.add_id(buffers[binding])
		list.append(u)
	var uset := _rd.uniform_set_create(list, _pipes[pass_no][0], 0)
	var push := PackedInt32Array([grid.x, grid.y, grid.z, grid.w]).to_byte_array()
	push.append_array(PackedFloat32Array([misc.x, misc.y, misc.z, misc.w]).to_byte_array())
	push.append_array(PackedInt32Array([_part, ask, 0, 0]).to_byte_array())
	var c := _rd.compute_list_begin()
	_rd.compute_list_bind_compute_pipeline(c, _pipes[pass_no][1])
	_rd.compute_list_bind_uniform_set(c, uset, 0)
	_rd.compute_list_set_push_constant(c, push, push.size())
	_rd.compute_list_dispatch(c, groups.x, groups.y, groups.z)
	_rd.compute_list_end()
	_rd.submit()
	_rd.sync()
	_rd.free_rid(uset)


func _pipe(pass_no: int) -> bool:
	if _pipes.has(pass_no): return true
	var t0 := Time.get_ticks_usec()
	var src := RDShaderSource.new()
	src.source_compute = "#version 450\n#extension GL_EXT_control_flow_attributes : enable\n#define PASS %d\n%s%s" % [pass_no, _head, PASSES.code]
	var spirv := _rd.shader_compile_spirv_from_source(src)
	if spirv.compile_error_compute != "":
		var lines := src.source_compute.split("\n")
		var said := spirv.compile_error_compute
		for part in said.split("\n"):
			var bits := part.split(":")
			if bits.size() > 2 and bits[2].strip_edges().is_valid_int() or bits.size() > 1 and bits[1].strip_edges().is_valid_int():
				var ln := int(bits[2]) if bits.size() > 2 and bits[2].strip_edges().is_valid_int() else int(bits[1])
				if ln > 0 and ln <= lines.size(): said += "\n  line %d: %s" % [ln, lines[ln - 1].strip_edges()]
				break
		push_error("SdfMesher pass %d: %s" % [pass_no, said])
		failed = true
		return false
	var shader := _rd.shader_create_from_spirv(spirv)
	_pipes[pass_no] = [shader, _rd.compute_pipeline_create(shader)]
	_note("compile %d" % pass_no, t0)
	return true


func _buffer(bytes: int, data := PackedByteArray()) -> RID:
	var b := _rd.storage_buffer_create(bytes, data)
	_bufs.append(b)
	return b


func _clear(back: Array) -> Array:
	for b in _bufs: _rd.free_rid(b)
	_bufs.clear()
	return back


func _note(what: String, since: int) -> void:
	log_text += "%s %.0f ms, " % [what, (Time.get_ticks_usec() - since) / 1000.0]
