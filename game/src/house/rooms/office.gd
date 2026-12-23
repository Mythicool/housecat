class_name OfficeRoom
extends RefCounted
## Detached pieces use the same worker pattern as the kitchen; tree-only light work follows.


static func steps() -> Array:
	return [{"at": 350, "name": "Furnishing the office", "run": func() -> void:
		await build(World.house)
		OfficeThings.stations()
		OfficeThings.list()}]


static func pieces() -> Array[Callable]:
	return [OfficeDesk.build, OfficeTech.build, OfficeChair.build, OfficeStorage.bookshelf,
		OfficeStorage.printer, OfficeDetails.board, OfficeDetails.floor_details,
		OfficeDetails.boxes, OfficeDetails.guitar]


static func build(house: Node3D) -> Node3D:
	OfficeParts.warm()
	var list := pieces()
	var roots: Array[Node3D] = []
	for i in list.size():
		var n := Node3D.new()
		n.name = "OfficePiece%d" % i
		roots.append(n)
	var job := WorkerThreadPool.add_group_task(func(i: int) -> void:
		list[i].call(roots[i]), list.size(), -1, true, "office")
	while not WorkerThreadPool.is_group_task_completed(job):
		await World.get_tree().process_frame
	WorkerThreadPool.wait_for_group_task_completion(job)
	var room := Node3D.new()
	room.name = "Office"
	for r in roots:
		room.add_child(r)
	house.add_child(room)
	OfficeDesk.lamp(room)
	return room
