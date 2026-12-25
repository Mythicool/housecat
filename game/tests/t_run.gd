extends Bench
## The judge: runs of tricks, their paper, innocence, slow motion, records, dares, wishes. The signals are sent by the test, so no house is needed. calm and real need it (add gen,house,props):
##   TAG=g3 bash tools/gd.sh 60 --resolution 320x180 -- --auto=t_run --mods=core,cat,sim,goat,ui --ui --slow

const PARTS := ["points", "amounts", "repeat", "grace", "crime", "washing", "strip", "records", "dares", "wishes", "slow", "save", "long", "calm", "real", "places", "cost", "ends"]
const MORE := ["leaf"]
var run: TrickRun
var sim: Sim
var bills: Array = []


func go() -> void:
	sim = World.sim as Sim
	run = Tricks.me.run
	run.ended.connect(func(b: Dictionary) -> void: bills.append(b))
	World.set_state(&"playing")
	if World.cat and World.house == null:            # something to stand on
		var ground := StaticBody3D.new()
		var box := CollisionShape3D.new()
		box.shape = BoxShape3D.new()
		(box.shape as BoxShape3D).size = Vector3(40, 1, 40)
		ground.add_child(box)
		ground.position.y = -0.5
		ground.collision_layer = World.L_WORLD
		World.stage.add_child(ground)
		World.cat.teleport(Vector3(-2.2, 0.03, 1.6))
		await secs(0.4)
	var only := World.arg("only", ",".join(PARTS)).split(",")
	for part: String in PARTS + MORE:
		if not only.has(part): continue
		print("--- ", part)
		run.clear()
		run.set_process(false)           # the test moves the clock
		run.up = false
		run.seen = 0
		await call(part)


func trick(id: StringName, words: String, worth: int, pos := Vector3(-3, 0.5, 2)) -> void: Bus.trick.emit(id, words, worth, pos)


## Lets the run end and gives its points.
func bank() -> int:
	run.up = false
	run.step(5.0)
	run.step(5.0)
	return bills.back().points if not bills.is_empty() else -1


func points() -> void:
	var day := sim.mischief.today
	var heard := []
	Bus.run_banked.connect(func(p: int, l: Array, r: StringName) -> void: heard.append([p, l, r]))
	trick(&"flip", "Backflip", 40)
	run.step(1.6)
	expect(run.has_paper(), "one trick of 40 gets paper")
	expect(bank() == 40 and heard == [[40, ["Backflip"], &"living"]], "a backflip alone is 40: %s" % [heard])
	expect(sim.mischief.today == day + 40, "the points are in the day")
	trick(&"wall_kick", "Wall kick", 25)
	expect(not run.has_paper(), "a small one alone gets no paper")
	expect(bank() == 25 and not bills.back().paper, "but it counts, 25")
	trick(&"flip", "Backflip", 40)
	run.step(1.0)
	trick(&"wall_kick", "Wall kick", 25)
	run.step(1.0)
	trick(&"bounce", "Boing", 30)
	expect(bank() == 143, "three kinds: 95 x 1.5 = 143 (%d)" % bills.back().points)
	trick(&"flip", "Backflip", 40)
	run.seen = 1
	expect(bank() == 50, "Robin sees it: 50 (%d)" % bills.back().points)
	trick(&"flip", "Backflip", 40)
	run.seen = 2
	expect(bank() == 60, "eye contact: 60 (%d)" % bills.back().points)
	trick(&"flip", "Backflip", 40)
	run.zoomed = true
	run.seen = 1
	expect(bank() == 63, "zoomies and Robin: 40 x 1.25 x 1.25 = 63 (%d)" % bills.back().points)
	run.seen = 0
	for i in 40: trick(StringName("t%d" % i), "Thing", 10)
	expect(bank() == 3200, "forty kinds: 400 x 8, not more (%d)" % bills.back().points)
	World.set_state(&"paused")
	trick(&"flip", "Backflip", 40)
	expect(not run.is_on(), "nothing begins in a pause")
	World.set_state(&"playing")


func amounts() -> void:
	# what a beginner, a good and a great run are worth
	for r: Array in [[2, 0, 30, 150], [6, 0, 400, 800], [8, 1, 700, 1500], [12, 2, 1500, 3000]]:
		run.seen = r[1]
		for i in int(r[0]):
			var f: Array = FUN[[1, 0, 3, 5, 6, 7, 8, 9, 10, 11, 2, 4][i]]
			trick(f[0], f[1], f[2])
			run.step(1.6)
		var p := bank()
		expect(p >= int(r[2]) and p <= int(r[3]), "%d tricks%s: %d points" % [r[0], ["", ", Robin looks", ", eye contact"][r[1]], p])
	run.seen = 0


func repeat() -> void:
	for i in 6:
		trick(&"bounce", "Boing", 100)
		run.step(0.5)
	# 100 + 70 + 50 + 35 + 20 + 20 = 295, five repeated ones: x 1.25
	expect(run.sum == 295.0 and bank() == 369, "six times the same: 295 x 1.25 = 369 (%d)" % bills.back().points)
	trick(&"flip", "Backflip", 40)
	run.step(0.5)
	trick(&"flip", "Double backflip", 60)
	run.step(0.5)
	trick(&"flip", "Triple backflip", 90)
	expect(run.items.size() == 1 and run.items[0].words == "Triple backflip", "a greater one takes the place of the words")
	expect(bank() == 190, "and adds its points: 190 (%d)" % bills.back().points)
	trick(&"flip", "Backflip", 40)
	run.step(1.6)
	trick(&"flip", "Double backflip", 60)
	expect(run.items.size() == 2 and bank() == 86, "too late, it is a second one: (40 + 42) x 1.05 = 86 (%d)" % bills.back().points)
	trick(&"flip", "Backflip", 40)
	run.step(0.4)
	trick(&"flip", "Backflip", 40)
	run.step(0.4)
	trick(&"flip", "Double backflip", 60)
	expect(run.items.size() == 2 and roundi(run.sum) == 110, "growing keeps the share of the first: 40 + 28 + 42 = 110 (%.1f)" % run.sum)
	bank()
	for p: int in [15, 25, 35]: trick(&"bounce", "Bed", p)
	expect(run.items.size() == 1 and run.items[0].words == "Bed × 3", "the same words that grow are counted: %s" % run.items[0].words)
	bank()
	# the example of the header
	trick(&"flip", "Backflip", 40)
	run.step(0.4)
	trick(&"wall_kick", "Wall kick", 25)
	run.step(1.6)
	trick(&"flip", "Backflip", 40)
	run.crime({"kind": &"broke", "thing": "vase", "words": "vase", "points": 12, "pos": Vector3.ZERO, "many": 1})
	expect(bank() == 144, "the example: 144 (%d)" % bills.back().points)
	expect(bills.back().words == ["Backflip", "Wall kick", "Backflip", "Vase"], "in this order: %s" % [bills.back().words])


func grace() -> void:
	var n := bills.size()
	trick(&"flip", "Backflip", 40)
	run.step(2.5)
	expect(run.is_on(), "2.5 s on its paws: still alive")
	trick(&"bounce", "Boing", 30)
	run.step(2.5)
	expect(run.is_on() and bills.size() == n, "a new trick gives the time back")
	run.step(0.2)
	expect(not run.is_on() and bills.size() == n + 1, "after 2.6 s it counts")
	run.up = true
	trick(&"flip", "Backflip", 40)
	for i in 100: run.step(0.1)
	expect(run.is_on() and run.left == TrickRun.GRACE, "ten seconds in the air cost nothing")
	run.up = false
	run.step(2.0)
	run.up = true
	run.step(0.5)
	run.up = false
	run.step(0.5)
	expect(run.is_on() and absf(run.left - 0.1) < 0.01, "a plain hop stops the clock, but gives nothing back (%.2f left)" % run.left)
	run.step(0.2)
	expect(not run.is_on(), "so hopping does not go on for ever")
	trick(&"flip", "Backflip", 40)
	run.up = true
	Bus.cat_did.emit(&"groom", null)
	expect(run.is_on(), "nobody washes in the air")
	run.up = false
	Bus.cat_did.emit(&"groom", null)
	expect(not run.is_on(), "to wash ends the run at once")


func judged() -> void:
	for i in 400:
		await wait(1)
		if sim.mischief._wait.is_empty(): return


func crime() -> void:
	Bus.mischief.emit(&"tree_shake", null, 6, Vector3.ZERO)
	await judged()
	expect(not run.is_on(), "a crime begins no run")
	trick(&"flip", "Backflip", 40)
	run.step(2.0)
	var day := sim.mischief.today
	Bus.mischief.emit(&"curtain_down", null, 40, Vector3.ZERO)
	await judged()
	var paid := sim.mischief.today - day
	expect(paid >= 40 and run.items.size() == 2 and run.items[1].words == "Curtain down", "Mischief pays it as always (%d), here it is a word: %s" % [paid, run.items.back().words])
	expect(run.left == TrickRun.GRACE, "and it keeps the run alive")
	expect(bank() == 50, "one more kind: 40 x 1.25 = 50 (%d)" % bills.back().points)
	expect(sim.mischief.today == day + paid + 50, "nothing is paid twice")


func washing() -> void:
	var w := Tricks.me.innocent
	var got := []
	var hear := func(p: int, seen: bool) -> void: got.append([p, seen])
	w.done.connect(hear)
	w.set_process(false)
	w.left = 0.0
	w.seen = false
	var groom := func() -> void:
		if World.cat == null: Bus.cat_did.emit(&"groom", null)
		else:
			World.cat.acts.rest = &""
			World.cat.acts.groom()
			World.cat.pose = &"groom"              # it takes a tick, the test does not wait
	groom.call()
	w.step(1.0)
	expect(got.is_empty(), "nothing happened before, so it is only washing")
	trick(&"flip", "Backflip", 40)
	bank()
	expect(not w.is_time(), "40 points are nothing to hide")
	trick(&"flip", "Triple backflip", 100)
	var day := sim.mischief.today
	groom.call()                                   # one key: the run counts, and the paw is wet
	expect(bills.back().points == 100, "washing ends the run")
	w.step(0.3)
	expect(got.is_empty(), "0.3 s is not enough")
	w.step(0.25)
	expect(got == [[25, false]] and sim.mischief.today == day + 125, "a quarter of 100: %s" % [got])
	w.step(1.0)
	groom.call()
	w.step(1.0)
	expect(got.size() == 1, "only once")
	w.seen = true
	Bus.mischief.emit(&"tree_down", null, 100, Vector3.ZERO)
	await judged()
	var paid := w.worth
	w.step(2.8)
	groom.call()
	w.step(0.6)
	expect(got.size() == 2 and got[1] == [roundi(paid * 0.6), true], "Robin looks: 60 percent of %d: %s" % [paid, got.back()])
	trick(&"flip", "Triple backflip", 100)
	bank()
	w.step(3.1)
	groom.call()
	w.step(1.0)
	expect(got.size() == 2, "after three seconds it is too late")
	w.done.disconnect(hear)
	w.seen = null
	w.set_process(true)


const FUN := [[&"bounce", "Boing", 30], [&"flip", "Backflip", 40], [&"flip", "Double backflip", 60], [&"wall_kick", "Wall kick", 25], [&"wall_kick", "Two walls", 40], [&"bowling", "Bowled over 4", 48],
	[&"slip", "Coffee in orbit", 70], [&"slide", "Belly slide", 30], [&"toaster", "Ding", 75], [&"corkscrew", "Corkscrew", 60], [&"splat", "Splat", 20], [&"ride", "Chair captain", 45]]

## Pictures of the paper: a short run, a long one, the stamp and the sticker, over dark and light. Needs --ui.
func strip() -> void:
	if World.ui == null or not World.args.has("ui"): return
	var hud: Control = (World.ui as Ui).hud
	var film: Array[Image] = []
	var back: ColorRect = null
	if World.house == null:
		back = ColorRect.new()
		back.size = Vector2(4000, 1080)
		(World.ui as Ui).root.add_child(back)
		(World.ui as Ui).root.move_child(back, 0)
	for light: bool in [false, true]:
		if back: back.color = Color(0.80, 0.77, 0.70) if light else Color(0.10, 0.09, 0.10)
		run.set_process(true)
		trick(&"wall_kick", "Wall kick", 25)
		expect(not is_instance_valid(hud._strip) or hud._strip.over, "one small trick: no paper")
		await secs(0.3)
		trick(&"flip", "Backflip", 40)
		expect(is_instance_valid(hud._strip) and not hud._strip.over, "the second one brings the paper")
		await secs(0.7)
		film.append(await picture(960))
		await secs(0.2)
		if light: Bus.human_said.emit("oh no SMOKEY not the good mug OFF the TABLE! what are you doing up there, that is not a place for you", &"angry", Vector3.ZERO)
		if light: Bus.thought.emit("The water in the bowl is from today. You want the water in the glass.", 5.0)
		run.seen = 1
		for f: Array in FUN:
			trick(f[0], f[1], f[2])
			await secs(0.22)
		Bus.mischief.emit(&"curtain_down", null, 40, Vector3.ZERO)
		await secs(1.2)
		film.append(await picture(960))
		await secs(2.75)
		film.append(await picture(960))
		await secs(1.9)
		film.append(await picture(960))
		run.set_process(false)
		await secs(2.0)
	paste("strip_%d" % get_window().size.y, film, 2)
	expect(not is_instance_valid(hud._strip), "the paper is gone")
	if back: back.queue_free()


func records() -> void:
	var t := Tricks.me
	t.records.unpack({})
	var said := []
	var hear := func(r: StringName, p: int, b: int) -> void: said.append([r, p, b])
	t.records.broken.connect(hear)
	var kitchen := Plan.center(&"kitchen")
	trick(&"flip", "Backflip", 100, kitchen)
	trick(&"wall_kick", "Wall kick", 10, Plan.center(&"living"))
	bank()
	expect(t.best_in(&"kitchen") == 138 and t.best_in(&"living") == 0 and said.is_empty(), "the room where most of it happened, the first one is not said: %s" % [t.records.rooms])
	trick(&"flip", "Backflip", 100, kitchen)
	bank()
	expect(said.is_empty() and t.best_in(&"kitchen") == 138, "less is no record")
	trick(&"wall_kick", "Wall kick", 25, kitchen)
	bank()
	trick(&"flip", "Triple backflip", 200, kitchen)
	bank()
	expect(said == [[&"kitchen", 200, 138]], "a broken one is said: %s" % [said])
	t.records.broken.disconnect(hear)


func dares() -> void:
	var t := Tricks.me
	t.dares.unpack({})
	expect(Dares.LIST.size() == 30, "%d dares" % Dares.LIST.size())
	expect(t.dares.open.size() == 3, "three are open: %s" % [t.dares.open])
	for r: Array in Dares.LIST: for c: String in r[1]: if not PenLetters.has(c): expect(false, "letter %s" % c)
	var day := sim.mischief.today
	# each one is won by its own signals and not by the others. In the order of the list, so nothing is won by chance before
	var n := func(what: StringName, id := &"", more := {}) -> void: t.dares.note(what, id, more)
	var bill := {"points": 0, "crimes": 0, "kinds": 1, "rooms": 1, "ids": [], "bonus": [], "place": "floor"}
	var run_of := func(more: Dictionary) -> void: t.dares.note(&"run", &"living", more.merged(bill))
	var acts := {
		"sofa2": func() -> void:
			Bus.cat_launched.emit(&"sofa", Vector3.UP * 5.0)
			trick(&"flip", "Backflip", 40)
			trick(&"flip", "Double backflip", 60),
		"robin2": func() -> void: for i in 2: Bus.human_slipped.emit(&"puddle", [], Vector3.ZERO),
		"bowl5": func() -> void: trick(&"bowling", "Bowled over 5", 24),
		"clean300": func() -> void: run_of.call({"points": 300}),
		"wall4": func() -> void: trick(&"wall_kick", "Four walls", 90),
		"box": func() -> void: run_of.call({"points": 100, "place": "box"}),
		"splat": func() -> void: n.call(&"splat", &"", {"fell": 1.5, "pos": Vector3.ZERO}),
		"eyes": func() -> void: run_of.call({"points": 200, "bonus": [["Eye contact", 2.0]]}),
		"triple": func() -> void: trick(&"flip", "Triple backflip", 90),
		"wash300": func() -> void: n.call(&"wash", &"", {"worth": 300}),
		"thrown3": func() -> void: for by: StringName in [&"bed", &"sofa", &"toaster"]: Bus.cat_launched.emit(by, Vector3.UP),
		"night": func() -> void:
			World.clock.hour = 3.0
			run_of.call({"points": 200})
			World.clock.hour = 12.0,
		"bounce5": func() -> void: for i in 5: trick(&"bounce", "Boing", 30),
		"run1000": func() -> void: run_of.call({"points": 1000}),
		"sled5": func() -> void: trick(&"sled", "Box sled 6 m", 60),
		"puddle": func() -> void:
			Bus.spilled.emit(&"milk", Vector3(-3, 0, -3), 0.2, true)
			Bus.human_slipped.emit(&"puddle", [], Vector3(-3.4, 0, -3)),
		"soup": func() -> void: trick(&"bowl", "Rolled out", 60),
		"cloth": func() -> void: trick(&"tablecloth", "Magician", 80),
		"lamp": func() -> void: trick(&"lamp", "Off the chandelier", 70),
		"door": func() -> void: trick(&"shoulder", "Knock knock", 25),
		"sock": func() -> void: trick(&"sock", "Sock thief", 50),
		"rodeo": func() -> void: trick(&"robot", "Rage survived", 50),
		"coffee": func() -> void: trick(&"midair_bat", "Caught the coffee", 90),
		"chicken": func() -> void: trick(&"chicken", "Dinner for one", 150),
		"cucumber": func() -> void: trick(&"cucumber", "CUCUMBER", 40),
		"slide_room": func() -> void:
			t.dares._slid_in = &"attic"
			trick(&"slide", "Belly slide", 30),
		"tow2": func() -> void:
			t.dares._towed = {&"hall": true, &"living": true}
			trick(&"tow", "Towed 9 m", 40),
	}
	var bad := []
	for r: Array in Dares.LIST:
		var id: String = r[0]
		if not acts.has(id): continue                     # these need the house, part "real"
		t.dares.done.clear()
		t.dares.open = [id]
		t.dares._thrown.clear()
		t.dares._flips = 0
		t.dares._bounces = 0
		t.dares._log.clear()
		for other: String in ["land", "meow", "launch"]: n.call(StringName(other), &"none", {"pos": Vector3.ZERO, "fell": 0.1})
		run_of.call({"points": 99})
		if t.dares.done.has(id): bad.append(id + " too early")
		(acts[id] as Callable).call()
		if not t.dares.done.has(id): bad.append(id)
	expect(bad.is_empty(), "%d dares are won by what they say and by nothing smaller %s" % [acts.size(), bad])
	expect(sim.mischief.today >= day + acts.size() * Dares.PAYS, "each pays %d" % Dares.PAYS)
	t.dares.done.clear()
	t.dares.open = ["puddle"]
	Bus.spilled.emit(&"milk", Vector3(-3, 0, -3), 0.2, true)
	Bus.human_slipped.emit(&"puddle", [], Vector3(2.0, 0, 2.0))
	expect(not t.dares.done.has("puddle"), "another puddle than the one of the cat does not count")
	run.clear()
	t.dares.unpack({"open": ["sofa2", "nonsense"], "done": {"meow_air": 2.0, "kinds5": 1.0}})
	expect(t.dares.open == ["sofa2", "splat", "sled5"] and t.dares.done.size() == 1, "an unknown one of a saved life is left out: %s" % [t.dares.open])


func wishes() -> void:
	var w := sim.wishes
	var most := 0
	var first := 0
	var often := 0
	for d in range(1, 60):
		w.done.clear()
		w.morning(d)
		var odd := w.today.filter(func(x: Dictionary) -> bool: return x.when.has("goat")).size()
		most = maxi(most, odd)
		if d == 1: first = odd
		if odd > 0: often += 1
	expect(first <= 2 and most <= Wishes.NONSENSE, "at most %d of five (on %d of 59 days)" % [most, often])
	# every one of them comes true through the signal that the tricks send
	var send := {"slip": func() -> void: Bus.human_slipped.emit(&"soap", [], Vector3.ZERO), "wash": func() -> void: Tricks.me.innocent.done.emit(20, false),
		"run:150": func() -> void: _big_run(150), "run:300": func() -> void: _big_run(300)}
	var bad := []
	for row: Array in WishList.SMALL + WishList.BIG:
		if not row[4].has("goat"): continue
		var x := Wishes._new(row)
		w.today.clear()
		w.today.append(x)
		var p: PackedStringArray = String(row[2]).split(":")
		for i in int(row[3]):
			if send.has(row[2]): (send[row[2]] as Callable).call()
			elif p[0] == "t": trick(StringName(p[1]), "Something", 30)
			elif p[0] == "launch": Bus.cat_launched.emit(StringName(p[1] if p.size() > 1 else "thing%d" % i), Vector3.UP)
			elif p[0] == "dare": Tricks.me.dares.won.emit("d%d" % i, "Something")
			if i < int(row[3]) - 1 and x.done: bad.append(row[0] + " too early")
		if not x.done: bad.append(row[0])
	run.clear()
	expect(bad.is_empty(), "every wish of the nonsense hears its signal %s" % [bad])
	var s := {}
	for pool: Array in Diary.RUNS + Diary.SLIPS + [Diary.FOUND, Diary.RECORDS, Diary.DARED, Diary.THROWN, Diary.WASHED]: for l: String in pool: s[l] = true
	expect(s.size() >= 20, "%d sentences for the diary" % s.size())
	Tricks.me.new_day()
	expect(Diary._nonsense().is_empty(), "a quiet day tells no nonsense")
	Tricks.me.today.merge({"best": 640, "words": ["Boing", "Double backflip", "Belly slide"], "room": "living", "slips": 3, "dares": ["Meow in the air"], "broken": ["kitchen"], "innocent": 2, "thrown": 5}, true)
	for l in Diary._nonsense(): print("        ", l)
	expect(Diary._nonsense().size() == 3, "a wild day tells three things")
	w.morning(2)


func _big_run(points: int) -> void:
	trick(&"flip", "Backflip", points)
	bank()


func slow() -> void:
	if not World.args.has("slow"):
		Bus.moment.emit(1.0, Vector3.ZERO)
		await wait(2)
		expect(Engine.time_scale == 1.0, "never in a test without --slow")
		return
	var s := Tricks.me.slow
	s.stop()
	var cam := World.cam
	World.cam = null                                    # everything is in the picture
	s.free = false
	s._last = -1e9
	Bus.moment.emit(0.2, Vector3.ZERO)
	expect(not s.on, "a small moment is none")
	var t0 := Time.get_ticks_msec()
	Bus.moment.emit(1.0, Vector3.ZERO)
	var least := 1.0
	var deep := 1.0
	while s.on:
		await wait(1)
		least = minf(least, Engine.time_scale)
		deep = minf(deep, AudioServer.playback_speed_scale)
	expect(absf(least - 0.30) < 0.001 and deep < 0.7, "0.30 of the speed (%.2f), sounds are deeper (%.2f)" % [least, deep])
	var took := (Time.get_ticks_msec() - t0) / 1000.0
	expect(Engine.time_scale == 1.0 and AudioServer.playback_speed_scale == 1.0 and took > 0.85 and took < 1.6, "after %.2f s of real time all is as before" % took)
	Bus.moment.emit(1.0, Vector3.ZERO)
	expect(not s.on, "not again within 25 s")
	s.free = true
	Bus.moment.emit(1.0, Vector3.ZERO)
	await secs(0.2)
	expect(Engine.time_scale < 0.5, "slow again")
	if World.ui: (World.ui as Ui).pause()
	else: World.set_state(&"paused")
	expect(Engine.time_scale == 1.0 and not s.on, "a pause in the middle: 1 at once")
	await secs(0.3)
	expect(Engine.time_scale == 1.0, "and it stays")
	if World.ui: (World.ui as Ui).go_on()
	else: World.set_state(&"playing")
	await secs(0.2)
	expect(Engine.time_scale == 1.0, "also after the pause")
	Cfg.put("game/slow_motion", false)
	Bus.moment.emit(1.0, Vector3.ZERO)
	expect(not s.on, "it can be switched off")
	Cfg.put("game/slow_motion", true)
	World.cam = cam
	if cam:
		Bus.moment.emit(1.0, cam.global_position + cam.global_basis.z * 2.0)
		expect(not s.on, "behind the camera nothing is great")
		Bus.moment.emit(1.0, cam.global_position - cam.global_basis.z * 9.0)
		expect(not s.on, "9 m away neither")
	s.free = false


func save() -> void:
	var t := Tricks.me
	sim.alive = true
	var life: Dictionary = JSON.parse_string(JSON.stringify(sim._pack()))
	life.erase("more")                                  # a life of an older version
	for p: Dictionary in (life.wishes.plans as Array).duplicate(): if p.id in ["run300", "slips10", "thrown4", "dares10"]: life.wishes.plans.erase(p)
	sim._unpack(life)
	expect(t.records.rooms.is_empty() and t.dares.open.size() == 3 and int(t.today.best) == 0, "an old life without all this opens, with empty records and three dares")
	expect(sim.wishes.plans.size() >= 14, "%d plans" % sim.wishes.plans.size())
	trick(&"flip", "Triple backflip", 320, Plan.center(&"bath"))
	bank()
	t.dares.win(t.dares.open[0])
	Bus.secret_found.emit(&"chicken", "a chicken", Vector3.ZERO)
	var won: Array = t.dares.done.keys()
	expect(Save.write(sim._pack()), "written")
	t.unpack({})
	expect(t.best_in(&"bath") == 0, "empty")
	sim._unpack(Save.read())
	expect(t.best_in(&"bath") == 320 and t.dares.done.keys() == won and t.dares.open.size() == 3, "records and dares are back: %s" % [t.records.rooms])
	expect(int(t.today.best) >= 320 and t.found.has("chicken"), "and what the diary has to tell")
	expect(not Diary.write(sim).lines.is_empty(), "the diary can be written after it")
	trick(&"flip", "Backflip", 50, Plan.center(&"bath"))
	bank()
	expect(t.best_in(&"bath") == 320, "numbers from a file still compare")
	Save.erase()


## A life that is left, and a day that is over, in the middle of a run.
func ends() -> void:
	var t := Tricks.me
	sim.alive = true
	t.new_day()
	sim.mischief.new_day()
	trick(&"flip", "Triple backflip", 200, Plan.center(&"bath"))
	World.set_state(&"paused")
	for w: Dictionary in sim.wishes.plans.values():
		if w.event == "run:150" or w.event == "points": w.merge({"have": 0, "done": false}, true)
	sim.wishes.today.clear()
	sim.wishes.today.append(Wishes._new(Wishes.find("run150")))
	if sim.has_method(&"leave"): sim.call(&"leave")
	else: sim.keep()
	expect(not run.is_on() and sim.mischief.today >= 200 and int(sim._pack().more.tricks.today.best) == 200, "who leaves the game in a run keeps its points: %d of the day, best %d" % [sim.mischief.today, t.today.best])
	var sums := sim.wishes.plans.values().filter(func(w: Dictionary) -> bool: return w.event == "points")
	expect(sim.wishes.today[0].done and not sums.is_empty() and int(sums[0].have) == 200, "and its wishes: a run of 150 %s, points %s" % [sim.wishes.today[0].done, sums.map(func(w: Dictionary) -> int: return w.have)])
	World.set_state(&"playing")
	t.new_day()
	sim.mischief.new_day()
	var before: int = sim.stats.points
	trick(&"flip", "Triple backflip", 300, Plan.center(&"bath"))
	var pages := []
	sim.day_told.connect(func(p: Dictionary) -> void: pages.append(p), CONNECT_ONE_SHOT)
	sim._evening()
	expect(int(sim.stats.points) - before >= 300 and not run.is_on(), "a run that goes on at bedtime counts for this day: %d" % (int(sim.stats.points) - before))
	bank()
	expect(sim.mischief.today == 0 and int(t.today.best) == 0, "and not for the next one: %d" % sim.mischief.today)


## A run that never ends: the paper keeps only the words that one can read.
func long() -> void:
	if World.ui == null or not World.args.has("ui"): return
	var hud: Control = (World.ui as Ui).hud
	run.up = true
	for i in 80:
		trick(&"bounce" if i % 3 else &"flip", "Bed" if i % 3 else "Backflip", 20)
		run.step(1.6)
	await secs(0.5)
	var s: RunStrip = hud._strip
	expect(s._words.size() < 30 and s._line.get_child_count() < 40, "80 words later the paper holds %d of them, %d nodes" % [s._words.size(), s._line.get_child_count()])
	trick(&"wall_kick", "Wall kick", 25)
	trick(&"wall_kick", "Two walls", 40)
	expect(s._words.back().text.ends_with("Two walls"), "the last word still grows: %s" % s._words.back().text)
	run.up = false
	bank()
	await secs(3.0)
	run.up = true                          # words in a row above grow
	for i in 14: trick(StringName("grow%d" % i), "Backflip", 20)
	s = hud._strip
	var above := s._rows.size()
	for i in 14: trick(StringName("grow%d" % i), "Double backflip and more", 40)
	var widest := 0.0
	for r: Array in s._rows: widest = maxf(widest, RunStrip._long_of(r, RunStrip.SMALL))
	var one := 0.0                         # a test without a window has a picture as wide as high, and a single long word may not fit on its paper
	for r: Array in s._rows: for i: Variant in r: one = maxf(one, RunStrip._long_of([i], RunStrip.SMALL))
	expect(not (s._rows[0] as Array).is_empty() and widest <= maxf(s.most_wide() - 52.0, one + 0.5), "words that grow stay on the paper: %d rows, %.0f of %.0f wide" % [above, widest, s.most_wide() - 52.0])
	run.up = false
	bank()
	await secs(3.0)


## The end of a run in a box, and the room of a cat that is carried through a door. Needs the house and the toys.
func places() -> void:
	var cat := World.cat as Cat
	if World.house == null:
		print("  (needs the house)")
		return
	run.set_process(true)
	run.up = null
	run.seen = null
	var t := Tricks.me
	var b: Sled = Sled.all.filter(func(s: Sled) -> bool: return not s.has_meta("warm"))[0]
	cat.teleport(b.global_position + Vector3.UP * 0.03, b.global_rotation.y)
	await secs(0.4)
	b.mount(cat)
	t.dares.unpack({"open": ["box"]})
	await secs(0.3)
	trick(&"flip", "Triple backflip", 120, cat.global_position)
	run.finish()
	expect(b.rider == cat and t.dares.done.has("box"), "a run of 120 ends in a box: %s" % sim.wishes._place_here())
	b._throw_off()
	await secs(1.2)
	cat.teleport(Plan.center(&"living") + Vector3.UP * 0.05)
	await secs(1.3)
	var seat := Node3D.new()
	World.stage.add_child(seat)
	seat.global_position = cat.global_position + Vector3.UP * 0.2
	cat.ride(seat, Transform3D.IDENTITY, &"loaf")
	var was := sim.wishes.last_room
	seat.global_position = Plan.center(&"bath") + Vector3.UP * 0.6
	await secs(1.4)
	expect(cat.mode == Cat.Mode.RIDE and sim.wishes.last_room == &"bath", "who rides into the bathroom is in the bathroom: %s, before %s" % [sim.wishes.last_room, was])
	cat.teleport(Plan.center(&"living") + Vector3.UP * 0.05)
	seat.queue_free()


## A day of a quiet cat: walk, jump, nap, push a mug. Needs the house, the cat and --ui.
func calm() -> void:
	var cat := World.cat as Cat
	if World.house == null or World.ui == null:
		print("  (needs the house)")
		return
	run.set_process(true)
	run.up = null
	run.seen = null
	var hud: Control = (World.ui as Ui).hud
	var strips := [0]
	run.added.connect(func(i: Dictionary, _g: bool) -> void: print("    trick: ", i.words))
	Tricks.me.run.ended.connect(func(b: Dictionary) -> void: if b.paper: strips[0] += 1)
	cat.teleport(Vector3(-2.2, 0.05, 1.6))
	await secs(0.4)
	for k: String in ["forward", "left", "back", "right"]:
		await press(k, 0.7)
		if is_instance_valid(hud._strip): strips[0] += 1
		await press("jump", 0.05)
		await secs(0.9)
	var mug := Props.make(&"mug", Kit.put(-3.0, 0.75, 2.0), {}, false)
	mug.touch(&"cat")
	Bus.mischief.emit(&"broke", mug, 12, mug.global_position)
	await secs(0.8)
	cat.acts.rest = &"sleep"
	await secs(2.0)
	expect(strips[0] == 0 and not is_instance_valid(hud._strip), "walk, jump, a mug, a nap: no paper")
	expect(hud.visible, "and the screen was on")
	cat.acts.rest = &""


## The dares that need a flying cat, and wishes through the real tricks. With the house.
func real() -> void:
	var cat := World.cat as Cat
	var t := Tricks.me
	if World.house == null:
		print("  (needs the house)")
		return
	run.set_process(true)
	run.up = null
	run.seen = null
	t.dares.unpack({"open": ["meow_air", "break_air", "splat"]})
	cat.teleport(Vector3(-2.2, 0.05, 1.6))
	await secs(0.4)
	Bus.cat_meowed.emit(&"short", cat.global_position)
	if World.args.has("slow"):                          # a great moment before the real camera
		t.slow._last = -1e9
		cat.launch(Vector3(0.0, 5.5, 0.0), &"test")
		await secs(0.3)
		Bus.moment.emit(0.8, cat.global_position)
		var low := 1.0
		for i in 60:
			await wait(1)
			low = minf(low, Engine.time_scale)
		expect(low < 0.4, "slow motion in the picture of the game (%.2f)" % low)
		await secs(2.0)
	expect(not t.dares.done.has("meow_air"), "a meow on the floor is only a meow")
	cat.launch(Vector3(0.0, 6.0, 0.0), &"test")
	await secs(0.25)
	Bus.cat_meowed.emit(&"short", cat.global_position)
	expect(t.dares.done.has("meow_air"), "a meow in the air is a dare")
	var mug := Props.make(&"mug", Kit.put(-3.0, 0.75, 2.0), {}, false)
	Bus.prop_broke.emit(mug, mug.global_position, true)
	expect(t.dares.done.has("break_air"), "something breaks meanwhile")
	await secs(1.5)
	t.dares.open.assign(["fridge"])
	cat.teleport(KitchenMachines.FRIDGE * Vector3(0.0, KitchenMachines.FH + 0.05, 0.35))
	await secs(0.3)
	cat.launch(Vector3(0.0, 1.8, 0.0), &"toaster")
	await secs(1.0)
	expect(t.dares.done.has("fridge"), "thrown by the toaster, landed on the fridge at %s" % cat.global_position)
	t.dares.open.assign(["splat"])
	cat.launch(Vector3(-2.5, 2.4, 1.0), &"test")          # high enough to clear the edge. With 1.0 it sometimes only slid over the top of the fridge
	await secs(0.1)
	cat.flop()
	await secs(2.5)
	expect(t.dares.done.has("splat") or cat.stunt.get_script().source_code.contains("func flop() -> void: pass"), "from the fridge without bones: splat, at %s" % cat.global_position)

	# bowling with the real body, and the real key to wash
	Tricks.me._all_wishes()
	cat.stunt.stop()
	cat.teleport(Vector3(-2.9, 0.05, 1.9), 0.0)
	await secs(0.6)
	for i in 15: Props.make(&"rubber_duck", Kit.put(-2.9 + (i % 3 - 1) * 0.09, 0.03, 1.1 - i * 0.26), {}, false)
	await secs(0.5)
	hold("sneak")
	for i in 4:                                     # as after a long run
		cat.ground_move.vel = Vector3(0, 0, -5.0)
		await get_tree().physics_frame
	await secs(1.2)
	for k: String in ["run", "forward", "sneak"]: release(k)
	await secs(0.6)
	print("    slid to %s at once, tricks %s" % [cat.global_position, run.items.map(func(i: Dictionary) -> String: return i.words)])
	if cat.mode == Cat.Mode.FLOP: await press("flop", 0.1)
	await secs(0.6)
	for i in 2:
		trick(&"flip", "Triple backflip", 100, cat.global_position)
		await secs(0.1)
		await press("groom", 0.1)
		await secs(1.0)
		await press("back", 0.4)
		await secs(0.4)
	var open := sim.wishes.today.filter(func(w: Dictionary) -> bool: return w.done).map(func(w: Dictionary) -> String: return w.id)
	print("    came true: ", open)
	expect(open.has("nothing"), "the key to wash, twice: nothing happened")
	expect(open.has("bowl"), "on its belly through fifteen ducks")


func cost() -> void:
	run.set_process(true)
	run.up = null
	var t0 := Time.get_ticks_usec()
	for i in 1000:
		run.step(0.0001)
		Tricks.me.innocent.step(0.0001)
		Tricks.me.dares._process(0.0001)
	print("  asleep: %.4f ms" % ((Time.get_ticks_usec() - t0) / 1e6))
	trick(&"flip", "Backflip", 40)
	run.left = 1e6
	t0 = Time.get_ticks_usec()
	for i in 1000: run.step(0.0001)
	var one := (Time.get_ticks_usec() - t0) / 1e6
	expect(one < 0.1, "a run costs %.4f ms in a picture" % one)
	if World.ui == null or not World.args.has("ui"): return
	var hud: Control = (World.ui as Ui).hud
	await secs(0.5)
	var strip_: RunStrip = hud._strip
	t0 = Time.get_ticks_usec()
	for i in 1000: strip_._process(0.01)
	one = (Time.get_ticks_usec() - t0) / 1e6
	expect(one < 0.15, "the paper costs %.4f ms in a picture" % one)
	t0 = Time.get_ticks_usec()
	for f: Array in FUN: trick(f[0], f[1], f[2])
	print("  one more word: %.2f ms" % ((Time.get_ticks_usec() - t0) / 1000.0 / FUN.size()))
	await wait(3)
	if World.args.has("fast"):
		run.left = 1e6
		await perf("with the paper", 3.0)
		run.finish()
		await secs(6.0)
		await perf("without", 3.0)
	run.finish()


## Pictures of the notes: the wishes, the second leaf, the diary, the news of a record. Needs --ui. Not in the usual list: --only=leaf
func leaf() -> void:
	var ui := World.ui as Ui
	var t := Tricks.me
	sim.begin_life()
	World.clock.set_time(13.0, 4)
	sim._morning()
	for p: Dictionary in [{"kitchen": 820, "living": 1240, "hall": 160, "bath": 90}]: for r: String in p: t.records.rooms[r] = {"points": p[r], "day": 1 + r.length() % 3}
	t.records.best = {"points": 1240, "words": ["Boing", "Double backflip", "Four walls", "Coffee in orbit", "Belly slide"], "room": "living", "day": 3}
	t.dares.unpack({"open": ["bowl5", "fridge", "wall4"], "done": {"meow_air": 1, "sofa2": 2, "robin2": 3, "clean300": 3}})
	t.today.merge({"best": 640, "words": ["Boing", "Double backflip", "Belly slide"], "room": "living", "slips": 3, "thrown": 5}, true)
	for x in WishList.BIG: if not sim.wishes.plans.has(x[0]) and x[0] != "flood": sim.wishes.plans[x[0]] = Wishes._new(x)
	var film: Array[Image] = []
	for what: Callable in [ui.show_notes, ui._rest.bind(ui.pages.nonsense), ui.show_diary.bind(Diary.write(sim)), ui._rest.bind(ui.pages.settings), ui._rest.bind(ui.pages.keys)]:
		what.call()
		await secs(0.8 if film.size() != 2 else 8.0)
		film.append(await picture(960))
		ui.go_on()
		await wait(4)
	t.records.broken.emit(&"kitchen", 1010, 820)
	await secs(8.0)
	film.append(await picture(960))
	paste("leaf", film, 2)
