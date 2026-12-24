extends Control
## What you see while you play, as little as possible: one wish on a scrap of paper, keys for what is near, stickers for mischief, a thought of the cat, words of Robin, small signs when a need matters, a ring for the zoomies.

const SIGNS := {&"hunger": &"fish", &"thirst": &"drop", &"sleep": &"moon", &"litter": &"tray", &"coat": &"comb", &"claws": &"claws", &"play": &"ball", &"warmth": &"sun"}
const MATTERS := 0.62
const HINTS := [["walk", ["forward", "left", "back", "right"], "Walk. The mouse looks around"], ["jump", ["jump"], "Jump to the place you look at"], ["sense", ["sense"], "Hold. The nose knows where to find what you want"], ["paw", ["paw"], "Tap to swat. Hold to push. Slowly"], ["notes", ["notes"], "Read what you want today"],
	["flop", ["flop"], "Let go of all bones"], ["flip", ["stalk"], "Hold it, press a direction: turn over"]]
const LATE := 90.0               ## the two of the nonsense come after so many seconds awake

var ui: Ui
var cat: Cat
var cost_usec := 0
var _note: Paper
var _note_wish := {}
var _note_time := 0.0
var _busy_note := false
var _prompts := {}               ## action -> [words, node]
var _low := Control.new()
var _stickers: Array[Sticker] = []
var _thought: Ink
var _said: Ink
var _signs := {}
var _ring: Paper
var _ring_seen := 0.0
var _hint := 0
var _hint_way := 0.0
var _hint_wait := 3.0
var _hint_up := 0.0              ## how long a late hint stands there
var _awake := 0.0
const FIRST := 5                 ## the hints of the first minutes, the others are nonsense
var _wait := 0.0
var _off_floor: StringName = &"" ## limp or ride
var _off_time := 0.0
var _news: Array = []            ## [words, small words] of notices that wait: a wish came true, something came into the house
const KEYS_X := 300.0            ## from the middle of the screen to the keys
const KEYS_LOW := 872.0          ## the lowest one
var _news_left := 0.0
var _strip: RunStrip             ## the run of tricks that goes on now
var _notes_up := 0               ## tones of this run, each a half step higher
var scents := Scents.new()       ## what the nose knows, key "sense"


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	cat = World.cat as Cat
	visible = false
	scents.hud = self
	add_child(scents)
	add_child(_low)
	_ring = Paper.new(Vector2(46, 46), Paper.RING)
	_ring.tint = Color(1.0, 0.80, 0.32)
	_ring.modulate.a = 0.0
	add_child(_ring)
	Bus.state_changed.connect(func(s: StringName) -> void: visible = s == &"playing" and (not World.is_test or World.args.has("ui")))
	Bus.thought.connect(think)
	Bus.human_said.connect(say)
	Bus.wish_done.connect(_wish_done)
	Bus.unlocked.connect(func(_id: StringName, title: String) -> void: _news.append(["Robin has brought", title]))
	if World.sim:
		var s := World.sim as Sim
		s.mischief.scored.connect(func(words: String, points: int, _k: StringName, tags: Array) -> void: stick(words, points, _top(tags, s.mischief.chain)))
		s.wishes.moved.connect(func(w: Dictionary) -> void: if not w.done and w.event != "points": _show_wish(w))      # points move all the time, the sticker tells them
		s.day_told.connect(_evening)
	if Tricks.me:
		Tricks.me.run.added.connect(_trick)
		Tricks.me.run.ended.connect(_run_over)
		Tricks.me.innocent.done.connect(_innocent)
		Tricks.me.records.broken.connect(_record)
		Tricks.me.dares.won.connect(func(_id: String, words: String) -> void: _later(["Somebody dared you", words]))


func place() -> void:
	size = Vector2(ui.wide, 1080.0)
	_low.position = Vector2(ui.wide * 0.5, 0)


static func _top(tags: Array, chain: int) -> String:
	if chain >= 3: return "%d in a row" % chain
	return {"eyes": "eye contact", "zoom": "at full speed", "slow": "on purpose", "first": "first time", "seen": "with a witness", "high": "from high up", "many": "all at once"}.get(tags[0] if not tags.is_empty() else "", "")


# --- stickers ---

func stick(words: String, points: int, top := "", loud := -1, tint := Color(0, 0, 0, 0)) -> void:
	if not visible: return
	_stickers = _stickers.filter(func(s: Variant) -> bool: return is_instance_valid(s) and not s.falling)
	while _stickers.size() >= 4: (_stickers.pop_front() as Sticker).fall()
	var s := Sticker.new(words, points, top, loud)
	if tint.a > 0.0: s.tint = tint
	var y := 210.0
	for o in _stickers: y = maxf(y, o.position.y + o.size.y + 16.0)
	if y + s.size.y > 900.0: y = 210.0
	s.position = Vector2(ui.wide - 70.0 - s.size.x - randf() * 40.0, y)
	add_child(s)
	_stickers.append(s)
	s.slap()


## Where the next sticker lands, about.
func sticker_place() -> Vector2: return Vector2(ui.wide - 260.0, 300.0)


# --- runs of tricks ---

## Every trick has a tone, a half step above the one before. The paper comes with the second word, or when the first is great.
func _trick(item: Dictionary, grew: bool) -> void:
	if not visible or cat == null: return
	var run := Tricks.me.run
	if run.items.size() == 1 and not grew: _notes_up = 0
	var up := 60 + mini(_notes_up, 26)
	_notes_up += 1
	Sfx.note(&"vibes", up, cat.global_position + Vector3.UP * 0.3, 5.0 if run.has_paper() else -3.0)
	if not run.has_paper(): return
	if is_instance_valid(_strip) and not _strip.over: _strip.grow(item, grew)
	else:
		if is_instance_valid(_strip): _strip.hurry()
		_strip = RunStrip.new(self, run)
		add_child(_strip)
		_strip.nod(0.06)
	_strip.goal(run.room(), Tricks.me.best_in(run.room()))


func _run_over(bill: Dictionary) -> void:
	if not visible or not bill.paper or not is_instance_valid(_strip) or _strip.over: return
	var n: int = bill.words.size()
	_strip.finish(bill, Comments.pick("run:%d" % Comments.size_of_run(bill.points)), "%d in one go" % n if n > 1 else "just like that")


## The news of a record waits until the paper is stamped.
func _record(room: StringName, points: int, before: int) -> void: _later(["%s record. %d." % [Tricks.room_name(room), points], "", str(before)])


func _later(n: Array) -> void:
	var t := create_tween()
	t.tween_interval(1.5)
	t.tween_callback(func() -> void:
		_news.push_front(n)
		for i in 4: Sfx.note(&"vibes", [74, 78, 81, 86][i], cat.global_position + Vector3.UP * 0.3 * i, 4.0) )


func _innocent(points: int, seen: bool) -> void:
	_learn("innocent")
	stick("Nothing happened.", points, "Robin looked. You washed" if seen else "", 0, Color(0.52, 0.52, 0.53))


## The upper edge of the words at the lower edge of the screen, as far as they reach over x.
func words_top(x: float) -> float:
	var top := 1080.0
	for w: Variant in [_thought, _said]:
		if not is_instance_valid(w) or (w as Ink).is_queued_for_deletion(): continue
		var i := w as Ink
		if ui.wide * 0.5 + i.position.x < x + 20.0: top = minf(top, i.position.y)
	return top


# --- words ---

func think(words: String, seconds: float) -> void:
	if not visible: return
	if is_instance_valid(_thought): _thought.queue_free()
	_thought = Ink.new(words, 38.0, Ink.CHALK, Ink.PEN, {"wide": 900.0, "align": 0.5, "weight": 1.2}).outlined()
	_low.add_child(_thought)
	_keep_apart()
	var t := _thought.create_tween()
	t.tween_interval(maxf(seconds, 2.0 + words.length() * 0.055))
	t.tween_property(_thought, ^"modulate:a", 0.0, 0.5)
	t.tween_callback(_go.bind(_thought))
	_thought.write_in(minf(words.length() * 0.018, 0.9))


## Robin speaks. Words that the cat knows come in capitals, the rest is blah.
func say(words: String, mood: StringName, _at: Vector3) -> void:
	if not visible or not Cfg.v("game/subtitles"): return
	if is_instance_valid(_said): _said.queue_free()
	var tint: Color = {&"angry": Color(1.0, 0.80, 0.62), &"happy": Color(1.0, 0.92, 0.62), &"baby_talk": Color(1.0, 0.86, 0.90)}.get(mood, Color(1.0, 0.94, 0.74))
	_said = Ink.new(heard(words), 40.0, tint, Ink.PEN, {"wide": 1000.0, "align": 0.5, "weight": 1.35, "pale": Color(0.78, 0.76, 0.74)}).outlined()
	_low.add_child(_said)
	_keep_apart()
	var t := _said.create_tween()
	t.tween_interval(1.8 + words.length() * 0.06)
	t.tween_property(_said, ^"modulate:a", 0.0, 0.4)
	t.tween_callback(_go.bind(_said))


func _go(words: Ink) -> void:
	words.queue_free()
	_keep_apart()


## From below: the thought, what Robin says, the keys. A long line pushes up what stands above it, a short one moves nothing.
func _keep_apart() -> void:
	var top := 1002.0
	var keys := KEYS_LOW
	for w: Variant in [_thought, _said]:
		if not is_instance_valid(w) or (w as Ink).is_queued_for_deletion(): continue
		var i := w as Ink
		i.position = Vector2(-i.size.x * 0.5, (1052.0 if w == _thought else top - 6.0) - i.size.y)
		top = minf(top, i.position.y)
		if i.size.x * 0.5 > KEYS_X - 20.0: keys = minf(keys, i.position.y - 54.0)
	_line_up(keys)


static func heard(words: String) -> String:
	var out: PackedStringArray = []
	var row := 0
	for w in words.split(" ", false):
		if w == w.to_upper() and w != w.to_lower():
			out.append(w)
			row = 0
		else:
			row += 1
			var end := w.right(1) if w.right(1) in [".", "!", "?", ","] else ""
			if row <= 3: out.append("{blah%s}" % end)
	return " ".join(out)


# --- the note with one wish ---

## A new morning: the note begins with something fresh.
func new_note() -> void:
	_note_wish = {}
	_news.append(["A new day", "five new wishes, see your notes"])


func _show_wish(w: Dictionary) -> void:
	if _busy_note: return
	_note_wish = w
	_note_time = 0.0
	var words: String = w.words
	var i := Ink.new(words, 31.0, Ink.BLUE, Ink.PEN, {"wide": 300.0, "gap": 0.94})
	var many: bool = int(w.n) > 1
	var fresh := _note == null
	if _note: _note.queue_free()
	_note = Paper.new(Vector2(maxf(i.size.x + 62.0, 240.0), i.size.y + (62.0 if many else 38.0)), Paper.NOTE, Paper.BOTTOM, 6.0)
	i.position = Vector2(30, 20)
	_note.add_child(i)
	if many:
		var n := Ink.new("%d of %d" % [w.have, w.n], 25.0, Ink.RED, Ink.PENCIL, {"seed": 4})
		n.position = Vector2(30, 22.0 + i.size.y)
		_note.add_child(n)
	_note.tape(Vector2(_note.size.x * 0.5, 3.0), 3.0, 84.0)
	_note.rotation_degrees = -1.6
	_note.position = Vector2(38, 34)
	add_child(_note)
	if fresh: i.write_in()


func _wish_done(id: StringName, words: String) -> void:
	if not visible: return
	var big := false
	for r: Array in WishList.BIG: if r[0] == String(id): big = true
	if big: _news.push_front(["A big plan is done", words])
	_busy_note = false
	_show_wish({"id": String(id), "words": words, "n": 1, "have": 1, "done": true})
	_busy_note = true
	Sfx.ui(&"ui_wish")
	var i := _note.get_child(0) as Ink
	for l in i.written.lines:
		var s := Ink.drawing(&"under", 13.0, Ink.RED, Ink.CRAYON, 1.6)
		s.scale.x = (i.written.ends[l] + 16.0) / s.size.x
		s.position = i.position + Vector2(-8.0, 16.0 + l * 31.0 * 0.94)
		_note.add_child(s)
		s.write_in(0.25, 0.25 + l * 0.22)
	var ok := Ink.new("✓", 80.0, Ink.RED, Ink.CRAYON, {"weight": 1.5})
	ok.position = Vector2(_note.size.x - 58.0, _note.size.y - 74.0)
	_note.add_child(ok)
	ok.write_in(0.25, 0.7)
	var note := _note
	var t := note.create_tween()
	t.tween_interval(3.2)
	t.tween_property(note, ^"position:y", -note.size.y - 60.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void:
		_busy_note = false
		_note_wish = {}
		_note = null
		note.queue_free())


func _next_wish(dt: float) -> void:
	_note_time += dt
	if _busy_note or World.sim == null: return
	if not _note_wish.is_empty() and _note_time < (45.0 if (World.sim as Sim).wishes.today.has(_note_wish) else 7.0): return          # the news of a big plan does not hide the wish of today for long
	var list := (World.sim as Sim).wishes.left()
	if list.is_empty():
		if _note: _note.queue_free()
		_note = null
		return
	var i := 0
	for k in list.size(): if list[k].id == _note_wish.get("id", ""): i = (k + 1) % list.size()
	_show_wish(list[i])


# --- keys for what is near ---

func new_keys() -> void:
	for a: String in _prompts: (_prompts[a][1] as Node).queue_free()
	_prompts.clear()


func _find_prompts() -> void:
	var want := {}
	var use := cat.get_node_or_null("Use") as CatUse
	var mouth := cat.get_node_or_null("Mouth") as CatMouth
	var paw := cat.get_node_or_null("Paw") as CatPaw
	if _hint < HINTS.size() and _hint_wait <= 0.0: want["hint"] = HINTS[_hint][2]
	if cat.acts.is_busy(): want["use"] = "Stop"
	elif use and use.words() != "": want["use"] = use.words()
	if cat.bite.on: want["mouth"] = "Hold on. Or let go" if _learned("bite") < 3 else ""
	elif is_instance_valid(cat.holding): want["mouth"] = "Hold: tie the thread" if not Bungee.can_tie(cat).is_empty() else "Drop the " + _name(cat.holding)
	elif mouth and is_instance_valid(mouth.near): want["mouth"] = "Take the " + _name(mouth.near)
	if Cfg.v("game/hints") and paw and _hint > 3 and is_instance_valid(paw.target) and _learned("pushes") < 4 and not cat.acts.is_still(): want["paw"] = "Hold: push"
	if cat.energy_burst >= 1.0 and not cat.zooming and cat.mode == Cat.Mode.GROUND and _ring_seen < 9.0: want["zoomies"] = "Zoomies!"
	if Tricks.me and Tricks.me.innocent.is_time() and cat.mode == Cat.Mode.GROUND and _learned("innocent") < 6: want["groom"] = "Look innocent"
	if not want.has("mouth") and _learned("bite") < 5 and cat.mode == Cat.Mode.GROUND and absf(cat.speed) < 1.2 and cat.bite.find(): want["mouth"] = "Hold: bite"
	if want.get("mouth", " ") == "": want.erase("mouth")
	var jump := _jump_words()
	if jump != "" and not (want.has("hint") and HINTS[_hint][0] == "jump"): want["jump"] = jump
	var changed := false
	for a: String in _prompts.keys():
		if want.get(a, "") == _prompts[a][0]: continue
		(_prompts[a][1] as Node).queue_free()
		_prompts.erase(a)
		changed = true
	for a: String in want:
		if _prompts.has(a): continue
		_prompts[a] = [want[a], _prompt(a, want[a])]
		changed = true
	if changed: _keep_apart()


## The key that gives a limp cat its bones back, and the one that leaves a ride. Often at the beginning, later only for who lies there and waits.
func _jump_words() -> String:
	var s := cat.stunt
	var now: StringName = &"limp" if cat.mode == Cat.Mode.FLOP else (&"ride" if cat.mode == Cat.Mode.RIDE else &"")
	if now != _off_floor:
		if _off_floor != &"" and _off_time > 0.5: _learn(String(_off_floor))
		_off_floor = now
		_off_time = 0.0
	_off_time += 0.12
	if now == &"limp" and (_learned("limp") < 6 and _off_time > 0.4 or s.limp.lies > 1.5): return "Get up"
	if now == &"ride" and (_learned("ride") < 12 or _off_time < 3.0) and is_instance_valid(s.on) and s.on.has_method(&"ride_words"):
		var w: String = s.on.call(&"ride_words")
		return w.left(1).to_upper() + w.substr(1)
	return ""


static func _name(n: Node) -> String: return String((n as Prop).kind).replace("_", " ") if n is Prop else "thing"


func _prompt(action: String, words: String) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var x := 0.0
	var done := {}
	for a: String in (HINTS[_hint][1] if action == "hint" else [action]):
		var word := KeyCap.word(a)
		if done.has(word): continue
		done[word] = true
		var k := KeyCap.with(word, 42.0)
		k.position.x = x
		c.add_child(k)
		x += k.size.x + 6.0
	var i := Ink.new(words, 35.0, Ink.CHALK, Ink.PEN, {"weight": 1.15}).outlined()
	i.position = Vector2(x + 8.0, 4.0)
	c.add_child(i)
	c.size = Vector2(x + 8.0 + i.size.x, 44.0)
	_low.add_child(c)
	c.modulate.a = 0.0
	c.create_tween().tween_property(c, ^"modulate:a", 1.0, 0.12)
	return c


## One below the other at the right side of the cat, so the cat itself stays free.
func _line_up(y: float) -> void:
	for a: String in ["jump", "zoomies", "paw", "mouth", "use", "groom", "hint"]:
		if not _prompts.has(a): continue
		(_prompts[a][1] as Control).position = Vector2(KEYS_X, y)
		y -= 56.0


# --- the first minutes ---

func _learned(what: String) -> int: return int((World.sim as Sim).hints.get(what, 0)) if World.sim else 99


func _learn(what: String) -> void:
	if World.sim: (World.sim as Sim).hints[what] = _learned(what) + 1


func _teach(dt: float) -> void:
	_hint_wait -= dt
	_awake += dt
	while _hint < HINTS.size() and (_learned(HINTS[_hint][0]) > 0 or not Cfg.v("game/hints")): _hint += 1
	if _hint >= HINTS.size(): return
	if _hint >= FIRST:                                   # once each, then never again
		if _awake < LATE or cat.is_busy() and HINTS[_hint][0] == "flop" or HINTS[_hint][0] == "flip" and not _flies_far(): _hint_wait = maxf(_hint_wait, 0.4 if _hint_up <= 0.0 else 0.0)
		if _hint_wait <= 0.0: _hint_up += dt
		if _hint_up > 9.0: _hint_done()
	if _hint >= HINTS.size() or _hint_wait > 0.0: return
	var ok := false
	match HINTS[_hint][0]:
		"walk":
			_hint_way += absf(cat.speed) * dt
			ok = _hint_way > 2.5
		"jump": ok = cat.mode == Cat.Mode.LEAP
		"paw": ok = (cat.get_node("Paw") as CatPaw).is_working()
		"sense": ok = scents.held > 0.9
		"flop": ok = cat.mode == Cat.Mode.FLOP
		"flip": ok = Input.is_action_pressed(&"stalk") and cat.stick.length() > 0.5 and cat.mode != Cat.Mode.GROUND
	if ok: _hint_done()


func _hint_done() -> void:
	Sfx.ui(&"ui_tick")
	_learn(HINTS[_hint][0])
	_hint += 1
	_hint_wait = 4.0
	_hint_up = 0.0


## High enough above the floor for one turn.
func _flies_far() -> bool: return cat.mode == Cat.Mode.FALL or cat.mode == Cat.Mode.LEAP and cat.air_left > 0.3


# --- signs, ring, notices ---

func _find_signs() -> void:
	var n := (World.sim as Sim).needs if World.sim else null
	if n == null: return
	var list: Array = n.value.keys().filter(func(k: StringName) -> bool: return n.value[k] > (MATTERS - 0.1 if _signs.has(k) else MATTERS))
	list.sort_custom(func(a: StringName, b: StringName) -> bool: return n.value[a] > n.value[b])
	list = list.slice(0, 3)
	for k: StringName in _signs.keys():
		if list.has(k): continue
		var s: Paper = _signs[k]
		var t := s.create_tween()
		t.tween_property(s, ^"modulate:a", 0.0, 0.4)
		t.tween_callback(s.queue_free)
		_signs.erase(k)
	for i in list.size():
		var k: StringName = list[i]
		if not _signs.has(k):
			var s := Paper.new(Vector2(74, 74), Paper.SCRAP)
			var high: float = 40.0 if Doodles.shape_of(SIGNS[k]).x < 21.0 else 30.0
			var d := Ink.drawing(SIGNS[k], high, Ink.LEAD, Ink.PEN, 1.5)
			d.position = (s.size - d.size) * 0.5
			s.add_child(d)
			s.modulate.a = 0.0
			s.create_tween().tween_property(s, ^"modulate:a", 1.0, 0.4)
			add_child(s)
			_signs[k] = s
		var p: Paper = _signs[k]
		p.position = Vector2(44.0 + i * 88.0, 966.0)
		(p.get_child(0) as Ink).color = Ink.LEAD.lerp(Ink.RED, smoothstep(0.7, 0.9, n.value[k]))


func _show_ring(dt: float) -> void:
	var full := cat.energy_burst if not cat.zooming else cat.zoom_left / 15.0
	_ring_seen = _ring_seen + dt if full >= 1.0 else 0.0
	var on := cat.zooming or full > 0.72 and _ring_seen < 9.0 and cat.mode != Cat.Mode.CARRIED
	_ring.modulate.a = move_toward(_ring.modulate.a, 0.9 if on else 0.0, dt * 2.0)
	_ring.visible = _ring.modulate.a > 0.01
	if not _ring.visible: return
	var cam := get_viewport().get_camera_3d()
	var p := cat.global_position + Vector3.UP * 0.36
	if cam == null or cam.is_position_behind(p): return
	_ring.position = _ring.position.lerp(cam.unproject_position(p) / ui.root.scale.x + Vector2(70, -62), 1.0 - exp(-dt * 14.0))
	_ring.fill(full)
	_ring.scale = Vector2.ONE * (1.0 + (0.10 * sin(_ring_seen * 9.0) if full >= 1.0 else 0.0))


func _tell_news(dt: float) -> void:
	_news_left -= dt
	if _news_left > 0.0 or _news.is_empty(): return
	_news_left = 5.0
	var n: Array = _news.pop_front()
	var a := Ink.new(n[0], 54.0, Ink.BLUE, Ink.PEN, {"weight": 1.3})
	var b := Ink.new(n[1] if n.size() < 3 else n[2], 34.0, Ink.RED if n.size() < 3 else Ink.LEAD, Ink.PEN, {"wide": 640.0, "align": 0.5})
	var p := Paper.new(Vector2(maxf(a.size.x, b.size.x if n.size() < 3 else 0.0) + 110.0, a.size.y + b.size.y + 58.0), Paper.NOTE, Paper.LEFT | Paper.RIGHT)
	a.position = Vector2((p.size.x - a.size.x) * 0.5, 22.0)
	b.position = Vector2((p.size.x - b.size.x) * 0.5, 28.0 + a.size.y)
	p.add_child(a)
	p.add_child(b)
	p.rotation_degrees = randf_range(-1.4, 1.4)
	p.position = Vector2((ui.wide - p.size.x) * 0.5, -p.size.y - 60.0)
	add_child(p)
	a.write_in(0.5, 0.3)
	if n.size() < 3: b.write_in(0.7, 0.7)
	if n.size() > 2:                 # the old number, crossed out
		var x := Ink.drawing(&"under", 13.0, Ink.RED, Ink.CRAYON, 1.7)
		var wide: float = b.written.ends[0] + 26.0
		x.scale.x = wide / x.size.x
		x.position = Vector2((p.size.x - wide) * 0.5, b.position.y + 14.0)
		p.add_child(x)
		x.write_in(0.25, 0.9)
	Sfx.ui(&"ui_note")
	var t := p.create_tween()
	t.tween_property(p, ^"position:y", 92.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(3.6)
	t.tween_property(p, ^"position:y", -p.size.y - 80.0, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(p.queue_free)


# --- the evening ---

## The diary waits until the cat has finished its present crime.
func _evening(page: Dictionary) -> void:
	for i in 40:
		if World.state == &"playing" and cat.mode == Cat.Mode.GROUND and not cat.zooming and (World.sim as Sim).mischief.chain == 0: break
		await get_tree().create_timer(0.5, false).timeout
	while World.state != &"playing": await get_tree().create_timer(0.2, false).timeout          # a pause does not swallow the day
	if visible: ui.show_diary(page)


# --- every picture ---

func _process(dt: float) -> void:
	if not visible or cat == null: return
	var t0 := Time.get_ticks_usec()
	_show_ring(dt)
	_tell_news(dt)
	_next_wish(dt)
	_teach(dt)
	scents.go(dt)
	_wait -= dt
	if _wait <= 0.0:
		_wait = 0.12
		_find_prompts()
		_find_signs()
	cost_usec = Time.get_ticks_usec() - t0


func _unhandled_input(e: InputEvent) -> void:
	if not visible or e.is_echo(): return
	if e.is_action_pressed(&"notes"):
		if _hint < HINTS.size() and HINTS[_hint][0] == "notes": _hint_done()
		else: _learn("notes")
		get_viewport().set_input_as_handled()
		ui.show_notes()
	elif e.is_action_released(&"paw") and cat.get_node("Paw").get("target"): _learn("pushes")


## The wish on the note, {} when there is none.
func wish_now() -> Dictionary: return {} if _busy_note else _note_wish
