extends "res://tests/under_bench.gd"
## The first ten seconds: the velvet, the ball of yarn and its thread, the bunny, and small things that answer.
##   velvet   buttons lie where the folds meet, nobody floats or sinks         ball   one tap: it rolls, falls, and its thread shows the way
##   stuffed  nobody gets into the slide, from no side
##   free1 free2   twenty pushes from all sides: the bridge and the bellows stay free         cat_below   the ball comes down on a cat, and nobody has to rescue it
##   bunny    it sits there, gets a fright and is gone after ten seconds       small   a landing lets small things hop          clean   three visits leave nothing behind
##   look     pictures of the cushion, --view=held,near.. chooses (WIN=1)      film    the ten seconds, a picture every half second, --who=runs for a player who runs at once (WIN=1)

const Velvet := preload("res://src/under/welcome/velvet.gd")
const Ball := preload("res://src/under/welcome/ball.gd")
const Yarn := preload("res://src/under/welcome/thread.gd")
const Cloud := preload("res://src/under/sneeze/cloud.gd")

const VIEWS := {
	"turns": [Vector3(24.21, 3.19, 0.88), Vector3(24.53, 3.04, 1.16), 41.0],
	"nest": [Vector3(24.15, 2.49, 0.94), Vector3(24.68, 2.438, 1.41), 29.0],
	"bight": [Vector3(23.85, 3.67, 1.26), Vector3(23.96, 2.40, 0.97), 55.0],
	"tail": [Vector3(23.39, 2.51, 0.75), Vector3(23.64, 2.43, 0.59), 42.0],
	"ridge": [Vector3(23.77, 2.49, 1.91), Vector3(23.85, 2.42, 1.49), 35.0],
	"turn": [Vector3(24.44, 2.52, 0.73), Vector3(23.99, 2.41, 0.76), 41.0],
	"held": [Vector3(23.23, 2.62, 0.30), Vector3(33.23, 6.05, -0.40), 82.0], "slide": [Vector3(21.2, 3.9, 0.10), Vector3(24.6, 2.3, 0.0), 80.0],
	"near": [Vector3(24.35, 2.56, 0.62), Vector3(24.75, 2.40, 0.20), 50.0], "above": [Vector3(23.6, 4.2, 1.6), Vector3(24.0, 2.4, 0.0), 60.0],
	"button": [Vector3(23.95, 2.66, 0.50), Vector3(24.25, 2.36, 0.05), 45.0], "game": [Vector3(22.95, 2.95, 0.15), Vector3(26.0, 2.45, 0.0), 62.0],
	"found": [Vector3(23.52, 2.56, -0.66), Vector3(23.90, 2.40, -1.02), 42.0],
	"thread": [Vector3(23.35, 2.62, 0.35), Vector3(24.6, 2.6, 1.3), 60.0], "road": [Vector3(25.2, 3.4, 0.9), Vector3(31.0, 0.5, 4.6), 70.0]}

var welcome: Node3D


func go() -> void:
	# Take the resting views before the swat. The tests share one loaded cushion.
	if World.arg("only") != "" and wants(&"look"):
		await _look()
		game_view()
	for part: StringName in [&"velvet", &"stuffed", &"ball", &"free1", &"free2", &"cat_below", &"bunny", &"small", &"release", &"clean", &"film"]:
		if part == &"film" and World.arg("only") == "": continue          # needs a window
		if wants(part): await call("_" + part)


func _open(parts: Array) -> void:
	await there([&"bunnies"] if wants(&"bunny") or wants(&"clean") else parts)          # only the first call can choose, so that one has to know what comes later
	welcome = under.zone(&"overlook").get_node(^"Welcome")


func _cat() -> Cat: return World.cat as Cat


func _until(what: Callable, most: float) -> float:
	for i in int(most * 60.0):
		if what.call(): return i / 60.0
		await get_tree().physics_frame
	return -1.0


## The slide looks like a stuffed roll. When it was hollow, a cat that was thrown back by a sneeze landed in it, and the picture stayed black.
func _stuffed() -> void:
	await _open([&"none"])
	var hollow := []
	var q := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.08
	q.shape = ball
	q.collision_mask = World.SOLID
	for x: float in [20.7, 21.1, 21.5, 21.9, 22.3]:
		for z: float in [-1.15, -0.6, 0.0, 0.6, 1.15]:
			for y: float in [2.52, 2.7, 3.0, 3.3]:
				if y > lerpf(3.6, 2.6, (x - 20.7) / 1.6): continue          # above it
				q.transform.origin = Vector3(x, y, z)
				if under.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty(): hollow.append(q.transform.origin)
	expect(hollow.is_empty(), "the slide is solid inside: %d places are free %s" % [hollow.size(), hollow.slice(0, 4)])
	var cat := _cat()
	for way: Array in [["the north", Vector3(21.3, 2.42, -2.1), PI], ["the south", Vector3(21.3, 2.42, 2.1), 0.0], ["behind", Vector3(19.8, 2.42, 0.0), Under.EAST]]:
		cat.teleport(way[1], way[2])
		await secs(0.4)
		hold("forward")
		await secs(1.8)
		release("forward")
		var p := cat.global_position
		expect(p.y > 3.0 or p.x < 20.6 or p.x > 22.9 or absf(p.z) > 1.2, "who walks against it from %s stays outside: %.2f %.2f %.2f" % [way[0], p.x, p.y, p.z])


func _velvet() -> void:
	await _open([&"none"])
	var list := Velvet.buttons()
	expect(list.size() > 60, "%d buttons" % list.size())
	_cat().teleport(Vector3(24.03, 2.42, 0.0), Under.EAST)
	await secs(0.5)
	expect(absf(_cat().global_position.y - 2.4) < 0.02, "the cat stands on it at %.3f" % _cat().global_position.y)
	expect(welcome.velvet._dents[0].z > 0.0 or welcome.velvet._dents[1].z > 0.0, "and its paws press into it")
	var thread := welcome.ball.thread as MeshInstance3D
	var mat := thread.material_override as ShaderMaterial
	var uniforms := mat.shader.get_shader_uniform_list().map(func(u: Dictionary) -> String: return u.name)
	expect("weights" in uniforms and "dents" in uniforms and "pressed_near" in uniforms,
		"the yarn shader declares the cloth profile and its moving contacts")
	expect(mat.get_shader_parameter("weights") == welcome.velvet._weights and
		mat.get_shader_parameter("dents") == welcome.velvet._dents and
		mat.get_shader_parameter("pressed_near") == welcome.velvet.top.get_shader_parameter("pressed_near"),
		"yarn follows the cushion weights and the same paw prints")
	expect(thread.mesh.get_surface_count() == 1, "the thread, loose plies and hairs share one surface")
	var rolled := Ball._rolled
	var bounds := rolled.get_aabb()
	var old := AABB(Vector3(-0.038555, -0.00058, -0.038024) * Ball.TIMES,
		Vector3(0.07711, 0.077201, 0.076526) * Ball.TIMES)
	expect(bounds.position.distance_to(old.position) < 0.0001 and bounds.end.distance_to(old.end) < 0.0001,
		"the dense winding keeps the original ball dimensions %s" % bounds.size)
	expect(rolled.get_surface_count() == 2 and rolled.surface_get_array_len(1) == 160 * 6 * 4,
		"160 loops of fibre on the wound ball, two surfaces including the core")
	var ball: Ball = welcome.ball
	var dent: Vector4 = welcome.velvet._dents[7]
	var seat := Velvet.TOP + dent.w
	var low := INF
	for p: Vector3 in rolled.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		var point := ball._wool.global_transform * p
		if Vector2(point.x - dent.x, point.z - dent.y).length() < dent.z: low = minf(low, point.y)
	var before := low - (ball._wool.global_position.y - ball.body.global_position.y)
	expect(low < seat and low > seat - 0.04, "wool at rest, gap to the dent %.1f mm before, %.1f mm now" %
		[(before - seat) * 1000.0, (low - seat) * 1000.0])
	if World.arg("view").split(",").has("range"): await _velvet_range()
	_cat().acts.stop()
	print("  scripts: welcome %.3f ms" % (welcome.cost_usec / 1000.0))


func _velvet_range() -> void:
	var cloth: Velvet = welcome.velvet
	var top := cloth._cloth
	var shade := cloth.get_node("ClothShade") as MeshInstance3D
	expect(top.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and
		shade.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY and
		shade.mesh == cloth._distant and shade.material_override == cloth.top and
		shade.transform == top.transform and shade.custom_aabb == top.custom_aabb,
		"one shadow grid follows the same velvet folds and paw dents")
	var centre := top.global_position
	var near_count := cloth._fine.surface_get_array_index_len(0) / 3
	var far_count := cloth._distant.surface_get_array_index_len(0) / 3
	look(centre + Vector3(14.0, 7.0, 3.8), centre, 52.0)
	await wait(12)
	expect(top.mesh == cloth._distant and not cloth._fibres.visible and not cloth.stitches.visible,
		"across the hall the cloth uses %d triangles instead of %d" % [far_count, near_count])
	var distant := await picture(1160)
	# Let the same camera and material see both grids for comparison.
	welcome.set_process(false)
	cloth.detail(null)
	await wait(4)
	var fine := await picture(1160)
	welcome.set_process(true)
	paste("velvet_distance", [fine, distant], 1)
	look(centre + Vector3(14.0, 7.0, 3.8), centre, 52.0)
	await wait(4)
	look(VIEWS.button[0], VIEWS.button[1], VIEWS.button[2])
	await wait(10)
	expect(top.mesh == cloth._fine and cloth._fibres.visible and cloth.stitches.visible and top.material_override == cloth.top,
		"the fine grid, lint and thread return with the same velvet material")
	await snap("velvet_return")
	var button := Vector3.ZERO
	for v in Velvet.buttons():
		var p := Vector3(v.x, Velvet.BUTTON_Y + 0.029, v.y)
		if p.distance_to(VIEWS.button[1]) < button.distance_to(VIEWS.button[1]): button = p
	await sheet("button_detail", [[button + Vector3(0.095, 0.195, 0.064), button, 36.0],
		[button + Vector3(-0.128, 0.102, -0.185), button, 39.0]], 2, 650, 8)
	game_view()


## The weight of the falling strand can pull a point just inside the
## boxing. It must keep sliding down after impact.
func _lip() -> void:
	var piece := Yarn.new()
	var kept := true
	for depth: float in [0.025, 0.12, 0.323, 0.51, 1.67]:
		var p := Vector3(Yarn.EDGE + 0.002, Yarn.TOP - depth, 2.1)
		piece.lay(PackedVector3Array([p, p + Vector3.BACK * Yarn.STEP]))
		piece.poke(p, 0.2, Vector3.LEFT * 0.54)
		for frame in 96:
			piece._physics_process(1.0 / 60.0)
			var q := piece.at(0)
			kept = kept and q.x >= Yarn.EDGE - 0.0001 and q.y <= p.y + 0.0001 and q.y >= Yarn.FLOOR - 0.0001
		kept = kept and absf(piece.at(0).y - Yarn.FLOOR) < 0.001
	expect(kept, "five inward swings slide down the cushion and settle on the floor")
	var level := true
	for p: Vector3 in [Vector3(25.0, Yarn.FLOOR, 5.0), Vector3(24.0, Yarn.FLOOR, -4.0), Vector3(17.9, Yarn.FLOOR, 0.0)]:
		piece.lay(PackedVector3Array([p, p + Vector3.BACK * Yarn.STEP]))
		piece.poke(p, 0.1, Vector3.ZERO)
		for frame in 60: piece._physics_process(1.0 / 60.0)
		level = level and piece.at(0).distance_to(p) < 0.001
	expect(level, "the thread lies on the floor beyond both sides and the back of the cushion")
	piece.free()


## Exercise the simulation and the two rows sent to the renderer without
## disturbing the real thread which the paw is about to hit.
func _slack() -> void:
	var piece := Yarn.new()
	piece._image = Image.create(Yarn.MOST, 2, false, Image.FORMAT_RGBAF)
	var start := Vector3(26.2, Yarn.FLOOR, 1.3)
	var path := PackedVector3Array()
	for i in 96: path.append(start + Vector3.RIGHT * i * 0.072)
	piece.lay(path)
	piece.hold(piece.last())
	for i in 30:
		if piece.is_physics_processing(): piece._physics_process(1.0 / 60.0)
	var asleep := not piece.is_physics_processing()
	var next := piece.last() + Vector3.LEFT * 0.05
	piece.pay_out(next)
	var woke := piece.is_physics_processing()
	if woke: piece._physics_process(1.0 / 60.0)
	var texel := piece._image.get_pixel(piece.count - 1, 0)
	expect(asleep and woke and piece.count == path.size() and Vector3(texel.r, texel.g, texel.b).distance_to(next) < 0.0001,
		"a 50 mm move wakes the resting tip without unwinding another link")
	piece.let_go()
	for i in [4, 84]: piece.poke(piece.at(i), 0.12, Vector3.UP * 1.2)
	var lifted := true
	for frame in 90:
		if piece.is_physics_processing(): piece._physics_process(1.0 / 60.0)
		if frame == 3:
			for i in [4, 84]: lifted = lifted and piece.at(i).y > Yarn.FLOOR + 0.025
	var down := true
	for i in [4, 84]: down = down and absf(piece.at(i).y - Yarn.FLOOR) < 0.001
	expect(lifted and down, "two pokes 80 links apart both rise and fall back to the boards")
	piece.free()


## Sample the same Catmull-Rom rings as the tube shader. Over the steep
## shoulder, measure along the surface normal of the unfurrowed velvet.
func _roll(piece: Yarn) -> void:
	var least := INF
	var rings := 0
	var points := piece._drawn
	for j in range(1, piece.count - 2):
		if points[j].x < 25.09 or points[j].x > 25.60: continue
		for ring in Yarn.RINGS:
			var p := points[j].cubic_interpolate(points[j + 1], points[j - 1], points[j + 2], ring / float(Yarn.RINGS))
			# Below the top cord this profile ends. There the strand
			# can fall back against the narrower suitcase.
			if p.x < 25.19 or p.x > 25.50 or p.y < 1.996: continue
			var t := (p.x - 25.08) / 0.42
			var y := 2.416 - 0.42 * pow(t, 2.4)
			var slope := 2.4 * pow(t, 1.4)
			least = minf(least, (p.y - y) / sqrt(1.0 + slope * slope))
			rings += 1
	expect(rings >= 8 and least >= Yarn.THICK * 0.5,
		"%d rings follow the rounded shoulder, centre at least %.1f mm above the velvet" % [rings, least * 1000.0])


func _ball() -> void:
	_lip()
	_slack()
	await _open([&"none"])
	var b: Ball = welcome.ball
	var beside := Vector3(25.0, 0.5 + Ball.R, 5.0)
	expect(is_equal_approx(b._exit(beside, Vector3.LEFT).y, Yarn.FLOOR), "the loose end meets the ball on the floor beside the cushion")
	expect(b.state == Ball.NEST and b.middle().distance_to(Ball.LIES + Vector3.UP * Ball.R) < 0.05, "it lies in its hollow")
	b.rock(Vector3(0.24, 0, 0.24))
	await secs(2.5)
	expect(b.state == Ball.NEST, "it sways and stays: %s" % b.middle())
	_cat().teleport(Vector3(24.42, 2.42, 0.80), 0.0)
	_cat().yaw = atan2(-0.32, -0.66)
	await secs(0.4)
	var paw := _cat().get_node(^"Paw") as CatPaw
	paw.swatted.connect(func(what: Variant, _at: Vector3) -> void: print("  the paw has hit ", what))
	paw.swat(b.body)
	await secs(0.5)
	print("  paw: far %.2f, mode %d, cat %s looks %s, pushes %d" % [paw._touch_point(b.body).distance_to(paw._shoulder()), paw.mode, _cat().global_position, _cat().ahead(), b.pushes])
	var falls := await _until(func() -> bool: return b.state == Ball.FALLS, 8.0)
	expect(falls > 0.5, "one tap, and it goes over the edge after %.1f s at %s" % [falls, b.middle()])
	var lands := await _until(func() -> bool: return b.state == Ball.WAY, 4.0)
	expect(lands > 0.3, "it is on the floor %.1f s later" % lands)
	expect(b._wool.position.is_zero_approx(), "the winding is centred on the ball when it lands")
	var there_ := await _until(func() -> bool: return b.state == Ball.FREE, 20.0)
	expect(there_ > 1.0, "and at the foot of the tower after %.1f s: %s" % [there_, b.middle()])
	await secs(2.0)
	var t: Node = b.thread
	expect(t.count > 140 and t.at(0).distance_to(Vector3(23.62, 2.42, 0.6)) < 0.15, "its thread has %d points, the first one lies at %s, the last at %s" % [t.count, t.at(0), t.last()])
	var bad := 0
	for i in t.count: bad += int(t.at(i).y < 0.49 or t.at(i).y > 2.6 or i > 0 and t.at(i).distance_to(t.at(i - 1)) > 0.16)
	expect(bad == 0, "none of them has torn or sunk (%d)" % bad)
	if DisplayServer.get_name() != "headless":
		DirAccess.make_dir_recursive_absolute(dir.path_join("under"))
		for v: Array in [["road", Vector3(24.6, 3.5, 0.2), Vector3(31.0, 0.6, 4.4), 74.0], ["edge", Vector3(27.2, 1.5, 4.0), Vector3(25.4, 1.6, 2.2), 62.0]]:
			look(v[1], v[2], v[3])
			await wait(30)
			await snap("under/welcome_" + v[0])
		_roll(b.thread)
		var crossed := 0
		for i in t.count:
			var p: Vector3 = t.at(i)
			if p.y > 2.0 or p.x < 25.2: continue
			var gap := INF
			for j in range(t.count - 1):
				var first: Vector3 = t._drawn[j]
				var second: Vector3 = t._drawn[j + 1]
				for h: float in [1.996, 1.64]:
					var cord := Vector2(25.5, h)
					var near := Geometry2D.get_closest_point_to_segment(cord, Vector2(first.x, first.y), Vector2(second.x, second.y))
					gap = minf(gap, cord.distance_to(near) - 0.055 - t.THICK)
					if first.y >= h and second.y < h:
						var through := first.lerp(second, inverse_lerp(first.y, second.y, h))
						if through.x > cord.x and through.x < cord.x + 0.2 and absf(through.z) < 3.52:
							crossed |= 1 if h > 1.9 else 2
			expect(gap >= 0.0, "wool clears the two cushion cords by %.1f mm" % (gap * 1000.0))
			look(Vector3(25.97, 2.30, p.z + 0.61), Vector3(25.49, 2.03, p.z), 62.0)
			await wait(15)
			await snap("under/welcome_welt")
			break
		expect(crossed == 3, "the hanging thread passes both cords at the cushion edge")
		var start: Vector3 = t.at(4)
		var moved: int = t.poke(start, 0.18, Vector3(0.1, 1.7, 0.05))
		await secs(0.09)
		var twist := 0.0
		# Rebuild from the first point to catch a stale frame at the start
		# of the partial refresh. The packed image must agree all the way.
		t._frames(0)
		for i in t.count:
			var pixel: Color = t._image.get_pixel(i, 1)
			twist = maxf(twist, Vector3(pixel.r, pixel.g, pixel.b).distance_to(t._side[i]))
		expect(moved > 0 and t.at(4).y > start.y and twist < 1e-5,
			"a poke lifts the free coil and the twist agrees along the whole strand")
	print("  thread %.2f ms at its worst now, bodies asleep: %s" % [t.cost_usec / 1000.0, b.body.sleeping])


## Watch from the floor. Neither the ball nor the cat is on the deck on
## the first frame in which the hollow needs to disappear.
func _release() -> void:
	await _open([&"none"])
	var b: Ball = welcome.ball
	var cloth: Velvet = welcome.velvet
	var yarn := b.thread.material_override as ShaderMaterial
	b.home_again()
	_cat().teleport(Vector3(24.03, 2.42, 0.0), Under.EAST)
	await secs(0.5)
	var before: PackedVector4Array = cloth.top.get_shader_parameter("dents")
	expect(before[7].z > 0.0 and (before[0].z > 0.0 or before[1].z > 0.0), "paws and ball press the velvet together")
	_cat().teleport(Vector3(26.9, 0.52, 0.2), 0.0)
	b.rock(Vector3(0.82, 0.0, 0.28))
	var landed := await _until(func() -> bool: return b.state == Ball.WAY, 8.0)
	await wait(4)
	expect(landed > 0.0 and _cat().global_position.y < 1.0, "the cat leaves the cushion before the ball lands")
	for mat: ShaderMaterial in [cloth.top, yarn]:
		var dents: PackedVector4Array = mat.get_shader_parameter("dents")
		var clear := true
		for i in 8: clear = clear and dents[i] == Vector4.ZERO
		expect(clear and dents == cloth._dents, "%s releases the ball and paws, retaining the small props" %
			("velvet" if mat == cloth.top else "loose strand"))
	if DisplayServer.get_name() != "headless":
		look(Vector3(24.30, 2.73, 1.0), Vector3(25.42, 2.39, 2.0), 66.0)
		await wait(8)
		await snap("released")
		game_view()
	# A last small prop may fall after the cat and ball have both gone.
	# Check the scalar bounds too. Packed arrays can alias the CPU copy.
	var places: Array[Transform3D] = []
	for prop: Prop in welcome.small:
		places.append(prop.global_transform)
		prop.global_position = Vector3(27.5, 0.56, -0.4 * places.size())
		prop.reset_physics_interpolation()
	await wait(4)
	for mat: ShaderMaterial in [cloth.top, yarn]:
		expect(mat.get_shader_parameter("pressed_near") == Vector3.ZERO,
			"%s clears the pressure bounds after the last loose prop leaves" % ("velvet" if mat == cloth.top else "strand"))
	for i in places.size():
		var prop: Prop = welcome.small[i]
		prop.global_transform = places[i]
		prop.reset_physics_interpolation()


func _free1() -> void: await _tries(0)
func _free2() -> void: await _tries(10)


func _tries(from: int) -> void:
	await _open([&"none"])
	_cat().teleport(Vector3(23.0, 2.42, 0.0), 0.0)          # where it lands. Further west is the lower end of the slide
	var saved := _cat().rescues
	var b: Ball = welcome.ball
	var rng := RandomNumberGenerator.new()
	rng.seed = 40 + from
	var near_bridge := 9.0
	var near_bellows := 9.0
	var stuck := 0
	for i in 10:
		b.home_again()
		await get_tree().physics_frame
		b.body.sleeping = false
		b.body.linear_velocity = Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 10.0 + rng.randf()) * rng.randf_range(0.6, 2.6)
		for k in 200:
			await get_tree().physics_frame
			var at := b.middle()
			if at.y < 2.5: break
			if at.x > 24.0: near_bridge = minf(near_bridge, at.z - Ball.R - 0.78)
			near_bellows = minf(near_bellows, Vector2(at.x - 24.2, at.z + 2.35).length() - Ball.R - 0.38)
		stuck += int(b.middle().y > 2.5 and b.body.linear_velocity.length() < 0.2)
	expect(near_bridge > -0.02 and near_bellows > 0.8, "ten pushes: %.2f m from the bridge, %.2f m from the bellows" % [near_bridge, near_bellows])
	expect(stuck == 0, "%d of them got stuck on the cushion" % stuck)
	expect(_cat().rescues == saved, "and nobody had to rescue the cat beside it")


## It comes down on a cat that sleeps below the edge.
func _cat_below() -> void:
	await _open([&"none"])
	var b: Ball = welcome.ball
	var saved := _cat().rescues
	for i in 3:
		b.home_again()
		_cat().teleport(Vector3(26.1 + i * 0.25, 0.52, 2.2 + i * 0.2), 0.0)
		await secs(0.3)
		b._swatted(b.body, b.middle())
		await _until(func() -> bool: return b.state == Ball.WAY, 8.0)
		await secs(1.5)
		var off := b.middle() - _cat().global_position
		expect(_cat().rescues == saved and _cat().is_on_floor() and Vector2(off.x, off.z).length() > 0.45, "the ball has rolled off the cat: %.2f m beside it" % Vector2(off.x, off.z).length())


func _bunny() -> void:
	await _open([&"bunnies"])
	welcome._begins = true
	under.is_travelling = true
	await get_tree().physics_frame
	await get_tree().physics_frame
	under.is_travelling = false
	var b: Node3D = welcome.hello.bunny
	if not expect(b != null and b.global_position.distance_to(welcome.hello.SITS) < 0.25, "it sits at the end of the cushion"): return
	_cat().teleport(Vector3(24.03, 2.42, 0.0), Under.EAST)
	var farthest := [0.0]
	var gone := await _until(func() -> bool:
		if welcome.hello.bunny: farthest[0] = maxf(farthest[0], b.global_position.x)
		return welcome.hello.bunny == null, 14.0)
	expect(gone > 3.0 and gone < 10.0 and farthest[0] > 31.0, "it is gone after %.1f s, over the bridge up to x %.1f" % [gone, farthest[0]])


func _small() -> void:
	await _open([&"none"])
	await secs(1.0)
	var high := [0.0, 0.0, 0.0]
	var from: Array = welcome.small.map(func(p: Prop) -> float: return p.global_position.y)
	welcome.thump(Vector3(24.03, 2.4, 0.0), 1.0)
	for i in 90:
		await get_tree().physics_frame
		for k in 3: high[k] = maxf(high[k], welcome.small[k].global_position.y - from[k])
	expect(high.min() > 0.05, "coin, button and hair tie hop: %s" % [high.map(func(h: float) -> String: return "%.2f" % h)])
	expect(welcome.small.all(func(p: Prop) -> bool: return welcome.on_cushion(p.global_position)), "and stay on the cushion")
	_cat().teleport(Vector3(24.03, 2.42, 0.0), Under.EAST)
	await secs(0.6)
	var use := _cat().get_node_or_null(^"Use") as CatUse
	expect(use and use.words() == "Knead", "the cat may knead here: '%s'" % (use.words() if use else "?"))


func _clean() -> void:
	await _open([&"bunnies"])
	var counts: Array = []
	var seen := {}
	for i in 3:
		await secs(1.2)
		welcome.ball._swatted(welcome.ball.body, welcome.ball.middle())
		await secs(2.0)
		await home()
		expect(not welcome.is_visible_in_tree() and not welcome.can_process(), "asleep in the house")
		await secs(5.0)
		var lint := World.props.get_children().filter(func(n: Node) -> bool: return n is Grains).size()          # the game lets it lie for 45 s and takes it away itself
		var puffs := get_tree().root.find_children("*", "MeshInstance3D", true, false).filter(func(m: MeshInstance3D) -> bool: return m.mesh != null and m.mesh == Cloud._balls).size()          # it goes after 4.6 s of a visit, a bunny can make one at any time
		counts.append([get_tree().get_node_count() - lint - puffs, Props.all.size(), under.things.count()])
		var now := {}
		for n in get_tree().root.find_children("*", "", true, false):
			now[n.get_instance_id()] = n
			if i > 0 and not seen.has(n.get_instance_id()) and not n is Grains: print("  new since the last visit: ", n.get_path(), "  ", n.get_class())
		seen = now
		await under.enter(&"test")
		await wait(5)
		expect(welcome.ball.state == Ball.NEST and welcome.ball.middle().distance_to(Ball.LIES + Vector3.UP * Ball.R) < 0.06, "the ball is there again")
	expect(counts[1] == counts[2], "nothing is left over: nodes, loose things, sleeping things %s" % [counts])
	await home()


# --- pictures ---

func _look() -> void:
	DirAccess.make_dir_recursive_absolute(dir.path_join("under"))
	await _open([&"none"] if World.arg("parts") == "" else [])
	await TexBaker.finish()
	_cat().teleport(Vector3(24.03, 2.42, 0.0), Under.EAST)
	await secs(0.6)
	for n: String in VIEWS:
		if World.args.has("view") and not World.arg("view").split(",").has(n): continue
		look(VIEWS[n][0], VIEWS[n][1], VIEWS[n][2])
		await wait(40)
		await snap("under/welcome_" + n)


## From the moment when the eyes open. The player runs to the ball and taps it, or does nothing.
func _film() -> void:
	DirAccess.make_dir_recursive_absolute(dir.path_join("under"))
	await load_place([] if World.arg("parts") == "" else World.arg("parts").split(","))
	await under.build(true)
	await TexBaker.finish()
	welcome = under.zone(&"overlook").get_node(^"Welcome")
	game_view()
	under.visits = 0
	under.enter(&"sofa")
	await _until(func() -> bool: return under.inside and under.way_in.travel.eyes.amount < 0.999, 30.0)
	var runs := World.arg("who") == "runs"
	var list: Array[Image] = []
	var from := Engine.get_process_frames()
	for i in 20:
		while Engine.get_process_frames() - from < i * 30:
			await get_tree().process_frame
			if runs: _run_to_the_ball((Engine.get_process_frames() - from) / 60.0)
		list.append(await picture(480))
	paste("under/welcome_film_" + ("runs" if runs else "rests"), list, 5)
	release("forward")


func _run_to_the_ball(t: float) -> void:
	var b: Ball = welcome.ball
	if t < 1.3 or b.state == Ball.WAY or b.state == Ball.FREE: return
	var to := b.middle() - _cat().global_position
	to.y = 0.0
	_cat().driver = (func(c: Cat) -> void: c.wish = to.normalized() if to.length() > 0.80 and b.state == Ball.NEST else Vector3.ZERO)
	if to.length() <= 0.82 and b.state == Ball.NEST and Engine.get_process_frames() % 40 == 0: (_cat().get_node(^"Paw") as CatPaw).swat(b.body)
