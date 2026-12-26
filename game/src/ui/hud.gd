extends Control
## Papers lie at the edges only: the wish, a bell and notices below each other at the left, two stickers at the right, the run at the lower left. When the cat or Robin's face comes there, the paper steps aside (clear_of).
## What you see while you play, as little as possible: one wish on a scrap of paper, keys for what is near, stickers for mischief, a thought of the cat, words of Robin, small signs when a need matters, a ring for the zoomies.

const SIGNS := {&"hunger": &"fish", &"thirst": &"drop", &"sleep": &"moon", &"litter": &"tray", &"coat": &"comb", &"claws": &"claws", &"play": &"ball", &"warmth": &"sun"}
const MATTERS := 0.62
## What the player is told, one at a time: id -> [keys, words, longest time on the screen]. When each fits, and when it is understood, stands in _fits and _understood. They do not wait for each other.
## One that nobody followed goes away and comes back once, later (MOST).
const HINTS := {
	"walk": [["forward", "left", "back", "right"], "Walk. The mouse looks around", 20.0], "jump": [["jump"], "Jump to the place you look at", 16.0], "paw": [["paw"], "Tap: swat. Hold: push. Slowly", 16.0],
	"run": [["run"], "Run", 12.0], "meow": [["meow"], "Tell Robin", 9.0], "sense": [["sense"], "Hold. The nose finds what you want", 14.0], "notes": [["notes"], "What you want today", 14.0],
	"flop": [["flop"], "Let go of all bones", 14.0], "flip": [["stalk", "forward"], "In the air, hold both: turn over", 9.0], "higher": [["jump"], "Hold it: bounce. Higher and higher", 12.0], "slide": [["sneak"], "Belly slide", 6.0],
	"bell": [["sense"], "Something rings up there. Whose?", 12.0],
	"charm": [["charm"], "What the bell can do", 14.0], "paddle": [["forward"], "Paddle", 10.0],
}
const GOAT := ["flop", "flip", "higher", "slide", "bell", "charm", "paddle"]       ## the nonsense: each at most three times, the others twice
const LATE := 90.0               ## without a crime the first of the nonsense comes after so many seconds awake
const AGAIN := 45.0              ## seconds until a hint that was not followed may come back
const GAP := 2.5                 ## and between any two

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
var _homes := {}                 ## sticker -> its place when nothing is in the way
var _hot: Array[Rect2] = []      ## where the cat and the face of Robin are on the screen now
var _hot_age := -1
var _hot_was := Vector2.ZERO
var _new_paper: Paper            ## the notice that hangs there now
var _thought: Ink
var _said: Ink
var _signs := {}
var _ring: Paper
var _ring_seen := 0.0
var _hint := ""                  ## the one that stands there, "" = none
var _hint_wait := 2.0
var _hint_up := 0.0              ## how long it stands there
var _hint_off := 0.0             ## how long it does not fit any more
var _hint_next := {}             ## id -> when it may come back
var _open: Array = []            ## ids that are not understood yet
var _open_left := 0.0
var _way := 0.0                  ## metres on foot
var _ran := 0.0
var _awake := 0.0
var _crimes := 0
var _bounced := 0
var _pushed := false
var _paw: CatPaw                 ## null when the things of the house are not loaded
var _spring := false
var _few := {}                   ## prompt -> [seconds that it stands there, when it may come again]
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
	Bus.mischief.connect(func(_k: StringName, _w: Node, _n: int, _p: Vector3) -> void: _crimes += 1)
	Bus.cat_meowed.connect(func(_k: StringName, _p: Vector3) -> void: if visible and _learned("meow") == 0: _hint_done("meow"))
	Bus.trick.connect(func(id: StringName, _w: String, _n: int, _p: Vector3) -> void:
		if id == &"bounce" and visible:
			_bounced += 1
			if _bounced == 3: _hint_done("higher"))
	Bus.unlocked.connect(func(_id: StringName, title: String) -> void: _news.append(["Robin has brought", title]))
	var paw := cat.get_node_or_null("Paw") as CatPaw if cat else null
	_paw = paw
	if paw: paw.pushing.connect(_pushes)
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
	return {"eyes": "eye contact", "zoom": "at full speed", "slow": "on purpose", "first": "first time", "seen": "with a witness", "guest": "before a guest", "high": "from high up", "many": "all at once"}.get(tags[0] if not tags.is_empty() else "", "")


# --- stickers ---

func stick(words: String, points: int, top := "", loud := -1, tint := Color(0, 0, 0, 0)) -> void:
	if not visible: return
	_stickers = _stickers.filter(func(s: Variant) -> bool: return is_instance_valid(s) and not s.falling)
	while _stickers.size() >= MOST_STICKERS:              # the best ones stay. A small new one waits for no place, it was heard
		var least: Sticker = _stickers[0]
		for o in _stickers: if int(o.get_meta(&"points", 0)) < int(least.get_meta(&"points", 0)): least = o
		if points < int(least.get_meta(&"points", 0)) and _awake - float(least.get_meta(&"at", 0.0)) < 1.6: return
		_stickers.erase(least)
		least.fall()
	var s := Sticker.new(words, points, top, loud)
	s.set_meta(&"points", points)
	s.set_meta(&"at", _awake)
	if tint.a > 0.0: s.tint = tint
	var y := 210.0
	for o in _stickers: if (_homes.get(o, o.position) as Vector2).y < y + s.size.y + 16.0: y = maxf(y, (_homes.get(o, o.position) as Vector2).y + o.size.y + 16.0)
	var home := Vector2(ui.wide - 60.0 - s.size.x - randf() * 30.0, y)
	_homes[s] = home
	s.position = home + clear_of(Rect2(home, s.size), STICKER_WAYS)
	add_child(s)
	s.tree_exiting.connect(func() -> void:
		_stickers.erase(s)
		_homes.erase(s))
	_stickers.append(s)
	s.slap()


# --- papers and what is behind them ---

const MOST_STICKERS := 2
const STICKER_WAYS := [Vector2.RIGHT, Vector2.DOWN, Vector2.UP]
const COLUMN := 38.0             ## x of the papers at the left

## The cat and the face of Robin on the screen, worked out once for each picture.
func hot() -> Array[Rect2]:
	if _hot_age == Engine.get_process_frames(): return _hot
	_hot_age = Engine.get_process_frames()
	_hot.clear()
	var cam := get_viewport().get_camera_3d() as CatCamera
	if cam == null or cam.eyes: return _hot
	var k: float = 1.0 / ui.root.scale.x
	var all := Rect2()
	for p in cam.places():
		if cam.is_position_behind(p): continue
		var r := 0.13 * _pixels(cam, p) * k                    # as thick as the cat is
		var at := Rect2(cam.unproject_position(p) * k, Vector2.ZERO).grow(minf(r, 190.0))
		all = at if all.size == Vector2.ZERO else all.merge(at)
	if all.size != Vector2.ZERO:
		var by := (all.get_center() - _hot_was).limit_length(60.0) * 5.0          # where it will be in a moment
		_hot_was = all.get_center()
		all = all.grow(14.0)
		_hot.append(all.merge(Rect2(all.position + by, all.size)) if by.length() < 299.0 else all)
	var h := World.human as Human
	if h and h.global_position.distance_to(cam.global_position) < 6.0:
		var s := h.body.skel
		var face := s.global_transform * s.get_bone_global_pose(s.find_bone("head")).origin + Vector3.UP * 0.06
		if not cam.is_position_behind(face): _hot.append(Rect2(cam.unproject_position(face) * k, Vector2.ZERO).grow(clampf(0.17 * _pixels(cam, face) * k, 20.0, 170.0)))
	return _hot


## So many pixels has a metre there.
static func _pixels(cam: Camera3D, at: Vector3) -> float: return cam.get_viewport().get_visible_rect().size.y / (2.0 * tan(deg_to_rad(cam.fov) * 0.5) * maxf(cam.global_position.distance_to(at), 0.1))


## The smallest step into one of these directions that takes a paper off the cat and off the face of Robin.
func clear_of(paper: Rect2, ways: Array, more: Array[Rect2] = []) -> Vector2:
	var list := hot() + more
	var best := Vector2.ZERO
	var least := INF
	for w: Vector2 in ways:
		var r := paper
		for turn in 3:
			for q in list:
				if not r.intersects(q): continue
				if w.x < 0.0: r.position.x = q.position.x - r.size.x - 1.0
				elif w.x > 0.0: r.position.x = q.end.x + 1.0
				elif w.y < 0.0: r.position.y = q.position.y - r.size.y - 1.0
				else: r.position.y = q.end.y + 1.0
		var by := r.position - paper.position
		if by.length() < least:
			least = by.length()
			best = by
	return best


func _step_aside(dt: float) -> void:
	var share := 1.0 - exp(-dt * 30.0)
	var before: Array[Rect2] = []
	for s: Variant in _homes.keys():
		if not is_instance_valid(s):
			_homes.erase(s)
			continue
		if s.falling: continue
		var home: Vector2 = _homes[s]
		var to := home + clear_of(Rect2(home, s.size).grow(16.0), STICKER_WAYS, before)
		s.position = s.position.lerp(to, share)
		before.append(Rect2(to, s.size))
	if not is_instance_valid(_new_paper): _new_paper = null
	for p: Variant in [_note, _new_paper]:
		if is_instance_valid(p) and p.has_meta(&"home"): p.position = p.position.lerp(p.get_meta(&"home") + clear_of(Rect2(p.get_meta(&"home"), p.size), [Vector2.LEFT, Vector2.UP]), share)


## Where the next paper of the column at the left begins: below the wish and the notice.
func column_y(but: Paper = null) -> float:
	var y := 34.0
	for p: Variant in [_note, _new_paper]: if is_instance_valid(p) and p != but and not p.is_queued_for_deletion(): y = maxf(y, p.get_meta(&"home", p.position).y + p.size.y * p.scale.y + 22.0)
	return y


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
	_note.position = Vector2(COLUMN, 34)
	_note.set_meta(&"home", _note.position)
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
	t.tween_callback(note.remove_meta.bind(&"home"))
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
	if _hint != "": want["hint"] = HINTS[_hint][1]
	if cat.acts.is_busy(): want["use"] = "Stop"
	elif use and use.words() != "" and (_learned("walk") > 0 or _awake > 8.0): want["use"] = use.words()
	if cat.bite.on: want["mouth"] = "Hold on. Or let go" if _learned("bite") < 3 else ""
	elif is_instance_valid(cat.holding): want["mouth"] = "Hold: tie the thread" if not Bungee.can_tie(cat).is_empty() else "Drop the " + _name(cat.holding)
	elif mouth and is_instance_valid(mouth.near): want["mouth"] = "Take the " + _name(mouth.near)
	if Cfg.v("game/hints") and paw and _learned("paw") > 0 and is_instance_valid(paw.target) and _learned("pushes") < 4 and not cat.acts.is_still(): want["paw"] = "Hold: push"
	if cat.energy_burst >= 1.0 and not cat.zooming and cat.mode == Cat.Mode.GROUND and _ring_seen < 9.0: want["zoomies"] = "Zoomies!"
	if _rarely("innocent", Tricks.me != null and Tricks.me.innocent.is_time() and cat.mode == Cat.Mode.GROUND): want["groom"] = "Act innocent"
	if _learned("deed") < 3 and _rarely("deed", not want.has("groom") and Deed.me != null and Deed.me.offer() != ""): want["groom"] = "Hold: rub your cheek on it"
	if _rarely("bite", not want.has("mouth") and cat.mode == Cat.Mode.GROUND and absf(cat.speed) < 1.2 and cat.bite.find()): want["mouth"] = "Hold: bite"
	if cat.mode == Cat.Mode.GROUND and not cat.is_busy() and absf(cat.speed) < 0.6 and cat.squeeze.before():
		if _rarely("under_door", not cat.sneaking): want["sneak"] = "Hold and walk: under the door"
		if _rarely("one_paw", _learned("seen_under_door") > 0 and not want.has("paw")): want["paw"] = "Hold: reach below the door"
	if cat.mode == Cat.Mode.RIDE and cat.stunt.on is Sled and absf(cat.stunt.on.linear_velocity.length()) < 0.3 and _off_time < 8.0: want["rest"] = "Hold: sleep"
	if want.get("mouth", " ") == "": want.erase("mouth")
	var jump := _jump_words()
	if jump != "" and not (_hint != "" and HINTS[_hint][0].has("jump")): want["jump"] = jump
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
	if now == &"limp" and not cat.locked and (_learned("limp") < 6 and _off_time > 0.4 or s.limp.lies > 1.5): return "Get up"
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
	for a: String in (HINTS[_hint][0] if action == "hint" else [action]):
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
	for a: String in ["jump", "rest", "zoomies", "paw", "mouth", "use", "groom", "sneak", "hint"]:
		if not _prompts.has(a): continue
		(_prompts[a][1] as Control).position = Vector2(KEYS_X, y)
		y -= 56.0


# --- the first minutes ---

func _learned(what: String) -> int: return int((World.sim as Sim).hints.get(what, 0)) if World.sim else 99


func _learn(what: String) -> void:
	if World.sim: (World.sim as Sim).hints[what] = _learned(what) + 1


## A tap teaches nothing about pushing, only a real push does.
func _pushes(_what: Node, seconds: float) -> void:
	if not visible or seconds < 0.4: _pushed = false
	elif not _pushed:
		_pushed = true
		_learn("pushes")


func _teach(dt: float) -> void:
	_awake += dt
	_hint_wait -= dt
	if _learned("sprung") == 0:                          # the first landing on something soft bounces by itself, see CatStunt.lands
		if not _spring:
			_spring = true
			cat.set_meta(&"first_bounce", true)
		elif not cat.has_meta(&"first_bounce"): _learn("sprung")
	if cat.mode == Cat.Mode.GROUND:
		_way += absf(cat.speed) * dt
		_ran = _ran + dt if cat.running and absf(cat.speed) > 1.6 else 0.0
	_open_left -= dt
	if _open_left <= 0.0:                                # what is still to be learned, looked up once a second
		_open_left = 1.0
		_open = HINTS.keys().filter(func(id: String) -> bool: return _learned(id) == 0)
	for id: String in _open: if _understood(id) and _learned(id) == 0: _hint_done(id)
	if not Cfg.v("game/hints"):
		_hint = ""
		return
	if _runs():                                          # nobody reads in a run
		if _hint != "": _hint_away(_hint_up > 4.0)
		_hint_wait = GAP
		return
	if _hint == "":
		if _hint_wait <= 0.0:
			_hint = _best_hint(0.0)
			_hint_wait = 0.2                         # it looks five times a second
		_hint_up = 0.0
		_hint_off = 0.0
		return
	_hint_up += dt
	_hint_off = 0.0 if _fits(_hint) > 0.0 else _hint_off + dt
	var better := _best_hint(_fits(_hint) + 3.0) if _hint_up > 3.0 and _hint_wait <= 0.0 else ""          # what the cat does just now is more important than what stands there
	if _hint_wait <= 0.0: _hint_wait = 0.2
	if better != "":
		_hint_away(_hint_up > 8.0)
		_hint = better
		_hint_up = 0.0
	elif _hint_up > float(HINTS[_hint][2]) or _hint_off > 5.0:
		_hint_away(_hint_up > 4.0)
		_hint_wait = GAP


func _best_hint(more_than: float) -> String:
	var best := ""
	for id: String in _open:
		if id == _hint or _learned(id) > 0 or _learned("seen_" + id) >= (3 if id in GOAT else 2) or _awake < float(_hint_next.get(id, 0.0)): continue
		var f := _fits(id)
		if f > more_than:
			more_than = f
			best = id
	return best


## Nobody followed it. counts: it stood there long enough to be read.
func _hint_away(counts: bool) -> void:
	if counts: _learn("seen_" + _hint)
	_hint_next[_hint] = _awake + (AGAIN if counts else 6.0)
	_hint = ""


func _hint_done(id: String) -> void:
	_learn(id)
	if id != _hint: return
	Sfx.ui(&"ui_tick")
	_hint = ""
	_hint_wait = GAP


## How much this hint is worth now, 0 = it cannot be followed or makes no sense.
func _fits(id: String) -> float:
	var ground := cat.mode == Cat.Mode.GROUND and not cat.is_busy()
	match id:
		"walk": return 10.0 if ground else 0.0
		"jump": return 6.0 if ground and (_way > 1.5 or _awake > 20.0) else 0.0
		"paw":
			if not ground or _awake < 6.0 or _paw == null: return 0.0
			return 9.0 if _paw and is_instance_valid(_paw.target) else (4.0 if _awake > 45.0 else 0.0)
		"run": return 5.0 if ground and _way > 7.0 else 0.0
		"meow": return 7.0 if ground and World.human and World.human.global_position.distance_to(cat.global_position) < 3.5 and _awake > 10.0 else 0.0
		"sense": return 3.5 if ground and _awake > 40.0 else 0.0
		"notes": return 3.0 if ground and _awake > 60.0 else 0.0
		"flop": return 8.0 if ground and (_awake > LATE or _crimes > 0 and _awake > 20.0) else 0.0
		"flip": return 9.0 if _flies_far() else (5.0 if _hint == "flip" else 0.0)          # once it stands there it waits for the next jump
		"higher": return 9.5 if cat.mode == Cat.Mode.GROUND and CatBounce.of(cat.floor_body) > CatBounce.FUN or cat.stunt.row > 0 else 0.0
		"slide": return 9.0 if (ground or cat.mode == Cat.Mode.LEAP) and _ran > 0.7 and absf(cat.speed) > CatGround.SLIDE_FROM and float(CatGround.GRIP.get(cat.floor_surf, 14.0)) < 14.0 else 0.0
		"bell":
			if not ground or _awake < 60.0 or Charms.me == null or Charms.me.bells == null or not Charms.me.found.is_empty(): return 0.0
			return 6.5 if Charms.me.bells.nearest(3.5) else (2.0 if _awake > 200.0 else 0.0)
		"charm": return 11.0 if ground and Charms.me and not Charms.me.worn.is_empty() else 0.0
		"paddle": return 12.0 if cat.mode == Cat.Mode.RIDE and cat.stunt.on is Sled else 0.0
	return 0.0


func _understood(id: String) -> bool:
	match id:
		"walk": return _way > 2.5
		"jump": return cat.mode == Cat.Mode.LEAP
		"paw": return _paw != null and _paw.is_working()
		"run": return _ran > 0.8
		"sense": return scents.held > 0.35
		"bell": return _hint == "bell" and scents.held > 0.35 or Charms.me != null and not Charms.me.found.is_empty()
		"flop": return cat.mode == Cat.Mode.FLOP and Input.is_action_pressed(&"flop")
		"flip": return cat.mode in [Cat.Mode.LEAP, Cat.Mode.FALL] and Input.is_action_pressed(&"stalk") and cat.stick.length() > 0.5
		"slide": return cat.ground_move.slides
		"charm": return Charms.me != null and not Charms.me.worn.is_empty() and Input.is_action_just_pressed(&"charm")
		"paddle": return cat.mode == Cat.Mode.RIDE and cat.stunt.on is Sled and cat.wish.length() > 0.4 and _off_time > 1.0
	return false


## High enough above the floor for one turn.
func _flies_far() -> bool: return cat.mode in [Cat.Mode.LEAP, Cat.Mode.FALL] and cat.air_left > 0.48


## Words beside a key that need not stand there every time: three times in a life, not twice within 15 seconds, and never again when the key was understood three times.
func _rarely(what: String, now: bool) -> bool:
	var f: Array = _few.get_or_add(what, [0.0, 0.0])
	var on := now and _awake >= float(f[1]) and _learned(what) < 3 and _learned("seen_" + what) < 3
	if on: f[0] += 0.12
	elif float(f[0]) > 0.0:
		if float(f[0]) > 1.0:
			_learn("seen_" + what)
			f[1] = _awake + 15.0
		f[0] = 0.0
	return on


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


## A run with a paper goes on, or its number is being stamped.
func _runs() -> bool: return is_instance_valid(_strip) and not _strip.is_queued_for_deletion()


func _tell_news(dt: float) -> void:
	_news_left -= dt
	if _news_left > 0.0 or _news.is_empty() or _runs() or Charms.me and Charms.me.paper and Charms.me.paper.shows(): return
	_news_left = 5.0
	var n: Array = _news.pop_front()
	var a := Ink.new(n[0], 38.0, Ink.BLUE, Ink.PEN, {"wide": 380.0, "gap": 0.92, "weight": 1.25})
	var b := Ink.new(n[1] if n.size() < 3 else n[2], 29.0, Ink.RED if n.size() < 3 else Ink.LEAD, Ink.PEN, {"wide": 380.0})
	var p := Paper.new(Vector2(maxf(a.size.x, b.size.x if n.size() < 3 else 0.0) + 64.0, a.size.y + b.size.y + 42.0), Paper.NOTE, Paper.LEFT | Paper.RIGHT)
	a.position = Vector2(32.0, 16.0)
	b.position = Vector2(32.0, 20.0 + a.size.y)
	p.add_child(a)
	p.add_child(b)
	p.rotation_degrees = randf_range(-1.4, 1.4)
	var y := column_y()
	p.position = Vector2(-p.size.x - 60.0, y)
	_new_paper = p
	add_child(p)
	a.write_in(0.5, 0.3)
	if n.size() < 3: b.write_in(0.7, 0.7)
	if n.size() > 2:                 # the old number, crossed out
		var x := Ink.drawing(&"under", 13.0, Ink.RED, Ink.CRAYON, 1.7)
		var wide: float = b.written.ends[0] + 26.0
		x.scale.x = wide / x.size.x
		x.position = Vector2(b.position.x - 13.0, b.position.y + 11.0)
		p.add_child(x)
		x.write_in(0.25, 0.9)
	Sfx.ui(&"ui_note")
	var t := p.create_tween()
	t.tween_property(p, ^"position:x", COLUMN, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_callback(p.set_meta.bind(&"home", Vector2(COLUMN, y)))
	t.tween_interval(3.6)
	t.tween_callback(p.remove_meta.bind(&"home"))
	t.tween_property(p, ^"position:x", -p.size.x - 80.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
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
	_step_aside(dt)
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
		_hint_done("notes")
		get_viewport().set_input_as_handled()
		ui.show_notes()


## The wish on the note, {} when there is none.
func wish_now() -> Dictionary: return {} if _busy_note else _note_wish
