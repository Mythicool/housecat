extends RefCounted
## The rules come after the cat and Robin, because they watch both.
static func steps() -> Array:
	return [{"at": 700, "name": "Making plans", "run": func() -> void:
		var s := Sim.new()
		World.sim = s
		World.main.add_child(s)}]
