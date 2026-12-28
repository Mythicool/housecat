extends Bench
## Static scenery and the robin's whole trip from the feeder. --pictures adds
## fixed views for small shapes that disappear in the normal walk-through.

var garden: Garden
var yard: Node3D


func go() -> void:
	World.set_state(&"playing")
	World.clock.set_time(10.0)
	if not expect(Porch.now != null and World.cat != null, "porch and cat loaded"): return
	garden = World.house.garden
	yard = Porch.now.get_node(^"BackGarden")
	_stand(0.82, 11.2)
	await _ticks(18) # the hunt polls for the cat once every 0.22 s
	var draws := 0
	var detail := 0
	for piece: String in ["WoodStore", "Doorstep", "Walkway", "WinterBorder", "Windfall",
			"SeedSpill", "Tracks", "FeederIron", "BarkScars", "Woodline"]:
		var node := yard.get_node_or_null(piece) as MeshInstance3D
		if not expect(node != null and node.mesh != null, piece + " has a mesh"): continue
		var mesh := node.mesh as ArrayMesh
		var tris := 0
		draws += mesh.get_surface_count()
		for i in mesh.get_surface_count():
			tris += mesh.surface_get_array_index_len(i) / 3
		detail += tris
		print("  ", piece, " ", tris, " tris, ", mesh.get_surface_count(), " surfaces")
		if piece == "Doorstep": _check_bricks(mesh)
		if piece == "Woodline":
			# Check that all three distant bands share one treatment of snow.
			var forest := preload("res://shaders/house/woodland.gdshader")
			var shared := 0
			for part: MeshInstance3D in [node, garden.get_node(^"Woods0"), garden.get_node(^"Woods1")]:
				var material := part.mesh.surface_get_material(0) as ShaderMaterial
				if material and material.shader == forest and part.mesh.get_surface_count() == 1:
					# The distant material can leave the default false unset.
					var close: bool = material.get_shader_parameter("near_rank") == true
					if close == (part == node): shared += 1
			expect(shared == 3, "the near ridge and two forest layers share one shader")
		if piece == "BarkScars":
			# Catch changes in trunk order, scale or topology that move marks
			# onto the wrong tree or out of reach from the scratch approach.
			var centre := node.to_global(mesh.get_aabb().get_center())
			var foot := Vector3(2.9, garden.snow_level(2.9, 11.8), 11.8)
			var offset := centre - foot
			expect(absf(offset.x) < 0.20 and offset.z < -0.07 and offset.z > -0.28
				and offset.y > 0.17 and offset.y < 0.55, "marks face the cat on the climbing tree (%s)" % offset)
	expect(draws <= 20 and detail < 85000, "static yard detail fits budget (%d surfaces, %d tris)" % [draws, detail])
	_scenery()
	_ice_and_trees()
	_skyline(false)
	# These pieces live outside BackGarden. Keep the little details on
	# the existing materials, including each stripe on a shell or scarf.
	for prop: MeshInstance3D in [garden.get_node(^"Feeder"), Porch.now.shovel.get_node(^"Looks"),
			Porch.now.snowman.get_node(^"ScarfEnds")]:
		var shape := prop.mesh as ArrayMesh
		var count := 0
		for i in shape.get_surface_count(): count += shape.surface_get_array_index_len(i) / 3
		var limit := 1 if prop.name == &"ScarfEnds" else 2
		var item := "Shovel" if prop.name == &"Looks" else str(prop.name)
		if item == "Shovel": expect(count < 6000, "the moulded shovel fits its triangle budget")
		expect(count > 0 and shape.get_surface_count() <= limit,
			"%s (%d surfaces, %d tris)" % [item, shape.get_surface_count(), count])
	var grass := World.stage.get_node_or_null(^"GardenHunt/MouseRun/WinterGrass") as MeshInstance3D
	if expect(grass != null and grass.is_visible_in_tree(), "mouse tunnels appear on a visit"):
		var holes := grass.mesh as ArrayMesh
		var count := holes.surface_get_array_index_len(0) / 3
		expect(holes.get_surface_count() == 1 and count < 6500, "four grassy burrows share one surface (%d tris)" % count)
	var boards := (yard.get_node(^"SidePickets") as MultiMeshInstance3D).multimesh
	var caps := (yard.get_node(^"SideCaps") as MultiMeshInstance3D).multimesh
	expect(boards.mesh == (garden.get_node(^"Fence") as MultiMeshInstance3D).multimesh.mesh, "side wings share the rear fence timber")
	expect(caps.instance_count > 0 and caps.instance_count < boards.instance_count, "snow stays on some pickets")
	var rack := yard.get_node(^"WoodStore") as MeshInstance3D
	var top := World.ray(rack.position + Vector3.UP * 1.65, rack.position)
	expect(not top.is_empty() and top.collider.name == &"StoreRoof" and World.surface(top.collider) == &"snow", "paws can land on the wood store")
	for x: float in [10.4, 11.45, 12.4]:
		var path := World.ray(Vector3(x, 0.1, 6.52), Vector3(x, -1.0, 6.52))
		expect(not path.is_empty() and path.collider.name == &"Crust", "clear snow in front of the wood at %.2f" % x)
	var bird := yard.get_node(^"FeederGuest") as Node3D
	var rail := bird.position
	var feet := bird.get_node(^"Claws") as MeshInstance3D
	var grip := feet.mesh
	expect(bird.visible and absf(rail.y - Garden.height(Garden.FEEDER.x, Garden.FEEDER.z) - 1.435) < 0.003, "bird stands on the landing rail")
	if World.args.has("pictures"): await _morning()
	_stand(-1.12, 9.15)
	await _ticks(44)
	expect(bird.position.y > rail.y + 0.8, "bird clears the eaves in flight")
	if World.args.has("pictures"):
		look(bird.position + Vector3(0.43, 0.04, 0.37), bird.position + Vector3(0, 0.06, 0.16), 30)
		await snap("flight")
	await _ticks(60)
	expect(absf(bird.position.z - Garden.FENCE.end.y) < 0.02, "bird takes refuge on the pickets")
	expect(feet.visible and feet.mesh != grip and feet.mesh.get_surface_count() == 1,
		"the robin spreads its toes on the snow")
	if World.args.has("pictures"):
		look(bird.position + Vector3(0.30, 0.075, -0.20), bird.position + Vector3.UP * 0.05, 28)
		await wait(10)
		await snap("perch")
	_stand(-0.72, 11.03)
	await _ticks(236)
	expect(bird.position.distance_to(rail) < 0.09, "bird comes back to the feeder after the cat leaves")
	expect(feet.visible and feet.mesh == grip, "the robin grips the rail again")
	World.clock.set_time(19.0)
	await _ticks(12)
	expect(not bird.visible, "no bird left out after dark")
	_skyline(true)
	if World.args.has("pictures"):
		await _edges("dusk")
		await sheet("evening", [
			[Vector3(-1.01, 0.06, 11.3), Vector3(-2.95, 0.4, 6.3), 62.0],
			[Vector3(9.75, -0.03, 7.35), Vector3(11.4, 0.18, 5.98), 47.0],
			[Vector3(0.47, 0.05, 7.65), Vector3(1.36, 0.33, 5.70), 58.0],
			[Vector3(-3.23, 0.03, 14.02), Vector3(-3.85, 0.06, 14.92), 57.0]], 2, 640, 18)


func _stand(x: float, z: float) -> void:
	World.cat.teleport(Vector3(x, garden.snow_level(x, z) + 0.012, z), 0.0)


func _ticks(n: int) -> void:
	for i in n: await get_tree().physics_frame


func _morning() -> void:
	var wood := yard.get_node(^"WoodStore").position as Vector3
	await sheet("details", [
		[Vector3(0.99, 0.38, 6.65), Vector3(1.40, 0.00, 5.86), 41.0],
		[Vector3(-1.06, 0.04, 6.61), Vector3(-1.68, -0.22, 6.27), 49.0],
		[Vector3(-1.15, -0.05, 6.27), Vector3(-0.78, -0.34, 7.0), 55.0],
		[Vector3(0.08, -0.16, 7.48), Vector3(0.08, -0.35, 7.25), 39.0],
		[wood + Vector3(-1.42, 0.30, 1.82), wood + Vector3(0, 0.61, 0), 48.0],
		[wood + Vector3(0.02, 0.46, 0.82), wood + Vector3(0.34, 0.52, 0.2), 42.0]], 2, 650, 12)
	await sheet("nature", [
		[Vector3(-1.46, 1.055, 8.75), Vector3(-1.82, 1.00, 8.78), 25.0],
		[Vector3(-1.55, -0.21, 9.48), Vector3(-1.75, -0.50, 8.91), 44.0],
		[Vector3(1.74, -0.19, 11.17), Vector3(1.92, -0.52, 11.46), 39.0],
		[Vector3(10.42, -0.105, 9.89), Vector3(10.73, -0.275, 9.60), 35.0],
		[Vector3(-3.30, -0.07, 14.15), Vector3(-3.84, -0.02, 14.96), 56.0],
		[Vector3(-0.42, -0.02, 11.54), Vector3(-4.0, 0.1, 14.7), 54.0]], 2, 650, 12)
	await _edges("morning")


func _edges(hour: String) -> void:
	# The static bank, simulated snow and painted details each need a
	# grazing view. Look at the same side of the rail in both lights.
	var burrow := Vector3(0.10, garden.snow_level(0.10, 10.72), 10.72)
	var table := Garden.FEEDER
	table.y = garden.snow_level(table.x, table.z)
	await sheet("edges_" + hour, [
		[Vector3(-2.5, -0.045, 10.64), Vector3(-4.0, -0.16, 9.16), 44.0],
		[Vector3(-1.55, 0.31, 6.28), Vector3(-2.35, 0.37, 6.84), 56.0],
		[table + Vector3(0.47, 0.21, 0.43), table + Vector3(0.05, 0.026, 0.075), 41.0],
		[Vector3(0.24, garden.snow_level(0.24, 10.10) + 0.30, 10.10),
			burrow + Vector3.UP * 0.060, 38.0]], 2, 680, 15)
	await _woodland(hour)
	await _porch_details(hour)
	await _threshold(hour)
	await _lanterns(hour)
	await _canopy(hour)
	await _evergreens(hour)
	await _door_and_outlook(hour)
	await _porch_light(hour)


func _porch_light(hour: String) -> void:
	# Fixed patches of snow in the lamp cone, seen from the ramp, under
	# the bench and from the glass. The last view checks the corner bond.
	var seat := Vector3(Porch.X0 + 0.583, Porch.DECK + 0.420, 7.02)
	await sheet("lamp_" + hour, [
		[Vector3(-1.24, 0.12, 6.37), Vector3(-5.15, 0.28, 6.40), 54.0],
		[Vector3(-3.26, 0.33, 5.77), Vector3(-5.74, 0.32, 6.49), 60.0],
		[seat + Vector3(0.31, -0.15, -0.67), seat + Vector3(0.0, -0.17, -0.39), 40.0],
		[seat + Vector3(0.35, -0.10, 0.52), seat + Vector3(0.0, -0.12, 0.34), 38.0],
		[Vector3(-5.42, 0.88, 5.62), Snowman.AT + Vector3(-0.025, 0.84, -0.11), 29.0],
		[Vector3(0.55, -0.015, 6.99), Vector3(0.87, -0.14, 6.43), 39.0]], 2, 680, 14)


func _door_and_outlook(hour: String) -> void:
	# The cat can approach the stone from below or stand on the mat.
	await sheet("entry_" + hour, [
		[Vector3(1.54, -0.07, 7.31), Vector3(1.29, -0.215, 6.67), 44.0],
		[Vector3(2.28, 0.08, 6.92), Vector3(1.93, -0.087, 6.47), 44.0],
		[Vector3(1.05, 0.31, 6.13), Vector3(1.42, 0.115, 5.06), 36.0],
		[Vector3(1.60, 0.91, 5.64), Vector3(1.42, 0.886, 5.04), 35.0],
		[Vector3(-5.89, 0.155, 6.11), Vector3(-6.18, 0.15, 5.62), 34.0],
		[Vector3(-5.84, 0.50, 5.85), Vector3(-6.07, 0.24, 5.69), 32.0]], 2, 680, 14)
	# Look across the pickets at the same rooms with their lamps on and off.
	await sheet("skyline_" + hour, [
		[Vector3(-0.68, 1.40, 15.29), Vector3(-15.26, 3.34, 29.99), 18.0],
		[Vector3(9.45, 1.43, 15.20), Vector3(9.85, 3.13, 34.16), 14.0],
		[Vector3(-12.78, 1.48, 6.32), Vector3(-26.06, 3.09, 9.30), 12.0],
		[Vector3(-12.78, 1.48, 9.11), Vector3(-26.20, 4.08, 9.54), 6.0],
		[Vector3(-0.42, 1.49, 15.31), Vector3(-8.0, 3.15, 78.0), 11.0],
		[Vector3(13.31, 1.41, 12.26), Vector3(78.0, 3.2, 14.58), 12.0]], 2, 680, 14)


func _evergreens(hour: String) -> void:
	# Approach each tree across its own slope. Keep the lowest branches
	# against the snow as well as against distant trees and fence rails.
	var east := Vector3(11.6, garden.snow_level(11.6, 8.6), 8.6)
	var west := Vector3(-11.4, garden.snow_level(-11.4, 13.4), 13.4)
	var cones := Vector3(10.72, garden.snow_level(10.72, 9.61), 9.61)
	var pair := Vector3(-10.12, garden.snow_level(-10.12, 13.06), 13.06)
	var wood := yard.get_node(^"WoodStore").position as Vector3
	await sheet("sprays_" + hour, [
		[Vector3(10.04, -0.145, 8.41), Vector3(10.94, 0.23, 8.70), 37.0],
		[Vector3(-9.99, -0.11, 13.12), Vector3(-10.82, 0.15, 13.37), 40.0],
		[east + Vector3(-1.95, 0.38, 1.22), east + Vector3(-0.4, 0.18, 0.1), 42.0],
		[west + Vector3(1.76, 0.35, 0.49), west + Vector3(0.34, 0.06, 0.0), 43.0]], 2, 704, 14)
	await sheet("boughs_" + hour, [
		[east + Vector3(-1.57, 0.17, 0.60), east + Vector3(-0.32, 0.18, 0.20), 44.0],
		[west + Vector3(1.14, 0.18, -1.02), west + Vector3(0.25, 0.34, -0.38), 46.0],
		[cones + Vector3(-0.12, 0.13, 0.22), cones + Vector3(0, 0.015, 0), 40.0],
		[pair + Vector3(0.22, 0.115, -0.07), pair + Vector3(0, 0.015, 0), 42.0],
		[wood + Vector3(-0.34, 0.44, 0.54), wood + Vector3(-0.26, 0.46, 0.2), 50.0],
		[wood + Vector3(0.78, 0.33, 0.71), wood + Vector3(0.49, 0.46, 0.2), 42.0]], 2, 704, 14)
	await sheet("firs_" + hour, [
		[Vector3(10.42, -0.105, 9.89), Vector3(10.96, 0.08, 9.31), 46.0],
		[Vector3(9.65, 0.01, 8.35), Vector3(11.33, 0.22, 8.77), 49.0],
		[Vector3(-9.62, -0.04, 13.05), Vector3(-10.96, 0.20, 13.42), 52.0],
		[Vector3(8.34, -0.04, 10.95), Vector3(11.46, 1.53, 8.65), 61.0],
		[Vector3(-3.55, 0.23, 6.04), Vector3(-3.84, 0.025, 5.20), 42.0],
		[Vector3(-3.93, 0.09, 5.68), Vector3(-3.42, -0.005, 5.27), 35.0]], 2, 680, 14)
	var post := Garden.FEEDER
	post.y = Garden.height(post.x, post.z)
	var stand := Transform3D(Basis(Vector3.UP, 0.4), post)
	var below := Vector3(-1.67, garden.snow_level(-1.67, 8.75), 8.75)
	var prints := Vector3(-1.70, garden.snow_level(-1.70, 9.04), 9.04)
	await sheet("table_" + hour, [
		[stand * Vector3(0.52, 1.45, 0.81), stand * Vector3(0.0, 1.54, 0.03), 37.0],
		[stand * Vector3(-0.22, 1.47, 0.39), stand * Vector3(0, 1.475, 0.195), 31.0],
		[stand * Vector3(0.40, 1.58, 0.043), stand * Vector3(0.05, 1.463, 0.048), 36.0],
		[post + Vector3(0.35, 0.30, 0.85), post + Vector3(0.0, 1.38, 0.0), 34.0],
		[below + Vector3(0.08, 0.155, 0.16), below, 36.0],
		[prints + Vector3(0.07, 0.19, 0.23), prints, 43.0]], 2, 680, 14)


func _canopy(hour: String) -> void:
	var seat := Vector3(Porch.X0 + 0.592, Porch.DECK + 0.420, 7.02)
	var tree := Vector3(2.9, garden.snow_level(2.9, 11.8), 11.8)
	await sheet("canopy_" + hour, [
		[seat + Vector3(0.82, -0.16, 0.28), seat + Vector3.DOWN * 0.13, 47.0],
		[seat + Vector3(0.19, -0.11, -0.69), seat + Vector3(0.0, -0.10, -0.37), 46.0],
		[tree + Vector3(-2.8, 0.30, -4.65), tree + Vector3.UP * 2.8, 58.0],
		[tree + Vector3(-0.41, 0.31, -0.84), tree + Vector3.UP * 2.8, 69.0],
		[tree + Vector3(0.24, 0.31, -0.45), tree + Vector3(0.04, 0.24, -0.12), 34.0],
		[Vector3(-5.18, -0.07, 11.02), Vector3(-8.6, 2.2, 10.6), 69.0]], 2, 680, 14)


func _lanterns(hour: String) -> void:
	var pot := Vector3(-6.18, Porch.DECK, 5.62)
	var bench := Kit.put(Porch.X0 + 0.14, Porch.DECK, 7.02, -90)
	var lamp := Porch.LAMP + Vector3.BACK * 0.105
	await sheet("lights_" + hour, [
		[lamp + Vector3(0.29, -0.18, 0.54), lamp + Vector3.UP * 0.013, 34.0],
		[Vector3(-6.37, 0.66, 7.80), Vector3(-6.694, 0.745, 8.11), 28.0],
		[bench * Vector3(0.26, 0.54, -1.56), bench * Vector3(0.0, 0.45, -0.23), 46.0],
		[bench * Vector3(-0.74, 0.56, -0.93), bench * Vector3(-0.47, 0.56, -0.24), 36.0],
		[pot + Vector3(0.35, 0.38, 0.41), pot + Vector3(0.04, 0.38, 0.06), 40.0],
		[Vector3(-5.61, 0.15, 7.82), Vector3(-6.00, 0.55, 5.50), 61.0]], 2, 680, 14)
	var wood := yard.get_node(^"WoodStore").position as Vector3
	var trail := Vector3(-1.17, garden.snow_level(-1.17, 7.85), 7.85)
	await sheet("outlook_" + hour, [
		[wood + Vector3(-1.42, 0.30, 1.82), wood + Vector3(0, 0.61, 0), 48.0],
		[wood + Vector3(0.02, 0.46, 0.82), wood + Vector3(0.34, 0.52, 0.2), 42.0],
		[Vector3(0.08, -0.16, 7.48), Vector3(0.08, -0.35, 7.25), 39.0],
		[trail + Vector3(0.11, 0.16, 0.19), trail, 44.0],
		[Vector3(-2.46, -0.12, 10.40), Vector3(-3.43, -0.15, 9.09), 40.0],
		[Vector3(-1.16, -0.11, 8.11), Vector3(-2.26, -0.22, 7.48), 49.0]], 2, 680, 14)


func _ice_and_trees() -> void:
	# The visible row may vary in spacing, but the cat needs to be able
	# to hit each tip and the whole shaft in its resting position.
	var fitted := 0
	var triangles := 0
	for ice in Porch.now.ice.row:
		var shape := ice.get_child(0) as CollisionShape3D
		var mesh := ice.looks.mesh as ArrayMesh
		if not shape or not (shape.shape is BoxShape3D) or not mesh or mesh.get_surface_count() != 1: continue
		var half := (shape.shape as BoxShape3D).size * 0.5
		var vertices: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var inside := not vertices.is_empty()
		var low := 0.0
		var high := -INF
		for point in vertices:
			var p := ice.looks.transform * point
			low = minf(low, p.y)
			high = maxf(high, p.y)
			var offset := (p - shape.position).abs() - half
			if offset[offset.max_axis_index()] > 0.0001: inside = false
		if inside and absf(high) < 0.001 and absf(low + ice.long()) < 0.001: fitted += 1
		triangles += mesh.surface_get_array_index_len(0) / 3
	expect(fitted == 9 and fitted == Porch.now.ice.row.size(), "all %d bench icicles fit their paw targets" % fitted)
	expect(triangles > 0 and triangles < 4000, "bench icicles share a small triangle budget (%d tris)" % triangles)
	var total := 0
	for kind in 2:
		var trees := (garden.get_node("BareTree%d" % kind) as MultiMeshInstance3D).multimesh
		total += trees.instance_count
		var caster := garden.get_node("BoughShade%d" % kind) as MultiMeshInstance3D
		var shadows := caster.multimesh
		var matches := 0
		for i in mini(trees.instance_count, shadows.instance_count):
			if trees.get_instance_transform(i).is_equal_approx(shadows.get_instance_transform(i)): matches += 1
		var size := (shadows.mesh as ArrayMesh).surface_get_array_index_len(0)
		expect(matches == trees.instance_count and matches == shadows.instance_count
			and caster.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			and size > 0 and size < (trees.mesh as ArrayMesh).surface_get_array_index_len(0),
			"shadow limbs match %d trees without the fine twigs (%d tris)" % [matches, size / 3])
		expect(trees.mesh.get_surface_count() == 1 and trees.mesh.get_aabb().size.y > 3.0,
			"bare tree %d has a full crown on one bark surface" % kind)
	expect(total == Garden.BARE_SPOTS.size(), "all %d bare trees accounted for" % total)
	# Keep the close folded shoots on the two garden meshes. The distant
	# copies keep the simpler sprays, with the same three shared surfaces.
	var near := 0
	var placed := 0
	_fir_feet()
	_snow_contacts()
	var triangles_drawn := 0
	for kind in 3:
		var firs := (garden.get_node("Firs%d" % kind) as MultiMeshInstance3D).multimesh
		var mesh := firs.mesh as ArrayMesh
		var count := 0
		for i in mesh.get_surface_count(): count += mesh.surface_get_array_index_len(i) / 3
		if kind < 2: near += count
		placed += firs.instance_count
		triangles_drawn += count * firs.instance_count
		expect(firs.instance_count > 0 and mesh.get_surface_count() == 3 and count > 0
			and (firs.instance_count == 1 if kind < 2 else count * 4 < near),
			"fir %d shares wood, needles and snow across %d trees (%d tris)" % [kind, firs.instance_count, count])
	expect(placed == 17 and triangles_drawn < 150000,
		"all %d firs fit the geometry budget (%d tris before shadows)" % [placed, triangles_drawn])


## Sample the contact masks at the planted centres, soles of the gate
## posts and open routes. Only the picture runs read back GPU textures.
func _snow_contacts() -> void:
	var field := Porch.now.field
	var powder := field.material_override as ShaderMaterial
	var deck := powder.get_shader_parameter(&"deck_contact") as Texture2D
	var lawn := (garden.get_node(^"Snow") as MeshInstance3D).get_active_material(0) as ShaderMaterial
	var beds: Variant = lawn.get_shader_parameter(&"shrub_beds")
	var shrubs := lawn.get_shader_parameter(&"shrub_cover") as Texture2D
	if not expect(deck != null and deck.get_width() == field.nx and deck.get_height() == field.nz,
			"landing shade follows the snow grid"): return
	if not expect(beds is PackedVector4Array and beds.size() == 2 and shrubs != null,
			"two rows of shrubs share one shade map"): return
	var bytes := deck.get_width() * deck.get_height() + shrubs.get_width() * shrubs.get_height()
	if not World.args.has("pictures"): return
	var mask := deck.get_image()
	var cover := shrubs.get_image()
	expect(mask.get_format() == Image.FORMAT_R8 and cover.get_format() == Image.FORMAT_R8
			and bytes <= 96 * 1024, "both contact masks fit in 96 KiB (%d bytes)" % bytes)
	var bars := Porch.now.get_node(^"Bars") as MultiMeshInstance3D
	var mm := bars.multimesh
	var rail := (Porch.now.get_node(^"Rail") as MeshInstance3D).mesh as ArrayMesh
	var caps := (Porch.now.get_node(^"RailSnow") as MeshInstance3D).mesh as ArrayMesh
	var tris := caps.surface_get_array_index_len(0) / 3
	tris += (mm.mesh as ArrayMesh).surface_get_array_index_len(0) / 3 * mm.instance_count
	for s in rail.get_surface_count(): tris += rail.surface_get_array_index_len(s) / 3
	expect(mm.instance_count == 85 and mm.mesh.get_surface_count() == 1
			and caps.get_surface_count() == 1 and tris < 19000,
			"both rails, snow and %d balusters stay in budget (%d tris)" % [mm.instance_count, tris])
	var buried := 0
	var missed := 0
	for i in mm.instance_count:
		var box := (bars.transform * mm.get_instance_transform(i)) * mm.mesh.get_aabb()
		var centre := box.get_center()
		var cell := Vector2i(((Vector2(centre.x, centre.z) - field.from) / SnowField.CELL).round())
		var top := field.full[cell.y * field.nx + cell.x]
		if top > box.position.y + 0.01 and top < box.end.y - 0.03:
			buried += 1
			if mask.get_pixelv(cell).r < 0.20: missed += 1
	expect(buried > 0 and missed == 0, "shade at %d buried balusters (%d missing)" % [buried, missed])
	var at := func(p: Vector2) -> float:
		return mask.get_pixelv(Vector2i(((p - field.from) / SnowField.CELL).round())).r
	var pot := (Porch.now.get_node(^"PotSolid") as StaticBody3D).position
	var foot := Vector2(pot.x, pot.z)
	var rim: float = at.call(foot)
	expect(rim > 0.36 and rim < 0.55 and at.call(foot + Vector2.RIGHT * 0.32) < 0.01,
			"shade fades around the clay pot (%.3f at centre)" % rim)
	var gap := Vector2(Porch.X1, Porch.GATE)
	var offset := Vector2.DOWN * (Porch.GAP * 0.5)
	expect(at.call(gap - offset) > 0.30 and at.call(gap + offset) > 0.30 and at.call(gap) < 0.01,
			"posts shade the snow on both sides of the open ramp")
	var shade := func(p: Vector2) -> float:
		var row := int(p.y > 0.5 * (beds[0].y + beds[1].y))
		var bed: Vector4 = beds[row]
		var uv := (p - Vector2(bed.x, bed.y)) * Vector2(bed.z, bed.w) + Vector2(0.5, 0.5)
		if uv.x < 0 or uv.x >= 1 or uv.y < 0 or uv.y >= 1: return 0.0
		uv.y = (row + uv.y) * 0.5
		return cover.get_pixelv(Vector2i(uv * Vector2(cover.get_size()))).r
	var bushes := garden.get_node(^"Bushes") as MultiMeshInstance3D
	var grounded := 0
	for i in bushes.multimesh.instance_count:
		var p := (bushes.global_transform * bushes.multimesh.get_instance_transform(i)).origin
		if p.z < Porch.Z0 or p.z > Garden.FENCE.end.y: continue
		var amount: float = shade.call(Vector2(p.x, p.z))
		if amount > 0.40 and amount < 0.55: grounded += 1
	expect(grounded == 7, "shade under all %d reachable shrubs" % grounded)
	expect(shade.call(Vector2(1.4, 6.65)) < 0.01 and shade.call(Vector2(0, 10)) < 0.01,
			"steps and the route across the lawn stay clear")


## Keep the shadows on the two trees that can be approached. A change
## to the instance order should not cast shade in an empty part of the yard.
func _fir_feet() -> void:
	var lawn := (garden.get_node(^"Snow") as MeshInstance3D).get_active_material(0) as ShaderMaterial
	var beds: Variant = lawn.get_shader_parameter(&"fir_beds")
	var cover := lawn.get_shader_parameter(&"fir_cover") as Texture2D
	if not expect(beds is PackedVector4Array and beds.size() == 2 and cover != null,
			"the two playable firs share a single contact mask"): return
	var image: Image
	if World.args.has("pictures"): image = cover.get_image()
	for kind in 2:
		var firs := garden.get_node("Firs%d" % kind) as MultiMeshInstance3D
		var tree := firs.global_transform * firs.multimesh.get_instance_transform(0)
		var bed: Vector4 = beds[kind]
		expect(Vector2(tree.origin.x, tree.origin.z).distance_to(Vector2(bed.x, bed.y)) < 0.005 and bed.z > 0.0,
			"fir %d shade sits at the trunk" % kind)
		if image:
			var width := image.get_width() / 2
			var start := roundi(bed.w * image.get_width()) - width / 2
			var rim := 0.0
			var peak := 0.0
			for y in image.get_height():
				for x in width:
					var shade := image.get_pixel(start + x, y).r
					peak = maxf(peak, shade)
					if x == 0 or x == width - 1: rim = maxf(rim, shade)
			expect(peak > 0.05 and rim < peak * 0.1,
				"fir %d shade fades before the next patch (%.3f at edge, peak %.3f)" % [kind, rim, peak])


func _skyline(dusk: bool) -> void:
	var spot := World.light.lamps[&"porch"].light as SpotLight3D
	expect(spot != null and not spot.shadow_enabled and World.light.is_on(&"porch") == dusk,
		"unshadowed porch light %s" % ("on at dusk" if dusk else "off by day"))
	# Each house uses one window material for the whole facade. It keeps
	# the same random pattern of rooms when the clock brings the lamps on.
	var count := 0
	for i in Garden.NEIGHBOURS.size():
		var home := garden.get_node("Neighbour%d" % (i + 1)) as MeshInstance3D
		for surface in home.mesh.get_surface_count():
			var mat := home.mesh.surface_get_material(surface) as ShaderMaterial
			if not mat or mat.shader != preload("res://shaders/house/far_window.gdshader"): continue
			var share := float(mat.get_shader_parameter("lights"))
			if (dusk and share > 0.0 and share < 1.0) or (not dusk and is_zero_approx(share)):
				count += 1
			break
	expect(count == Garden.NEIGHBOURS.size(), "%d houses have %s" %
		[count, "some lit windows at dusk" if dusk else "unlit windows by day"])


## Both steps share a surface. Alpha selects the step, U continues round
## the side and V spans two courses. A default box UV would stretch one
## brick over the entire riser.
func _check_bricks(mesh: ArrayMesh) -> void:
	var lo := [Vector2(INF, INF), Vector2(INF, INF)]
	var hi := [Vector2(-INF, -INF), Vector2(-INF, -INF)]
	var brick_surfaces := 0
	for i in mesh.get_surface_count():
		var mat := mesh.surface_get_material(i) as ShaderMaterial
		if not mat or mat.shader != preload("res://shaders/goat/step_brick.gdshader"): continue
		brick_surfaces += 1
		var data := mesh.surface_get_arrays(i)
		var uvs: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
		var colors: PackedColorArray = data[Mesh.ARRAY_COLOR]
		for j in uvs.size():
			var step := roundi(colors[j].a)
			lo[step] = uvs[j].min(lo[step])
			hi[step] = uvs[j].max(hi[step])
	var wrapped := 0
	for i in 2:
		var corner := 0.5 * (7 + i)
		if lo[i].x < -corner and hi[i].x > corner and lo[i].y < 0.1 and hi[i].y >= 2.0: wrapped += 1
	expect(brick_surfaces == 1 and wrapped == 2, "two courses wrap both steps on one brick surface")


# Count the hedge once for every planted instance, then the one boxwood.
# Both plants use a separate UV domain for the dark mass under the leaves.
func _planting(shrubs: MultiMesh, fruit: MultiMesh, pot: ArrayMesh) -> void:
	var total := 0
	for row: Array in [["Bushes", shrubs.mesh, shrubs.instance_count],
			["Winterberry", fruit.mesh, fruit.instance_count], ["PotTree", pot, 1]]:
		var mesh := row[1] as ArrayMesh
		var leaves := 0
		var core := 0
		var valid := true
		for s in mesh.get_surface_count():
			total += mesh.surface_get_array_index_len(s) / 3 * int(row[2])
			var mat := mesh.surface_get_material(s) as ShaderMaterial
			if mat == null or not mat.shader.code.contains("#define SHRUB_LEAVES"): continue
			var data := mesh.surface_get_arrays(s)
			var uv: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
			var vertices: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
			var indices: PackedInt32Array = data[Mesh.ARRAY_INDEX]
			for j in range(0, indices.size(), 3):
				var a := indices[j]
				var b := indices[j + 1]
				var c := indices[j + 2]
				var blade := uv[a].x >= 0.0
				# Crossing zero would shade part of the same triangle as a leaf.
				if (uv[b].x >= 0.0) != blade or (uv[c].x >= 0.0) != blade: valid = false
				if not blade:
					core += 1
					continue
				leaves += 1
				var area := (vertices[b] - vertices[a]).cross(vertices[c] - vertices[a])
				if not area.is_finite() or area.length_squared() < 1e-16: valid = false
			for j in vertices.size():
				if uv[j].x < 0.0: continue
				if not uv[j].is_finite() or uv[j].x > 1.001 or uv[j].y < -0.001 or uv[j].y > 1.001: valid = false
				if not normals[j].is_finite() or normals[j].length_squared() < 0.9: valid = false
		if row[0] != "Winterberry":
			expect(valid and leaves > 0 and core > 0,
				"%s has whole blades and a separate shaded core (%d and %d tris)" % [row[0], leaves, core])
	expect(total <= 100000, "15 winter shrubs and the potted tree fit the planting budget (%d tris)" % total)


func _scenery() -> void:
	var front: Door = World.house.doors[&"front"]
	var leaf := front.get_node(^"Leaf") as MeshInstance3D
	var shape: CollisionShape3D
	for child in front.get_children():
		if child is CollisionShape3D and child.shape is BoxShape3D:
			shape = child
			break
	expect(front.locked and shape != null and is_equal_approx((shape.shape as BoxShape3D).size.z, Door.THICK)
		and leaf.mesh.get_surface_count() == 2, "the locked front leaf retains its depth and two finishes")
	var shrubs := (garden.get_node(^"Bushes") as MultiMeshInstance3D).multimesh
	var fruit := (garden.get_node(^"Winterberry") as MultiMeshInstance3D).multimesh
	_planting(shrubs, fruit, Porch.now.get_node(^"PotTree").mesh as ArrayMesh)
	var matched := 0
	for i in mini(shrubs.instance_count, fruit.instance_count):
		var at := shrubs.get_instance_transform(i)
		if (fruit.get_instance_transform(i).is_equal_approx(at)
				and (at * shrubs.mesh.get_aabb()).position.y <= garden.snow_level(at.origin.x, at.origin.z)):
			matched += 1
	expect(matched == shrubs.instance_count and matched == fruit.instance_count and matched == 15,
		"all %d shrubs rooted with their own berry sprays" % matched)
	var porch := Porch.now
	var seat := Vector3(Porch.X0 + 0.375, Porch.DECK, 7.02)
	var hit := World.ray(seat + Vector3.UP, seat)
	expect(not hit.is_empty() and hit.collider.name == &"BenchSeat" and World.surface(hit.collider) == &"snow",
		"paws land on snow in the middle of the bench")
	var lamps := (porch.lights.get_node(^"Bulbs") as MultiMeshInstance3D).multimesh
	expect(lamps.instance_count == 76, "76 porch bulbs share a mesh")
	for row: Array in [["Bushes", shrubs.mesh, 1], ["Winterberry", fruit.mesh, 2],
			["Arms", porch.snowman.get_node(^"Arms").mesh, 1], ["Face", porch.snowman.head.get_node(^"Face").mesh, 1],
			["PotTree", porch.get_node(^"PotTree").mesh, 3], ["Rail", porch.get_node(^"Rail").mesh, 2],
			["Deck", porch.get_node(^"Deck").mesh, 2], ["Bench", porch.get_node(^"Bench").mesh, 1], ["BenchSnow", porch.get_node(^"BenchSnow").mesh, 1],
			["Lantern", porch.lights.get_node(^"Lantern").mesh, 1], ["Bulb", porch.lights.get_node(^"Bulb").mesh, 1],
			["Wire", porch.lights.get_node(^"Wire").mesh, 1], ["Bulbs", lamps.mesh, 1]]:
		var mesh := row[1] as ArrayMesh
		var tris := 0
		for surface in mesh.get_surface_count(): tris += mesh.surface_get_array_index_len(surface) / 3
		expect(tris > 0 and mesh.get_surface_count() <= int(row[2]),
			"%s (%d surfaces, %d tris)" % [row[0], mesh.get_surface_count(), tris])


func _threshold(hour: String) -> void:
	# Use the same eye line through both ends of the day. The shrub near
	# the door has its own rotation and scale, shared by both plant layers.
	var bushes := garden.get_node(^"Bushes") as MultiMeshInstance3D
	var shrub := bushes.global_transform * bushes.multimesh.get_instance_transform(1)
	var centre := shrub.origin
	await sheet("garden_" + hour, [
		[centre + Vector3(-0.76, 0.20, 1.47), centre + Vector3.UP * 0.31, 45.0],
		[centre + Vector3(-0.11, 0.03, 0.79), centre + Vector3(0.02, 0.05, 0.43), 41.0],
		[centre + Vector3(-0.05, 0.68, 0.89), centre + Vector3(-0.02, 0.49, 0.29), 38.0],
		[Vector3(4.19, -0.18, 7.49), Vector3(3.77, garden.snow_level(3.77, 7.12), 7.12), 35.0],
		[Vector3(0.91, 0.24, 6.39), Vector3(1.28, 0.01, 5.90), 38.0],
		[Vector3(1.69, 0.16, 7.68), Vector3(1.39, -0.12, 6.42), 41.0]], 2, 680, 14)
	# The ramp is the first view of the shrub. Then follow its edge
	# from the snow line up to the tips of the bare fruiting stems.
	await sheet("sprigs_" + hour, [
		[Vector3(-1.04, -0.045, 7.47), centre + Vector3.UP * 0.24, 53.0],
		[centre + Vector3(-0.60, 0.035, 0.59), centre + Vector3(-0.31, 0.06, 0.30), 45.0],
		[centre + Vector3(-0.56, 0.57, 0.61), centre + Vector3(-0.22, 0.29, 0.25), 42.0],
		[centre + Vector3(0.31, 0.91, 0.68), centre + Vector3(0.02, 0.26, 0.05), 46.0],
		[centre + Vector3(-0.63, 0.39, 0.75), centre + Vector3(-0.04, 0.55, 0.09), 42.0],
		[centre + Vector3(0.52, 0.48, 0.72), centre + Vector3(0.14, 0.57, 0.13), 35.0]], 2, 704, 14)
	var pot := Vector3(-6.18, Porch.DECK, 5.62)
	await sheet("planter_" + hour, [
		[pot + Vector3(0.24, 0.24, 0.64), pot + Vector3(0, 0.22, 0.07), 44.0],
		[pot + Vector3(0.20, 0.39, 0.32), pot + Vector3(0.04, 0.31, 0.10), 37.0],
		[pot + Vector3(0.42, 0.52, 0.31), pot + Vector3(0.15, 0.51, 0.08), 34.0],
		[pot + Vector3(0.32, 0.90, 0.47), pot + Vector3(0, 0.64, 0), 42.0]], 2, 704, 14)
	# Compare the edge of the planted snow with clear ground and the
	# walking surface between the two rows of shrubs.
	var sprig := Vector3(3.84, garden.snow_level(3.84, 7.122), 7.122)
	var fallen := Vector3(0.015, garden.snow_level(0.015, 6.97), 6.97)
	await sheet("underfoot_" + hour, [
		[centre + Vector3(-0.51, -0.065, 1.07), centre + Vector3(0.01, -0.125, 0.39), 43.0],
		[Vector3(1.31, 0.15, 8.11), Vector3(1.37, -0.24, 6.38), 45.0],
		[sprig + Vector3(0.010, 0.149, 0.102), sprig, 41.0],
		[sprig + Vector3(0.118, 0.034, 0.112), sprig + Vector3.UP * 0.008, 34.0],
		[fallen + Vector3(-0.035, 0.042, 0.111), fallen + Vector3.UP * 0.006, 31.0],
		[pot + Vector3(0.385, 0.32, 0.388), pot + Vector3(0, 0.095, 0.055), 41.0]], 2, 704, 14)
	var gate := Vector3(Porch.X1, 0.0, Porch.GATE + Porch.GAP * 0.5)
	var high := gate + Vector3.UP * (Porch.DECK + Porch.RAIL)
	await sheet("handrail_" + hour, [
		[gate + Vector3(0.32, 0.17, -0.25), gate + Vector3(0, 0.08, 0.03), 42.0],
		[gate + Vector3(0.33, 0.20, 0.52), gate + Vector3(0, 0.085, 0.24), 42.0],
		[gate + Vector3(-0.45, 0.23, 0.92), gate + Vector3(0, 0.14, 0.48), 45.0],
		[high + Vector3(0.28, 0.14, -0.15), high + Vector3(0, 0.005, 0), 42.0],
		[high + Vector3(-0.15, 0.27, -0.16), high + Vector3(0, 0.01, 0.47), 39.0],
		[high + Vector3(0.53, -0.16, 0.17), high + Vector3(0, 0.01, 0.41), 42.0]], 2, 704, 14)
	await sheet("landing_" + hour, [
		[Vector3(-5.69, 0.23, 6.45), Vector3(-6.18, 0.30, 5.62), 49.0],
		[Vector3(-5.83, 0.28, 6.03), Vector3(-6.14, 0.28, 5.68), 40.0],
		[Vector3(-1.97, 0.93, 6.52), Vector3(-2.35, 0.83, 6.84), 36.0],
		[Vector3(-1.90, 0.16, 6.51), Vector3(-2.35, 0.15, 6.84), 43.0]], 2, 680, 14)


func _porch_details(hour: String) -> void:
	# Look in from the low side of the gate and the house wall. The camera
	# over the tray stays below the eave and clear of the landing rail.
	var post := Garden.FEEDER
	post.y = Garden.height(post.x, post.z)
	var tray := Transform3D(Basis(Vector3.UP, 0.4), post)
	await sheet("porch_" + hour, [
		[Vector3(-4.33, 0.28, 5.46), Vector3(-4.95, 0.45, 6.34), 61.0],
		[Vector3(-5.19, 0.74, 5.68), Vector3(-4.95, 0.69, 6.28), 46.0],
		[Vector3(-3.41, 0.32, 6.29), Vector3(-2.74, 0.19, 5.54), 44.0],
		[Vector3(-2.31, 1.14, 6.08), Vector3(-2.74, 1.13, 5.39), 35.0],
		[Vector3(-1.06, 0.04, 6.61), Vector3(-1.68, -0.22, 6.27), 49.0],
		[tray * Vector3(0.38, 1.587, -0.025), tray * Vector3(0.052, 1.441, 0.005), 36.0]], 2, 680, 16)
	# Inspect both forks against the sky and the steel strip that normally
	# sits under the snow. Lift just the mesh, leaving the rigid body alone.
	var blade := Porch.now.shovel.get_node(^"Looks") as MeshInstance3D
	var rest := blade.transform
	blade.global_position += Vector3(-0.26, 0.24, 0.15) # clear the rail beside the scoop
	var tool := blade.global_transform
	await sheet("joints_" + hour, [
		[Snowman.AT + Vector3(-0.36, 0.53, -0.46), Snowman.AT + Vector3(-0.38, 0.69, -0.05), 34.0],
		[Snowman.AT + Vector3(0.36, 0.58, -0.46), Snowman.AT + Vector3(0.38, 0.74, -0.05), 34.0],
		[tool * Vector3(-0.18, 0.12, 0.67), tool * Vector3(0, 0.164, 0), 36.0],
		[tool * Vector3(0.14, 1.24, 0.37), tool * Vector3(0, 1.245, 0), 35.0]], 2, 640, 14)
	blade.transform = rest


func _woodland(hour: String) -> void:
	# The climbing tree from the approach used in t_back_garden, then the
	# far side of the pickets from the fence and from the bird's flight.
	var tree := Vector3(2.9, garden.snow_level(2.9, 11.8), 11.8)
	var seed := Vector3(-3.84, garden.snow_level(-3.84, 14.96) + 0.47, 14.96)
	await sheet("woodland_" + hour, [
		[tree + Vector3(-0.27, 0.31, -0.68), tree + Vector3(0, 0.28, -0.14), 46.0],
		[seed + Vector3(0.27, 0.065, -0.44), seed, 40.0],
		[Vector3(1.74, -0.19, 11.17), Vector3(1.92, -0.52, 11.46), 39.0],
		[Vector3(10.42, -0.105, 9.89), Vector3(10.73, -0.275, 9.60), 35.0],
		[Vector3(1.1, 1.15, 15.31), Vector3(-40.0, 2.7, 42.5), 28.0],
		[Vector3(-1.2, 1.65, 12.2), Vector3(-51.0, 3.3, -12.0), 27.0]], 2, 680, 15)
