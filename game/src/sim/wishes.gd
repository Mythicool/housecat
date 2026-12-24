class_name Wishes
extends Node
## Five wishes for each day and up to fifteen big plans, only those that WishList.PROVEN knows. Listens to Bus and counts. `today`: rows {id, words, n, have, done, seen (list of different ones), row}. `plans`: id -> the same.
## A day gets wishes that fit: things that the player has not done yet come first, never two of the same kind, nothing that needs Robin when nobody is there.

signal moved(wish: Dictionary)                 ## it was counted

const EACH_DAY := 5
const NONSENSE := 2             ## at most so many of them are nonsense (goat). On the first day those two of FIRST_DAY

var today: Array[Dictionary] = []
var plans := {}
var done := {}                   ## id -> how often it was fulfilled in this life
var last_room: StringName = &""
var _cat: Cat
var _wait := 0.0
var _place := ""                 ## where the cat sleeps now
var _slept := 0.0
var _still := 0.0


const FIRST_DAY := ["mug", "boing", "pushslow", "toast", "bell"]       ## in this order: a first day that shows what a cat can do. The first laugh stands on a table beside the bed of the cat


func _ready() -> void:
	_cat = World.cat as Cat
	for row: Array in WishList.BIG: if WishList.proven(row[0]): plans[row[0]] = _new(row)
	Bus.cute.connect(func(k: StringName, _p: Vector3, _a: float) -> void: hear("c:%s" % k))
	Bus.cat_did.connect(_did)
	Bus.prop_fell.connect(func(p: Node, _s: float, by_cat: bool) -> void:
		if by_cat and p is Prop: hear("fell:%s" % (p as Prop).kind))
	Bus.human_reacted.connect(func(k: StringName, _w: Node) -> void: hear("hr:%s" % k))
	Bus.zoomies_changed.connect(func(on: bool) -> void:
		if on: hear("zoom"))
	Bus.cat_meowed.connect(func(_k: StringName, _p: Vector3) -> void: hear("meow:%s" % last_room))


static func _new(row: Array) -> Dictionary:
	return {"id": row[0], "words": row[1], "event": row[2], "n": int(row[3]), "when": row[4], "have": 0, "done": false, "seen": []}


static func find(id: String) -> Array:
	for r: Array in WishList.SMALL: if r[0] == id: return r
	for r: Array in WishList.BIG: if r[0] == id: return r
	return []


## New wishes for a morning.
func morning(day: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash("%d/%d" % [day, randi()])
	var list := []
	for row: Array in WishList.SMALL:
		if row[4].has("human") and World.human == null or not WishList.proven(row[0]) or row[4].has("goat") and day < 2 and not row[0] in FIRST_DAY: continue
		if row[4].has("bell") and (Charms.me == null or Charms.me.found.size() >= LostBells.LIST.size()): continue
		var score := r.randf() - 0.9 * float(done.get(row[0], 0))
		var first := FIRST_DAY.find(row[0])
		if day == 1 and first >= 0: score = 9.0 - first
		if row[4].has("hours") and float(row[4].hours[1]) < 7.0 and day < 2: score -= 2.0
		for w in today: if w.id == row[0]: score -= 1.5
		list.append([score, row])
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	today.clear()
	var kinds := {}
	var odd := 0
	for l: Array in list:
		if l[1][4].has("goat") and odd >= NONSENSE: continue
		var kind := String(l[1][2]).get_slice(":", 0) + String(l[1][2]).get_slice(":", 1).left(3)
		if kinds.has(kind): continue
		kinds[kind] = true
		if l[1][4].has("goat"): odd += 1
		today.append(_new(l[1]))
		if today.size() == EACH_DAY: break


func left() -> Array[Dictionary]:
	return today.filter(func(w: Dictionary) -> bool: return not w.done)


# --- what happens ---

## From Mischief, with everything that it knows about it.
func crime(kind: StringName, thing: String, tags: Array) -> void:
	hear("m:%s:%s" % [kind, thing] if thing != "" else "m:%s" % kind, 1, tags)


func hear(event: String, amount := 1, tags: Array = []) -> void:
	if World.state == &"title": return           # as in Mischief: a run also ends when the player leaves the resting game
	for w in today: _count(w, event, amount, tags)
	for w: Dictionary in plans.values(): _count(w, event, amount, tags)


func _count(w: Dictionary, event: String, amount: int, tags: Array) -> void:
	if event == "nap:floor" and w.event == "nap": return                    # a floor is not a soft place
	if w.done or event != w.event and not event.begins_with(w.event + ":"): return
	var c: Dictionary = w.when
	if c.has("tag") and not tags.has(c.tag) and not (c.tag == "seen" and tags.has("eyes")): return         # who looks back is seen as well
	if c.has("room") and last_room != StringName(c.room): return
	if c.has("activity") and (World.human == null or str(World.human.get("activity")) != c.activity): return
	if c.has("hours"):
		var h: float = World.clock.hour
		var from: float = c.hours[0]
		var to: float = c.hours[1]
		if not (h >= from and h < to if from < to else h >= from or h < to): return
	if c.get("each", false):
		if (w.seen as Array).has(event): return
		w.seen.append(event)
	w.have = mini(int(w.have) + amount, w.n)
	if int(w.have) >= int(w.n):
		w.done = true
		done[w.id] = int(done.get(w.id, 0)) + 1
		Bus.wish_done.emit(StringName(w.id), w.words)
	moved.emit(w)


func _did(verb: StringName, what: Node) -> void:
	var name_ := ""
	if what is Interact: name_ = (what as Interact).prompt.to_lower().trim_suffix(".").get_slice(" ", (what as Interact).prompt.count(" "))
	elif what is Prop: name_ = String((what as Prop).kind)
	match verb:
		&"carry": hear("carry:%s" % name_)
		&"drop": hear("drop:%s:%s" % [name_, last_room])
		&"nap":
			_place = "bed." if (what as Interact) and (what as Interact).prompt.contains("your bed") else name_
			_slept = 0.0
		_: hear("d:%s:%s" % [verb, name_] if name_ != "" else "d:%s" % verb)
	if verb == &"sleep": _place = _place_here()


## A cat may also lie down without the words on the screen. In the box is in the box.
func _place_here() -> String:
	for s in Sled.all: if is_instance_valid(s) and s.holds(_cat): return "towels" if s.has_meta("warm") else "box"
	for d: Dictionary in Plan.nests:
		var to: Vector3 = (d.at as Transform3D).origin - _cat.global_position
		var words := String(d.words).to_lower().trim_suffix(".")
		var wide := 0.75 if words.ends_with("the bed") else 0.32
		if absf(to.y) < 0.3 and Vector2(to.x, to.z).length() < wide: return "bed." if words.contains("your bed") else words.get_slice(" ", words.count(" "))
	return "floor"


func _process(dt: float) -> void:
	if _cat == null or World.state != &"playing": return
	_wait -= dt
	if _wait > 0.0: return
	_wait += 1.0
	var room := Plan.room_at(_cat.global_position)
	if room == &"entry": room = &"hall"
	if room != last_room and not _cat.mode in [Cat.Mode.LEAP, Cat.Mode.FALL]:                # also on a ride, limp, or in the arms of Robin
		last_room = room
		hear("room:%s" % room)
	if _cat.pose == &"sleep":
		var was := _slept
		_slept += World.clock.speed / 60.0
		if was < 1.0 and _slept >= 1.0: hear("nap:%s" % _place)
	elif not _cat.acts.is_still(): _slept = 0.0
	var y := _cat.global_position.y
	if _cat.mode == Cat.Mode.GROUND:
		if y > 1.9: hear("sec:top")
		if y > 1.25: hear("sec:high")
	if _cat.is_hidden(): hear("sec:hidden")
	if _cat.is_warm(): hear("sec:warm")
	if _cat.acts.is_still() or absf(_cat.speed) < 0.05: hear("sec:still")
	if _cat.sneaking and absf(_cat.speed) > 0.1: hear("sec:sneak")
	if World.human:
		var d := World.human.global_position.distance_to(_cat.global_position)
		if d < 1.1 and absf(_cat.speed) > 0.3: hear("sec:near")
		if d < 5.0 and Mischief.who_sees(_cat) == 2: hear("sec:eyes")


# --- for the save ---

func pack() -> Dictionary:
	var f := func(w: Dictionary) -> Dictionary: return {"id": w.id, "have": w.have, "done": w.done, "seen": w.seen}
	return {"today": today.map(f), "plans": plans.values().map(f), "done": done}


func unpack(d: Dictionary) -> void:
	done = d.get("done", {})
	today.clear()
	for w: Dictionary in d.get("today", []):
		var row := find(w.id)
		if not row.is_empty() and (w.done or WishList.proven(w.id)): today.append(_filled(row, w))
	for w: Dictionary in d.get("plans", []):
		if plans.has(w.id): plans[w.id] = _filled(find(w.id), w)


static func _filled(row: Array, w: Dictionary) -> Dictionary:
	var n := _new(row)
	n.have = int(w.have)
	n.done = bool(w.done)
	n.seen = w.seen
	return n
