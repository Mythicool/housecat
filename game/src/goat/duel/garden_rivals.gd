class_name GardenRivals
extends RefCounted
## Two neighbours. They share the player's meshes, with independent fur,
## eyes and motion. Neither borrows a cat from the window or the replay pool.

const NAMES := ["Maple", "Socks"]


static func make(parent: Node, which: int, start: Vector3, active := true) -> SecondCat:
	# Share the player's moving shadow layer. Registering another owner
	# of that layer with MoverLamps would also change the player's lights.
	var guest := SecondCat.new(&"garden", World.SEE_CAT, World.SEE_CAT)
	guest.name = NAMES[which]
	guest.big = 1.07 if which == 0 else 0.94
	guest.cat.size = guest.big
	if not active: guest.park()
	parent.add_child(guest)
	if active: guest.set_active(true)
	guest.ground = floor_at
	guest.put(start, PI * 0.5)
	guest.mood(0.5, 0.0, 0.0)
	guest.stepped.connect(_tracks)
	guest.landed.connect(_land)
	var body := guest.body
	body.collar = false
	body.powder = 0.08
	# RivalBody deliberately leaves copies in the player's colours. Give
	# the copies their own markings without changing the shared shaders.
	var coat: Dictionary = RivalBody.COAT if which == 0 else CatBody.COATS[&"tuxedo"]
	for m in body._mats:
		for k: String in coat: m.set_shader_parameter(k, coat[k])
	body._give(body.skin, {"skin_dark": coat.skin})
	body._give(body.nose, {"color": coat.nose, "rim": (coat.nose as Color).darkened(0.42)})
	if which == 0:
		for m in body._eye_mats:
			for k: String in RivalBody.IRIS: m.set_shader_parameter(k, RivalBody.IRIS[k])
	for part: String in RivalBody.FAR:
		var mesh := body.skel.get_node(part) as GeometryInstance3D
		mesh.visibility_range_end = RivalBody.FAR[part]
		mesh.visibility_range_end_margin = 0.3
	return guest


static func floor_at(x: float, z: float) -> float:
	return World.house.garden.snow_level(x, z) + 0.004


static func _tracks(at: Vector3, strength: float) -> void:
	if strength > 0.15 and World.props: SnowCat.puff(at, 3, 0.22, Vector3.ZERO)


static func _land(at: Vector3) -> void:
	if World.props: SnowCat.puff(at, 18, 0.95)
	Sfx.play(&"land_snow", at, -4.0, 1.1)
