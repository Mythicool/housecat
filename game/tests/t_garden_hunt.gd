extends Bench
## Use the real camera, snow, CatActs, CatLeap and CatPaw. --proof adds a mouse portrait and the player's view.
const P := GardenHunt.Phase
const HOME := Vector3(-3.6, 0.02, 3.4)
var cat: Cat
var hunt: GardenHunt
var scored: Array[String] = []
var thoughts: Array[String] = []
var landings := 0
var strikes := 0


func go() -> void:
	cat = World.cat as Cat
	hunt = World.stage.get_node_or_null(^"GardenHunt") as GardenHunt
	if not expect(cat and hunt and Porch.now and World.cam, "the hunt boots with the cat and the porch"): return
	World.set_state(&"playing")
	World.clock.hour = 11.0
	Bus.trick.connect(func(id: StringName, words: String, _points: int, _at: Vector3) -> void:
		if id == &"field_mouse": scored.append(words))
	Bus.cat_did.connect(func(verb: StringName, _what: Node) -> void:
		if verb == &"pounce_hit": landings += 1)
	Bus.thought.connect(func(words: String, _duration: float) -> void: thoughts.append(words))
	(cat.get_node(^"Paw") as CatPaw).swatted.connect(func(_what: Node, _at: Vector3) -> void: strikes += 1)
	cat.teleport(HOME)
	await secs(0.4)
	expect(not hunt.active and hunt.mouse == null, "no mouse geometry or activity before the first visit")
	await visit(2.38)
	if not expect(hunt.active and hunt.mouse and hunt.mouse.is_visible_in_tree(), "the mouse is visible on the snow"): return
	expect(cat.mode == Cat.Mode.GROUND and cat.floor_surf == &"snow", "the cat stands on real garden snow")
	expect(hunt.mouse.global_position.distance_to(at(0)) < 0.01, "mouse feet follow the visible snow")
	expect(cat.attention == hunt.mouse and not thoughts.is_empty(), "Smokey notices the mouse and hints at the controls")
	if World.args.has("proof"):
		await portrait()
		await leave()
		await visit(2.38)
	await pounce()
	await leave()
	await swat()
	await leave()
	await rush()
	await leave()
	await miss()
	await leave()
	expect(scored == ["Mouse pounce", "Velvet paws"], "one trick per catch, no reward for misses or releases")


func at(offset: float) -> Vector3:
	var p := GardenHunt.FIRST + Vector2.DOWN * offset
	return Vector3(p.x, World.house.garden.snow_level(p.x, p.y), p.y)


func visit(gap: float, yaw := 0.0) -> void:
	cat.teleport(at(gap) + Vector3.UP * 0.025, yaw)
	await secs(0.43)


func leave() -> void:
	cat.teleport(HOME)
	await secs(0.32)
	expect(not hunt.active and not hunt.visible and cat.attention != hunt.mouse, "indoors again, no lingering gaze or hunt")


func until(condition: Callable, seconds: float) -> bool:
	for tick in ceili(Engine.physics_ticks_per_second * seconds):
		if condition.call(): return true
		await get_tree().physics_frame
	return condition.call()


func pounce() -> void:
	hold("stalk")
	hold("forward")
	await secs(0.50)
	release("forward")
	await secs(0.73)
	expect(cat.stalking and cat.wiggle > 0.9 and cat.global_position.z < at(2.28).z and hunt.phase == P.LISTEN, "a stalk advances quietly and charges a pounce")
	expect("Now! Let go." in thoughts, "a reachable mouse gets a release cue")
	if World.args.has("proof"): await snap("garden_hunt_stalk", 1280)
	release("stalk")
	await until(func() -> bool: return landings > 0, 1.2)
	print("  Pounce landed at ", cat.global_position, " mouse ", hunt.mouse.global_position, " phase ", hunt.phase)
	expect(landings == 1 and hunt.phase == P.CAUGHT and hunt.catches == 1, "releasing stalk lands a real pounce and catches the mouse")
	await secs(0.35)
	if World.args.has("proof"):
		var p := hunt.mouse.global_position
		look(p + Vector3(0.50, 0.19, -0.51), p + Vector3(0, 0.13, 0.085), 39.0)
		await wait(4)
		await snap("garden_hunt_catch", 1280)
		game_view()
	await press("paw", 0.07)
	await secs(0.25)
	expect(strikes == 1 and hunt.phase == P.RELEASED and hunt.catches == 1, "tapping the paw releases the mouse without a second catch")
	await replay()


func replay() -> void:
	if not expect(await until(func() -> bool: return hunt.phase == P.HIDDEN, 3.8), "mouse reached cover"): return
	var hole := hunt.mouse.global_position
	expect(not hunt.mouse.visible, "the mouse disappears into the tunnel")
	if World.args.has("proof"):
		look(hole + Vector3(0.48, 0.37, 0.78), hole + Vector3.UP * 0.09, 48.0)
		await wait(4)
		await snap("garden_hunt_cover")
		game_view()
	expect(await until(func() -> bool: return hunt.phase == P.FORAGE, 4.3), "another outing starts without a time skip")
	var start := hunt.mouse.global_position
	expect(hunt.mouse.visible and start.distance_to(hole) > 0.8 and start.distance_to(cat.global_position) > 2.0, "it emerges at a different hole away from the cat")
	await secs(0.6)
	expect(hunt.mouse.global_position.distance_to(start) > 0.20, "it scurries back out to forage")


func swat() -> void:
	await visit(0.53)
	hold("sneak")
	hold("forward")
	await secs(0.52)
	release("forward")
	await secs(0.2)
	expect(cat.sneaking and hunt.phase == P.LISTEN, "creeping within paw range does not frighten it")
	var before := strikes
	await press("paw", 0.06)
	await secs(0.32)
	release("sneak")
	print("  Paw at ", cat.global_position, " mouse ", hunt.mouse.global_position, " phase ", hunt.phase)
	expect(strikes == before + 1 and hunt.phase == P.CAUGHT and hunt.catches == 2, "a real close swat catches it")
	expect(await until(func() -> bool: return hunt.phase == P.RELEASED, 1.9), "it wriggles free by itself if the cat waits")


func rush() -> void:
	await visit(2.52)
	var before := hunt.escapes
	hold("run")
	hold("forward")
	var bolted := await until(func() -> bool: return hunt.phase == P.FLEE, 0.7)
	release("forward")
	release("run")
	expect(bolted, "running startles it from farther away")
	expect(await until(func() -> bool: return hunt.phase == P.HIDDEN, 3.6) and hunt.escapes == before + 1, "a rush ends in escape and no catch")


func miss() -> void:
	await visit(2.26, 0.45)
	var before := landings
	hold("stalk")
	await secs(1.14)
	release("stalk")
	await until(func() -> bool: return landings > before, 1.2)
	await secs(0.1)
	expect(landings == before + 1 and hunt.phase == P.FLEE and hunt.catches == 2, "a pounce that lands wide sends the mouse running")


func portrait() -> void:
	var p := hunt.mouse.global_position
	look(p + Vector3(0.285, 0.138, -0.093), p + Vector3(0, 0.045, 0.024), 37.0)
	await wait(10)
	await snap("garden_hunt_mouse", 1280)
	game_view()
