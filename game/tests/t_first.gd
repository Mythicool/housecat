extends CatBench
## The first minutes, played by somebody who knows nothing: the bot does what the hint on the screen says, tries what the prompts offer, and walks to what lies in sight. One picture every ten seconds.
##   TAG=p1 bash tools/gd.sh 330 --resolution 1280x720 -- --auto=t_first --ui --mind --only=start
## With --title it begins as a person does, from the title on.
## Parts: start (three minutes after the eyes open)   bell (the first charm)   pages (keys, notes with the red tab, second leaf)   pad (a button for every key)

var EVERY := float(World.arg("every", "10"))
var cat: Cat
var robin: Human
var sim: Sim
var hud: Control
var bot: WholeBot
var seconds := 0.0
var first := {}                  ## what -> second in which it happened first
var film: Array[Image] = []
var hints: Array = []            ## [id, begun, how long it stood there, followed]
var _shot := 0.0
var _hint := ""
var _busy := false
var _tries := 0
var _next_try := 0.0
var _seen := 0.0
var _cost := 0
var _ticks := 0


func go() -> void:
	dir = dir.path_join("first")
	DirAccess.make_dir_recursive_absolute(dir)
	cat = World.cat as Cat
	robin = World.human as Human
	sim = World.sim as Sim
	hud = (World.ui as Ui).hud
	seed(int(World.arg("seed", "4")))
	for p: String in World.arg("only", "pad,start").split(","): await call("_part_" + p)


func at(what: String, more := "") -> void:
	if first.has(what): return
	first[what] = seconds
	print("    %6.1f  %s  %s %s" % [seconds, World.clock.text(), what, more])


func _listen() -> void:
	Bus.mischief.connect(func(k: StringName, w: Node, _n: int, _p: Vector3) -> void: at("crime", "%s %s" % [k, WholeBot._name(w)]))
	Bus.trick.connect(func(id: StringName, w: String, n: int, _p: Vector3) -> void:
		at("trick", w)
		print("    %6.1f  trick %s %s %d" % [seconds, id, w, n]))
	Bus.cat_launched.connect(func(by: StringName, _v: Vector3) -> void: if by != &"": at("thrown", by))
	Bus.human_slipped.connect(func(c: StringName, _d: Array, _p: Vector3) -> void: at("slip", c))
	Bus.charm_changed.connect(func(id: StringName, on: bool) -> void: if on: at("charm", id))
	Bus.wish_done.connect(func(id: StringName, _t: String) -> void: print("    %6.1f  WISH %s" % [seconds, id]))
	Bus.human_said.connect(func(w: String, _m: StringName, _p: Vector3) -> void: print("    %6.1f  Robin: %s" % [seconds, w]))
	Bus.human_reacted.connect(func(k: StringName, _w: Node) -> void: print("    %6.1f  Robin does: %s" % [seconds, k]))


func _physics_process(dt: float) -> void:
	super(dt)
	if bot == null or World.state != &"playing": return
	seconds += dt
	bot.now = seconds
	if cat.mode == Cat.Mode.FLOP: at("limp")
	if is_instance_valid(hud._strip): at("strip")
	_seen -= dt
	if _seen < 0.0 and not first.has("Robin seen"):
		_seen = 0.2
		var cam := get_viewport().get_camera_3d()
		var p: Vector3 = robin.motion.head_at()
		if cam.is_position_in_frustum(p) and World.ray(cam.global_position, p, World.L_WORLD | World.L_FURNITURE).is_empty(): at("Robin seen", "%.1f m away" % cam.global_position.distance_to(p))
	_cost += hud.cost_usec
	_ticks += 1
	if FirstDay.me and FirstDay.me.stood: at("Robin's mug stands there")
	_watch_hint()


func _process(_dt: float) -> void:
	if bot == null or World.args.has("nofilm") or seconds < _shot: return
	if World.state != &"playing" or seconds < 1.5: return
	_shot = seconds + EVERY
	film.append(await picture(480))


# --- the hints: somebody reads for a second and does it ---

func _watch_hint() -> void:
	if hud._hint != _hint:
		if _hint != "":
			hints.back()[2] = seconds - float(hints.back()[1])
			hints.back()[3] = hud._learned(_hint) > 0
			print("    %6.1f  hint %s %s after %.1f s" % [seconds, _hint, "followed" if hints.back()[3] else "NOT followed", hints.back()[2]])
		_hint = hud._hint
		_tries = 0
		_next_try = seconds + 1.2
		if _hint != "": hints.append([_hint, seconds, 0.0, false])
	if not _busy and hud._prompts.has("groom") and not first.has("innocent") and cat.mode == Cat.Mode.GROUND:          # "Act innocent"
		at("innocent")
		_follow("groom")
	if _hint == "" or _busy or seconds < _next_try or _tries >= 4: return
	_tries += 1
	_follow(_hint)


func _follow(id: String) -> void:
	_busy = true
	var keys: Array = (hud.HINTS[id] as Array)[0] if hud.HINTS.has(id) else [id]
	match id:
		"groom":
			bot.let_go_all()
			await press("groom")
			await secs(1.0)
		"walk":
			hold("forward")
			await secs(1.6)
			release("forward")
		"run":
			hold("run")
			hold("forward")
			await secs(1.8)
			release("forward")
			release("run")
		"slide":
			hold("sneak")
			await secs(0.6)
			release("sneak")
		"higher":
			hold("jump")
			await secs(2.5)
			release("jump")
		"sense", "bell":
			hold("sense")
			await secs(1.0)
			release("sense")
		"notes":
			await press("notes")
			await secs(2.0)
			film.append(await picture(480))
			await press("notes")
		"flip":
			await press("jump")
			await secs(0.12)
			for k: String in keys: hold(k)
			await secs(0.5)
			for k: String in keys: release(k)
		"flop":
			await press("flop")
			await secs(2.0)
			if cat.mode == Cat.Mode.FLOP: await press("jump")
		"paddle":
			hold("forward")
			await secs(2.0)
			release("forward")
		_: await press(keys[0])
	_next_try = seconds + 1.5
	_busy = false


# --- parts ---

func _begin() -> void:
	game_view()
	if World.args.has("title"):                           # as a person begins: title, "A new life", "Wake up"
		expect(World.state == &"title", "the game begins with the title")
		await secs(3.0)
		(World.ui as Ui).menu.page.press()
		await secs(1.0)
		_listen()
		(World.ui as Ui).menu.page.press()
		await until_(func() -> bool: return World.state == &"playing")
	else:
		World.set_state(&"title")
		sim.begin_life()
		sim.hints.clear()
		_listen()
		await (World.ui as Ui).play()
	bot = WholeBot.new(self, int(World.arg("seed", "4")))
	bot.log_it = World.args.has("log")
	print("  wishes: %s" % ", ".join(sim.wishes.today.map(func(w: Dictionary) -> String: return w.id)))


func _aim(long: float) -> void: bot.ends = seconds + long


func _part_start() -> void:
	await _begin()
	await secs(9.0)                                       # looks round, follows the first hints, sees Robin
	await until_(func() -> bool: return first.has("Robin's mug stands there") or seconds > 26.0)
	await secs(1.0)
	_aim(28.0)
	var mug: Prop = robin.mind.things.mug
	expect(is_instance_valid(mug) and mug.global_position.distance_to(FirstDay.TABLE) < 1.0, "Robin's mug stands on the coffee table: %s" % (mug.global_position if is_instance_valid(mug) else "-"))
	if is_instance_valid(mug): print("    push: ", await bot._do_push(mug), " at ", "%.1f" % seconds)
	bot.let_go_all()
	_aim(25.0)
	print("    sofa: ", await bot.get_up(LivingRoom_sofa(), 0.6), " at %.1f" % seconds)
	await secs(5.0)
	var end := float(World.arg("seconds", "180"))
	var box: Sled = null
	for s in Sled.all: if is_instance_valid(s) and s.title == "first box": box = s
	expect(box != null, "an open box stands in the hall")
	if box:
		_aim(40.0)
		var use := cat.get_node("Use") as CatUse
		for side: Vector3 in [Vector3(-0.55, 0, 0), Vector3(0, 0, 0.55), Vector3(0, 0, -0.55)]:
			await bot.reach(box.global_position + side, 0.15)
			await until_(func() -> bool: return not _busy)
			await bot.look_at(box.global_position)
			await secs(0.5)
			if use.words() == "Get in the box": break
		expect(use.words() == "Get in the box", "the box says: %s (cat %s, box %s)" % [use.words(), cat.global_position.snappedf(0.01), box.global_position.snappedf(0.01)])
		_busy = true                                      # nobody runs away at this moment because a hint says "Run"
		await press("use")
		var to := seconds + 5.0
		await until_(func() -> bool: return cat.mode == Cat.Mode.RIDE or seconds > to)
		expect(cat.mode == Cat.Mode.RIDE and box.rider == cat, "the cat sits in it, ready to paddle")
		_busy = false
		await secs(4.0)
		if cat.mode == Cat.Mode.RIDE: await press("jump")
	while seconds < end: await bot.play(minf(seconds + 20.0, end))
	paste("start", film, 5)
	_judge()


static func LivingRoom_sofa() -> Vector3: return Vector3(-1.2, 0.45, 2.38)


func until_(test: Callable) -> void:
	while not test.call(): await get_tree().physics_frame


func _judge() -> void:
	print("    the screen costs %.3f ms on average" % (_cost / 1000.0 / maxi(_ticks, 1)))
	var t := func(what: String) -> float: return first.get(what, 999.0)
	expect(t.call("Robin seen") < 20.0, "Robin is seen after %.1f s" % t.call("Robin seen"))
	expect(minf(t.call("crime"), minf(t.call("trick"), t.call("slip"))) < 60.0, "something funny after %.1f s" % minf(t.call("crime"), t.call("trick")))
	expect(t.call("limp") < 120.0, "limp after %.1f s" % t.call("limp"))
	expect(t.call("strip") < 180.0, "the strip of paper after %.1f s" % t.call("strip"))
	var longest := 0.0
	var not_done: PackedStringArray = []
	var never: PackedStringArray = []
	for h: Array in hints:
		longest = maxf(longest, h[2])
		if not h[3] and not not_done.has(h[0]): not_done.append(h[0])
	for id: String in not_done: if hud._learned(id) == 0: never.append(id)
	expect(longest < 20.5, "no hint stands there longer than 20 s: %.1f" % longest)
	print("    hints: ", " ".join(hints.map(func(h: Array) -> String: return "%s@%.0f(%.0fs%s)" % [h[0], h[1], h[2], "" if h[3] else ", no"])))
	expect(never.size() <= 1, "every hint could be followed in the end, but: %s" % ", ".join(never))
	expect(hints.size() >= 8, "%d hints in all" % hints.size())


func _part_pages() -> void:
	game_view()
	sim.begin_life()
	sim.wake_up()
	var ui := World.ui as Ui
	Tricks.me.records.rooms = {"living": {"points": 140, "day": 1}}
	film.clear()
	for page: String in ["notes", "nonsense", "keys"]:
		ui.menu.close_all()
		get_tree().paused = false
		World.set_state(&"playing")
		await secs(0.2)
		if page == "nonsense":
			ui.show_notes()
			await secs(0.3)
			ui.menu.page.choose(1)
			await secs(0.3)
			ui.menu.page.press()
		elif page == "keys":
			ui.pause()
			ui.pages.keys()
		else: ui.show_notes()
		await secs(2.6)
		film.append(await picture(960))
	Ui.pad = true
	ui.menu.close()
	ui.pages.keys()
	await secs(1.0)
	film.append(await picture(960))
	Ui.pad = false
	paste("pages", film, 2)
	ui.go_on()


func _part_pad() -> void:
	var bad: PackedStringArray = []
	for a: String in Controls.MAP:
		for on: bool in [false, true]:
			var w := KeyCap.word(a, on)
			if w == "?" or w == "" and (on or not a.begins_with("look")): bad.append("%s %s" % [a, "pad" if on else "keys"])
	expect(bad.is_empty(), "every action has a key and a button that can be drawn: %s" % ", ".join(bad))
	var used := {}
	for a: String in Controls.MAP:
		for b: int in Controls.MAP[a][1]:
			if used.has(b): expect(false, "%s and %s share a button" % [a, used[b]])
			used[b] = a
	expect(Controls.MAP.charm[1][0] < JOY_BUTTON_MISC1, "every pad has the button of the charm")


## From the cat bed to the first bell with keys only: hold "sense", walk where the mark is, jump, and use what hangs on the collar now.
func _part_bell() -> void:
	first.clear()
	await _begin()
	await secs(3.0)
	await press("sense", 1.2)
	film.append(await picture(480))
	_aim(60.0)
	var bell: LostBells.Bell = Charms.me.bells.by_id("shelf")
	print("    way: ", await bot.walk_to(Vector3(-6.05, 0.02, -2.1), 0.15), " at %.1f" % seconds)
	for i in 5:
		if first.has("charm"): break
		await until_(func() -> bool: return not _busy)
		await bot.look_at(bell.global_position)
		await secs(0.3)
		await bot.leap()
		if cat.global_position.y > 1.0: await bot.walk(bell.global_position, 0.05, false, 2.0)
		await secs(0.8)
		if not first.has("charm") and cat.global_position.y < 0.1: await bot.walk(Vector3(-6.05, 0, -2.1), 0.1, false, 3.0)
	expect(first.get("charm", 999.0) < 600.0, "the first charm on the collar after %.1f s" % first.get("charm", 999.0))
	expect(sim.wishes.done.has("bell"), "and the wish for it came true")
	await until_(func() -> bool: return hud._learned("charm") > 0 or seconds > first.get("charm", seconds) + 25.0)
	expect(hud._learned("charm") > 0, "the screen says how to use it, and it is used")
	await secs(1.0)
	film.append(await picture(480))
	paste("bell", film, 4)
