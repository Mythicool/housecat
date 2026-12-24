extends Bench
## The judge: runs of tricks, their paper, innocence, slow motion, records, dares, wishes. The signals are sent by the test, so no house is needed:
##   TAG=g3 bash tools/gd.sh 60 --resolution 320x180 -- --auto=t_run --mods=core,sim,goat,ui --ui --only=points,repeat,grace,crime

const PARTS := ["points", "repeat", "grace", "crime"]
var run: TrickRun
var sim: Sim
var bills: Array = []


func go() -> void:
	sim = World.sim as Sim
	run = Tricks.me.run
	run.ended.connect(func(b: Dictionary) -> void: bills.append(b))
	World.set_state(&"playing")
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
