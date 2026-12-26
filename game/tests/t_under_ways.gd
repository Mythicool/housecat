extends "res://tests/under_bench.gd"
## The two ways of the Under, and a house that notices nothing. The parts do not need each other:
##   --only=frame,in,out,carry,house,quit,sleep,many


func go() -> void:
	for part: StringName in [&"frame", &"in", &"out", &"carry", &"house", &"quit", &"sleep", &"many"]:
		if wants(part) and has_method("_" + part): await call("_" + part)


func _frame() -> void:
	await there()
	var cat := World.cat as Cat
	expect(under.inside and Under.is_in(cat.global_position), "the cat is there: %s" % cat.global_position)
	await secs(1.5)
	expect(cat.is_on_floor() and cat.global_position.distance_to(Under.HERE) < 0.4, "it stands where it arrives: %s" % cat.global_position)
	hold("forward")
	await secs(1.0)
	release("forward")
	expect(cat.global_position.x > Under.HERE.x + 0.5, "it walks to the east: %s" % cat.global_position)
	expect(cat.rescues == 0, "nobody had to rescue it")
	await home()
	expect(not under.inside and cat.global_position.distance_to(Vector3(-1.2, 0.0, 1.88)) < 0.4, "it is home again: %s" % cat.global_position)
	expect(World.house.visible, "the house is there")
