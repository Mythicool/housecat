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
	expect(fresh._throws_now and not fresh._throws.is_empty() and fresh._throws.all(func(m: MeshInstance3D) -> bool: return m.top_level), "the shadow of the new %s stands still" % fresh.kind)
	count.call()
	for p in WAY: await bot.go(p, 0.35, true, 3.0)
	on[0] = false
	await wait(2)
	var draws: float = sum[1] / sum[0]
	var tris: float = sum[2] / sum[0]
	expect(draws < RUN_DRAWS and tris < RUN_TRIS, "the run in the evening: %d draws and %.1f M triangles in the average picture (at most %d and %.0f), %d pictures" % [draws, tris, RUN_DRAWS, RUN_TRIS, sum[0]])
	if draws >= RUN_DRAWS or tris >= RUN_TRIS: print("        drawn again by: ", _again())
	var slot := {}
	for room in World.house.get_children():
		if room is RestingShadows and room.room == &"living":
			for s in room._slots:
				if s.prop == lies: slot = s
	expect(slot.get("full", false) and not lies._throws_now, "the %s still shares its shadow before the push" % lies.kind)
	for p: Prop in [lies, fresh]:
		if p == fresh:
			# Exercise a manual wake even when the bowl settled first.
			var deadline := Engine.get_physics_frames() + 120
			while not p.rests() and Engine.get_physics_frames() < deadline: await World.drawn()
			expect(p.rests() and _evening_caster_follows(p, StirLamps.LIES), "the new mug sleeps on the resting layer before the push")
		var from := p.global_position
		p.shove(from + Vector3.UP * 0.03, Vector3(0.0, 0.05, 0.03) * maxf(p.mass / 0.3, 0.2))
		# A 2 mm push can be over well before frame 60. process_frame runs before the shadow scripts.
		var moved := 0.0
		var checked := 0
		var missed := 0
		var calm := {}
		for i in range(1, 61):
			await World.drawn()
			moved = maxf(moved, p.global_position.distance_to(from) * 1000.0)
			if moved < 0.5: continue  # RestingShadows tolerates half a millimetre of trembling
			if p.rests() or RestingShadows.calm(p, calm): break
			checked += 1
			if not _evening_caster_follows(p, StirLamps.MOVES) or (p == lies and slot.get("full", true)):
				missed = i
				break
		var failure := ", missed picture %d" % missed if missed else ""
		expect(checked > 0 and missed == 0, "the %s shadow follows from the first moving picture (%.2f mm, %d checked%s)" % [p.kind, moved, checked, failure])
	await secs(5.0)
	expect(lies.rests() and lies.room == &"living" and not lies._throws_now and slot.get("full", false) and lies.global_transform.is_equal_approx(slot.at), "after a rest the %s is back in the shared shadow at its new position" % lies.kind)
	expect(fresh.rests() and _evening_caster_follows(fresh, StirLamps.LIES), "at rest the new mug keeps its own shadow at its new position")
	fresh.queue_free()


func _evening_caster_follows(p: Prop, layer: int) -> bool:
	if not p._throws_now or p._throws.is_empty(): return false
	var at := p.global_transform.scaled_local(p.look.fit)
	for m in p._throws:
		var caster: MeshInstance3D = p._twins.get(m, m)
		if m.top_level or caster.top_level or not caster.is_visible_in_tree() or caster.mesh == null: return false
		if caster.layers != layer or caster.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF or not caster.global_transform.is_equal_approx(at): return false
	return true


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
	var has := func(id: StringName) -> bool: return World.light.lamps[id].light.visible and World.light.lamps[id].light.shadow_enabled and World.light.lamps[id].light.light_cull_mask & StirLamps.MOVES != 0
	var draw: Array = World.light.lamps.keys().filter(has)
	expect(stirs.things.has(box) and draw.has(&"ceiling_entry") and not draw.has(&"ceiling_living") and not draw.has(&"floor_lamp") and not draw.has(&"ceiling_kitchen"), "a parcel creeps in the entry, and only the lamps that light it draw again: %s" % [draw])
	expect(box._throws.all(func(m: MeshInstance3D) -> bool: return m.layers == StirLamps.MOVES and m.is_visible_in_tree()), "its shadow is on the layer of the moving things, its looks on layer %d" % (box.get_child(box.look.shapes.size()) as MeshInstance3D).layers)
	for i in 300:
		await wait(1)
		if box.rests() and box._throws[0].layers == StirLamps.LIES: break
	expect(box.rests() and box._throws.all(func(m: MeshInstance3D) -> bool: return m.layers == StirLamps.LIES), "at rest its shadow is on the layer of new things that lie still (%d)" % box._throws[0].layers)
	box.queue_free()
	var robin := World.human as Human
	robin.teleport(Vector3(-2.6, 0, 1.6), 0.0)
	robin.hands.take_broom(true)
	robin.mind.things.give(&"wand", 1)
	var in_hand: Array[Node] = robin.hands.broom.find_children("*", "GeometryInstance3D", true, false) + robin.mind.things.find_children("Wand*", "GeometryInstance3D", true, false)
	expect(in_hand.size() >= 2 and in_hand.all(func(g: GeometryInstance3D) -> bool: return g.cast_shadow == 0 or g.layers == World.SEE_HUMAN), "broom and wand are on the layer of Robin: %s" % [in_hand.map(func(g: GeometryInstance3D) -> String: return "%s %d" % [g.name, g.layers])])
	robin.hands.take_broom(false)
	robin.mind.things.clear()


func _draws(hour: float) -> void:
	var vp := get_viewport().get_viewport_rid()
	var rooms := World.house.view as VisibleRooms
	Engine.max_fps = 0
	for r: String in ROOM_VIEWS.VIEWS:
		for i in [1, 0]:
			var v: Array = ROOM_VIEWS.VIEWS[r][i]
			look(v[0], v[1], v[2])
			ROOM_VIEWS.bring(v[0], v[1])
			var seen := 0
			var dark := 0
			var tris := 0
			var peak := 0
			var split := 0
			var at := 0
			var totals := PackedInt32Array()
			var settled := 0
			var after := 0
			var linger := get_tree().create_timer(0.6, true, false, true)
			var awake := {}
			# Count the first draw after the camera moves, every release, and eight more
			# pictures after the last room leaves. A stuck release must fail the test.
			while settled < 8 and totals.size() < 600:
				await World.drawn()
				var visible := RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
				var shadows := RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
				var total := visible + shadows
				totals.append(total)
				if total > peak:
					peak = total
					split = visible
					at = totals.size()
				seen = maxi(seen, visible)
				dark = maxi(dark, shadows)
				tris = maxi(tris, RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME))
				if not _rooms_settled(rooms):
					settled = -2              # both shadow updates still count towards peak
					after = 0
				elif linger.time_left <= 0.0:
					settled += 1
					if settled > 0: after = maxi(after, total)
				for p in Props.all: if is_instance_valid(p) and not p.rests() and p._throws_now: awake["%s in %s" % [p.kind, p.room]] = true
			var ok := expect(peak < LIMIT and settled == 8 and after > 0 and after < LIMIT, "%s, view %d at %s: %d draws (%d visible + %d shadow) frame %d/%d, settled %d over %d frames" % [r, i, hour, peak, split, peak - split, at, totals.size(), after, maxi(settled, 0)])
			if not ok or World.arg("draw_trace") != "": print("        frame totals: ", totals)
			print("        independent peaks: %d visible + %d shadow = %d, %.1f M shadow triangles" % [seen, dark, seen + dark, tris / 1e6])
			if seen + dark > LIMIT * 0.6: print("        drawn again by: ", _again(), ", moved meanwhile: ", awake.keys(), ", moves now: ", await _moving())


func _rooms_settled(rooms: VisibleRooms) -> bool:
	for room: StringName in rooms._left:
		if rooms._left[room] > 0.0 and not rooms.seen.has(room): return false
	return true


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


## Everything that throws a shadow, is on no layer of a mover and changes its place, its box or its being there within four pictures.
func _moving() -> Array:
	var movers: int = World.light.get_node("MoverLamps").movers.reduce(func(sum: int, m: Dictionary) -> int: return sum | int(m.bit), 0)
	var was := {}
	var found := {}
	for k in 4:
		for g: Node in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
			var i := g as GeometryInstance3D
			if i.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF or i.layers & movers: continue
			var now := [i.is_visible_in_tree(), i.global_transform, i.get_aabb(), i.custom_aabb, i.layers]
			if not now[0]: now = [false]
			if k > 0 and was.get(i) != now: found["%s (layer %d)" % [World.stage.get_path_to(i), i.layers]] = true
			was[i] = now
		await wait(1)
	return found.keys().slice(0, 12)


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
