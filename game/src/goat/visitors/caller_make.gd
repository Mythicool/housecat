class_name CallerMake
extends RefCounted
## Makes the meshes of the two people who ring the bell (shaders/goat/callers.gdshaderinc) and keeps them in user://cache. Robin's shape is only used as a part of theirs.
##   CallerMake.parts()   for "pat" and "alex" each: _skin _hair _wear _shade, and pat_cap (its own node), alex_coat, alex_coat_shade; eyes extras glass for both. Surfaces for HumanMake.mesh()

const VERSION := 1
const SHAPE := preload("res://shaders/goat/callers.gdshaderinc")
const TOP := AABB(Vector3(-0.475, 0.940, -0.225), Vector3(0.950, 0.570, 0.390))
const SLIM_TOP := AABB(Vector3(-0.565, 0.932, -0.155), Vector3(1.130, 0.590, 0.300))
const LEGS := AABB(Vector3(-0.330, 0.050, -0.225), Vector3(0.660, 1.440, 0.415))
const SLIM_LEGS := AABB(Vector3(-0.290, 0.062, -0.145), Vector3(0.580, 0.965, 0.315))
const FOOT_R := AABB(Vector3(0.112, -0.004, -0.178), Vector3(0.156, 0.224, 0.300))
const FOOT_L := AABB(Vector3(-0.268, -0.004, -0.178), Vector3(0.156, 0.224, 0.300))
const ARM_R := AABB(Vector3(0.300, 0.795, -0.140), Vector3(0.350, 0.440, 0.215))
const ARM_L := AABB(Vector3(-0.650, 0.795, -0.140), Vector3(0.350, 0.440, 0.215))

const SPECS := {
	"arm_r": {"part": 41, "bounds": ARM_R, "cell": 0.0016, "triangles": 9500, "error": 0.00016},
	"arm_l": {"part": 41, "bounds": ARM_L, "cell": 0.0016, "triangles": 9500, "error": 0.00016},
	"sweatshirt": {"part": 50, "bounds": TOP, "cell": 0.0048, "triangles": 16000, "error": 0.0007},
	"dungarees": {"part": 51, "bounds": LEGS, "cell": 0.0048, "triangles": 26000, "error": 0.0006, "detail": [
		{"bounds": AABB(Vector3(-0.132, 1.145, -0.218), Vector3(0.264, 0.340, 0.375)), "cell": 0.0026, "triangles": 17000, "error": 0.0002}]},
	"boot_r": {"part": 52, "bounds": FOOT_R, "cell": 0.0026, "triangles": 7000, "error": 0.0004},
	"boot_l": {"part": 52, "bounds": FOOT_L, "cell": 0.0026, "triangles": 7000, "error": 0.0004},
	"cap": {"part": 53, "bounds": AABB(Vector3(-0.108, 1.622, -0.178), Vector3(0.216, 0.128, 0.300)), "cell": 0.0024, "triangles": 7000, "error": 0.0004},
	"moustache": {"part": 54, "bounds": AABB(Vector3(-0.056, 1.516, -0.134), Vector3(0.112, 0.050, 0.060)), "cell": 0.0013, "triangles": 2500, "error": 0.0002},
	"roll_neck": {"part": 60, "bounds": SLIM_TOP, "cell": 0.0046, "triangles": 22000, "error": 0.0006},
	"roll_only": {"part": 60, "bounds": AABB(Vector3(-0.100, 1.345, -0.160), Vector3(0.200, 0.180, 0.265)), "cell": 0.0030, "triangles": 6000, "error": 0.0004},
	"slacks": {"part": 61, "bounds": SLIM_LEGS, "cell": 0.0046, "triangles": 16000, "error": 0.0006},
	"slacks_low": {"part": 61, "bounds": AABB(Vector3(-0.290, 0.062, -0.145), Vector3(0.580, 0.700, 0.315)), "cell": 0.0046, "triangles": 11000, "error": 0.0006},
	"shoe_r": {"part": 62, "bounds": FOOT_R, "cell": 0.0024, "triangles": 6000, "error": 0.0003},
	"shoe_l": {"part": 62, "bounds": FOOT_L, "cell": 0.0024, "triangles": 6000, "error": 0.0003},
}
const PAT := ["sweatshirt", "dungarees", "boot_r", "boot_l", "moustache"]
const ALEX := ["roll_neck", "slacks", "shoe_r", "shoe_l"]
const ALEX_COAT := ["roll_only", "slacks_low", "shoe_r", "shoe_l"]
const HEAD_BOX := AABB(Vector3(-0.125, 1.340, -0.150), Vector3(0.250, 0.420, 0.350))
## name -> [cell, triangles] of the plain mesh that throws the shadow
const ROUGH := {"sweatshirt": [0.0100, 1500], "dungarees": [0.0110, 1700], "roll_neck": [0.0095, 1500], "slacks": [0.0100, 1300], "slacks_low": [0.0100, 900], "boot_r": [0.0070, 350], "boot_l": [0.0070, 350],
	"shoe_r": [0.0060, 320], "shoe_l": [0.0060, 320], "cap": [0.0070, 400]}

static var log_text := ""


static func parts() -> Dictionary:
	log_text = ""
	var shape := _shape() + str(SPECS) + str(ROUGH) + str(HumanMake.SPECS.head) + str(HumanMake.SPECS.robe) + _text("res://src/gen/sdf_mesher.gd") + _text("res://src/goat/visitors/caller_hair.gd") + _text("res://src/human/human_hair.gd") + "%d" % VERSION
	var m: Array = [null]
	var tool := func() -> SdfMesher:
		if m[0] == null: m[0] = SdfMesher.new(_shape(), HumanBones.order.size(), 4)
		return m[0]
	var robe: Dictionary = HumanMake.SPECS.robe
	var makers := {
		"pat_skin": func() -> Array: return _joined(tool.call(), [HumanMake.SPECS.head, "arm_r", "arm_l"]),
		"pat_wear": func() -> Array: return _joined(tool.call(), PAT),
		"pat_cap": func() -> Array: return _joined(tool.call(), ["cap"]),
		"pat_shade": func() -> Array: return _shadow(tool.call(), 0, ["sweatshirt", "dungarees", "boot_r", "boot_l", "cap"], true),
		"pat_hair": func() -> Array: return CallerHair.short(tool.call()),
		"alex_skin": func() -> Array: return _joined(tool.call(), [_head_of(40), HumanMake.SPECS.hand_r, HumanMake.SPECS.hand_l]),
		"alex_wear": func() -> Array: return _joined(tool.call(), ALEX),
		"alex_coat": func() -> Array: return _joined(tool.call(), [robe] + ALEX_COAT),
		"alex_shade": func() -> Array: return _shadow(tool.call(), 40, ["roll_neck", "slacks", "shoe_r", "shoe_l"], false),
		"alex_coat_shade": func() -> Array: return _shadow(tool.call(), 40, ["slacks_low", "shoe_r", "shoe_l", robe], false),
		"alex_hair": func() -> Array: return CallerHair.tight(tool.call()),
		"eyes": func() -> Array: return HumanFace.eyes(),
		"extras": func() -> Array: return HumanExtras.make()[0],
		"glass": func() -> Array: return HumanExtras.make()[1],
	}
	var out := {}
	var lock := Mutex.new()
	var jobs: Array[int] = []
	for title: String in makers:
		jobs.append(WorkerThreadPool.add_task(func() -> void:
			var v: Variant = SdfMesher.held("caller_" + title, shape)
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
		var kind := "skin" if title.ends_with("skin") else "shadow" if title.ends_with("shade") else "wear" if title.ends_with("wear") or title.ends_with("coat") or title.ends_with("cap") else ""
		var s := HumanMake.pack(a, kind)
		out[title] = s
		log_text += "%s %.2f s, " % [title, (Time.get_ticks_usec() - t0) / 1e6]
		jobs.append(WorkerThreadPool.add_task(func() -> void: SdfMesher.hold("caller_" + title, shape, s)))
	for j in jobs: WorkerThreadPool.wait_for_task_completion(j)
	if m[0]:
		if (m[0] as SdfMesher).failed: log_text += (m[0] as SdfMesher).log_text
		(m[0] as SdfMesher).free_all()
	return out


static func _head_of(part: int) -> Dictionary:
	var s: Dictionary = (HumanMake.SPECS.head as Dictionary).duplicate()
	s.part = part
	return s


## list: names of SPECS, or a spec itself.
static func _joined(m: SdfMesher, list: Array) -> Array:
	var all := []
	for n: Variant in list:
		var a := m.mesh(SPECS[n] if n is String else n)
		if a.is_empty(): return []
		all = a if all.is_empty() else SdfMesher.joined(all, a)
	return all


## One plain mesh of everything that throws the shadow. PART + 100 is the piece without folds and a little thinner, Robin's own pieces have PART + 10.
static func _shadow(m: SdfMesher, head: int, list: Array, bare: bool) -> Array:
	var all := m.mesh({"part": 100 + head, "bounds": HEAD_BOX, "cell": 0.007, "triangles": 900, "error": 0.0022})
	for box: AABB in ([ARM_R, ARM_L] if bare else [HumanMake.SPECS.hand_r.bounds, HumanMake.SPECS.hand_l.bounds]):
		all = SdfMesher.joined(all, m.mesh({"part": 41 if bare else 1, "bounds": box, "cell": 0.0042, "triangles": 700, "error": 0.0022}))
	for n: Variant in list:
		var s: Dictionary = SPECS[n] if n is String else n
		var r: Array = ROUGH.get(n, [0.0110, 1500]) if n is String else [0.0110, 1500]
		all = SdfMesher.joined(all, m.mesh({"part": 100 + int(s.part), "bounds": s.bounds, "cell": r[0], "triangles": r[1], "error": 0.0025}))
	return all


static func _shape() -> String:
	return HumanBones.glsl() + HumanMake.FACE.code + HumanMake.CLOTH.code \
		+ HumanMake.SHAPE.code.replace("float map(vec3 p)", "float robin_map(vec3 p)").replace("void paint(inout Point o)", "void robin_paint(inout Point o)") + SHAPE.code


static func _text(script: String) -> String: return (load(script) as GDScript).source_code
