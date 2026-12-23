class_name LivingShade
extends RefCounted
## What a lampshade does to the light of its lamp. The lamps of the house are points, so a shade that throws a real shadow draws circles with hard edges on the ceiling.
## A real bulb is wide, and its circles fade out over the width of a hand. So a shade throws no shadow for lamps (it still does for the sun), and the lamp shines through a soft picture
## that is worked out here: open above and below, warm and weak where the light has to go through the cloth.
##   LivingShade.soften(&"floor_lamp", 57.0, 125.0)      # angles from straight up, in degrees, where the cloth begins and ends
##   LivingShade.trim()                                  # once, when all lamps are there

const LAYER := 1 << 19                    ## picture layer of things that throw no shadow for lamps
static var _pictures := {}                ## they must live longer than the lamps


## cloth: how much of the light comes through the shade. above, below: how much comes out at the openings (less than 1 with a disc of glass there).
static func soften(id: StringName, top: float, bottom: float, cloth := Color(0.27, 0.205, 0.135), above := 1.0, below := 1.0) -> void:
	var lamp: Dictionary = World.light.lamps.get(id, {})
	if lamp.is_empty(): return
	const H := 256
	var img := Image.create_empty(H / 2, H, false, Image.FORMAT_RGB8)
	for y in H:
		var a := (y + 0.5) / H * 180.0
		var through := smoothstep(top - 13.0, top + 15.0, a) * (1.0 - smoothstep(bottom - 15.0, bottom + 13.0, a))
		var free := above if a < 90.0 else below
		img.fill_rect(Rect2i(0, y, H / 2, 1), Color(free, free, free).lerp(cloth, through).linear_to_srgb())
	var picture := ImageTexture.create_from_image(img)
	(lamp.light as OmniLight3D).light_projector = picture
	_pictures[id] = picture
	for g: Node in (lamp.node as Node).find_children("*", "GeometryInstance3D", true, false): (g as GeometryInstance3D).layers = LAYER


static func trim() -> void:
	for id: StringName in World.light.lamps: (World.light.lamps[id].light as Light3D).shadow_caster_mask &= ~LAYER
