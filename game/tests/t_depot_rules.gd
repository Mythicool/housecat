extends "res://tests/depot_bench.gd"
## The rule of the labels and the state of the hall. No window. The parts do not need each other: --only=pass,orders,fuss,stop,voice,lives,labels. They share one game well, labels goes home at its end


const Start := preload("res://src/depot/start.gd")


func go() -> void:
	await there([&"none"])
	for part: StringName in [&"pass", &"orders", &"fuss", &"stop", &"voice", &"lives", &"labels"]:
		if not wants(part): continue
		depot.tags.sleep()
		depot.pulse.sleep()
		await call("_" + part)


func _thing(x: float) -> Prop: return Props.make(&"box", Transform3D(Basis.IDENTITY, Depot.at(x, 0.0, 4.0)))


func _mover() -> Node3D:
	var m := StaticBody3D.new()
	m.add_to_group(&"depot_mover")
	depot.place.add_child(m)
	return m


## Runs the time of one node without waiting for it.
func _pass_time(n: Node, seconds: float) -> void: for i in int(seconds * 60.0): n._physics_process(1.0 / 60.0)


func _labels() -> void:
	var tags: Node = depot.tags
	var news := []
	tags.put_on.connect(func(b: Node3D, k: StringName, by_cat: bool) -> void: news.append(["on", b, k, by_cat]))
	tags.taken_off.connect(func(b: Node3D, k: StringName, why: StringName) -> void: news.append(["off", b, k, why]))
	expect(tags.put(World.cat, &"express") and tags.of(World.cat) == &"express", "the cat can wear a label")
	expect(not tags.put(null, &"express") and not tags.put(depot, &"express") and not tags.put(World.cat, &"gift"), "a hall cannot, nobody cannot, and GIFT is no label")
	var things: Array[Prop] = []
	for i in 8:
		things.append(_thing(i * 0.6))
		tags.put(things[i], &"fragile")
	expect(tags.bearers().size() == 8 and tags.of(World.cat) == &"" and news.has(["off", World.cat, &"express", &"pushed"]), "the ninth label pushes out the oldest")
	tags.off(things[0])
	expect(not tags.has(things[0], &"fragile") and news.back() == ["off", things[0], &"fragile", &"done"], "a job is done")
	_pass_time(tags, 39.0)
	expect(tags.bearers(&"fragile").size() == 7, "after 39 s they still stick")
	_pass_time(tags, 2.0)
	expect(tags.bearers().is_empty() and news.back()[3] == &"old", "after 41 s they have fallen off")
	tags.put(things[0], &"dangerous")
	_pass_time(tags, 12.5)
	expect(tags.of(things[0]) == &"", "danger is over after 12 s")
	tags.put(World.cat, &"heavy")
	tags.slippery(World.cat, true)
	expect(tags.of(World.cat) == &"" and not tags.put(World.cat, &"heavy"), "in peanuts nothing sticks")
	tags.slippery(World.cat, false)
	expect(tags.put(World.cat, &"heavy"), "and without them it does")
	tags.put(things[1], &"heavy")
	Props.all.erase(things[1])
	things[1].free()
	_pass_time(tags, 0.1)
	expect(tags.bearers().size() == 1, "a thing that is gone wears nothing")
	await home()
	expect(tags.bearers().is_empty(), "nothing of it comes home")


func _pass() -> void:
	var tags: Node = depot.tags
	var a := _thing(0.0)
	var b := _thing(1.0)
	var c := _thing(2.0)
	tags.put(a, &"express", true)
	expect(not tags.bump(a, b, 0.8) and tags.has(a, &"express"), "a soft bump of 0.8 m/s passes nothing on")
	expect(tags.bump(a, b, 1.2) and tags.has(b, &"express") and not tags.has(a, &"express"), "a bump of 1.2 m/s does")
	expect(not tags.bump(a, b, 3.0) and tags.has(b, &"express"), "not back at once")
	expect(tags.bump(c, b, 3.0) and tags.has(c, &"express"), "but on to a third one, whoever hit whom")
	_pass_time(tags, 1.1)
	expect(tags.bump(b, c, 3.0) and tags.has(b, &"express"), "after a second it may go back")
	var m := _mover()
	var before: float = depot.pulse.fuss
	_pass_time(tags, 1.1)
	expect(tags.bump(b, m, 2.0) and is_equal_approx(depot.pulse.fuss, before + 4.0), "a label of the cat on a machine is worth 4 fuss")
	m.free()


func _orders() -> void:
	var tags: Node = depot.tags
	var a := _thing(0.0)
	expect(tags.orders(a).is_empty(), "no label, no orders")
	tags.put(a, &"dangerous")
	expect(tags.orders(a) == {"goal": &"away", "pace": 1.6, "distance": 4.0, "crew": 0}, "danger: %s" % tags.orders(a))
	tags.put(a, &"heavy")
	expect(tags.orders(a) == {"goal": &"scale", "pace": 0.8, "distance": 4.0, "crew": 6}, "and heavy: %s" % tags.orders(a))
	tags.put(a, &"express")
	expect(tags.kinds(a) == ([&"heavy", &"express"] as Array[StringName]) and tags.orders(a).goal == &"tube", "a third one pushes out the first: %s" % [tags.kinds(a)])
	tags.put(a, &"heavy", false, a.global_position + Vector3(0.0, 0.1, 0.0))
	expect(tags.of(a) == &"heavy" and (tags.place_of(a, &"heavy").at as Vector3).is_equal_approx(a.global_basis.inverse() * Vector3(0.0, 0.1, 0.0)), "the same again is the newest, and knows its place")


func _fuss() -> void:
	var pulse: Node = depot.pulse
	pulse.set_physics_process(false)
	var steps := []
	pulse.step_changed.connect(func(s: StringName, _b: StringName) -> void: steps.append(s))
	expect(pulse.step == &"calm" and is_equal_approx(pulse.speed, 0.8), "it begins calm, at 0.8")
	pulse.add(26.0, &"test")
	expect(pulse.step == &"busy", "26 is busy")
	_pass_time(pulse, 1.0)
	expect(is_equal_approx(pulse.speed, 1.2), "at 1.2: %.2f" % pulse.speed)
	_pass_time(pulse, 8.5)
	expect(is_equal_approx(pulse.fuss, 26.0), "for ten seconds it does not fall")
	_pass_time(pulse, 5.0)
	expect(pulse.step == &"calm" and pulse.fuss < 22.5, "then it does: %.1f" % pulse.fuss)
	var was: float = pulse.fuss
	(World.cat as Cat).pose = &"loaf"
	_pass_time(pulse, 2.0)
	expect(absf(was - pulse.fuss - 6.0) < 0.2, "three times as fast beside a loafing cat")
	pulse.add(50.0, &"test")
	expect(pulse.step == &"wild", "60 is wild: %.1f" % pulse.fuss)
	pulse.add(99.0, &"test")
	expect(pulse.step == &"sort" and pulse.fuss == 100.0, "100 is the great sort")
	pulse.add(5.0, &"test")
	_pass_time(pulse, 20.0)
	expect(pulse.step == &"sort" and pulse.fuss == 100.0, "nothing counts in it, and nothing falls")
	pulse.calm_down()
	expect(pulse.step == &"tidy" and pulse.fuss == 0.0, "then the hall tidies up")
	_pass_time(pulse, 59.0)
	expect(pulse.step == &"tidy", "for a minute")
	_pass_time(pulse, 2.0)
	expect(steps == [&"busy", &"calm", &"wild", &"sort", &"tidy", &"calm"], "the steps: %s" % [steps])


func _stop() -> void:
	var pulse: Node = depot.pulse
	pulse.set_physics_process(false)
	var news := []
	pulse.stopped.connect(func(on: bool) -> void: news.append(on))
	var face := Face.new()
	face.add_to_group(&"depot_look")
	add_child(face)
	pulse.stop(4.0)
	_pass_time(pulse, 0.5)
	expect(pulse.speed == 0.0 and news == [true], "STOP: everything stands within half a second")
	expect(is_same(face.at, World.cat) and face.seconds == 4.0, "and every face looks at the cat")
	pulse.stop(4.0)
	_pass_time(pulse, 3.8)
	expect(pulse.speed == 0.0 and news == [true], "again: it only takes longer")
	_pass_time(pulse, 1.5)
	expect(is_equal_approx(pulse.speed, 0.8) and news == [true, false], "it goes on")
	pulse.hold(&"desk", -1.0)
	_pass_time(pulse, 2.0)
	expect(is_equal_approx(pulse.speed, -1.0), "the desk makes it run backwards")
	pulse.hold(&"sort", 2.0)
	pulse.release(&"sort")
	_pass_time(pulse, 2.5)
	expect(is_equal_approx(pulse.speed, -1.0), "the last hand on it counts")
	pulse.release(&"desk")
	_pass_time(pulse, 2.0)
	expect(is_equal_approx(pulse.speed, 0.8), "and it is free again")
	face.free()


class Face extends Node:
	var at: Variant
	var seconds := 0.0
	func stare(at_what: Variant, for_seconds: float) -> void:
		at = at_what
		seconds = for_seconds


## With folders of our own, never with the lives of the player.
func _lives() -> void:
	var temp := DirAccess.create_temp("housecat_depot")
	var all := temp.get_current_dir()
	var ours := all.path_join(Start.NAME)
	for f: String in ["Housecat", "Housecat The Under", Start.NAME]: temp.make_dir(f)
	expect(not Start.take_over(all, ours) and DirAccess.get_files_at(ours).is_empty(), "nobody has lived yet: a new life")
	_write(all.path_join("Housecat/life.json"), _life(3))
	expect(Start.take_over(all, ours) and Save._read(ours.path_join("life.json")).day == 3, "the life of the house goes on")
	_write(all.path_join("Housecat The Under/life.json"), _life(8))
	expect(not Start.take_over(all, ours) and Save._read(ours.path_join("life.json")).day == 3, "but only once")
	DirAccess.remove_absolute(ours.path_join("life.json"))
	expect(Start.take_over(all, ours) and Save._read(ours.path_join("life.json")).day == 8, "the life with the Under comes first")
	expect(Save._read(all.path_join("Housecat The Under/life.json")).day == 8 and Save._read(all.path_join("Housecat/life.json")).day == 3, "the old ones are as they were")
	DirAccess.remove_absolute(ours.path_join("life.json"))
	_write(all.path_join("Housecat The Under/life.json"), "{\"version\":")
	expect(Start.take_over(all, ours) and Save._read(ours.path_join("life.json")).day == 3, "a broken one is passed over")


static func _life(day: int) -> String: return JSON.stringify({"version": Save.VERSION, "day": day, "hour": 9.0})


func _write(path: String, words: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(words)
	f.close()


func _voice() -> void:
	var said := []
	Bus.human_said.connect(func(words: String, _m: StringName, _p: Vector3) -> void: said.append(words))
	depot.voice("Please wait for the PARCEL")
	depot.voice("Please wait for the PARCEL again")
	depot.voice("This is NOT a parcel", &"offended")
	expect(said.size() == 2, "one line at a time, but an offended voice waits for nobody: %s" % [said])
