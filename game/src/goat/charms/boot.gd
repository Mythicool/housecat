extends RefCounted
## Boot steps of the lost bells and the charms. They come after everything that a bell can lie on, and after the toys.
static func steps() -> Array:
	return [
		{"at": 700, "name": "Teaching Robin new tricks", "run": CharmScenes.add_all},
		{"at": 790, "name": "Losing nine bells", "run": func() -> void: World.stage.add_child(LostBells.new())},
		{"at": 791, "name": "Hanging up charms", "run": func() -> void: World.main.add_child(Charms.new())},
		{"at": 792, "name": "Charging the fur", "run": func() -> void: await Charms.me.warm_up()},
		{"at": 905, "name": "Writing the names of nine cats", "run": func() -> void: Charms.me.write_on_screen()},
	]
