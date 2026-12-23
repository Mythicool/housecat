extends Bench
## The cat in a photo studio. Makes three sheets (cat_views, cat_poses, cat_play) and proves with numbers: size, bones, weights, every value of
## CatBody, build time, cost on the graphics card. With --quick it only makes the sheets.
## bash: TAG=catbody bash tools/gd.sh 180 --resolution 1920x1080 -- --mods=core --auto=t_cat_studio

const SKY := "shader_type sky;
// A dim room with one big soft light above the camera and a narrow one behind the cat.
float panel(vec3 d, vec3 to, vec3 right, vec2 size) {
	vec3 z = normalize(to), x = normalize(right - z * dot(right, z)), y = cross(z, x);
	float k = dot(d, z);
	vec2 p = abs(vec2(dot(d, x), dot(d, y)) / max(k, 0.01)) - size;
	return smoothstep(0.06, -0.02, max(p.x, p.y)) * step(0.0, k);
}
void sky() {
	vec3 c = mix(vec3(0.135, 0.130, 0.128), vec3(0.30, 0.31, 0.33), AT_CUBEMAP_PASS ? smoothstep(0.0, 0.9, EYEDIR.y) : 0.25 * smoothstep(0.0, 0.7, EYEDIR.y));
	if (AT_CUBEMAP_PASS) c += vec3(5.2, 4.9, 4.5) * panel(EYEDIR, vec3(-0.62, 0.78, -0.70), vec3(1.0, 0.0, -0.9), vec2(0.42, 0.30));
	if (AT_CUBEMAP_PASS) c += vec3(1.6, 1.8, 2.1) * panel(EYEDIR, vec3(0.75, 0.55, 0.9), vec3(1.0, 0.0, -0.8), vec2(0.16, 0.5));
	COLOR = c;
}"
const FLOOR := "shader_type spatial;
// Runs into the colour of the backdrop, so that no edge shows.
varying vec3 at;
void vertex() { at = VERTEX; }
void fragment() {
	float far = smoothstep(0.7, 3.2, length(at.xz));
	ALBEDO = vec3(0.33, 0.315, 0.30) * (1.0 - far);
	EMISSION = vec3(0.135, 0.130, 0.128) * far;
	ROUGHNESS = 0.8;
	SPECULAR = 0.3 * (1.0 - far);
}"
const VIEWS := {
	"front": [Vector3(0.05, 0.24, -1.35), Vector3(0, 0.175, 0.0), 17.0], "three quarters": [Vector3(-0.95, 0.38, -1.05), Vector3(0, 0.17, 0.035), 19.0],
	"side": [Vector3(-1.4, 0.24, 0.05), Vector3(0, 0.165, 0.05), 24.0], "back": [Vector3(0.62, 0.42, 1.2), Vector3(0, 0.165, 0.06), 19.0],
	"top": [Vector3(-0.35, 1.55, 0.25), Vector3(0, 0.1, 0.06), 27.0], "face": [Vector3(-0.09, 0.305, -0.72), Vector3(0, 0.297, -0.22), 13.0],
	"face from the side": [Vector3(-0.32, 0.34, -0.61), Vector3(0, 0.297, -0.21), 14.0], "paw": [Vector3(-0.22, 0.10, -0.46), Vector3(-0.012, 0.032, -0.09), 13.0]}
const POSES := {
	"sit": [Vector3(-0.72, 0.36, -1.15), Vector3(0, 0.19, -0.02), 20.5], "loaf": [Vector3(-1.0, 0.36, -0.95), Vector3(0, 0.095, 0.02), 16.0],
	"crouch": [Vector3(-1.35, 0.26, -0.42), Vector3(0, 0.12, 0.06), 20.0], "leap": [Vector3(-1.45, 0.30, -0.35), Vector3(0, 0.27, 0.05), 27.0],
	"curl": [Vector3(0.28, 1.05, -0.62), Vector3(0.0, 0.04, -0.02), 18.0], "yawn": [Vector3(-0.22, 0.30, -0.72), Vector3(0, 0.285, -0.22), 14.0]}
const VALUES := {"pupil": 0.1, "lids": 1.0, "jaw": 1.0, "tongue": 1.0, "ear_l": Vector2(-1, -1), "ear_r": Vector2(-1, -1), "whiskers": -1.0, "claws": 1.0,
	"puff": 1.0, "wet": 1.0, "breath": 1.0, "gaze": Vector2(0.3, 0.1), "coat_name": &"tuxedo", "collar": false}


var _shaders := []               # kept, or they would be compiled again for every cat


func go() -> void:
	studio(World.stage)
	var first := _build(true)
	first.queue_free()
	await wait(2)
	var cat := _build(false)
	await secs(1.0)
	var list: Array[Array] = []
	for v: String in VIEWS: list.append(VIEWS[v])
	await sheet("cat_views", list, 2, 960, 12)
	await _poses(cat)
	await _play()
	if World.arg("quick") != "": return
	_measure(cat)
	await _holes()
	await _values(cat)
	await _cost(cat)


## Makes a cat and prints how long its meshes take. fresh: throw away the cache first.
func _build(fresh: bool) -> CatBody:
	if fresh:
		for f in DirAccess.get_files_at("user://cache"):
			if f.begins_with("cat_"): DirAccess.remove_absolute("user://cache/" + f)
	var t0 := Time.get_ticks_usec()
	for s in ["skin", "fur", "shadow", "hair", "whisker", "nose", "extras", "eye"]: _shaders.append(load("res://shaders/cat/%s.gdshader" % s))
	if fresh: print("  shaders loaded in %.2f s" % ((Time.get_ticks_usec() - t0) / 1e6))
	var cat := CatBody.new()
	cat.name = "Cat"
	t0 = Time.get_ticks_usec()
	World.stage.add_child(cat)
	var s := (Time.get_ticks_usec() - t0) / 1e6
	expect(s < (4.0 if fresh else 0.5), "built in %.2f s %s" % [s, "the first time (limit 4 s)" if fresh else "from the cache (limit 0.5 s)"])
	return cat


func _poses(cat: CatBody) -> void:
	var list: Array[Image] = []
	for p: String in POSES:
		CatBodyPoses.apply(cat.skel, "sit" if p == "yawn" else p)
		if p == "yawn": CatBodyPoses.apply(cat.skel, "stand")
		cat.lids = 1.0 if p == "curl" else 0.7 if p == "yawn" else 0.25 if p == "loaf" else 0.0
		cat.jaw = 0.95 if p == "yawn" else 0.0
		cat.tongue = 0.25 if p == "yawn" else 0.0
		cat.claws = 1.0 if p == "leap" else 0.0
		cat.whiskers = 0.6 if p == "leap" else 0.0
		cat.ear_l = Vector2(-0.5, -0.2) if p == "yawn" else Vector2.ZERO
		cat.ear_r = cat.ear_l
		look(POSES[p][0], POSES[p][1], POSES[p][2])
		await wait(30)
		list.append(await picture(960))
	paste("cat_poses", list, 2)
	for v in ["lids", "jaw", "tongue", "claws", "whiskers"]: cat.set(v, 0.0)
	cat.ear_l = Vector2.ZERO
	cat.ear_r = Vector2.ZERO
	CatBodyPoses.apply(cat.skel, "stand")


## True size, all bones of the contract, legs that do not share points.
func _measure(cat: CatBody) -> void:
	var a := cat.skin.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var low := INF
	var front := INF
	var wrong := 0
	var loose := 0
	var torn := 0
	var tips: Array[Vector3] = [CatBodyBones.joint("toes_r"), CatBodyBones.joint("foot_r")]
	for i in v.size():
		low = minf(low, v[i].y)
		front = minf(front, v[i].z)
		var sum := 0.0
		for k in 4:
			var w := weights[i * 4 + k]
			sum += w
			if w < 0.02: continue
			var bone: String = CatBodyBones.ORDER[bones[i * 4 + k]]
			if bone.begins_with("ear") or bone.begins_with("eye"): continue
			if bone.ends_with("_l") and v[i].x > 0.001 or bone.ends_with("_r") and v[i].x < -0.001: wrong += 1
		if absf(sum - 1.0) > 0.01: loose += 1
		for t in 2:                       # the front of a paw belongs to its last bone alone, or the toes tear when the leg bends
			var d := Vector3(absf(v[i].x), v[i].y, v[i].z) - tips[t]
			if absf(d.x) > 0.022 or d.z > -0.012 or d.z < -0.06 or v[i].y > 0.03: continue
			var own := 0.0
			for k in 4:
				if (CatBodyBones.ORDER[bones[i * 4 + k]] as String).begins_with(["toes", "foot"][t]): own += weights[i * 4 + k]
			if own < 0.95: torn += 1
	var root := CatBodyBones.joint("tail1").z
	var withers := CatBodyBones.joint("scapula_r").y + 0.012
	expect(absf(low) < 0.003, "paws stand on the floor (lowest point %.1f mm)" % (low * 1000.0))
	expect(absf(root - front - 0.46) < 0.035, "nose to root of the tail %.1f cm (wish 46)" % ((root - front) * 100.0))
	expect(absf(withers - 0.25) < 0.012, "shoulder height %.1f cm (wish 25)" % (withers * 100.0))
	expect(wrong == 0, "left and right legs share no points (%d wrong)" % wrong)
	expect(torn == 0, "the toes hang on the last bone of the leg alone (%d wrong)" % torn)
	expect(loose == 0, "weights of all %d points add up to 1 (%d wrong)" % [v.size(), loose])
	var missing := PackedStringArray()
	for b in ("root hips spine1 spine2 spine3 chest neck1 neck2 head jaw ear_l ear_r eye_l eye_r scapula_l scapula_r upperarm_l upperarm_r forearm_l forearm_r hand_l hand_r toes_l toes_r "
			+ "thigh_l thigh_r shin_l shin_r hock_l hock_r foot_l foot_r tail1 tail2 tail3 tail4 tail5 tail6 tail7 tail8").split(" "):
		if cat.skel.find_bone(b) < 0: missing.append(b)
	expect(missing.is_empty(), "all bones of the contract %s" % " ".join(missing))


## Every value must change the picture.
func _values(cat: CatBody) -> void:
	cat.process_mode = Node.PROCESS_MODE_ALWAYS
	for v: String in VALUES:
		var before: Variant = cat.get(v)
		if v in ["puff", "wet", "breath", "coat_name", "collar"]: look(VIEWS["three quarters"][0], VIEWS["three quarters"][1], 19.0)
		elif v == "claws": look(VIEWS.paw[0], VIEWS.paw[1], VIEWS.paw[2])
		else: look(VIEWS.face[0], VIEWS.face[1], VIEWS.face[2])
		await wait(12)
		var a := await picture(480)
		cat.set(v, VALUES[v])
		await wait(12)
		var b := await picture(480)
		cat.set(v, before)
		var n := _changed(a, b)
		expect(n > 25, "%s changes %d pixels of a small picture" % [v, n])
	await wait(12)


func _changed(a: Image, b: Image) -> int:
	var n := 0
	for y in a.get_height():
		for x in a.get_width():
			var d := a.get_pixel(x, y) - b.get_pixel(x, y)
			if absf(d.r) + absf(d.g) + absf(d.b) > 0.06: n += 1
	return n


## Nothing in the studio is quite black. Black pixels are holes: there the depth pass and the colour pass disagree about a hair or a position.
func _holes() -> void:
	var black := 0
	for v: String in ["face", "face from the side", "three quarters", "back"]:
		look(VIEWS[v][0], VIEWS[v][1], VIEWS[v][2])
		await wait(14)
		var p := await picture(0)
		p.convert(Image.FORMAT_RGB8)
		var d := p.get_data()
		for i in range(0, d.size(), 3):
			if d[i] + d[i + 1] + d[i + 2] < 3: black += 1
	expect(black < 4, "no holes in coat and eyes (%d black pixels in four pictures)" % black)


## The cat fills about half of a 2560 x 1440 picture. The shadow of the key light is hard here: a soft one costs the same for every other thing.
func _cost(cat: CatBody) -> void:
	var before := get_window().size
	get_window().size = Vector2i(2560, 1440)
	var key: DirectionalLight3D = World.stage.get_node("Studio/Key")
	for v: Array in [["close, half of the picture", Vector3(-0.10, 0.30, -0.45), Vector3(0, 0.285, -0.2), 26.0], ["in play", Vector3(0.1, 0.5, 1.2), Vector3(0, 0.2, 0), 62.0]]:
		look(v[1], v[2], v[3])
		cat.visible = false
		await wait(10)
		var a := await picture(320)
		key.light_angular_distance = 0.0
		var empty := await _gpu_ms()
		cat.visible = true
		var full := await _gpu_ms()
		key.light_angular_distance = 5.0
		var soft := await _gpu_ms()
		var part := 100.0 * _changed(a, await picture(320)) / float(a.get_width() * a.get_height())
		expect(full - empty < 2.5, "%s: the cat costs %.2f ms and covers %.0f %% of %s (%.2f ms with a very soft shadow)" % [v[0], full - empty, part, get_window().size, soft - empty])
	get_window().size = before


## The time of the graphics card for one frame. Other programs may use the card too, so the lowest tenth of many frames counts.
func _gpu_ms(frames := 160) -> float:
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	Engine.max_fps = 0
	await wait(20)
	var all: Array[float] = []
	for i in frames:
		await wait()
		all.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
	all.sort()
	return all[frames / 10]


## What the player sees: 1.1 m away, 1920 x 1080, cut out without scaling. The edge must stay soft.
func _play() -> void:
	var before := get_window().size
	get_window().size = Vector2i(1920, 1080)
	var list: Array[Image] = []
	for from: Vector3 in [Vector3(-0.72, 0.45, 0.72), Vector3(-0.75, 0.40, -0.72)]:
		look(from, Vector3(0, 0.19, 0.02), 62.0)
		await wait(20)
		list.append((await picture(0)).get_region(Rect2i(480, 270, 960, 540)))
	paste("cat_play", list, 2)
	get_window().size = before


static func studio(parent: Node3D) -> Node3D:
	var s := Node3D.new()
	s.name = "Studio"
	parent.add_child(s)
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = _shader(SKY)
	env.sky.radiance_size = Sky.RADIANCE_SIZE_256
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.0
	var w := WorldEnvironment.new()
	w.environment = env
	s.add_child(w)
	_lamp(s, "Key", Color(1.0, 0.95, 0.88), 1.75, 42.0, 220.0, 5.0)       # from the front, left and above
	_lamp(s, "Rim", Color(0.86, 0.91, 1.0), 1.1, 26.0, 38.0, 0.0)          # from behind, right
	var floor_ := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(14, 14)
	floor_.mesh = pm
	floor_.material_override = _shader(FLOOR)
	s.add_child(floor_)
	return s


static func _shader(code: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = code
	return m


static func _lamp(parent: Node3D, title: String, color: Color, energy: float, down: float, around: float, size: float) -> void:
	var l := DirectionalLight3D.new()
	l.name = title
	l.light_color = color
	l.light_energy = energy
	l.light_angular_distance = size
	l.shadow_enabled = true
	l.shadow_blur = 1.5
	l.directional_shadow_max_distance = 4.0
	l.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	l.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	l.rotation = Vector3(deg_to_rad(-down), deg_to_rad(around), 0)
	parent.add_child(l)
