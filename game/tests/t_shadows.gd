extends Bench
## The cheap shadows of RoomShadows and MoverLamps: how many things are drawn, and that the picture is the same as with a shadow from every single piece.
##   Draws (any window size):   TAG=sh bash tools/gd.sh 60 --resolution 640x360 -- --auto=t_shadows --mods=core,gen,house,props,cat,human --hours=13,19
##   The same picture:          once with --only=look --name=new and once with --only=look --name=old --shadows=old, both with --mods=core,gen,house,props, then compare the sheets
const LIMIT := 2500
const ROOM_VIEWS := preload("res://tests/t_rooms.gd")


func go() -> void:
	var only := World.arg("only", "draws").split(",")
	if World.arg("moon") == "2": World.light.moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS          # as it was before 2026-12-23, for comparison
	for h in World.arg("hours", "13,19").split(","):
		World.clock.set_time(float(h))
		await World.light.settle(40)
		if only.has("draws"): await _draws(float(h))
		if only.has("look"): await _look(h)
		if only.has("who"): _who()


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
			for k in 8:
				await wait(1)
				seen = maxi(seen, RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME))
				dark = maxi(dark, RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME))
				tris = maxi(tris, RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME))
			expect(seen + dark < LIMIT, "%s, view %d at %s: %d draws, %d of them for shadows with %.1f M triangles" % [r, i, hour, seen + dark, dark, tris / 1e6])
			if seen + dark > LIMIT * 0.6: print("        drawn again by: ", _again())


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
