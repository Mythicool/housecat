class_name Mats
extends RefCounted
## All materials by name: Mats.of("oak"), Mats.of("velvet", Color("4f5b2e")), Mats.of("knit", Color.WHITE, 2.5) for a pattern 2.5 times as big.
## The tint is the colour for things that can have any colour (paint, cloth, plastic, paper). For wood, stone and metal white means natural.
## The same request gives the same Material object, so Kit can put all parts of one material into one surface.
## Mats.color(name, tint) is the average colour, for the bounce light (Kit.solid). Mats.surf(name) is what it sounds like.

const PLAIN := {"tex": &"", "surf": &"wood", "mean": Color(0.5, 0.5, 0.5)}

## tex: file in shaders/tex. mean: average colour (measured with t_mats --means). kind: standard, cloth, planks, glass, frosted. set: values for the shader.
const LIST := {
	# floors and walls
	&"oak_floor": {"tex": &"oak_floor", "kind": "planks", "surf": &"wood", "mean": Color(0.72, 0.52, 0.32)},
	&"checker_tile": {"tex": &"checker_tile", "surf": &"tile", "mean": Color(0.52, 0.49, 0.44)},
	&"hex_tile": {"tex": &"hex_tile", "surf": &"tile", "mean": Color(0.76, 0.74, 0.71)},
	&"square_tile": {"tex": &"square_tile", "surf": &"tile", "mean": Color(0.76, 0.74, 0.71)},
	&"subway_tile": {"tex": &"subway_tile", "surf": &"tile", "mean": Color(0.90, 0.89, 0.86)},
	&"plaster": {"tex": &"plaster", "surf": &"stone", "mean": Color(0.92, 0.91, 0.89), "specular": 0.35},
	&"brick": {"tex": &"brick", "surf": &"stone", "mean": Color(0.53, 0.33, 0.26)},
	&"stone_counter": {"tex": &"stone_counter", "surf": &"stone", "mean": Color(0.19, 0.20, 0.20)},
	&"marble": {"tex": &"marble", "surf": &"stone", "mean": Color(0.86, 0.85, 0.84)},
	&"terracotta": {"tex": &"terracotta", "surf": &"ceramic", "mean": Color(0.75, 0.46, 0.33)},
	# wood
	&"painted_wood": {"tex": &"painted_wood", "surf": &"wood", "mean": Color(0.93, 0.92, 0.90)},
	&"oak": {"tex": &"oak", "surf": &"wood", "mean": Color(0.70, 0.52, 0.33)},
	&"walnut": {"tex": &"walnut", "surf": &"wood", "mean": Color(0.36, 0.24, 0.16)},
	&"birch": {"tex": &"birch", "surf": &"wood", "mean": Color(0.86, 0.74, 0.58)},
	&"wicker": {"tex": &"wicker", "surf": &"wood", "mean": Color(0.47, 0.34, 0.20)},
	&"cork": {"tex": &"cork", "surf": &"wood", "mean": Color(0.55, 0.39, 0.25)},
	&"bark": {"tex": &"bark", "surf": &"wood", "mean": Color(0.32, 0.26, 0.21), "specular": 0.2},
	# cloth
	&"linen": {"tex": &"linen", "kind": "cloth", "surf": &"fabric", "mean": Color(0.72, 0.71, 0.68), "set": {"sheen": 0.25}},
	&"cotton": {"tex": &"cotton", "kind": "cloth", "surf": &"fabric", "mean": Color(0.92, 0.91, 0.90), "set": {"sheen": 0.12}},
	&"curtain": {"tex": &"cotton", "surf": &"fabric", "mean": Color(0.92, 0.91, 0.90), "specular": 0.1, "backlight": Color(0.55, 0.53, 0.50), "two_sided": true},
	&"velvet": {"tex": &"velvet", "kind": "cloth", "surf": &"fabric", "mean": Color(0.80, 0.80, 0.80), "set": {"sheen": 0.85, "facing": 0.62, "edge_power": 1.9}},
	&"corduroy": {"tex": &"corduroy", "kind": "cloth", "surf": &"fabric", "mean": Color(0.70, 0.70, 0.70), "set": {"sheen": 0.55, "facing": 0.85, "edge_power": 2.4}},
	&"knit": {"tex": &"knit", "kind": "cloth", "surf": &"fabric", "mean": Color(0.68, 0.66, 0.63), "set": {"sheen": 0.45}},
	&"terry": {"tex": &"terry", "kind": "cloth", "surf": &"fabric", "mean": Color(0.78, 0.77, 0.76), "set": {"sheen": 0.40}},
	&"carpet": {"tex": &"carpet", "kind": "cloth", "surf": &"carpet", "mean": Color(0.70, 0.68, 0.63), "set": {"sheen": 0.45}},
	&"sisal": {"tex": &"sisal", "kind": "cloth", "surf": &"carpet", "mean": Color(0.60, 0.52, 0.38), "set": {"sheen": 0.20}},
	&"leather": {"tex": &"leather", "surf": &"fabric", "mean": Color(0.76, 0.76, 0.76)},
	# metal
	&"brushed_metal": {"tex": &"brushed_metal", "metal": 1.0, "surf": &"metal", "mean": Color(0.72, 0.71, 0.70)},
	&"chrome": {"tex": &"smudge", "metal": 1.0, "rough": 0.20, "color": Color(0.80, 0.81, 0.81), "surf": &"metal", "mean": Color(0.70, 0.70, 0.70)},
	&"brass": {"tex": &"smudge", "metal": 1.0, "rough": 0.55, "color": Color(0.86, 0.70, 0.43), "surf": &"metal", "mean": Color(0.72, 0.58, 0.34)},
	&"copper": {"tex": &"smudge", "metal": 1.0, "rough": 0.50, "color": Color(0.86, 0.58, 0.45), "surf": &"metal", "mean": Color(0.75, 0.50, 0.38)},
	&"black_metal": {"tex": &"black_metal", "surf": &"metal", "mean": Color(0.14, 0.14, 0.14)},
	# glass and ceramic
	&"glass": {"tex": &"smudge", "kind": "glass", "surf": &"glass", "mean": Color(0.8, 0.85, 0.83)},
	&"frosted_glass": {"tex": &"smudge", "kind": "frosted", "surf": &"glass", "mean": Color(0.8, 0.85, 0.83)},
	&"glazed_ceramic": {"tex": &"glazed_ceramic", "surf": &"ceramic", "mean": Color(0.90, 0.88, 0.85)},
	&"porcelain": {"tex": &"smudge", "rough": 0.22, "color": Color(0.93, 0.93, 0.915), "surf": &"ceramic", "mean": Color(0.91, 0.91, 0.90)},
	# the rest
	&"gloss": {"tex": &"smudge", "rough": 0.50, "surf": &"plastic", "mean": Color(0.95, 0.95, 0.95)},
	&"plastic": {"tex": &"plastic", "surf": &"plastic", "mean": Color(0.90, 0.90, 0.90)},
	&"rubber": {"tex": &"rubber", "surf": &"plastic", "mean": Color(0.86, 0.86, 0.86), "specular": 0.3},
	&"paper": {"tex": &"paper", "surf": &"paper", "mean": Color(0.93, 0.92, 0.89), "specular": 0.3},
	&"cardboard": {"tex": &"cardboard", "surf": &"paper", "mean": Color(0.72, 0.55, 0.38), "specular": 0.25},
	&"soil": {"tex": &"soil", "surf": &"plant", "mean": Color(0.18, 0.13, 0.09), "specular": 0.15},
	&"leaf": {"tex": &"leaf", "surf": &"plant", "mean": Color(0.26, 0.39, 0.16), "backlight": Color(0.35, 0.45, 0.12), "two_sided": true},
	&"snow": {"tex": &"snow", "surf": &"stone", "mean": Color(0.94, 0.95, 0.97), "specular": 0.3},
}

static var _made := {}
static var _warned := {}


static func of(name: Variant, tint := Color.WHITE, scale := 1.0) -> Material:
	var n := StringName(name)
	var key := "%s|%s|%.3f" % [n, tint.to_html(), scale]
	if _made.has(key): return _made[key]
	if not LIST.has(n) and not _warned.has(n):
		_warned[n] = true
		push_warning("Mats: no material named '%s', using gray" % n)
	var d: Dictionary = LIST.get(n, PLAIN)
	var m: Material
	match str(d.get("kind", "standard")):
		"cloth": m = _shader("cloth", d, tint, scale)
		"planks": m = _planks(d, tint, scale)
		"glass": m = _shader("glass", d, tint, scale)
		"frosted": m = _shader("frosted", d, tint, scale)
		_: m = _standard(d, tint, scale)
	m.resource_name = n
	_made[key] = m
	return m


## Average colour as the eye sees it, for Kit.solid.
static func color(name: Variant, tint := Color.WHITE) -> Color:
	var c: Color = LIST.get(StringName(name), PLAIN).get("mean", Color(0.5, 0.5, 0.5))
	return Color(c.r * tint.r, c.g * tint.g, c.b * tint.b)


static func surf(name: Variant) -> StringName:
	return LIST.get(StringName(name), PLAIN).get("surf", &"wood")


## Names of the textures that a list of materials needs, for TexBaker.warm.
static func textures() -> Array[StringName]:
	var r: Array[StringName] = []
	for n: StringName in LIST:
		var t: StringName = LIST[n].tex
		if t != &"" and not r.has(t): r.append(t)
	r.append(&"floor_wear")
	return r


static func _standard(d: Dictionary, tint: Color, scale: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(d.color) * tint if d.has("color") else tint
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = d.get("rough", 1.0)
	m.metallic = d.get("metal", 0.0)
	m.metallic_specular = d.get("specular", 0.5)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if d.tex != &"":
		var s := TexBaker.get_set(d.tex)
		if not s.is_empty():
			if d.get("use_color", true): m.albedo_texture = s.albedo
			m.normal_enabled = true
			m.normal_texture = s.relief
			m.normal_scale = 1.0 / s.gain
			m.roughness_texture = s.relief
			m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
			m.ao_enabled = true
			m.ao_texture = s.relief
			m.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_ALPHA
			m.ao_light_affect = 0.5
			m.uv1_scale = Vector3(1.0 / (s.tile.x * scale), 1.0 / (s.tile.y * scale), 1.0)
	if d.has("backlight"):
		m.backlight_enabled = true
		m.backlight = Color(d.backlight) * tint
	if d.get("two_sided", false): m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func _shader(file: String, d: Dictionary, tint: Color, scale: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/house/%s.gdshader" % file)
	var s := TexBaker.get_set(d.tex)
	if tint != Color.WHITE or not file in ["glass", "frosted"]: m.set_shader_parameter("tint", tint)
	if not s.is_empty():
		m.set_shader_parameter("tex_col", s.albedo)
		m.set_shader_parameter("tex_relief", s.relief)
		m.set_shader_parameter("tile", s.tile * scale)
		m.set_shader_parameter("gain", s.gain)
	for k: String in d.get("set", {}): m.set_shader_parameter(k, d.set[k])
	return m


static func _planks(d: Dictionary, tint: Color, scale: float) -> ShaderMaterial:
	var m := _shader("planks", d, tint, scale)
	var w := TexBaker.get_set(&"floor_wear")
	if not w.is_empty():
		m.set_shader_parameter("wear_col", w.albedo)
		m.set_shader_parameter("wear_relief", w.relief)
	return m
