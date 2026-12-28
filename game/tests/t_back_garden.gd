extends Bench
## The entire trip uses the player's controls after placing the cat inside the glass.
## TAG=yard bash tools/gd.sh 240 --resolution 1280x720 -- --auto=t_back_garden --pictures
## QUIET=1 TAG=cost bash tools/gd.sh 510 --resolution 2560x1440 -- --auto=t_back_garden --measure --detail-cost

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
		if World.args.has("detail-cost"): await _detail_cost()


## Compare the home view, hedge, bench, bare trees, firs, skyline and evening porch.
## Freeze weather and actors for each comparison.
func _detail_cost() -> void:
	var yard := porch.get_node(^"BackGarden")
	var pieces: Array[GeometryInstance3D] = []
	for piece: String in ["WoodStore", "Doorstep", "Walkway", "WinterBorder", "Windfall",
			"SeedSpill", "Tracks", "FeederIron", "BarkScars", "Woodline"]:
		var node := yard.get_node_or_null(piece) as MeshInstance3D
		if node == null or not node.is_visible_in_tree():
			expect(false, piece + " visible before timing")
			return
		pieces.append(node)
	var bushes: Array[GeometryInstance3D] = []
	for layer: String in ["Bushes", "Winterberry"]:
		var hedge := garden.get_node_or_null(layer) as MultiMeshInstance3D
		if hedge == null or not hedge.is_visible_in_tree():
			expect(false, layer + " visible before timing")
			return
		bushes.append(hedge)
	var corner: Array[GeometryInstance3D] = []
	for piece: String in ["Bench", "BenchSnow", "PotTree", "PorchLights/Lantern",
			"PorchLights/Bulb", "PorchLights/Wire", "PorchLights/Bulbs"]:
		var node := porch.get_node_or_null(piece) as GeometryInstance3D
		if node == null or not node.is_visible_in_tree():
			expect(false, piece + " visible before timing")
			return
		corner.append(node)
	var trees: Array[GeometryInstance3D] = []
	for kind in 2:
		var tree := garden.get_node_or_null("BareTree%d" % kind) as MultiMeshInstance3D
		if tree == null or not tree.is_visible_in_tree():
			expect(false, "bare trees visible before timing")
			return
		trees.append(tree)
		var shade := garden.get_node("BoughShade%d" % kind) as MultiMeshInstance3D
		trees.append(shade)
		print("  shadow tree ", kind, ": ", shade.multimesh.instance_count, " copies of ",
			(shade.multimesh.mesh as ArrayMesh).surface_get_array_index_len(0) / 3, " triangles")
		print("  bare tree ", kind, ": ", tree.multimesh.instance_count, " copies of ",
			(tree.multimesh.mesh as ArrayMesh).surface_get_array_index_len(0) / 3, " triangles")
	var firs: Array[GeometryInstance3D] = []
	for kind in 3:
		var fir := garden.get_node("Firs%d" % kind) as MultiMeshInstance3D
		firs.append(fir)
		var mesh := fir.multimesh.mesh as ArrayMesh
		var count := 0
		for surface in mesh.get_surface_count(): count += mesh.surface_get_array_index_len(surface) / 3
		print("  fir ", kind, ": ", fir.multimesh.instance_count, " copies of ", count, " triangles")
	var paused := get_tree().paused
	var cap := Engine.max_fps
	var speed := World.clock.speed
	get_tree().paused = true
	World.clock.speed = 0.0
	Engine.max_fps = 0
	await _paired_cost("yard", pieces)
	look(Vector3(-1.03, -0.035, 7.46), Vector3(0.18, -0.03, 6.3), 58.0)
	await _paired_cost("hedge", bushes)
	if World.args.has("pictures"): await snap("hedge")
	# Keep the snow field, actual lamp and active shadows in both samples.
	look(Vector3(-5.22, 0.32, 7.99), Vector3(-6.14, 0.66, 6.44), 68.0)
	await _paired_cost("corner", corner)
	if World.args.has("pictures"): await snap("corner")
	# Isolate the pot and boxwood from the bench and lights. The camera
	# sees the same side of the tree as a cat turning away from the glass.
	var plant: Array[GeometryInstance3D] = [porch.get_node(^"PotTree")]
	look(Vector3(-5.61, 0.18, 6.23), Vector3(-6.18, 0.29, 5.62), 48.0)
	await _paired_cost("planter", plant)
	if World.args.has("pictures"): await snap("boxwood")
	# The bark fills the foreground here. Include the higher branches too.
	look(Vector3(2.33, -0.09, 10.48), Vector3(2.9, 1.24, 11.8), 79.0)
	await _paired_cost("trees", trees)
	if World.args.has("pictures"): await snap("crown")
	look(Vector3(9.27, -0.065, 10.82), Vector3(11.6, 0.46, 8.6), 61.0)
	await _paired_cost("firs", firs)
	if World.args.has("pictures"): await snap("spruce")
	# Measure the view across the fence separately from the playable trees.
	var skyline: Array[GeometryInstance3D] = []
	for i in 2: skyline.append(garden.get_node("Woods%d" % i) as GeometryInstance3D)
	for i in Garden.NEIGHBOURS.size():
		skyline.append(garden.get_node("Neighbour%d" % (i + 1)) as GeometryInstance3D)
	look(Vector3(-5.09, 1.40, 15.29), Vector3(-7.30, 2.35, 29.99), 41.0)
	await _paired_cost("skyline", skyline)
	if World.args.has("pictures"): await snap("skyline")
	# The cut ends occupy nearly the entire view from the front corner.
	var shed := yard.get_node(^"WoodStore") as MeshInstance3D
	var pile: Array[GeometryInstance3D] = [shed]
	look(shed.global_position + Vector3(-0.34, 0.44, 0.54), shed.global_position + Vector3(-0.26, 0.46, 0.2), 50.0)
	await _paired_cost("firewood", pile)
	if World.args.has("pictures"): await snap("rings")
	# Look along the landing rail from the ramp, including its snow.
	var rails: Array[GeometryInstance3D] = []
	for piece: String in ["Rail", "Bars", "RailSnow"]:
		rails.append(porch.get_node(piece) as GeometryInstance3D)
	look(Vector3(-1.82, 0.24, 6.37), Vector3(-2.35, 0.37, 7.11), 68.0)
	await _paired_cost("rail", rails)
	if World.args.has("pictures"): await snap("uprights")
	# Finish with the lamp and the small pieces that catch its light.
	# Let the clock notify the porch before freezing this last view.
	get_tree().paused = false
	World.clock.set_time(19.0)
	look(Vector3(-2.83, 0.36, 5.63), Vector3(-5.74, 0.30, 6.71), 63.0)
	await bot.ticks(40)
	get_tree().paused = true
	var lamp := World.light.lamps[&"porch"].light as SpotLight3D
	var small: Array[GeometryInstance3D] = []
	for drop in porch.ice.row: small.append(drop.looks)
	small.append(porch.snowman.get_node(^"Arms") as MeshInstance3D)
	small.append(porch.snowman.head.get_node(^"Face") as MeshInstance3D)
	small.append(porch.shovel.get_node(^"Looks") as MeshInstance3D)
	if expect(lamp.is_visible_in_tree() and small.all(func(n: GeometryInstance3D) -> bool: return n != null and n.is_visible_in_tree()),
			"lamp, ice, twigs, face and shovel visible at dusk"):
		await _paired_cost("porch", small, lamp)
		if World.args.has("pictures"): await snap("frost")
	# Look along the cut back toward the open end of the ramp. Leave the
	# lawn, porch boards, lamp and real footprints in both passes.
	look(Vector3(-3.69, 0.19, 6.35), Vector3(-2.08, -0.13, 6.36), 55.0)
	var crossing: Array[GeometryInstance3D] = [porch.field, yard.get_node(^"Walkway") as MeshInstance3D]
	await _paired_cost("powder", crossing)
	if World.args.has("pictures"): await snap("crossing")
	World.clock.set_time(10.0)
	game_view()
	Engine.max_fps = cap
	World.clock.speed = speed
	get_tree().paused = paused


func _paired_cost(label: String, pieces: Array[GeometryInstance3D], lamp: Light3D = null) -> void:
	print("  ", label, " cost, frozen view ", get_viewport().get_camera_3d().global_position, " at ", World.clock.text(), ", snow ", garden.snowfall)
	var samples: Array[PackedFloat64Array] = []
	for shown: bool in [true, false, false, true]:
		for node in pieces: node.visible = shown
		if lamp: lamp.visible = shown
		await wait(20) # let shadows, temporal filters and render counters settle
		samples.append(await _sample_detail(label + (" shown" if shown else " hidden")))
	var delta := PackedFloat64Array()
	for i in samples[0].size():
		delta.append((samples[0][i] + samples[3][i] - samples[1][i] - samples[2][i]) * 0.5)
	print("  ", label, " cost shown minus hidden: %.3f ms/frame, gpu %.3f ms, render cpu %.3f ms, %.1f draws, %.0f triangles" % Array(delta))


## Bench.perf enabled viewport timings above. Average draw and triangle
## counts over the whole interval too, since shadow passes vary by frame.
func _sample_detail(label: String) -> PackedFloat64Array:
	var vp := get_viewport().get_viewport_rid()
	var gpu := 0.0
	var cpu := 0.0
	var draws := 0.0
	var tris := 0.0
	var n := 0
	var start := Time.get_ticks_usec()
	while Time.get_ticks_usec() - start < 2500000:
		await get_tree().process_frame
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu()
		draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		tris += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		n += 1
	var ms := (Time.get_ticks_usec() - start) / 1000.0
	var means := PackedFloat64Array([ms / n, gpu / n, cpu / n, draws / n, tris / n])
	print("  %s (%d frames): %.3f ms/frame, gpu %.3f ms, render cpu %.3f ms, %.1f draws, %.0f triangles" % ([label, n] + Array(means)))
	return means


func _geometry() -> void:
	# The plank and snow cross in this strip. Here the old height-only
	# correction left a print 7 mm above the crust on the way back in.
	var ramp := porch.get_node(^"BackGarden/Ramp") as StaticBody3D
	var at := Vector3(-1.245544, 0, 6.331896)
	at.y = garden.snow_level(at.x, at.z)
	var stamp := Prints.snow_step(garden, at, -ramp.global_basis.x, 0.0)
	var gap := stamp.origin.y - at.y
	expect(gap > 0.0 and gap < 0.005 and stamp.basis.x.length() > 1.5
			and stamp.basis.y.normalized().dot(Prints.snow_normal(garden, at)) > 0.9999,
			"return track at the plank crossing follows the snow (%.2f mm above crust)" % (gap * 1000.0))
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
	var left := 0
	var right := 0
	var lift := 0.0
	for step in range(maxi(before, prints.count - Prints.MOST), prints.count):
		var slot := step % Prints.MOST
		var stain := prints.multimesh.get_instance_color(slot)
		if stain.r > 0.5: continue
		var p := prints.multimesh.get_instance_transform(slot).origin
		if p.z < 7.3: continue # exclude the transition onto wood
		if stain.g > 0.5: right += 1
		else: left += 1
		lift = maxf(lift, absf(p.y - garden.snow_level(p.x, p.z)))
	expect(left > 0 and right > 0, "snow records both sides of the gait (%d left, %d right)" % [left, right])
	expect(lift < 0.005, "prints follow the crust within 5 mm (worst %.2f mm)" % (lift * 1000.0))
	expect(await bot.go(Vector3(4.6, 0, 10.15), 0.20), "walk across the garden to the neighbours")
	expect(await bot.go(Vector3(-0.88, 0, 10.4), 0.18), "leave the rivals")
	expect(await bot.go(foot, 0.16), "find the ramp again")
	expect(await bot.go(lane, 0.15), "walk up onto the porch")
	expect(await bot.go(start, 0.15), "come indoors through the same door")
	# At the foot of the ramp the hind paws can still be on a board when
	# the body reaches snow. No blue impressions should float on the wood.
	var clear := 0.0
	for i in mini(prints.count, Prints.MOST):
		if prints.multimesh.get_instance_color(i).r > 0.5: continue
		var p := prints.multimesh.get_instance_transform(i).origin
		if p.z > 7.3: continue
		var delta := p.y - garden.snow_level(p.x, p.z)
		if absf(delta) >= 0.005:
			print("  ramp print %d at %s, gap %.2f mm, colour %s, data %s" % [i, p, delta * 1000.0,
				prints.multimesh.get_instance_color(i), prints.multimesh.get_instance_custom_data(i)])
		clear = maxf(clear, absf(delta))
	expect(clear < 0.005, "snow prints stay below the ramp (worst %.2f mm above crust)" % (clear * 1000.0))
	expect(not porch.mole.on and cat.rescues == rescues and porch.door.passes >= 2, "whole round trip without a rescue")
	bot.let_go_all()


func _check_contact(on_lawn: bool) -> void:
	var ground := garden.get_node(^"Snow") as MeshInstance3D
	var mat := ground.get_active_material(0) as ShaderMaterial
	var points: Variant = mat.get_shader_parameter(&"snow_contact")
	if not (points is PackedVector4Array and points.size() == 5):
		expect(false, "contact data on the lawn material")
		return
	var feet := 0
	var centre: Vector4 = points[0]
	for i in range(1, 5):
		var p: Vector4 = points[i]
		if p.w > 0.25 and absf(p.y - garden.snow_level(p.x, p.z)) < 0.02: feet += 1
	if on_lawn:
		var offset := Vector2(centre.x - cat.global_position.x, centre.y - cat.global_position.z)
		expect(offset.length() < 0.05 and feet >= 2, "contact shade follows planted paws by the tree (%d)" % feet)
	else:
		expect(centre == Vector4.ZERO and feet == 0, "no contact shade left on the lawn after stepping off")


func _scratch() -> void:
	_stand(2.9, 11.28, PI)
	await bot.ticks(30)
	_check_contact(true)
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
	_check_contact(false)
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
	await _snow_views()


## Follow a real return-track impression so small gait and route differences
## don't leave the close camera looking at empty snow.
func _snow_views() -> void:
	_stand(-1.1, 10.9, 0.0)
	await bot.ticks(30)
	var foot := cat.global_position
	var prints := World.props.get_node("Prints") as Prints
	var mark := Vector3(-0.85, garden.snow_level(-0.85, 8.46), 8.46)
	var target := mark
	for i in mini(prints.count, Prints.MOST):
		var p := prints.multimesh.get_instance_transform(i).origin
		if i == 0 or p.distance_squared_to(target) < mark.distance_squared_to(target):
			mark = p
	print("  return trail at ", mark, ", above crust ", mark.y - garden.snow_level(mark.x, mark.z))
	var toe := Vector3(-0.80, garden.snow_level(-0.8, 6.36), 6.36)
	for h: float in [10.0, 19.0]:
		World.clock.set_time(h)
		if h > 12.0: _stand(-1.1, 10.9, 0.0) # face the same way after waiting through the long shot list
		await bot.ticks(25)
		var light := "morning" if h < 12.0 else "dusk"
		# Both shoulders of the bend, looking into the trench and out at
		# paw height. Use the route above so the cat makes the hollows.
		await sheet("bend_" + light, [
			[Vector3(-3.69, 0.19, 6.35), Vector3(-2.08, -0.13, 6.36), 55.0],
			[Vector3(-3.64, 0.17, 6.07), Vector3(-3.30, 0.018, 6.40), 48.0],
			[Vector3(-3.08, 0.17, 6.33), Vector3(-3.52, 0.008, 6.33), 58.0],
			[Vector3(-3.43, 0.11, 6.10), Vector3(-3.03, 0.028, 6.42), 57.0],
			[Vector3(-2.44, 0.23, 6.27), Vector3(-3.40, -0.026, 6.39), 44.0],
			[Vector3(-3.30, 0.54, 6.85), Vector3(-3.26, -0.03, 6.20), 51.0]], 2, 704, 14)
		await sheet("trail_" + light, [
			[foot + Vector3(0.45, 0.09, -0.14), foot + Vector3(0, 0.052, -0.03), 33.0],
			[foot + Vector3(-0.8, 0.30, -0.54), foot + Vector3(0, 0.14, 0), 38.0],
			[mark + Vector3(0.075, 0.145, 0.10), mark, 26.0],
			[mark + Vector3(0.22, 0.20, 0.39), mark + Vector3(-0.025, 0, -0.25), 48.0],
			[toe + Vector3(0, 0.16, 0.32), Vector3(-1.24, -0.31, 6.38), 45.0],
			[foot + Vector3(0.51, 0.17, 0.1), Vector3(2.77, -0.28, 11.76), 41.0]], 2, 704, 14)
		await sheet("powder_" + light, [
			[Vector3(-3.39, 0.11, 5.33), Vector3(-3.40, 0.00, 6.18), 54.0],
			[Vector3(-2.88, 0.3, 5.74), Vector3(-3.46, 0.014, 5.95), 47.0],
			[Vector3(-3.37, 0.15, 5.94), Vector3(-3.41, 0, 5.29), 40.0],
			[Vector3(-4.11, 0.13, 5.84), Vector3(-3.82, -0.02, 5.30), 36.0],
			[Vector3(-1.07, 0.03, 6.37), Vector3(-1.88, -0.2, 6.30), 44.0],
			[Vector3(-2.18, 0.18, 6.47), Vector3(-1.68, -0.20, 6.10), 43.0]], 2, 704, 14)
