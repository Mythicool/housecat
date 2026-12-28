extends Bench
## Use the same arguments in main.tscn and depot.tscn. The editor can also
## name orphan nodes while their owners are still available for inspection.

func go() -> void:
	var under := World.stage.get_node_or_null(^"Under")
	var hall := World.stage.get_node_or_null(^"Depot")
	print("  entry ", World.main.scene_file_path, "  Under ", under != null, "  Depot ", hall != null)
	await wait(40)
	_report("house")
	if under: await under.build(true)
	if hall:
		await hall.build(true)
		await hall.enter(&"test")
		await wait(10)
		await hall.leave(&"test")
		await wait(10)
		expect(not hall.inside and not hall.is_travelling, "back in the house before quit")
	await wait(20)
	_report("finished")
	expect(World.state == &"playing", "game still running")


func _report(phase: String) -> void:
	if not OS.is_debug_build(): return
	var ids := Node.get_orphan_node_ids()
	print("  audit ", phase, " ", ids.size(), " nodes")
	for id in ids:
		var n := instance_from_id(id) as Node
		if not is_instance_valid(n): continue
		var script := n.get_script() as Script
		print("  orphan ", n, " name=", n.name, " parent=", n.get_parent(), " children=", n.get_child_count(),
				" script=", script.resource_path if script else "", " meta=", n.get_meta_list())
		for connection in n.get_incoming_connections():
			var emitter: Object = connection.signal.get_object()
			if emitter is Node: print("    signal ", emitter, " ", connection.signal.get_name())
