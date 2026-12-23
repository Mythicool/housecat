extends RefCounted
## Robin gets up. The body is made or read from the cache first, then Robin stands in the kitchen in the clothes that fit the hour.

static func steps() -> Array:
	return [
		{"at": 600, "name": "Robin puts on wool socks", "run": func() -> void: HumanMake.parts()},
		{"at": 601, "name": "Robin comes to the kitchen", "run": make},
	]


static func make() -> void:
	var robin := Human.new()
	var at := _place()
	robin.transform = at
	World.stage.add_child(robin)
	World.human = robin
	robin.reset_physics_interpolation()
	robin.dress(World.clock.hour if World.clock else 9.0)
	MoverLamps.add(robin.body, World.SEE_HUMAN, 0.9)


## Before the sink, where one can look out of the window. Or --robin=x,z,degrees.
static func _place() -> Transform3D:
	var a := World.arg("robin").split_floats(",")
	if a.size() == 3: return Transform3D(Basis(Vector3.UP, deg_to_rad(a[2])), Vector3(a[0], 0.0, a[1]))
	if Plan.stations.has(&"sink"): return Transform3D((Plan.stations[&"sink"].at as Transform3D).basis.orthonormalized(), (Plan.stations[&"sink"].at as Transform3D).origin * Vector3(1, 0, 1))
	return Transform3D(Basis.IDENTITY, Vector3(-4.2, 0.0, -3.9))
