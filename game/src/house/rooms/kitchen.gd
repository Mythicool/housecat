extends RefCounted
## Boot steps of the kitchen. The pieces are built on all processor cores at once: every piece gets a node of its own that is not in the tree yet, so the threads do not meet.
## Rules for a piece: static func piece(root: Node3D), materials only through KitchenParts.m (all of them are made before), nothing of World except constants. What needs the tree or the light module is in KitchenLife.

static func steps() -> Array:
	return [
		{"at": 320, "name": "Printing the calendar", "run": func() -> void: await KitchenParts.make_prints(World.stage)},
		{"at": 321, "name": "Fitting the kitchen", "run": func() -> void:
			await build(World.house)
			KitchenThings.stations()
			KitchenThings.list()},
	]


static func pieces() -> Array[Callable]:
	return [KitchenCabinets.north, KitchenCabinets.west, KitchenCabinets.wall_units, KitchenCabinets.hood, KitchenMachines.stove, KitchenMachines.fridge, KitchenMachines.dishwasher,
		KitchenPlaces.bar, KitchenPlaces.seats, KitchenPlaces.shelf, KitchenPlaces.cat_corner, KitchenPlaces.trash, KitchenPlaces.counters, KitchenPlaces.walls, KitchenPlaces.crumbs]


static func build(house: Node3D) -> Node3D:
	KitchenParts.warm()
	var list := pieces()
	var roots: Array[Node3D] = []
	for p in list:
		var n := Node3D.new()
		n.name = p.get_method().to_pascal_case()
		roots.append(n)
	var job := WorkerThreadPool.add_group_task(func(i: int) -> void: list[i].call(roots[i]), list.size(), -1, true, "kitchen")
	while not WorkerThreadPool.is_group_task_completed(job): await World.get_tree().process_frame
	WorkerThreadPool.wait_for_group_task_completion(job)
	var room := Node3D.new()
	room.name = "Kitchen"
	for r in roots: room.add_child(r)
	house.add_child(room)
	KitchenLife.start(room)
	return room
