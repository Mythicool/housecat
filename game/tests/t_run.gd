extends Bench
## The judge: runs of tricks, their paper, innocence, slow motion, records, dares, wishes. The signals are sent by the test, so no house is needed:
##   TAG=g3 bash tools/gd.sh 60 --resolution 320x180 -- --auto=t_run --mods=core,sim,goat,ui --ui --only=points,repeat,grace,crime

const PARTS := ["points", "repeat", "grace", "crime", "washing", "strip"]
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
	for part: String in PARTS:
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
	expect(bank() == 190, "three kinds: 95 x 2 = 190 (%d)" % bills.back().points)
	trick(&"flip", "Backflip", 40)
	run.seen = 1
	expect(bank() == 60, "Robin sees it: 60 (%d)" % bills.back().points)
	trick(&"flip", "Backflip", 40)
	run.seen = 2
	expect(bank() == 80, "eye contact: 80 (%d)" % bills.back().points)
	trick(&"flip", "Backflip", 40)
	run.zoomed = true
	run.seen = 1
	expect(bank() == 90, "zoomies and Robin: 40 x 1.5 x 1.5 = 90 (%d)" % bills.back().points)
	run.seen = 0
	for i in 40: trick(StringName("t%d" % i), "Thing", 10)
	expect(bank() == 4800, "forty kinds: 400 x 12, not more (%d)" % bills.back().points)
	World.set_state(&"paused")
	trick(&"flip", "Backflip", 40)
	expect(not run.is_on(), "nothing begins in a pause")
	World.set_state(&"playing")


func repeat() -> void:
	for i in 6:
		trick(&"bounce", "Boing", 100)
		run.step(0.5)
	# 100 + 70 + 50 + 35 + 20 + 20 = 295, five repeated ones: x 1.5
	expect(run.sum == 295.0 and bank() == 443, "six times the same: 295 x 1.5 = 443 (%d)" % bills.back().points)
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
	expect(run.items.size() == 2 and bank() == 90, "too late, it is a second one: (40 + 42) x 1.1 = 90 (%d)" % bills.back().points)
	trick(&"flip", "Backflip", 40)
	run.step(0.4)
	trick(&"flip", "Backflip", 40)
	run.step(0.4)
	trick(&"flip", "Double backflip", 60)
	expect(run.items.size() == 2 and roundi(run.sum) == 110, "growing keeps the share of the first: 40 + 28 + 42 = 110 (%.1f)" % run.sum)
	bank()
	# the example of the header
	trick(&"flip", "Backflip", 40)
	run.step(0.4)
	trick(&"wall_kick", "Wall kick", 25)
	run.step(1.6)
	trick(&"flip", "Backflip", 40)
	run.crime({"kind": &"broke", "thing": "vase", "words": "vase", "points": 12, "pos": Vector3.ZERO, "many": 1})
	expect(bank() == 195, "the example: 195 (%d)" % bills.back().points)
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
	expect(bank() == 60, "one more kind: 40 x 1.5 = 60 (%d)" % bills.back().points)
	expect(sim.mischief.today == day + paid + 60, "nothing is paid twice")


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
