class_name Mats
extends RefCounted
## All materials by name: Mats.of("oak"), Mats.of("velvet", Color("4f5b2e")), Mats.of("knit", Color.WHITE, 2.5) for a pattern 2.5 times as big. The names are the keys of LIST below.
## The tint is the colour for things that can have any colour (paint, cloth, plastic, paper). For wood, stone and metal white means natural.
## The same request gives the same Material object, so Kit can put all parts of one material into one surface.
## Mats.color(name, tint) is the average colour, for the bounce light (Kit.solid). Mats.surf(name) is what it sounds like. Mats.plain(colour, rough, metal) has no texture.
## Things that shine (bulbs, lamp shades) use Fixtures.glow_mat and Fixtures.shade_mat.
## All of them are ShaderMaterials that know the bounce light of the rooms. A StandardMaterial3D would only get a flat gray light. An own shader (cat, human) gets the light of the room like this:
##   #include "res://shaders/house/gi.gdshaderinc"
##   in fragment(): IRRADIANCE = gi_irradiance((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz));      // when gi_on > 0.5

const PLAIN := {"tex": &"", "surf": &"wood", "color": Color(0.5, 0.5, 0.5), "rough": 0.6, "mean": Color(0.5, 0.5, 0.5)}

## tex: file in shaders/tex. mean: average colour (measured with t_mats --means). kind: house (the common one), cloth, velvet, thin (leaves, curtains), planks, glass, frosted. set: values for the shader.
const LIST := {
	# floors and walls
	&"oak_floor": {"tex": &"oak_floor", "kind": "planks", "surf": &"wood", "mean": Color(0.725, 0.575, 0.44)},
	&"checker_tile": {"tex": &"checker_tile", "surf": &"tile", "mean": Color(0.56, 0.52, 0.46)},
	&"hex_tile": {"tex": &"hex_tile", "surf": &"tile", "mean": Color(0.76, 0.75, 0.72)},
	&"square_tile": {"tex": &"square_tile", "surf": &"tile", "mean": Color(0.77, 0.76, 0.73)},
	&"subway_tile": {"tex": &"subway_tile", "surf": &"tile", "mean": Color(0.89, 0.88, 0.86)},
	&"plaster": {"tex": &"plaster", "surf": &"stone", "mean": Color(0.92, 0.91, 0.89), "shiny": 0.35},
	&"brick": {"tex": &"brick", "surf": &"stone", "mean": Color(0.51, 0.32, 0.26)},
	&"stone_counter": {"tex": &"stone_counter", "surf": &"stone", "mean": Color(0.18, 0.19, 0.19)},
	&"marble": {"tex": &"marble", "surf": &"stone", "mean": Color(0.88, 0.88, 0.87)},
	&"terracotta": {"tex": &"terracotta", "surf": &"ceramic", "mean": Color(0.74, 0.42, 0.28)},
	# wood
	&"painted_wood": {"tex": &"painted_wood", "surf": &"wood", "mean": Color(0.93, 0.92, 0.90)},
	&"oak": {"tex": &"oak", "surf": &"wood", "mean": Color(0.69, 0.52, 0.33)},
	&"walnut": {"tex": &"walnut", "surf": &"wood", "mean": Color(0.39, 0.26, 0.17)},
	&"birch": {"tex": &"birch", "surf": &"wood", "mean": Color(0.89, 0.78, 0.62)},
	&"wicker": {"tex": &"wicker", "surf": &"wood", "mean": Color(0.43, 0.30, 0.17)},
	&"cork": {"tex": &"cork", "surf": &"wood", "mean": Color(0.55, 0.39, 0.24)},
	&"bark": {"tex": &"bark", "surf": &"wood", "mean": Color(0.26, 0.21, 0.17), "shiny": 0.2},
	# cloth
	&"linen": {"tex": &"linen", "kind": "cloth", "surf": &"fabric", "mean": Color(0.81, 0.80, 0.77), "set": {"sheen": 0.25}},
	&"cotton": {"tex": &"cotton", "kind": "cloth", "surf": &"fabric", "mean": Color(0.92, 0.91, 0.90), "set": {"sheen": 0.12}},
	&"curtain": {"tex": &"cotton", "surf": &"fabric", "mean": Color(0.92, 0.91, 0.90), "shiny": 0.1, "kind": "thin", "set": {"through": Color(0.62, 0.60, 0.56)}},
	&"velvet": {"tex": &"velvet", "kind": "velvet", "surf": &"fabric", "mean": Color(0.50, 0.50, 0.50)},
	&"corduroy": {"tex": &"corduroy", "kind": "cloth", "surf": &"fabric", "mean": Color(0.71, 0.71, 0.71), "set": {"sheen": 0.55, "facing": 0.85, "edge_power": 2.4}},
	&"knit": {"tex": &"knit", "kind": "cloth", "surf": &"fabric", "mean": Color(0.75, 0.73, 0.70), "set": {"sheen": 0.45}},
	&"terry": {"tex": &"terry", "kind": "cloth", "surf": &"fabric", "mean": Color(0.72, 0.72, 0.71), "set": {"sheen": 0.40}},
	&"carpet": {"tex": &"carpet", "kind": "cloth", "surf": &"carpet", "mean": Color(0.63, 0.61, 0.57), "set": {"sheen": 0.45}},
	&"sisal": {"tex": &"sisal", "kind": "cloth", "surf": &"carpet", "mean": Color(0.52, 0.45, 0.32), "set": {"sheen": 0.20}},
	&"leather": {"tex": &"leather", "surf": &"fabric", "mean": Color(0.68, 0.68, 0.68)},
	# metal
	&"brushed_metal": {"tex": &"brushed_metal", "metal": 1.0, "surf": &"metal", "mean": Color(0.72, 0.71, 0.70)},
	&"chrome": {"tex": &"smudge", "metal": 1.0, "rough": 0.20, "color": Color(0.80, 0.81, 0.81), "surf": &"metal", "mean": Color(0.70, 0.70, 0.70)},
	&"brass": {"tex": &"smudge", "metal": 1.0, "rough": 0.55, "color": Color(0.86, 0.70, 0.43), "surf": &"metal", "mean": Color(0.72, 0.58, 0.34)},
	&"copper": {"tex": &"smudge", "metal": 1.0, "rough": 0.50, "color": Color(0.86, 0.58, 0.45), "surf": &"metal", "mean": Color(0.75, 0.50, 0.38)},
	&"black_metal": {"tex": &"black_metal", "surf": &"metal", "mean": Color(0.13, 0.13, 0.14)},
	# glass and ceramic
	&"glass": {"tex": &"smudge", "kind": "glass", "surf": &"glass", "mean": Color(0.8, 0.85, 0.83)},
	&"frosted_glass": {"tex": &"smudge", "kind": "frosted", "surf": &"glass", "mean": Color(0.8, 0.85, 0.83)},
	&"glazed_ceramic": {"tex": &"glazed_ceramic", "surf": &"ceramic", "mean": Color(0.90, 0.89, 0.85)},
	&"porcelain": {"tex": &"smudge", "rough": 0.22, "color": Color(0.93, 0.93, 0.915), "surf": &"ceramic", "mean": Color(0.90, 0.90, 0.89)},
	# the rest
	&"gloss": {"tex": &"smudge", "rough": 0.50, "surf": &"plastic", "mean": Color(0.97, 0.97, 0.97)},
	&"plastic": {"tex": &"plastic", "surf": &"plastic", "mean": Color(0.90, 0.90, 0.90)},
	&"rubber": {"tex": &"rubber", "surf": &"plastic", "mean": Color(0.86, 0.86, 0.86), "shiny": 0.3},
	&"paper": {"tex": &"paper", "surf": &"paper", "mean": Color(0.94, 0.93, 0.90), "shiny": 0.3},
	&"cardboard": {"tex": &"cardboard", "surf": &"paper", "mean": Color(0.73, 0.56, 0.38), "shiny": 0.25},
	&"soil": {"tex": &"soil", "surf": &"plant", "mean": Color(0.18, 0.14, 0.12), "shiny": 0.15},
	&"leaf": {"tex": &"leaf", "surf": &"plant", "mean": Color(0.26, 0.39, 0.16), "kind": "thin", "set": {"through": Color(0.80, 0.90, 0.45)}},
	&"snow": {"tex": &"snow", "surf": &"stone", "mean": Color(0.92, 0.94, 0.96), "shiny": 0.3},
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
	match str(d.get("kind", "house")):
		"cloth": m = _shader("cloth", d, tint, scale)
		"velvet": m = _shader("velvet", d, tint, scale)
		"thin": m = _shader("thin", d, tint, scale)
		"planks": m = _planks(d, tint, scale)
		"glass": m = _shader("glass", d, tint, scale)
		"frosted": m = _shader("frosted", d, tint, scale)
		_: m = _shader("house", d, tint, scale)
	m.resource_name = n
	_made[key] = m
	return m


## A material without a texture, for small things: plain(Color.RED, 0.3).
static func plain(tint: Color, rough := 0.5, metal := 0.0) -> Material:
	var key := "plain|%s|%.3f|%.2f" % [tint.to_html(), rough, metal]
	if _made.has(key): return _made[key]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/house/house.gdshader")
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("rough", rough)
	m.set_shader_parameter("metal", metal)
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


static func _shader(file: String, d: Dictionary, tint: Color, scale: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/house/%s.gdshader" % file)
	var s := TexBaker.get_set(d.tex)
	var base: Color = d.get("color", Color.WHITE)
	if tint != Color.WHITE or not file in ["glass", "frosted"]: m.set_shader_parameter("tint", base * tint)
	if not s.is_empty():
		m.set_shader_parameter("tex_col", s.albedo)
		m.set_shader_parameter("tex_relief", s.relief)
		m.set_shader_parameter("tile", s.tile * scale)
		m.set_shader_parameter("gain", s.gain)
	for k: String in ["rough", "metal", "shiny"]:
		if d.has(k): m.set_shader_parameter(k, d[k])
	for k: String in d.get("set", {}): m.set_shader_parameter(k, d.set[k])
	return m


static func _planks(d: Dictionary, tint: Color, scale: float) -> ShaderMaterial:
	var m := _shader("planks", d, tint, scale)
	var w := TexBaker.get_set(&"floor_wear")
	if not w.is_empty():
		m.set_shader_parameter("wear_col", w.albedo)
		m.set_shader_parameter("wear_relief", w.relief)
	return m
