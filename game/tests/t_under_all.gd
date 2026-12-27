extends "res://tests/under_bench.gd"
## The eye of the lead: all parts of the Under together. Each builder tests its own part, this one looks at what they make of each other.
##   clean   three times down and home: no error, no rescue, no growing number of nodes, every part asleep in the house
##   bites   how long each part takes to build and its longest piece of work
##   look    pictures of the whole place (WIN=1): what the player sees on arriving, then every zone with all others behind it
##   cost    pictures per second in the camera of the game and from above, on the good card (QUIET=1, 2560 x 1440)

const VIEWS := {          ## name -> from, to, field of view
	&"east": [Vector3(20.6, 3.5, 0.6), Vector3(36.0, 7.5, 0.0), 68.0],
	&"foot": [Vector3(28.6, 1.1, 7.5), Vector3(36.0, 7.0, 0.0), 68.0],
	&"crown": [Vector3(37.6, 19.4, 1.8), Vector3(26.0, 3.0, -4.0), 72.0],
	&"vinyl": [Vector3(27.0, 3.2, 8.0), Vector3(38.0, 2.0, 18.0), 66.0],
	&"cliffs": [Vector3(38.5, 3.4, 5.0), Vector3(49.5, 7.0, 0.0), 68.0],
	&"dunes": [Vector3(28.0, 3.0, -6.0), Vector3(38.0, 2.0, -20.0), 68.0],
	&"back": [Vector3(47.0, 13.5, -4.0), Vector3(28.0, 5.0, 3.0), 70.0],
	&"above": [Vector3(20.5, 20.5, 16.0), Vector3(40.0, 1.0, -3.0), 72.0],
}


func go() -> void:
	for part: StringName in [&"clean", &"bites", &"look", &"cost"]:
		if part in [&"look", &"cost"] and World.arg("only") == "": continue          # they need a window
		if wants(part): await call("_" + part)


func _cat() -> Cat: return World.cat as Cat


func _clean() -> void:
	await there()
	check_parts()
	print("  parts: ", under._order)
	await _pace("the first visit", 3.0)
	await home()
	print("  home after %.1f s" % _clock())
	await _pace("in the house again", 2.0)
	var nodes := get_tree().get_node_count()
	var loose := Props.all.size()
	for i in 2:
		await under.enter(&"test")
		print("  down again after %.1f s" % _clock())
		await _pace("visit %d" % (i + 2), 3.0)
		expect(under.inside and Under.is_in(_cat().global_position), "visit %d: the cat is still there, at %s" % [i + 2, _cat().global_position])
		await home()
		await wait(30)
	expect(absi(get_tree().get_node_count() - nodes) <= 12, "%d nodes in the house after the first visit, %d after the third" % [nodes, get_tree().get_node_count()])
	expect(Props.all.size() == loose, "%d loose things in the house, before %d" % [Props.all.size(), loose])
	expect(_cat().rescues == 0, "nobody had to rescue the cat")
	expect(not under.place.visible and under.place.process_mode == Node.PROCESS_MODE_DISABLED, "the place sleeps while the cat is in the house")


var _begun := Time.get_ticks_msec()
func _clock() -> float: return (Time.get_ticks_msec() - _begun) / 1000.0


## How long one tick and one picture take, and how many bodies are awake.
func _pace(what: String, seconds: float) -> void:
	var n := 0
	var physics := 0.0
	var frame := 0.0
	var most := 0.0
	var t0 := Time.get_ticks_msec()
	while (Time.get_ticks_msec() - t0) / 1000.0 < seconds:
		await get_tree().process_frame
		n += 1
		physics += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		frame += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		most = maxf(most, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
	print("  %s, at %.1f s: %d pictures in %.1f s, a tick %.1f ms (longest %.1f), a picture %.1f ms, %d bodies awake, %d pairs, %d loose things" % [what, _clock(), n, (Time.get_ticks_msec() - t0) / 1000.0, physics / n, most, frame / n,
		Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS), Performance.get_monitor(Performance.PHYSICS_3D_COLLISION_PAIRS), Props.all.size()])


func _bites() -> void:
	await there()
	var ms: Dictionary = under.build_ms
	var ids := ms.keys()
	ids.sort_custom(func(a: Variant, b: Variant) -> bool: return ms[a] > ms[b])
	for id: Variant in ids: print("  %-10s %6.0f ms of work, longest piece %s" % [id, ms[id], under.bites.get(id, "?")])


func _look() -> void:
	DirAccess.make_dir_recursive_absolute(dir.path_join("under"))          # a fresh folder on the second computer has none
	await load_place()
	await under.enter(&"sofa")
	game_view()
	await wait(6)
	await snap("under/all_arrive")
	await secs(2.0)
	await snap("under/all_after_2s")
	for n: StringName in VIEWS:
		var v: Array = VIEWS[n]
		look(v[0], v[1], v[2])
		await wait(40)
		await snap("under/all_%s" % n)
	game_view()


func _cost() -> void:
	await there()
	game_view()
	await secs(2.0)
	await perf("arrival, the camera of the game", 3.0)
	for n: StringName in [&"east", &"crown", &"back", &"above"]:
		var v: Array = VIEWS[n]
		look(v[0], v[1], v[2])
		await wait(40)
		await perf(String(n), 3.0)
