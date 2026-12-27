extends "res://tests/depot_bench.gd"
## The two ways of the Depot, and a house that notices nothing. The parts do not need each other:
##   --only=frame,in,out,carry,house,quit,many


func go() -> void:
	for part: StringName in [&"frame"]:
		if wants(part): await call("_" + part)


func _frame() -> void:
	if World.main.scene_file_path == "res://depot.tscn": expect(Depot.now != null, "the start scene has loaded the place")
	await there()
	var cat := World.cat as Cat
	expect(depot.inside and Depot.is_in(cat.global_position), "the cat is there: %s" % cat.global_position)
	await secs(1.5)
	expect(cat.is_on_floor() and cat.global_position.distance_to(Depot.HERE) < 0.4, "it stands where it arrives: %s" % cat.global_position)
	hold("forward")
	await secs(1.0)
	release("forward")
	expect(cat.global_position.z < Depot.HERE.z - 0.5, "it walks to the north: %s" % cat.global_position)
	expect(cat.rescues == 0, "nobody had to rescue it")
	await home()
	expect(not depot.inside and Props.INSIDE.has_point(cat.global_position + Vector3.UP * 0.1), "it is home again: %s" % cat.global_position)
	expect(World.house.visible, "the house is there")
