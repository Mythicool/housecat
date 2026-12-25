// Records the shaders that a walk through the living room does not draw: the porch with its snow, the ball, its trail, the roof. Runs in a page with --auto=t_page, see game/tests/t_page.gd. Called by tools/shaders_web.sh.
await send("Page.addScriptToEvaluateOnNewDocument", {source: RECORD}); await reload();
log("STUBBED ready:", await until("page bench", 250));
const step = async (what, code, wait = 1500) => { log(what, await gd(code)); await sleep(wait); };
await step("porch by day", `World.clock.set_time(12.5)
Porch.now.door.leaf.place(0.34)
World.cat.teleport(Vector3(-3.7, -0.05, 6.2), 0.0)
t.game_view()
t.say(Porch.is_out(World.cat.global_position))`, 3000);
await step("walk", `t.hold("forward")
await t.secs(1.5)
t.release("forward")
Porch.now.cat_in.coat = 1.0
Porch.now.shovel.shove(Porch.now.shovel.global_position + Vector3(0, 0.4, 0), Vector3(0, 0, 1.5))
Porch.now.roof.drop()`, 4000);
await step("ball", `World.cat.teleport(Vector3(-3.7, 0.88, 8.25), 0.0)
await t.secs(0.3)
t.hold("forward")
await t.secs(0.4)
World.cat.flop()
Porch.now.ball.start(World.cat)
await t.secs(3.0)
t.release("forward")
t.say(Porch.now.ball.gone)`, 2500);
await step("inside", `World.cat.teleport(Vector3(-3.7, 0.02, 3.4), 0.0)
Porch.now.cat_in.coat = 1.0
Porch.now.cat_in.shake()
await t.secs(1.5)`, 1500);
// Everything else that has a shader of its own: one square for each before the eye, and as a crowd what is thrown or spread. So no toy makes the page stand still when it appears for the first time.
await step("all others", `var eye = t.get_viewport().get_camera_3d()
var n = 0
var crowd = ["props/grain", "goat/bubble_wrap", "goat/suds", "goat/boot_print", "props/print", "props/claw_mark", "goat/shower_rain", "goat/geyser", "goat/soot_cloud"]
for folder in DirAccess.get_directories_at("res://shaders"):
	if folder in ["tex", "audio"]: continue
	for f in DirAccess.get_files_at("res://shaders/" + folder):
		var name_ = f.trim_suffix(".remap")
		if not name_.ends_with(".gdshader"): continue
		var s = load("res://shaders/" + folder + "/" + name_)
		if s == null: continue
		var m = ShaderMaterial.new()
		m.shader = s
		if s.get_mode() == Shader.MODE_CANVAS_ITEM and folder in ["ui", "goat"]:
			var r = ColorRect.new()
			r.size = Vector2(8, 8)
			r.material = m
			t.add_child(r)
			n += 1
		if s.get_mode() != Shader.MODE_SPATIAL or name_ == "shape.gdshader": continue
		var q = QuadMesh.new()
		q.size = Vector2(0.02, 0.02)
		var g = MeshInstance3D.new()
		g.mesh = q
		g.material_override = m
		eye.add_child(g)
		g.position = Vector3(n % 20 * 0.03 - 0.3, n / 20 * 0.03 - 0.1, -0.6)
		n += 1
		if (folder + "/" + name_.trim_suffix(".gdshader")) in crowd:
			var mm = MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = q
			mm.instance_count = 1
			var c = MultiMeshInstance3D.new()
			c.multimesh = mm
			c.material_override = m
			eye.add_child(c)
			c.position = g.position + Vector3(0, 0.2, 0)
await t.wait(12)
t.say("%d shaders" % n)`, 4000); await shot("all");
await fps(4); log("STUBBED walked");
