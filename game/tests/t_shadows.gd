extends Bench
## The cheap shadows of RoomShadows and MoverLamps: how many things are drawn, and that the picture is the same as with a shadow from every single piece.
##   Draws (any window size):   TAG=sh bash tools/gd.sh 60 --resolution 640x360 -- --auto=t_shadows --mods=core,gen,house,props,cat,human --hours=13,19
##   The same picture:          once with --only=look --name=new and once with --only=look --name=old --shadows=old, both with --mods=core,gen,house,props, then compare the sheets
##   The evening run:           --only=run --mind with a window of any size. The cat runs through living room, hall and kitchen while two things tremble, and the average picture must stay cheap
##   Who is in which shadow:    --only=masks --mind, also without a window. Robin walks through three rooms and a parcel creeps in the entry
const LIMIT := 2500
const RUN_DRAWS := 1100.0        ## in the average picture of the run, shadows and all. Until 25 December one creeping pair of glasses made 2300 draws and 26 M triangles of it, by chance at every second start
const RUN_TRIS := 11.0           ## million triangles
const WAY: Array[Vector3] = [Vector3(-2.35, 0, 0.5), Vector3(-0.6, 0, 0.55), Vector3(1.4, 0, 0.6), Vector3(1.4, 0, -1.8), Vector3(-1.2, 0, -1.8), Vector3(-2.6, 0, -1.9), Vector3(-2.35, 0, -0.6)]
const ROOM_VIEWS := preload("res://tests/t_rooms.gd")


func go() -> void:
	var only := World.arg("only", "draws").split(",")
	if World.arg("moon") == "2": World.light.moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS          # as it was before 2026-12-23, for comparison
	if only.has("run"): await _evening()
	if only.has("masks"): await _masks()
	for h in World.arg("hours", "13,19").split(","):
		if not (only.has("draws") or only.has("look") or only.has("who")): break
		World.clock.set_time(float(h))
		await World.light.settle(40)
		if only.has("draws"): await _draws(float(h))
		if only.has("look"): await _look(h)
		if only.has("who"): _who()


## Things at rest that are kept awake (Robin leans on the table) tremble by thousandths of a millimetre. Here two do it on purpose: one that has its place in the shared shadow of its room and a new one that has none.
func _evening() -> void:
	World.set_state(&"playing")
	World.clock.running = false
	World.clock.set_time(19.0)
	await World.light.settle(40)
	var cat := World.cat as Cat
	var bot := CatBot.new(self)
	var lies: Prop = null
	for p in Props.all:
		if is_instance_valid(p) and p.rests() and not p._throws.is_empty() and not p._throws_now and p.room == &"living" and (lies == null or p.global_position.distance_to(WAY[1]) < lies.global_position.distance_to(WAY[1])): lies = p
	var fresh := Props.make(&"mug", Transform3D(Basis.IDENTITY, Vector3(-3.4, 0.005, -1.6)), {}, false)
	await secs(2.0)
	var on := [true]
	var sum := [0, 0.0, 0.0]
	var shake := func() -> void:
		while on[0]:
			await get_tree().process_frame
			for p: Prop in [lies, fresh]:
				if not is_instance_valid(p): continue
				p.sleeping = false
				p.global_position.y += 0.000002 if Engine.get_process_frames() % 2 else -0.000002
	var count := func() -> void:
		while on[0]:
			await RenderingServer.frame_post_draw
			sum[0] += 1
			sum[1] += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
			sum[2] += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1e6
	shake.call()
	cat.teleport(WAY[0] + Vector3.UP * 0.02, 0.0)
	await secs(3.0)
	expect(not lies._throws_now, "the trembling %s keeps its place in the shared shadow" % lies.kind)
	expect(fresh._throws_now and fresh._throws.all(func(m: MeshInstance3D) -> bool: return m.top_level), "the shadow of the new %s stands still" % fresh.kind)
	count.call()
	for p in WAY: await bot.go(p, 0.35, true, 3.0)
	on[0] = false
	await wait(2)
	var draws: float = sum[1] / sum[0]
	var tris: float = sum[2] / sum[0]
	expect(draws < RUN_DRAWS and tris < RUN_TRIS, "the run in the evening: %d draws and %.1f M triangles in the average picture (at most %d and %.0f), %d pictures" % [draws, tris, RUN_DRAWS, RUN_TRIS, sum[0]])
	if draws >= RUN_DRAWS or tris >= RUN_TRIS: print("        drawn again by: ", _again())
	for p: Prop in [lies, fresh]:                    # and when somebody pushes them, their shadows go along at once
		p.shove(p.global_position + Vector3.UP * 0.03, Vector3(0.0, 0.05, 0.03) * maxf(p.mass / 0.3, 0.2))
		var from := p.global_position
		for i in 60:
			await wait(1)
			if p.global_position.distance_to(from) > 0.01: break
		await wait(2)
		expect(p._throws_now and p._throws.all(func(m: MeshInstance3D) -> bool: return not m.top_level), "pushed, the %s throws its own shadow where it is (moved %.0f mm)" % [p.kind, p.global_position.distance_to(from) * 1000.0])
	await secs(5.0)
	expect(not lies._throws_now or lies.room != &"living", "after a rest the %s is back in the shared shadow" % lies.kind)
	fresh.queue_free()


## Until 26 December a lamp that gave Robin up drew them once more and then never again: their shape stayed on the wall. And a thing that crept made all lamps within reach draw everything, also those behind a wall.
func _masks() -> void:
	World.clock.running = false
	World.clock.set_time(19.0)
	await World.light.settle(40)
	var bits := World.SEE_CAT | World.SEE_HUMAN
	var frozen := {}
	var changes := 0
	var last := {}
	for w: Array in [[Vector3(-2.6, 0, -2.2), Vector3(-5.2, 0, -3.0)], [Vector3(-4.6, 0, 0.5), Vector3(-1.0, 0, 3.4)], [Vector3(1.4, 0, 4.0), Vector3(1.4, 0, -1.8)]]:
		look(Vector3(0.2, 0.35, -0.2), w[0], 64.0)
		for i in 100:
			World.human.teleport((w[0] as Vector3).lerp(w[1], i / 99.0), 0.0)
			await wait(1)
			for id: StringName in World.light.lamps:
				var l: Light3D = World.light.lamps[id].light
				if not l.visible: continue
				if l.shadow_caster_mask & bits & ~l.light_cull_mask: frozen[id] = true
				if last.get(id, l.light_cull_mask & bits) != l.light_cull_mask & bits: changes += 1
				last[id] = l.light_cull_mask & bits
	expect(changes > 4 and frozen.is_empty(), "Robin walks through three rooms, lamps take and leave them %d times. Lamps that keep their shape in the shadow afterwards: %s" % [changes, frozen.keys()])
	var stirs := (World.house.shadows as RoomShadows).stirs
	var box := Props.make(&"parcel", Transform3D(Basis.IDENTITY, Vector3(1.05, 0.02, 3.25)), {"size": Vector3(0.30, 0.22, 0.24)}, false)
	look(Vector3(1.4, 0.35, -0.8), box.global_position, 64.0)
	await secs(2.0)
	for i in 200:
		box.sleeping = false
		box.global_position.x += 0.001 if i % 2 else -0.001
		await wait(1)
		if i % 40 == 39: await secs(0.3)
	var has := func(id: StringName) -> bool: return World.light.lamps[id].light.visible and World.light.lamps[id].light.shadow_enabled and World.light.lamps[id].light.light_cull_mask & StirLamps.LAYER != 0
	var draw: Array = World.light.lamps.keys().filter(has)
	expect(stirs.things.has(box) and draw.has(&"ceiling_entry") and not draw.has(&"ceiling_living") and not draw.has(&"floor_lamp") and not draw.has(&"ceiling_kitchen"), "a parcel creeps in the entry, and only the lamps that light it draw again: %s" % [draw])
	expect(box._throws.all(func(m: MeshInstance3D) -> bool: return m.layers & StirLamps.LAYER != 0 and m.is_visible_in_tree()), "its shadow is on the layer of the moving things, its looks on layer %d" % (box.get_child(box.look.shapes.size()) as MeshInstance3D).layers)
	for i in 300:
		await wait(1)
		if box.rests() and not stirs.things.has(box): break
	expect(box.rests() and not stirs.things.has(box) and box._throws.all(func(m: MeshInstance3D) -> bool: return m.layers & StirLamps.LAYER == 0), "at rest its shadow belongs to the room again (layer %d)" % box._throws[0].layers)
	box.queue_free()


func _draws(hour: float) -> void:
	var vp := get_viewport().get_viewport_rid()
	Engine.max_fps = 0
	for r: String in ROOM_VIEWS.VIEWS:
		for i in [1, 0]:
			var v: Array = ROOM_VIEWS.VIEWS[r][i]
			look(v[0], v[1], v[2])
			ROOM_VIEWS.bring(v[0], v[1])
			await secs(0.6)                          # a room that is no longer seen stays for half a second
			var seen := 0
			var dark := 0
			var tris := 0
			var awake := {}
			for k in 8:
				await wait(1)
				for p in Props.all: if is_instance_valid(p) and not p.rests() and p._throws_now: awake["%s in %s" % [p.kind, p.room]] = true
				seen = maxi(seen, RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME))
				dark = maxi(dark, RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME))
				tris = maxi(tris, RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME))
			expect(seen + dark < LIMIT, "%s, view %d at %s: %d draws, %d of them for shadows with %.1f M triangles" % [r, i, hour, seen + dark, dark, tris / 1e6])
			if seen + dark > LIMIT * 0.6: print("        drawn again by: ", _again(), ", moved meanwhile: ", awake.keys())


## All things that throw a shadow of their own, by what they belong to. --only=who
func _who() -> void:
	var count := {}
	for g: Node in World.stage.find_children("*", "GeometryInstance3D", true, false):
		var i := g as GeometryInstance3D
		if i.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF or i is MeshInstance3D and (i as MeshInstance3D).mesh == null: continue
		var who := "alone"
		var n: Node = i
		while n != World.stage:
			if n is RigidBody3D or n is AnimatableBody3D or n.get_script() != null:
				who = (n.get_script() as Script).get_global_name() if n.get_script() and (n.get_script() as Script).get_global_name() != &"" else String(n.name).rstrip("0123456789")
				break
			n = n.get_parent()
		var near := i.get_aabb().size * i.global_basis.get_scale() if i is MeshInstance3D else Vector3.ZERO
		who = "%s in %s%s" % [who, Plan.room_at(i.to_global(i.get_aabb().get_center())), "" if i.is_visible_in_tree() else " (hidden)"]
		var draws := 1
		if i is MeshInstance3D: draws = (i as MeshInstance3D).mesh.get_surface_count()
		if near.length() < 0.15 and near != Vector3.ZERO: who += " small"
		count[who] = count.get(who, 0) + draws
	var names := count.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return count[a] > count[b])
	for w: String in names.slice(0, 45): print("  %4d  %s" % [count[w], w])


## The lamps that draw their shadows in every picture, and the loose things that move.
func _again() -> String:
	var list := []
	for m: Dictionary in World.light.get_node("MoverLamps").movers: list.append("%s %s" % [m.root.get_parent().name, m.own.keys()])
	var awake := Props.all.filter(func(p: Prop) -> bool: return is_instance_valid(p) and not p.rests())
	return "%s, awake: %s" % [", ".join(list), awake.map(func(p: Prop) -> String: return "%s in %s" % [p.kind, p.room])]


func _look(hour: String) -> void:
	for n: Node in [World.light.get_node("Dust")]: (n as Node3D).hide()          # it is somewhere else in every picture
	var list: Array[Image] = []
	for r: String in ROOM_VIEWS.VIEWS:
		for i in 2:
			var v: Array = ROOM_VIEWS.VIEWS[r][i]
			look(v[0], v[1], v[2])
			await secs(0.7)
			list.append(await picture(640))
	paste("%s_%s" % [World.arg("name", "new"), hour.replace(".", "_")], list, 4)
	expect(true, "the sheet is in " + dir)
