class_name CharmPairs
extends RefCounted
## Two charms on one collar make one new thing. LIST says what it is called and with which numbers its parts work (see use(o) of each charm), the functions below say what is new about it.
## A pair has one time of rest and one way to end. A second tap does what `again` says: end (default), or the name of a function.

const LIST := {
	"static+thunder": {"title": "Shotgun", "words": "Collect. Breathe in. Meow.", "rest": 3.0, "parts": [[&"static", {"reach": 2.4, "most": 16, "shot": 0.0}], [&"thunder", {"breath": 0.85, "trick": "SHOTGUN"}]]},
	"thunder+toast": {"title": "Jet engine", "words": "Hover, and meow backwards.", "rest": 6.0, "again": "_boost", "parts": [[&"toast", {"speed": 4.5, "grip": 1.4}]]},
	"dot+thunder": {"title": "Long distance call", "words": "The dot meows.", "rest": 5.0, "again": "_call", "parts": [[&"dot", {"seconds": 12.0}]]},
	"heavy+thunder": {"title": "Earthquake", "words": "Meow into the floor.", "rest": 4.0, "parts": [[&"heavy", {"seconds": 1.7, "quake": 3.4}], [&"thunder", {"breath": 0.55, "way": Vector3.DOWN, "push": false, "reach": 3.2, "wide": -1.0, "trick": "EARTHQUAKE", "force": 0.55}]]},
	"rubber+thunder": {"title": "Echo", "words": "Every wall meows back.", "rest": 1.0, "again": "_fling", "parts": [[&"rubber", {}]]},
	"static+toast": {"title": "Satellites", "words": "What sticks to a cat that spins, flies in circles.", "rest": 4.0, "parts": [[&"toast", {}], [&"static", {"reach": 2.2, "off": 0.20, "most": 10}]]},
	"dot+static": {"title": "The swarm", "words": "The dot has the static now.", "rest": 4.0, "parts": [[&"dot", {"seconds": 14.0}], [&"static", {"reach": 2.6, "most": 10, "shot": 4.5}]]},
	"heavy+static": {"title": "Black hole", "words": "It takes mugs, too.", "rest": 4.0, "parts": [[&"static", {"reach": 2.3, "most": 18, "kilos": 1.3, "shot": 6.5}]]},
	"rubber+static": {"title": "Ball lightning", "words": "Every wall is a ZAP.", "rest": 1.0, "again": "_fling", "parts": [[&"static", {}], [&"rubber", {}]]},
	"dot+toast": {"title": "Merry-go-round", "words": "The dot goes round. Robin goes round. The cat goes round.", "rest": 6.0, "parts": [[&"dot", {"seconds": 13.0}], [&"toast", {"height": 0.45}]]},
	"heavy+toast": {"title": "Pile driver", "words": "The butter lifts, the weight wins.", "rest": 4.0, "again": "_drop", "parts": [[&"toast", {"height": 1.45, "roll": 9.0}]]},
	"rubber+toast": {"title": "Air hockey", "words": "No floor, no brakes.", "rest": 6.0, "parts": [[&"toast", {"speed": 6.0, "free_walls": true, "grip": 1.1}]]},
	"dot+heavy": {"title": "The heavy dot", "words": "It weighs forty kilograms.", "rest": 5.0, "parts": [[&"dot", {"seconds": 14.0}]]},
	"dot+rubber": {"title": "The dot that got away", "words": "It bounces off the walls, and Robin does, too.", "rest": 5.0, "parts": [[&"dot", {"seconds": 14.0}]]},
	"heavy+rubber": {"title": "Wrecking ball", "words": "Forty kilograms of rubber.", "rest": 2.0, "again": "_fling", "parts": [[&"heavy", {"seconds": 9.0}], [&"rubber", {"speed": 7.4, "walls": 5}]]},
}

var charms: Charms
var on := ""                     ## key of the pair that works now
var rest := 0.0
var time := 0.0
var _row := {}
var _count := 0
var _wait := -1.0                ## seconds until the next thing that this pair does by itself
var _ball := Vector3.ZERO        ## the dot that rolls about by itself
var _speed := Vector3.ZERO
var _angle := 0.0
var _idle := 0.0


func _init(of: Charms) -> void:
	charms = of
	if _c(&"thunder"): _c(&"thunder").connect(&"roared", _on_roar)
	if _c(&"rubber"): _c(&"rubber").connect(&"walled", _on_wall)


func _c(id: StringName) -> Charm: return charms.all.get(id)


static func key(ids: Array) -> String:
	var l := ids.map(func(i: Variant) -> String: return str(i))
	l.sort()
	return "+".join(l)


static func all_pairs(ids: Array) -> Array:
	var l := []
	for a in ids.size(): for b in range(a + 1, ids.size()): l.append([ids[a], ids[b]])
	return l


func title(ids: Array) -> String: return LIST.get(key(ids), {}).get("title", "")


func use(ids: Array) -> bool:
	var k := key(ids)
	if on == k and _works():
		if _row.has("again"): call(_row.again)
		else: _finish()
		return true
	if rest > 0.0 or not LIST.has(k): return false
	_row = LIST[k]
	on = k
	time = 0.0
	_idle = 0.0
	_count = 0
	_wait = -1.0
	var ok := false
	for p: Array in _row.parts:
		var c := _c(p[0])
		c.rest = 0.0
		if not c.on: ok = c.use(_with(k, p[0], p[1])) or ok
	if not ok:
		on = ""
		return false
	match k:
		"thunder+toast": _wait = 0.45
		"dot+thunder": _wait = 0.9
		"heavy+toast": _wait = 1.9
		"dot+heavy":
			_wait = 0.4
			_ball = Vector3.INF
		"dot+toast": _wait = 3.0
		"dot+rubber": _wait = 1.2
	return true


## Numbers that are only known now.
func _with(k: String, id: StringName, o: Dictionary) -> Dictionary:
	var more := o.duplicate()
	if id == &"dot" and k in ["dot+toast", "dot+rubber"]:
		var v := charms.cat.view_dir()
		_ball = charms.cat.global_position + Vector3.UP * 0.05
		_speed = Vector3(v.x, 0.0, v.z).normalized() * 2.8
		_angle = 0.0
		more["ride"] = _circle if k == "dot+toast" else _roll
	if id == &"static" and k == "dot+static": more["about"] = func() -> Vector3: return _c(&"dot").get("spot") + Vector3.UP * 0.12
	return more


func _works() -> bool:
	for p: Array in _row.get("parts", []): if _c(p[0]).on: return true
	return false


## The player ends it: with a bang when there is something to throw.
func _finish() -> void:
	var s := _c(&"static")
	if s and s.on: s.call(&"zap", &"key")
	end(&"")


func end(why: StringName) -> void:
	if on == "": return
	rest = float(_row.get("rest", 3.0)) if why == &"" else 0.0
	on = ""
	for p: Array in _row.parts: _c(p[0]).end(why)
	_row = {}


func tick(dt: float) -> void:
	rest = maxf(rest - dt, 0.0)
	if on == "": return
	time += dt
	if _wait > 0.0:
		_wait -= dt
		if _wait <= 0.0: _by_itself()
	if on == "rubber+static":                    # on its paws again: the last ZAP, or everything would stick for ever
		_idle = 0.0 if _c(&"rubber").on else _idle + dt
		if _idle > 0.6: _finish()
	if on != "" and not _works(): end(&"")


func _by_itself() -> void:
	if not _works(): return
	match on:
		"thunder+toast": _boost()
		"dot+thunder": _call()
		"heavy+toast": _drop()
		"dot+heavy": _press()
		"dot+rubber": _c(&"dot").trick("The dot that got away", 10)
		"dot+toast":
			_wait = 3.0
			_count += 1
			_c(&"dot").trick("Merry-go-round", 15 + 5 * _count)


# --- what is new about them ---

func _on_roar(from: Vector3, way: Vector3) -> void:
	match on:
		"static+thunder": if _c(&"static").on: _c(&"static").call(&"shoot_along", from, way, 10.5)
		"heavy+thunder": if _c(&"heavy").on: _c(&"heavy").call(&"quake", 1.0)


func _on_wall(nr: int, at: Vector3, normal: Vector3) -> void:
	match on:
		"rubber+thunder":
			var t := _c(&"thunder")
			t.call(&"blow", at, normal, 1.9, 0.25, 0.75)
			ShockRing.send(at, normal, 1.2, 0.8, 0.9)
			Sfx.play(&"meow_demand", at, 2.0, 0.85 + 0.09 * nr)
			if nr == 3: charms.all[&"rubber"].trick("Echo", 45)
		"rubber+static":
			var s := _c(&"static")
			if s.on: s.call(&"zap", &"wall")
			s.rest = 0.0
			s.use({"reach": 1.6, "most": 8})
		"heavy+rubber":
			_c(&"heavy").call(&"quake", 0.62)
			if nr == 3: charms.all[&"rubber"].trick("Wrecking ball", 60)


## A push from behind: the cat meows backwards and flies ahead.
func _boost() -> void:
	var t := _c(&"thunder")
	if t.rest > 0.0 or charms.cat.mode != Cat.Mode.FLOAT: return
	var v := charms.cat.wish if charms.cat.wish.length() > 0.2 else charms.cat.view_dir()
	t.use({"breath": 0.10, "pause": 0.75, "way": Vector3(-v.x, 0.0, -v.z), "reach": 2.2, "force": 0.8, "trick": "Jet engine"})


func _call() -> void:
	var t := _c(&"thunder")
	var d := _c(&"dot")
	if t.rest > 0.0 or not d.on: return
	var n: Vector3 = d.get("normal")
	t.use({"breath": 0.12, "pause": 1.1, "from": d.get("spot") + n * 0.08, "way": (n + Vector3.UP * 0.3).normalized(), "wide": -0.25, "reach": 1.9, "push": false, "force": 0.85, "trick": "Long distance call"})


func _drop() -> void:
	_wait = -1.0
	var h := _c(&"heavy")
	if not _c(&"toast").on: return
	_c(&"toast").end(&"")
	h.rest = 0.0
	h.use({"seconds": 2.2, "quake": 2.6})
	h.set("_stamp", 0.0)
	h.use()
	_row = _row.duplicate()
	_row.parts = [[&"heavy", {}], [&"toast", {}]]


## Wherever the dot lies still, forty kilograms lie there.
func _press() -> void:
	var d := _c(&"dot")
	_wait = 0.12
	if not d.on:
		_wait = -1.0
		return
	var at: Vector3 = d.get("spot")
	if float(d.get("still")) < 0.22 or at.distance_to(_ball) < 0.18: return
	_ball = at
	_count += 1
	_c(&"heavy").call(&"quake", 0.7, at)
	if World.human and World.human.has_method(&"slip") and Vector2(at.x - World.human.global_position.x, at.z - World.human.global_position.z).length() < 0.45: World.human.call(&"slip", &"shake", (World.human.global_position - at) * 1.5)
	if _count % 3 == 1: d.trick("The heavy dot", 10 + 2 * _count)


func _fling() -> void:
	var r := _c(&"rubber")
	r.use(_row.parts[-1][1] if _row.parts[-1][0] == &"rubber" else {})


## Round and round: about Robin when they are near, else about the cat.
func _circle(dt: float) -> Variant:
	var h := World.human
	var mid := h.global_position if h and h.global_position.distance_to(_ball) < 3.5 else _ball
	if h == null or mid != h.global_position: mid = _ball
	_angle += dt * minf(1.2 + time * 0.5, 3.4)
	var to := mid + Vector3(cos(_angle), 0.0, sin(_angle)) * 0.72 + Vector3.UP * 0.4
	var hit := charms.cat.ray(mid + Vector3.UP * 0.4, to)
	if not hit.is_empty(): to = hit.position + hit.normal * 0.03
	hit = charms.cat.ray(to, to + Vector3.DOWN * 1.2)
	return hit.position if not hit.is_empty() else to


## A ball that nobody sees rolls through the room, and the dot is on it.
func _roll(dt: float) -> Variant:
	var step := _speed * dt
	var hit := charms.cat.ray(_ball, _ball + step + _speed.normalized() * 0.03)
	if not hit.is_empty():
		var n: Vector3 = hit.normal
		n = Vector3(n.x, 0.0, n.z).normalized() if absf(n.y) < 0.9 else -_speed.normalized()
		_speed = _speed.bounce(n).rotated(Vector3.UP, randf_range(-0.25, 0.25)).normalized() * minf(_speed.length() * 1.05, 4.2)
		_speed.y = 0.0
		_count += 1
		Toys.sound(&"dot_blip", &"tick", _ball, 0.0, 1.0 + 0.1 * (_count % 6))
		if _count % 3 == 1: _c(&"dot").trick("The dot that got away", 10 + 3 * _count)
		return _ball + Vector3.DOWN * 0.045
	_ball += step
	var low := charms.cat.ray(_ball, _ball + Vector3.DOWN * 0.3)
	return low.position if not low.is_empty() else _ball
