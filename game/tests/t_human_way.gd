extends CatBench
## Robin finds the way through the house, opens things, holds things and carries the cat. Pictures land in shots/robin.
##   TAG=hw bash tools/gd.sh 120 --audio-driver Dummy --resolution 320x180 -- --mods=core,gen,house,props,cat,human --auto=t_human_way --only=map
## Parts: see PARTS.     --film=door,mug,cat,fridge makes sheets at 640x480

const PARTS := ["map", "trip", "doors", "leaves", "mug", "cat", "sees", "stations", "cost"]

const TOUR: Array[StringName] = [&"sink", &"washer", &"shower", &"basin", &"bookshelf", &"desk", &"wardrobe", &"bed", &"front_door", &"bookcase", &"window", &"fireplace", &"table", &"fridge"]

var robin: Human
var per := 1                     ## for Judge
var judge: Object
var pictures := PackedInt32Array()


func go() -> void:
	dir = dir.path_join("robin")
	DirAccess.make_dir_recursive_absolute(dir)
	robin = World.human as Human
	judge = preload("res://tests/t_human_motion.gd").Judge.new(self)
	var only := World.arg("only").split(",", false)
	if only.is_empty() and World.arg("film") == "": only = PackedStringArray(PARTS)
	for n in only: await call("_part_" + n)
	for n in World.arg("film").split(",", false): await call("_film_" + n)


func _part_map() -> void:
	var map := HumanMap.new(World.stage, robin.global_position)
	print("  map %.0f ms, %d shapes, %d free cells of %d" % [map.cost_ms, map.shapes, map.free_cells, map._w * map._h])
	expect(map.cost_ms < 500.0, "the map takes less than 0.5 s")
	map.picture().save_png(dir.path_join("map.png"))
	var names: Array = Plan.stations.keys()
	var most := 0.0
	var all := 0.0
	var n := 0
	var lost := []
	var worst := ""
	var piece := 0
	var slow := ""
	var long := 0.0
	for a: StringName in names:
		for b: StringName in names:
			if a == b: continue
			var t0 := Time.get_ticks_usec()
			var search := map.search(_floor_at(a), _floor_at(b))
			while not search.work(1500): pass
			var r := search.route
			if search.worst > piece:
				piece = search.worst
				slow = "%s-%s %s" % [a, b, map.gates(search.a, search.b).map(func(g: Array) -> Vector2: return g[1])]
			var ms := (Time.get_ticks_usec() - t0) / 1000.0
			if r == null: lost.append("%s-%s" % [a, b])
			else: long += r.length
			if ms > most: worst = "%s-%s" % [a, b]
			most = maxf(most, ms)
			all += ms
			n += 1
	print("  %d ways: %.2f ms on average, %.2f ms at most, without a way: %d %s" % [n, all / n, most, lost.size(), str(lost).left(200)])
	print("  metres in all: %.0f" % long); print("  slowest: ", worst)
	expect(lost.is_empty(), "there is a way between all stations")
	print("  longest piece of work in one tick: %.2f ms, %s" % [piece / 1000.0, slow])
	expect(all / n < 3.0 and piece < 5000, "a way takes less than 3 ms, and never more than 5 ms in one tick")
	var far := {}
	for a: StringName in names:
		var p := _floor_at(a)
		var q := map.near(p)
		far[a] = snappedf(Vector2(p.x - q.x, p.z - q.z).length(), 0.01)
	print("  metres from a station to the free floor: ", far)


## The place on the floor where Robin stands for a station.
func _floor_at(name_: StringName) -> Vector3:
	var s: Dictionary = Plan.stations[{&"bed": &"bed_edge", &"sofa_nap": &"sofa"}.get(name_, name_)]
	var p: Vector3 = s.at.origin
	if s.pose == &"sit": p += -s.at.basis.z * Human.seat_way(p.y)
	return Vector3(p.x, 0.0, p.z)


# --- walking ---

## The nearest that the middle of Robin comes to a leaf of a door, metres from its surface.
func _to_leaf() -> Array:
	var best := [9.0, &""]
	for d: Door in robin.doors.values():
		var p := d.pose_at(d.angle).affine_inverse() * robin.global_position
		var far := Vector2(p.x - clampf(p.x, 0.0, d.wide), p.z - d._side * 0.02).length() - 0.02
		if far < best[0]: best = [far, d.title]
	return best


## Goes there and looks at everything on the way. Gives {seconds, metres, slide, room, leaf, ok}.
func trip(to: Variant, most := 35.0, style: StringName = &"walk") -> Dictionary:
	var over := [0]
	var on_end := func() -> void: over[0] = 1
	var on_lost := func(_o: StringName) -> void: over[0] = 2
	robin.arrived.connect(on_end)
	robin.lost.connect(on_lost)
	judge.begin("trip")
	var r := {"seconds": 0.0, "metres": 0.0, "room": 9.0, "leaf": [9.0, &""], "stood": 0.0, "at": Vector3.ZERO}
	var was := robin.global_position
	robin.go_to(to, style)
	while over[0] == 0 and r.seconds < most:
		await get_tree().process_frame
		var slid: float = judge.slide
		judge._picture()
		if judge.slide > maxf(slid + 0.002, 0.010) and World.args.has("slides"): print("    slide %.1f mm at %s, state %d, speed %.2f, feet %s %s, turning %.2f, pitch %s" % [judge.slide * 1000.0, robin.global_position.snappedf(0.01), robin.trip.state if robin.trip else -1, robin.speed, robin.motion.feet.state, robin.motion.feet.walks, robin.turning, robin.motion.feet._pitch])
		pictures.append(robin.motion.cost_usec)
		r.seconds += get_process_delta_time()
		r.metres += robin.global_position.distance_to(was)
		if robin.global_position.distance_to(was) < 0.0005: r.stood += get_process_delta_time()
		was = robin.global_position
		if robin.trip and robin.trip.state != HumanTrip.LAST and robin.trip._t > 0.5 and robin.map.room(was) < r.room:
			r.room = robin.map.room(was)
			r.at = was
		var l := _to_leaf()
		if l[0] < r.leaf[0]: r.leaf = l
	robin.arrived.disconnect(on_end)
	robin.lost.disconnect(on_lost)
	r["slide"] = judge.slide
	r["ok"] = over[0] == 1
	return r


func _cat_away() -> void:
	var cat := World.cat as Cat
	if cat: cat.teleport(Vector3(4.65, 0.62, 1.0))


func _part_trip() -> void:
	_cat_away()
	get_viewport().disable_3d = true              # nobody looks, so the time runs faster
	var tour := TOUR
	if World.args.has("tour"): tour.assign(Array(World.arg("tour").split(",")))
	var worst := {"slide": 0.0, "room": 9.0, "leaf": 9.0}
	var all := 0.0
	var used := {}
	for s in tour:
		var r := await trip(s)
		var p := robin.stand_place(s)
		var off: float = Vector2(p[0].x - robin.global_position.x, p[0].z - robin.global_position.z).length()
		var bent := rad_to_deg(absf(angle_difference(p[1], robin.yaw)))
		print("  %-10s %5.1f s %5.1f m, stood %4.1f s, off %.2f m %2.0f deg, slide %.1f mm, room %.2f at %s, leaf %.2f %s" % [s, r.seconds, r.metres, r.stood, off, bent, r.slide * 1000.0, r.room, r.at.snappedf(0.01), r.leaf[0], r.leaf[1]])
		if not r.ok: expect(false, "comes to %s (stands at %s, state %s, speed %.2f)" % [s, robin.global_position, robin.trip.state if robin.trip else -1, robin.speed])
		if off > 0.05 or bent > 3.0: expect(false, "stands right at %s" % s)
		worst.slide = maxf(worst.slide, r.slide)
		worst.room = minf(worst.room, r.room)
		worst.leaf = minf(worst.leaf, r.leaf[0])
		all += r.metres
		used[Plan.room_at(robin.global_position)] = true
	get_viewport().disable_3d = false
	print("  %.0f m, doors now: %s" % [all, robin.doors.values().map(func(d: Door) -> String: return "%s %.0f" % [d.title, rad_to_deg(d.angle)])])
	if tour == TOUR: expect(used.size() >= 7, "has been in %d rooms" % used.size())
	expect(worst.slide < 0.010, "standing feet slide %.1f mm at most" % (worst.slide * 1000.0))
	expect(worst.leaf > 0.13, "the middle of the body stays %.2f m away from door leaves" % worst.leaf)


# --- the cat in the way ---

## Robin goes from a to b, and the cat is somewhere on the way. each: called in every tick. Gives how near they came.
func meet(a: Vector3, b: Vector3, cat_at: Vector3, cat_yaw: float, rest: StringName, each := Callable(), film := []) -> Dictionary:
	var cat := World.cat as Cat
	robin.teleport(a, atan2(a.x - b.x, a.z - b.z))
	cat.teleport(cat_at, cat_yaw)
	for i in 12: await get_tree().physics_frame
	if rest != &"": cat.acts.rest = rest
	for i in 20: await get_tree().physics_frame
	var r := {"seconds": 0.0, "body": 9.0, "foot": 9.0, "over": false, "waited": 0, "end": "", "tripped": 0, "moved": 0.0, "slide": 0.0}
	var on := [func() -> void: r.end = "arrived", func(_o: StringName) -> void: r.end = "lost", func() -> void: r.waited += 1, func(_c: Node3D) -> void: r.tripped += 1]
	var from: Array[Signal] = [robin.arrived, robin.lost, robin.wait_for_cat, robin.tripped]
	for i in 4: from[i].connect(on[i])
	judge.begin("cat")
	robin.go_to(b)
	var shots: Array[Image] = []
	var k := 0
	while r.end == "" and r.seconds < 25.0:
		await get_tree().process_frame
		judge._picture()
		if each.is_valid(): each.call(r.seconds)
		r.seconds += get_process_delta_time()
		cat.acts._idle = 0.0
		if robin.over.z > 0.0:
			r.over = true
			if World.args.has("slides") and k % 3 == 0:
				var f := robin.motion.feet
				print("    gone %.2f over %s v %.2f phase %.2f st %s ready %s u %.2f %.2f s %.2f %.2f next %.2f cross %.2f %.2f slide %.0f" % [robin.gone, robin.over.snappedf(0.01), robin.speed, f.phase, f.state, f._ready, f.u[0], f.u[1], f._s_at[0], f._s_at[1], f._s_goal, f._cross[0], f._cross[1], judge.slide * 1000.0])
		var ahead := -cat.global_basis.z
		for part: float in [0.17, 0.0, -0.15]:
			var c := cat.global_position + ahead * part
			if robin.over.z == 0.0: r.body = minf(r.body, Vector2(c.x - robin.global_position.x, c.z - robin.global_position.z).length())
			for i in 2:
				for q: Vector3 in [Vector3(0, -0.08, 0.05), Vector3(0, -0.08, -0.17)]:
					var f := robin.motion._x * (robin.motion.feet.place[i] + robin.motion.feet.turn[i] * q)
					if f.y < c.y + (0.13 if rest == &"lie" else 0.17): r.foot = minf(r.foot, Vector2(c.x - f.x, c.z - f.z).length() - 0.065)
		if film.size() > 3 and k % int(film[3]) == 0 and (robin.over.z > 0.0 or film[4]) and shots.size() < film[2]:
			look(film[0], film[1], 42.0)
			await wait(2)
			shots.append(await picture(480))
		k += 1
	for i in 4: from[i].disconnect(on[i])
	r.moved = cat.global_position.distance_to(cat_at)
	r.slide = judge.slide
	if not shots.is_empty(): paste(film[5], shots, 4)
	return r


func _part_cat() -> void:
	get_viewport().disable_3d = true
	robin.clumsy = 0.0
	var r := await meet(Vector3(-3.6, 0, 0.1), Vector3(0.0, 0, 1.9), Vector3(-1.7, 0, 1.05), 0.4, &"lie")
	print("  living room: ", r)
	expect(r.end == "arrived" and not r.over and r.body > 0.27, "Robin walks round a cat that lies in the way (%.2f m)" % r.body)
	r = await meet(Vector3(-2.6, 0, -1.7), Vector3(0.0, 0, -1.7), Vector3(-1.6, 0, -1.7), 0.0, &"loaf")
	print("  loaf in the opening: ", r)
	expect(r.end == "arrived" and r.over and r.foot > 0.0 and r.moved < 0.05, "steps over a cat in a narrow opening, the feet pass %.2f m beside it" % r.foot)
	expect(r.slide < 0.010, "feet slide %.1f mm" % (r.slide * 1000.0))
	r = await meet(Vector3(0.0, 0, -1.7), Vector3(-2.6, 0, -1.7), Vector3(-1.6, 0, -1.7), 0.3, &"sit")
	print("  sitting there: ", r)
	expect(r.end == "arrived" and r.waited > 0 and r.over and r.foot > 0.0, "waits for a cat that sits there, then steps over it")
	r = await meet(Vector3(-2.6, 0, -1.7), Vector3(0.0, 0, -1.7), Vector3(-1.6, 0, -1.7), PI * 0.5, &"lie")
	print("  along the way: ", r)
	expect(r.end == "lost" and r.body > 0.2, "gives up when the cat lies too broad")
	robin.clumsy = 1.0
	robin.set_meta("test", 1)
	var cat := World.cat as Cat
	var r2 := [0]
	r = await meet(Vector3(-3.6, 0, 0.1), Vector3(0.0, 0, 1.9), Vector3(-1.2, 0, 2.6), 0.0, &"", func(_s: float) -> void:
		var ahead := -robin.global_basis.z
		if robin.gone < 1.4 or r2[0] > 40: return
		if r2[0] == 0: cat.teleport(robin.global_position + ahead * 1.05 + robin.global_basis.x * 0.45, robin.yaw + PI * 0.5)
		r2[0] += 1
		if r2[0] > 2: cat.ground_move.start_with((-robin.global_basis.x - ahead * 0.55) * 1.1))
	print("  between the feet: ", r)
	expect(r.end == "arrived" and r.tripped == 1, "stumbles over a cat that runs between the feet")
	robin.clumsy = 0.4
	get_viewport().disable_3d = false


func _film_cat() -> void:
	robin.body.wear("day")
	await meet(Vector3(-2.6, 0, -1.7), Vector3(0.0, 0, -1.7), Vector3(-1.6, 0, -1.7), 0.0, &"loaf", Callable(), [Vector3(-0.1, 0.35, -1.95), Vector3(-1.75, 0.62, -1.7), 12, 9, false, "over_the_cat"])


# --- doors ---

const OUTSIDE := {&"kitchen_utility": Vector3(-2.6, 0, -3.7), &"utility_hall": Vector3(-0.5, 0, -1.6), &"hall_bath": Vector3(1.6, 0, -1.6), &"hall_office": Vector3(1.9, 0, -1.8), &"entry_bedroom": Vector3(1.3, 0, 0.9)}
const INSIDE := {&"kitchen_utility": Vector3(-0.8, 0, -3.6), &"utility_hall": Vector3(-0.8, 0, -3.6), &"hall_bath": Vector3(1.7, 0, -3.7), &"hall_office": Vector3(4.3, 0, -2.4), &"entry_bedroom": Vector3(3.6, 0, 1.6)}

## Every door from both sides, shut and half open.
func _part_doors() -> void:
	_cat_away()
	get_viewport().disable_3d = true
	var worst := {"leaf": 9.0, "slide": 0.0, "bad": []}
	robin.door(Plan.OPENINGS.front)
	for n: StringName in OUTSIDE:
		if World.args.has("door") and World.arg("door") != n: continue
		for d: Door in robin.doors.values(): d.angle = deg_to_rad(88.0) if d.title != n and d.title != &"front" else 0.0; d._goal = -1.0; d._apply()
		for a: float in [0.0, 30.0, 62.0]:
			for inwards: bool in [true, false]:
				var d: Door = robin.doors[n]
				d.angle = deg_to_rad(a)
				d.speed = 0.0
				d._goal = -1.0
				d._apply()
				var from: Vector3 = (OUTSIDE if inwards else INSIDE)[n]
				var to: Vector3 = (INSIDE if inwards else OUTSIDE)[n]
				robin.teleport(robin.map.near(from), atan2(from.x - to.x, from.z - to.z))
				for i in 6: await get_tree().physics_frame
				var r := await trip(to, 30.0)
				print("  %-16s %2.0f %s  %4.1f s, stood %.1f, slide %.1f mm, leaf %.2f, ends at %.0f %s" % [n, a, "in " if inwards else "out", r.seconds, r.stood, r.slide * 1000.0, r.leaf[0], rad_to_deg(d.angle), "" if r.ok else "NOT THERE"])
				worst.leaf = minf(worst.leaf, r.leaf[0])
				worst.slide = maxf(worst.slide, r.slide)
				if not r.ok: worst.bad.append("%s %.0f %s" % [n, a, inwards])
	get_viewport().disable_3d = false
	expect(worst.bad.is_empty(), "Robin gets through every door from both sides %s" % str(worst.bad))
	expect(worst.leaf > 0.13 and worst.slide < 0.010, "stays %.2f m away from the leaves, feet slide %.1f mm" % [worst.leaf, worst.slide * 1000.0])


## Films a trip: count pictures, one every few ticks, from the moment when "when" is true.
func shoot(file: String, to: Variant, views: Array, count: int, every: int, when := Callable(), size := 480) -> void:
	var shots: Array[Image] = []
	robin.go_to(to)
	var k := 0
	for i in 1500:
		await get_tree().process_frame
		if when.is_valid() and k == 0 and not when.call(): continue
		if k % every == 0:
			for v: Array in views:
				look(v[0], v[1], v[2])
				Engine.time_scale = 0.0
				await wait(2)
				shots.append(await picture(size))
				Engine.time_scale = 1.0
		k += 1
		if shots.size() >= count * views.size() or robin.trip == null: break
	paste(file, shots, 4)


func _film_door() -> void:
	_cat_away()
	robin.body.wear("day")
	robin.door(Plan.OPENINGS.front)
	var d: Door = robin.doors[&"entry_bedroom"]
	for one: Array in [["push_shut", 0.0, true], ["push_ajar", 45.0, true], ["pull_shut", 0.0, false]]:
		d.angle = deg_to_rad(one[1])
		d._goal = -1.0
		d._apply()
		var a: Vector3 = OUTSIDE.entry_bedroom if one[2] else INSIDE.entry_bedroom
		var b: Vector3 = INSIDE.entry_bedroom if one[2] else OUTSIDE.entry_bedroom
		robin.teleport(robin.map.near(a), atan2(a.x - b.x, a.z - b.z))
		var view := [Vector3(1.0, 0.5, 2.2), Vector3(2.2, 0.95, 0.6), 50.0] if one[2] else [Vector3(3.9, 0.5, 2.3), Vector3(2.75, 0.95, 0.75), 55.0]
		await shoot("door_" + one[0], b, [view], 12, 14, func() -> bool: return robin.trip.state != HumanTrip.WALK or robin.trip._hand != "")
