extends RefCounted
## A contest over a patch of snow, well away from the cat at the window.


static func steps() -> Array:
	return [{"at": 756, "name": "Dividing up the garden", "run": func() -> void:
		if World.cat and is_instance_valid(Porch.now) and World.house:
			World.stage.add_child(GardenDuel.new())}]
