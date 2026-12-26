extends "res://tests/under_bench.gd"
## Dust and the sneeze. The parts do not need each other:
##   --only=nose,blast,air,things,machines,walls,drifts,home,cross
##   --only=film with a window (WIN=1, --rate=60): the pictures. cost: with QUIET=1 on the computer of the user

const Blast := preload("res://src/under/sneeze/blast.gd")
const Giant := preload("res://src/under/giant.gd")
const OPEN := Vector3(27.8, 0.52, -8.9)          ## a free piece of floor

var part: Node3D
var words := []


func go() -> void:
	Bus.trick.connect(func(id: StringName, _w: String, _p: int, _at: Vector3) -> void: words.append(id))
	for n: StringName in [&"nose", &"blast", &"air", &"things", &"machines", &"walls", &"drifts", &"home", &"cross", &"film", &"cost"]:
		if n in [&"film", &"cost"] and World.arg("only") == "": continue
		if wants(n): await call("_" + n)


func _start() -> void:
	await there([&"sneeze"])
	part = under.part(&"sneeze")


func _cat() -> Cat: return World.cat as Cat


func _put(p: Vector3, yaw := 0.0, pitch := CatCamera.RESTING) -> void:
	var cat := _cat()
	cat.teleport(p, yaw)
	await ticks(3)
	cat.camera.yaw = yaw
	cat.camera.pitch = pitch
	part.filler.start(cat)
	part._calm_down()
	await ticks(8)


func ticks(n: int) -> void: for i in n: await get_tree().physics_frame


## Fills the nose and presses the key. Returns the speed right after the blast.
func _achoo(full: float) -> Vector3:
	var n: int = part.sneezes
	part.filler.full = full
	press("meow", 0.05)
	for i in 40:
		await get_tree().physics_frame
		if part.sneezes > n: break
	return part.last.v if part.sneezes > n else Vector3.ZERO


func _until_down(most := 5.0) -> void:
	await ticks(6)
	for i in int(most * 60.0):
		if _cat().mode == Cat.Mode.GROUND: break
		await get_tree().physics_frame


# --- the parts ---

func _nose() -> void:
	await _start()
	var cat := _cat()
	expect(is_equal_approx(cat.light_bones, 0.35), "soft air")
	await _put(OPEN)
	await secs(1.0)
	expect(part.nose < 0.01, "standing still fills nothing: %.3f" % part.nose)
	var floor_: float = part.dust_at(OPEN)
	var corner: float = part.dust_at(Vector3(19.0, 0.52, -24.0))
	expect(floor_ > 0.05 and corner > floor_, "the corners are dustier (%.2f) than the ways (%.2f)" % [corner, floor_])
	var at := Vector3(52.0, 0.52, 24.0)
	await _put(at, 0.0)
	hold("forward")
	await secs(1.5)
	release("forward")
	var walked: float = part.nose
	await _put(at, 0.0)
	hold("forward")
	hold("run")
	await secs(1.5)
	var ran: float = part.nose
	release("forward")
	release("run")
	# felt holds a belly, so the slide needs a smooth thing
	var board := Giant.block(under.place, Vector3(3.0, 0.3, 9.0), Vector3(30.0, 0.65, -9.6), &"wood")
	board.set_meta(&"dust", 1.0)
	await _put(Vector3(30.0, 0.82, -5.6), 0.0)
	hold("forward")
	hold("run")
	await secs(0.9)
	var fast: float = part.nose
	hold("sneak")
	await secs(0.9)
	release("sneak")
	release("forward")
	release("run")
	var slid: float = part.nose - fast
	board.queue_free()
	await _put(at, 0.0)
	cat.flop()
	hold("forward")
	await secs(1.5)
	release("forward")
	var rolled: float = part.nose
	cat.stunt.rise()
	expect(walked > 0.005 and ran > walked * 1.5 and slid > ran and rolled > ran * 2.0, "walk %.3f, run %.3f, slide %.3f, roll %.3f" % [walked, ran, slid, rolled])
	await _put(at)
	cat.teleport(at + Vector3.UP * 4.0, 0.0)
	await _until_down()
	await ticks(5)
	expect(part.nose > 0.1 and part.nose <= 0.3, "a fall of 4 m into dust: %.2f" % part.nose)
	await _put(at)
	await _achoo(0.2)
	expect(part.sneezes == 0, "below a quarter the key is only a meow")
	await _put(at)
	part.filler.full = 0.7
	var shown: int = part.face.tickles
	await secs(3.5)
	expect(part.face.tickles > shown and part.sneezes == 0, "it shows: %d times ah .. ah" % (part.face.tickles - shown))
	part.filler.full = 0.0
	part.coat = 0.0
	part.dust_on(1.0)
	expect(part.nose == 1.0 and part.coat == 1.0, "dust from above fills it")
	await secs(3.4)
	expect(part.sneezes == 0, "and one can hold it for a while")
	await secs(1.4)
	expect(part.sneezes == 1 and part.nose < 0.35, "then it comes by itself")
	await _until_down()
	await _put(Vector3(23.0, 2.42, 0.0))
	part.filler.full = 0.8
	press("groom", 0.05)
	await secs(2.4)
	expect(part.sneezes == 1 and part.nose == 0.0 and cat.acts.rest == &"groom", "washing ends it politely")
	await home()


func _blast() -> void:
	await _start()
	var cat := _cat()
	var before := 0.0
	var meows := [0]
	Bus.cat_meowed.connect(func(_k: StringName, _p: Vector3) -> void: meows[0] += 1)
	var line := []
	for full: float in [0.25, 0.4, 0.6, 0.8, 1.0]:
		await _put(Vector3(36.0, 0.52, -9.4), PI * 0.5)
		var from := cat.global_position
		var v := await _achoo(full)
		await ticks(1)
		var way := cat.velocity
		var most := way.length()
		expect(v.length() > before and most <= 11.0, "nose %.2f: %.1f m/s" % [full, most])
		expect(rad_to_deg(Vector3(v.x, 0, v.z).angle_to(-cat.ahead())) < 5.0 and rad_to_deg(v.angle_to(way)) < 5.0, "straight back, %.1f degrees off" % rad_to_deg(v.angle_to(way)))
		before = v.length()
		await _until_down()
		line.append("%.1f m" % Vector2(cat.global_position.x - from.x, cat.global_position.z - from.z).length())
		expect(part.nose < 0.3, "the nose is empty")
	print("  how far with the usual view: ", line)
	expect(words.has(&"under_rocket") and words.has(&"under_sneeze"), "both have their words: %s" % [words])
	expect(meows[0] == 0, "no meow comes with it")
	# the stick that turned the cat does not brake it
	await _put(Vector3(28.0, 0.52, -9.4), -PI * 0.5)
	hold("back")
	await secs(0.35)
	var from := cat.global_position
	await _achoo(1.0)
	await _until_down()
	release("back")
	expect(cat.global_position.x > from.x + 5.0, "with the stick held back the cat flies on ahead, %.1f m" % (cat.global_position.x - from.x))
	# looking down: up it goes
	await _put(OPEN, 0.0, CatCamera.LOWEST)
	var v := await _achoo(1.0)
	expect(rad_to_deg(v.angle_to(Vector3.UP)) < 14.0, "nose down, up it goes: %s" % v)
	var top := 0.0
	for i in 160:
		await get_tree().physics_frame
		top = maxf(top, cat.global_position.y)
	expect(top > 3.8, "%.1f m high" % (top - 0.5))
	expect(cat.rescues == 0, "no rescue")
	await home()


func _air() -> void:
	await _start()
	var cat := _cat()
	for pitch: float in [CatCamera.HIGHEST, -0.3, CatCamera.RESTING, 0.7, CatCamera.LOWEST]:
		await _put(Vector3(36.0, 14.0, -12.0), 0.8, pitch)
		var v := await _achoo(0.8)
		await ticks(1)
		expect(cat.mode == Cat.Mode.FALL and rad_to_deg(v.angle_to(-(part.last.way as Vector3))) < 5.0 and rad_to_deg(cat.velocity.angle_to(v)) < 5.0, "in the air, view %.1f: exactly away from the nose, %.1f m/s" % [pitch, v.length()])
		var n: int = part.sneezes
		part.filler.full = 1.0
		await press("meow", 0.05)
		await ticks(20)
		expect(part.sneezes == n, "only once before the paws touch something")
		part.filler.full = 0.0
		await _until_down()
	# a limp cat, a cat on a wall, a cat that sits
	await _put(OPEN)
	cat.flop()
	await secs(1.2)
	await _achoo(0.9)
	await ticks(3)
	expect(cat.mode == Cat.Mode.FLOP and cat.stunt.limp.linear_velocity.length() > 5.0, "without bones it flies like a sack: %.1f m/s" % cat.stunt.limp.linear_velocity.length())
	await secs(2.0)
	cat.stunt.rise()
	await _put(OPEN)
	press("rest", 0.05)
	await secs(0.5)
	await _achoo(0.5)
	expect(part.sneezes > 0 and cat.mode == Cat.Mode.FALL, "also from sitting")
	await _until_down()
	# twice
	words.clear()
	await _put(OPEN)
	await _achoo(1.0)
	await _until_down()
	part.dust_on(0.6)
	part._landed_in = 0.0
	await _achoo(0.6)
	expect(words.has(&"under_twice"), "twice: %s" % [words])
	expect(cat.rescues == 0, "no rescue")
	await home()


func _things() -> void:
	await _start()
	var cat := _cat()
	var got := []
	for a: Array in [[0.02, 0.06], [0.1, 0.08], [0.3, 0.10], [1.0, 0.14], [3.0, 0.20]]:
		await _put(OPEN, 0.0)
		var b := Props.make(&"dice", Transform3D(Basis.IDENTITY, OPEN + Vector3(0.0, 0.02, -1.1)), {"size": Vector3.ONE * float(a[1])})
		b.mass = a[0]
		await ticks(20)
		await _achoo(1.0)
		var fast := 0.0
		var ahead := 0.0
		for i in 8:
			await get_tree().physics_frame
			fast = maxf(fast, b.linear_velocity.length())
			ahead = maxf(ahead, -b.linear_velocity.z)
		got.append(fast)
		expect(ahead > fast * 0.6, "%.2f kg flies ahead with %.1f m/s" % [a[0], fast])
		b.queue_free()
		await _until_down()
	expect(got[0] > 4.0 and got[0] <= 9.5 and got[4] > 0.5 and got[4] < 5.0 and got[0] > got[2] and got[2] > got[4], "light ones fast, heavy ones slowly: %s" % [got.map(func(x: float) -> String: return "%.1f" % x)])
	await _put(OPEN, 0.0)
	var behind := Props.make(&"dice", Transform3D(Basis.IDENTITY, OPEN + Vector3(0.0, 0.05, 1.4)), {})
	var aside := Props.make(&"dice", Transform3D(Basis.IDENTITY, OPEN + Vector3(1.6, 0.05, -0.8)), {})
	await secs(0.5)
	await _achoo(0.4)
	await ticks(4)
	expect(aside.linear_velocity.length() < 0.2 and behind.linear_velocity.length() < 0.2, "what lies behind or beside stays where it is")
	behind.queue_free()
	aside.queue_free()
	await _until_down()
	expect(cat.rescues == 0, "no rescue")
	await home()


class Machine extends Node3D:
	var got := []
	func blown(from: Vector3, way: Vector3, power: float) -> void: got.append([from, way, power])


func _machines() -> void:
	await _start()
	var list: Array[Machine] = []
	for p: Vector3 in [Vector3(0, 0.3, -1.0), Vector3(0.4, 0.4, -5.5), Vector3(0, 0.3, -9.0), Vector3(0, 0.3, 2.0)]:
		var m := Machine.new()
		var look_ := MeshInstance3D.new()
		look_.mesh = BoxMesh.new()
		(look_.mesh as BoxMesh).size = Vector3.ONE * 0.5
		m.add_child(look_)
		under.place.add_child(m)
		m.global_position = OPEN + p
		m.add_to_group(&"under_blow")
		list.append(m)
	await _put(OPEN, 0.0)
	await _achoo(1.0)
	expect(list[0].got.size() == 1 and list[1].got.size() == 1 and list[2].got.is_empty() and list[3].got.is_empty(), "near and far are blown, not what is too far or behind: %s" % [list.map(func(m: Machine) -> int: return m.got.size())])
	if list[0].got.size() + list[1].got.size() == 2: expect(list[0].got[0][2] > list[1].got[0][2] and list[1].got[0][2] > 0.2, "power %.2f near, %.2f far" % [list[0].got[0][2], list[1].got[0][2]])
	expect(words.has(&"sneeze_start"), "started from afar")
	for m in list: m.queue_free()
	await _until_down()
	await home()


func _walls() -> void:
	await _start()
	var cat := _cat()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(World.arg("seed", "3"))
	var before := cat.rescues
	var fastest := 0.0
	for i in 30:
		var at: Vector3 = [Vector3(18.3, 0.52, rng.randf_range(-20, -10)), Vector3(rng.randf_range(27, 50), 0.52, 27.6), Vector3(53.7, 0.52, 27.4), Vector3(25.0, 2.45, rng.randf_range(-2.0, 2.0)), Vector3(36.0, 23.7, rng.randf_range(-8, 8)),
			Vector3(39.4, 22.5, 4.0)][i % 6]
		await _put(at, rng.randf() * TAU, rng.randf_range(CatCamera.HIGHEST, CatCamera.LOWEST))
		if i % 6 == 4: cat.teleport(at, cat.yaw)
		await _achoo(1.0)
		for k in 70:
			await get_tree().physics_frame
			if cat.mode == Cat.Mode.FALL: fastest = maxf(fastest, cat.velocity.length())
		if not Under.LAND.grow(0.6).has_point(cat.global_position): expect(false, "it left the hall: %s" % cat.global_position)
	expect(cat.rescues == before, "30 sneezes at walls, in corners, at the edge and below the boards, %d rescues" % (cat.rescues - before))
	print("  fastest %.1f m/s" % fastest)
	await home()


func _drifts() -> void:
	await _start()
	var cat := _cat()
	expect(part.drifts.size() == 6, "six drifts")
	for d: MeshInstance3D in part.drifts:
		var deep: float = d.deep_at(d.position)
		await _put(d.position + Vector3.UP * 3.0, 0.5)
		await _until_down()
		await ticks(4)
		expect(deep > 0.3 and part.nose > 0.45 and part.coat > 0.5 and d.deep_at(cat.global_position) < 0.06, "%s: %.2f m deep, nose %.2f, fur %.2f, below the cat %.2f" % [d.position, deep, part.nose, part.coat, d.deep_at(cat.global_position)])
	var d: MeshInstance3D = part.drifts[2]
	d.settle()
	await _put(d.position + Vector3(0, 0.02, 1.9), 0.0)
	hold("forward")
	await secs(2.2)
	release("forward")
	expect(d.deep_at(d.position + Vector3(0, 0, 0.5)) < 0.08 and d.deep_at(d.position + Vector3(0.9, 0, 0.4)) > 0.08, "it leaves a trench: %.2f, beside it %.2f" % [d.deep_at(d.position + Vector3(0, 0, 0.5)), d.deep_at(d.position + Vector3(0.9, 0, 0.4))])
	d.settle()
	await _put(d.position + Vector3(0.5, 0.02, 0.0), 0.0)
	part.filler.full = 0.0
	await press("use", 0.05)
	await secs(2.6)
	expect(part.nose > 0.3, "digging: %.2f" % part.nose)
	await home()
	expect(not d.is_visible_in_tree(), "hidden at home")


func _home() -> void:
	await _start()
	var cat := _cat()
	part.dust_on(1.0)
	await ticks(5)
	await home()
	var h: Node = part.home
	expect(h.coat > 0.9 and h.is_physics_processing() and not part.is_physics_processing(), "the dust comes along: %.2f" % h.coat)
	expect(cat.light_bones == 0.0 and not cat.driver.is_valid() and is_equal_approx(cat.full_pace(), cat.pace), "nothing of the Under still acts on the cat")
	var meows := [0]
	Bus.cat_meowed.connect(func(_k: StringName, _p: Vector3) -> void: meows[0] += 1)
	var n: int = part.sneezes
	await press("meow", 0.05)
	await secs(0.6)
	expect(meows[0] == 1 and part.sneezes == n and cat.mode == Cat.Mode.GROUND, "in the house the key is a meow")
	hold("forward")
	await secs(1.2)
	release("forward")
	expect(h.prints > 3, "%d gray paws" % h.prints)
	if World.human:
		h.coat = 1.0
		var robin: Vector3 = World.human.global_position
		for k in 16:                                   # a free place beside them
			var q := robin + Vector3.FORWARD.rotated(Vector3.UP, k * PI / 4.0) * (1.0 + 0.5 * (k / 8))
			q.y = robin.y + 0.02
			if cat.finder._room_at(q) and cat.ray(q + Vector3.UP * 0.1, robin + Vector3.UP * 0.1).is_empty():
				cat.teleport(q, 0.0)
				break
		for i in 200:
			await get_tree().physics_frame
			if h.sneezed: break
		expect(h.sneezed, "one small sneeze before Robin")
	h.coat = 0.01
	await secs(1.2)
	expect(not h.is_physics_processing() and h.coat == 0.0, "clean again")
	if not cat.get_meta("body") is CatBody:
		return
	var m: ShaderMaterial = (cat.get_meta("body") as CatBody)._mats[0]
	expect((m.get_shader_parameter("fur_color") as Color).is_equal_approx(CatBody.COATS[(cat.get_meta("body") as CatBody).coat_name].fur_color), "in its own colours")


## Can one cross the hall with it? A bot that knows only the keys: it dives, turns its tail to the east, looks down a little, sneezes, and rolls until the nose is full enough again.
func _cross() -> void:
	await _start()
	var cat := _cat()
	await _put(Vector3(22.4, 0.52, -9.6), -PI * 0.5)
	var t0 := Engine.get_physics_frames()
	var from := cat.global_position
	var n := 0
	var line := []
	while cat.global_position.x < 50.0 and Engine.get_physics_frames() - t0 < 60 * 70:
		cat.flop()
		hold("forward")
		for i in 60 * 6:
			await get_tree().physics_frame
			if part.nose > 0.55: break
		release("forward")
		cat.stunt.rise()
		await secs(0.35)
		cat.camera.yaw = -PI * 0.5
		cat.camera.pitch = 0.65
		hold("back")
		await secs(0.25)
		var x := cat.global_position.x
		await press("meow", 0.05)
		await secs(0.2)
		release("back")
		await _until_down()
		n += 1
		line.append("%.1f (nose %.2f)" % [cat.global_position.x - x, part.power])
	print("  metres for each sneeze: ", line)
	expect(cat.global_position.x >= 50.0, "across the hall, %.0f m in %.0f s with %d sneezes" % [cat.global_position.x - from.x, (Engine.get_physics_frames() - t0) / 60.0, n])
	expect(cat.rescues == 0, "no rescue")


# --- pictures ---

func _film() -> void:
	DirAccess.make_dir_recursive_absolute(dir.path_join("under"))
	await _start()
	await TexBaker.finish()
	var views := World.arg("view", "drift,ball,tickle,rocket,home").split(",")
	if views.has("drift"): await _film_drift()
	if views.has("ball"): await _film_ball()
	if views.has("tickle"): await _film_tickle()
	if views.has("rocket"): await _film_rocket()


func _film_drift() -> void:
	var d: Vector3 = part.drifts[0].position
	await _put(d + Vector3(0.0, 0.02, 3.0), 0.0)
	var list: Array[Image] = []
	look(d + Vector3(1.9, 0.75, 2.3), d + Vector3(0, 0.15, 0), 50.0)
	await wait(50)
	list.append(await picture(640))
	hold("forward")
	await secs(1.9)
	release("forward")
	await wait(20)
	list.append(await picture(640))
	_cat().teleport(d + Vector3(0.5, 2.0, -0.5), 0.6)
	for i in 3:
		await secs(0.36 if i == 0 else 0.25)
		list.append(await picture(640))
	await secs(2.5)
	list.append(await picture(640))
	paste("under/dust_drift", list, 2)


func _film_ball() -> void:
	var list: Array[Image] = []
	for c: float in [0.0, 0.35, 0.7, 1.0]:
		await _put(Vector3(27.2, 0.52, 0.3), -2.2)
		part.coat = c
		var p := _cat().global_position
		var a := _cat().ahead()
		look(p + a * 0.62 + _cat().global_basis.x * 0.42 + Vector3.UP * 0.30, p + Vector3.UP * 0.15, 38.0)
		await wait(30)
		list.append(await picture(640))
	paste("under/dust_ball", list, 2)


func _film_tickle() -> void:
	await _put(Vector3(27.2, 0.52, 0.3), -2.2)
	part.coat = 0.5
	part.filler.full = 0.85
	var p := _cat().global_position
	var a := _cat().ahead()
	look(p + a * 0.62 + _cat().global_basis.x * 0.36 + Vector3.UP * 0.27, p + a * 0.10 + Vector3.UP * 0.21, 26.0)
	var list: Array[Image] = []
	await wait(30)
	for i in 6:
		await wait(12)
		list.append(await picture(480))
	press("meow", 0.05)
	for i in 6:
		await wait(4 if i < 3 else 3)
		list.append(await picture(480))
	paste("under/dust_tickle", list, 3)


func _film_rocket() -> void:
	await _put(Vector3(28.6, 0.52, -9.4), PI * 0.5, 0.55)
	for i in 5: Props.make([&"dice", &"button", &"coin", &"hair_tie", &"pen"][i], Transform3D(Basis.IDENTITY, Vector3(27.4 - i * 0.3, 0.55, -9.4 + (i - 2) * 0.22)), {})
	part.coat = 0.6
	await secs(0.6)
	look(Vector3(29.6, 1.5, -5.4), Vector3(29.6, 1.3, -9.4), 62.0)
	await wait(20)
	part.filler.full = 1.0
	press("meow", 0.05)
	var list: Array[Image] = []
	for i in 9:
		await wait(14 if i == 0 else 8)
		list.append(await picture(560))
	paste("under/dust_rocket", list, 3)
	await _put(Vector3(28.6, 0.52, -9.4), PI * 0.5, 0.55)
	game_view()
	await secs(1.0)
	part.filler.full = 1.0
	press("meow", 0.05)
	list.clear()
	for i in 9:
		await wait(12 if i == 0 else 9)
		list.append(await picture(560))
	paste("under/dust_game", list, 3)


func _cost() -> void:
	await _start()
	await TexBaker.finish()
	await _put(Vector3(28.6, 0.52, -9.4), PI * 0.5, 0.3)
	game_view()
	await secs(1.0)
	await perf("calm", 3.0)
	print("  script of the sneeze: %d us in a tick" % part.cost_usec)
	part.filler.full = 1.0
	press("meow", 0.05)
	await secs(0.4)
	await perf("in the cloud", 2.0)
