extends Bench
## --auto=t_fix06 --mods=core,sim --life=fix06

func go() -> void:
	if not expect(World.is_test and Save.file == "user://life_test_fix06.json", "private test life"): return
	var sim := World.sim as Sim
	var score := sim.mischief
	World.set_state(&"playing")
	sim.begin_life()
	sim.wake_up()
	var stickers := []
	score.scored.connect(func(_words: String, points: int, kind: StringName, _tags: Array) -> void:
		stickers.append([kind, points]))

	# Props._hit reports both events for the same object in this order.
	var mug := Prop.new()
	mug.kind = &"mug"
	mug.title = "Mug"
	mug.freeze = true
	mug.slow_push = true
	add_child(mug)
	Bus.mischief.emit(&"fell", mug, 6, Vector3.ZERO)
	Bus.mischief.emit(&"broke", mug, 12, Vector3.ZERO)
	expect(sim.wishes.done.get("pushslow") == 1 and sim.wishes.done.get("mug") == 1, "both day-one wishes complete immediately")
	score._process(Mischief.GATHER * 0.5)
	sim._process(Mischief.GATHER * 0.5)
	expect(stickers.is_empty() and Save.read().get("stats", {}).get("wishes") == 0, "no early sticker or partial wish save")
	score._process(Mischief.GATHER * 0.6)
	sim._process(Mischief.GATHER * 0.6)
	var points := score.today
	expect(stickers == [[&"broke", points]] and points == 60, "one combined sticker worth 60 points, got %s" % [stickers])
	expect(score.count == 1 and score.chain == 1 and score.longest == 1, "one object and one chain step")

	var saved := Save.read()
	expect(saved.get("today") == points and saved.get("count") == 1 and saved.get("longest") == 1, "the wish save includes the final score and chain record")
	expect(saved.get("stats", {}).get("wishes") == 2, "both wishes were saved")
	score.new_day()
	sim.stats.wishes = 0
	sim.wishes.today.clear()
	sim.wishes.done.clear()
	sim.alive = false
	sim.wake_up()
	expect(score.today == points and score.count == 1 and score.longest == 1, "restored the combined score and chain record")
	expect(sim.stats.wishes == 2 and sim.wishes.done.get("pushslow") == 1 and sim.wishes.done.get("mug") == 1, "restored both wishes exactly once")
	expect(sim.wishes.today.size() == 5 and sim.wishes.left().size() == 3 and stickers.size() == 1, "three wishes left and no replayed sticker")
