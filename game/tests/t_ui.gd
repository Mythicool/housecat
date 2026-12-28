extends Bench
## Looks at everything flat: handwriting, paper, every page of the menu. --only=letters,pages picks parts. Pictures: ui_*.jpg
##   TAG=ui bash tools/gd.sh 90 --resolution 1920x1080 -- --auto=t_ui --mods=core,ui --only=letters

func go() -> void:
	var only := World.arg("only", "letters,pages").split(",")
	if only.has("letters"): await letters()
	if only.has("pages"): await pages()
	if only.has("inch"): await last_inch()
	if only.has("game"): await game()
	if only.has("play"): await play()
	if only.has("apart"): await apart()
	if only.has("loading"): await loading()
	if only.has("idle"): idle()
	if only.has("leave"): await leave()


func _back(tone := Color(0.30, 0.27, 0.24)) -> ColorRect:
	var r := ColorRect.new()
	r.color = tone
	r.size = Vector2(4000, 1080)
	(World.ui as Ui).root.add_child(r)
	return r


func letters() -> void:
	var ui := World.ui as Ui
	var r := _back()
	var p := Paper.new(Vector2(1180, 900), Paper.NOTE, Paper.TOP | Paper.BOTTOM, 3.0)
	p.position = Vector2(60, 90)
	r.add_child(p)
	p.tape(Vector2(590, 8))
	var y := 40.0
	for row: Array in [["abcdefghijklmnopqrstuvwxyz", 56.0], ["ABCDEFGHIJKLMNOPQRSTUVWXYZ", 56.0], ["0123456789 .,:;!?'\"-–()/&%+=*…×°→←↑↓✓♥ éäöüñ", 48.0],
			["The quick brown fox jumps over the lazy dog. The dog does not care.", 34.0], ["CRASH. favourite mug. Gravity still works, day 3, 14:30, 85%", 34.0],
			["Small words must be easy to read as well: you sit on the time, it is warm.", 26.0], ["blah blah SMOKEY blah blah OFF {blah blah blah}", 40.0]]:
		var i := Ink.new(row[0], row[1])
		i.position = Vector2(40, y)
		p.add_child(i)
		y += row[1] * 1.3
	var x := 40.0
	for d: StringName in Doodles.LIST:
		if d == &"window": continue
		var i := Ink.drawing(d, 56.0, Ink.RED if int(x) % 3 == 0 else Ink.LEAD, int(x) % 3)
		if x + i.size.x > 1140.0:
			x = 40.0
			y += 74.0
		i.position = Vector2(x, y)
		p.add_child(i)
		x += i.size.x + 18.0
	var s := Paper.new(Vector2(360, 110), Paper.STICKER)
	s.tint = Color(0.92, 0.55, 0.32)
	s.position = Vector2(1330, 120)
	r.add_child(s)
	var w := Ink.new("Gravity still works.", 40.0, Ink.CHALK, Ink.CRAYON, {"weight": 1.5})
	w.position = Vector2(26, 34)
	s.add_child(w)
	s.peel(Vector2(1, 0.8), 0.2)
	var b := Paper.new(Vector2(300, 260), Paper.STAR)
	b.tint = Color(0.86, 0.22, 0.17)
	b.position = Vector2(1360, 290)
	r.add_child(b)
	var c := Paper.new(Vector2(70, 70), Paper.SCRAP)
	c.position = Vector2(1330, 600)
	r.add_child(c)
	var g := Paper.new(Vector2(90, 90), Paper.RING)
	g.position = Vector2(1430, 590)
	g.fill(0.7)
	r.add_child(g)
	for a: String in ["use", "jump", "paw", "notes"]:
		var k := KeyCap.make(a)
		k.position = Vector2(1330 + ["use", "jump", "paw", "notes"].find(a) * 110, 730)
		r.add_child(k)
	var o := Ink.new("There is a bird. There is glass. Rude.", 36.0, Ink.CHALK, Ink.PEN, {"weight": 1.1}).outlined()
	o.position = Vector2(1270, 830)
	r.add_child(o)
	await wait(4)
	await snap("ui_letters", 0)
	expect(ui != null, "the screen is there")
	r.queue_free()


func pages() -> void:
	var ui := World.ui as Ui
	var r := _back(Color(0.45, 0.40, 0.34)) if World.stage.get_child_count() == 0 else null
	if r: ui.root.move_child(r, 0)
	var list: Array[Image] = []
	for what: StringName in [&"title", &"new_life", &"pause", &"settings", &"keys"]:
		ui.pages.call(what)
		await secs(2.4)
		list.append(await picture(1280))
		ui.menu.close_all()
		await wait(3)
	paste("ui_pages_%d" % get_window().size.y, list, 2)
	if r: r.queue_free()


## --title --only=inch,game. Verify real pointer hit zones, the moving paw and the return to play.
func last_inch() -> void:
	var ui := World.ui as Ui
	var shot := ui.title
	var page := ui.menu.page
	if not expect(shot != null and page != null, "title is open"): return
	await secs(2.2)
	await snap("last_inch", 0)
	expect(shot.current and is_equal_approx(shot.inset, TitleView.START), "initial focus leaves the mug alone")
	if shot._motion:
		var sight := -shot._motion.mouth().basis.z
		var lens := shot._motion.head_at().direction_to(shot.global_position)
		expect(sight.dot(lens) > 0.93, "the cat looks at the player on first launch")
	for bowl in SaladBowl.all:
		if is_instance_valid(bowl) and bowl.title == "salad bowl living":
			expect(not bowl.is_visible_in_tree(), "the original salad bowl stays off the title")
	var pointer := InputEventMouseMotion.new()
	var prev := shot.inset
	for i in TitleView.STEPS:
		if i == 0:
			pointer.global_position = page.sheet.get_global_transform() * (page.rows[1].position + Vector2(36, 36))
			page.mouse(pointer)
			page.mouse(pointer)
		else: await tap("ui_down" if i % 2 == 0 else "ui_up")
		await secs(0.55)
		expect(shot.inset < prev and is_equal_approx(shot.inset, lerpf(TitleView.START, TitleView.EDGE, float(i + 1) / TitleView.STEPS)), "selection %d moves the mug one step" % (i + 1))
		prev = shot.inset
		var m := shot._motion
		if m:
			var miss := m.paw_at(1).distance_to(m.title_paw)
			expect(miss < 0.008, "paw touches the mug, gap %.1f mm" % (miss * 1000))
	await snap("last_inch_edge", 0)
	ui.pages.settings()
	ui.menu.page.step(1)
	await secs(0.6)
	ui.menu.close()
	expect(is_equal_approx(prev, shot.inset), "settings and back leave the mug alone")
	page.step(1)
	await secs(0.9)
	expect(is_equal_approx(shot.inset, TitleView.START), "Smokey catches the mug for another round")
	page.step(-1)
	await secs(0.6)
	expect(shot.inset < TitleView.START, "moving back up also nudges the mug")


## Title, new life, play and pause in the real house, through the keys of a person. Needs the whole game and --title.
func game() -> void:
	var ui := World.ui as Ui
	var list: Array[Image] = []
	expect(World.state == &"title", "the game begins with the title")
	var shot := ui.title
	var motion := shot._motion
	await secs(2.0)
	ui.menu.page.choose(0, false)
	list.append(await picture(960))
	if ui.menu.page.rows.size() == 5: await tap("ui_down")
	await tap("ui_accept")
	await secs(1.0)
	var steps := 0
	while ui.menu.page.rows.size() != 5 and steps < 4:      # with a saved life "A new life" is the second row
		ui.menu.close()
		ui.pages.new_life()
		steps += 1
		await secs(0.6)
	list.append(await picture(960))
	await tap("ui_accept")
	await secs(2.0)
	expect(World.state == &"playing" and not get_tree().paused, "wake up starts the game")
	expect(World.cam.current, "the camera of the game is on")
	expect(not is_instance_valid(shot) and (not motion or motion.title_paw == null), "the table, camera and reaching pose are gone")
	expect(World.house.get_node(^"Living/CoffeeTable").visible, "the real coffee table is back")
	for bowl in SaladBowl.all:
		if is_instance_valid(bowl) and bowl.title == "salad bowl living":
			expect(bowl.visible, "the salad bowl is back in play")
	list.append(await picture(960))
	await tap("pause")
	await secs(1.2)
	expect(World.state == &"paused" and get_tree().paused, "Escape makes a pause")
	list.append(await picture(960))
	await tap("pause")
	await wait(3)
	expect(World.state == &"playing" and not get_tree().paused, "Escape again goes on")
	paste("ui_game", list, 2)


func tap(action: String) -> void:
	hold(action)
	await wait(2)
	release(action)
	await wait(2)


## The screen while one plays: stickers, thought, subtitles, note, prompts, signs, then notes, clothes and diary. Needs the whole game and --ui.
func play() -> void:
	var ui := World.ui as Ui
	var s := World.sim as Sim
	s.alive = true
	World.set_state(&"playing")
	s._morning()
	s.needs.frozen = true
	World.clock.set_time(13.0)
	var list: Array[Image] = []
	await secs(2.5)
	list.append(await picture(1280))
	s.needs.value[&"hunger"] = 0.95
	s.needs.value[&"play"] = 0.7
	World.cat.energy_burst = 1.0
	for n in 3:
		ui.hud.stick(Comments.pick(["broke", "spilled", "fell"][n], ["mug", "milk", "book"][n], [["eyes"], [], ["chain"]][n], ["favourite mug", "milk", "book"][n]), [96, 14, 41][n], ["eye contact", "", "3 in a row"][n])
		await secs(0.3)
	Bus.thought.emit("There is a bird. There is glass. Rude.", 4.0)
	Bus.human_said.emit("oh no SMOKEY not the good mug OFF the TABLE!", &"angry", Vector3.ZERO)
	await secs(1.2)
	list.append(await picture(1280))
	await secs(2.75)
	list.append(await picture(1280))
	Bus.wish_done.emit(&"mug", s.wishes.today[0].words)
	await secs(1.8)
	list.append(await picture(1280))
	s.wishes.today[1].done = true
	s.wishes.plans.values()[0].have = 0
	s.wishes.plans.values()[-1].done = true
	s.mischief.today = 320
	s.mischief.best = {"words": "CRASH. favourite mug", "points": 96, "what": "favourite mug"}
	s.mischief.count = 9
	s.mischief.longest = 4
	for what: Callable in [ui.show_notes, ui.show_diary.bind(Diary.write(s)), ui._rest.bind(ui.pages.dress)]:
		what.call()
		await secs(1.0 if list.size() != 5 else 9.0)
		list.append(await picture(1280))
		ui.go_on()
		await wait(4)
	paste("ui_play_%d" % get_window().size.y, list, 2)
	expect(list.size() == 7, "all pages were drawn")


## The words of Robin, the thought and the keys never lie over each other: every line of Robin, as heard on the first day and when all words are known, with three keys and a long thought. Needs --ui.
func apart() -> void:
	var hud: Control = (World.ui as Ui).hud
	World.sim.alive = true
	World.set_state(&"playing")
	World.sim.needs.frozen = true
	await secs(2.0)
	hud.set_process(false)                                            # it would look for the real keys
	hud.new_keys()
	for a: Array in [["zoomies", "Zoomies!"], ["mouth", "Take the detergent bottle"], ["use", "Curl up on the warm towels"]]: hud._prompts[a[0]] = [a[1], hud._prompt(a[0], a[1])]
	var bad: Array[String] = []
	var most := 0.0
	var longest := ""
	var n := 0
	for thought: String in ["", "The water in the bowl is from today. You want the water in the glass. Robin forgets the important things."]:
		if thought != "": hud.think(thought, 60.0)
		for list: Array in MindWords.LINES.values():
			for l: Array in list:
				for words: String in [MindWords.line(l[2]), String(l[2]).to_upper()]:
					hud.say(words, &"calm", Vector3.ZERO)
					n += 1
					var boxes: Array[Rect2] = [Rect2(hud._said.position, hud._said.size)]
					if is_instance_valid(hud._thought): boxes.append(Rect2(hud._thought.position, hud._thought.size))
					for a: String in hud._prompts: boxes.append(Rect2(hud._prompts[a][1].position, hud._prompts[a][1].size))
					for i in boxes.size(): for k in i: if boxes[i].intersects(boxes[k]) and bad.size() < 8: bad.append("%s: %s and %s" % [words.left(50), boxes[k], boxes[i]])
					if boxes[0].size.y * 5000.0 + boxes[0].size.x > most:
						most = boxes[0].size.y * 5000.0 + boxes[0].size.x
						longest = words
			if n % 40 < 4: await wait(1)
	expect(bad.is_empty(), "%d lines of Robin, nothing overlaps %s" % [n, "; ".join(bad)])
	hud.say(longest, &"calm", Vector3.ZERO)
	await secs(1.2)
	var film: Array[Image] = [await picture(1280)]
	hud._go(hud._thought)
	hud.say("oh no SMOKEY not the good mug OFF the TABLE!", &"angry", Vector3.ZERO)
	await secs(0.6)
	film.append(await picture(1280))
	hud._go(hud._said)
	await wait(2)
	expect((hud._prompts["zoomies"][1] as Control).position.y == hud.KEYS_LOW, "the keys go back to their place")
	paste("ui_apart_%d" % get_window().size.y, film, 1)


## The loading screen at three moments.
func loading() -> void:
	var list: Array[Image] = []
	for share: float in [0.15, 0.62, 1.0]:
		var l: Node = load("res://src/ui/loading.gd").new()
		add_child(l)
		l.call(&"tell", share, "A cat wakes up")
		await secs(3.2)
		list.append(await picture(960))
		l.queue_free()
		await wait(2)
	paste("ui_loading", list, 3)


## --mods=core,ui --only=idle. Feed both orders of window events without taking the user's focus.
func idle() -> void:
	var ui := World.ui as Ui
	var cap := Engine.max_fps
	var disabled := get_viewport().disable_3d
	var state := World.state
	get_viewport().disable_3d = false
	World.set_state(&"title")
	Engine.max_fps = 0
	ui._process(0.0)
	expect(Engine.max_fps == 0, "a benchmark stays uncapped even on the title")
	World.is_test = false
	World.is_booted = false
	ui._process(0.0)
	World.is_booted = true
	World.is_test = true
	expect(Engine.max_fps == 0, "boot runs without a title limit")

	_drawing(true, false, 30, false, "title")
	_drawing(false, false, 10, false, "title loses focus")
	_drawing(true, false, 30, false, "title regains focus")
	World.set_state(&"playing")
	_drawing(true, false, 0, false, "play restores unlimited drawing")
	Engine.max_fps = 72
	ui.pause()
	_drawing(true, false, 30, false, "pause")
	_drawing(false, true, 10, true, "minimized during pause")
	_drawing(true, true, 10, true, "focus returns first")
	_drawing(true, false, 30, false, "visible and still paused")
	_drawing(false, true, 10, true, "minimized again")
	_drawing(false, false, 10, false, "visibility returns first")
	_drawing(true, false, 30, false, "focus returns during pause")
	ui.go_on()
	_drawing(true, false, 72, false, "resume restores the play cap")

	Engine.max_fps = 20
	ui.pause()
	_drawing(true, false, 20, false, "lower play cap")
	_drawing(false, false, 10, false, "focus lost")
	_drawing(true, false, 20, false, "focus restores the lower cap")
	Engine.max_fps = 6
	get_viewport().disable_3d = true
	_drawing(false, true, 6, true, "already limited before minimizing")
	ui.go_on()
	_drawing(true, false, 6, true, "preserve outside limits and disabled 3D")
	Engine.max_fps = cap
	get_viewport().disable_3d = disabled
	World.set_state(state)


func _drawing(focused: bool, minimized: bool, fps: int, disabled: bool, what: String) -> void:
	(World.ui as Ui)._update_drawing(focused, minimized)
	expect(Engine.max_fps == fps and get_viewport().disable_3d == disabled, what)


## Somebody presses "Leave the game" in the pause. The program must end by itself with exit 0, without a RESULT line of this test.
func leave() -> void:
	var ui := World.ui as Ui
	World.set_state(&"playing")
	await tap("pause")
	await secs(0.8)
	ui.menu.page.choose(4)
	print("  leaving with: ", ui.menu.page.rows[4].label.text)
	await tap("ui_accept")
	await secs(5.0)
	expect(false, "the game should have ended")
