extends RefCounted
## Boot steps of the core. Every module folder src/<module>/ has a boot.gd like this one.
## at: order (core 0, gen 100, house 200, furniture 300, props 400, cat 500, human 600, sim 700, audio 800, ui 900). name: words for the loading screen. run: may use await.
static func steps() -> Array:
	return [
		{"at": 0, "name": "Waking up", "run": func() -> void:
			Controls.build()
			World.clock = Clock.new()
			World.clock.name = "Clock"
			World.clock.hour = float(World.arg("hour", "7.6"))
			World.main.add_child(World.clock)
			World.main.add_child(Spells.new())},
		{"at": 705, "name": "Setting the alarm", "run": func() -> void:
			if World.sim: World.sim.get("keepers")["clock"] = World.clock},
	]
