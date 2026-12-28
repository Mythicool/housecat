extends Node3D
## The snow beyond the porch. The mouse, the other cats and Smokey share the
## same stretched triangles as the view through the window.

const HOUSE_EDGE := Plan.BOUNDS.end.x + Plan.OUTER

var _garden: Garden
var _lawn: ShaderMaterial
var _crust: StaticBody3D
var _contact := PackedVector4Array()


func _ready() -> void:
	name = "BackGarden"
	_garden = World.house.garden
	_snow()
	_boundary()
	preload("res://src/goat/porch/garden_step.gd").make(self, _garden)
	preload("res://src/goat/porch/garden_ramp.gd").make(self, _garden)
	preload("res://src/goat/porch/garden_tracks.gd").make(self, _garden)
	_trees()
	_fir_shade()
	_shrub_shade()
	_feeder()
	preload("res://src/goat/porch/feeder_iron.gd").make(self, _garden)
	preload("res://src/goat/porch/bark_scars.gd").make(self, _garden)
	preload("res://src/goat/porch/woodline.gd").make(self, _garden)
	preload("res://src/goat/porch/winter_border.gd").make(self, _garden)
	preload("res://src/goat/porch/winter_floor.gd").make(self, _garden)
	preload("res://src/goat/porch/wood_store.gd").make(self, _garden)
	add_child(preload("res://src/goat/porch/feeder_guest.gd").new())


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
	_crust = ground
	_lawn = (_garden.get_node(^"Snow") as MeshInstance3D).get_active_material(0) as ShaderMaterial
	_contact.resize(5)
	ground.collision_layer = World.L_WORLD
	ground.collision_mask = 0
	ground.set_meta(&"surf", &"snow")
	ground.set_meta(&"paw_tracks", true)
	var c := CollisionShape3D.new()
	c.shape = skin
	ground.add_child(c)
	add_child(ground)


# CatMotion runs before us and pins the soles in world space. Follow those
# anchors even on a slope, with no extra casts and no second set of prints.
func _process(_dt: float) -> void:
	var cat := World.cat as Cat
	var motion: CatMotion = null
	if cat and cat.mode == Cat.Mode.GROUND and cat.floor_body == _crust and cat.is_on_floor():
		if not (cat.camera and cat.camera.current and cat.camera.eyes): motion = Toys.motion()
	if not motion or not motion.paws:
		if _contact[0] != Vector4.ZERO:
			_contact.fill(Vector4.ZERO)
			_lawn.set_shader_parameter(&"snow_contact", _contact)
		return
	var x := cat.get_global_transform_interpolated()
	var pads := motion.paws
	var body := Vector4(x.origin.x, x.origin.z, x.basis.z.x, x.basis.z.z)
	var changed := _contact[0] != body
	if changed: _contact[0] = body
	for i in 4:
		var sole := Vector4.ZERO
		if pads.state[i] == CatMotionPaws.DOWN:
			var p := pads.at[i]
			sole = Vector4(p.x, p.y, p.z, pads.load_[i])
		if _contact[i + 1] != sole:
			_contact[i + 1] = sole
			changed = true
	if changed: _lawn.set_shader_parameter(&"snow_contact", _contact)


func _boundary() -> void:
	var fence := Garden.FENCE
	var depth := fence.end.y - Porch.Z0
	var k := Kit.new()
	# Continue the existing fence around the corners with the same stock.
	# Reuse its material and both meshes, including the sloping snow caps.
	var wood := (_garden.get_node(^"Rails") as MeshInstance3D).mesh.surface_get_material(0)
	var boards := []
	var caps := []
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
			Garden._fence_bay(k, wood, Vector2(right - left, rise).length(), rise)
			var count := roundi((right - left) / Garden.PICKET_PITCH)
			for j in range(1, count):
				var offset := (right - left) * j / count
				var base := _garden.snow_level(left + offset, Porch.Z0) - 0.065
				var phase := (left + offset) * 15.3
				var height := lerpf(y, y + rise, j / float(count)) + 1.04 + 0.012 * cos(phase)
				var size := Vector3(1.0 + 0.035 * sin(phase), (height - base) / 1.10, 1.0)
				var tilt := Basis(Vector3.BACK, 0.014 * sin(phase * 1.6))
				var board := Transform3D(tilt.scaled_local(size), Vector3(left + offset, base, Porch.Z0 + 0.012))
				boards.append(board)
				var cover := 0.69 + 0.35 * sin(phase * 0.39) + 0.12 * cos(phase)
				if cover > 0.44:
					var pad := Basis.from_scale(Vector3(cover, cover, 0.76 + 0.30 * cover))
					if sin(phase) > 0.0: pad = Basis(Vector3.UP, PI) * pad
					caps.append(board * Transform3D(pad, Vector3.UP * 1.10))
	var pickets := (_garden.get_node(^"Fence") as MultiMeshInstance3D).multimesh.mesh
	var snow := (_garden.get_node(^"PicketSnow") as MultiMeshInstance3D).multimesh.mesh
	Kit.spread(self, "SidePickets", pickets, boards)
	Kit.spread(self, "SideCaps", snow, caps)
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


func _trees() -> void:
	for spot: Array in Garden.BARE_SPOTS:
		var p: Vector3 = spot[0]
		if p.z < Porch.Z0 or p.z > Garden.FENCE.end.y: continue
		var radius := (0.125 + 0.02 * int(spot[1])) * float(spot[2])
		_trunk(p, radius)
	for p: Vector3 in [Vector3(-11.4, 0, 13.4), Vector3(11.6, 0, 8.6)]:
		_trunk(p, 0.13)


func _fir_shade() -> void:
	# Each of the two near trees gets its own square of the same mask.
	# The fan vertices already follow the bent branches and drooping tips.
	const SIDE := 40
	const CENTRE := (SIDE - 1) * 0.5
	const SPAN := 3.6
	var cover := Image.create(SIDE * 2, SIDE, false, Image.FORMAT_R8)
	cover.fill(Color.BLACK)
	var beds := PackedVector4Array()
	for kind in 2:
		var tree := _garden.get_node("Firs%d" % kind) as MultiMeshInstance3D
		var mm := tree.multimesh
		var at := tree.global_transform * mm.get_instance_transform(0)
		var width := SPAN * at.basis.x.length()
		beds.append(Vector4(at.origin.x, at.origin.z, 1.0 / width, 0.25 + kind * 0.5))
		# Garden builds trunk, needles and snow in that order. Keep the
		# lowest height in each cell so overlapping sprays count only once.
		var tips: PackedVector3Array = mm.mesh.surface_get_arrays(1)[Mesh.ARRAY_VERTEX]
		var low := PackedFloat32Array()
		low.resize(SIDE * SIDE)
		low.fill(INF)
		var cell := width / SIDE
		for v: Vector3 in tips:
			if v.y > 0.85: continue
			var d := at.basis * v
			var x := floori(d.x / cell + 0.5 * SIDE)
			var z := floori(d.z / cell + 0.5 * SIDE)
			if x < 2 or z < 2 or x >= SIDE - 2 or z >= SIDE - 2: continue
			var i := x + z * SIDE
			low[i] = minf(low[i], at.origin.y + d.y)
		var shade := PackedFloat32Array()
		shade.resize(SIDE * SIDE)
		for i in low.size():
			if low[i] == INF: continue
			var p := at.origin + Vector3(i % SIDE - CENTRE, 0.0, i / SIDE - CENTRE) * cell
			var gap := low[i] - _garden.snow_level(p.x, p.z)
			var weight := 1.0 - smoothstep(0.0, 0.58, gap)
			if weight <= 0.0: continue
			# Spread the missing skylight over neighbouring snow, leaving
			# a feathered edge wherever a single branch touches down.
			for dz in range(-2, 3):
				for dx in range(-2, 3):
					var f := 1.0 - (dx * dx + dz * dz) * 0.125
					shade[i + dx + dz * SIDE] += f * f * weight
		for z in SIDE:
			for x in SIDE:
				var r := Vector2(x - CENTRE, z - CENTRE).length() * SPAN / SIDE
				if r >= 1.70: continue
				var core := 0.21 * (1.0 - smoothstep(0.04, 1.00, r)) + 0.13 * (1.0 - smoothstep(0.05, 0.32, r))
				var tips_above := shade[x + z * SIDE]
				var occlusion := 0.31 * tips_above / (tips_above + 2.2)
				var amount := core + occlusion * (1.0 - smoothstep(1.43, 1.70, r))
				cover.set_pixel(kind * SIDE + x, z, Color(amount, 0, 0))
	_lawn.set_shader_parameter(&"fir_beds", beds)
	_lawn.set_shader_parameter(&"fir_cover", ImageTexture.create_from_image(cover))


# Pack the bed by the house above the one by the fence. The open lawn
# between them needs no texels. Each texel covers five centimetres.
func _shrub_shade() -> void:
	const CELL := 0.05
	const RADIUS := 20
	const SIDE := 2 * RADIUS + 1
	var bushes := _garden.get_node(^"Bushes") as MultiMeshInstance3D
	var mm := bushes.multimesh
	var rows := [[], []]
	var bounds: Array[Rect2] = [Rect2(), Rect2()]
	for i in mm.instance_count:
		var at := bushes.global_transform * mm.get_instance_transform(i)
		var centre := Vector2(at.origin.x, at.origin.z)
		if centre.y < Porch.Z0 or centre.y > Garden.FENCE.end.y: continue
		var row := int(centre.y > (Garden.FENCE.end.y + Porch.Z0) * 0.5)
		if rows[row].is_empty(): bounds[row] = Rect2(centre, Vector2.ZERO)
		bounds[row] = bounds[row].expand(centre)
		rows[row].append(at)

	var data := mm.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
	var tips := PackedVector3Array()
	for i in points.size():
		# Omit the inner mesh and the high sprays. Keep the folded
		# shoulders of each low blade as well as its tip.
		if uv[i].x >= 0.0 and uv[i].y > 0.45 and points[i].y < 0.10: tips.append(points[i])

	var span := bounds[0].size.max(bounds[1].size)
	var size := Vector2i((span / CELL).ceil()) + Vector2i.ONE * (2 * RADIUS + 2)
	var cover := Image.create(size.x, 2 * size.y, false, Image.FORMAT_R8)
	cover.fill(Color.BLACK)
	var beds := PackedVector4Array()
	for row in 2:
		var centre := bounds[row].get_center()
		var extent := Vector2(size) * CELL
		beds.append(Vector4(centre.x, centre.y, 1.0 / extent.x, 1.0 / extent.y))
		var origin := centre - extent * 0.5
		for at: Transform3D in rows[row]:
			var root := (Vector2(at.origin.x, at.origin.z) - origin) / CELL
			var corner := Vector2i(root.floor()) - Vector2i.ONE * RADIUS
			var offset := corner + Vector2i(0, row * size.y)
			var local := root - Vector2(corner)
			var unit := CELL / at.basis.x.length()
			var shade := PackedFloat32Array()
			shade.resize(SIDE * SIDE)
			for tip: Vector3 in tips:
				var p := at * tip
				var gap := p.y - _garden.snow_level(p.x, p.z)
				var weight := 1.0 - smoothstep(0.0, 0.24, gap)
				if weight <= 0.0: continue
				# A low leaf screens the sky over a small patch, strongest
				# where it touches the snow. Taper smoothly across cells.
				var q := (Vector2(p.x, p.z) - origin) / CELL - Vector2(corner)
				for z in range(maxi(0, floori(q.y) - 2), mini(SIDE, floori(q.y) + 3)):
					for x in range(maxi(0, floori(q.x) - 2), mini(SIDE, floori(q.x) + 3)):
						var d := q - Vector2(x + 0.5, z + 0.5)
						var f := maxf(0.0, 1.0 - d.length_squared() / 6.25)
						shade[z * SIDE + x] += f * f * weight
			for z in SIDE:
				for x in SIDE:
					var d := Vector2(x + 0.5, z + 0.5) - local
					var r := d.length() * unit
					if r >= 0.80: continue
					var base := 0.48 * (1.0 - smoothstep(0.15, 0.70, r))
					var above := shade[z * SIDE + x]
					var edge := 0.34 * above / (above + 4.0) * (1.0 - smoothstep(0.64, 0.80, r))
					var pixel := offset + Vector2i(x, z)
					var amount := maxf(cover.get_pixelv(pixel).r, base + edge * (1.0 - 2.0 * base))
					cover.set_pixelv(pixel, Color(amount, 0, 0))
	_lawn.set_shader_parameter(&"shrub_beds", beds)
	_lawn.set_shader_parameter(&"shrub_cover", ImageTexture.create_from_image(cover))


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
