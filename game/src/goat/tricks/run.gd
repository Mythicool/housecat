class_name TrickRun
extends Node
## Tricks that follow each other are one run. It begins with the first Bus.trick, lives as long as the cat is in the air, slides, rides or lies limp and still moves, and GRACE seconds longer on its paws.
## Only a trick or a crime gives the full time back (and the first landing after it), a plain jump only stops the clock. Then the run counts: Mischief.reward and Bus.run_banked.
##
## The points of a run = the sum of its tricks x factor, rounded.
##   sum      every trick with its own points. The same id again counts 70, 50, 35 and from then on 20 percent. The same id within 1.5 s and with more points than before ("Double backflip" after
##            "Backflip") takes the place of the old words and adds its points, with the percentage of the first one. It is not a repeated one.
##   factor   1 + 0.25 for every different id after the first + 0.05 for every repeated one. x 1.25 when a trick was done with the zoomies. x 1.25 when Robin sees the end, x 1.5 with eye contact. Never more than 8.
##   crimes   what the cat ruins during a run is paid by Mischief as always. Here it is a word on the paper, it keeps the run alive, adds no points and counts as one more kind (or as a repeated one).
## Example: Backflip 40, Wall kick 25, Backflip 40 again (28), a vase: sum 93, three kinds and one repeated one: 1 + 0.25 + 0.25 + 0.05 = 1.55. 144 points.
## Two or three tricks make 30 to 150, six different ones about 500, ten different ones before the eyes of Robin 2000.
## A run that is one single trick below 40 points counts too, but nobody makes a fuss about it: bill.paper is false.

signal added(item: Dictionary, grew: bool)      ## one more word, or the last one of its kind has grown
signal ended(bill: Dictionary)                  ## {points, sum, factor, bonus: [[words, times]], words: Array, room, rooms (how many), ids, kinds, tricks, crimes, seconds, paper}

const GRACE := 2.6
const GROWS := 1.5
const SHARES := [1.0, 0.7, 0.5, 0.35, 0.2]
const PAPER := 40.0              ## a single trick from here on gets paper
const MOST := 8.0
const KIND := 0.25
const AGAIN := 0.05
const ZOOMED := 1.25
const SEEN := [1.0, 1.25, 1.5]    ## nobody, Robin sees it, eye contact
## The word for a crime that is not a loose thing
const CRIMES := {"opened": "Burglary", "scratched": "Fresh scratches", "paper": "Endless paper", "paper_all": "All of the paper", "tap_on": "Running water", "flood": "Flood", "tree_shake": "Tree shaken",
	"tree_down": "TIMBER", "curtain_claws": "Up the curtain", "curtain_ring": "Ping", "curtain_down": "Curtain down", "piano": "A bit of piano", "typing": "Typing", "letter_sent": "Letter sent",
	"tv_on": "Television", "tv_paw": "Bird, almost", "record_on": "Music", "scratch": "Scratching", "record_hangs": "Broken record", "hairball": "Hairball", "accident": "Accident",
	"toaster": "Toast", "chair": "Chair", "sled": "Sled", "chicken": "THE CHICKEN", "tablecloth": "Tablecloth", "static": "Zap", "order": "Order placed", "council": "Council"}

var items: Array[Dictionary] = []      ## {id, words, points, raw, share, at, crime, pos}
var left := 0.0                        ## seconds until it counts
var sum := 0.0
var seconds := 0.0                     ## how long it goes on already
var zoomed := false
var up: Variant = null                 ## a test says if the cat is in the air. null: look at the cat
var seen: Variant = null               ## a test says who sees the end: 0, 1, 2
var _kinds := {}                       ## id -> how often
var _again := 0
var _rooms := {}
var _clock := 0.0
var _landing := false                  ## the next landing gives the full time back
var _was_up := false
var _was := Vector3.INF
var _fast := 0.0                       ## metres per second, smooth


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	Bus.trick.connect(trick)
	Bus.cat_did.connect(func(verb: StringName, _w: Node) -> void:
		if verb == &"groom" and is_on() and not is_up(): finish())                 # who washes says that it is over
	Bus.state_changed.connect(func(s: StringName) -> void: if s == &"title": clear())
	if World.sim: (World.sim as Sim).mischief.judged.connect(crime)


func is_on() -> bool: return not items.is_empty()


## Worth a piece of paper: two words, or one great one.
func has_paper() -> bool: return items.size() > 1 or sum >= PAPER


func factor() -> float: return minf((1.0 + KIND * maxi(_kinds.size() - 1, 0) + AGAIN * _again) * (ZOOMED if zoomed else 1.0), MOST)


func points() -> int: return roundi(sum * factor())


func has(id: StringName) -> bool: return _kinds.has(id)


func times(id: StringName) -> int: return _kinds.get(id, 0)


func crimes() -> int: return items.filter(func(i: Dictionary) -> bool: return i.crime).size()


func room() -> StringName:
	var best := &""
	for r: StringName in _rooms: if best == &"" or _rooms[r] > _rooms[best]: best = r
	return best


# --- what happens ---

func trick(id: StringName, words: String, worth: int, pos: Vector3) -> void:
	if World.state != &"playing": return
	var c := World.cat as Cat
	if c and c.zooming: zoomed = true
	for k in range(items.size() - 1, -1, -1):
		var o := items[k]
		if o.id != id: continue
		if _clock - float(o.at) > GROWS or worth <= int(o.raw): break
		o.grown = int(o.get("grown", 1)) + 1 if words == o.get("base", o.words) else 1      # "Bed", "Bed", "Bed" is "Bed × 3"
		o.base = words
		o.words = words if o.grown == 1 else "%s × %d" % [words, o.grown]
		o.raw = worth
		o.at = _clock
		o.points += worth * float(o.share)
		sum += worth * float(o.share)
		_go_on(worth, pos)
		added.emit(o, true)
		return
	var share: float = SHARES[mini(times(id), SHARES.size() - 1)]
	sum += worth * share
	_add({"id": id, "words": words, "points": worth * share, "raw": worth, "share": share, "at": _clock, "crime": false, "pos": pos}, worth)


## e: from Mischief, everything that happened within a moment
func crime(e: Dictionary) -> void:
	if not is_on(): return
	var words: String = CRIMES.get(String(e.kind), "")
	if words == "": words = String(e.words if e.words != "" else e.thing if e.thing != "" else e.kind).replace("_", " ")
	words = words.left(1).to_upper() + words.substr(1)
	if int(e.many) > 1: words += " and %d more" % (int(e.many) - 1)
	_add({"id": StringName("crime:%s" % (e.thing if e.thing != "" else e.kind)), "words": words, "points": 0.0, "raw": 0, "share": 0.0, "at": _clock, "crime": true, "pos": e.pos}, 5)


func _add(item: Dictionary, weight: int) -> void:
	var n := times(item.id)
	if n > 0: _again += 1
	_kinds[item.id] = n + 1
	items.append(item)
	_go_on(weight, item.pos)
	added.emit(item, false)


func _go_on(weight: int, pos: Vector3) -> void:
	left = GRACE
	_landing = true
	var r := Plan.room_at(pos)
	if r == &"entry": r = &"hall"
	_rooms[r] = float(_rooms.get(r, 0.0)) + weight


# --- how long it lives ---

func is_up() -> bool:
	if up != null: return up
	var c := World.cat as Cat
	if c == null: return false
	match c.mode:
		Cat.Mode.LEAP, Cat.Mode.FALL, Cat.Mode.GLIDE, Cat.Mode.FLOAT: return true
		Cat.Mode.RIDE: return _fast > 0.35
		Cat.Mode.FLOP: return _fast > 0.7            # to wriggle over the floor is no flight
	return c.ground_move.slides


func _process(dt: float) -> void: step(dt)


func step(dt: float) -> void:
	_clock += dt
	if not is_on(): return
	seconds += dt
	if World.cat and dt > 0.0:
		var p := World.cat.global_position
		if _was != Vector3.INF: _fast = lerpf(_fast, minf(p.distance_to(_was) / dt, 12.0), 1.0 - exp(-dt * 6.0))
		_was = p
	var now := is_up()
	if _was_up and not now and _landing:
		left = GRACE
		_landing = false
	_was_up = now
	if now: return
	left -= dt
	if left <= 0.0: finish()


## It counts now.
func finish() -> void:
	if not is_on(): return
	var who: int = seen if seen != null else (Mischief.who_sees(World.cat) if World.cat else 0)
	var f := factor()
	var bonus := []
	if zoomed: bonus.append(["Zoomies", ZOOMED])
	if who == 1: bonus.append(["Robin saw it", SEEN[1]])
	elif who == 2: bonus.append(["Eye contact", SEEN[2]])
	f = minf(f * float(SEEN[who]), MOST)
	var words := items.map(func(i: Dictionary) -> String: return i.words)
	var bill := {"points": roundi(sum * f), "sum": sum, "factor": f, "bonus": bonus, "words": words, "room": room(), "rooms": _rooms.size(), "ids": _kinds.keys(), "kinds": _kinds.size(), "tricks": items.size() - crimes(), "crimes": crimes(), "seconds": seconds, "paper": has_paper()}
	ended.emit(bill)                   # who asks here still finds the items
	clear()
	if World.sim: (World.sim as Sim).mischief.reward(bill.points)
	Bus.run_banked.emit(bill.points, words, bill.room)


func clear() -> void:
	items.clear()
	_kinds.clear()
	_rooms.clear()
	_again = 0
	sum = 0.0
	seconds = 0.0
	left = 0.0
	zoomed = false
	_landing = false
	_was_up = false
	_was = Vector3.INF
	_fast = 0.0
