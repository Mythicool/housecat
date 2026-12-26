extends RefCounted
## A field mouse lives in the snow beyond the porch.


static func steps() -> Array:
	return [{"at": 758, "name": "Following tiny tracks", "run": func() -> void:
		if World.cat and is_instance_valid(Porch.now) and World.house:
			World.stage.add_child(GardenHunt.new())}]
