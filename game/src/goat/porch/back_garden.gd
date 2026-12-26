extends Node3D
## The snow beyond the porch. The mouse, the other cats and Smokey share the
## same stretched triangles as the view through the window.

const RAMP_RUN := 1.18
const RAMP_WIDTH := 0.81
const HOUSE_EDGE := Plan.BOUNDS.end.x + Plan.OUTER

var _garden: Garden


func _ready() -> void:
	name = "BackGarden"
	_garden = World.house.garden
	_snow()
	_boundary()
	_doorstep()
	_ramp()
	_trails()
	_trees()
	_feeder()


func _snow() -> void:
	# Keep the same diagonal as Kit.sheet, also used by Garden.snow_level.
	# The rest of the 180 m distant scenery must never enter the physics world.
	var a := _garden.snow_axis
	var faces := PackedVector3Array()
	var row := PackedVector3Array()
	for j in range(a.bsearch(Porch.Z0) - 1, a.bsearch(Garden.FENCE.end.y) + 1):
		var next := PackedVector3Array()
		for i in range(a.bsearch(Garden.FENCE.position.x) - 1, a.bsearch(Garden.FENCE.end.x) + 1):
			next.append(Vector3(a[i], Garden.height(a[i], a[j]), a[j]))
		for i in row.size() - 1:
			faces.append_array([row[i], row[i + 1], next[i + 1], row[i], next[i + 1], next[i]])
		row = next
	var skin := ConcavePolygonShape3D.new()
	skin.set_faces(faces)
	var ground := StaticBody3D.new()
	ground.name = "Crust"
	ground.collision_layer = World.L_WORLD
	ground.collision_mask = 0
	ground.set_meta(&"surf", &"snow")
	ground.set_meta(&"paw_tracks", true)
	var c := CollisionShape3D.new()
	c.shape = skin
	ground.add_child(c)
	add_child(ground)


func _boundary() -> void:
	var fence := Garden.FENCE
	var depth := fence.end.y - Porch.Z0
	var k := Kit.new()
	var wood := Garden.mat(&"oak", Color(0.67, 0.67, 0.66), 0.16)
	var white := PorchMake.snow()
	# Close the two runs beside the house. The rear and side pickets already
	# belong to Garden. Give all five stretches a stop above jumping height.
	for x: float in [fence.position.x, fence.end.x]:
		var edge := signf(x) * HOUSE_EDGE
		var width := absf(x - edge)
		Kit.solid(self, Vector3(0.12, 6, depth + 0.2), Vector3(x, 2, Porch.Z0 + depth * 0.5), &"wood", null, World.L_WORLD)
		Kit.solid(self, Vector3(width, 6, 0.12), Vector3((edge + x) * 0.5, 2, Porch.Z0), &"wood", null, World.L_WORLD)
		var bays := roundi(width / Garden.POST_SPAN)
		for i in bays:
			var left := minf(x, edge) + width * i / bays
			var right := left + width / bays
			var y := _garden.snow_level(left, Porch.Z0)
			var rise := _garden.snow_level(right, Porch.Z0) - y
			k.frame = Kit.put(left, y, Porch.Z0)
			Garden._fence_bay(k, wood, right - left, rise)
			var count := roundi((right - left) / Garden.PICKET_PITCH)
			for j in range(1, count):
				var offset := (right - left) * j / count
				var base := _garden.snow_level(left + offset, Porch.Z0) - y
				k.extrude([[-0.045, -0.07], [0.045, -0.07], [0.045, 0.98], [0.0, 1.06], [-0.045, 0.98]],
					0.024, Vector3(offset, base, 0.012), wood, 0.002, true)
				if j % 3 != 0:
					k.sphere(Vector3(0.031, 0.019, 0.022), Vector3(offset, base + 1.052, 0.012), white, 8)
	Kit.solid(self, Vector3(fence.size.x, 6, 0.12), Vector3(fence.get_center().x, 2, fence.end.y), &"wood", null, World.L_WORLD)
	# Leave the sloping sill clear, including the runners of a box sled.
	k.frame = Kit.HERE
	var brick := Garden.mat(&"brick", Color("9f8a7b"), 0.02)
	var slider: Dictionary = Plan.OPENINGS[&"porch"]
	for run: Vector2 in [Vector2(-HOUSE_EDGE, slider.from), Vector2(slider.to, HOUSE_EDGE)]:
		var footing := Vector3(run.y - run.x, 0.8, 0.22)
		var at := Vector3((run.x + run.y) * 0.5, -0.401, Porch.Z0 - 0.11)
		Kit.solid(self, footing, at, &"stone", null, World.L_WORLD).name = "Footing"
		k.box(footing, at, brick, 0.004)
	k.build(self, "SideFences")


## The visitor path reaches the front door at floor level. Leave the centre
## clear of snow and keep the raised stone lip outside the leaf's sweep.
func _doorstep() -> void:
	var door: Dictionary = Plan.OPENINGS[&"front"]
	var x := (float(door.from) + float(door.to)) * 0.5
	var stone := Garden.mat(&"brick", Color("ad9f98"), 0.03, 0.58)
	var edge := Garden.mat(&"", Color("888682"), 0.0)
	var snow := PorchMake.snow()
	var k := Kit.new()
	for i in 2:
		var y := -0.006 - 0.18 * i
		var wide := 1.46 + 0.18 * i
		var deep := 1.17 + 0.34 * i
		var mid := Vector3(x, y - 0.105, Porch.Z0 + deep * 0.5)
		var size := Vector3(wide, 0.21, deep)
		k.box(Vector3(wide, 0.17, deep), mid - Vector3.UP * 0.02, stone, 0.009)
		k.box(Vector3(wide + 0.024, 0.044, deep + 0.012), mid + Vector3.UP * 0.083, edge, 0.006)
		Kit.solid(self, size, mid, &"stone", null, World.L_WORLD)
		for side: float in [-1.0, 1.0]:
			var at := Kit.put(x + side * (wide * 0.5 - 0.082), y, Porch.Z0 + deep - 0.16)
			PorchMake.cushion(k, Vector3(0.215, 0.064, 0.35), at, snow, side + i)
	var mat := Vector3(x, 0.001, Porch.Z0 + 0.54)
	var rubber := Garden.mat(&"", Color("383533"), 0.0)
	var fibre := Garden.mat(&"oak", Color("c29666"), 0.0, 0.12)
	k.box(Vector3(0.91, 0.014, 0.54), mat, rubber, 0.005)
	for j in 28:
		k.tint = Color.WHITE.lerp(Color("bd9664"), 0.35 + 0.22 * sin(7.0 * j))
		k.box(Vector3(0.856, 0.009, 0.016), mat + Vector3(0, 0.011, (j - 13.5) * 0.017), fibre, 0.002)
	k.build(self, "Doorstep")
	Kit.solid(self, Vector3(0.91, 0.022, 0.54), mat + Vector3.UP * 0.004, &"carpet")
	var nest := Uses.Nest.new()
	nest.prompt = "Loaf on the doormat"
	nest.spot = Transform3D(Basis(Vector3.UP, PI), mat + Vector3.UP * 0.015)
	nest.put_on(self, mat + Vector3.UP * 0.05, 0.25)


func _ramp() -> void:
	var start := Vector3(Porch.X1 - 0.025, Porch.TREAD + 0.014, Porch.GATE)
	var end := Vector3(Porch.X1 + RAMP_RUN, 0, Porch.GATE)
	end.y = _garden.snow_level(end.x, end.z) - 0.015
	var span := start.distance_to(end)
	var basis := Basis(Vector3.BACK, atan2(end.y - start.y, end.x - start.x))
	var mid := Transform3D(basis, (start + end) * 0.5)
	# One plane underneath the planks keeps the paws from snagging in the gaps.
	Kit.solid(self, Vector3(span, 0.05, RAMP_WIDTH), mid * Kit.put(0, -0.025, 0), &"wood", null, World.L_WORLD).name = "Ramp"
	var k := Kit.new()
	k.frame = mid
	var oak := Garden.mat(&"oak", PorchMake.WOOD, 0.14)
	var dark := Garden.mat(&"oak", PorchMake.DARK, 0.35)
	var iron := Garden.mat(&"", Color("494746"), 0.03)
	var snow := PorchMake.snow()
	for side: float in [-1.0, 1.0]:
		k.box(Vector3(span, 0.112, 0.064), Vector3(0, -0.085, side * 0.30), dark, 0.005)
		k.box(Vector3(span, 0.084, 0.045), Vector3(0, -0.003, side * 0.39), dark, 0.005)
		PorchMake.cushion(k, Vector3(span, 0.042, 0.066), Kit.put(0, 0.039, side * 0.39), snow, side)
	for i in 10:
		var x := span * ((i + 0.5) / 10.0 - 0.5)
		k.tint = Color.WHITE.lerp(Color("d7cdba"), 0.5 + 0.5 * sin(i * 24.0))
		k.box(Vector3(span * 0.10 - 0.005, 0.038, 0.74), Vector3(x, -0.019, 0), oak, 0.003)
		k.tint = Color.WHITE
		for side: float in [-1.0, 1.0]:
			k.sphere(Vector3(0.006, 0.002, 0.006), Vector3(x, 0, side * 0.30), iron, 8)
			var lip := 0.085 + sin(i * 1.4 + side) * 0.042
			PorchMake.cushion(k, Vector3(span * 0.104, 0.037, lip), Kit.put(x, 0, side * (0.371 - lip * 0.5)), snow, x)
		# Damp paw marks from a quick visit up the path.
		var z := -0.13 + 0.07 * sin(i * 0.56)
		k.tint = Color("746b62")
		for side: float in [-1.0, 1.0]:
			k.sphere(Vector3(0.014, 0.001, 0.007), Vector3(x + 0.01, 0.001, z + side * 0.018), oak, 8)
			k.sphere(Vector3(0.009, 0.001, 0.006), Vector3(x - 0.014, 0.001, z + side * 0.008), oak, 8)
	k.build(self, "Walkway")


## The mouse runs for the feeder. Heavier tracks lead off across the lawn.
## Use a single batch for both trails. Keep prints off the porch and bushes.
func _trails() -> void:
	var k := Kit.new()
	var ice := Garden.mat(&"", Color("93a2b2"), 0.0)
	for trail in 2:
		var last := Vector3(-1.06, 0, Porch.GATE)
		for i in range(1, 25):
			var t := i / 24.0
			var p := Vector3(-1.06 - 0.55 * t + 0.16 * sin(PI * t), 0, Porch.GATE + 3.34 * t)
			if trail == 1:
				p = Vector3(-1.06 + 5.5 * t, 0, Porch.GATE + 2.94 * sin(t * 1.48))
				p.z += 0.042 if i % 2 == 0 else -0.042
			p.y = _garden.snow_level(p.x, p.z)
			var d := p - last
			var x := _garden.snow_level(p.x - 0.03, p.z) - _garden.snow_level(p.x + 0.03, p.z)
			var z := _garden.snow_level(p.x, p.z - 0.03) - _garden.snow_level(p.x, p.z + 0.03)
			var up := Vector3(x, 0.06, z).normalized()
			k.frame = Transform3D(Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, atan2(-d.x, -d.z)), p)
			k.tint = Color.WHITE.lerp(Color("bdc4d0"), 0.5 + 0.5 * sin(i * 5.3))
			if trail == 0:
				for side: float in [-1.0, 1.0]:
					k.sphere(Vector3(0.008, 0.003, 0.016), Vector3(0.021 * side, -0.001, -0.022), ice, 8)
					k.sphere(Vector3(0.006, 0.003, 0.008), Vector3(0.010 * side, -0.001, side * 0.012 + 0.021), ice, 8)
			else:
				k.sphere(Vector3(0.019, 0.004, 0.015), Vector3(0, -0.001, 0.008), ice, 8)
				for toe: float in [-1.5, -0.5, 0.5, 1.5]:
					k.sphere(Vector3(0.006, 0.003, 0.009), Vector3(toe * 0.014, -0.001, absf(toe) * 0.010 - 0.028), ice, 8)
			last = p
	k.build(self, "Tracks", Kit.HERE, false)


func _trees() -> void:
	for spot: Array in Garden.BARE_SPOTS:
		var p: Vector3 = spot[0]
		if p.z < Porch.Z0 or p.z > Garden.FENCE.end.y: continue
		var radius := (0.125 + 0.02 * int(spot[1])) * float(spot[2])
		_trunk(p, radius)
	for p: Vector3 in [Vector3(-11.4, 0, 13.4), Vector3(11.6, 0, 8.6)]:
		_trunk(p, 0.13)


func _trunk(p: Vector3, radius: float) -> void:
	var body := StaticBody3D.new()
	body.name = "Trunk"
	body.collision_layer = World.L_WORLD
	body.collision_mask = 0
	body.set_meta(&"surf", &"wood")
	body.set_meta(&"scratch", true)
	body.add_to_group(&"climbable")
	var c := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = 2.20
	c.shape = shape
	body.add_child(c)
	body.position = Vector3(p.x, _garden.snow_level(p.x, p.z) + 0.99, p.z)
	add_child(body)


func _feeder() -> void:
	var p := Garden.FEEDER
	p.y = Garden.height(p.x, p.z)
	var at := Transform3D(Basis(Vector3.UP, 0.4), p)
	Kit.solid(self, Vector3(0.076, 1.45, 0.076), at * Kit.put(0, 0.70, 0), &"wood")
	Kit.solid(self, Vector3(0.4, 0.26, 0.32), at * Kit.put(0, 1.535, 0), &"wood")
	for side: float in [-1.0, 1.0]:
		var roof := Transform3D(Basis(Vector3.BACK, -Garden.FEEDER_PITCH * side), Vector3(0.105 * side, 1.709, 0))
		Kit.solid(self, Vector3(0.27, 0.046, 0.40), at * roof, &"snow")
