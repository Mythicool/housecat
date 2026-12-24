extends RefCounted
## The screen of the game comes last: when it is there, the title opens.
static func steps() -> Array:
	return FirstDay.steps() + [{"at": 900, "name": "Sharpening the pencil", "run": func() -> void:
		var ui := Ui.new()
		World.ui = ui
		World.main.add_child(ui)
		await ui.warm_up()
		World.booted.connect(ui.begin, CONNECT_ONE_SHOT)}]
