extends CatBench
## Robin finds the way through the house, opens things, holds things and carries the cat. Pictures land in shots/robin.
##   TAG=hw bash tools/gd.sh 120 --audio-driver Dummy --resolution 320x180 -- --mods=core,gen,house,props,cat,human --auto=t_human_way --only=map
## Parts: see PARTS.     --film=door,mug,cat,fridge makes sheets at 640x480

const PARTS := ["map", "trip", "doors", "leaves", "mug", "cat", "arm", "sees", "sleep", "cost"]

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
	for seat: Vector3 in [Vector3(4.95, 0.6, 0.75), Vector3(4.5, 0.5, -4.7)]:
		var other := HumanMap.new(World.stage, seat)
		expect(other.free_cells > map.free_cells * 0.95, "a Robin who lies or sits at %s knows the whole floor as well (%d cells)" % [seat, other.free_cells])
	var old := robin.map
	robin.learn_house()
	var t := 0
	while robin.map == old and t < 300:
		await get_tree().physics_frame
		t += 1
	expect(robin.map != old and robin.map.free_cells > map.free_cells * 0.95, "another thread makes the next map in %d ticks (%d cells), the game only waits %.0f ms for it" % [t, robin.map.free_cells, robin.map.look_ms])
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
			for again in 3:                          # another program took the processor in the middle of it. What the search itself needs, it needs every time
				if search.worst < 5000: break
				t0 = Time.get_ticks_usec()
				search = map.search(_floor_at(a), _floor_at(b))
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
		if not p[2]: off = Vector2(p[0].x - robin.global_position.x, p[0].z - robin.global_position.z).length() - robin.map.near(p[0]).distance_to(Vector3(p[0].x, 0.0, p[0].z))          # beside the bath tub, not in it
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
		if World.args.has("slides") and robin.trip: print("    cat %.2f on %s gone %.2f v %.2f careless %s stumbled %.1f waits %.1f" % [cat.speed, robin.trip._on_way(robin.trip._cat_on_floor()) if robin.way else 0, robin.gone, robin.speed, robin.trip._careless, robin.trip._stumbled, robin.trip._waits])
		if r2[0] > 2: cat.ground_move.start_with((robin.global_position + ahead * 0.30 - cat.global_position).normalized() * 1.0))          # always at the toes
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


# --- hands ---

## Waits for the end of the present order. Gives "" when it was done, "lost" or "late".
func over(most := 25.0) -> String:
	var end := [""]
	var on := func(_o: StringName) -> void: end[0] = "lost"
	robin.lost.connect(on)
	judge.begin("order")
	var t := 0.0
	while robin.busy() and end[0] == "" and t < most:
		await get_tree().process_frame
		judge._picture()
		pictures.append(robin.motion.cost_usec)
		t += get_process_delta_time()
	robin.lost.disconnect(on)
	if t >= most: end[0] = "late, job %d of order %s" % [robin._jobs.size(), robin.order]
	return end[0]


func _find(kind: StringName, room := &"") -> Prop:
	for p in Props.all:
		if is_instance_valid(p) and p.kind == kind and not p.is_broken and (room == &"" or Plan.room_at(p.global_position) == room): return p
	return null


func _leaf(title: String) -> Leaf: return World.house.find_child(title, true, false) as Leaf


## A mug from the kitchen to the table in the living room and back to its place.
func _part_mug() -> void:
	_cat_away()
	get_viewport().disable_3d = true
	robin.teleport(Vector3(-4.6, 0, -3.2), 0.2)
	await wait(10)
	var mug := _find(&"mug", &"kitchen")
	if mug == null: mug = _find(&"mug")
	var home := mug.global_transform
	print("  the mug is at ", home.origin.snappedf(0.01))
	robin.pick_up(mug)
	var bad := await over()
	var side := "l" if robin.held("l") == mug else "r"
	expect(bad == "" and robin.held(side) == mug, "takes a mug %s" % bad)
	var tilt := 0.0
	robin.go_to(&"bookcase")
	var t := 0.0
	while robin.busy() and t < 30.0:
		await get_tree().process_frame
		tilt = maxf(tilt, mug.global_basis.y.angle_to(Vector3.UP))
		t += get_process_delta_time()
	expect(tilt < 0.05 and mug.holds != "" or tilt < 0.05, "the mug stays level on the way through the house: %.1f degrees" % rad_to_deg(tilt))
	expect(mug.global_position.distance_to(robin.motion.hand_at(robin._side(side))) < 0.14, "it is in the hand")
	robin.play(&"drink")
	for i in 380: await get_tree().process_frame
	robin.put_down(side, home)
	bad = await over(40.0)
	for i in 60: await get_tree().physics_frame
	expect(bad == "" and robin.held(side) == null and mug.global_position.distance_to(home.origin) < 0.02 and mug.global_basis.y.y > 0.99 and not mug.is_broken, "puts it back on its place %s, %.3f m off" % [bad, mug.global_position.distance_to(home.origin)])
	var book := _find(&"book")
	robin.pick_up(book)
	bad = await over(40.0)
	expect(bad == "" and (robin.held("l") == book or robin.held("r") == book), "takes a book at %s %s" % [book.home.origin.snappedf(0.01), bad])
	robin.put_back("l" if robin.held("l") else "r")
	bad = await over(40.0)
	expect(bad == "" and book.global_position.distance_to(book.home.origin) < 0.05, "puts the book back %s" % bad)
	get_viewport().disable_3d = false


## Doors of furniture, drawers, the refrigerator.
func _part_leaves() -> void:
	_cat_away()
	get_viewport().disable_3d = true
	var good := 0
	var bad_ones := []
	var titles := ["FridgeDoor", "BedroomDrawer0", "BedroomDrawer1", "WardrobeLeft", "BasinDoorLeft", "DeskDrawer0", "ConsoleDrawer", "OvenDoor", "WasherDoor", "ChestLid", "RecordDrawer"]
	for title: String in titles:
		var l := _leaf(title)
		if l == null:
			print("  there is no ", title)
			continue
		robin.open(l)
		var a := await over(40.0)
		var got := l.amount
		robin.close(l)
		var b := await over(40.0)
		print("  %-16s opens to %.2f %s, shuts to %.2f %s, Robin at %s" % [title, got, a, l.amount, b, robin.global_position.snappedf(0.01)])
		if a == "" and b == "" and got > 0.6 and l.amount < 0.02: good += 1
		else: bad_ones.append(title)
	expect(bad_ones.is_empty(), "opens and shuts %d doors and drawers of furniture, not %s" % [good, str(bad_ones)])
	get_viewport().disable_3d = false


# --- the cat on the arm ---

func _empty_hands() -> void:
	for side: String in ["l", "r"]:
		if robin.held(side): robin.drop(side)
	robin.hands.free_cat()


func _part_arm() -> void:
	_empty_hands()
	get_viewport().disable_3d = true
	var cat := World.cat as Cat
	robin.teleport(Vector3(-3.6, 0, 0.1), -1.5)
	cat.teleport(Vector3(-1.9, 0, 1.2), 0.6)
	for i in 20: await get_tree().physics_frame
	var top := [0.0]
	robin.take_cat()
	var bad := await over()
	expect(bad == "" and robin.hands.cat_on_arm and cat.mode == Cat.Mode.CARRIED, "takes the cat on the arm %s" % bad)
	expect(cat.global_position.y > 0.8, "the cat is up at %.2f m" % cat.global_position.y)
	var far := 0.0
	robin.go_to(&"wardrobe")
	var t := 0.0
	while robin.busy() and t < 40.0:
		await get_tree().process_frame
		if robin.trip and robin.trip.state == HumanTrip.WALK: far = maxf(far, robin.motion.hand_at(0).distance_to(cat.global_transform * HumanHands.CAT_HOLD[0]))
		t += get_process_delta_time()
	expect(Plan.room_at(cat.global_position) == &"bedroom" and robin.hands.cat_on_arm, "carries it through the house into the bedroom, %.1f s" % t)
	expect(far < 0.05, "the arm stays below the cat: %.3f m" % far)
	robin.stroke_cat(4.0)
	await over()
	robin.put_cat()
	bad = await over()
	for i in 50: await get_tree().physics_frame
	expect(bad == "" and cat.mode == Cat.Mode.GROUND and absf(cat.global_position.y) < 0.03 and not robin.hands.cat_on_arm, "sets it down on the floor %s at %s" % [bad, cat.global_position.snappedf(0.01)])
	robin.take_cat()
	bad = await over()
	robin.put_cat(Vector3(4.6, 0.62, 1.0))
	bad += await over()
	for i in 50: await get_tree().physics_frame
	expect(bad == "" and cat.global_position.y > 0.45, "and on the bed %s, at %s" % [bad, cat.global_position.snappedf(0.01)])
	robin.take_cat()
	await over()
	robin.go_to(&"front_door")
	for i in 90: await get_tree().physics_frame
	cat.release(Vector3(0, 1.0, 0) + robin.global_basis * Vector3(0, 0, -1.2))
	for i in 60: await get_tree().physics_frame
	expect(not robin.hands.cat_on_arm and cat.mode != Cat.Mode.CARRIED, "a cat that jumps off is let go")
	await over()
	get_viewport().disable_3d = false
	print("  ", top)


# --- eyes, voice, sleep ---

func _part_sees() -> void:
	var cat := World.cat as Cat
	robin.teleport(Vector3(-3.6, 0, 0.1), PI)
	cat.teleport(Vector3(-3.0, 0, 2.0), 0.6)
	for i in 40: await get_tree().physics_frame
	expect(robin.sees(cat), "sees the cat on the floor ahead")
	robin.teleport(Vector3(-3.6, 0, 0.1), 0.0)
	for i in 40: await get_tree().physics_frame
	expect(not robin.sees(cat), "does not see it behind the back")
	robin.teleport(Vector3(-2.6, 0, -3.6), PI)
	cat.teleport(Vector3(-1.0, 0, 1.0), 0.6)
	for i in 40: await get_tree().physics_frame
	expect(not robin.sees(cat), "does not see it through a wall")
	var open := 0.0
	var long := robin.say("Blah blah KITTY, blah blah OFF!", &"scold")
	for i in 200:
		await get_tree().process_frame
		open = maxf(open, robin.motion.face.talk)
	expect(long > 0.5 and absf(robin.mouth.global_position.y - 1.58) < 0.12, "speaks for %.1f s from a height of %.2f m, mouth open %.2f" % [long, robin.mouth.global_position.y, open])


func _part_sleep() -> void:
	get_viewport().disable_3d = true
	var cat := World.cat as Cat
	cat.teleport(Vector3(-3.0, 0, 2.0), 0.6)
	robin.teleport(Vector3(5.6, 0, 1.6), 0.0)
	robin.use(&"bed")
	var bad := await over(40.0)
	robin.sleep(true)
	expect(bad == "" and robin.motion.posture == &"lie", "goes to bed alone %s" % bad)
	var hips := robin.global_transform * robin.motion.rig.hips_at
	cat.teleport(hips + Vector3.UP * 0.32, 0.0)
	for i in 90: await get_tree().physics_frame
	expect(cat.floor_body == robin.sleeper, "the cat stands on the sleeper (%s), %.2f m above the hips" % [cat.floor_body, cat.global_position.y - hips.y])
	expect(cat.is_warm(), "and it is warm there")
	robin.sleep(false)
	robin.go_to(&"wardrobe")
	bad = await over(40.0)
	for i in 30: await get_tree().physics_frame
	expect(bad == "" and cat.global_position.y > 0.4 and cat.mode == Cat.Mode.GROUND, "Robin gets up, the cat stays on the bed %s at %s" % [bad, cat.global_position.snappedf(0.01)])
	get_viewport().disable_3d = false


func _part_cost() -> void:
	pictures.sort()
	if pictures.is_empty(): return
	var all := 0
	for p in pictures: all += p
	print("  motion: %.2f ms on average, %.2f ms in 95 of 100 pictures" % [all / 1000.0 / pictures.size(), pictures[pictures.size() * 95 / 100] / 1000.0])


# --- films of the hands ---

## count pictures, one every few ticks, seen from places in the space of Robin.
func film(file: String, count: int, every: int, view: Array, size := 480) -> void:
	var shots: Array[Image] = []
	for i in count:
		for k in every: await get_tree().process_frame
		var x := robin.motion._x
		look(x * (view[0] as Vector3), x * (view[1] as Vector3), view[2])
		Engine.time_scale = 0.0
		await wait(2)
		shots.append(await picture(size))
		Engine.time_scale = 1.0
	paste(file, shots, 4)


func _film_mug() -> void:
	_cat_away()
	robin.body.wear("day")
	robin.teleport(Vector3(-4.6, 0, -3.2), 0.2)
	await wait(10)
	robin.pick_up(_find(&"mug", &"kitchen"))
	while robin.trip or robin._jobs.size() > 3: await get_tree().process_frame
	await film("mug_take", 8, 14, [Vector3(1.3, 1.5, 0.5), Vector3(0.0, 1.05, -0.35), 48.0])
	await over()
	robin.go_to(Vector3(-3.4, 0, -2.2))
	await film("mug_walk", 4, 16, [Vector3(0.9, 0.7, 1.7), Vector3(0.0, 1.0, 0.0), 48.0])
	await over()
	robin.play(&"drink")
	await film("mug_drink", 8, 34, [Vector3(0.9, 1.4, -1.1), Vector3(0.05, 1.32, -0.1), 40.0])


func _film_fridge() -> void:
	_cat_away()
	robin.body.wear("day")
	robin.teleport(Vector3(-4.6, 0, -3.2), 0.2)
	await wait(10)
	robin.open(_leaf("FridgeDoor"))
	while robin.trip or robin._jobs.size() > 3: await get_tree().process_frame
	await film("fridge", 8, 20, [Vector3(1.7, 0.9, 1.2), Vector3(0.0, 1.0, -0.4), 52.0])
	await over()
	robin.close(_leaf("FridgeDoor"))


func _film_arm() -> void:
	_empty_hands()
	robin.body.wear("day")
	var cat := World.cat as Cat
	robin.teleport(Vector3(-3.6, 0, 0.1), -1.5)
	cat.teleport(Vector3(-2.2, 0, 0.7), 0.6)
	for i in 20: await get_tree().physics_frame
	robin.take_cat()
	while robin.trip or robin._jobs.size() > 3: await get_tree().process_frame
	await film("arm_take", 12, 14, [Vector3(1.9, 0.75, -1.1), Vector3(0.0, 0.80, -0.2), 50.0])
	await over()
	await film("arm_hold", 4, 30, [Vector3(-0.35, 1.30, -1.25), Vector3(0.0, 1.20, -0.1), 45.0], 640)
	robin.stroke_cat(5.0)
	await film("arm_stroke", 4, 24, [Vector3(0.95, 1.40, -0.95), Vector3(0.0, 1.20, -0.1), 45.0], 640)
	await over()
	robin.put_cat()
	await film("arm_put", 8, 14, [Vector3(1.9, 0.75, -1.1), Vector3(0.0, 0.80, -0.2), 50.0])
	await over()


func _film_sweep() -> void:
	robin.body.wear("day")
	robin.teleport(Vector3(-4.0, 0, -2.6), 0.2)
	robin.hands.take_broom(true)
	robin.play(&"sweep")
	for i in 60: await get_tree().process_frame
	await film("sweep", 4, 18, [Vector3(-1.4, 0.7, -2.0), Vector3(0.0, 0.85, 0.0), 48.0], 640)
	robin.stop_play()
	robin.hands.take_broom(false)
