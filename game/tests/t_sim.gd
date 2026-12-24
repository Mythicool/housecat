extends Bench
## The rules of the game. --only=rules (fake events, no house needed), day (a bot plays one short day in the house), save (writes, breaks and reads the life), gifts (looks at everything that comes into the house)
##   TAG=sim bash tools/gd.sh 90 -- --auto=t_sim --only=day,save --life=bot
## A life that goes over a restart: --only=first --life=x, then --only=second --life=x

var sim: Sim


func go() -> void:
	sim = World.sim as Sim
	var only := World.arg("only", "rules,day,save").split(",")
	for part: String in ["rules", "day", "save", "gifts", "first", "second", "cost"]:
		if only.has(part):
			print("--- ", part)
			await call(part)


# --- lists ---

func rules() -> void:
	expect(Comments.count() >= 120, "%d comments" % Comments.count())
	var all := {}
	var double := []
	for k: String in Comments.LINES:
		for l: String in Comments.LINES[k]:
			if all.has(l) and k != "spilled:cereal": double.append(l)
			all[l] = true
			for c in l: if not PenLetters.has(c): double.append("letter " + c)
	expect(double.is_empty(), "no comment twice, every letter can be written %s" % [double])
	Comments.new_day()
	var said := {}
	var again := 0
	for i in 60:
		var c := Comments.pick("broke", "mug", ["seen"] if i % 3 == 0 else [], "favourite mug")
		if said.has(c) and c != "that too": again += 1
		said[c] = true
	expect(again == 0, "60 broken mugs, no comment came back on one day (%d different ones)" % said.size())
	expect(WishList.SMALL.size() >= 70 and WishList.BIG.size() == 19, "%d wishes and %d plans" % [WishList.SMALL.size(), WishList.BIG.size()])
	var ids := {}
	for r: Array in WishList.SMALL + WishList.BIG: ids[r[0]] = true
	expect(ids.size() == WishList.SMALL.size() + WishList.BIG.size(), "every wish has its own name")
	for r: Array in WishList.BIG: if not Gifts.LIST.has(r[5]): expect(false, "gift %s is known" % r[5])
	var strange := WishList.PROVEN.filter(func(id: String) -> bool: return not ids.has(id))
	expect(strange.is_empty(), "every proven wish is a wish %s" % [strange])
	for d in range(1, 30):
		sim.wishes.morning(d)
		if not sim.wishes.today.all(func(w: Dictionary) -> bool: return WishList.proven(w.id)):
			expect(false, "only proven wishes on day %d: %s" % [d, sim.wishes.today])
			break
		if sim.wishes.today.size() != 5:
			expect(false, "five wishes on day %d" % d)
			break
	var t0 := Time.get_ticks_usec()
	for i in 200: sim.wishes.hear("m:broke:mug", 0, ["eyes"])
	print("  one event costs %.0f microseconds" % ((Time.get_ticks_usec() - t0) / 200.0))


# --- one day ---

func _prop(kind: StringName) -> Prop:
	var p := Props.make(kind, Kit.put(-3.0, 1.0, 2.0), {}, false)
	p.touch(&"cat")
	return p


## Until the sticker is there. After a slow picture the game takes shorter steps than the clock.
func judged() -> void:
	for i in 400:
		await wait(1)
		if sim.mischief._wait.is_empty(): return


## A day of 24 hours in about 25 seconds. The bot does what the wishes ask for, as events.
func day() -> void:
	World.set_state(&"playing")
	sim.begin_life()
	sim.wake_up()
	expect(sim.wishes.today.size() == 5, "five wishes in the morning: %s" % [sim.wishes.today.map(func(w: Dictionary) -> String: return w.id)])
	var got := {"stickers": [], "events": [], "wishes": [], "needs": {}, "gifts": [], "page": {}}
	sim.mischief.scored.connect(func(w: String, p: int, _k: StringName, t: Array) -> void: got.stickers.append([w, p, t]))
	Bus.event_started.connect(func(id: StringName) -> void: got.events.append(id))
	Bus.wish_done.connect(func(id: StringName, _t: String) -> void: got.wishes.append(id))
	Bus.need_changed.connect(func(n: StringName, _v: float) -> void: got.needs[n] = true)
	Bus.unlocked.connect(func(id: StringName, _t: String) -> void: got.gifts.append(id))
	sim.day_told.connect(func(p: Dictionary) -> void: got.page = p)
	World.clock.running = true
	World.clock.speed = 60.0
	sim.needs.frozen = false
	# a mug falls and breaks at the same moment: one sticker
	var mug := _prop(&"mug")
	Bus.mischief.emit(&"fell", mug, 6, mug.global_position)
	Bus.mischief.emit(&"broke", mug, 12, mug.global_position)
	await judged()
	expect(got.stickers.size() == 1, "a mug that falls and breaks makes one sticker: %s" % [got.stickers])
	expect(got.stickers[0][1] >= 24, "the first time counts double (%d)" % got.stickers[0][1])
	for i in 4:
		Bus.mischief.emit(&"broke", _prop(&"glass"), 8, Vector3.ZERO)
		await judged()
	expect(sim.mischief.chain == 5, "five crimes in a row are a chain (%d)" % sim.mischief.chain)
	var book := _prop(&"book")
	book.slow_push = true
	Bus.mischief.emit(&"fell", book, 5, Vector3.ZERO)
	await judged()
	expect((got.stickers.back()[2] as Array).has("slow"), "a slow push is noticed")
	Bus.mischief.emit(&"spilled", _prop(&"milk_carton"), 9, Vector3.ZERO)
	await judged()
	expect(sim.mischief.count >= 7, "%d things, %d points, %s" % [sim.mischief.count, sim.mischief.today, sim.mischief.title()])
	# what the wishes ask for
	for w in sim.wishes.today.duplicate():
		var parts: PackedStringArray = (w.event as String).split(":")
		for k in int(w.n) + 2:
			var tags: Array = [w.when.tag] if w.when.has("tag") else []
			sim.wishes.last_room = StringName(w.when.get("room", "bath"))
			sim.wishes.hear(w.event if not w.when.get("each", false) else "%s:%d" % [parts[0], k], 1, tags)
	var open := sim.wishes.left()
	expect(open.all(func(w: Dictionary) -> bool: return w.when.has("hours")), "all wishes of the day can come true (%d of 5, the others wait for the night)" % (5 - open.size()))
	if not sim.wishes.plans.has("ride10"): sim.wishes.plans["ride10"] = Wishes._new(WishList.BIG[1])
	for i in 20: Bus.cute.emit(&"ride", Vector3.ZERO, 0.6)
	Bus.mischief.emit(&"tree_down", World.cat, 100, Vector3.ZERO)
	await judged()
	expect(sim.unlocked.has("collar_blue") and sim.unlocked.has("hat"), "big plans bring gifts: %s" % [got.gifts])
	expect(sim.wear.head == "hat", "the cat wears the hat")
	sim.take(&"food", 0.5)
	# the rest of the day
	var hungry: float = sim.needs.value[&"hunger"]
	var t0 := Time.get_ticks_msec()
	while World.clock.hour < 22.6 and Time.get_ticks_msec() - t0 < 40000: await wait(1)
	expect(sim.needs.value[&"hunger"] > hungry + 0.3, "hunger grows over the day (%.2f to %.2f)" % [hungry, sim.needs.value[&"hunger"]])
	expect(got.needs.size() == 8, "all eight needs send news (%d)" % got.needs.size())
	for id: StringName in [&"video_call", &"lunch", &"parcel", &"dusk", &"dinner", &"television", &"bedtime"]:
		if not got.events.has(id): expect(false, "event %s was sent" % id)
	expect(got.events.has(sim.director.special), "special event of the day: %s" % sim.director.special)
	expect(got.page.get("lines", []).size() >= 4 and got.page.points > 0, "the diary is written: %s, %d points" % [got.page.get("title", ""), got.page.get("points", 0)])
	for l: String in got.page.get("lines", []): print("        ", l)
	expect(sim.mischief.today == 0, "the next day begins at zero")
	while not (World.clock.day == 2 and World.clock.hour > 6.6) and Time.get_ticks_msec() - t0 < 60000: await wait(1)
	expect(World.clock.day == 2 and sim.wishes.left().size() == 5, "a new morning with new wishes: %s" % [sim.wishes.today.map(func(w: Dictionary) -> String: return w.id)])
	# sleep
	World.clock.speed = 1.0
	for n: StringName in sim.needs.value: sim.needs.value[n] = 0.2
	sim.needs.value[&"sleep"] = 0.9
	if World.cat:
		World.cat.acts.rest = &"sleep"
		var h: float = World.clock.hour
		await secs(8.0)
		expect(World.clock.hour > h + 1.0 and sim.needs.value[&"sleep"] < 0.6, "a nap makes time fly (%.1f hours, tired %.2f)" % [World.clock.hour - h, sim.needs.value[&"sleep"]])
		World.cat.acts.rest = &""
		await secs(0.8)
		expect(World.clock.speed < 1.5, "awake: time is slow again")


# --- the file ---

func save() -> void:
	sim.alive = true
	sim.stats.wishes = 77
	sim.wishes.done["mug"] = 3
	expect(sim._pack().stats.wishes == 77 and Save.write(sim._pack()), "written")
	sim.stats.wishes = 78
	Save.write(sim._pack())
	expect(int(Save.read().stats.wishes) == 78, "read again")
	# a crash in the middle of writing leaves half a file
	var f := FileAccess.open(Save.file, FileAccess.WRITE)
	f.store_string("{\"version\": 1, \"na")
	f.close()
	expect(int(Save.read().get("stats", {}).get("wishes", 0)) == 77, "a broken file: the one before is used")
	Save.write(sim._pack())
	expect(int(Save.read().stats.wishes) == 78, "and the next one is whole")
	Save.erase()
	expect(sim.life().is_empty(), "no file, no life")


func first() -> void:
	World.set_state(&"playing")
	Save.erase()
	sim.begin_life()
	sim.wake_up()
	World.clock.set_time(15.5, 3)
	sim._awake_day = 3
	sim.mischief.today = 123
	sim.needs.value[&"play"] = 0.61
	sim.wishes.today[2].done = true
	sim.unlocked = ["box", "collar_green"]
	sim.wear.collar = "green"
	expect(sim.keep(), "the life is kept: %s" % Save.file)


func second() -> void:
	var l := sim.life()
	expect(l.get("day", 0) == 3, "after a restart the title knows the life: %s" % [l])
	World.set_state(&"playing")
	sim.wake_up()
	expect(absf(World.clock.hour - 15.5) < 0.1 and World.clock.day == 3, "hour and day (%s, %d)" % [World.clock.text(), World.clock.day])
	expect(sim.mischief.today == 123 and absf(sim.needs.value[&"play"] - 0.61) < 0.01, "points and needs")
	expect(sim.wishes.today.size() == 5 and sim.wishes.today[2].done, "wishes")
	expect(sim.wear.collar == "green" and sim.unlocked.size() == 2, "clothes and gifts")
	Save.erase()


# --- gifts and cost ---

func gifts() -> void:
	World.set_state(&"playing")
	World.clock.set_time(11.0)
	var before := World.stage.get_children()
	for g: String in Gifts.LIST: Gifts.give(g)
	await secs(1.0)
	var list: Array[Image] = []
	for n in World.stage.get_children():
		if before.has(n) or not n is Node3D or n is Prop: continue
		if not String(n.name).begins_with("GiftBox") and not n.name in [&"Tunnel", &"Perch", &"NewCatTree"] and not String(n.name).contains("Tunnel"): continue
		var m := n.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		var c := m.global_transform * m.get_aabb().get_center()
		print("  %s at %s, %s" % [n.name, c, Plan.room_at(c)])
		var mid := Plan.center(Plan.room_at(c))
		var way := Vector3(mid.x - c.x, 0, mid.z - c.z).normalized()
		look(c + way * 1.5 + Vector3.UP * 0.5, c, 50.0)
		World.cat.teleport(c + way * 1.2 - way.cross(Vector3.UP) * 0.5)
		await wait(40)
		list.append(await picture(640))
	World.cat.teleport(Vector3(-2.2, 0.05, 1.6), PI)
	for head: StringName in [&"hat", &"crown"]:
		for collar: StringName in ([&"blue", &"green"] if head == &"hat" else [&"gold", &"none"]):
			Gifts.dress(collar, head)
			World.cat.acts.rest = &"sit"
			look(Vector3(-2.2 + (0.42 if collar in [&"green", &"none"] else 0.0), 0.36, 2.35), Vector3(-2.2, 0.28, 1.75), 32.0)
			await secs(1.2)
			list.append(await picture(640))
	paste("sim_gifts", list, 3)
	expect(list.size() >= 8, "%d pictures of gifts" % list.size())


## Time of the scripts of rules and screen while one plays. Needs --ui.
func cost() -> void:
	World.set_state(&"playing")
	sim.begin_life()
	sim._morning()
	World.clock.running = true
	await secs(3.0)
	var hud := (World.ui as Ui).hud
	var sum := 0.0
	var top := 0.0
	for i in 240:
		await wait(1)
		sum += hud.get("cost_usec")
		top = maxf(top, hud.get("cost_usec"))
	print("  screen: %.3f ms on average, %.2f ms at most" % [sum / 240.0 / 1000.0, top / 1000.0])
	expect(sum / 240.0 < 500.0, "the screen costs less than 0.5 ms")
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	Engine.max_fps = 0
	for on: bool in [true, false, true, false]:
		(World.ui as Ui).visible = on
		var g := 0.0
		var c := 0.0
		await wait(20)
		for i in 120:
			await wait(1)
			g += RenderingServer.viewport_get_measured_render_time_gpu(vp)
			c += RenderingServer.viewport_get_measured_render_time_cpu(vp)
		print("  screen %s: card %.3f ms, drawing %.3f ms" % ["on " if on else "off", g / 120.0, c / 120.0])
	var n := 0.0
	var t0 := 0
	for i in 200:
		t0 = Time.get_ticks_usec()
		sim.needs._live(0.25)
		sim.wishes._wait = 0.0
		sim.wishes._process(0.01)
		n += Time.get_ticks_usec() - t0
	print("  rules: %.3f ms four times a second" % (n / 200.0 / 1000.0))
	var s0 := Time.get_ticks_usec()
	(hud as Control).call(&"stick", "a lesson in physics", 60, "at full speed")
	print("  a new sticker: %.2f ms" % ((Time.get_ticks_usec() - s0) / 1000.0))
