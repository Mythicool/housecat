class_name KitchenThings
extends RefCounted
## Where people stand and sit in the kitchen, and the loose things that a cat can push down. The props module makes real bodies of the list (Plan.loose).

const TOP := KitchenParts.TOP
const BAR := KitchenPlaces.BAR_TOP
const TABLE_TOP := 0.745
const SILL_N := 1.128            ## window sills
const SILL_W := 0.958


static func stations() -> void:
	Plan.station(&"stove", Kit.put(-5.52, 0, -4.005, 90))
	Plan.station(&"sink", Kit.put(-4.20, 0, -4.02))
	Plan.station(&"counter", Kit.put(-3.32, 0, -4.02))
	Plan.station(&"coffee", Kit.put(-2.86, 0, -4.02))
	Plan.station(&"treats", Kit.put(-2.42, 0, -4.02))
	Plan.station(&"fridge", Kit.put(-2.99, 0, -2.84, -90))
	Plan.station(&"trash", Kit.put(-2.34, 0, -2.40, -90))
	Plan.station(&"bowl", Kit.put(-5.34, 0, -1.76, 180))
	Plan.station(&"table", Kit.put(-5.72, 0.48, -2.07, 7), &"sit")
	Plan.station(&"table_guest", Kit.put(-4.99, 0.45, -2.72, 104), &"sit")
	Plan.station(&"bar", Kit.put(-4.17, 0.72, -1.66, 180), &"sit")


static func list() -> void:
	var put := func(kind: StringName, x: float, y: float, z: float, yaw := 0.0, options := {}) -> void: Plan.loose_thing(kind, Kit.put(x, y, z, yaw), options)
	# --- the stone, close to its edge at z = -4.395
	put.call(&"glass", -5.60, TOP, -4.450, 0, {"holds": "water", "worth": 12})
	put.call(&"mug", -5.02, TOP, -4.840, 250, {"color": Color(0.80, 0.42, 0.30), "holds": "coffee"})
	put.call(&"bowl", -5.42, TOP, -4.720, 0, {"color": Color(0.86, 0.82, 0.70), "size": 0.13, "title": "fruit bowl"})
	# Rest the bottom three on the flared inner wall, then nest the
	# last orange in the triangle between their shoulders.
	for f: Array in [[&"apple", -5.4566, 0.0133, -4.7412], [&"apple", -5.3834, 0.0133, -4.7412],
			[&"orange", -5.420, 0.0107, -4.6777], [&"orange", -5.420, 0.0718, -4.7156]]:
		put.call(f[0], f[1], TOP + f[2], f[3], 40.0 * f[2])
	put.call(&"jar", -5.93, TOP, -4.800, 10, {"holds": "honey"})
	put.call(&"plate", -3.045, TOP, -4.520, 0, {"size": 0.19})
	put.call(&"bread", -3.050, TOP + 0.014, -4.522, 25, {"title": "toast"})
	# The flat stone beside the plate supports the full length of the blade.
	put.call(&"knife", -2.921, TOP, -4.499, 4, {"title": "butter knife"})
	put.call(&"mug", -2.675, TOP, -4.545, 130, {"color": Color(0.93, 0.90, 0.82)})
	put.call(&"spoon", -2.605, TOP, -4.470, 15)
	for i in 3: put.call(&"egg", -2.085 + i * 0.052, TOP, -4.470 + 0.012 * (i % 2), i * 50.0)
	put.call(&"milk_carton", -3.055, TOP, -4.682, 160)
	put.call(&"sponge", -3.86, TOP, -4.445, 12)
	# --- window sills: herbs, a snow globe, room for a cat between them
	for i in 3: put.call(&"plant_pot", -4.98 + i * 0.165, SILL_N, -5.035, i * 70.0, {"plant": ["basil", "chives", "parsley"][i], "size": 0.056})
	put.call(&"candle", -3.44, SILL_N, -5.02, 0, {"color": Color(0.93, 0.89, 0.80)})
	put.call(&"figure", -3.30, SILL_N, -5.03, 160, {"title": "china hen"})
	put.call(&"snow_globe", -6.655, SILL_W, -2.40, -90, {"scene_id": 2})
	put.call(&"plant_pot", -6.660, SILL_W, -3.22, 30, {"plant": "cactus", "size": 0.045})
	# --- open shelves beside the wall cupboards
	var labels := ["flour", "sugar", "rice", "oats", "pasta", "coffee", "tea", "salt"]
	for i in 8: put.call(&"jar", -2.085 + (i % 3) * 0.132 + 0.008 * (i / 3), [1.676, 1.908, 1.438][i / 3], -4.835 + 0.012 * (i % 2), 180.0 + (i * 37 % 20) - 10.0, {"label": labels[i], "holds": labels[i]})
	# --- table: somebody left in the middle of breakfast
	var t := KitchenPlaces.TABLE
	put.call(&"vase", t.x - 0.10, TABLE_TOP, t.z - 0.14, 0, {"motif": 2, "color": Color(0.46, 0.60, 0.66), "holds": "twigs"})
	put.call(&"plate", t.x + 0.10, TABLE_TOP, t.z + 0.27, 0, {"size": 0.21})
	put.call(&"bread", t.x + 0.10, TABLE_TOP + 0.014, t.z + 0.27, -35, {"title": "toast with a bite", "bitten": true})
	put.call(&"mug", t.x + 0.31, TABLE_TOP, t.z + 0.10, 80, {"color": Color(0.36, 0.48, 0.52), "holds": "tea"})
	put.call(&"bowl", t.x + 0.33, TABLE_TOP, t.z - 0.16, 0, {"color": Color(0.93, 0.90, 0.82), "size": 0.075, "holds": "cereal"})
	put.call(&"spoon", t.x + 0.235, TABLE_TOP, t.z - 0.20, 40)
	put.call(&"cereal_box", t.x + 0.10, TABLE_TOP, t.z - 0.30, 155)
	put.call(&"magazine", t.x - 0.25, TABLE_TOP, t.z + 0.17, 18, {"edition": "news", "title": "newspaper"})
	put.call(&"glasses", t.x - 0.22, TABLE_TOP + 0.006, t.z + 0.15, 40)
	# --- bar
	put.call(&"wine_glass", -4.055, BAR, -0.925, 0)
	put.call(&"candle", -4.43, BAR, -1.02, 0, {"color": Color(0.70, 0.22, 0.16)})
	put.call(&"keys", -4.80, BAR, -1.27, 30)
	put.call(&"letter", -4.70, BAR, -1.06, 14, {"post_id": 11})
	put.call(&"letter", -4.67, BAR + 0.002, -1.08, -22, {"post_id": 12})
	put.call(&"pen", -4.56, BAR, -1.13, 65)
	put.call(&"phone", -4.13, BAR, -1.275, -12, {"post_id": 1})
	# --- open shelf
	var s := KitchenPlaces.BOARDS
	for i in 4: put.call(&"jar", -6.44 + i * 0.125, s[1], -1.20 - 0.02 * (i % 2), i * 13.0, {"holds": ["beans", "lentils", "nuts", "corn"][i], "size": 1.25})
	for i in 2: put.call(&"bottle", -5.90 + i * 0.085, s[1], -1.19 - 0.03 * i, 0, {"color": [Color(0.16, 0.26, 0.12), Color(0.40, 0.20, 0.08)][i]})
	put.call(&"picture_frame", -6.32, s[4], -1.17, 8, {"picture": "robin and the cat"})
	put.call(&"vase", -6.02, s[4], -1.20, 0, {"motif": 3, "color": Color(0.80, 0.50, 0.36), "holds": "dry flowers"})
	put.call(&"plant_pot", -5.83, s[4], -1.20, 0, {"plant": "fern", "size": 0.06})
	put.call(&"toy_mouse", -6.38, s[2], -1.24, 60, {"coat": Color("b5805d")})
	# --- on the refrigerator, and in it
	put.call(&"cereal_box", -1.93, 1.80, -3.17, 75)
	put.call(&"bottle", -1.90, 1.80, -2.78, 0, {"color": Color(0.36, 0.10, 0.10)})
	put.call(&"bowl", -2.10, 1.80, -2.80, 0, {"color": Color(0.55, 0.66, 0.70), "size": 0.10})
	# --- floor
	put.call(&"ball", -5.42, 0.0, -3.30, 0, {"title": "ball with a bell"})
	put.call(&"hair_tie", -3.278, 0.0, -4.30, 0, {"braid": Color("933650")})
	put.call(&"toy_mouse", -4.46, 0.0, -1.92, 130)
	put.call(&"spring", -2.62, 0.0, -2.35, 20)
