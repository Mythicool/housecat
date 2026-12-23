class_name Bedroom
extends RefCounted
## Keep the dressing area south of the bed so the inward swinging entrance stays empty.

static func steps() -> Array:
	return [
		{"at": 350, "name": "Making the bedroom comfortable", "run": func() -> void:
			await build(World.house)
			BedroomThings.stations()
			BedroomThings.list()},
	]


static func build(house: Node3D) -> Node3D:
	var room := Node3D.new()
	room.name = "Bedroom"
	house.add_child(room)
	# Yield between pieces rather than touching the material cache from worker threads.
	var pieces: Array[Callable] = [BedroomBed.build, BedroomStorage.wardrobe, BedroomStorage.dresser,
		BedroomDetails.bedsides, BedroomDetails.chair, BedroomDetails.rug, BedroomDetails.basket, BedroomDetails.walls]
	for piece: Callable in pieces:
		var node := Node3D.new()
		node.name = piece.get_method().to_pascal_case()
		room.add_child(node)
		piece.call(node)
		await World.get_tree().process_frame
	BedroomLife.start(room)
	return room
