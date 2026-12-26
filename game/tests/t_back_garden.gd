extends Bench
## The entire trip uses the player's controls after placing the cat inside the glass.
## TAG=yard bash tools/gd.sh 240 --resolution 1280x720 -- --auto=t_back_garden --pictures

var cat: Cat
var garden: Garden
var porch: Porch
var bot: CatBot


func go() -> void:
	World.set_state(&"playing")
	if World.sim: (World.sim as Sim).begin_life()
	World.clock.hour = 10.0
	cat = World.cat
	porch = Porch.now
	garden = World.house.garden
	if not expect(cat != null and porch != null and porch.has_node("BackGarden"), "walkable back garden loaded"): return
	bot = CatBot.new(self)
	await bot.ticks(15)
	_geometry()
	await _walk()
	await _scratch()
	await _loaf()
	if World.args.has("pictures"): await _pictures()
	if World.args.has("measure"):
		World.clock.hour = 10.0
		_stand(-1.1, 10.9, 0.0)
		game_view()
		await bot.ticks(40)
		await perf("garden looking home", 5.0)


func _geometry() -> void:
	var bad := []
	for j in 10:
		for i in 25:
			var p := Vector3(i - 11.84, 0, 5.78 + j)
			if Porch.beyond(p.x, p.z) < 0.8: continue
			var ray := World.ray(p + Vector3.UP * 0.5, p + Vector3.DOWN)
			if ray.is_empty() or ray.collider.name == &"GardenSolid":
				bad.append(p)
			elif ray.collider.name == &"Crust" and absf(ray.position.y - garden.snow_level(p.x, p.z)) > 0.002:
				bad.append(p)
	expect(bad.is_empty(), "snow follows the visible triangles across the lawn %s" % [bad])
	for edge: Array in [[Vector3(-12, 0, 11), Vector3.LEFT], [Vector3(12, 0, 11), Vector3.RIGHT],
			[Vector3(1, 0, 14), Vector3.BACK], [Vector3(-10, 0, 6), Vector3.FORWARD], [Vector3(10, 0, 6), Vector3.FORWARD]]:
		expect(not World.ray(edge[0], edge[0] + edge[1] * 2).is_empty(), "fence at %s" % edge[0])
	var trunk := World.ray(Vector3(2.9, 0.1, 11.2), Vector3(2.9, 0.1, 12.0))
	expect(not trunk.is_empty() and trunk.collider.has_meta(&"scratch") and trunk.collider.is_in_group(&"climbable"), "bark takes claws")
	var feeder := World.ray(Vector3(-1.9, 0.22, 8.2), Vector3(-1.9, 0.22, 8.9))
	expect(not feeder.is_empty() and World.surface(feeder.collider) == &"wood", "solid bird table")
	expect(World.stage.has_node("GardenHunt") and World.stage.has_node("GardenDuel"), "both activities registered in normal play")


func _walk() -> void:
	var rescues := cat.rescues
	var start := Vector3(-3.42, 0.015, 4.50)
	cat.teleport(start, PI)
	World.cam.yaw = PI
	await bot.ticks(18)
	var use := cat.get_node("Use") as CatUse
	expect(use.words() == "Out to the garden", "discover the garden at the living room door")
	hold("use")
	await bot.ticks(3)
	release("use")
	expect(await bot.until(func() -> bool: return porch.door.leaf.value > 0.31, 45.0), "ask to go out")
	var lane := Vector3(start.x, 0, Porch.GATE)
	var foot := Vector3(-0.79, 0, Porch.GATE)
	expect(await bot.go(lane, 0.13), "living room to porch")
	expect(await bot.go(foot, 0.16), "walk down the new ramp")
	expect(cat.floor_surf == &"snow" and not porch.mole.on, "on the crust with paws above the snow")
	var prints := World.props.get_node("Prints") as Prints
	var before := prints.count
	expect(await bot.go(Vector3(-0.88, 0, 10.4), 0.18), "pass the bird table to reach the hunting ground")
	expect(prints.count > before + 5, "the cat leaves tracks while walking on the crust")
	expect(await bot.go(Vector3(4.6, 0, 10.15), 0.20), "walk across the garden to the neighbours")
	expect(await bot.go(Vector3(-0.88, 0, 10.4), 0.18), "leave the rivals")
	expect(await bot.go(foot, 0.16), "find the ramp again")
	expect(await bot.go(lane, 0.15), "walk up onto the porch")
	expect(await bot.go(start, 0.15), "come indoors through the same door")
	expect(not porch.mole.on and cat.rescues == rescues and porch.door.passes >= 2, "whole round trip without a rescue")
	bot.let_go_all()


func _scratch() -> void:
	_stand(2.9, 11.28, PI)
	await bot.ticks(30)
	var use := cat.get_node("Use") as CatUse
	var bark := use.best as Uses.Scratch
	expect(bark != null and bark.is_allowed(), "the garden tree offers a safe scratch")
	hold("use")
	await bot.ticks(3)
	release("use")
	expect(await bot.until(func() -> bool: return cat.pose == &"scratch", 2.0), "use the bark to sharpen claws")
	cat.acts.stop()


func _stand(x: float, z: float, yaw: float) -> void:
	cat.teleport(Vector3(x, garden.snow_level(x, z) + 0.018, z), yaw)
	World.cam.yaw = yaw
	World.cam.pitch = 0.18
	World.cam.snap()


func _loaf() -> void:
	cat.teleport(Vector3(1.4, 0.035, 6.1), 0.0)
	await bot.ticks(22)
	var use := cat.get_node("Use") as CatUse
	expect(use.words() == "Loaf on the doormat", "the mat offers a rest")
	hold("use")
	await bot.ticks(3)
	release("use")
	expect(await bot.until(func() -> bool: return cat.pose == &"loaf", 3.0), "settle on the doormat")
	if World.args.has("pictures") or World.args.has("measure"):
		look(Vector3(0.83, 0.25, 7.38), Vector3(1.42, 0.08, 5.84), 54)
		await wait(22)
		await snap("doormat")
		game_view()
	cat.acts.stop()


func _pictures() -> void:
	_stand(-0.95, 7.07, 0.96)
	await bot.ticks(30)
	await sheet("gate", [
		[Vector3(-3.48, 0.30, 6.57), Vector3(-1.6, -0.04, 6.34), 62.0],
		[Vector3(-0.37, 0.06, 7.15), Vector3(-1.91, -0.08, 6.32), 56.0],
		[Vector3(-1.01, 0.05, 6.25), Vector3(-2.0, -0.15, 6.30), 46.0],
		[Vector3(0.42, 1.4, 11.25), Vector3(-3.85, 0.29, 6.2), 56.0]], 2, 640, 12)
	_stand(-1.12, 10.03, -1.8)
	await bot.ticks(30)
	await sheet("lawn", [
		[Vector3(-2.14, 0.02, 10.08), Vector3(1.4, -0.02, 10.1), 56.0],
		[Vector3(2.48, 0.12, 13.72), Vector3(-2.6, 0.43, 7.2), 62.0],
		[Vector3(-1.00, 0.12, 7.56), Vector3(-3.04, -0.12, 11.9), 62.0],
		[Vector3(-3.4, 2.4, 15.0), Vector3(0.5, 0.05, 8.55), 68.0]], 2, 640, 12)
	World.clock.hour = 19.0
	look(Vector3(-1.01, 0.06, 11.3), Vector3(-2.95, 0.4, 6.3), 62)
	await wait(55)
	await snap("home")
