class_name BathRoom
extends RefCounted
## tests/t_rooms.gd checks that nothing stands in the doorway (BathParts.check_places, check_geometry).

static func steps() -> Array:
	return [{"at": 350, "name": "Fitting the bathroom", "run": func() -> void:
		build(World.house)
		BathThings.list()
		BathThings.stations()}]


static func build(house: Node3D) -> Node3D:
	var room := Node3D.new()
	room.name = "Bath"
	house.add_child(room)
	BathFixtures.tub(room)
	BathFixtures.toilet(room)
	BathBasin.build(room)
	BathDetails.walls(room)
	BathDetails.towels(room)
	BathDetails.shelf(room)
	BathDetails.basket(room)
	BathDetails.floor_things(room)
	return room
