extends Bench
## Looks at everything flat: handwriting, paper, every page of the menu. --only=letters,pages picks parts. Pictures: ui_*.jpg
##   TAG=ui bash tools/gd.sh 90 --resolution 1920x1080 -- --auto=t_ui --mods=core,ui --only=letters

func go() -> void:
	var only := World.arg("only", "letters,pages").split(",")
	if only.has("letters"): await letters()
	if only.has("pages"): await pages()
	if only.has("game"): await game()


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
	paste("ui_pages", list, 2)
	if r: r.queue_free()


## Title, new life, play and pause in the real house, through the keys of a person. Needs the whole game and --title.
func game() -> void:
	var ui := World.ui as Ui
	var list: Array[Image] = []
	expect(World.state == &"title", "the game begins with the title")
	for s in 3:
		await secs(2.6)
		list.append(await picture(960))
		if ui.title: ui.title._next()
	await tap("ui_down")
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
