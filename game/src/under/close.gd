extends RefCounted
## Turns a material of the game into the one of an old thing that has grown: the same looks, and over them lint, grime, scratches and worn edges in their true size, in the light of the hall.
##   Close.of(Mats.of("oak"))                       the oak of the house, forty years later
##   Close.of(m, {"dust": 0.9, "worn": 0.2})        dust 0..1, worn 0..1, grime 0..1, felt: colour of the dust
## The old shader is not copied and not changed: its text is read when the game runs, and shaders/under/close.gdshaderinc is put behind its fragment(). So whatever is made better there is better here.
## The same request gives the same Material, so Kit can merge.

const TEX := "res://shaders/under/%s.gdshaderinc"
const KEEP_AS_IT_IS: Array[String] = ["glass", "frosted"]          ## one looks through these
const HEAD := '#include "res://shaders/under/close.gdshaderinc"\n'
const VERTEX := "\n\told_place = VERTEX;\n\told_up = NORMAL;\n"
const FRAGMENT := """
	{
		vec3 old_a = ALBEDO, old_n = NORMAL;
		float old_r = ROUGHNESS, old_m = METALLIC;
		old_close(old_a, old_r, old_n, old_m, mat3(VIEW_MATRIX * MODEL_MATRIX));
		ALBEDO = old_a;
		NORMAL = old_n;
		ROUGHNESS = old_r;
		METALLIC = old_m;
		vec3 old_w = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, old_wn = normalize(mat3(INV_VIEW_MATRIX) * old_n);
		IRRADIANCE = vec4(cave_light(old_w, old_wn), 1.0);
		RADIANCE = vec4(cave_mirror(old_w, reflect(normalize(mat3(INV_VIEW_MATRIX) * VERTEX), old_wn), old_r), 1.0);
	}
"""

static var _made := {}
static var _shaders := {}
static var _has_cracks := false


static func of(mat: Material, o := {}) -> Material:
	var m := mat as ShaderMaterial
	if m == null or m.shader == null or m.shader.resource_path.get_file().get_basename() in KEEP_AS_IT_IS: return mat
	var key := "%d|%s" % [m.get_instance_id(), o]
	if _made.has(key): return _made[key]
	var s := aged(m.shader)
	if s == null: return mat
	var r := ShaderMaterial.new()
	r.shader = s
	for p: Dictionary in m.shader.get_shader_uniform_list():
		var v: Variant = m.get_shader_parameter(p.name)
		if v != null: r.set_shader_parameter(p.name, v)
	var t := texture(&"tex_close")
	if not t.is_empty():
		r.set_shader_parameter("old_map", t.albedo)
		r.set_shader_parameter("old_relief", t.relief)
	for n: String in o: r.set_shader_parameter("old_" + n, o[n])
	r.resource_name = m.resource_name
	_made[key] = r
	r.set_meta(&"young", m)          # keeps the old one alive: its number is part of the key
	return r


## The shader with the second layer, or null when its text has another form than all others.
static func aged(old: Shader) -> Shader:
	if _shaders.has(old): return _shaders[old]
	need_cracks()
	var code := _flat(old.code)
	var from := code.find("void fragment()")
	var end := _end_of(code, from)
	var made: Shader = null
	if end > 0:
		code = code.insert(end, FRAGMENT)
		var v := code.find("void vertex()")
		if v >= 0: code = code.insert(_end_of(code, v), VERTEX)
		else: code = code.insert(from, "void vertex() {%s}\n" % VERTEX)
		var first := code.find("void vertex()")
		code = code.insert(first if v < 0 or first < from else from, HEAD)
		made = Shader.new()
		made.code = code
	else: push_warning("The Under: %s stays young, its fragment() was not found" % old.resource_path)
	_shaders[old] = made
	return made


## One number for each crack, for every shader of the place. It has to exist before the first of them is read.
static func need_cracks() -> void:
	if not _has_cracks: RenderingServer.global_shader_parameter_add(&"under_cracks", RenderingServer.GLOBAL_VAR_TYPE_VEC4, Vector4.ONE)
	_has_cracks = true


## Gives the two pictures of lint and scratches to a shader of this folder that asks for close_map and close_relief.
static func give_maps(m: ShaderMaterial) -> void:
	var t := texture(&"tex_close")
	if t.is_empty(): return
	m.set_shader_parameter("close_map", t.albedo)
	m.set_shader_parameter("close_relief", t.relief)


## A texture of this folder, drawn by the baker of the house. {} without a graphics card.
static func texture(file: StringName) -> Dictionary:
	var name := StringName("under_" + file)
	if TexBaker._sets.has(name): return TexBaker._sets[name]
	var inc := load(TEX % file) as ShaderInclude
	if inc == null: return {}
	var src := TexBaker.HEAD + TexBaker._read("lib") + inc.code + TexBaker._read("surface")
	var s := {"albedo": Texture2DRD.new(), "relief": Texture2DRD.new(), "px": Vector2i(TexBaker._vec(src, "PX", Vector2(1024, 1024))),
		"tile": TexBaker._vec(src, "TILE", Vector2.ONE), "gain": TexBaker._vec(src, "GAIN", Vector2(2, 2)).x, "shade": TexBaker._vec(src, "SHADE", Vector2.ONE).x}
	TexBaker._sets[name] = s
	TexBaker.warm([])          # the programs that every texture needs
	TexBaker._pipes[name] = []
	TexBaker._tasks[name] = WorkerThreadPool.add_task(TexBaker._translate.bind(name, src), false, "texture " + name)
	TexBaker._queue.append(name)
	if not TexBaker._pumping: TexBaker._pump.call_deferred()
	return s


# --- reading the text of a shader ---

## Without remarks, and with the common material of the house written out.
static func _flat(code: String) -> String:
	var body := RegEx.create_from_string('#include\\s+"(res://shaders/house/surface\\.gdshaderinc)"')
	var m := body.search(code)
	if m: code = code.replace(m.get_string(), (load(m.get_string(1)) as ShaderInclude).code)
	return RegEx.create_from_string("//[^\\n\"]*(?=\\n|$)").sub(code, "", true)


## Where the last bracket of a function stands.
static func _end_of(code: String, from: int) -> int:
	if from < 0: return -1
	var depth := 0
	for i in range(code.find("{", from), code.length()):
		var c := code.unicode_at(i)
		if c == 123: depth += 1
		elif c == 125:
			depth -= 1
			if depth == 0: return i
	return -1
