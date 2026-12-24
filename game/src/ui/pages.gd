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
	var p := Page.new(Vector2(600, 560), "", Paper.BOTTOM | Paper.RIGHT)
	p.sheet.tape(Vector2(300, 6), -3.0, 130.0)
	var y := 60.0
	var life: Dictionary = World.sim.call(&"life") if World.sim and World.sim.has_method(&"life") else {}
	if not life.is_empty():
		p.button("Go on as %s" % life.name, Vector2(70, y), func() -> void: ui.play(), "Day %d. The human still thinks it was the wind." % life.day)
		y += 66.0
	p.button("A new life", Vector2(70, y), new_life, "You have nine. Nobody counts." if not life.is_empty() else "Small, gray, innocent.")
	p.button("Settings", Vector2(70, y + 66.0), settings)
	p.button("Keys", Vector2(70, y + 132.0), keys)
	p.button("Leave the game", Vector2(70, y + 198.0), func() -> void: ui.leave_game(), "The house will manage. Probably not.")
	p.foot = p.text(" ", Vector2(74, 440), 33.0, Ink.RED, 470.0, Ink.PEN)
	var head := Ink.new("Housecat", 190.0, Ink.CHALK, Ink.PEN, {"weight": 1.05, "seed": 11}).outlined(Color(0.06, 0.045, 0.05, 0.55), 1.7)
	head.position = Vector2(20, -262)
	p.add_child(head)
	head.write_in(1.8, 0.3)
	menu.open(p, Vector2(110, 420), -1.0)
	p.choose(0, false)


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
	var p := Page.new(Vector2(700, 600), "A pause")
	p.back = ui.go_on
	p.sheet.tape(Vector2(350, 4), 3.0, 130.0)
	p.text(clock_words(), Vector2(68, 112), 32.0)
	p.button("Go on", Vector2(66, 176), ui.go_on)
	p.button("Settings", Vector2(66, 238), settings)
	p.button("Keys", Vector2(66, 300), keys)
	p.button("Leave the game", Vector2(66, 362), ui.leave_game, "Everything important is written down.")
	var joke: String = PAUSED[randi() % PAUSED.size()]
	for r in p.rows: if r.hint == "": r.hint = joke
	p.foot = p.text(joke, Vector2(70, 478), 33.0, Ink.RED, 560.0, Ink.PEN)
	var c := Ink.drawing(&"cat", 120.0, Ink.LEAD, Ink.PENCIL, 0.9)
	c.position = Vector2(490, 190)
	p.sheet.add_child(c)
	c.write_in(0.8, 0.15)
	menu.open(p, Vector2(ui.wide * 0.5 - 350.0, 220), -0.8)
	p.choose(0, false)


# --- settings ---

func settings() -> void:
	var p := Page.new(Vector2(1520, 900), "Settings")
	p.back = menu.close
	var x := 66.0
	var y := 170.0
	var w := 640.0
	p.text("Picture", Vector2(x, 126), 34.0, Ink.RED, 0.0, Ink.CRAYON)
	p.choice("Quality", Vector2(x, y), w, "video/quality", [0, 1, 2, 3], LEVELS)
	p.choice("Sharpness", Vector2(x, y + 54), w, "video/render_scale", [0.0, 0.5, 0.59, 0.67, 0.77, 1.0], ["as the quality", "50%", "59%", "67%", "77%", "100%"])
	p.slider("Wide view", Vector2(x, y + 108), w, "video/fov", 50.0, 85.0, 1.0, func(v: float) -> String: return "%d°" % int(v))
	p.tick("Full screen", Vector2(x, y + 162), w, "video/fullscreen")
	p.tick("Wait for the screen", Vector2(x, y + 216), w, "video/vsync")
	p.text("Words", Vector2(x, y + 292), 34.0, Ink.RED, 0.0, Ink.CRAYON)
	p.tick("Subtitles", Vector2(x, y + 336), w, "game/subtitles")
	p.tick("Hints", Vector2(x, y + 390), w, "game/hints")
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
	[["forward", "left", "back", "right"], "Walk"], [["run"], "Run"], [["sneak"], "Sneak"], [["jump"], "Jump to where you look, climb"], [["paw"], "Tap: swat. Hold: push slowly"],
	[["stalk"], "Hold: stalk. Let go: pounce"], [["use"], "Eat, drink, scratch, open, curl up"], [["mouth"], "Take or drop with the mouth"], [["meow"], "Meow"],
	[["rest"], "Sit, loaf, lie. Hold: sleep"], [["groom"], "Wash"], [["zoomies"], "Zoomies, when you are full of energy"], [["sense"], "Hold: senses of a cat"], [["view"], "Look through your own eyes"],
	[["notes"], "Your notes"], [["pause"], "Pause"],
]

func keys() -> void:
	var p := Page.new(Vector2(1520, 900), "Keys")
	p.back = menu.close
	for i in KEYS.size():
		var at := Vector2(66.0 + 720.0 * (i / 8), 150.0 + (i % 8) * 76.0)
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
