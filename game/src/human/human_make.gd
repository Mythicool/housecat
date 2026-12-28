class_name HumanMake
extends RefCounted
## Makes the meshes of Robin and keeps them in user://cache. The shape is written in shaders/human/shape.gdshaderinc.

const VERSION := 2               ## raise it when the numbers in this file change
const FACE := preload("res://shaders/human/face.gdshaderinc")
const CLOTH := preload("res://shaders/human/cloth.gdshaderinc")
const SHAPE := preload("res://shaders/human/shape.gdshaderinc")
const FORMAT := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)

## What Robin can wear, and which pieces belong to it.
const OUTFITS := {
	"day": ["sweater", "trousers", "sock_r", "sock_l"],
	"pyjama": ["shirt", "bottoms", "sock_r", "sock_l"],
	"robe": ["robe", "collar", "legs", "sock_r", "sock_l"],
}

## What SdfMesher needs for each piece. Metres.
const SPECS := {
	"head": {"part": 0, "bounds": AABB(Vector3(-0.162, 1.340, -0.136), Vector3(0.324, 0.390, 0.252)), "cell": 0.0034, "triangles": 9500, "error": 0.0004, "detail": [
		{"bounds": AABB(Vector3(-0.0620, 1.466, -0.130), Vector3(0.124, 0.176, 0.088)), "cell": 0.0012, "triangles": 15000, "error": 0.00010, "detail": [
			{"bounds": AABB(Vector3(-0.0500, 1.5935, -0.0950), Vector3(0.100, 0.0270, 0.0260)), "cell": 0.00055, "triangles": 13000, "error": 0.00004},
			{"bounds": AABB(Vector3(-0.0300, 1.5250, -0.1080), Vector3(0.060, 0.0220, 0.0420)), "cell": 0.00042, "triangles": 9000, "error": 0.00005}]},
		{"bounds": AABB(Vector3(-0.0960, 1.555, -0.018), Vector3(0.034, 0.080, 0.052)), "cell": 0.0011, "triangles": 3500, "error": 0.00012},
		{"bounds": AABB(Vector3(0.0620, 1.555, -0.018), Vector3(0.034, 0.080, 0.052)), "cell": 0.0011, "triangles": 3500, "error": 0.00012}]},
	"hand_r": {"part": 1, "bounds": AABB(Vector3(0.420, 0.795, -0.135), Vector3(0.230, 0.270, 0.180)), "cell": 0.0013, "triangles": 9000, "error": 0.00014},
	"hand_l": {"part": 1, "bounds": AABB(Vector3(-0.650, 0.795, -0.135), Vector3(0.230, 0.270, 0.180)), "cell": 0.0013, "triangles": 9000, "error": 0.00014},
	"sweater": {"part": 2, "bounds": AABB(Vector3(-0.590, 0.850, -0.170), Vector3(1.180, 0.640, 0.340)), "cell": 0.0046, "triangles": 24000, "error": 0.0006, "detail": [
		{"bounds": AABB(Vector3(-0.535, 0.985, -0.095), Vector3(0.150, 0.130, 0.130)), "cell": 0.0021, "triangles": 3500, "error": 0.0003},
		{"bounds": AABB(Vector3(0.415, 0.925, -0.105), Vector3(0.150, 0.130, 0.130)), "cell": 0.0021, "triangles": 3500, "error": 0.0003}]},
	"trousers": {"part": 3, "bounds": AABB(Vector3(-0.290, 0.090, -0.140), Vector3(0.580, 0.935, 0.300)), "cell": 0.0046, "triangles": 17000, "error": 0.0006},
	"sock_r": {"part": 4, "bounds": AABB(Vector3(0.105, -0.004, -0.185), Vector3(0.150, 0.226, 0.305)), "cell": 0.0024, "triangles": 5000, "error": 0.0004},
	"sock_l": {"part": 4, "bounds": AABB(Vector3(-0.255, -0.004, -0.185), Vector3(0.150, 0.226, 0.305)), "cell": 0.0024, "triangles": 5000, "error": 0.0004},
	"shirt": {"part": 5, "bounds": AABB(Vector3(-0.590, 0.795, -0.180), Vector3(1.180, 0.710, 0.360)), "cell": 0.0046, "triangles": 17000, "error": 0.0007, "detail": [
		{"bounds": AABB(Vector3(-0.140, 1.200, -0.180), Vector3(0.280, 0.305, 0.300)), "cell": 0.0023, "triangles": 9000, "error": 0.00032}]},
	"collar": {"part": 5, "bounds": AABB(Vector3(-0.100, 1.330, -0.160), Vector3(0.200, 0.175, 0.265)), "cell": 0.0023, "triangles": 7000, "error": 0.0003},
	"bottoms": {"part": 6, "bounds": AABB(Vector3(-0.315, 0.045, -0.150), Vector3(0.630, 0.980, 0.325)), "cell": 0.0050, "triangles": 16000, "error": 0.0006},
	"legs": {"part": 6, "bounds": AABB(Vector3(-0.315, 0.045, -0.150), Vector3(0.630, 0.815, 0.325)), "cell": 0.0050, "triangles": 14000, "error": 0.0006},
	"robe": {"part": 7, "bounds": AABB(Vector3(-0.600, 0.490, -0.200), Vector3(1.200, 1.015, 0.400)), "cell": 0.0052, "triangles": 19000, "error": 0.0008, "detail": [
		{"bounds": AABB(Vector3(-0.150, 0.985, -0.200), Vector3(0.300, 0.520, 0.330)), "cell": 0.0028, "triangles": 10000, "error": 0.0004}]},
}

static var log_text := ""
static var _made := {}           ## pieces that several outfits share
static var _tool: SdfMesher


static func mesher() -> SdfMesher:
	if _tool == null: _tool = SdfMesher.new(_shape(), HumanBones.order.size(), 4)
	return _tool


static func close() -> void:
	if _tool == null: return
	log_text += _tool.log_text
	_tool.free_all()
	_tool = null
	_made.clear()


## Every surface of Robin: skin eyes hair extras glass, and for each outfit "wear_day" (the clothes) and "shadow_day" (one plain mesh of everything that throws the shadow).
## What is in the cache is read on several cores, the rest is made. Call it from the main thread.
static func parts() -> Dictionary:
	log_text = ""
	var shape := _shape() + _text("res://src/gen/sdf_mesher.gd") + "%d" % VERSION
	var extras := HumanBones.glsl() + _text("res://src/human/human_extras.gd")
	var makers := {
		"skin": [shape + str(SPECS.head) + str(SPECS.hand_r), func() -> Array: return arrays(["head", "hand_r", "hand_l"])],
		"hair": [HumanBones.glsl() + FACE.code + SHAPE.code + _text("res://src/human/human_hair.gd"), func() -> Array: return HumanHair.finish(mesher())],
		"eyes": [HumanBones.glsl() + _text("res://src/human/human_face.gd"), func() -> Array: return HumanFace.eyes()],
		"extras": [extras, func() -> Array: return HumanExtras.make()[0]],
		"glass": [extras, func() -> Array: return HumanExtras.make()[1]],
	}
	for o: String in OUTFITS:
		var own := ""
		for n: String in OUTFITS[o]: own += str(SPECS[n])
		makers["wear_" + o] = [shape + own, func() -> Array: return arrays(OUTFITS[o])]
		makers["shadow_" + o] = [shape + own + "plain 2", func() -> Array: return shadow(o)]
	var out := {}
	var lock := Mutex.new()
	var jobs: Array[int] = []
	for title: String in makers:
		jobs.append(WorkerThreadPool.add_task(func() -> void:
			var v: Variant = SdfMesher.held("human_" + title, makers[title][0])
			if v == null: return
			lock.lock()
			out[title] = v
			lock.unlock(), true))
	for j in jobs: WorkerThreadPool.wait_for_task_completion(j)
	jobs.clear()
	var combing := -1 if out.has("hair") else WorkerThreadPool.add_task(HumanHair.comb, true)          # the longest piece of script work runs beside the rest
	for title: String in ["skin", "wear_day", "shadow_day", "wear_pyjama", "shadow_pyjama", "wear_robe", "shadow_robe", "eyes", "extras", "glass", "hair"]:
		if out.has(title): continue
		if title == "hair": WorkerThreadPool.wait_for_task_completion(combing)
		var t0 := Time.get_ticks_usec()
		var a: Array = makers[title][1].call()
		if a.is_empty(): continue
		# Cache the index buffers with Robin's original skinned surface. Leave the
		# fine hair strips, eyes, glasses and the other people's pack() calls alone.
		var kind := title.get_slice("_", 0)
		var lods := {}
		if kind in ["skin", "wear", "shadow"]:
			var edge := 0.0036 if kind == "shadow" else 0.002
			lods = Kit.distance_indices(a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_INDEX], edge)
		var s := pack(a, kind, lods)
		out[title] = s
		log_text += "%s %.2f s, " % [title, (Time.get_ticks_usec() - t0) / 1e6]
		jobs.append(WorkerThreadPool.add_task(func() -> void: SdfMesher.hold("human_" + title, makers[title][0], s)))
	for j in jobs: WorkerThreadPool.wait_for_task_completion(j)
	close()
	return out


## The arrays of one or more pieces as one.
static func arrays(pieces: Array) -> Array:
	var all := []
	for n: String in pieces:
		if not _made.has(n): _made[n] = mesher().mesh(SPECS[n])
		all = _with(all, _made[n])
	return all


## All pieces of an outfit without folds and a little thinner, with few triangles. They may stick in each other.
static func shadow(outfit: String) -> Array:
	const ROUGH := {"head": [0.0055, 1300], "hand_r": [0.0030, 700], "hand_l": [0.0030, 700], "sock_r": [0.0055, 260], "sock_l": [0.0055, 260]}
	var all := []
	for n: String in ["head", "hand_r", "hand_l"] + OUTFITS[outfit]:
		if n == "collar": continue
		var r: Array = ROUGH.get(n, [0.0095, 1500])
		var box: AABB = SPECS[n].bounds
		if n == "head": box = AABB(Vector3(-0.125, 1.340, -0.150), Vector3(0.250, 0.420, 0.350))
		if not _made.has("plain " + n): _made["plain " + n] = mesher().mesh({"part": int(SPECS[n].part) + 10, "bounds": box, "cell": r[0], "triangles": r[1], "error": 0.0022})
		all = _with(all, _made["plain " + n])
	return all


static func _with(all: Array, a: Array) -> Array:
	if a.is_empty(): return all
	return a if all.is_empty() else SdfMesher.joined(all, a)


## In the format of the graphics card, so that the cache can be read without any work.
## kind: "skin", "wear" and "shadow" leave out what their shaders do not ask for.
static func pack(a: Array, kind := "", lods := {}) -> Dictionary:
	const NEEDLESS := {"skin": [Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV], "wear": [Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_CUSTOM1],
		"shadow": [Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_COLOR, Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1]}
	var b := a.duplicate()
	for k: int in NEEDLESS.get(kind, []): b[k] = null
	if b[Mesh.ARRAY_CUSTOM1] != null:              # the normal of the rest pose
		var n: PackedVector3Array = b[Mesh.ARRAY_NORMAL]
		var to := PackedByteArray()
		to.resize(n.size() * 4)
		for i in n.size():
			for k in 3: to[i * 4 + k] = roundi(n[i][k] * 127.0 + 128.0)
		b[Mesh.ARRAY_CUSTOM1] = to
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b, [], lods, FORMAT)
	return (m.get("_surfaces") as Array)[0]


static func mesh(surface: Dictionary) -> ArrayMesh:
	var m := ArrayMesh.new()
	m.set("_surfaces", [surface])
	return m


static func _shape() -> String: return HumanBones.glsl() + FACE.code + CLOTH.code + SHAPE.code
static func _text(script: String) -> String: return (load(script) as GDScript).source_code
