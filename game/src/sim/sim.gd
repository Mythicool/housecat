class_name Sim
extends Node
## The rules of the game (World.sim): needs, mischief, wishes, the day, the save. They only listen to Bus and send news themselves, nothing here moves a thing in the house except the gifts.
##   World.sim.take(&"food", 0.2)         a thing to use gives the cat something, see Interact.give
##   World.sim.mischief.scored            one sticker, with words and points
##   World.sim.director.can[&"vet"] = true         a module says that it can act this special event

signal day_told(page: Dictionary)          ## the evening: the page of the diary is written
signal save_status_changed(failed: bool)

const AUTOSAVE := 90.0

var needs := Needs.new()
var mischief := Mischief.new()
var wishes := Wishes.new()
var director := Director.new()
var unlocked: Array = []
var wear := {"coat": "gray", "collar": "red", "head": "none"}
var stats := {"days": 0, "points": 0, "best_day": 0, "wishes": 0, "nights": 0}
var alive := false               ## a life has begun, so there is something to save
var hints := {}                  ## hints of the first minutes that were understood
var life_seconds := 0.0
var keepers := {}                ## name -> an object with pack() -> Dictionary and unpack(Dictionary): what other modules keep in the life of the cat. {} means a new life. Register it in a boot step
var _awake_day := 0              ## the last day that has got its wishes
var _told_day := 0               ## the last day that is in the diary
var _keep := 0.0
var save_failed := false
var _restoring := false          ## signals during wake-up must never save half a life
var _fly: Fly
var _lamps := {}
var _was_automatic := true


func _init() -> void:
	name = "Sim"


func _ready() -> void:
	needs.name = "Needs"
	mischief.name = "Mischief"
	wishes.name = "Wishes"
	director.name = "Director"
	for n: Node in [needs, mischief, wishes, director]: add_child(n)
	mischief.scored.connect(func(_w: String, points: int, _k: StringName, _t: Array) -> void:
		wishes.hear("points", points)
		if mischief.chain in [3, 5, 8]: wishes.hear("chain:%d" % mischief.chain))
	mischief.rewarded.connect(func(points: int) -> void: wishes.hear("points", points))
	Bus.mischief.connect(_crime)
	Bus.wish_done.connect(_wish_done)
	Bus.event_started.connect(_begins)
	Bus.event_ended.connect(_ends)
	if World.is_test: Save.file = "user://life_test_%s.json" % World.arg("life", str(OS.get_process_id()))


func take(need: StringName, amount: float) -> void: needs.take(need, amount)


## Wishes hear of a crime with the same tags as the sticker.
func _crime(kind: StringName, what: Node, _points: int, _pos: Vector3) -> void:
	if mischief._wait.is_empty(): return
	var e: Dictionary = mischief._wait.back()
	wishes.crime(kind, e.thing, e.tags)
	if kind == &"fell" and what is Prop and not (what as Prop).is_toy: return


# --- a life ---

## What the title shows: {} or {name, day}.
func life() -> Dictionary:
	var d := Save.read()
	return {} if d.is_empty() else {"name": d.get("name", "Smokey"), "day": int(d.get("day", 1))}


## A new life. The old one is over.
func begin_life() -> void:
	var was_restoring := _restoring
	_restoring = true
	alive = true
	var b := World.cat.get_meta("body") as CatBody if World.cat and World.cat.has_meta("body") else null
	if b: wear = {"coat": String(b.coat_name), "collar": "red" if b.collar else "none", "head": "none"}
	mischief.ever.clear()
	for k: String in keepers: keepers[k].unpack({})
	if World.clock: World.clock.set_time(7.2, 1)
	_restoring = was_restoring


## Called when the eyes open: takes up the saved life, or begins the new one.
func wake_up() -> bool:
	if _restoring: return false
	_restoring = true
	if not alive:
		var d := Save.read()
		if d.is_empty() and not Save.exists():
			begin_life()
		elif d.is_empty() or not _unpack(d):
			_restoring = false
			return false
	alive = true
	dress()
	for id: String in unlocked: Gifts.give(id)
	if _awake_day != World.clock.day and World.clock.hour >= 6.5: _morning()
	_restoring = false
	keep()
	return true


## What goes on right now counts for this day: crimes that wait for their sticker, and the run of tricks.
func close_day() -> void:
	mischief.settle()
	if Tricks.me: Tricks.me.run.finish()


## The player leaves the game, also in the middle of a run.
func leave() -> bool:
	if not alive: return true
	close_day()
	return keep()


## Writes everything down.
func keep() -> bool:
	if _restoring: return false
	if not alive or World.is_test and not World.args.has("life"): return false
	mischief.settle()
	var failed := not Save.write(_pack())
	_keep = 0.0
	if save_failed != failed:
		save_failed = failed
		save_status_changed.emit(failed)
	return not failed


func _pack() -> Dictionary:
	return {"name": Cfg.v("game/cat_name"), "day": World.clock.day, "hour": World.clock.hour, "needs": needs.value, "wishes": wishes.pack(), "unlocked": unlocked, "wear": wear, "stats": stats,
		"today": mischief.today, "best": mischief.best, "count": mischief.count, "longest": mischief.longest, "ever": mischief.ever, "hints": hints, "awake_day": _awake_day, "told_day": _told_day, "special": director.special, "special_at": director.special_at,
		"words": MindWords.known.keys(), "feelings": [World.human.mind.patience, World.human.mind.love] if World.human and World.human.get("mind") else [],
		"seconds": life_seconds, "more": _more()}


func _more() -> Dictionary:
	var d := {}
	for k: String in keepers: d[k] = keepers[k].pack()
	return d


func _unpack(d: Dictionary) -> bool:
	# {} explicitly resets the keepers. A failed disk read must never reach here.
	if not d.is_empty() and not Save.valid(d):
		if d.has("version"): return false
		d = Save.clean_snapshot(d)
		if not Save.valid(d): return false
	var was_restoring := _restoring
	_restoring = true
	Cfg.put("game/cat_name", d.get("name", "Smokey"))
	for n: String in d.get("needs", {}): if needs.value.has(StringName(n)): needs.value[StringName(n)] = clampf(float(d.needs[n]), 0.0, 1.0)
	wishes.unpack(d.get("wishes", {}))
	unlocked = d.get("unlocked", [])
	wear.merge(d.get("wear", {}), true)
	stats.merge(d.get("stats", {}), true)
	mischief.today = int(d.get("today", 0))
	mischief.best = d.get("best", {})
	mischief.count = int(d.get("count", 0))
	mischief.longest = int(d.get("longest", 0))
	mischief.ever = d.get("ever", {})
	hints = d.get("hints", {})
	life_seconds = float(d.get("seconds", 0.0))
	_awake_day = int(d.get("awake_day", 0))
	_told_day = int(d.get("told_day", 0))
	director.special = StringName(str(d.get("special", "")))
	director.special_at = float(d.get("special_at", 0.0))
	World.clock.set_time(float(d.get("hour", 7.2)), int(d.get("day", 1)))
	for w: Variant in d.get("words", []): MindWords.known[String(w)] = true
	var f: Array = d.get("feelings", [])
	if f.size() == 2 and World.human and World.human.get("mind"):
		World.human.mind.patience = clampf(float(f[0]), 0.0, 1.0)
		World.human.mind.love = clampf(float(f[1]), 0.15, 1.0)
	director.go_on()
	var more: Dictionary = d.get("more", {})
	for k: String in keepers: keepers[k].unpack(more.get(k, {}))
	_restoring = was_restoring
	return true


func dress() -> void:
	var b := World.cat.get_meta("body") as CatBody if World.cat and World.cat.has_meta("body") else null
	if b and CatBody.COATS.has(StringName(wear.coat)): b.coat_name = StringName(wear.coat)
	Gifts.dress(StringName(wear.collar), &"crown" if Council.now and Council.now.crowned else StringName(wear.head))          # nobody takes off the crown of the council before sunrise


# --- the days ---

func _process(dt: float) -> void:
	if not alive or World.state != &"playing": return
	life_seconds += dt
	_keep += dt
	if _keep >= (10.0 if save_failed else AUTOSAVE) and mischief._wait.is_empty():
		_keep = 0.0
		keep()


func _begins(id: StringName) -> void:
	match id:
		&"morning": if alive and _awake_day != World.clock.day: _morning()
		&"bedtime": if alive and _told_day != World.clock.day and not VisitorNight.keeps_diary(): _evening()
		&"snow_storm": _snow(0.95)
		&"fly":
			_fly = Fly.new()
			World.stage.add_child(_fly)
		&"power_cut": _power(false)
		&"big_parcel": Gifts._box(&"hall", World.clock.day * 13)


func _ends(id: StringName) -> void:
	match id:
		&"snow_storm": _snow(0.12)
		&"fly": if is_instance_valid(_fly): _fly.queue_free()
		&"power_cut": _power(true)


func _morning() -> void:
	_awake_day = World.clock.day
	wishes.morning(World.clock.day)
	director.plan_day(World.clock.day)
	if World.ui and World.ui.get("hud"): World.ui.hud.call(&"new_note")
	keep()


## The day is over: the cat writes its diary, and what happens from now on belongs to the next day.
func _evening() -> void:
	close_day()
	_told_day = World.clock.day
	stats.days += 1
	stats.points += mischief.today
	stats.best_day = maxi(stats.best_day, mischief.today)
	var page := Diary.write(self)
	mischief.new_day()
	if Tricks.me: Tricks.me.new_day()
	keep()
	day_told.emit(page)


func _wish_done(id: StringName, _words: String) -> void:
	stats.wishes += 1
	needs.add(&"play", -0.1)
	for row: Array in WishList.BIG:
		if row[0] != String(id) or unlocked.has(row[5]): continue
		unlocked.append(row[5])
		var s: String = row[5]
		if s.begins_with("collar_"): wear.collar = s.trim_prefix("collar_")
		elif s == "hat" or s == "crown": wear.head = s
		dress()
		Gifts.give(s)
		Bus.unlocked.emit(StringName(s), Gifts.LIST[s])
	# A fall can finish one wish before the same mug breaks. Save once its sticker is scored.
	_keep = AUTOSAVE


# --- special events that only need the house ---

func _snow(to: float) -> void:
	var g: Node = World.house.get("garden") if World.house else null
	if g: create_tween().tween_property(g, ^"snowfall", to, 12.0)


func _power(on: bool) -> void:
	var l := World.light as HouseLight
	if l == null: return
	if not on:
		_was_automatic = l.automatic
		l.automatic = false
		_lamps.clear()
		for id: StringName in l.lamps:
			if not l.lamps[id].on: continue
			_lamps[id] = l.lamps[id].bright
			l.switch(id, false)
		Sfx.play(&"switch", World.cat.global_position + Vector3.UP * 2.0)
	else:
		if Secrets.keep_dark(_lamps): return         # a loudspeaker has said good night, or the council sits
		for id: StringName in _lamps: l.switch(id, true, _lamps[id])
		l.automatic = _was_automatic
