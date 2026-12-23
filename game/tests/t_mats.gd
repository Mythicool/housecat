extends Bench
## Shows the materials: a ball, a block and a flat piece of each, in the light of a window from the side.  --only=oak,velvet
func go() -> void:
	studio(World.stage)
	var list: Array = Mats.LIST.keys()
	if World.arg("only") != "": list = Array(World.arg("only").split(","))
	for k in list.size(): add_sample(list[k], place(k))
	await TexBaker.finish()
	await wait(20)
	await shoot(self, "mats", list.size())
	expect(TexBaker._queue.is_empty(), "%d materials" % list.size())


## One picture per row of six, two rows of pictures side by side.
static func shoot(t: Bench, file: String, count: int, width := 760) -> void:
	var views := []
	for r in ceili(count / 6.0): views.append([place(r * 6) + Vector3(1.55, 0.62, 1.32), place(r * 6) + Vector3(1.55, 0.09, 0.0), 0.0])
	var list: Array[Image] = []
	for v: Array in views:
		t.look(v[0], v[1], 34.0)
		t.eye.keep_aspect = Camera3D.KEEP_HEIGHT
		t.eye.position += (v[0] - v[1]).normalized() * 1.2
		await t.wait(10)
		var i := await t.picture(width * 2)
		list.append(i.get_region(Rect2i(0, i.get_height() * 24 / 100, i.get_width(), i.get_height() * 52 / 100)))
	t.paste(file, list, 1)


static func place(k: int) -> Vector3:
	return Vector3((k % 6) * 0.62 + (k / 6) * 6.0, 0.0, 0.0)


static func studio(root: Node3D) -> void:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.35, 0.38, 0.42)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.82, 0.95)
	e.ambient_light_energy = 0.35
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.ssao_enabled = true
	var w := WorldEnvironment.new()
	w.environment = e
	root.add_child(w)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-24, 62, 0)
	l.light_color = Color(1.0, 0.93, 0.84)
	l.light_energy = 2.6
	l.shadow_enabled = true
	l.light_angular_distance = 1.0
	l.directional_shadow_max_distance = 8.0
	root.add_child(l)
	var g := MeshInstance3D.new()
	g.mesh = PlaneMesh.new()
	(g.mesh as PlaneMesh).size = Vector2(160, 40)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.42, 0.41, 0.40)
	g.material_override = m
	g.position.y = -0.001
	root.add_child(g)


static func add_sample(n: String, at: Vector3) -> void:
	var k := Kit.new()
	var m := Mats.of(n)
	k.sphere(0.13, at + Vector3(-0.12, 0.13, 0), m)
	k.box(Vector3(0.2, 0.2, 0.2), Kit.put(at.x + 0.14, 0.1, at.z - 0.04, 25), m, 0.006)
	k.box(Vector3(0.52, 0.02, 0.30), at + Vector3(0, 0.01, 0.36), m, 0.004)
	k.build(World.stage, n)
	var l := Label3D.new()
	l.text = n
	l.pixel_size = 0.0008
	l.position = at + Vector3(0, 0.03, 0.55)
	l.rotation_degrees.x = -60
	World.stage.add_child(l)
