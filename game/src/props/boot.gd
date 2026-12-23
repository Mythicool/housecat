extends RefCounted
## Boot steps of the loose things: the rooms have written their lists (Plan.loose), now everything becomes a real body.

static func steps() -> Array:
	return [
		{"at": 400, "name": "Putting mugs too close to the edge", "run": place},
		{"at": 520, "name": "Sharpening claws", "run": _cat_tools},
		{"at": 530, "name": "Practising accidents", "run": _practise},
	] + preload("res://src/props/set/boot.gd").steps()          # tree, robot, curtains ...


static func _cat_tools() -> void:
	var cat := World.cat as Cat
	if cat == null: return
	cat.bumped.connect(func(body: Object, _at: Vector3, _speed: float) -> void:
		if body is Prop: (body as Prop).touch(&"cat"))
	cat.add_child(CatPaw.new(cat))
	cat.add_child(CatMouth.new(cat))
	Uses.place()
	cat.add_child(CatUse.new(cat))
	World.props.add_child(Prints.new(cat))


static func place() -> void:
	World.props = Props.new()
	World.stage.add_child(World.props)
	var t := Time.get_ticks_msec()
	for l: Dictionary in Plan.loose:
		Props.make(l.kind, l.at, l.options, false)          # awake: everything finds its place while the other steps run
		if Time.get_ticks_msec() - t > 14:
			await World.get_tree().process_frame
			t = Time.get_ticks_msec()
	World.booted.connect(World.props.calm, CONNECT_ONE_SHOT)


## Every kind of mess is made once behind the loading screen. The first use of a shader costs 0.1 s, and nobody should notice that when the first glass breaks.
static func _practise() -> void:
	var at := Vector3(0.0, 0.4, -1.8)
	for kind: StringName in Spills.COUNT: Grains.template(kind, Spills.COUNT[kind], Spills.WIDE.get(kind, 0.17), 0.55, Spills.BODY.get(kind, 0.0))
	var list: Array[Node] = [Grains.heap(&"soil", at, Spills.COUNT[&"soil"], 0.2, 0.55, Vector3.ZERO, 0.2), Grains.burst(&"glass_dust", at, 3, 1.0)]
	var p := Puddle.new()
	p.kind = &"milk"
	World.props.add_child(p)
	p.begin(Vector3(at.x, 0.0, at.z), &"wood")
	p.add(p.global_position, 0.1, 0.0)
	list.append(p)
	ClawMarks.add(at, Vector3.FORWARD)
	for i in 3: await World.get_tree().process_frame
	ClawMarks.forget()
	for n in list: n.queue_free()
