extends CatBench
## The cat in the real house: a bot walks through every room and door with keys and mouse, then presses wild keys for a while.
## run:   TAG=gym bash tools/gd.sh 300 --resolution 960x540 -- --auto=t_cat_house --mods=core,gen,house,cat --standin      longer: --wild=120

## place, and what lies on the way
const WAY := [[-2.2, 1.6, "living room"], [-3.6, 0.0, ""], [-3.6, -2.6, "kitchen"], [-2.5, -3.88, ""], [-0.75, -3.88, "utility room, through a door"], [-1.3, -3.0, ""],
	[-0.8, -1.75, "hall, past a door that is almost shut"], [1.72, -1.7, ""], [1.62, -3.4, "bath, through a door"], [1.72, -1.6, "hall"], [2.3, -1.72, ""], [3.9, -1.9, "office, through a door"], [2.2, -1.72, "hall"],
	[1.4, -0.2, "entry"], [1.5, 0.62, ""], [3.4, 0.62, "bedroom, through a door"], [1.5, 0.62, "entry"], [1.4, 1.9, ""], [-0.6, 1.9, "living room"]]


func go() -> void:
	var cat: Cat = World.cat
	var bot := CatBot.new(self)
	var watch := CatWatch.new()
	watch.home = AABB(Vector3(-6.77, -0.05, -5.17), Vector3(13.54, 2.6, 10.34))       # up to the glass, the cat may sit in a window
	add_child(watch)
	await bot.ticks(30)
	fast(World.arg("slow") == "")
	watch.on = true
	for w: Array in WAY:
		var to := Vector3(w[0], 0, w[1])
		var ok := await bot.go(to, 0.12, false, 8.0)
		if w[2] != "" or not ok: expect(ok, "%s: %s, wanted %s" % [w[2] if w[2] != "" else "on the way", CatWatch.v(cat.global_position), CatWatch.v(to)])
		if not ok: cat.teleport(to, cat.yaw)
	var r := RandomNumberGenerator.new()
	r.seed = int(World.arg("seed", "5"))
	var seconds := int(World.arg("wild", "40"))
	var still := 0
	var worst := 0
	var rooms := {}
	var last := cat.global_position
	for i in seconds * 2:
		var k: String = ["forward", "forward", "forward", "back", "left", "right"][r.randi() % 6]
		hold(k)
		if r.randf() < 0.45: hold("run")
		if r.randf() < 0.3: press("jump", 0.05)
		mouse(Vector2(r.randf_range(-500, 500), r.randf_range(-60, 60)))
		await bot.ticks(30)
		bot.let_go_all()
		still = still + 1 if cat.global_position.distance_to(last) < 0.02 else 0
		worst = maxi(worst, still)
		last = cat.global_position
		rooms[Plan.room_at(cat.global_position)] = true
	expect(worst < 8, "%d seconds of wild keys in %d rooms, never stuck (at most %.1f s in one place)" % [seconds, rooms.size(), worst * 0.5])
	await bot.ticks(60)
	expect(cat.mode == Cat.Mode.GROUND, "the cat stands at %s" % CatWatch.v(cat.global_position))
	watch.on = false
	await watch.check_ways(self, int(World.arg("places", "600")), int(World.arg("seed", "5")))
	watch.report(self)
