class_name HallRoom
extends RefCounted
## The entry and cross hall share one clear route; the small chest clears the arch and radiator.


static func steps() -> Array:
	return [{"at": 348, "name": "Hanging up winter coats", "run": func() -> void:
		await build(World.house)
		HallThings.stations()
		HallThings.list()}]


static func build(house: Node3D) -> Node3D:
	HallParts.warm()
	var pieces: Array[Callable] = [HallStorage.console, HallStorage.chest, HallCoats.build, HallShoes.build, HallDetails.rugs, HallDetails.walls, HallDetails.umbrella_stand]
	var roots: Array[Node3D] = []
	for piece: Callable in pieces:
		var n := Node3D.new()
		n.name = piece.get_method().to_pascal_case()
		roots.append(n)
	# The dummy renderer's RID pool is not safe for simultaneous mesh creation during headless audits.
	if DisplayServer.get_name() == "headless":
		for i in pieces.size():
			pieces[i].call(roots[i])
	else:
		var worker := func(i: int) -> void:
			pieces[i].call(roots[i])
		var job := WorkerThreadPool.add_group_task(worker, pieces.size(), -1, true, "hall")
		while not WorkerThreadPool.is_group_task_completed(job):
			await World.get_tree().process_frame
		WorkerThreadPool.wait_for_group_task_completion(job)
	var room := Node3D.new()
	room.name = "Hall"
	for root: Node3D in roots:
		room.add_child(root)
	house.add_child(room)
	HallLife.start(room)
	return room
