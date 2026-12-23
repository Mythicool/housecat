extends RefCounted
## Boot steps of the loose things: the rooms have written their lists (Plan.loose), now everything becomes a real body.

static func steps() -> Array:
	return [
		{"at": 400, "name": "Putting mugs too close to the edge", "run": place},
		{"at": 520, "name": "Sharpening claws", "run": _cat_tools},
	]


static func _cat_tools() -> void:
	var cat := World.cat as Cat
	if cat == null: return
	cat.bumped.connect(func(body: Object, _at: Vector3, _speed: float) -> void:
		if body is Prop: (body as Prop).touch(&"cat"))
	cat.add_child(CatPaw.new(cat))
	cat.add_child(CatMouth.new(cat))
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
