class_name Tricks
extends Node
## The judge of the nonsense. Tricks.me is null when this part is not loaded. Others only send Bus.trick(id, words, points, pos), the rest is done here:
##   run       tricks that follow each other are one run, with points (TrickRun)
##   innocent  the cat washes a paw, nothing happened (Innocent)
##   slow      slow motion for great moments (SlowTime)
##   records   the best run of every room (RunRecords)
##   dares     thirty of them, three open at a time (Dares)
##   today     what the diary tells in the evening
## All of it is kept in the life of the cat as World.sim.keepers["tricks"].

static var me: Tricks

var run := TrickRun.new()
var innocent := Innocent.new()
var slow := SlowTime.new()
var records := RunRecords.new()
var dares := Dares.new()
var today := {}                  ## {best, words, room, runs, slips, thrown, innocent, broken (rooms), dares (words), found (titles)}
var found := {}                  ## secrets: id -> title


func _init() -> void:
	name = "Tricks"
	me = self


func _ready() -> void:
	for n: Array in [[run, "Run"], [innocent, "Innocent"], [slow, "Slow"], [dares, "Dares"]]:      # the run first: the key to wash ends it before it looks innocent
		n[0].name = n[1]
		add_child(n[0])
	new_day()
	run.ended.connect(_ended)
	innocent.done.connect(func(points: int, seen: bool) -> void:
		today.innocent += 1
		dares.note(&"wash", &"", {"worth": roundi(points / (Innocent.PART_SEEN if seen else Innocent.PART))})
		_hear("wash"))
	records.broken.connect(func(room: StringName, _p: int, _b: int) -> void: if not today.broken.has(String(room)): today.broken.append(String(room)))
	dares.won.connect(func(id: String, words: String) -> void:
		today.dares.append(words)
		_hear("dare:" + id))
	Bus.trick.connect(func(id: StringName, _w: String, _n: int, _p: Vector3) -> void: _hear("t:%s" % id))
	Bus.cat_launched.connect(func(by: StringName, _v: Vector3) -> void:
		if by == &"" or World.state != &"playing": return
		today.thrown += 1
		_hear("launch:%s" % by))
	Bus.human_slipped.connect(func(cause: StringName, _d: Array, _p: Vector3) -> void:
		if World.state == &"playing": today.slips += 1
		_hear("slip:%s" % cause))
	Bus.secret_found.connect(func(id: StringName, title: String, _p: Vector3) -> void:
		if not found.has(String(id)): today.found.append(title)
		found[String(id)] = title
		_hear("secret:%s" % id)
		if String(id).begins_with("bell_"): _hear("bell"))
	if World.sim: (World.sim as Sim).keepers["tricks"] = self
	if World.sim and World.args.has("hear"): _all_wishes()


## "--hear" with the test of another part (t_stunt, t_toys, t_slapstick): all wishes of the nonsense are open and say when they come true. So WishList.PROVEN knows that the real thing sends the signal.
func _all_wishes() -> void:
	var w := (World.sim as Sim).wishes
	w.today.clear()
	for row: Array in WishList.SMALL + WishList.BIG: if row[4].has("goat"): w.today.append(Wishes._new(row))
	w.moved.connect(func(x: Dictionary) -> void: print("  WISH %s %d of %d" % [x.id, x.have, x.n]))


func _exit_tree() -> void:
	if me == self: me = null


func _hear(event: String) -> void: if World.sim: (World.sim as Sim).wishes.hear(event)


func _ended(bill: Dictionary) -> void:
	innocent.after_run(bill)
	records.take(bill)
	if bill.paper: today.runs += 1
	if bill.paper and bill.points > int(today.best):
		today.best = bill.points
		today.words = bill.words.slice(-4)
		today.room = String(bill.room)
	var more := bill.duplicate()
	more["place"] = (World.sim as Sim).wishes._place_here() if World.sim and World.cat else ""
	dares.note(&"run", bill.room, more)
	for n: int in [150, 300, 1000]: if bill.points >= n: _hear("run:%d" % n)


## The best run of a room, 0 = nobody has done anything here yet.
func best_in(room: StringName) -> int: return records.in_room(String(room))


static func room_name(room: StringName) -> String: return {&"bath": "Bathroom", &"living": "Living room", &"utility": "Laundry room", &"outside": "Garden"}.get(room, String(room).capitalize())


func new_day() -> void: today = {"best": 0, "words": [], "room": "", "runs": 0, "slips": 0, "thrown": 0, "innocent": 0, "broken": [], "dares": [], "found": []}


## [have, all] of something that another part keeps: its keeper may have a function count() -> [have, all]. [] = that part is not there.
static func count_of(part: String) -> Array:
	var k: Object = (World.sim as Sim).keepers.get(part) if World.sim else null
	return k.call(&"count") if k and k.has_method(&"count") else []


# --- for the save ---

func pack() -> Dictionary: return {"records": records.pack(), "dares": dares.pack(), "today": today, "found": found}


func unpack(d: Dictionary) -> void:
	run.clear()
	innocent.left = 0.0
	records.unpack(d.get("records", {}))
	dares.unpack(d.get("dares", {}))
	found = d.get("found", {})
	new_day()
	today.merge(d.get("today", {}), true)
