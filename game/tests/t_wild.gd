extends CatBench
## Plays the nonsense with the real keys in the whole game, like somebody who wants a great run, and films it from the camera of the game.
##   FPS=60 LINES_MAX=200 TAG=wild bash tools/gd.sh 300 --fixed-fps 60 --audio-driver Dummy --resolution 960x540 -- --auto=t_wild --ui --mind --slow --only=kitchen,sofa
## Parts: see PARTS. --seed=7. Without --film there are no pictures. Sheets: shots/wild_<part>.jpg. `great` is one long run without a break in between, dares are won by it (--dares lists them).

const PARTS := ["kitchen", "bed", "sofa", "chair", "sled", "bowl", "cucumber", "rodeo", "great", "cost"]
const ALL := ["sofa2", "robin2", "bowl5", "clean300", "wall4", "box", "kinds5", "eyes", "triple", "rooms3", "thrown3", "turns3", "bounce5", "run1000", "splat", "fridge", "meow_air", "break_air", "wash300"]

var cat: Cat
var bot: WholeBot
var film: Array[Image] = []
var every := 0                   ## ticks between two pictures, 0 = none
var _tick := 0
var bills: Array = []
var tricks: Array = []


func go() -> void:
	cat = World.cat as Cat
	seed(int(World.arg("seed", "3")))
	World.set_state(&"playing")
	World.clock.set_time(float(World.arg("hour", "11")))
	World.clock.running = false
	bot = WholeBot.new(self, int(World.arg("seed", "3")))
	bot.ends = 1e9
	Bus.trick.connect(func(id: StringName, words: String, points: int, _p: Vector3) -> void:
		tricks.append(id)
		print("      %5.1f  %s  %s %d" % [bot.now, id, words, points]))
	Bus.cat_launched.connect(func(by: StringName, _v: Vector3) -> void: if by != &"": print("      %5.1f  thrown by %s" % [bot.now, by]))
	Bus.human_slipped.connect(func(c: StringName, _d: Array, _p: Vector3) -> void: print("      %5.1f  Robin slips: %s" % [bot.now, c]))
	Tricks.me.run.ended.connect(func(b: Dictionary) -> void:
		bills.append(b)
		print("      %5.1f  RUN %d points = %.0f x %.2f, %d kinds, %.0f s: %s" % [bot.now, b.points, b.sum, b.factor, b.kinds, b.seconds, " / ".join(b.words)]))
	Tricks.me.dares.won.connect(func(id: String, words: String) -> void: print("      %5.1f  DARE %s: %s" % [bot.now, id, words]))
	(World.sim as Sim).hints.merge({"walk": 1, "jump": 1, "sense": 1, "paw": 1, "notes": 1, "flop": 1, "flip": 1}, true)
	Tricks.me.dares.unpack({"open": ALL.duplicate()})
	await secs(0.5)
	var only := World.arg("only", ",".join(PARTS)).split(",")
	for part: String in PARTS:
		if not only.has(part): continue
		print("--- ", part)
		tricks.clear()
		film.clear()
		every = int(World.arg("every", "12")) if World.args.has("film") else 0
		await call("_" + part)
		every = 0
		_let_go()
		if not film.is_empty(): paste("wild_" + part, _some(int(World.arg("most", "24"))), 4)
		await secs(3.2)
	print("  dares won with the real cat: ", Tricks.me.dares.done.keys())
	expect(cat.rescues == 0 and Props.INSIDE.has_point(cat.global_position + Vector3.UP * 0.1), "the cat is still in the house: %s, %d rescues" % [cat.global_position.snappedf(0.01), cat.rescues])


## Not more pictures than fit onto a sheet, evenly from the whole.
func _some(most: int) -> Array[Image]:
	if film.size() <= most: return film
	var l: Array[Image] = []
	for i in most: l.append(film[i * (film.size() - 1) / (most - 1)])
	return l


func _physics_process(dt: float) -> void:
	super(dt)
	if bot == null: return
	bot.now += 1.0 / 60.0
	_tick += 1
	if every > 0 and _tick % every == 0 and film.size() < 200: _shoot()


func _shoot() -> void:
	await RenderingServer.frame_post_draw
	var i := get_viewport().get_texture().get_image()
	i.convert(Image.FORMAT_RGB8)
	i.resize(400, i.get_height() * 400 / i.get_width(), Image.INTERPOLATE_BILINEAR)
	film.append(i)


func _let_go() -> void:
	for a: String in ["forward", "back", "left", "right", "run", "jump", "stalk", "sneak", "use", "paw", "flop"]: release(a)


func until(test: Callable, seconds: float) -> bool: return await bot.until(test, seconds)
func rest(seconds: float) -> void: await bot.pause_for(seconds)
func tap(key: String, s := 0.08) -> void: await bot.tap(key, s)
func on_paws() -> bool: return cat.mode == Cat.Mode.GROUND


func start(at: Vector3, yaw := 0.0) -> void:
	_let_go()
	cat.teleport(at, yaw)
	World.cam.snap()
	await rest(0.6)


## In the air: the key held, a direction, and let go in time.
func turn(keys: Array, most := 9.0) -> void:
	for k: String in keys: hold(k)
	hold("stalk")
	var to := bot.now + most
	await bot.ticks(4)
	while bot.now < to and not on_paws() and cat.mode != Cat.Mode.FLOP:
		if cat.air_left < 0.17 and cat.velocity.y < 0.0: break
		await bot.ticks()
	release("stalk")
	for k: String in keys: release(k)


# =====================================================================

## Lever, toaster, up, a double flip over the kitchen, limp, up again.
func _kitchen() -> void:
	var t := Toaster.now
	await start(Vector3(-2.02, 0.93, -4.57), PI * 0.5)
	await tap("use")
	await rest(0.5)
	hold("left")
	World.cam.yaw = 0.0
	await rest(0.05)
	await tap("jump", 0.15)
	release("left")
	await until(func() -> bool: return t.pops > 0 and cat.mode == Cat.Mode.FALL, 4.0)
	var n := tricks.size()
	await turn(["back"])
	expect(tricks.count(&"flip") >= 1, "toaster and flip: %s" % [tricks.slice(n)])
	await until(on_paws, 2.0)
	hold("forward")
	World.cam.yaw = PI
	await rest(0.5)
	await tap("flop")
	await rest(1.6)
	hold("left")
	await rest(1.2)                                       # the stick: it wriggles
	release("left")
	await tap("jump")
	await until(on_paws, 2.0)
	release("forward")
	expect(on_paws(), "and it stands again")


## The top of the widest soft thing with this number.
func _soft(much: float) -> Vector3:
	var best := Vector3.INF
	var wide := 0.0
	for b: Node in World.stage.find_children("*", "StaticBody3D", true, false):
		if not b.has_meta("bounce") or absf(float(b.get_meta("bounce")) - much) > 0.01: continue
		for s: Node in b.get_children():
			if not s is CollisionShape3D or not (s as CollisionShape3D).shape is BoxShape3D: continue
			var size := ((s as CollisionShape3D).shape as BoxShape3D).size
			if size.x * size.z <= wide: continue
			var p := (s as Node3D).global_position
			var h := cat.ray(p + Vector3.UP * 0.8, p + Vector3.DOWN * 0.4)
			if h.is_empty(): continue
			wide = size.x * size.z
			best = h.position
	return best


## From the edge of the bed: the jump key held, higher and higher, all turns that there are.
func _bed() -> void:
	await start(_soft(1.0) + Vector3(0.0, 0.03, 0.0), 0.0)
	hold("jump")
	await until(func() -> bool: return tricks.count(&"bounce") >= 5, 7.0)
	expect(tricks.count(&"bounce") >= 5, "the jump key, held: %d bounces" % tricks.count(&"bounce"))
	for keys: Array in [["back"], ["left"], ["back", "right"], ["back"]]:
		await until(func() -> bool: return cat.mode == Cat.Mode.FALL and cat.velocity.y > 3.0, 2.5)
		await turn(keys)
		await until(func() -> bool: return cat.velocity.y > 2.0 or on_paws(), 1.0)
	release("jump")
	await until(on_paws, 2.0)
	expect(tricks.has(&"flip") and tricks.has(&"roll") and tricks.has(&"corkscrew"), "flip, roll and corkscrew on the bed: %s" % [tricks])


## Run, up on the sofa, two flips off it, belly slide.
func _sofa() -> void:
	var top := _soft(0.95)
	await start(top + Vector3.UP * 0.03, 0.0)
	hold("jump")
	await until(func() -> bool: return tricks.count(&"bounce") >= 3, 6.0)
	await until(func() -> bool: return cat.mode == Cat.Mode.FALL and cat.velocity.y > 3.0, 2.0)
	await turn(["back"])
	release("jump")
	await until(on_paws, 2.0)
	expect(tricks.has(&"bounce") and tricks.has(&"flip"), "sofa: %s" % [tricks])


## The office chair: spin, let go, land.
func _chair() -> void:
	var c := SwivelChair.now
	c._put(c.home)
	await start(Vector3(4.45, 0.02, -3.75), -1.4)
	await tap("use")
	await rest(0.8)
	expect(c.rider == cat, "on the chair")
	hold("left")
	await rest(5.0)
	release("left")
	await tap("jump")
	await turn(["back"], 1.5)
	await until(on_paws, 2.5)
	expect(tricks.has(&"chair"), "and away: %s, %.1f m from the chair" % [tricks, cat.global_position.distance_to(c.global_position)])


## The box out of the office, from where it stands, along the hall, into Robin.
func _sled() -> void:
	var b: Sled = Sled.all.filter(func(s: Sled) -> bool: return s.title == "moving box")[0]
	b._put(b.home)
	await start(b.global_position + Vector3(0.0, 0.02, -0.62), PI)
	await tap("use")
	await rest(1.6)
	var way: Array[Vector3] = [Vector3(4.0, 0, -2.25), Vector3(3.2, 0, -1.78), Vector3(2.0, 0, -1.72), Vector3(0.6, 0, -1.7)]
	var robin := World.human as Human
	robin.mind.has_day = false
	robin.mind._cancel()
	robin.teleport(Vector3(-0.9, 0, -1.7), -PI * 0.5)
	var t0 := bot.now
	for p in way:
		var end := bot.now + 6.0
		while bot.now < end and Vector2(cat.global_position.x - p.x, cat.global_position.z - p.z).length() > 0.45:
			bot.nudge_view(CatBot.yaw_to(cat.global_position, p), CatCamera.RESTING, 0.2)
			hold("forward")
			await bot.ticks()
		if bot.now >= end: print("      not at %s: %s" % [p, cat.global_position.snappedf(0.01)])
	var at := cat.global_position
	print("      out of the office after %.1f s, at %s" % [bot.now - t0, at.snappedf(0.01)])
	await rest(2.2)
	release("forward")
	expect(at.x < 1.4, "the box leaves the office: %s" % at.snappedf(0.01))
	await tap("jump")
	await rest(1.2)
	robin.mind.has_day = true


func _bowl() -> void:
	var b := SaladBowl.all[-1]
	b._put(b.home)
	await start(b.global_position + Vector3(0.05, 0.02 - b.global_position.y, 0.75), 0.0)
	await tap("use")
	await rest(2.2)
	expect(b.rider == cat, "in the bowl from the floor")
	hold("forward")
	World.cam.yaw = PI
	await until(func() -> bool: return tricks.count(&"bowl") >= 2, 9.0)
	await rest(1.4)
	release("forward")
	await tap("jump")
	await until(on_paws, 2.0)
	expect(tricks.count(&"bowl") >= 2, "over the edge: %s" % [tricks])


func _cucumber() -> void:
	var c: Prop = null
	for p in Props.all: if p.kind == &"cucumber" and not p.options.has("hanging"): c = p
	var mid := Vector3(-3.6, 0.0, -2.3)
	c.freeze = false
	c.global_transform = Transform3D(Basis(Vector3.UP, 1.0), mid + Vector3(0, 0.003, 0.5))
	c.start_again()
	Props.follow_room(c)
	await start(mid, 0.0)
	await rest(1.4)
	hold("back")
	await rest(0.35)
	release("back")
	await until(on_paws, 0.2)
	await rest(1.6)
	expect(tricks.has(&"cucumber"), "boing: %s" % [tricks])


## Up the trousers, steer, and off with a flip.
func _rodeo() -> void:
	var robin := World.human as Human
	robin.mind.has_day = false
	robin.mind._cancel()
	robin.rodeo._free_at = -1000.0
	robin.stand()
	robin.teleport(Vector3(-3.4, 0, -0.4), 0.0)
	await start(Vector3(-3.4, 0.02, 0.35), 0.0)
	await bot.look_at(robin.global_position + Vector3.UP * 0.9)
	await tap("jump")
	hold("forward")
	await until(func() -> bool: return robin.rodeo.on, 6.0)
	expect(robin.rodeo.on, "up on Robin: mode %d at %s" % [cat.mode, cat.global_position.snappedf(0.01)])
	hold("left")
	await rest(3.0)
	release("left")
	await rest(1.5)
	release("forward")
	await tap("jump")
	await turn(["back"], 1.2)
	await until(on_paws, 2.0)
	robin.mind.has_day = true


## One long run: toaster, flip, sofa, bounces, limp, and a wash at the end.
func _great() -> void:
	var t := Toaster.now
	await start(Vector3(-2.02, 0.93, -4.57), PI * 0.5)
	bills.clear()
	await tap("use")
	await rest(0.5)
	hold("left")
	World.cam.yaw = 0.0
	await rest(0.05)
	await tap("jump", 0.15)
	release("left")
	var n := t.pops
	await until(func() -> bool: return t.pops > n and cat.mode == Cat.Mode.FALL, 4.0)
	await turn(["back"])
	await until(on_paws, 2.0)
	var sofa := _soft(0.95)
	hold("run")
	if cat.global_position.y > 0.1:
		World.cam.yaw = PI
		hold("forward")
		await rest(0.35)
		await tap("jump")
		await turn(["left"], 0.6)
		await until(on_paws, 1.5)
		release("forward")
	await bot.walk(Vector3(-2.35, 0, -0.6), 0.5, true)
	hold("forward")                                  # a turn on the way keeps the run alive, as a player would do it: it waits 2.6 s only, and the sofa is far
	await tap("jump")
	await turn(["back"], 0.6)
	await until(on_paws, 1.5)
	release("forward")
	await bot.walk(Vector3(-2.35, 0, 1.2), 0.4, true)
	print("      at the sofa: %s, %.1f s left" % [cat.global_position.snappedf(0.01), Tricks.me.run.left])
	sofa.x += float(World.arg("aside", "0.5"))          # the middle of the seat. The arm does not bounce
	await bot.look_at(sofa)
	await tap("jump")
	await turn(["back"], 0.5)                        # and one onto the sofa: until the first bounce counts, the run would be over
	await until(on_paws, 1.5)
	print("      on the sofa: %s, %.1f s left, %s" % [cat.global_position.snappedf(0.01), Tricks.me.run.left, tricks.slice(-4)])
	hold("jump")
	await until(func() -> bool: return tricks.count(&"bounce") >= 3, 6.0)
	print("      three bounces: %.1f s left, %s" % [Tricks.me.run.left, tricks.slice(-6)])
	for keys: Array in [["left"], ["back", "right"]]:
		await until(func() -> bool: return cat.mode == Cat.Mode.FALL and cat.velocity.y > 3.0, 2.0)
		await turn(keys)
		await until(func() -> bool: return cat.velocity.y > 2.0 or on_paws(), 1.0)
	release("jump")
	await until(on_paws, 2.0)
	hold("back")
	await rest(0.4)
	release("back")
	await tap("flop")
	await rest(0.9)
	await tap("jump")
	await until(on_paws, 1.5)
	await tap("groom")
	await rest(1.2)
	expect(not bills.is_empty() and bills.map(func(b: Dictionary) -> int: return b.points).max() >= 400, "a good run: %s" % [bills.map(func(b: Dictionary) -> int: return b.points)])


## Alone on the computer: QUIET=1, in real time (no --fixed-fps), no --film. What the scripts of the layer cost when nothing happens and in a wild run, and the longest pictures with the reason.
##   QUIET=1 TAG=wild bash tools/gd.sh 110 --audio-driver Dummy --resolution 2560x1440 -- --auto=t_wild --ui --mind --slow --only=cost
func _cost() -> void:
	await start(Vector3(-3.4, 0.02, 2.4), 0.0)
	await secs(5.0)
	_measure = true
	await secs(4.0)
	var calm := _layer / maxf(_pictures, 1.0)
	expect(calm < 0.05, "nothing happens: %.3f ms in a picture (%d pictures, toys %.3f ms), longest %.0f ms" % [calm, _pictures, _toys / maxf(_pictures, 1.0), _worst])
	_forget()
	for part: String in ["_kitchen", "_sofa", "_chair", "_sled", "_bowl"]: await call(part)
	expect(_layer / _pictures < 1.0, "a wild run: %.3f ms in a picture on average, %.2f at most, toys %.3f ms, the cat %.3f ms (%d pictures, %.0f in a second)" % [_layer / _pictures, _most, _toys / _pictures, _cat_ms / _pictures, _pictures, _pictures / (_all / 1000.0)])
	expect(_worst < 50.0, "the longest picture took %.0f ms" % _worst)
	_measure = false


var _measure := false
var _pictures := 0
var _layer := 0.0                ## milliseconds
var _toys := 0.0
var _cat_ms := 0.0
var _most := 0.0
var _worst := 0.0
var _all := 0.0
var _before := 0


func _forget() -> void:
	_pictures = 0
	_layer = 0.0
	_toys = 0.0
	_cat_ms = 0.0
	_most = 0.0
	_worst = 0.0
	_all = 0.0


## The rules are asked once more with no time at all, that costs the same as the real call.
func _process(_dt: float) -> void:
	if not _measure: return
	var now := Time.get_ticks_usec()
	var ms := (now - _before) / 1000.0
	if _before > 0 and ms < 2000.0:
		_all += ms
		if ms > 34.0: print("      %5.1f  a picture of %.0f ms, tricks %s, cat %s" % [bot.now, ms, tricks.slice(-1), cat.pose])
		_worst = maxf(_worst, ms)
	_before = now
	var toys := ToyBody.cost_usec / 1000.0
	ToyBody.cost_usec = 0
	var t := Tricks.me
	var h := World.human as Human
	var t0 := Time.get_ticks_usec()
	t.run.step(0.0)
	t.innocent.step(0.0)
	t.dares._process(0.0)
	h.rodeo._open()
	h.fall.watch()
	var strip: Variant = ((World.ui as Ui).hud as Control).get("_strip")
	if is_instance_valid(strip): strip._process(0.0001)
	var one := (Time.get_ticks_usec() - t0) / 1000.0 + toys
	_pictures += 1
	_layer += one
	_toys += toys
	_cat_ms += cat.cost_usec / 1000.0
	_most = maxf(_most, one)
