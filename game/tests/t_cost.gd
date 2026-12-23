extends Bench
## What the parts of the picture cost on the graphics card. Every part is switched off for a moment, all of them in turn, several rounds, and the smallest time counts,
## because other programs use the card too.   tools/gd.sh 120 --resolution 2560x1440 -- --auto=t_cost --hour=16.2   --view=2 (number of a t_shots view)   or --room=kitchen, with the cat and Robin in it
## From the live bench: t.say(await load("res://tests/t_cost.gd").compare(t, [["no dust", func(): dust.hide(), func(): dust.show()]]))
func go() -> void:
	var v: Array = load("res://tests/t_shots.gd").VIEWS[int(World.arg("view", "3")) - 1]
	if World.args.has("hour"): World.clock.set_time(float(World.arg("hour")))
	look(v[1], v[2], v[3])
	if World.args.has("room"):
		var rooms := load("res://tests/t_rooms.gd")
		v = rooms.VIEWS[World.arg("room")][1]
		look(v[0], v[1], v[2])
		rooms.bring(v[0], v[1])
	await World.light.settle()
	print(await compare(self, parts(self), int(World.arg("rounds", "6"))))
	print("bounce light, not counted above: %.2f ms" % await bounce(self))
	expect(true, "measured")


static func parts(t: Bench) -> Array:
	var l: HouseLight = World.light
	var e := l.env
	var dust: Node3D = l.get_node("Dust")
	var lamps := func(on: bool) -> void: for i in l.lamps: l.lamps[i].light.shadow_enabled = on
	var cat: Node3D = World.cat
	var robin: Node3D = World.human
	var with_cat := [["without cat", func() -> void: cat.hide(), func() -> void: cat.show()]] if cat else []
	var with_robin := [["without Robin", func() -> void: robin.hide(), func() -> void: robin.show()]] if robin else []
	return with_cat + with_robin + [
		["without dust", func() -> void: dust.hide(), func() -> void: dust.show()],
		["without mirror images", func() -> void: e.ssr_enabled = false, func() -> void: e.ssr_enabled = true],
		["without beams", func() -> void: e.volumetric_fog_enabled = false, func() -> void: e.volumetric_fog_enabled = true],
		["without corner shade", func() -> void: e.ssao_enabled = false, func() -> void: e.ssao_enabled = true],
		["without glow", func() -> void: e.glow_enabled = false, func() -> void: e.glow_enabled = true],
		["without lamp shadows", lamps.bind(false), lamps.bind(true)],
		["without sun and moon", func() -> void: l.sun.shadow_enabled = false; l.moon.shadow_enabled = false, func() -> void: l.sun.shadow_enabled = true; l.moon.shadow_enabled = true],
		["without garden", func() -> void: World.house.garden.hide(), func() -> void: World.house.garden.show()],
		["without smooth edges", func() -> void: t.get_viewport().msaa_3d = Viewport.MSAA_DISABLED, func() -> void: t.get_viewport().msaa_3d = Viewport.MSAA_4X],
	]


## The bounce light runs outside of the picture, so the engine does not count it. The picture is made so big that only the graphics card matters, then whole frames are compared.
static func bounce(t: Bench, rounds := 6) -> float:
	var vp := t.get_viewport()
	var old := vp.scaling_3d_scale
	var cap := Engine.max_fps
	Engine.max_fps = 0
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = 2.0
	var best := [1e9, 1e9]
	for r in rounds:
		for i in 2:
			World.light.bounce.paused = i == 1
			await t.wait(10)
			var t0 := Time.get_ticks_usec()
			await t.wait(60)
			best[i] = minf(best[i], (Time.get_ticks_usec() - t0) / 60000.0)
	World.light.bounce.paused = false
	vp.scaling_3d_scale = old
	Engine.max_fps = cap
	return best[0] - best[1]


## cases: [name, switch it, switch it back]. Returns a small table.
static func compare(t: Bench, cases: Array, rounds := 6, frames := 24) -> String:
	var vp := t.get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var cap := Engine.max_fps
	Engine.max_fps = 0
	var all := [["everything", func() -> void: pass, func() -> void: pass]] + cases
	var best := []
	var busy := []                   # time of the processor for drawing
	for c in all:
		best.append(1e9)
		busy.append(1e9)
	for r in rounds:
		for i in all.size():
			all[i][1].call()
			await t.wait(6)
			for f in frames:
				await t.wait(1)
				best[i] = minf(best[i], RenderingServer.viewport_get_measured_render_time_gpu(vp))
				busy[i] = minf(busy[i], RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu())
			all[i][2].call()
	Engine.max_fps = cap
	var out := ""
	for i in all.size(): out += "%-24s card %5.2f ms%s   processor %5.2f ms%s\n" % [all[i][0], best[i], "" if i == 0 else "   part %+.2f" % (best[0] - best[i]), busy[i], "" if i == 0 else "   part %+.2f" % (busy[0] - busy[i])]
	return out
