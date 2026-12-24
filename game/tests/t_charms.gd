extends CatBench
## The lost bells and the charms (src/goat/charms). Speed parts need QUIET=1.
##   TAG=g6 bash tools/gd.sh 200 --resolution 320x180 -- --auto=t_charms --mods=core,gen,house,props,cat,goat --only=bells,reach
## Parts: see PARTS. dot, robin and save need human and sim (leave out --mods, give --mind).

const PARTS := ["bells", "reach", "wear"]
const HOME := Vector3(-2.2, 0.02, 1.6)

var cat: Cat
var bot: CatBot
var charms: Charms
var tricks: Array = []
var secrets: Array = []
var ends: Array = []


func go() -> void:
	cat = World.cat as Cat
	bot = CatBot.new(self)
	charms = Charms.me
	World.set_state(&"playing")
	seed(int(World.arg("seed", "5")))
	Bus.trick.connect(func(id: StringName, words: String, points: int, _p: Vector3) -> void: tricks.append([id, words, points]))
	Bus.secret_found.connect(func(id: StringName, title: String, _p: Vector3) -> void: secrets.append([id, title]))
	Bus.spells_end.connect(func(why: StringName) -> void: ends.append(why))
	if not expect(charms != null and charms.bells != null, "bells and charms are there"): return
	await secs(0.5)
	var only := World.arg("only").split(",", false)
	for p: String in PARTS:
		if not only.is_empty() and not only.has(p): continue
		print(" ", p)
		charms.unpack({})
		tricks.clear()
		secrets.clear()
		await stand(HOME)
		await call("_part_" + p)
	charms.unpack({})
	expect(is_equal_approx(Engine.time_scale, 1.0) or Engine.time_scale == 2.0, "time runs as always")


func stand(at: Vector3, yaw := 0.0) -> void:
	for a: String in _down.keys(): release(a)
	cat.teleport(at, yaw)
	World.cam.snap()
	await bot.ticks(20)


## So many bells, as if they had been found.
func own(n: int, wear: Array = []) -> void:
	charms.unpack({"bells": LostBells.LIST.slice(0, n).map(func(l: Array) -> String: return l[0]), "worn": wear})


# =====================================================================  bells

func _part_bells() -> void:
	var b := charms.bells
	expect(b.bells.size() == 9, "nine bells lie in the house: %s" % [b.bells.map(func(l: LostBells.Bell) -> String: return l.id)])
	var inside := []
	var q := PhysicsPointQueryParameters3D.new()
	q.collision_mask = World.SOLID
	for l in b.bells:
		q.position = l.place()
		for h: Dictionary in cat.space.intersect_point(q, 2): inside.append([l.id, (h.collider as Node).name])
	expect(inside.is_empty(), "none is inside of something: %s" % [inside])
	var shelf := b.by_id("shelf")
	await stand(Vector3(-6.0, 0.02, -2.6))
	shelf.ring = 0.0
	press("meow")
	var t0 := Engine.get_physics_frames()
	var rang := await bot.until(func() -> bool: return shelf.ring > 0.0, 2.0)
	var after := (Engine.get_physics_frames() - t0) / 60.0
	expect(rang and after > 0.3 and after < 0.8, "it answers a meow after %.2f s" % after)
	expect(b.by_id("wardrobe").ring == 0.0, "one far away does not")
	await bot.ticks(150)
	shelf.ring = 0.0
	(cat.get_meta("body") as CatBody).jingled.emit(0.6)
	expect(await bot.until(func() -> bool: return shelf.ring > 0.0, 1.0), "it answers the bell of the cat")
	expect(b.nearest().id == "shelf", "the nearest one is on the shelf")
	charms.take_bell("shelf")
	expect(secrets == [[&"bell_shelf", "the bell of Minka"]] and charms.count() == [1, 9] and not shelf.looks.visible, "found: %s" % [secrets])
	charms.take_bell("shelf")
	expect(secrets.size() == 1, "only once")
	expect(charms.worn == [&"thunder"], "the first charm hangs on the collar at once: %s" % [charms.worn])
	expect(b.nearest().id != "shelf", "the next one is %s" % b.nearest().id)


## Looks at a place, waits for the mark there, and jumps. Again, when it did not work.
func up_to(p: Vector3, near := 0.45, tries := 3) -> bool:
	for i in tries:
		await bot.look_at(p)
		await bot.until(func() -> bool: return cat.finder.spot != null and cat.finder.spot.at.distance_to(p) < near, 0.8)
		var s := await bot.jump()
		if cat.global_position.distance_to(p) < near + 0.1: return true
		print("        jump %d to %s: mark %s, now at %s" % [i, p.snappedf(0.01), s.at.snappedf(0.01) if s else "none", cat.global_position.snappedf(0.01)])
	return false


func has(id: String) -> bool: return charms.found.has(id)


## Every bell with the keys, from the floor of its room.
func _part_reach() -> void:
	var only := World.arg("bell").split(",", false)
	for l: Array in LostBells.LIST:
		var id: String = l[0]
		if not only.is_empty() and not only.has(id): continue
		var rescues := cat.rescues
		charms.unpack({})
		await call("_way_" + id)
		await bot.until(has.bind(id), 0.6)
		bot.let_go_all()
		expect(has(id) and cat.rescues == rescues, "%s: found with the keys, cat at %s, bell at %s" % [id, cat.global_position.snappedf(0.01), charms.bells.by_id(id).global_position.snappedf(0.01)])
		await bot.ticks(30)


func _way_shelf() -> void:
	await stand(Vector3(-6.05, 0.02, -2.1), PI)
	await up_to(Vector3(-6.13, 1.22, -1.24))


func _way_fridge() -> void:
	await stand(Vector3(-2.95, 0.02, -3.1), -PI * 0.5)
	await up_to(Vector3(-2.10, 1.80, -3.1))
	await bot.go(Vector3(-1.78, 0, -3.02), 0.05, false, 2.0)
	await bot.go(Vector3(-1.78, 0, -3.15), 0.05, false, 1.0)


func _way_wardrobe() -> void:
	await stand(Vector3(3.35, 0.02, 3.6), PI)
	await up_to(Vector3(3.3, 0.94, 4.6), 0.6)
	await bot.go(Vector3(2.95, 0, 4.55), 0.08, false, 2.0)
	await up_to(Vector3(2.9, 2.19, 3.2), 0.6)
	await bot.go(Vector3(2.98, 0, 2.66), 0.08, false, 3.0)
	await bot.go(Vector3(2.75, 0, 2.66), 0.05, false, 2.0)


## From the armchair: bounce, and in the air to the lamp.
func _way_lamp() -> void:
	await stand(Vector3(-3.9, 0.02, 2.1), PI * 0.5)
	await up_to(Vector3(-4.65, 0.46, 2.2), 0.5)
	for i in 4:
		if has("lamp"): return
		await bot.look(CatBot.yaw_to(cat.global_position, Vector3(-4.52, 0, 1.45)))
		hold("jump")
		await bot.until(func() -> bool: return cat.stunt.row >= 2 and cat.velocity.y > 2.0, 3.0)
		hold("forward")
		await bot.until(func() -> bool: return has("lamp") or cat.mode == Cat.Mode.GROUND, 1.2)
		bot.let_go_all()
		await bot.ticks(20)
		if cat.global_position.y < 0.3 and not has("lamp"):
			await stand(Vector3(-3.9, 0.02, 2.1), PI * 0.5)
			await up_to(Vector3(-4.65, 0.46, 2.2), 0.5)


func _way_television() -> void:
	await stand(Vector3(-2.3, 0.02, 0.3))
	await up_to(Vector3(-1.93, 0.50, -0.40), 0.3)
	await bot.go(Vector3(-1.93, 0, -0.64), 0.05, false, 2.0)
	await bot.go(Vector3(-1.45, 0, -0.65), 0.05, false, 3.0)


func _way_curtain() -> void:
	await stand(Vector3(-2.45, 0.02, 4.0), PI)
	await bot.look_at(Vector3(-2.5, 1.5, 4.9))
	await bot.jump(1.0)
	if cat.mode != Cat.Mode.CLIMB:
		await bot.look_at(Vector3(-2.5, 1.7, 4.9))
		await bot.jump(1.0)
	hold("forward")
	await bot.until(func() -> bool: return has("curtain"), 5.0)


func _way_tree() -> void:
	await stand(Vector3(-0.8, 0.02, 3.1), PI)
	await up_to(Vector3(-0.5, 0.9, 3.6), 0.9, 1)
	hold("forward")
	await bot.until(func() -> bool: return has("tree"), 5.0)


func _way_tub() -> void:
	await stand(Vector3(1.3, 0.02, -3.0))
	await bot.go(Vector3(0.72, 0, -3.22), 0.05, false, 3.0)


## Over the coats is a shelf for hats, and from there it is one hop to the door.
func _way_door() -> void:
	await stand(Vector3(1.35, 0.02, 1.9), -PI * 0.5)
	await up_to(Vector3(2.15, 1.94, 1.75), 0.5)
	await bot.go(Vector3(2.22, 0, 1.60), 0.05, false, 2.0)
	await bot.look(0.0)
	hold("forward")
	hold("jump")
	await bot.until(func() -> bool: return has("door") or cat.global_position.y < 0.3, 2.0)


func _part_wear() -> void: pass
