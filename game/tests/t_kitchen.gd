extends Bench
## The furnished kitchen: pictures at four hours, everything that a cat can reach, doors, speed.
## TAG=kitchen bash tools/gd.sh 280 --resolution 1280x720 -- --auto=t_kitchen --mods=core,gen,house,cat --rooms=kitchen --standin      --only=look,reach,doors,speed   --hours=8.5,13,19,3

const VIEWS := {
	"hall": [Vector3(-2.05, 0.38, -1.45), Vector3(-5.4, 0.62, -4.4), 62.0],
	"living": [Vector3(-3.1, 0.38, 0.6), Vector3(-4.2, 0.7, -5.0), 62.0],
	"floor": [Vector3(-5.15, 0.30, -1.72), Vector3(-3.0, 0.66, -4.6), 62.0],
	"counter": [Vector3(-4.72, 1.14, -4.66), Vector3(-6.1, 1.00, -4.20), 52.0],
	"table": [Vector3(-3.7, 0.42, -3.6), Vector3(-6.2, 0.72, -2.0), 60.0],
	"high": [Vector3(-2.0, 2.05, -2.8), Vector3(-5.0, 0.55, -3.0), 68.0],
}


## Where a cat wants to go: [name, start (x, y, z), target (x, y, z), a door that must stand open]. The bot walks to the start on the floor, or is put there, looks at the target and jumps.
const REACH := [
	["chair at the table", Vector3(-5.05, 0, -1.98), Vector3(-5.72, 0.48, -2.10)],
	["chair at the side", Vector3(-4.90, 0, -3.45), Vector3(-5.02, 0.45, -2.74)],
	["table from the chair", Vector3(-4.99, 0.45, -2.72), Vector3(-5.70, 0.745, -2.80)],
	["west window from the table", Vector3(-5.98, 0.745, -2.80), Vector3(-6.52, 0.958, -2.80)],
	["stool", Vector3(-3.55, 0, -1.95), Vector3(-4.17, 0.72, -1.66)],
	["bar from the stool", Vector3(-4.17, 0.72, -1.66), Vector3(-4.35, 1.064, -1.08)],
	["bar from the living room", Vector3(-4.45, 0, -0.10), Vector3(-4.45, 1.064, -0.98)],
	["counter", Vector3(-3.35, 0, -3.65), Vector3(-3.35, 0.92, -4.55)],
	["counter over the dishwasher", Vector3(-5.05, 0, -3.70), Vector3(-5.05, 0.92, -4.55)],
	["window over the sink", Vector3(-4.88, 0.92, -4.62), Vector3(-4.60, 1.128, -5.02)],
	["into the sink", Vector3(-4.85, 0.92, -4.62), Vector3(-4.25, 0.677, -4.66)],
	["stove", Vector3(-5.45, 0, -3.86), Vector3(-6.17, 0.957, -3.86)],
	["wall cupboards from the counter", Vector3(-3.40, 0.92, -4.55), Vector3(-2.78, 2.13, -4.83)],
	["corner cupboards from the counter", Vector3(-5.05, 0.92, -4.55), Vector3(-5.78, 2.13, -4.83)],
	["refrigerator from the counter", Vector3(-2.62, 0.92, -4.50), Vector3(-2.02, 1.80, -3.10)],
	["wall cupboards from the refrigerator", Vector3(-2.02, 1.80, -3.10), Vector3(-2.45, 2.13, -4.83)],
	["shelf, second board", Vector3(-6.14, 0, -1.95), Vector3(-6.14, 0.46, -1.22)],
	["shelf, third board", Vector3(-6.14, 0, -1.95), Vector3(-6.36, 0.84, -1.22)],
	["shelf, fourth board", Vector3(-6.14, 0, -1.95), Vector3(-6.07, 1.22, -1.22)],
	["shelf, top", Vector3(-6.14, 0, -1.95), Vector3(-6.14, 1.60, -1.22)],
	["open unit, low", Vector3(-2.00, 0, -3.75), Vector3(-2.00, 0.118, -4.60)],
	["open unit, high", Vector3(-2.00, 0, -3.75), Vector3(-2.00, 0.493, -4.66)],
	["trash can", Vector3(-2.60, 0, -2.40), Vector3(-1.84, 0.62, -2.40)],
	["cupboard with the treats", Vector3(-2.34, 0.92, -4.46), Vector3(-2.34, 1.438, -4.80), "CupboardTreats"],
	["cupboard below the sink", Vector3(-3.95, 0, -3.70), Vector3(-3.95, 0.118, -4.60), "SinkRight"],
]


func go() -> void:
	var only := World.arg("only", "look,doors,reach,speed").split(",")
	if only.has("doors"): await _doors()
	if only.has("reach") and World.cat: await _reach()
	if only.has("look"):
		KitchenStandIns.place(World.house)
		for h in World.arg("hours", "8.5,13,19,3").split(","): await hour_sheet(self, float(h))
		expect(true, "sheets are in " + dir)
	if only.has("speed"): await _speed()


## Every door, drawer and lid opens all the way, nothing stands in its way, and it shuts again.
func _doors() -> void:
	var n := 0
	for l: Leaf in World.house.get_node("Kitchen").find_children("*", "Leaf", true, false):
		if l.falls > 0.0: continue
		l.open(1.0, 6.0)
		await secs(1.0)
		var wide := l.amount
		l.close(6.0)
		await secs(1.0)
		n += 1
		if wide < 0.97 or l.amount > 0.05: expect(false, "%s opens to %.2f and shuts to %.2f" % [l.name, wide, l.amount])
	expect(n > 18, "%d doors and drawers open and shut" % n)


func _reach() -> void:
	var cat: Cat = World.cat
	var bot := CatBot.new(self)
	game_view()
	await bot.ticks(20)
	for r: Array in REACH:
		var from: Vector3 = r[1]
		var to: Vector3 = r[2]
		var l: Leaf = World.house.get_node("Kitchen").find_child(r[3], true, false) if r.size() > 3 else null
		if l: KitchenParts.ajar(l, 0.95)
		cat.teleport(from + Vector3(0, 0.01, 0), CatBot.yaw_to(from, to))
		await bot.ticks(12)
		await bot.look_at(to)
		await bot.ticks(20)
		var s := cat.finder.spot
		var plan := "no mark" if s == null else "mark at %s" % CatWatch.v(s.at)
		if from.y < 0.02 and to.y < 0.15: await bot.go(to, 0.10, false, 3.0)      # low enough to walk in
		else:
			await bot.jump(3.0)
			await bot.ticks(20)
		var d := cat.global_position - to
		var ok := absf(d.y) < 0.05 and Vector2(d.x, d.z).length() < 0.42
		expect(ok, "%s%s" % [r[0], "" if ok else ": cat at %s, wanted %s, %s" % [CatWatch.v(cat.global_position), CatWatch.v(to), plan]])
		if l:
			l.place(0.0)
			l.shut.emit()


## What the kitchen costs: everything against everything without it.
func _speed() -> void:
	var room: Node3D = World.house.get_node("Kitchen")
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	Engine.max_fps = 0
	for h: float in [13.0, 19.0, 3.0]:
		World.clock.set_time(h)
		await World.light.settle(60)
		look(VIEWS.hall[0], VIEWS.hall[1], VIEWS.hall[2])
		var ms := [1e9, 1e9]
		var draws := [0.0, 0.0]
		for r in 4: for i in 2:
			room.visible = i == 0
			await wait(8)
			for f in 24:
				await wait(1)
				ms[i] = minf(ms[i], RenderingServer.viewport_get_measured_render_time_gpu(vp))
			draws[i] = Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		room.visible = true
		expect(ms[0] - ms[1] < 2.5 and draws[0] - draws[1] < 350, "at %s o'clock the kitchen costs %.2f ms and %d draws (window %s)" % [h, ms[0] - ms[1], draws[0] - draws[1], get_viewport().get_visible_rect().size])
	var build: float = World.main.timings.get("Fitting the kitchen", 0.0) + World.main.timings.get("Printing the calendar", 0.0)
	expect(build < 2.5, "building it took %.2f s" % build)


static func hour_sheet(t: Bench, hour: float, name := "kitchen", pick := [], width := 720, columns := 2) -> void:
	World.clock.set_time(hour)
	await World.light.settle(60)
	var list: Array[Image] = []
	for v: String in VIEWS:
		if not pick.is_empty() and not pick.has(v): continue
		t.look(VIEWS[v][0], VIEWS[v][1], VIEWS[v][2])
		await t.wait(40)
		list.append(await t.picture(width))
	t.paste("%s_%s" % [name, str(hour).replace(".", "_")], list, columns)
