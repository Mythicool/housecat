class_name Mischief
extends Node
## Counts what the cat ruins (Bus.mischief), adds what made it special, and sends one sticker for everything that happened within a moment: signal scored.
## points of the day: `today`, best thing of the day: `best`. A chain lives as long as the next thing comes within 8 seconds.

signal scored(words: String, points: int, kind: StringName, tags: Array)
signal judged(e: Dictionary)     ## the same moment as facts, just before scored: {kind, thing, words (name of the thing), points, pos, many (how many things)}
signal rewarded(points: int)     ## points that are no crime: a run of tricks, or innocence

const CHAIN := 8.0
const GATHER := 0.35             ## seconds in which things belong together. A mug falls and breaks: one sticker, not two
const WORTH := {"eyes": 3.0, "zoom": 2.0, "first": 2.0, "slow": 2.0, "seen": 1.6, "high": 1.3, "guest": 2.0}

var today := 0
var best := {}                   ## {words, points, what}
var count := 0                   ## things today
var chain := 0
var longest := 0
var ever := {}                   ## "broke:mug" -> how often in this life
static var witnesses: Array[Callable] = []       ## func(what: Node3D) -> bool: somebody who is not Robin has seen it too, then it counts double (visitors, src/goat/visitors)
var twice := false               ## the council of cats has decided: until sunrise every point of the day counts double. Only here, where points enter the day
var _wait: Array[Dictionary] = []
var _left := 0.0
var _chain_left := 0.0


func _ready() -> void:
	Bus.mischief.connect(_happened)


func new_day() -> void:
	today = 0
	best = {}
	count = 0
	longest = 0
	Comments.new_day()


func title() -> String: return Comments.title(today)


func _happened(kind: StringName, what: Node, points: int, pos: Vector3) -> void:
	if World.state == &"title": return
	var thing := ""
	var words := ""
	var tags: Array[String] = []
	var p := what as Prop
	if p:
		thing = String(p.kind)
		words = p.title.to_lower()
		if kind == &"spilled": thing = String(p.options.get("holds", {"milk_carton": "milk", "cereal_box": "corn flakes", "plant_pot": "soil"}.get(thing, thing)))
		if p.slow_push: tags.append("slow")
		if p.worst_hit > 4.3: tags.append("high")
	elif what is Leaf: thing = {&"fridge": "refrigerator", &"washer_door": "washer"}.get(StringName((what as Leaf).sound), String((what as Leaf).sound))
	var cat := World.cat as Cat
	if cat and cat.zooming: tags.append("zoom")
	var seen := who_sees(what if what is Node3D else cat)
	if seen > 0: tags.push_front("eyes" if seen == 2 else "seen")
	for w in witnesses:
		if w.is_valid() and w.call(what if what is Node3D else cat):
			tags.append("guest")
			break
	var h: float = World.clock.hour if World.clock else 12.0
	if h < 5.0: tags.append("night")
	var key := "%s:%s" % [kind, thing] if thing != "" else String(kind)
	if not ever.has(key): tags.append("first")
	ever[key] = int(ever.get(key, 0)) + 1
	_wait.append({"kind": kind, "thing": thing, "words": words, "points": points, "tags": tags, "id": what.get_instance_id() if what else 0, "pos": pos})
	if _left <= 0.0: _left = GATHER


## 0 nobody, 1 Robin sees it, 2 Robin and the cat look at each other.
static func who_sees(what: Node3D) -> int:
	var h := World.human
	var cat := World.cat as Cat
	if h == null or cat == null or what == null or not h.has_method(&"sees"): return 0
	if h.get("activity") == &"sleep" or not (h.call(&"sees", cat) or h.call(&"sees", what)): return 0
	var mind := h.get("mind") as HumanMind
	if mind and mind.scene and mind.scene.id == &"stare" and h.call(&"sees", cat): return 2          # the whole world holds its breath, and the cat looks at the glass and at Robin
	var to: Vector3 = (h.global_position + Vector3.UP * 1.3 - cat.global_position).normalized()
	return 2 if h.call(&"sees", cat) and cat.view_dir().dot(to) > 0.80 and cat.global_position.distance_to(h.global_position) < 5.0 else 1


func _process(dt: float) -> void:
	_chain_left -= dt
	if _chain_left <= 0.0: chain = 0
	if _left <= 0.0: return
	_left -= dt
	if _left <= 0.0: _judge()


## Counts what still waits for its sticker, before a life is written down.
func settle() -> void:
	if _left <= 0.0: return
	_left = 0.0
	_judge()


## Everything of the last moment becomes one sticker.
func _judge() -> void:
	var list := {}                       # one entry for each thing, the worst that happened to it
	for e in _wait:
		var k: Variant = e.id if e.id != 0 else e.kind
		if not list.has(k): list[k] = e
		else:
			var old: Dictionary = list[k]
			var tags: Array = old.tags
			for t: String in e.tags: if not tags.has(t): tags.append(t)
			var top: Dictionary = e if e.points > old.points or e.kind == &"broke" else old
			top.tags = tags
			if e.kind != old.kind: top.points = maxi(e.points, old.points) + mini(e.points, old.points) / 2
			list[k] = top
	_wait.clear()
	var main := {}
	var sum := 0
	var tags: Array = []
	var all := list.values()
	all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.points > b.points)
	for i in all.size():                 # twelve balls of one tree are not worth more than a slow push under the eyes of Robin
		var e: Dictionary = all[i]
		sum += e.points if i < 2 else ceili(e.points * 0.3)
		if main.is_empty() or e.points > main.points: main = e
		for t: String in e.tags: if not tags.has(t): tags.append(t)
	chain += 1
	_chain_left = CHAIN
	count += list.size()
	longest = maxi(longest, chain)
	var by := 1.0 + 0.25 * minf(chain - 1, 8.0)
	for t: String in tags: by *= float(WORTH.get(t, 1.0))
	var points := roundi(sum * minf(by, 8.0))
	if chain >= 3: tags.push_front("chain")
	if list.size() >= 4: tags.push_front("many")
	if World.human and not tags.has("first") and not tags.has("seen") and not tags.has("eyes") and points > 15 and who_sees(World.cat) == 0: tags.append("alone")
	var words := Comments.pick(main.kind, main.thing, tags, main.words)
	today += points * (2 if twice else 1)
	if best.is_empty() or points > int(best.points): best = {"words": words, "points": points, "kind": String(main.kind), "what": main.words}
	judged.emit({"kind": main.kind, "thing": main.thing, "words": main.words, "points": points, "pos": main.pos, "many": list.size()})
	scored.emit(words, points, main.kind, tags)


## Points of the day for something that is not a crime.
func reward(points: int) -> void:
	if points <= 0: return
	today += points * (2 if twice else 1)
	rewarded.emit(points)
