class_name LivingKit
extends Kit
## A Kit that remembers. The first start works out all parts and keeps the finished meshes in user://cache/living. Later starts skip that work: the same code runs, but every part
## only says which material it uses, and place() takes the meshes from the file. A changed script makes new files (the text of all scripts that matter is part of the name).
##   var k := LivingKit.start("Sofa", at)
##   k.box(...)                          # as with Kit
##   k.quiet = true                      # the next parts are too small to miss their shadow
##   k.ghost = true                      # the next parts are only a shadow: a plain post instead of 100 turns of rope
##   k.place(root)                       # a node with the name of the kit
## LivingKit.new() without start() keeps nothing (for things that stand somewhere else every time).
## All materials throw their shadow through one second mesh. A shadow pass draws every surface on its own, and the sun and every lamp have several passes, so six materials would cost six draw calls in each.

const DIR := "user://cache/living/"
const CLEAR: Array[StringName] = [&"glass", &"frosted_glass", &"glow"]      ## materials that let light through
const SOURCES: Array[String] = ["res://src/gen/kit.gd", "res://src/house/rooms/living.gd"]

var quiet := false
var ghost := false
var known := false                         ## the meshes are in the cache, parts do nothing
var _title := ""
var _mats: Array[Material] = []            ## in the order of their first use, the file knows them by this number
var _quiet := []                           ## [material, first triangle, last triangle + 1]
var _ghost_v := PackedVector3Array()
var _ghost_tri := PackedVector3Array()
static var _hash := ""
static var _fresh := World.arg("fresh") != ""      ## --fresh=1 measures the first start: nothing is read from the cache and nothing is written
static var _shade: StandardMaterial3D


static func start(title: String, at := Transform3D.IDENTITY) -> LivingKit:
	var k := LivingKit.new()
	k._title = title
	k.frame = at
	k.known = WebPack.has("living_" + title) if World.web else not _fresh and FileAccess.file_exists(k._file())
	if WebBake.on: WebBake.used["living_" + title] = k._file()
	return k


## Scripts have changed while the game runs (live bench): look at them again.
static func forget() -> void:
	_hash = ""


func _file() -> String:
	if _hash == "":
		var text := Engine.get_version_info().string as String
		var list := SOURCES.duplicate()
		for f in DirAccess.get_files_at("res://src/house/furniture"):
			if f.begins_with("living_") and f.ends_with(".gd"): list.append("res://src/house/furniture/" + f)
		for f in list: text += FileAccess.get_file_as_string(f)
		if list.size() == SOURCES.size(): text += str(FileAccess.get_modified_time(OS.get_executable_path()))      # an exported game has no script texts
		_hash = text.md5_text().left(10)
	return DIR + "%s_%s.mesh" % [_title, _hash]


# =====================================================================  parts
## Every part says its material first, also when nothing is kept yet: so the numbers of the materials are the same in both cases.
func _note(mat: Variant) -> Material:
	var m: Material = mat if mat is Material else Mats.of(mat)
	if not ghost and not _mats.has(m): _mats.append(m)
	return m


## For code that works out much before it calls a part: `if k.known: return k.only(material)`.
func only(mat: Variant) -> void:
	_note(mat)


func raw(mat: Variant, xf: Transform3D, v: PackedVector3Array, n: PackedVector3Array, t: PackedVector4Array, uv: PackedVector2Array, tri: PackedVector3Array) -> void:
	var m := _note(mat)
	if known: return
	if ghost:
		_ghost_tri.append_array(Transform3D(Basis.IDENTITY, Vector3.ONE * _ghost_v.size()) * tri)
		_ghost_v.append_array(xf * v)
		return
	var from := (_bufs[m] as Buf).tri.size() if _bufs.has(m) else 0
	super(m, xf, v, n, t, uv, tri)
	if quiet: _quiet.append([m, from, from + tri.size()])


func box(size: Vector3, at: Variant, mat: Variant, bevel := -1.0) -> void:
	_note(mat)
	if not known: super(size, at, mat, bevel)

func lathe(profile: Array, at: Variant, mat: Variant, round := 0.0015, sides := 0) -> void:
	_note(mat)
	if not known: super(profile, at, mat, round, sides)

func tube(points: Array, radius: Variant, at: Variant, mat: Variant, smooth := true, cap := 1, sides := 0) -> void:
	_note(mat)
	if not known: super(points, radius, at, mat, smooth, cap, sides)

func extrude(outline: Array, depth: float, at: Variant, mat: Variant, bevel := 0.002, turn_grain := false) -> void:
	_note(mat)
	if not known: super(outline, depth, at, mat, bevel, turn_grain)

func trim(profile: Array, path: Array, up: Vector3, mat: Variant, closed := false, round := 0.0012) -> void:
	_note(mat)
	if not known: super(profile, path, up, mat, closed, round)

func sheet(nu: int, nv: int, f: Callable, at: Variant, mat: Variant, size := Vector2.ONE, thick := 0.0) -> void:
	_note(mat)
	if not known: super(nu, nv, f, at, mat, size, thick)

func pillow(size: Vector3, at: Variant, mat: Variant, piping := 0.0, border := 0.0, plump := 1.0, piping_mat: Variant = null) -> void:
	_note(mat)
	if piping > 0.0 and piping_mat != null: _note(piping_mat)
	if not known: super(size, at, mat, piping, border, plump, piping_mat)


# =====================================================================  results
## Puts the finished piece into the room.
func place(parent: Node, title := "") -> MeshInstance3D:
	var d := _load() if known else _finish()
	var list: Array = d.seen
	var m := ArrayMesh.new()
	for i in list.size():
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = list[i][1]
		a[Mesh.ARRAY_NORMAL] = list[i][2]
		a[Mesh.ARRAY_TANGENT] = list[i][3]
		a[Mesh.ARRAY_TEX_UV] = list[i][4]
		a[Mesh.ARRAY_COLOR] = list[i][5]
		a[Mesh.ARRAY_INDEX] = list[i][6]
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		m.surface_set_material(i, _mats[list[i][0]])
	var node := _instance(m, title if title != "" else _title, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	parent.add_child(node)
	if (d.dark[0] as PackedVector3Array).is_empty(): return node
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = d.dark[0]
	a[Mesh.ARRAY_INDEX] = d.dark[1]
	var s := ArrayMesh.new()
	s.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	if _shade == null:
		_shade = StandardMaterial3D.new()
		_shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_shade.cull_mode = BaseMaterial3D.CULL_DISABLED              # cloth and leaves have one side only
	s.surface_set_material(0, _shade)
	var shadow := _instance(s, "Shadow", GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
	if Kit.keep: shadow.set_meta(&"dark", d.dark)
	node.add_child(shadow)
	return node


static func _instance(m: Mesh, title: String, shadow: GeometryInstance3D.ShadowCastingSetting) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.name = title
	i.mesh = m
	i.gi_mode = GeometryInstance3D.GI_MODE_DISABLED        # bounce light comes from the solid boxes, not from the detailed mesh
	i.cast_shadow = shadow
	return i


func _finish() -> Dictionary:
	var seen := []
	var v := _ghost_v
	var tri := _ghost_tri
	for m: Material in _bufs:
		var b: Buf = _bufs[m]
		seen.append([_mats.find(m), b.v, b.n, b.t.to_byte_array().to_float32_array(), b.uv, b.c, _index(b.tri)])
		if m.resource_name in CLEAR: continue
		var from := 0
		var keep := PackedVector3Array()
		for q: Array in _quiet:
			if q[0] != m: continue
			keep.append_array(b.tri.slice(from, q[1]))
			from = q[2]
		keep.append_array(b.tri.slice(from))
		if keep.is_empty(): continue
		tri.append_array(Transform3D(Basis.IDENTITY, Vector3.ONE * v.size()) * keep)
		v.append_array(b.v)
	var d := {"seen": seen, "dark": [v, _index(tri)], "materials": _mats.size()}
	if _title == "" or _fresh or World.web: return d
	Keep.write(_file(), func(f: FileAccess) -> void: f.store_var(d), true)
	Keep.only(_file(), _title + "_")
	return d


func _load() -> Dictionary:
	if World.web: return WebPack.get_var("living_" + _title)
	var f := FileAccess.open_compressed(_file(), FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	var d: Variant = f.get_var() if f else null
	if d is Dictionary and d.get("materials", -1) == _mats.size(): return d
	push_warning("The kept mesh %s does not fit, it is made again at the next start" % _file())
	f = null
	DirAccess.remove_absolute(_file())
	return {"seen": [], "dark": [PackedVector3Array(), PackedInt32Array()]}


static func _index(tri: PackedVector3Array) -> PackedInt32Array:
	return PackedInt32Array(Array(tri.to_byte_array().to_float32_array()))
