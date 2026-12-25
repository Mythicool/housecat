extends RefCounted
## Boot steps of what nobody will believe: the things in the walls. After everything that stands or hangs in the rooms.
static func steps() -> Array:
	return [
		{"at": 771, "name": "Believing nothing", "run": func() -> void: if World.human: WallRobin.add()},
		{"at": 772, "name": "Knocking on the walls", "run": func() -> void: if World.cat and World.props: World.stage.add_child(Ghosts.new())},
		{"at": 773, "name": "Hearing something", "run": func() -> void: if Ghosts.me: await Ghosts.me.warm_up()},
	]
