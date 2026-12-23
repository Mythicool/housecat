extends Bench
## The cheap shadows of RoomShadows and MoverLamps: how many things are drawn, and that the picture is the same as with a shadow from every single piece.
##   Draws (any window size):   TAG=sh bash tools/gd.sh 60 --resolution 640x360 -- --auto=t_shadows --mods=core,gen,house,props,cat,human --hours=13,19   --with=robin
##   The same picture:          once with --only=look --name=new and once with --only=look --name=old --shadows=old, both with --mods=core,gen,house,props, then compare the sheets
const LIMIT := 2500
const ROOM_VIEWS := preload("res://tests/t_rooms.gd")


func go() -> void:
	var only := World.arg("only", "draws").split(",")
	for h in World.arg("hours", "13,19").split(","):
		World.clock.set_time(float(h))
		await World.light.settle(40)
		if only.has("draws"): await _draws(float(h))
		if only.has("look"): await _look(h)


func _draws(hour: float) -> void:
	var vp := get_viewport().get_viewport_rid()
	Engine.max_fps = 0
	for r: String in ROOM_VIEWS.VIEWS:
		for i in [1, 0]:
			var v: Array = ROOM_VIEWS.VIEWS[r][i]
			look(v[0], v[1], v[2])
			_bring(v[0], v[1])
			await secs(0.6)                          # a room that is no longer seen stays for half a second
			var seen := 0
			var dark := 0
			for k in 8:
				await wait(1)
				seen = maxi(seen, RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME))
				dark = maxi(dark, RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME))
			expect(seen + dark < LIMIT, "%s, view %d at %s: %d draws, %d of them for shadows" % [r, i, hour, seen + dark, dark])


## In the game the cat is always before the camera, and the lamps near it draw their shadows in every picture. --with=robin brings Robin, too.
func _bring(from: Vector3, to: Vector3) -> void:
	var ahead := Vector3(to.x - from.x, 0.0, to.z - from.z).normalized()
	if World.cat: World.cat.teleport(Vector3(from.x, 0.03, from.z) + ahead * 0.9, atan2(-ahead.x, -ahead.z))
	if World.human and World.arg("with") == "robin": World.human.teleport(Vector3(from.x, 0.0, from.z) + ahead * 1.9, 0.0)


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
