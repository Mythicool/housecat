extends RefCounted
## Boot steps of the cat behind the glass. SecondCat (with RivalBody, SecondMotion and StandIn) is the body for everybody who needs a second cat.
## WindowCat brings Maple to the windows (RivalWay: the lane round the house), WindowDuel has the rules, StareDown is one contest, RivalScenes is Robin, Choir sings.


static func steps() -> Array:
	return [{"at": 757, "name": "Somebody looks in at the window", "run": func() -> void:
		if World.cat == null or World.house == null or World.props == null or not is_instance_valid(Porch.now): return
		RivalScenes.add_all()
		World.stage.add_child(WindowDuel.new())
		World.stage.add_child(Choir.new())}]
