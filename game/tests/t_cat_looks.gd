class_name CatLooks
extends CatBench
## How the cat looks while one plays: the real house, the camera of the game, four lights, standing, running, sitting. One sheet: <name>.jpg.
## And "gray" as a number: the same cat in the same place is painted like a matte card with the colour fur_color. In every light the coat as a whole
## must be as bright as the card (within 25 percent) and not warmer. In full sun the card itself is nearly white, there the coat has to stay below
## IN_SUN of the card and darker than SUN_MOST (0 black .. 1 white in the picture), or the gray cat turns into a white one.
## run:   TAG=looks bash tools/gd.sh 200 --resolution 1280x720 -- --auto=t_cat_looks --name=after      only some lights: --lights=0,2   no pictures: --only=card
##        QUIET=1 TAG=looks bash tools/gd.sh 90 --resolution 2560x1440 -- --auto=t_cat_looks --only=cost      what the cat costs on the graphics card in the house
##        ... --auto=t_cat_looks --coats      the other coats in three lights, from the side and from ahead at the height of a cat: coats.jpg
## From the live bench: await CatLooks.scene(t, 1) puts the cat into the kitchen, await CatLooks.card(t) measures it there.

## name, hour, place, yaw of the cat, pitch of the camera, fridge open
const LIGHTS := [
	["morning sun, living room", 9.2, Vector3(-3.35, 0.0, 2.55), 0.5, 0.42, false],
	["shade at noon, kitchen", 12.5, Vector3(-3.5, 0.0, -2.0), 0.6, 0.42, false],
	["lamps in the evening, living room", 20.0, Vector3(-3.0, 0.0, 1.5), 0.5, 0.42, false],
	["night at the refrigerator", 3.0, Vector3(-3.15, 0.0, -2.55), -1.35, 0.35, true],
]
const IN_SUN := [0.45, 0.75]
const SUN_MOST := 0.74
const NEAR := 0.25               ## how far the coat may be away from the card
const CARD := "shader_type spatial;
#include \"res://shaders/house/gi.gdshaderinc\"
uniform vec3 paint : source_color;
uniform float flat_ = 0.0;
void fragment() {
	vec3 p = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, n = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
	ALBEDO = flat_ > 0.5 ? vec3(0.0) : paint;
	EMISSION = flat_ > 0.5 ? paint * 40.0 : vec3(0.0);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	vec4 light_ = gi_irradiance(p, n);
	light_.rgb *= gi_shade(p, n);
	IRRADIANCE = light_;
	RADIANCE = vec4(0.0, 0.0, 0.0, light_.a);
}"


func go() -> void:
	var film: Array[Image] = []
	if World.args.has("coats"):
		await coats()
		return
	for i in LIGHTS.size():
		if World.arg("lights") != "" and not str(i) in World.arg("lights").split(","): continue
		await scene(self, i)
		if World.arg("only") == "cost":
			await cost(LIGHTS[i][0])
			continue
		var c := await card(self)
		if i == 0: expect(c.bright >= IN_SUN[0] and c.bright <= IN_SUN[1] and c.coat.g < SUN_MOST, "%s: the coat has %.2f of the brightness of the card and stays gray (%.2f)" % [LIGHTS[i][0], c.bright, c.coat.g])
		else: expect(absf(c.bright - 1.0) <= NEAR, "%s: the coat has %.2f of the brightness of the card" % [LIGHTS[i][0], c.bright])
		expect(c.warm <= 1.03, "%s: red to blue is %.2f of the card" % [LIGHTS[i][0], c.warm])
		if World.arg("only") == "card": continue
		for pose in ["stand", "run", "sit"]:
			await take(self, i, pose)
			film.append(await crop(self))
			get_tree().paused = false
			if pose == "sit": World.cat.acts.rest = &""
	if not film.is_empty(): paste(World.arg("name", "looks"), film, 3)


## Every coat in the house. None may be a black hole in the shade or white in the sun.
func coats() -> void:
	var film: Array[Image] = []
	var body: CatBody = World.cat.get_meta("body")
	for i in 3:
		await scene(self, i)
		for c: StringName in [&"solid", &"tabby", &"tuxedo"]:
			body.coat_name = c
			await place(self, i)
			var r := await card(self)
			expect(r.coat.g > 0.10 and r.coat.g < SUN_MOST, "%s, %s: brightness %.2f in the picture" % [c, LIGHTS[i][0], r.coat.g])          # the card cannot judge them, a tuxedo has two colours
			var o := World.cat.global_transform
			look(o * Vector3(-0.75, 0.28, -0.75), o * Vector3(0, 0.17, -0.03), 34.0)
			await wait(20)
			film.append(await picture(520))
	body.coat_name = &"gray"
	paste("coats", film, 3)


## The same picture with and without the cat. The shortest of many frames counts, because other programs only make frames longer.
func cost(what: String) -> void:
	get_tree().paused = true
	var body: CatBody = World.cat.get_meta("body")
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	Engine.max_fps = 0
	var best := [1e9, 1e9]
	for r in 5:
		for k in 2:
			body.visible = k == 0
			await wait(8)
			for f in 40:
				await wait(1)
				best[k] = minf(best[k], RenderingServer.viewport_get_measured_render_time_gpu(vp))
	body.show()
	get_tree().paused = false
	expect(best[0] - best[1] <= 2.0, "%s: the cat costs %.2f ms of %.2f ms at %s" % [what, best[0] - best[1], best[0], get_viewport().get_visible_rect().size])


## Clock, lamps and the standing cat for one of the lights.
static func scene(t: Bench, i: int) -> void:
	var l: Array = LIGHTS[i]
	t.get_tree().paused = false
	World.clock.set_time(l[1])
	var door: Leaf = World.house.find_child("FridgeDoor", true, false)
	if door and l[5]: door.open()
	elif door and door.amount > 0.0: door.close()
	await place(t, i)
	await World.light.settle()


static func place(t: Bench, i: int) -> void:
	var l: Array = LIGHTS[i]
	World.cat.acts.stir()                # or it sits down by itself, because nobody touches the keys
	World.cat.acts.rest = &""
	World.cat.teleport(l[2] + Vector3.UP * 0.01, l[3])
	World.cam.yaw = l[3] + 0.55          # a little from the side, as in play after a turn
	World.cam.pitch = l[4]
	World.cam.snap()
	t.game_view()
	await t.secs(0.7)


## Brings the cat into a pose and stops the game.
static func take(t: Bench, i: int, pose: String) -> void:
	t.get_tree().paused = false
	await place(t, i)
	if pose == "sit":
		World.cat.acts.rest = &"sit"
		await t.secs(1.5)
	elif pose == "run":
		World.cam.yaw = LIGHTS[i][3]
		t.hold("forward")
		t.hold("run")
		await t.secs(0.42)
	t.get_tree().paused = true
	t.release("forward")
	t.release("run")
	await t.wait(3)


## The part of the picture around the cat.
static func crop(t: Bench, wide := 0.5, out := 520) -> Image:
	var img := await t.picture(0)
	var body: CatBody = World.cat.get_meta("body")
	var m := t.get_viewport().get_camera_3d().unproject_position(body.skel.global_transform * body.skel.get_bone_global_pose(body.skel.find_bone("spine3")).origin)
	var w := int(img.get_width() * wide)
	var s := Vector2i(w, w * 3 / 4)
	var at := Vector2i(m) - s / 2
	at = at.clamp(Vector2i.ZERO, img.get_size() - s)
	img = img.get_region(Rect2i(at, s))
	img.resize(out, out * 3 / 4, Image.INTERPOLATE_LANCZOS)
	return img


## Compares the coat with the card. bright: mean brightness of the coat / of the card. warm: red to blue of the coat / of the card.
static func card(t: Bench) -> Dictionary:
	var was := t.get_tree().paused
	t.get_tree().paused = true
	var b: CatBody = World.cat.get_meta("body")
	var hide: Array[Node3D] = [b.nose, b.extras, b.bell, b.whisker_mesh]
	var fur: Array[Node3D] = [b.coat, b.hairs, b.down]
	var on := hide.map(func(n: Node3D) -> bool: return n.visible)
	for n in hide: n.hide()
	await t.wait(4)
	var coat := await t.picture(0)
	for n in fur: n.hide()
	for e in b._eyes: e.hide()
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = CARD
	var skin := b.skin.material_override
	b.skin.material_override = m
	m.set_shader_parameter("paint", (b.coat.material_override as ShaderMaterial).get_shader_parameter("fur_color"))
	await t.wait(4)
	var matte := await t.picture(0)
	m.set_shader_parameter("flat_", 1.0)                      # where is the cat? Once white, once black, without a halo
	var env: Environment = World.light.env
	var glow := env.glow_enabled
	env.glow_enabled = false
	m.set_shader_parameter("paint", Color.WHITE)
	await t.wait(3)
	var white := await t.picture(0)
	m.set_shader_parameter("paint", Color.BLACK)
	await t.wait(3)
	var black := await t.picture(0)
	env.glow_enabled = glow
	b.skin.material_override = skin
	for i in hide.size(): hide[i].visible = on[i]
	for n in fur: n.show()
	for e in b._eyes: e.show()
	t.get_tree().paused = was
	var sum := [Vector3.ZERO, Vector3.ZERO]
	var n := 0
	for y in range(0, coat.get_height(), 2):
		for x in range(0, coat.get_width(), 2):
			if white.get_pixel(x, y).g - black.get_pixel(x, y).g < 0.8: continue
			n += 1
			var a := coat.get_pixel(x, y).srgb_to_linear()
			var c := matte.get_pixel(x, y).srgb_to_linear()
			sum[0] += Vector3(a.r, a.g, a.b)
			sum[1] += Vector3(c.r, c.g, c.b)
	var lum := Vector3(0.2126, 0.7152, 0.0722)
	var k: Vector3 = sum[0] / maxf(n, 1)
	var c: Vector3 = sum[1] / maxf(n, 1)
	var out := {"bright": k.dot(lum) / maxf(c.dot(lum), 1e-5), "warm": (k.x / maxf(k.z, 1e-5)) / maxf(c.x / maxf(c.z, 1e-5), 1e-5), "points": n,
		"coat": Color(k.x, k.y, k.z).linear_to_srgb(), "card": Color(c.x, c.y, c.z).linear_to_srgb()}
	print("  card  coat #%s  card #%s  bright %.2f  warm %.2f  %d points" % [out.coat.to_html(false), out.card.to_html(false), out.bright, out.warm, n])
	return out
