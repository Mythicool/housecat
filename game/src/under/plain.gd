extends RefCounted
## The plain materials of the engine that this place uses. For each new combination of settings the engine writes a shader and translates it: 45 ms on the main core, in the middle of the living room.
## So reader.gd makes one of each on another core while the house is being built, and holds it. The engine keeps the shader as long as somebody holds one. Colours and pictures may be changed freely.
## A new StandardMaterial3D belongs into this file, and into all().

static func all() -> Array[StandardMaterial3D]: return [glint(), mark(), strip(), lamp(), day()]


## Shines by itself and always looks at the eye: the flash on a lost thing.
static func glint() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## A soft shade on a floor, many in one mesh: the strength of each stands in its colour.
static func mark() -> StandardMaterial3D:
	var m := _shade()
	m.vertex_color_use_as_albedo = true
	return m


## A soft shade on a floor, one long picture that ends at its edges.
static func strip() -> StandardMaterial3D:
	var m := _shade()
	m.texture_repeat = false
	return m


## A thing of glass or metal that can shine: the torch beside the eye.
static func lamp() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.emission_enabled = true
	return m


## Only its own colour, without any light: a bright room behind a hole.
static func day() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


static func _shade() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	return m
