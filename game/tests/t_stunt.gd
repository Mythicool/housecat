extends CatBench
## The cat without dignity: turning over, going limp, trampolines, wall kicks, belly slide, camera, riding.
## In the gym:    TAG=g1 bash tools/gd.sh 300 --resolution 640x360 -- --auto=t_stunt --mods=core,cat
## In the house:  the same with --mods=core,gen,house,props,cat
## part:  --only=flip,flop,pop,speed,bounce,walls,slide,camera,ride,random,cost       other random keys: --seed=7

const GYM_PARTS := ["flip", "flop", "pop", "speed", "bounce", "walls", "slide", "camera", "ride", "random", "cost"]

var cat: Cat
var bot: CatBot
var home := Vector3.ZERO         ## a free place on a wooden floor
var tricks: Array = []           ## [id, words, points]
var thrown: Array[StringName] = []
var in_gym := false


func go() -> void:
	cat = World.cat as Cat
	bot = CatBot.new(self)
	World.set_state(&"playing")
	in_gym = World.stage.get_node_or_null("House") == null and not World.arg("mods").contains("house")
	if in_gym: World.stage.add_child(GymRoom.new())
	else: home = Vector3(-2.2, 0.02, 1.6)
	Bus.trick.connect(func(id: StringName, words: String, points: int, _p: Vector3) -> void: tricks.append([id, words, points]))
	Bus.cat_launched.connect(func(by: StringName, _v: Vector3) -> void: thrown.append(by))
	await secs(0.3)
	var only := World.arg("only").split(",", false)
	for part: String in GYM_PARTS:
		if not has_method("_test_" + part) or not only.is_empty() and not only.has(part): continue
		print("-- ", part)
		await stand()
		await call("_test_" + part)
		bot.let_go_all()


## Back on its paws at a place, nothing is pressed.
func stand(at := Vector3.INF, yaw := 0.0) -> void:
	bot.let_go_all()
	cat.teleport(home if at == Vector3.INF else at, yaw)
	await bot.ticks(12)
	tricks.clear()
	thrown.clear()


func on_paws(seconds := 2.0) -> bool:
	return await bot.until(func() -> bool: return cat.mode == Cat.Mode.GROUND, seconds)


func count(id: StringName) -> int:
	return tricks.filter(func(t: Array) -> bool: return t[0] == id).size()


# --- turning over ---

func _test_flip() -> void:
	var s := cat.stunt.spin
	s._begin(Vector3.RIGHT, &"flip")
	s._turn(deg_to_rad(180.0))
	s._turn(deg_to_rad(179.0))
	expect(tricks.is_empty(), "359 degrees are nothing")
	s._turn(deg_to_rad(1.01))
	expect(tricks.size() == 1 and tricks[0][1] == "Backflip" and tricks[0][2] == 40, "360 degrees are one trick: %s" % [tricks])
	s.reset()
	for row: Array in [[["back"], &"flip", "Backflip"], [["forward"], &"flip", "Front flip"], [["left"], &"roll", "Barrel roll"], [["right", "forward"], &"corkscrew", "Corkscrew"]]:
		await stand()
		await press("jump", 0.12)
		for k: String in row[0]: hold(k)
		hold("stalk")
		await on_paws()
		var up := rad_to_deg(s.off())
		expect(tricks.size() == 1 and tricks[0][0] == row[1] and tricks[0][1] == row[2], "one hop is enough for a %s: %s, %.0f degrees off" % [row[2], tricks, up])
	await stand()
	var p := cat.global_position
	await press("jump", 0.12)
	hold("stalk")
	hold("back")
	await on_paws()
	expect(Vector2(cat.global_position.x - p.x, cat.global_position.z - p.z).length() < 0.05, "the stick does not steer the hop while it turns the cat (%.2f m)" % cat.global_position.distance_to(p))
	expect(not cat.stalking, "the key that turned the cat does not make it stalk after the landing")
	for fps: int in [30, 60, 144]:
		Engine.max_fps = fps
		await stand()
		cat.launch(Vector3(0, 7.0, 0), &"test")
		await bot.ticks(2)
		hold("stalk")
		var sum := 0.0
		var first := 0
		for i in 200:
			await get_tree().physics_frame
			if s.on: sum += s.pace / 60.0
			if first == 0 and sum > 0.05: first = i
			if i > 25 and cat.air_left < 0.2: release("stalk")
			if cat.mode == Cat.Mode.GROUND: break
		expect(count(&"flip") == int(sum / TAU) and first <= 5, "%d pictures per second: %.0f degrees are %d flips, it starts after %d ticks" % [fps, rad_to_deg(sum), count(&"flip"), first])
		expect(cat.mode == Cat.Mode.GROUND and s.off() < 0.05, "it rights itself in time")
	Engine.max_fps = 0
