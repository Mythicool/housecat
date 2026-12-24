extends RefCounted
## Robin gets up. The body is made or read from the cache first, then Robin stands in the kitchen in the clothes that fit the hour.

static func steps() -> Array:
	return [
		{"at": 600, "name": "Robin puts on wool socks", "run": func() -> void: HumanMake.parts()},
		{"at": 601, "name": "Robin comes to the kitchen", "run": make},
		{"at": 602, "name": "Robin remembers where everything is", "run": func() -> void: if World.house: (World.human as Human).learn_house()},
		{"at": 790, "name": "Robin thinks about the day", "run": func() -> void: if World.house and (not World.is_test or World.args.has("mind")): (World.human as Human).wake_mind()},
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


## In the middle of the kitchen with a look out of the window: no cupboard is blocked, and the cat sees Robin from the living room. Or --robin=x,z,degrees.
static func _place() -> Transform3D:
	var a := World.arg("robin").split_floats(",")
	if a.size() != 3: a = PackedFloat64Array([-4.60, -3.20, 12.0])
	return Transform3D(Basis(Vector3.UP, deg_to_rad(a[2])), Vector3(a[0], 0.0, a[1]))
