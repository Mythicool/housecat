extends RefCounted
## The living room. Every piece stands at a place of the table AT, the pieces themselves are in src/house/furniture/living_*.gd.
## A round place of 1.3 m for the fir tree is free around TREE.

const TREE := Vector3(-0.36, 0.0, 3.90)
const SHELF_Y := 1.52

## x, z, degrees. The front of a piece looks north at 0, west at 90, south at 180, east at -90. The pieces at a wall stand at the point where their back touches it
## (television and records: the middle of the cabinet).
const AT := {
	&"sofa": [-1.20, 2.50, 0.0], &"armchair": [-4.70, 2.15, 126.0], &"rug": [-1.20, 1.32, 0.0], &"coffee": [-1.24, 1.20, 1.5], &"side": [-4.30, 2.68, 20.0],
	&"floor_lamp": [-4.52, 1.50, 200.0], &"fire": [-6.60, 3.14, -90.0], &"bookcase": [-6.60, 4.43, -90.0], &"piano": [-5.84, -0.94, 180.0], &"stool": [-5.80, 0.10, 184.0],
	&"tv": [-1.05, -0.53, 180.0], &"records": [0.13, 0.17, 90.0], &"cat_tree": [-6.24, 2.00, -90.0], &"cat_bed": [-5.86, 0.90, -80.0], &"toys": [-2.60, 2.86, 0.0],
	&"monstera": [-2.92, 4.66, 300.0], &"fern": [-6.33, -0.06, 0.0], &"window_seat": [-1.60, 5.00, 0.0], &"wall_shelf": [0.34, 0.10, 90.0],
}


static func steps() -> Array:
	return [
		{"at": 300, "name": "Plumping the cushions", "run": func() -> void:
			var r := root()
			LivingSofa.sofa(r, place(&"sofa"))
			LivingSofa.armchair(r, place(&"armchair"))},
		{"at": 302, "name": "Beating the rug", "run": func() -> void:
			var r := root()
			LivingRug.make(r, place(&"rug"))
			LivingTables.coffee(r, place(&"coffee"))
			LivingTables.side(r, place(&"side"))
			LivingTables.floor_lamp(r, place(&"floor_lamp"))},
		{"at": 304, "name": "Lighting the fire", "run": func() -> void: LivingFire.make(root(), place(&"fire"))},
		{"at": 306, "name": "Sorting two hundred books", "run": func() -> void: LivingBooks.bookcase(root(), place(&"bookcase"))},
		{"at": 308, "name": "Tuning the piano", "run": func() -> void:
			LivingPiano.make(root(), place(&"piano"))
			LivingPiano.stool(root(), place(&"stool"))},
		{"at": 310, "name": "Tangling cables", "run": func() -> void:
			LivingMedia.television(root(), place(&"tv"))
			LivingMedia.records(root(), place(&"records"))
			LivingTables.table_lamp(root(), place(&"records") * Kit.put(0.37, LivingThings.RECORDS, 0.04, 30))},
		{"at": 312, "name": "Watering the plants", "run": func() -> void:
			var r := root()
			LivingPlants.monstera(r, place(&"monstera"))
			LivingPlants.fern(r, place(&"fern") * Kit.put(0, LivingTables.stand(r, place(&"fern")), 0))
			LivingPlants.pothos(r, place(&"wall_shelf") * Kit.put(-0.31, SHELF_Y, -0.105))},
		{"at": 314, "name": "Hanging pictures", "run": func() -> void: _walls(root())},
		{"at": 316, "name": "Claiming the best places", "run": func() -> void:
			var r := root()
			LivingCat.tree(r, place(&"cat_tree"))
			LivingCat.bed(r, place(&"cat_bed"))
			LivingCat.basket(r, place(&"toys"))},
		{"at": 319, "name": "Trimming the lamps", "run": func() -> void:
			root().add_child(LivingHours.new())
			LivingShade.soften(&"ceiling_living", 64.0, 116.0, Color(0.23, 0.18, 0.125), 0.55, 0.80)      # the linen drum on the ceiling
			LivingShade.trim()
			var on_shelf := func(what: StringName) -> Transform3D: return place(what) * (Kit.put(0, SHELF_Y, 0) if what == &"wall_shelf" else Kit.HERE)
			LivingThings.stations(on_shelf)
			LivingThings.list(on_shelf)},
	]


static func _walls(r: Node3D) -> void:
	LivingWalls.window_seat(r, place(&"window_seat"))[0].place(0.94)      # somebody has left it open, and there is a blanket in it
	LivingWalls.shelf(r, place(&"wall_shelf") * Kit.put(0, SHELF_Y, 0), Vector3(0.92, 0.028, 0.205))
	for o: StringName in [&"porch", &"living_south", &"living_west"]: LivingWalls.rod(r, o)
	LivingClock.make(r, Fixtures.at_wall(Vector3(-5.84, 0, -0.94), 180.0, 1.86))
	var k := Kit.new()
	var oak := Mats.of("oak", Color(0.62, 0.52, 0.44))
	var black := Mats.of("black_metal")
	var gold := Mats.of("brass", Color(0.86, 0.80, 0.68))
	# a cat has been up there: nothing hangs quite straight
	LivingWalls.picture(k, Fixtures.at_wall(Vector3(-1.05, 0, -0.94), 180.0, 1.80) * Kit.put(0, 0, 0, 0, 0, 0.5), 0, Vector2(0.98, 0.62), oak)
	LivingWalls.picture(k, Fixtures.at_wall(Vector3(-6.60, 0, 2.02), -90.0, 1.86) * Kit.put(0, 0, 0, 0, 0, -3.2), 5, Vector2(0.24, 0.24), black, 0.045, 0.014)
	LivingWalls.picture(k, Fixtures.at_wall(Vector3(-2.92, 0, 5.0), 0.0, 1.72), 3, Vector2(0.21, 0.30), black, 0.045, 0.014)
	LivingWalls.picture(k, Fixtures.at_wall(Vector3(0.34, 0, 3.26), 90.0, 1.60), 2, Vector2(0.33, 0.42), gold, 0.0, 0.034)
	LivingWalls.picture(k, Fixtures.at_wall(Vector3(0.34, 0, 3.86), 90.0, 1.66) * Kit.put(0, 0, 0, 0, 0, 1.0), 4, Vector2(0.44, 0.30), oak, 0.04)
	LivingWalls.picture(k, Fixtures.at_wall(Vector3(0.34, 0, 4.46), 90.0, 1.58), 1, Vector2(0.34, 0.34), black, 0.05, 0.014)
	k.build(r, "Pictures", Kit.HERE, false)


## Everything of this room hangs below one node.
static func root() -> Node3D:
	var r := World.house.get_node_or_null(^"Living") as Node3D
	if r == null:
		r = Node3D.new()
		r.name = "Living"
		World.house.add_child(r)
	return r


## Builds the whole room again (for the live bench).
static func again() -> void:
	var old := World.house.get_node_or_null(^"Living")
	if old: old.free()
	Plan.loose.clear()
	LivingKit.forget()
	for s: Dictionary in steps(): await s.run.call()
	World.light.refresh()


static func place(what: StringName) -> Transform3D:
	var a: Array = AT[what]
	return Kit.put(a[0], 0, a[1], a[2])
