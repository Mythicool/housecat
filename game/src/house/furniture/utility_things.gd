class_name UtilityThings
extends RefCounted
## Undersides lie on the exact shelf/worktop plane. Props owns every movable object.

const P := preload("res://src/house/furniture/utility_parts.gd")


static func stations() -> void:
	Plan.station(&"washer", Kit.put(-0.43, 0, -3.90))
	Plan.station(&"litter", Kit.put(-0.43, 0, -3.62, -90))
	Plan.station(&"broom", Kit.put(-0.10, 0, -3.19, -90))


static func list() -> void:
	# The right-hand end of the counter is a small sorting space beside the basket.
	put(&"detergent_bottle", Vector3(-0.12, P.TOP, -4.84), -8, {"color": Color(0.71, 0.75, 0.49), "title": "wool wash", "size": Vector3(0.085, 0.23, 0.08)})
	put(&"spray_bottle", Vector3(0.11, P.TOP, -4.83), 15, {"color": P.BLUE, "title": "stain remover", "size": Vector3(0.065, 0.23, 0.075)})
	put(&"sponge", Vector3(0.25, P.TOP, -4.48), 12, {"size": Vector3(0.075, 0.025, 0.055)})
	put(&"sock", Vector3(0.01, P.TOP, -4.57), 82, {"color": Color(0.45, 0.47, 0.50), "title": "one missing its partner", "size": Vector3(0.12, 0.012, 0.055)})
	put(&"brush", Vector3(0.19, P.TOP, -4.64), -12, {"size": Vector3(0.09, 0.035, 0.045), "title": "laundry brush"})
	var pegs := [Vector3(-0.233, -4.455, 14), Vector3(-0.189, -4.472, 48), Vector3(-0.149, -4.504, 29),
		Vector3(-0.130, -4.453, 62), Vector3(-0.066, -4.465, 112), Vector3(-0.011, -4.442, 109),
		Vector3(0.089, -4.512, -27)]
	for peg: Vector3 in pegs:
		put(&"clothes_peg", Vector3(peg.x, P.TOP, peg.y), peg.z, {"size": Vector3(0.009, 0.011, 0.045)})
	# Someone was sorting the button jar. A mound with a few strays trails
	# towards the pegs. Keep the prop IDs, clearance and deterministic order.
	var scatter := [
		Vector2(-0.240, -4.661), Vector2(-0.251, -4.645), Vector2(-0.225, -4.650), Vector2(-0.233, -4.627),
		Vector2(-0.206, -4.643), Vector2(-0.219, -4.666), Vector2(-0.201, -4.659), Vector2(-0.213, -4.616),
		Vector2(-0.181, -4.648), Vector2(-0.182, -4.626), Vector2(-0.187, -4.670), Vector2(-0.213, -4.691),
		Vector2(-0.153, -4.599), Vector2(-0.164, -4.669), Vector2(-0.220, -4.597), Vector2(-0.159, -4.630),
		Vector2(-0.270, -4.691), Vector2(-0.194, -4.580), Vector2(-0.221, -4.556), Vector2(-0.104, -4.685)]
	var buttons := [P.BLUE, Color("a06946"), Color("e2c49c"), Color("849883"), P.BLUE]
	for i in scatter.size():
		var mark: Vector2 = scatter[i]
		put(&"button", Vector3(mark.x, P.TOP, mark.y), i * 27, {"size": Vector3(0.007, 0.003, 0.007), "color": buttons[i % buttons.size()]})
	# Tall objects are at the rear; low jars and loose lids sit near the shelf edge.
	put(&"detergent_bottle", Vector3(-0.81, P.SHELF, -4.85), 7, {"size": Vector3(0.12, 0.29, 0.10), "color": Color(0.70, 0.73, 0.50), "title": "washing liquid"})
	put(&"box", Vector3(-0.60, P.SHELF, -4.85), -3, {"size": Vector3(0.16, 0.24, 0.16), "sundry": "powder", "title": "washing powder", "color": Color(0.67, 0.45, 0.29)})
	put(&"light_bulb_box", Vector3(-0.39, P.SHELF, -4.88), 3, {"size": Vector3(0.10, 0.15, 0.10), "sundry": "bulb", "title": "spare warm bulb"})
	put(&"jar", Vector3(-0.21, P.SHELF, -4.79), 0, {"size": Vector3(0.095, 0.12, 0.095), "holds": "buttons", "title": "button jar"})
	put(&"jar", Vector3(-0.05, P.SHELF, -4.88), 6, {"size": Vector3(0.09, 0.13, 0.09), "holds": "soda crystals"})
	put(&"plant_pot", Vector3(0.20, P.SHELF, -4.84), -9, {"plant": "small succulent", "size": Vector3(0.10, 0.16, 0.10)})
	put(&"tin_can", Vector3(0.055, P.SHELF, -4.77), 0, {"size": Vector3(0.07, 0.085, 0.07), "sundry": "polish", "title": "old polish tin"})
	put(&"tin_can", Vector3(-0.39, P.SHELF, -4.77), 13, {"size": Vector3(0.065, 0.075, 0.065), "sundry": "sewing", "title": "sewing tin"})
	# A single sock has slipped behind the food sack, outside the west doorway.
	put(&"sock", Vector3(-1.09, 0, -4.74), 4, {"size": Vector3(0.055, 0.012, 0.14), "color": Color(0.75, 0.71, 0.62)})


static func put(kind: StringName, at: Vector3, yaw: float, options: Dictionary) -> void:
	# Catch unsupported placement and rotated footprint overlaps before handing objects to Props.
	var size: Vector3 = options["size"]
	var f := Kit.put(at.x, at.y, at.z, yaw)
	var envelope := AABB(f * Vector3(-size.x * 0.5, 0, -size.z * 0.5), Vector3.ZERO)
	for i in 8:
		envelope = envelope.expand(f * Vector3((float(i & 1) - 0.5) * size.x, float((i >> 1) & 1) * size.y, (float((i >> 2) & 1) - 0.5) * size.z))
	assert(envelope.position.x >= -1.54 and envelope.end.x <= 0.34, "Utility prop crosses wall: " + str(kind))
	var support := Rect2(-0.95, -4.98, 1.28, 0.57) if is_equal_approx(at.y, P.TOP) else Rect2(-0.94, -4.98, 1.26, 0.26)
	if at.y > 0:
		assert(support.encloses(Rect2(envelope.position.x, envelope.position.z, envelope.size.x, envelope.size.z)), "Utility prop overhangs: " + str(kind))
	for name_: String in P.bounds():
		assert(not envelope.grow(-0.00001).intersects(P.bounds()[name_]), "Utility prop inside furniture: %s / %s" % [kind, name_])
	for other: Dictionary in Plan.loose:
		if not other.has("utility_box"):
			continue
		assert(not envelope.intersects(other["utility_box"]), "Utility loose things overlap: %s / %s" % [kind, other["kind"]])
	Plan.loose_thing(kind, f, options)
	Plan.loose[-1]["utility_box"] = envelope
