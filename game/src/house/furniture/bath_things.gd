class_name BathThings
extends RefCounted
## Loose objects are declarations only; the shared props system owns their bodies.

const P := preload("res://src/house/furniture/bath_parts.gd")


static func stations() -> void:
	Plan.nest(P.BASIN * Kit.put(0, 0.70, 0.255, 90), "Curl up in the basin")
	Plan.station(&"toilet", P.TOILET * Kit.put(0, 0.435, 0.36, 180), &"sit")
	Plan.station(&"basin", P.BASIN * Kit.put(0, 0, 0.86), &"stand")
	Plan.station(&"shower", Kit.put(P.TUB.x, 0.21, -4.18), &"stand")


static func list() -> void:
	var before := Plan.loose.size()
	# Narrow marble side strips support small objects without covering the bowl.
	Plan.loose_thing(&"toothbrush_cup", P.BASIN * Kit.put(-0.304, P.COUNTER, 0.14), {"color": P.SAGE, "title": "toothbrush cup"})
	# The brushes stand on the bottom of the cup and lean against its rim, next to each other.
	for b: Array in [[35.0, Color(0.36, 0.57, 0.60)], [200.0, Color(0.83, 0.59, 0.48)]]:
		var a := deg_to_rad(b[0])
		var way := Vector3(sin(a), 0, cos(a)) * -0.019 + Vector3(cos(a), 0, -sin(a)) * 0.0085
		Plan.loose_thing(&"toothbrush", P.BASIN * Kit.put(-0.304 + way.x, P.COUNTER + 0.013, 0.14 + way.z, b[0], 25.0), {"color": b[1], "upright": true})
	Plan.loose_thing(&"soap", P.BASIN * Kit.put(0.302, P.COUNTER, 0.34, 13), {"color": Color(0.88, 0.80, 0.63)})
	Plan.loose_thing(&"comb", P.BASIN * Kit.put(0.256, P.COUNTER, 0.075, 78), {"title": "tortoiseshell comb"})
	Plan.loose_thing(&"nail_polish", P.BASIN * Kit.put(-0.305, P.COUNTER, 0.38), {"color": Color(0.43, 0.13, 0.17)})
	# The stool doubles as a low landing for a folded hand towel.
	Plan.loose_thing(&"hand_towel", Kit.put(P.STOOL.x, 0.32, P.STOOL.z + 0.025, 8), {"color": P.SAGE, "title": "folded hand towel"})
	Plan.loose_thing(&"rubber_duck", Kit.put(0.86, 0.21, -3.73, -25), {"color": Color(0.93, 0.68, 0.14)})
	Plan.loose_thing(&"shampoo", Kit.put(0.86, 0.64, -4.874), {"color": Color(0.35, 0.47, 0.39), "title": "shampoo"})
	Plan.loose_thing(&"shampoo", Kit.put(2.20, P.SHELF_TOP, -4.88, 8), {"color": Color(0.73, 0.59, 0.41), "title": "conditioner"})
	Plan.loose_thing(&"bottle", Kit.put(2.34, P.SHELF_TOP, -4.88, -11), {"color": Color(0.34, 0.46, 0.39), "title": "bath oil"})
	Plan.loose_thing(&"cotton_jar", Kit.put(2.50, P.SHELF_TOP, -4.88), {"holds": "cotton", "title": "cotton wool jar"})
	Plan.loose_thing(&"candle", Kit.put(2.69, P.SHELF_TOP, -4.85), {"color": P.CREAM})
	# Tank lid is a deliberately precarious home for the spare rolls.
	for i in 2:
		Plan.loose_thing(&"paper_roll", P.TOILET * Kit.put(-0.09 + i * 0.18, 0.825, 0.085), {"title": "spare toilet paper"})
	# A dedicated flat tub-end ledge would change its silhouette; the plant uses the shelf instead.
	Plan.loose_thing(&"plant_pot", Kit.put(2.74, P.SHELF_TOP, -4.95), {"plant": "small fern", "size": 0.032})
	_cupboard()
	assert(Plan.loose.size() - before == 40, "Bath supplies: forty loose things")


static func _cupboard() -> void:
	# Supplies sit on the two real birch boards; opening either door reveals a used cupboard.
	for x: float in [-0.23, 0.0, 0.23]:
		for z: float in [0.115, 0.325]:
			Plan.loose_thing(&"paper_roll", P.BASIN * Kit.put(x, 0.19, z), {"title": "spare toilet roll", "size": 0.105})
	for i in 3:
		Plan.loose_thing(&"shampoo", P.BASIN * Kit.put(-0.22 + i * 0.22, 0.404, 0.34, i * 17), {"title": ["refill shampoo", "bath wash", "conditioner"][i], "color": [P.SAGE, P.CREAM, Color(0.66, 0.49, 0.36)][i]})
	for i in 4:
		Plan.loose_thing(&"bottle", P.BASIN * Kit.put(-0.25 + i * 0.167, 0.404, 0.115), {"title": "small bath oil bottle", "size": 0.06, "color": Color(0.42, 0.49, 0.32)})
	for at: Vector2 in [Vector2(-0.11, 0.12), Vector2(0.11, 0.12), Vector2(-0.11, 0.33)]:
		Plan.loose_thing(&"soap", P.BASIN * Kit.put(at.x, 0.19, at.y), {"title": "wrapped spare soap", "size": 0.055, "color": P.CREAM})
	for i in 3:
		Plan.loose_thing(&"hand_towel", P.BASIN * Kit.put(-0.20 + i * 0.20, 0.404, 0.235), {"title": "folded washcloth", "size": 0.10, "color": P.CREAM if i % 2 == 0 else P.SAGE})
	for at: Vector2 in [Vector2(0.11, 0.33), Vector2(0.11, 0.225), Vector2(-0.11, 0.225), Vector2(0, 0.225)]:
		Plan.loose_thing(&"nail_polish", P.BASIN * Kit.put(at.x, 0.19, at.y), {"title": "spare nail polish", "color": Color(0.48, 0.22, 0.25)})
	Plan.loose_thing(&"soap", P.BASIN * Kit.put(-0.295, 0.404, 0.345), {"title": "little guest soap", "size": 0.04, "color": P.CREAM})
