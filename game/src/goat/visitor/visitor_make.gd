class_name VisitorMake
extends RefCounted
## Makes the meshes of the man in the chimney (shaders/goat/visitor.gdshaderinc) and keeps them in user://cache. Nothing of Robin's own meshes is touched: the shape of Robin is only used as a part of this one.
##   VisitorMake.parts()  skin eyes extras glass hair fuzz wear shade cap cap_fuzz boot boot_shade: surfaces for HumanMake.mesh()

const VERSION := 1
const SHAPE := preload("res://shaders/goat/visitor.gdshaderinc")
const MID := Vector3(0, 1606, -78)
const COAT_BOX := AABB(Vector3(-0.60, 0.62, -0.365), Vector3(1.20, 0.90, 0.625))

const SPECS := {
	"glove_r": {"part": 20, "bounds": AABB(Vector3(0.405, 0.780, -0.150), Vector3(0.260, 0.270, 0.210)), "cell": 0.0026, "triangles": 4000, "error": 0.0006},
	"glove_l": {"part": 20, "bounds": AABB(Vector3(-0.665, 0.780, -0.150), Vector3(0.260, 0.270, 0.210)), "cell": 0.0026, "triangles": 4000, "error": 0.0006},
	"coat": {"part": 21, "bounds": COAT_BOX, "cell": 0.0060, "triangles": 13000, "error": 0.0016},
	"wool": {"part": 22, "bounds": COAT_BOX, "cell": 0.0055, "triangles": 13000, "error": 0.0016},
	"belt": {"part": 23, "bounds": AABB(Vector3(-0.28, 0.94, -0.355), Vector3(0.56, 0.125, 0.56)), "cell": 0.0034, "triangles": 5000, "error": 0.0003},
	"buckle": {"part": 30, "bounds": AABB(Vector3(-0.075, 0.94, -0.375), Vector3(0.155, 0.125, 0.09)), "cell": 0.0016, "triangles": 3500, "error": 0.0002},
	"breeches": {"part": 24, "bounds": AABB(Vector3(-0.330, 0.315, -0.200), Vector3(0.660, 0.665, 0.400)), "cell": 0.0062, "triangles": 6000, "error": 0.0016},
	"boot_r": {"part": 25, "bounds": AABB(Vector3(0.050, -0.004, -0.200), Vector3(0.240, 0.410, 0.330)), "cell": 0.0036, "triangles": 6000, "error": 0.0008},
	"boot_l": {"part": 25, "bounds": AABB(Vector3(-0.290, -0.004, -0.200), Vector3(0.240, 0.410, 0.330)), "cell": 0.0036, "triangles": 6000, "error": 0.0008},
	"beard": {"part": 26, "bounds": AABB(Vector3(-0.115, 1.330, -0.200), Vector3(0.230, 0.330, 0.320)), "cell": 0.0032, "triangles": 11000, "error": 0.0009},
	"cap": {"part": 27, "bounds": AABB(Vector3(-0.115, 0.020, -0.120), Vector3(0.270, 0.240, 0.260)), "cell": 0.0036, "triangles": 6000, "error": 0.0008},
	"cap_wool": {"part": 28, "bounds": AABB(Vector3(-0.125, 0.010, -0.140), Vector3(0.250, 0.150, 0.280)), "cell": 0.0030, "triangles": 9000, "error": 0.0005},
	"bobble": {"part": 29, "bounds": AABB(Vector3(0.070, 0.040, 0.070), Vector3(0.090, 0.090, 0.100)), "cell": 0.0028, "triangles": 2500, "error": 0.0005},
	"lone": {"part": 31, "bounds": AABB(Vector3(-0.120, -0.004, -0.240), Vector3(0.220, 0.410, 0.330)), "cell": 0.0036, "triangles": 6000, "error": 0.0008},
}
const WEAR := ["glove_r", "glove_l", "coat", "wool", "belt", "buckle", "breeches", "boot_r", "boot_l", "beard"]
const SHADE := {"coat": [0.012, 1500], "wool": [0.011, 1400], "breeches": [0.012, 900], "boot_r": [0.010, 500], "boot_l": [0.010, 500], "glove_r": [0.006, 500], "glove_l": [0.006, 500], "beard": [0.009, 700]}

static var log_text := ""


static func parts() -> Dictionary:
	log_text = ""
	var shape := _shape() + str(SPECS) + str(SHADE) + _text("res://src/gen/sdf_mesher.gd") + _text("res://src/goat/visitor/visitor_hair.gd") + _text("res://src/human/human_hair.gd") + "%d" % VERSION
	var m: Array = [null]
	var tool := func() -> SdfMesher:
		if m[0] == null: m[0] = SdfMesher.new(_shape(), HumanBones.order.size(), 4)
		return m[0]
	var makers := {
		"skin": func() -> Array: return tool.call().mesh(HumanMake.SPECS.head),
		"wear": func() -> Array: return _joined(tool.call(), WEAR),
		"shade": func() -> Array: return _shadow(tool.call()),
		"cap": func() -> Array: return _joined(tool.call(), ["cap", "cap_wool", "bobble"]),
		"boot": func() -> Array: return _joined(tool.call(), ["lone"]),
		"hair": func() -> Array: return VisitorHair.hair(tool.call()),
		"fuzz": func() -> Array: return VisitorHair.fuzz(tool.call(), ["wool"]),
		"cap_fuzz": func() -> Array: return VisitorHair.fuzz(tool.call(), ["cap_wool", "bobble"]),
		"eyes": func() -> Array: return HumanFace.eyes(),
		"extras": func() -> Array: return _glasses(HumanExtras.make()[0]),
		"glass": func() -> Array: return _glasses(HumanExtras.make()[1]),
	}
	var out := {}
	var lock := Mutex.new()
	var jobs: Array[int] = []
	for title: String in makers:
		jobs.append(WorkerThreadPool.add_task(func() -> void:
			var v: Variant = SdfMesher.held("visitor_" + title, shape)
			if v == null: return
			lock.lock()
			out[title] = v
			lock.unlock(), true))
	for j in jobs: WorkerThreadPool.wait_for_task_completion(j)
	jobs.clear()
	for title: String in makers:
		if out.has(title): continue
		var t0 := Time.get_ticks_usec()
		var a: Array = makers[title].call()
		if a.is_empty(): continue
		if title in ["cap", "boot", "cap_fuzz"]:                 # they lie in the space of their own node
			a[Mesh.ARRAY_BONES] = null
			a[Mesh.ARRAY_WEIGHTS] = null
		var s := HumanMake.pack(a, {"skin": "skin", "wear": "wear", "cap": "wear", "boot": "wear", "shade": "shadow"}.get(title, ""))
		out[title] = s
		log_text += "%s %.2f s, " % [title, (Time.get_ticks_usec() - t0) / 1e6]
		jobs.append(WorkerThreadPool.add_task(func() -> void: SdfMesher.hold("visitor_" + title, shape, s)))
	for j in jobs: WorkerThreadPool.wait_for_task_completion(j)
	if m[0]:
		log_text += (m[0] as SdfMesher).log_text if (m[0] as SdfMesher).failed else ""
		(m[0] as SdfMesher).free_all()
	return out


static func _joined(m: SdfMesher, names: Array) -> Array:
	var all := []
	for n: String in names:
		var a := m.mesh(SPECS[n])
		if a.is_empty(): return []
		all = a if all.is_empty() else SdfMesher.joined(all, a)
	return all


## One plain mesh of everything that throws the shadow, with the head and the cap.
static func _shadow(m: SdfMesher) -> Array:
	var all := m.mesh({"part": 10, "bounds": AABB(Vector3(-0.125, 1.340, -0.150), Vector3(0.250, 0.420, 0.350)), "cell": 0.007, "triangles": 900, "error": 0.0022})
	for n: String in SHADE:
		all = SdfMesher.joined(all, m.mesh({"part": int(SPECS[n].part) + 20, "bounds": SPECS[n].bounds, "cell": SHADE[n][0], "triangles": SHADE[n][1], "error": 0.0025}))
	return all


## Robin's glasses, but smaller, of thin gold and low on the nose. The watch stays at home.
static func _glasses(a: Array) -> Array:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var c: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]
	for i in v.size():
		var kind := roundi(c[i * 4 + 3])
		var h := v[i] * 1000.0 - MID
		if kind in [HumanExtras.TOOTH, HumanExtras.GUM, HumanExtras.TONGUE] or v[i].y < 1.54: continue
		var s := signf(h.x)
		if h.z < -10.0:
			var e := Vector3(absf(h.x), h.y, h.z) - HumanExtras.LENS_AT
			e = e * 0.80 + HumanExtras.LENS_AT + Vector3(-1.0, -9.0, -8.5)
			if absf(h.x) < 12.0: e.x = absf(h.x) * 1.15
			h = Vector3(e.x * s, e.y, e.z)
		else: h += Vector3(3.0 * s, lerpf(-7.0, 0.0, smoothstep(-10.0, 90.0, h.z)), 0.0)
		v[i] = (h + MID) * 0.001
		if kind == HumanExtras.HORN: c[i * 4 + 3] = HumanExtras.METAL
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_CUSTOM0] = c
	return a


static func _shape() -> String:
	return HumanBones.glsl() + HumanMake.FACE.code + HumanMake.CLOTH.code \
		+ HumanMake.SHAPE.code.replace("float map(vec3 p)", "float robin_map(vec3 p)").replace("void paint(inout Point o)", "void robin_paint(inout Point o)") + SHAPE.code


static func _text(script: String) -> String: return (load(script) as GDScript).source_code
