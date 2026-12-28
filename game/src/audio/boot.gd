extends RefCounted
## The sounds are made in a thread of their own while the house is built (see Sfx). Here the game waits until they are ready and starts everything that sounds by itself.
static func steps() -> Array:
	return [{"at": 800, "name": "Tuning the purr", "run": func() -> void:
		while Sfx.bank and not Sfx.ready_: await World.get_tree().process_frame
		if Sfx.bank == null: return
		Sfx.run_lift = RunSounds.lift
		if World.cat: World.main.add_child(CatSounds.new(World.cat))
		World.main.add_child(Ambience.new())
		World.main.add_child(Music.new())
		World.main.add_child(RunSounds.new())}]
