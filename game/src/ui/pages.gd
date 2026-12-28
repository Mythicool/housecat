class_name Pages
extends RefCounted
## What stands on the pages of the menu: title, new life, pause, settings, keys. Menu shows them.

const PAUSED := [
	"The house is holding its breath.", "Nothing falls while you are away. Boring.", "Robin has not noticed anything. Yet.", "The mug is still very close to the edge.",
	"You sit on the time. It is warm.", "The vase says thank you.", "Even gravity needs a break.", "Somewhere a treat is waiting for you.",
]
const LEVELS := ["low", "medium", "high", "ultra"]

var ui: Ui
var menu: Menu


func _init(of: Ui) -> void:
	ui = of
	menu = of.menu


static func percent(v: float) -> String: return "%d%%" % roundi(v * 100.0)


static func clock_words() -> String:
	if World.clock == null: return ""
	var h: float = World.clock.hour
	var part := "at night" if h < 5.0 else ("in the morning" if h < 12.0 else ("in the afternoon" if h < 17.5 else ("in the evening" if h < 22.0 else "at night")))
	return "%d:%02d %s, day %d" % [(int(h) + 11) % 12 + 1, int(fmod(h, 1.0) * 60.0), part, World.clock.day]


# --- title ---

func title() -> void:
	var p := preload("res://src/ui/title_page.gd").new(ui.root)
	var life: Dictionary = World.sim.call(&"life") if World.sim and World.sim.has_method(&"life") else {}
	if not life.is_empty():
		p.option("Go on as %s" % life.name, ui.play, "Day %d. The human still thinks it was the wind." % life.day)
	var unreadable := World.sim is Sim and life.is_empty() and Save.exists()
	if unreadable:
		p.option("Retry loading", ui.play, "Could not read your save. It is still on disk.")
	var hint := "You have nine. Nobody counts." if not life.is_empty() else "Small, gray, innocent."
	if unreadable: hint = "Starting over will replace your unreadable save."
	p.option("A new life", new_life, hint)
	p.option("Settings", settings)
	p.option("Keys", keys)
	p.option("Leave the game", func() -> void: ui.leave_game(), "The house will manage. Probably not.")
	menu.open(p, Vector2.ZERO)
	p.choose(0, false)
	if ui.title: p.selection_changed.connect(ui.title.nudge)


func new_life() -> void:
	var p := Page.new(Vector2(820, 640), "A new life")
	p.back = menu.close
	p.row("Name", Vector2(66, 150), 690.0, &"name")
	var r := p.rows[0]
	r.read = func() -> Variant: return Cfg.v("game/cat_name")
	r.store = func(v: Variant) -> void: Cfg.put("game/cat_name", v)
	r.hint = "Type it. The cat will ignore every name equally."
	r.refresh()
	var coat := p.choice("Coat", Vector2(66, 214), 690.0, "", [&"gray", &"solid", &"tabby", &"tuxedo"], ["gray, a little striped", "plain gray", "tabby", "tuxedo"])
	coat.read = func() -> Variant: return World.cat.get_meta("body").coat_name if World.cat else &"gray"
	coat.store = func(v: Variant) -> void: World.cat.get_meta("body").set("coat_name", v)
	coat.hint = "All of them end up on the black trousers."
	coat.refresh()
	var bell := p.choice("Collar", Vector2(66, 278), 690.0, "", [true, false], ["red, with a bell", "none"])
	bell.read = func() -> Variant: return World.cat.get_meta("body").collar if World.cat else true
	bell.store = func(v: Variant) -> void: World.cat.get_meta("body").set("collar", v)
	bell.hint = "The bell warns the birds. And the mugs."
	bell.refresh()
	p.button("Wake up", Vector2(66, 382), func() -> void:
		if str(Cfg.v("game/cat_name")).strip_edges() == "": Cfg.put("game/cat_name", "Smokey")
		if World.sim and World.sim.has_method(&"begin_life"): World.sim.call(&"begin_life")
		ui.play(), "It is morning. Something stands on a table.")
	p.button("Back", Vector2(66, 446), menu.close)
	p.foot = p.text(" ", Vector2(70, 540), 33.0, Ink.RED, 680.0, Ink.PEN)
	menu.open(p, Vector2(130, 250), 0.8)
	p.choose(3, false)


# --- pause ---

func pause() -> void:
	var p := Page.new(Vector2(700, 640), "A pause")
	p.back = ui.go_on
	p.sheet.tape(Vector2(350, 4), 3.0, 130.0)
	p.text(clock_words(), Vector2(68, 112), 32.0)
	p.button("Go on", Vector2(66, 176), ui.go_on)
	p.button("Dress up", Vector2(66, 238), dress)
	p.button("Settings", Vector2(66, 300), settings)
	p.button("Keys", Vector2(66, 362), keys)
	p.button("Leave the game", Vector2(66, 424), ui.leave_game, "Save this life and quit.")
	var joke: String = PAUSED[randi() % PAUSED.size()]
	for r in p.rows: if r.hint == "": r.hint = joke
	p.foot = p.text(joke, Vector2(70, 530), 33.0, Ink.RED, 560.0, Ink.PEN)
	var c := Ink.drawing(&"cat", 120.0, Ink.LEAD, Ink.PENCIL, 0.9)
	c.position = Vector2(490, 190)
	p.sheet.add_child(c)
	c.write_in(0.8, 0.15)
	menu.open(p, Vector2(ui.wide * 0.5 - 350.0, 200), -0.8)
	p.choose(0, false)


func failed_exit() -> void:
	# A second close request or a failed retry must not stack another warning.
	if menu.page and menu.page.has_meta(&"failed_exit"):
		menu.page.choose(0, false)
		menu.page.rows[0].label.write_in(0.3)
		return
	var p := Page.new(Vector2(740, 490), "Could not save")
	p.set_meta(&"failed_exit", true)
	p.back = menu.close if menu.is_open() else ui.go_on
	p.text("If you quit now, you will lose progress\nsince the last save.", Vector2(68, 116), 32.0, Ink.RED)
	p.button("Retry save and quit", Vector2(66, 222), ui.leave_game)
	p.button("Back", Vector2(66, 286), p.back)
	p.button("Quit without saving", Vector2(66, 390), ui.quit_game)
	menu.open(p, Vector2(ui.wide * 0.5 - 370.0, 295), -0.8)


# --- clothes ---

func dress() -> void:
	var more := 0.0 if Charms.me == null else (128.0 if Charms.me.slots() > 1 else 64.0)
	var p := Page.new(Vector2(820, 560 + more), "Dress up")
	p.back = menu.close
	var s := World.sim as Sim
	if s:
		var have := func(prefix: String, always: Array) -> Array: return always + s.unlocked.filter(func(u: String) -> bool: return u.begins_with(prefix)).map(func(u: String) -> String: return u.trim_prefix("collar_"))
		var heads: Array = ["none"] + s.unlocked.filter(func(u: String) -> bool: return u in ["hat", "crown"])
		_clothes(p, "Collar", 150.0, "collar", have.call("collar_", ["red"]), "Big plans bring other colours.")
		_clothes(p, "Head", 214.0, "head", heads, "Nobody asked the cat." if heads.size() > 1 else "Nothing yet. A certain tree still stands.")
		_clothes(p, "Coat", 278.0, "coat", ["gray", "solid", "tabby", "tuxedo"], "A cat can change its mind. And its coat.")
	if Charms.me: for i in Charms.me.slots(): _charm(p, i, 342.0 + 64.0 * i)
	p.button("Back", Vector2(66, 380 + more), menu.close)
	p.foot = p.text(" ", Vector2(70, 464 + more), 32.0, Ink.RED, 680.0, Ink.PEN)
	menu.open(p, Vector2(ui.wide * 0.5 - 410.0, 240 - more * 0.5), 0.7)
	p.choose(0, false)


## What hangs beside the bell. With nine bells there is room for two, and two of them are something new.
func _charm(p: Page, slot: int, y: float) -> void:
	var c := Charms.me
	var ids: Array = ["none"] + c.unlocked().map(func(i: StringName) -> String: return String(i))
	var r := p.choice("Charm" if slot == 0 else "And", Vector2(66, y), 690.0, "", ids, ids.map(func(i: String) -> String: return "nothing" if i == "none" else (c.all[StringName(i)] as Charm).title.to_lower()))
	r.read = func() -> Variant: return String(c.worn[slot]) if c.worn.size() > slot else "none"
	r.store = func(v: Variant) -> void:
		var l := c.worn.duplicate()
		if str(v) == "none":
			if l.size() > slot: l.remove_at(slot)
		else:
			var id := StringName(str(v))
			if l.size() > slot:
				if l.has(id): l[1 - slot] = l[slot]           # the other place has it: they change places
				l[slot] = id
			else:
				if l.has(id): id = StringName(ids[ids.find(String(id)) % (ids.size() - 1) + 1])
				l.append(id)
		c.wear(l)
		r.hint = _charm_hint()
		for q in p.rows: if q != r and q.has_meta("charm"): q.refresh()
		if p.foot: p.foot.put(r.hint)
	r.set_meta("charm", true)
	r.hint = _charm_hint()
	r.refresh()


static func _charm_hint() -> String:
	var c := Charms.me
	if c.found.is_empty(): return "Eight cats have lost their bells in this house."
	if c.worn.is_empty(): return "%d of 9 bells. The collar has room." % c.found.size()
	if c.worn.size() == 2: return "%s. %s" % [c.title(), CharmPairs.LIST[CharmPairs.key(c.worn)].words]
	return (c.all[c.worn[0]] as Charm).words


func _clothes(p: Page, words: String, y: float, key: String, values: Array, hint: String) -> void:
	var s := World.sim as Sim
	var r := p.choice(words, Vector2(66, y), 690.0, "", values, values.map(func(v: String) -> String: return {"solid": "plain gray", "hat": "a red hat", "crown": "a paper crown"}.get(v, v)))
	r.read = func() -> Variant: return s.wear[key]
	r.store = func(v: Variant) -> void:
		s.wear[key] = v
		s.dress()
	r.hint = hint
	r.refresh()


# --- notes ---

func notes() -> void:
	var p := Page.new(Vector2(1560, 930), "Today")
	p.back = ui.go_on
	p.by_tab = true
	p.sheet.tape(Vector2(390, 4), -3.0, 130.0)
	p.sheet.tape(Vector2(1170, 4), 3.0, 130.0)
	p.text(clock_words(), Vector2(270, 58), 32.0)
	var s := World.sim as Sim
	if s == null:
		menu.open(p, Vector2(ui.wide * 0.5 - 780.0, 70), -0.4)
		return
	var y := 134.0
	for w in s.wishes.today: y += _wish(p, w, Vector2(70, y), 640.0, 40.0) + 22.0
	var m := s.mischief
	p.text("So far", Vector2(70, 640), 36.0, Ink.RED, 0.0, Ink.CRAYON)
	p.text(m.title(), Vector2(70, 682), 54.0, Ink.BLUE, 0.0, Ink.PEN)
	p.text("%d points" % m.today + (". Best: %s" % m.best.words if not m.best.is_empty() else ""), Vector2(72, 748), 31.0, Ink.LEAD, 640.0)
	p.text("Big plans", Vector2(790, 60), 44.0, Ink.RED, 0.0, Ink.CRAYON)
	y = 130.0
	var all := s.wishes.plans.values().filter(func(w: Dictionary) -> bool: return World.clock.day > 1 or w.done or not w.when.has("goat"))
	var small := 28.0 if all.size() < 16 else 25.0
	for w: Dictionary in all: y += _wish(p, w, Vector2(790, y), 700.0, small) + (9.0 if all.size() < 16 else 6.0)
	p.button("Back to work", Vector2(70, 840), ui.go_on)
	if Tricks.me: _tab(p, "Dares and records", 1130.0, nonsense, not Tricks.me.records.rooms.is_empty() and int(s.hints.get("leaf", 0)) == 0)
	if Album.me and not Album.me.shots.is_empty(): _tab(p, "Pictures", 830.0, Album.me.leaf.bind(self, 0))
	menu.open(p, Vector2(ui.wide * 0.5 - 780.0, 70), -0.4)


## A red tab of paper that looks out from behind the sheet at its upper edge. nods: there is something new behind it.
func _tab(p: Page, words: String, x: float, act: Callable, nods := false) -> void:
	var r := p.button(words, Vector2(x + 34.0, -50.0), act)
	r.label.color = Ink.CHALK
	var t := Paper.new(Vector2(r.size.x + 56.0, 110.0), Paper.NOTE, Paper.TOP, 3.0)
	t.tint = Color(0.70, 0.13, 0.11)
	t.position = Vector2(x, -62.0)
	t.rotation_degrees = 0.8
	p.add_child(t)
	p.move_child(t, 0)
	if not nods: return
	var w := p.create_tween().set_loops(3).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_trans(Tween.TRANS_SINE)
	w.tween_interval(0.25)
	for up: float in [-16.0, 16.0]:
		w.tween_property(t, ^"position:y", up, 0.13).as_relative()
		w.parallel().tween_property(r, ^"position:y", up, 0.13).as_relative()


## The second leaf: records, dares, what was found. A quiet cat never needs it.
func nonsense() -> void:
	if World.sim: (World.sim as Sim).hints["leaf"] = 1
	var p := Page.new(Vector2(1560, 930), "Nonsense")
	p.back = menu.close
	p.by_tab = true
	p.sheet.tape(Vector2(390, 4), 3.0, 130.0)
	p.sheet.tape(Vector2(1170, 4), -3.0, 130.0)
	var t := Tricks.me
	p.text("Records", Vector2(70, 126), 40.0, Ink.RED, 0.0, Ink.CRAYON)
	var y := 186.0
	for r: String in ["kitchen", "living", "hall", "bedroom", "bath", "office", "utility"]:
		var n := t.records.in_room(r)
		p.text(Tricks.room_name(StringName(r)), Vector2(72, y), 38.0, Ink.BLUE, 0.0, Ink.PEN).modulate.a = 1.0 if n > 0 else 0.55
		if n > 0:
			var i := p.text(str(n), Vector2(0, y - 3.0), 42.0, Ink.RED if n == int(t.records.best.get("points", 0)) else Ink.LEAD, 0.0, Ink.PEN)
			i.position.x = 470.0 - i.size.x
			p.text("day %d" % int(t.records.rooms[r].day), Vector2(500, y + 6.0), 27.0)
		else: p.text("still in one piece", Vector2(338, y + 5.0), 28.0).modulate.a = 0.6
		y += 54.0
	if not t.records.best.is_empty():
		p.text("The best of all: %d" % int(t.records.best.points), Vector2(70, 596), 34.0, Ink.RED, 0.0, Ink.CRAYON)
		p.text(" + ".join(t.records.best.words), Vector2(72, 638), 31.0, Ink.LEAD, 620.0)
	var have: PackedStringArray = []
	for part: Array in [["charms", "bells"], ["secrets", "secrets"]]:
		var c := Tricks.count_of(part[0])
		if not c.is_empty(): have.append("%d of %d %s" % [c[0], c[1], part[1]])
	if have.is_empty() and not t.found.is_empty(): have.append("%d %s" % [t.found.size(), "secret" if t.found.size() == 1 else "secrets"])
	if not have.is_empty(): p.text("Found: " + ", ".join(have), Vector2(72, 764), 33.0, Ink.BLUE, 620.0, Ink.PEN)
	p.text("I dare you", Vector2(790, 60), 44.0, Ink.RED, 0.0, Ink.CRAYON)
	y = 134.0
	for d: String in t.dares.open: y += _wish(p, {"words": Dares.row(d)[1], "n": 1, "have": 0, "done": false}, Vector2(790, y), 700.0, 37.0) + 14.0
	y += 16.0
	p.text("Done: %d of %d" % [t.dares.done.size(), Dares.LIST.size()], Vector2(790, y), 34.0, Ink.RED, 0.0, Ink.CRAYON)
	y += 50.0
	var old := t.dares.done.keys()
	old.reverse()                                        # the newest first, and no more than the page has room for
	var small := old.size() > 12
	for k in mini(old.size(), 17): p.text("%s {day %d}" % [Dares.row(old[k])[1], int(t.dares.done[old[k]])], Vector2(792, y + k * (26.0 if small else 34.0)), 22.0 if small else 27.0, Ink.LEAD, 0.0, Ink.PEN)
	if old.size() > 17: p.text("and %d more" % (old.size() - 17), Vector2(792, y + 17 * 26.0), 22.0, Ink.LEAD, 0.0, Ink.PEN)
	p.button("Back", Vector2(70, 840), menu.close)
	menu.open(p, Vector2(ui.wide * 0.5 - 780.0, 70), 0.5)


## One line with a box. Returns its height.
func _wish(p: Page, w: Dictionary, at: Vector2, wide: float, letters: float) -> float:
	var box := Ink.drawing(&"tick_box", letters * 0.68, Ink.LEAD, Ink.PENCIL, 1.0)
	box.position = at + Vector2(0, letters * 0.14)
	p.sheet.add_child(box)
	var words: String = w.words
	if int(w.n) > 1 and not w.done: words += "  {%d of %d}" % [w.have, w.n]
	var i := p.text(words, at + Vector2(letters * 1.15, 0), letters, Ink.LEAD if w.done else Ink.BLUE, wide - letters * 1.15, Ink.PEN)
	i.modulate.a = 0.6 if w.done else 1.0
	if w.done:
		var ok := Ink.new("✓", letters * 1.5, Ink.RED, Ink.CRAYON, {"weight": 1.4})
		ok.position = at + Vector2(-2, -letters * 0.42)
		p.sheet.add_child(ok)
	return i.size.y


# --- diary ---

func diary(page: Dictionary) -> void:
	var p := Page.new(Vector2(900, 900), "Day %d" % page.day, Paper.LEFT)
	p.back = ui.go_on
	p.sheet.ruled(50.0, 118.0)
	var y := 124.0
	var wait := 0.5
	for l: String in page.lines:
		var i := Ink.new(l, 38.0, Ink.BLUE, Ink.PEN, {"wide": 750.0, "gap": 50.0 / 38.0})
		i.position = Vector2(78, y)
		p.sheet.add_child(i)
		wait = i.write_in(clampf(i.written.length / 1500.0, 0.4, 1.3), wait)
		y += i.written.lines * 50.0
	var s := Sticker.new(page.title, page.points, "you are", [0, 1, 1, 2, 2, 3, 3, 4, 4, 4, 4, 4][page.rank])
	s.position = Vector2(860.0 - s.size.x, 740.0)
	p.sheet.add_child(s)
	s.modulate.a = 0.0
	var t := s.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	t.tween_interval(wait)
	t.tween_callback(func() -> void:
		s.rotation = -0.07
		s.scale = Vector2.ONE * 1.8
		Sfx.ui(&"ui_sticker"))
	t.tween_property(s, ^"modulate:a", 1.0, 0.05)
	t.parallel().tween_property(s, ^"scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	p.button("Good night", Vector2(78, 810), ui.go_on)
	var x: float = Album.me.pin(p, page.day, wait + 0.45, ui.wide) if Album.me else ui.wide * 0.5 - 450.0
	menu.open(p, Vector2(x, 84), 0.8)
	Sfx.ui(&"ui_title")


# --- settings ---

func _restart_note(note: Ink) -> void:
	var changed := PackedStringArray()
	if Cfg.selected("video/quality") != Cfg.v("video/quality"): changed.append("Quality")
	if Cfg.selected("video/render_scale") != Cfg.v("video/render_scale"): changed.append("Sharpness")
	note.color = Ink.LEAD if changed.is_empty() else Ink.RED
	note.put("Quality and Sharpness take effect after a restart." if changed.is_empty() else "Restart Housecat to apply %s." % " and ".join(changed))


func _restart_choice(row: Page.Row, key: String, note: Ink) -> void:
	row.read = Cfg.selected.bind(key)
	row.store = func(value: Variant) -> void:
		if Cfg.put_on_restart(key, value): _restart_note(note)
		else:
			note.color = Ink.RED
			note.put("Could not save this change. Please try again.")
	row.refresh()


func settings() -> void:
	var p := Page.new(Vector2(1520, 900), "Settings")
	p.back = menu.close
	var x := 66.0
	var y := 170.0
	var w := 640.0
	p.text("Picture", Vector2(x, 126), 34.0, Ink.RED, 0.0, Ink.CRAYON)
	var note := p.text("", Vector2(292, 797), 32.0, Ink.LEAD, 1160.0, Ink.PEN)
	_restart_note(note)
	_restart_choice(p.choice("Quality", Vector2(x, y), w, "", [0, 1, 2, 3], LEVELS), "video/quality", note)
	_restart_choice(p.choice("Sharpness", Vector2(x, y + 54), w, "", [0.0, 0.5, 0.59, 0.67, 0.77, 1.0], ["as the quality", "50%", "59%", "67%", "77%", "100%"]), "video/render_scale", note)
	p.slider("Wide view", Vector2(x, y + 108), w, "video/fov", 50.0, 85.0, 1.0, func(v: float) -> String: return "%d°" % int(v))
	p.tick("Full screen", Vector2(x, y + 162), w, "video/fullscreen")
	p.tick("Wait for the screen", Vector2(x, y + 216), w, "video/vsync")
	p.text("Words", Vector2(x, y + 292), 34.0, Ink.RED, 0.0, Ink.CRAYON)
	p.tick("Subtitles", Vector2(x, y + 336), w, "game/subtitles")
	p.tick("Hints", Vector2(x, y + 390), w, "game/hints")
	p.tick("Slow motion", Vector2(x, y + 444), w, "game/slow_motion")
	p.slider("The picture shakes", Vector2(x, y + 498), w, "video/shake", 0.0, 1.0, 0.1, percent)
	x = 800.0
	p.text("Sound", Vector2(x, 126), 34.0, Ink.RED, 0.0, Ink.CRAYON)
	var i := 0
	for s: Array in [["All", "master"], ["Things", "effects"], ["Voices", "voice"], ["Music", "music"], ["The house", "ambience"]]:
		p.slider(s[0], Vector2(x, y + i * 54), w, "audio/" + s[1], 0.0, 1.0, 0.05, percent)
		i += 1
	p.text("Hands", Vector2(x, y + 292), 34.0, Ink.RED, 0.0, Ink.CRAYON)
	p.slider("Mouse speed", Vector2(x, y + 336), w, "control/mouse", 0.2, 3.0, 0.1, percent)
	p.slider("Stick speed", Vector2(x, y + 390), w, "control/stick", 0.2, 3.0, 0.1, percent)
	p.tick("Up is down", Vector2(x, y + 444), w, "control/invert_y")
	p.tick("The gamepad shakes", Vector2(x, y + 498), w, "control/vibration")
	p.button("Back", Vector2(66, 790), menu.close)
	menu.open(p, Vector2(ui.wide * 0.5 - 760.0, 88), 0.4)


# --- keys ---

const KEYS := [
	[["forward", "left", "back", "right"], "Walk"], [["run"], "Run"], [["sneak"], "Sneak. While running: belly slide"], [["jump"], "Jump to where you look. Hold: bounce"], [["paw"], "Tap: swat. Hold: push slowly"],
	[["stalk"], "Hold: stalk. Let go: pounce"], [["use"], "Eat, drink, scratch, open, curl up"], [["mouth"], "Take or drop. Hold: bite, do not let go"], [["meow"], "Meow"],
	[["rest"], "Sit, loaf, lie. Hold: sleep"], [["groom"], "Wash. Hold beside a thing: it is yours"], [["flop"], "Let go of all bones"], [["charm"], "Tap: the charm. Hold: the next one"], [["stalk", "forward"], "In the air, both: turn over"], [["zoomies"], "Zoomies, when you are full of energy"], [["sense"], "Hold: senses of a cat"], [["view"], "Look through your own eyes"],
	[["notes"], "Your notes"], [["pause"], "Pause"],
]

func keys() -> void:
	var p := Page.new(Vector2(1520, 900), "Keys")
	p.back = menu.close
	for i in KEYS.size():
		var at := Vector2(66.0 + 720.0 * (i / 10), 142.0 + (i % 10) * 64.0)
		var x := 0.0
		var done := {}
		for a: String in KEYS[i][0]:
			var word := KeyCap.word(a)
			if done.has(word): continue
			done[word] = true
			var k := KeyCap.with(word, 46.0)
			k.position = at + Vector2(x, 0)
			p.sheet.add_child(k)
			x += k.size.x + 6.0
		p.text(KEYS[i][1], at + Vector2(maxf(x + 16.0, 124.0), 2.0), 35.0, Ink.BLUE, 0.0, Ink.PEN)
	p.button("Back", Vector2(66, 790), menu.close)
	menu.open(p, Vector2(ui.wide * 0.5 - 760.0, 88), -0.4)
	p.choose(0, false)
