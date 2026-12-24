extends RefCounted
## The judge of the nonsense comes after the rules (700) and before the screen (900), which shows what it says.
static func steps() -> Array:
	return [{"at": 720, "name": "Hiring a judge", "run": func() -> void: World.main.add_child(Tricks.new())}]
