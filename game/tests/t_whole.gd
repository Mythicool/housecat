extends CatBench
## The whole game, played by a bot (WholeBot) with real keys, a real Robin and the screen. It writes a timeline of everything new and looks for what breaks.
##   TAG=whole bash tools/gd.sh 80 --resolution 1280x720 -- --auto=t_whole --mind --ui --from=9 --minutes=1          real time
##   FPS=60 bash tools/side.sh <<< "wh1 300 --auto=t_whole --mind --ui --fast --fps=0 --from=7 --minutes=180"        fast: 180 minutes on the clock of the house (3 real minutes without naps)
## Parts instead of play (--only=): list (all things to use), wishes (every wish, played), events (bath day, vet, baking), doors, holes, push, where (the marks of the key "sense"), speed (QUIET=1, --resolution 2560x1440 --fps=0)
## The first minutes of a new person from the title on, in real time, one picture every 15 seconds: --only=first --title --ui --mind --minutes=5 (minutes of a real clock)
## --seed=3 another person, --load what the processor does, --log every aim, --line the timeline, --day=2, --snap one picture every 15 seconds

const NEWS := 1                  ## only these count as "something new happened"
var bot: WholeBot
var cat: Cat
var robin: Human
var sim: Sim
var line: Array = []             ## [seconds, kind, words]
var kinds := {}
var seconds := 0.0
var film: Array[Image] = []
var _robin_at := Vector3.ZERO
var _robin_still := 0.0
var _robin_stuck: Array[String] = []
var _outside := {}
var _slow: Array[String] = []
var _pictures := 0
var _last_usec := 0
var _near := 0.0                 ## seconds that Robin stands close to the cat
var _scenes := {}
var _was_scene := ""
var _look := 0.0
var _snap := 0.0
var _nap := 0.0
var _was_at := {}
var _out_for := {}


func go() -> void:
	dir = dir.path_join("whole")
	DirAccess.make_dir_recursive_absolute(dir)
	cat = World.cat as Cat
	robin = World.human as Human
	if World.args.has("talk"): Bus.human_said.connect(func(w: String, m: StringName, _p: Vector3) -> void: print("    %.1f (%s) %s, cat %s hidden %s" % [seconds, m, w, cat.global_position.snappedf(0.1), cat.is_hidden()]))
	sim = World.sim as Sim
	seed(int(World.arg("seed", "5")))
	if World.arg("only") == "first":
		await _part_first()
		return
	game_view()
	World.set_state(&"playing")
	sim.begin_life()
	sim.wake_up()
	World.clock.running = true
	var day := int(World.arg("day", "1"))
	World.clock.set_time(float(World.arg("from", "7.2")), day)
	if day > 1: sim._morning()
	_listen()
	bot = WholeBot.new(self, int(World.arg("seed", "5")))
	bot.log_it = World.args.has("log")
	if World.args.has("fast"):
		get_viewport().disable_3d = true
		Engine.physics_ticks_per_second = 180
		Engine.time_scale = 3.0
	bot.short = World.args.has("short")
	var part := World.arg("only")
	if part != "":
		await call("_part_" + part)
		return
	print("  wishes: %s, special: %s at %.1f" % [", ".join(sim.wishes.today.map(func(w: Dictionary) -> String: return w.id)), sim.director.special, sim.director.special_at])
	var end := World.clock.day * 24.0 + World.clock.hour + float(World.arg("minutes", "60")) / 60.0
	var most := float(World.arg("most", "9999"))
	while World.clock.day * 24.0 + World.clock.hour < end and seconds < most:
		await bot.play(minf(seconds + 20.0, most))
	_report()


func _physics_process(dt: float) -> void:
	super(dt)
	if bot == null or World.state != &"playing": return
	seconds += dt
	bot.now = seconds
	if sim.needs.napping: _nap += dt
	_look += dt
	if _look < 0.25: return
	_watch(_look)
	_look = 0.0


func _process(_dt: float) -> void:
	var now := Time.get_ticks_usec()
	_pictures += 1
	if bot and _last_usec > 0 and now - _last_usec > 33000 and not World.args.has("fast") and _slow.size() < 40 and not _made_picture:
		_slow.append("%.0f ms at %.1f s, %s, last: %s" % [(now - _last_usec) / 1000.0, seconds, bot.aim, line.back()[2] if line else "-"])
	_made_picture = false
	_last_usec = now
	if World.args.has("load") and bot and now - _told_load > 4000000:
		var q := func(m: int) -> float: return Performance.get_monitor(m)
		print("    %6.1f  %s  LOAD %.1f s of the game in a second, script %.1f ms, physics %.1f ms, nodes %d, bodies awake %d, pairs %d, objects %d, %s" % [seconds, World.clock.text(), (seconds - _load_at) / ((now - _told_load) / 1e6), q.call(Performance.TIME_PROCESS) * 1000.0, q.call(Performance.TIME_PHYSICS_PROCESS) * 1000.0, q.call(Performance.OBJECT_NODE_COUNT), q.call(Performance.PHYSICS_3D_ACTIVE_OBJECTS), q.call(Performance.PHYSICS_3D_COLLISION_PAIRS), q.call(Performance.OBJECT_COUNT), bot.aim])
		_told_load = now
		_load_at = seconds
	if World.args.has("snap") and bot and seconds > _snap:
		_snap = seconds + 15.0
		_shoot()
var _made_picture := false
var _told_load := 0
var _load_at := 0.0


func _shoot() -> void:
	film.append(await picture(640))
	_made_picture = true


func note(kind: StringName, words: String) -> void:
	kinds[kind] = int(kinds.get(kind, 0)) + 1
	line.append([seconds, kind, words, World.clock.text()])
	if World.args.has("line"): print("    %6.1f  %s  %-8s %s" % [seconds, World.clock.text(), kind, words])


func _listen() -> void:
	sim.mischief.scored.connect(func(w: String, p: int, k: StringName, tags: Array) -> void: note(&"sticker", "%s (%s) %d %s" % [w, k, p, tags]))
	Bus.human_reacted.connect(func(k: StringName, _w: Node) -> void: note(&"robin", String(k)))
	Bus.human_said.connect(func(w: String, m: StringName, _p: Vector3) -> void: note(&"says", "(%s) %s" % [m, w]))
	Bus.wish_done.connect(func(id: StringName, _t: String) -> void: note(&"wish", String(id)))
	Bus.unlocked.connect(func(id: StringName, _t: String) -> void: note(&"gift", String(id)))
	Bus.event_started.connect(func(id: StringName) -> void: note(&"event", String(id)))
	Bus.thought.connect(func(w: String, _s: float) -> void: note(&"thought", w))
	Bus.cute.connect(func(k: StringName, _p: Vector3, _a: float) -> void: note(&"cute", String(k)))


## Four times a second.
func _watch(dt: float) -> void:
	for p in Props.all:
		if not is_instance_valid(p) or p.is_queued_for_deletion() or p.get("carried"): continue
		var a := p.global_position
		if a.y < -0.2 or a.x < -6.75 or a.x > 6.75 or a.z < -5.15 or a.z > 5.15 or a.y > 2.9:
			_out_for[p.get_instance_id()] = float(_out_for.get(p.get_instance_id(), 0.0)) + dt            # Props brings it back within some seconds
			if _out_for[p.get_instance_id()] > 8.0 and not _outside.has(p.get_instance_id()): _outside[p.get_instance_id()] = "%s at %s, %.1f s, before at %s, aim %s" % [p.kind, CatWatch.v(a), seconds, _was_at.get(p.get_instance_id(), "-"), bot.aim]
		else:
			_out_for.erase(p.get_instance_id())
			_was_at[p.get_instance_id()] = CatWatch.v(a)
	var c := cat.global_position
	if c.y < -0.2 or absf(c.x) > 6.7 or absf(c.z) > 5.1: _outside[0] = "THE CAT at %s, %s" % [CatWatch.v(c), cat.pose]
	if robin == null or robin.mind == null: return
	if robin.global_position.distance_to(c) < 1.6: _near += dt
	var s := robin.mind.scene
	var id := String(s.id) if s else "-"
	_scenes[id] = float(_scenes.get(id, 0.0)) + dt
	if id != _was_scene:
		if s and s.level > HumanMind.CHORE: note(&"scene", id)
		_was_scene = id
		if World.args.has("scenes"): print("    %6.1f  %s  Robin: %s, patience %.2f, love %.2f" % [seconds, World.clock.text(), id, robin.mind.patience, robin.mind.love])
	# a trip that does not move for 15 seconds
	if robin.global_position.distance_to(_robin_at) > 0.08 or robin.trip == null:
		_robin_at = robin.global_position
		_robin_still = 0.0
	else:
		_robin_still += dt
		if _robin_still > 15.0:
			_robin_still = -1000.0
			_robin_stuck.append("%s, scene %s, %.1f s, cat at %s" % [CatWatch.v(robin.global_position), id, seconds, CatWatch.v(c)])


func _report() -> void:
	var minutes := maxf((seconds - _nap) / 60.0, 0.01)
	var gap := 0.0
	var gap_at := 0.0
	var was := 0.0
	var idle := 0.0
	for l: Array in line + [[seconds, &"end", ""]]:
		if l[1] in [&"thought", &"cute"]: continue
		var g: float = float(l[0]) - was
		if g > gap:
			gap = g
			gap_at = was
		if g > 20.0: idle += g - 20.0
		was = l[0]
	var react := {}
	var tags := {}
	var points := 0
	for l: Array in line:
		if l[1] == &"robin": react[l[2]] = int(react.get(l[2], 0)) + 1
		if l[1] == &"sticker":
			for t: String in (l[2] as String).get_slice("[", 1).trim_suffix("]").replace("\"", "").split(", ", false): tags[t] = int(tags.get(t, 0)) + 1
			points += int((l[2] as String).get_slice(") ", (l[2] as String).count(") ")))
	print("  played %.1f minutes (%.0f s of them asleep), %s to %s" % [seconds / 60.0, _nap, World.arg("from", "7.2"), World.clock.text()])
	print("  RHYTHM per minute awake: %.1f points, %.2f stickers, %.2f scenes of Robin about the cat, %.2f with a sign, %.2f lines, wishes %d, longest gap %.0f s at %.0f, over 20 s: %.0f s" % [points / minutes, kinds.get(&"sticker", 0) / minutes, kinds.get(&"scene", 0) / minutes, kinds.get(&"robin", 0) / minutes, kinds.get(&"says", 0) / minutes, kinds.get(&"wish", 0), gap, gap_at, idle])
	print("  Robin reacted: %s" % [react])
	print("  stickers were: %s" % [tags])
	print("  Robin beside the cat %.0f %% of the time, patience %.2f, love %.2f" % [_near / maxf(seconds, 1.0) * 100.0, robin.mind.patience if robin and robin.mind else -1.0, robin.mind.love if robin and robin.mind else -1.0])
	var l := _scenes.keys()
	l.sort_custom(func(a: String, b: String) -> bool: return _scenes[a] > _scenes[b])
	print("  Robin was busy with: %s" % ", ".join(l.slice(0, 14).map(func(k: String) -> String: return "%s %.0f s" % [k, _scenes[k]])))
	print("  aims [tried, reached]: %s" % [bot.did])
	expect(_outside.is_empty(), "nothing outside of the house %s" % ["; ".join(_outside.values())])
	expect(_robin_stuck.is_empty(), "Robin never stuck %s" % ["; ".join(_robin_stuck)])
	expect(cat.rescues == 0, "the cat was never stuck inside of something (%d)" % cat.rescues)
	print("  places where the cat did not get on: %d" % bot.stuck.size())
	for s in bot.stuck.slice(0, 14): print("        ", s)
	print("  places it did not reach: %d" % bot.lost_ways.size())
	for s in bot.lost_ways.slice(0, 14): print("        ", s)
	if not World.args.has("fast"):
		print("  %d of %d pictures over 33 ms" % [_slow.size(), _pictures])
		for s in _slow.slice(0, 20): print("        ", s)
	if film: paste("play_%s" % World.arg("seed", "5"), film, 4)


# =====================================================================  parts

## The special days that Robin acts. --event=bath_day,vet,baking  --hide: the cat sits below the sofa and nobody finds it. --film: pictures instead of fast time
func _part_events() -> void:
	var ev := robin.mind.events
	for id in World.arg("event", "bath_day,vet,baking").split(","):
		World.clock.set_time(10.5)
		sim.needs.frozen = true
		robin.mind.row = -1
		ev.wet = 0.0
		cat.teleport(Vector3(-2.3, 0.01, 0.2), 0.0)
		if World.args.has("hide"):
			cat.teleport(bot.hiding_place(), 0.0)
			await secs(0.5)
			print("    hides at %s: %s, roof %.2f" % [CatWatch.v(cat.global_position), cat.is_hidden(), cat.roof])
		await secs(1.0)
		sim.director.start(StringName(id), 1.2)
		var t0 := seconds
		var list: Array[Image] = []
		var next := 0.0
		var most_wet := 0.0
		var hour: float = World.clock.hour
		await bot.until(func() -> bool: return robin.mind.scene != null and robin.mind.scene.id == StringName(id), 30.0)
		var began := robin.mind.scene != null and robin.mind.scene.id == StringName(id)
		while seconds - t0 < 125.0 and robin.mind.scene != null and robin.mind.scene.id == StringName(id):
			most_wet = maxf(most_wet, ev.wet)
			if World.args.has("film") and seconds > next and list.size() < 16:
				next = seconds + float(World.arg("every", "4"))
				var h := robin.global_position
				var side := robin.global_basis * Vector3(1.3, 0, -1.5)
				var to := h + Vector3(0, 0.6, 0) + robin.global_basis * Vector3(0, 0, -0.35)
				var hit := World.ray(to, h + side + Vector3.UP * 0.7, World.L_WORLD | World.L_FURNITURE)
				look(hit.position.lerp(to, 0.12) if hit else h + side + Vector3.UP * 0.7, to, 65.0)
				await wait(6)
				list.append(await picture(480))
			await ticks_(6)
		print("    %s: %.0f s, caught %s, wet %.2f, clock %.1f to %.1f, cat at %s %s" % [id, seconds - t0, ev.caught, most_wet, hour, World.clock.hour, CatWatch.v(cat.global_position), cat.pose])
		expect(began and seconds - t0 < 124.0, "%s was played" % id)
		if World.args.has("hide"): expect(not ev.caught.has(StringName(id)), "%s: a hidden cat is not caught" % id)
		elif id != "baking": expect(ev.caught.has(StringName(id)), "%s: a cat that waits is caught" % id)
		else: expect(ev._baked.size() == 5, "bread and dough on the counter: %d" % ev._baked.size())
		if id == "vet" and World.args.has("hide"):
			sim.director.running[&"vet"] = 0.0
			await secs(1.5)
			expect(line.any(func(l: Array) -> bool: return (l[2] as String).contains("vet_escape")) and ev.carrier == null, "the box goes home empty")
		if list: paste("event_" + id, list, 4)
		game_view()


## A new person: looks at the title, presses the keys that the title and the hints name, reads as slowly as people do, then goes after the wish on the note.
func _part_first() -> void:
	var ui := World.ui as Ui
	expect(World.state == &"title", "the game begins with the title")
	await secs(4.0)
	await _shoot()
	await _key("ui_accept")
	await secs(2.5)
	await _shoot()
	await _key("ui_accept")
	var t0 := Time.get_ticks_msec()
	while World.state != &"playing" and Time.get_ticks_msec() - t0 < 9000: await wait(1)
	expect(World.state == &"playing", "the game begins %.1f s after the last key" % ((Time.get_ticks_msec() - t0) / 1000.0))
	print("  wishes: %s" % ", ".join(sim.wishes.today.map(func(w: Dictionary) -> String: return w.id)))
	_listen()
	bot = WholeBot.new(self, int(World.arg("seed", "5")))
	bot.log_it = World.args.has("log")
	await secs(1.5)
	expect(robin.mind.row == MindDay.due(World.clock.hour), "Robin begins the day at its hour, not where the title was (row %d)" % robin.mind.row)
	await _shoot()
	_snap = 10.0
	var end := float(World.arg("minutes", "5")) * 60.0
	var hud: Node = ui.hud
	while seconds < minf(end, 60.0) and hud.get("_hint") < 5:                    # the hints, one after the other
		if not hud.get("_prompts").has("hint"):
			await secs(0.3)
			continue
		var h: String = (hud.get("HINTS") as Array)[hud.get("_hint")][0]
		note(&"hint", h)
		await secs(1.8)
		match h:
			"walk":
				hold("forward")
				for i in 50:
					mouse(Vector2(9.0, 0.0))
					await wait(3)
				release("forward")
			"notes":
				await press(h)
				await secs(4.0)
				await _shoot()
				await _key("notes")
			"sense":
				hold(h)
				await secs(1.6)
				await _shoot()
				release(h)
			_: await press(h)
		await secs(1.5)
	while seconds < end: await bot.play(minf(seconds + 20.0, end))
	_report()


## The nose finds a place for every wish that has one.
func _part_where() -> void:
	var none: Array[String] = []
	for w: Array in WishList.SMALL + WishList.BIG:
		var l := Whereabouts.find(w[2], w[4])
		if l.is_empty(): none.append(w[0])
		else: print("    %s: %s" % [w[0], ", ".join(l.map(func(a: Array) -> String: return "%s %s" % [a[1], CatWatch.v(a[0])]))])
	expect(none.all(func(id: String) -> bool: return id in NOWHERE), "places for the nose, none for: %s" % ", ".join(none))
const NOWHERE := ["bell", "top", "highseat", "jumps", "wallkick", "hide", "still", "wash", "pounce", "hit", "rooms", "laps", "zoom2", "nightwatch", "sneak", "songnight", "flood", "flip", "barrel", "belly", "bowl", "splat", "run150", "nothing", "run300", "thrown4", "dares10"]          # the nonsense has no place: it happens where the cat is


## Speed with everything on: the bot plays in the morning and in the evening kitchen, the tree falls, gifts come. QUIET=1, 2560 x 1440, --fps=0.
func _part_speed() -> void:
	await secs(3.0)
	await _speed("morning, the bot plays", 9.3, func() -> void: bot.play(seconds + 9.0), 9.0)
	World.clock.set_time(18.3)
	cat.teleport(Vector3(-3.0, 0.02, -2.6), 0.9)
	await secs(3.0)
	await _speed("evening kitchen, looking round", 0.0, func() -> void:
		for i in 300:
			mouse(Vector2(9.0, 0.0))
			await wait(1), 5.0)
	cat.teleport(Vector3(-2.4, 0.02, 2.4), 3.8)
	await secs(1.5)
	await _speed("the tree falls", 0.0, func() -> void: FirTree.now._begin_fall(), 6.0)
	await _speed("two gifts come", 0.0, func() -> void:
		Gifts.give("box2")
		Gifts.give("tunnel"), 4.0)


func _speed(what: String, hour: float, begin: Callable, long: float) -> void:
	if hour > 0.0: World.clock.set_time(hour)
	await secs(0.5)
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var list: Array[float] = []
	var gpu := 0.0
	var t0 := Time.get_ticks_usec()
	var last := t0
	begin.call()
	while last - t0 < long * 1e6:
		await get_tree().process_frame
		var t := Time.get_ticks_usec()
		list.append((t - last) / 1000.0)
		last = t
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
	var mean := (last - t0) / 1000.0 / list.size()
	list.sort()
	print("  SPEED %s: %.0f pictures per second, graphics card %.1f ms, 99 of 100 under %.0f ms, longest %.0f %.0f %.0f ms, %d draws, %s" % [what, 1000.0 / mean, gpu / list.size(), list[int(list.size() * 0.99)], list[-1], list[-2], list[-3], Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), get_viewport().get_visible_rect().size])
	expect(1000.0 / mean >= 60.0, "60 pictures per second: %s" % what)


func _key(action: String) -> void:
	hold(action)
	await wait(3)
	release(action)
	await wait(3)


func ticks_(n: int) -> void:
	for i in n: await get_tree().physics_frame


## Every wish, played with keys by the bot until it comes true. --share=2/6 plays the second sixth, --wish=mug,box only these, --big the big plans that nothing else proves. --short: ways begin two metres before their end.
func _part_wishes() -> void:
	var rows: Array = WishList.BIG if World.args.has("big") else WishList.SMALL
	var share := World.arg("share", "1/1").split("/")
	var only := World.arg("wish").split(",", false)
	var open: Array[String] = []
	var n := -1
	var t0 := Time.get_ticks_msec()
	for row: Array in rows:
		n += 1
		if only.is_empty() and n % int(share[1]) != int(share[0]) - 1 or not only.is_empty() and not String(row[0]) in only: continue
		if Time.get_ticks_msec() - t0 > int(World.arg("real", "75")) * 1000:
			open.append("%s (no time)" % row[0])
			continue
		var w := Wishes._new(row)
		sim.wishes.today = [w]
		var c: Dictionary = row[4]
		var hour := 11.2
		if c.has("hours"): hour = c.hours[0] + 0.3
		if c.get("activity", "") == "call": hour = 10.1
		World.clock.set_time(hour)
		if robin and robin.mind and (c.has("hours") or c.has("activity")): robin.mind.row = -1
		for need: StringName in sim.needs.value: sim.needs.value[need] = 0.2
		cat.energy_burst = 1.0
		if row[2] in ["d:pounce_hit"]: sim.director.start(&"fly", 3.0)
		var from := seconds
		var most := float(World.arg("each", "60"))
		var tries := 0
		while not w.done and seconds - from < most:
			tries += 1
			World.clock.set_time(maxf(World.clock.hour, hour)) if World.clock.hour > hour + 1.4 else World.clock.set_time(World.clock.hour)
			bot.wish = w
			var a := bot.for_event(row[2], c)
			if a.is_empty(): break
			bot.ends = seconds + 45.0
			bot.wish = w
			var began := seconds
			if String(row[2]) == "zoom": cat.energy_burst = 1.0          # nobody waits here until the cat has slept
			var words := WholeBot._name(a[1])
			var ok: bool = await bot.call("_do_" + String(a[0]), a[1])
			if bot.log_it: print("        %s %s %s, %.0f s, cat at %s %s, has %d" % [a[0], words, "ok" if ok else "NOT", seconds - began, CatWatch.v(cat.global_position), cat.pose, w.have])
			bot.let_go_all()
			if World.state == &"paused": await bot._press_real("pause")
			await bot.pause_for(0.6)
		print("    %s %-12s %-26s %d of %d, %.0f s, %d tries" % ["yes " if w.done else "OPEN", row[0], row[2], w.have, w.n, seconds - from, tries])
		if not w.done: open.append(String(row[0]))
	expect(open.is_empty(), "wishes that did not come true: %s" % ", ".join(open))
	for s in bot.lost_ways: print("        ", s)


## A cat that shut itself in comes out again, through every door.
func _part_doors() -> void:
	for d: Door in robin.doors.values():
		if d.title == &"front": continue
		d.close()
		var shut := d.pose_at(0.0)
		var into := d.pose_at(PI * 0.5).basis.x
		cat.teleport(shut * Vector3(d.wide * 0.5, 0.01, 0) + into * 0.5, atan2(into.x, into.z))
		await secs(1.0)
		bot.ends = seconds + 20.0
		var ok := await bot._out_of_here()
		expect(ok and d.angle > 0.6 and cat.rescues == 0, "%s: pulled open to %.0f degrees, cat at %s, rescues %d" % [d.title, rad_to_deg(d.angle), CatWatch.v(cat.global_position), cat.rescues])
		if World.args.has("snap"): await snap("door_%s" % d.title, 640)
		var out := shut * Vector3(d.wide * 0.5, 0, 0) - into * 0.7
		bot.ends = seconds + 20.0
		expect(await bot.walk_to(out, 0.3), "%s: and the cat walks out to %s" % [d.title, CatWatch.v(cat.global_position)])


## Is there a hole in the floor or in the outer walls that a small ball finds?
func _part_holes() -> void:
	var bad := {}
	for ix in range(-65, 66):
		for iz in range(-51, 52):
			var p := Vector3(ix * 0.1, 0.03, iz * 0.1)
			if World.ray(p, p + Vector3.DOWN * 0.08 + Vector3(0.003, 0, 0.003), World.L_WORLD | World.L_FURNITURE).is_empty() and World.ray(p + Vector3.UP * 0.6, p, World.L_WORLD | World.L_FURNITURE).is_empty(): bad["floor (%.1f, %.1f)" % [p.x, p.z]] = true
	for y: float in [0.012, 0.03, 0.08, 0.2, 0.5, 1.0, 1.6]:
		for i in range(-129, 130):
			for s: float in [-1.0, 1.0]:
				var a := i * 0.05 + 0.003
				if absf(a) < 6.5:
					var from := Vector3(a, y, s * 4.6)
					if World.ray(from, Vector3(a, y, s * 5.3), World.L_WORLD | World.L_FURNITURE).is_empty(): bad["wall z %.0f at x %.2f, y %.2f" % [s * 5.0, a, y]] = true
				if absf(a) < 4.9:
					var from2 := Vector3(s * 6.2, y, a)
					if World.ray(from2, Vector3(s * 6.9, y, a), World.L_WORLD | World.L_FURNITURE).is_empty(): bad["wall x %.1f at z %.2f, y %.2f" % [s * 6.6, a, y]] = true
	expect(bad.size() < 9, "%d holes" % bad.size())                 # one column of rays may hit the seam between two boxes
	for k: String in bad.keys().slice(0, 60): print("        ", k)


## Can the bot push things down? --kinds=mug,book
func _part_push() -> void:
	bot.trace = true
	for k in World.arg("kinds", "mug,glass,book,alarm_clock,vase,button").split(","):
		for i in 2:
			var p := bot._prop(StringName(k))
			if p == null: continue
			bot.ends = seconds + 45.0
			var t0 := seconds
			var ok: bool = await bot._do_push(p)
			print("  %s %s, %.0f s" % [k, "ok" if ok else "NOT", seconds - t0])
			bot.let_go_all()
	for s in bot.lost_ways: print("        ", s)


func _part_list() -> void:
	var l := {}
	for i in bot.uses():
		if i is PawUse: i.prompt = i.ask.call()
		var k := "%s | %s | %s" % [i.prompt, i.verb, Plan.room_at(i.global_position)]
		l[k] = int(l.get(k, 0)) + 1
	var keys := l.keys()
	keys.sort()
	for k: String in keys: print("    %d x %s" % [l[k], k])
	var c := {}
	var glass := 0
	for p in Props.all:
		c[p.kind] = int(c.get(p.kind, 0)) + 1
		glass += int(p.breaks_at > 0.0)
	print("    ", c)
	print("    supply for the big plans: %d mugs, %d things that can break, %d doors and drawers to open, %d taps, sheets of paper %d" % [c.get(&"mug", 0), glass, bot.uses().filter(func(i: Interact) -> bool: return i is Uses.Open).size(), RunningTap.all.size(), World.stage.find_children("PaperRoll*", "", true, false).size()])
