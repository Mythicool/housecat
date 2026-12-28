extends Bench
## BLIND=1 TAG=duel bash tools/gd.sh 160 -- --auto=t_garden_duel
## FPS=30 TAG=duel_art bash tools/gd.sh 240 --resolution 1280x720 -- --auto=t_garden_duel --ui --film

const START := Vector3(4.95, 0, 10.25)

var duel: GardenDuel
var cat: Cat
var bot: CatBot
var awards := 0
var film := false


func go() -> void:
	World.set_state(&"playing")
	World.clock.hour = 11.0
	duel = World.stage.get_node_or_null("GardenDuel") as GardenDuel
	if not expect(duel != null, "a duel is registered on the stage"): return
	cat = World.cat
	bot = CatBot.new(self)
	film = World.args.has("film") and DisplayServer.get_name() != "headless"
	Bus.trick.connect(func(id: StringName, _words: String, _points: int, _pos: Vector3) -> void:
		if id == &"garden_duel": awards += 1)
	await bot.ticks(5)
	expect(duel.rival == null and duel.get_child_count() == 0, "no second rigs in the house")
	await _place()
	if not expect(duel.rival != null and cat.is_on_floor() and cat.floor_surf == &"snow", "both cats have snow under their feet"): return
	var first := duel.rival
	var second := duel.watcher
	expect(is_same(cat.attention, first.body._eyes[0]), "the player watches the challenger")
	var body: CatBody = cat.get_meta("body")
	expect(first.body.coat.mesh == body.coat.mesh and first.body.coat.material_override != body.coat.material_override and not first.body.collar, "own colours, shared meshes and no collar")
	expect(first.big > second.big and first.body.coat.material_override.get_shader_parameter("white") != second.body.coat.material_override.get_shader_parameter("white"), "a big ginger and a smaller tuxedo")
	expect(absf(first.at.y - World.house.garden.snow_level(first.at.x, first.at.z)) < 0.01, "the rival stands on the actual drift")
	if film: await snap("duel_invite")
	var before := first.at
	await press("meow")
	if not await _tell(GardenDuel.Move.ARCH): return
	expect(first.at.distance_to(before) > 0.25, "the challenge brings Maple closer")
	await bot.ticks(29)
	expect(first.body.puff > 0.6 and first.motion.title == &"arch", "an arched back and puffed coat announce the bluff")
	if film: await snap("duel_arch")
	await press("meow")
	if not await _tell(GardenDuel.Move.PAW): return
	expect(duel.mine == 1 and duel.theirs == 0, "a meow calls the bluff")
	await bot.ticks(25)
	expect(first.cat.gesture == &"push", "Maple offers a paw")
	if film:
		await snap("duel_paws")
		var mid := cat.global_position.lerp(first.at, 0.5)
		look(mid + Vector3(-0.13, 0.34, 1.08), mid + Vector3.UP * 0.20, 37.0)
		await bot.ticks(6)
		await snap("duel_faceoff", 1280)
		game_view()
	await press("paw", 0.08)
	if not await _phase(GardenDuel.Phase.POINT): return
	expect(duel.mine == 2 and duel.wins == 1 and awards == 1, "a real swat wins the contest and pays once")
	if not await _phase(GardenDuel.Phase.IDLE, 9.0): return
	expect(duel.rival == second and duel.watcher == first, "Socks takes over and Maple sits out")
	await press("meow")
	if not await _tell(GardenDuel.Move.STALK): return
	await bot.ticks(24)
	if film: await snap("duel_stalk")
	if not await _phase(GardenDuel.Phase.POUNCE): return
	if not await _phase(GardenDuel.Phase.POINT): return
	expect(duel.theirs == 1, "standing still concedes the pounce")
	if not await _tell(GardenDuel.Move.PAW): return
	await press("meow")
	if not await _phase(GardenDuel.Phase.POINT): return
	expect(duel.theirs == 2 and duel.losses == 1 and awards == 1, "the wrong answer loses without a prize")
	if not await _phase(GardenDuel.Phase.IDLE, 9.0): return
	await press("meow")
	if not await _tell(GardenDuel.Move.PAW): return
	if not await _phase(GardenDuel.Phase.POINT): return
	expect(duel.theirs == 1, "an unanswered paw times out")
	if not await _tell(GardenDuel.Move.STALK): return
	var mark := cat.global_position
	await press("left", 0.47)
	if not await _phase(GardenDuel.Phase.POINT): return
	expect(cat.global_position.distance_to(mark) > 0.46 and duel.mine == 1, "stepping off the line dodges the same pounce")
	await press("back", 1.35)
	expect(duel.escapes == 1 and duel.wins == 1 and duel.losses == 1 and awards == 1, "walking away cancels a tied contest without a result")
	expect(not cat.locked and cat.mode == Cat.Mode.GROUND and cat == World.cat, "the real cat is still free to roam")
	cat.teleport(Vector3(-3.0, 0.02, 2.6))
	await bot.ticks(6)
	expect(duel.rival == null and duel.get_child_count() == 0 and cat.attention == null, "the rivals and attention are released inside")
	await _distant()


func _distant() -> void:
	var p := Vector3(-1.1, World.house.garden.snow_level(-1.1, 10.9) + 0.03, 10.9)
	cat.teleport(p, 0.0)
	var camera := p + Vector3(0.0, 0.55, 1.2)
	look(camera, p + Vector3.FORWARD * 3.0, 54.0)
	await bot.ticks(80)
	if not expect(duel.rival and duel.watcher, "neighbours are present beyond the edge of the picture"): return
	var a := duel.rival.motion
	var b := duel.watcher.motion
	expect(a.idle_skip == 0 and b.idle_skip == 1, "distant idle skeletons take turns")
	var t := a._t
	await wait(8)
	expect(a._t > t and duel.rival.body.is_visible_in_tree(), "idle breathing and shadows stay live")
	var other: Array[StringName] = World.house.view.also.duplicate()
	World.house.view.also.append(&"living")
	await wait(2)
	expect(a.idle_skip == -1 and b.idle_skip == -1, "full animation for a replay camera")
	World.house.view.also.assign(other)
	look(camera, duel.rival.at, 54.0)
	await wait(2)
	expect(a.idle_skip == -1 and b.idle_skip == -1, "turning toward a neighbour restores both rigs")
	game_view()


func _place() -> void:
	cat.teleport(Vector3(START.x, World.house.garden.snow_level(START.x, START.z) + 0.03, START.z), -PI * 0.5)
	await bot.ticks(37)


func _phase(want: GardenDuel.Phase, seconds := 6.0) -> bool:
	var reached := await bot.until(func() -> bool: return duel.phase == want, seconds)
	return expect(reached, "reached %s (now %s, player %s, rival %s)" % [GardenDuel.Phase.keys()[want], GardenDuel.Phase.keys()[duel.phase], cat.global_position, duel.rival.at if duel.rival else Vector3.INF])


func _tell(which: GardenDuel.Move) -> bool:
	if not await _phase(GardenDuel.Phase.TELL): return false
	return expect(duel.move == which, "reading %s" % GardenDuel.Move.keys()[which])
