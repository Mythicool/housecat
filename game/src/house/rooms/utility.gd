class_name UtilityRoom
extends RefCounted
## Separate boot pieces keep the loading screen responsive on the Sandy Bridge CPU.


static func steps() -> Array:
	return [{"at": 350, "name": "Furnishing the utility room", "run": func() -> void:
		await build(World.house)
		UtilityThings.list()
		UtilityThings.stations()}]


static func pieces() -> Array[Callable]:
	return [UtilityMachines.washer, UtilityMachines.dryer, UtilityStorage.worktop, UtilityStorage.shelf, UtilityStorage.basket,
		UtilityCleaning.litter, UtilityCleaning.dock, UtilityCleaning.tools, UtilityStorage.ironing_board, UtilityStorage.sack,
		UtilityStorage.boiler, UtilityCloth.line]


static func build(house: Node3D) -> Node3D:
	var room := Node3D.new()
	room.name = "Utility"
	house.add_child(room)
	for piece: Callable in pieces():
		var root := Node3D.new()
		root.name = piece.get_method().to_pascal_case()
		room.add_child(root)
		piece.call(root)
		await World.get_tree().process_frame
	return room
