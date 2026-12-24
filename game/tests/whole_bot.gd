class_name WholeBot
extends CatBot
## A curious person at the keys, for t_whole. It has aims (AIMS) and does one after the other: what the wishes on the note ask for, what the body needs, and what it has not done for long.
## It walks on the map of the free floor that Robin uses, jumps where the mark of the game shows a place, and reads the prompts. It never calls the game itself, it only looks and presses keys.

const AIMS: Array[StringName] = [&"use", &"push", &"push", &"push", &"steal", &"zoom", &"tree", &"robot", &"tease", &"nap", &"wash", &"tour", &"high", &"meow", &"hunt", &"curtain", &"rest", &"laps"]

var robin: Human
var now := 0.0                   ## seconds of the game, counted by the test
var ends := 0.0                  ## when this aim is given up
var aim := ""                    ## what it does now, in words
var did := {}                    ## aim -> [tried, reached]
var stuck: Array[String] = []    ## places where the stick was pushed and nothing moved
var lost_ways: Array[String] = []    ## places on a surface that it did not reach, with the reason
var _last := {}                  ## aim or thing -> time of the last try
var r := RandomNumberGenerator.new()
var log_it := false
var doors_opened := 0
var wish_room: StringName = &""  ## where a thing has to go
var wish := {}                   ## the wish that it works on, for things that have to be done in a special way
var short := false               ## long ways over the floor begin close to their end: for the proof of single wishes, where the walk is not the question
var trace := false               ## tells every stroke of the paw


func _init(bench: Bench, seed_no: int) -> void:
	super(bench)
	robin = World.human as Human
	r.seed = seed_no


func over() -> bool: return now > ends or not t.is_inside_tree()
func held() -> bool: return cat.mode == Cat.Mode.CARRIED


func pause_for(s: float) -> void:
	var to := now + s
	while now < to:
		if World.state == &"paused": await _press_real("pause")          # the diary of the evening opens in the middle of everything
		else: await ticks()


func tap(action: String, s := 0.1) -> void:
	t.hold(action)
	await pause_for(s)
	t.release(action)
	await pause_for(0.06)


# =====================================================================  choosing

## One thing after the other until the time is over.
func play(until_time: float) -> void:
	while now < until_time:
		if World.state == &"paused":                       # the diary of the evening, or a page
			await t.secs(0.5)
			await _press_real("pause")
			continue
		if held():
			await pause_for(0.5)
			if r.randf() < 0.1: await tap("meow")
			continue
		var a := _choose()
		ends = minf(now + 45.0, until_time + 20.0)
		aim = String(a[0])
		var t0 := now
		var ok: bool = await call("_do_" + String(a[0]), a[1])
		let_go_all()
		var l: Array = did.get_or_add(a[0], [0, 0])
		l[0] += 1
		l[1] += int(ok)
		_last[a[0]] = now
		if log_it: print("    %6.1f  %s %s %s, %.0f s" % [now, a[0], _name(a[1]), "ok" if ok else "NOT", now - t0])
		if now - t0 < 0.5: await pause_for(0.5)
		await pause_for(r.randf_range(0.2, 1.2))


func _press_real(action: String) -> void:
	t.hold(action)
	await t.secs(0.1)
	t.release(action)
	await t.secs(0.3)


static func _name(what: Variant) -> String:
	if typeof(what) == TYPE_OBJECT and not is_instance_valid(what): return "(gone)"
	if what is Interact: return (what as Interact).prompt
	if what is Prop: return String((what as Prop).kind)
	return str(what) if what is String or what is StringName else ""


func _choose() -> Array:
	var best: Array = [&"tour", null]
	var top := -99.0
	for w: Dictionary in World.sim.wishes.left() if World.sim else []:
		var a := for_event(w.event, w.when)
		if a.is_empty(): continue
		var s := 1.6 + r.randf() - _tired(a[0], 60.0) - _tired("wish " + str(w.id), 150.0)
		if s > top:
			top = s
			best = a + ["wish " + str(w.id)]
	var n: Dictionary = World.sim.needs.value if World.sim else {}
	for row: Array in [[&"hunger", "eat"], [&"thirst", "drink"], [&"litter", "litter"], [&"claws", "scratch"], [&"sleep", "nap"], [&"coat", "wash"], [&"play", "zoom"]]:
		var s: float = float(n.get(row[0], 0.0)) * 2.6 + r.randf() * 0.4 - _tired("need " + str(row[1]), 40.0)
		if float(n.get(row[0], 0.0)) < 0.6 or s < top: continue
		top = s
		best = [StringName(row[1]), null, "need " + str(row[1])] if row[1] in ["nap", "wash", "zoom"] else [&"use", _use(row[1]), "need " + str(row[1])]
	for a: StringName in AIMS:
		var s := r.randf() * 1.7 - _tired(a, 70.0)
		if s > top:
			top = s
			best = [a, null]
	if best.size() > 2: _last[best[2]] = now
	return best


func _tired(what: Variant, seconds: float) -> float:
	return clampf(1.0 - (now - float(_last.get(what, -999.0))) / seconds, 0.0, 1.0) * 2.0


## What a person would do for this event of a wish: [aim, about], or [].
func for_event(event: String, when := {}) -> Array:
	var p := event.split(":")
	var k := p[1] if p.size() > 1 else ""
	match p[0]:
		"m":
			if p.size() > 2 and k != "opened": return [&"push", _prop(StringName(p[2]))]
			match k:
				"", "broke", "fell", "spilled":
					var tag: String = when.get("tag", "")
					var room := StringName(when.get("room", ""))
					if tag in ["eyes", "seen"] and robin: room = Plan.room_at(robin.global_position)
					var p_ := _prop(&"", room, k == "broke", k == "spilled", 1.1 if tag == "high" else 0.25)
					return [&"push", p_]
				"scratched": return [&"claw", false]
				"tv_on": return [&"step_on", _prop(&"remote")]
				"tv_paw": return [&"step_on", _prop(&"remote")] if Television.now == null or not Television.now.is_on else [&"tv", null]
				"record_on", "scratch": return [&"use", _use_at(RecordPlayer.now)]
				"tap_on": return [&"tap", false]
				"opened": return [&"use", _use("open " + (p[2] if p.size() > 2 else ""))]
				"drank": return [&"use", _use("drink from")]
				"tree_shake": return [&"tree", null]
				"curtain_claws", "curtain_ring": return [&"curtain", null]
				"curtain_down": return [&"curtain", true]
				"piano", "typing", "letter_sent": return [&"walk_on", "piano" if k == "piano" else "typing"]
				"paper", "paper_all": return [&"paper", null]
			return [&"use", _use(k)]
		"fell": return [&"push", _prop(StringName(k))]
		"carry", "drop":
			wish_room = StringName(p[2]) if p.size() > 2 else &""
			var what := _prop(StringName(k), &"", false, false, 0.25, 1.1) if k != "" else null
			return [] if k != "" and what == null else [&"steal", what]
		"nap":
			if when.get("each", false):                                       # every soft place once
				for i in uses(): if i is Uses.Nest and _tired(i.get_instance_id(), 600.0) < 0.1:
					_last[i.get_instance_id()] = now
					return [&"nap", i]
			return [&"nap", k]
		"zoom": return [&"zoom", null]
		"chain", "points": return [&"push", null]
		"meow": return [&"meow", when.get("room", k)]
		"room": return [&"tour", wish.get("seen", [])]
		"c":
			match k:
				"ride": return [&"robot", null]
				"scratch_post": return [&"claw", true]
				"knead": return [&"knead", null]
				"purr", "": return [&"rest_on", "your bed"]
				"gift": return [&"gift", null]
		"d":
			match k:
				"groom": return [&"wash", null]
				"jump": return [&"jumps", null]
				"wall_kick": return [&"kick", null]
				"pounce", "pounce_hit": return [&"hunt", null]
				"tap_drink": return [&"tap", true]
			return [&"use", _use(k)]
		"hr": return [&"tease", null]
		"sec":
			match k:
				"high", "top": return [&"high", 1.25 if k == "high" else 1.9]
				"warm": return [&"rest_on", "warm"]
				"near": return [&"follow", null]
				"eyes": return [&"stare", null]
				"sneak": return [&"sneak", null]
				"hidden": return [&"hide", null]
			return [&"rest", null]
	return []


# =====================================================================  what is there

func uses() -> Array[Interact]:
	var l: Array[Interact] = []
	for n in World.stage.find_children("*", "Area3D", true, false): if n is Interact: l.append(n)
	return l


## Something to use whose words begin like this. Those that were used lately come last.
func _use(words := "") -> Interact:
	var best: Interact = null
	var top := -INF
	for i in uses():
		if i.get_parent() is CatUse or i.global_position.y > 1.9: continue
		var text := (i.prompt + " " + String(i.verb)).to_lower()
		if words != "" and not _all_in(words, text): continue
		var s := r.randf() * 3.0 - i.global_position.distance_to(cat.global_position) * 0.25 - _tired(i.get_instance_id(), 400.0) * 3.0
		if i is Uses.Open and ((i as Uses.Open).leaf.amount > 0.05 or (i as Uses.Open).leaf.locked): continue
		if i is Uses.Open and i.global_position.y > 0.4: s -= 4.0             # from the floor it is easier
		if s > top:
			top = s
			best = i
	return best


static func _all_in(words: String, text: String) -> bool:
	for w in words.split(" ", false): if not text.contains(w.left(6)): return false
	return true


## The use that hangs on this thing, or is nearest to it.
func _use_at(n: Node3D) -> Interact:
	var best: Interact = null
	if n == null: return null
	for i in uses():
		if i is PawUse: i.prompt = (i as PawUse).ask.call()
		if i.prompt == "" or i.get_parent() is CatUse: continue
		if n.is_ancestor_of(i) and (best == null or r.randf() < 0.5): best = i
	return best


func _prop(kind: StringName = &"", room: StringName = &"", breaks := false, holds := false, least := 0.25, most := 1.7) -> Prop:
	var list := []
	for p in Props.all:
		if not is_instance_valid(p) or p.is_broken or p.carried or kind != &"" and p.kind != kind: continue
		var y := p.global_position.y
		if kind == &"" and y < least or y > most: continue
		if room != &"" and Plan.room_at(p.global_position) != room: continue
		if breaks and p.breaks_at <= 0.0 or holds and p.holds == &"": continue
		list.append([r.randf() * 3.0 - clampf(p.mass - 0.35, 0.0, 1.0) * 3.0 - p.global_position.distance_to(cat.global_position) * 0.35 - _tired(p.get_instance_id(), 300.0) * 3.0, p])
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for l: Array in list.slice(0, 10):                             # a person takes the thing that stands near the edge
		_way_out(l[1])
		if (l[1] as Prop).global_position.y > 0.2: l[0] -= clampf(_edge - 0.12, 0.0, 0.7) * 4.0
	list = list.slice(0, 10)
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	return list[0][1] if list else null


# =====================================================================  ways

## Over the floor to a place, around the furniture.
func walk_to(p: Vector3, near := 0.15, run := false) -> bool:
	if cat.global_position.y > 0.06 and not await get_down(p): return false
	for again in 3:
		if over() or held(): return false
		var goal := robin.map.near(p, 1.5) if robin and robin.map else p
		if goal == Vector3.INF: goal = p
		var route := robin.map.way(cat.global_position, goal) if robin and robin.map else null
		if route == null and robin and robin.map: return false
		var ok := true
		if route and short: _begin_near(route.points)
		if route:
			for i in range(1, route.points.size()):
				ok = await walk(route.points[i], 0.18, run)
				if not ok: break
		if ok:
			var off := Vector2(goal.x - p.x, goal.z - p.z).length()
			if off < near: return true
			await walk(p, near, false, 1.2)                      # where Robin cannot stand a cat often can
			var c := cat.global_position
			return Vector2(c.x - p.x, c.z - p.z).length() < near + 0.45 and c.y < 0.1 or off > near + 0.4
		if held() or over(): return false
		if not await _out_of_here(): await tap("jump")
	return false


## The way starts two metres before its end.
func _begin_near(points: PackedVector3Array) -> void:
	var left := 2.0
	for i in range(points.size() - 1, 0, -1):
		var d := points[i].distance_to(points[i - 1])
		if d < left:
			left -= d
			continue
		var p := points[i].lerp(points[i - 1], left / d)
		if i > 1 or p.distance_to(cat.global_position) > 1.0:
			cat.teleport(Vector3(p.x, 0.01, p.z), yaw_to(p, points[i]))
			for k in range(1, i): points[k] = p
		return


## Shut in behind a door: a person sees the words on the screen and presses the key.
func _out_of_here() -> bool:
	if robin == null: return false
	for d: Door in robin.doors.values():
		if d.angle > 0.6 or d.title == &"front" or cat.global_position.distance_to(d.pose_at(0.0) * Vector3(d.wide * 0.5, 0, 0)) > 1.2: continue
		await look_at(d.pose_at(0.0) * Vector3(d.wide, 0.15, 0.0))
		await walk(d.pose_at(0.0) * Vector3(d.wide, 0, 0), 0.25, false, 1.0)
		await pause_for(0.3)
		var u := cat.get_node("Use") as CatUse
		if is_instance_valid(u.best) and u.best.verb == &"open":
			await tap("use")
			await until(func() -> bool: return d.angle > 0.9, 5.0)
			doors_opened += int(d.angle > 0.6)
			return true
		if d.locked:
			for i in 3:
				await tap("meow")
				await pause_for(1.5)
	return false


## Straight on. Says where it is stuck when nothing moves for 3 seconds.
func walk(to: Vector3, near := 0.1, run := false, patience := 3.0) -> bool:
	var best := INF
	var since := now
	var held_ := 0.0
	var ok := false
	if run: t.hold("run")
	while not over() and not held():
		var d := to - cat.global_position
		d.y = 0.0
		var far := d.length()
		if far < near and cat.mode == Cat.Mode.GROUND:
			ok = true
			break
		if far < best - 0.05:
			best = far
			since = now
		if now - since > patience:
			if patience > 2.0 and far > near + 0.25 and World.state == &"playing":
				var ahead := cat.ray(cat.global_position + Vector3.UP * 0.12, cat.global_position + Vector3.UP * 0.12 + d.normalized() * 0.45)
				stuck.append("%s, wanted %s, %s, ahead %s" % [CatWatch.v(cat.global_position), CatWatch.v(to), cat.pose, CatWatch._name(ahead.collider) if ahead else "nothing"])
			break
		nudge_view(yaw_to(cat.global_position, to), CatCamera.RESTING, 0.3)
		var off := absf(wrapf(yaw_to(cat.global_position, to) - cam.yaw, -PI, PI))
		var want := 0.0 if off > 0.6 else (1.0 if far > 0.5 else clampf(0.42 + far * 0.9, 0.42, 0.9))
		if cat.ground_move.blocked > 0.6 and now - since > 1.0 and Engine.get_physics_frames() % 50 == 0: t.press("jump", 0.05)
		if absf(want - held_) > 0.04:
			held_ = want
			if want > 0.0: t.hold("forward", want)
			else: t.release("forward")
		await ticks()
	t.release("forward")
	t.release("run")
	return ok


func leap() -> void:
	t.hold("jump")
	await pause_for(0.1)
	t.release("jump")
	await until(func() -> bool: return is_calm() or held(), 3.0)


## From furniture to the floor, towards a place.
func get_down(p: Vector3) -> bool:
	for i in 9:
		if cat.global_position.y < 0.06 and is_calm(): return true
		if over() or held(): return false
		var yaw: float = yaw_to(cat.global_position, p) + [0.0, 0.8, -0.8, 1.6, -1.6, 2.4, -2.4, PI, 0.0][i]
		var y := cat.global_position.y
		for k in 40:
			nudge_view(yaw, 0.5, 0.4)
			await ticks()
		t.hold("forward", 0.8)
		var to := now + 1.6
		while now < to and cat.global_position.y > y - 0.05:
			var s := cat.finder.spot
			if s and s.rise < -0.08 and cat.mode == Cat.Mode.GROUND:
				t.hold("jump")
				await pause_for(0.08)
				t.release("jump")
				await pause_for(0.3)
			await ticks()
		t.release("forward")
		await until(func() -> bool: return is_calm() or held(), 2.0)
	if cat.global_position.y >= 0.06: stuck.append("did not come down from %s, on %s" % [CatWatch.v(cat.global_position), CatWatch._name(cat.floor_body)])
	return cat.global_position.y < 0.06


## Up to a place on furniture: from floor places around it, with the mark of the game.
func get_up(p: Vector3, reach := 0.55) -> bool:
	var here := cat.global_position
	if absf(here.y - p.y) < 0.2 and Vector2(here.x - p.x, here.z - p.z).length() < reach: return true
	var places: Array = []
	for i in 12:
		for far: float in [0.45, 0.75, 1.1]:
			var q := Vector3(p.x, 0, p.z) + Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 12.0) * far
			if robin and robin.map and robin.map.can_stand(q) and Plan.room_at(q) == Plan.room_at(p): places.append([far * 1.5 + here.distance_to(q) * 0.15 + r.randf() * 0.3, q])
	places.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var why := "no floor beside it"
	var tried: Array[Vector3] = []
	for l: Array in places:
		if tried.size() >= 4 or over() or held(): break
		var q: Vector3 = l[1]
		if tried.any(func(o: Vector3) -> bool: return o.distance_to(q) < 0.4): continue
		tried.append(q)
		why = "no way over the floor"
		if not await walk_to(q, 0.12): continue
		for go_ in 3:
			await look_at(p)
			await pause_for(0.25)
			var s := cat.finder.spot
			why = "no mark" if s == null else "mark at %s" % CatWatch.v(s.now())
			if s == null or s.rise < 0.1: break
			await leap()
			here = cat.global_position
			if here.y > p.y - 0.2 and Vector2(here.x - p.x, here.z - p.z).length() < reach + 0.5: return true
			if here.y < 0.06: break
	if not over() and not held(): lost_ways.append("%s in %s: %s" % [CatWatch.v(p), Plan.room_at(p), why])
	return false


func reach(p: Vector3, near := 0.15) -> bool:
	return await walk_to(p, near) if p.y < 0.2 else await get_up(p)


# =====================================================================  the aims

func _do_use(i: Variant) -> bool:
	if i == null: i = _use()
	if i == null or not is_instance_valid(i): return false
	var u := i as Interact
	_last[u.get_instance_id()] = now
	aim = "use " + u.prompt
	var p := u.global_position
	if u.spot != Transform3D.IDENTITY and u.spot.origin.distance_to(p) < 1.0: p = u.spot.origin
	if not await reach(p, 0.12): return false
	if p.y > 0.2: await _step(p)
	var use := cat.get_node("Use") as CatUse
	for k in 6:
		if over() or not is_instance_valid(i): return false
		await look_at(u.global_position)
		await pause_for(0.25)
		if not is_instance_valid(i): return false
		if is_instance_valid(use.best) and (use.best == u or use.best.verb == u.verb): break
		if k == 5:
			lost_ways.append("%s %s at %s: not offered at %s (rests: %s), but %s" % [u.verb, u.prompt, CatWatch.v(u.global_position), CatWatch.v(cat.global_position), cat.acts.rest, _name(use.best) if use.best else "nothing"])
			return false
		var q := u.global_position
		if p.y > 0.2: await _step(p if k == 0 else q + Vector3.FORWARD.rotated(Vector3.UP, r.randf() * TAU) * 0.22)
		else: await walk(Vector3(q.x, 0, q.z) + Vector3.FORWARD.rotated(Vector3.UP, r.randf() * TAU) * (0.05 + 0.06 * k), 0.08, false, 1.0)
	if not is_instance_valid(i): return false
	aim = "use " + u.prompt
	await tap("use")
	await pause_for(0.8)
	if not cat.acts.is_busy(): return false
	var to := now + (r.randf_range(5.0, 12.0))
	while now < to and cat.acts.is_busy() and not held(): await ticks()
	if cat.acts.is_busy() and not held(): await tap("back", 0.2)
	return true


func _do_push(what: Variant) -> bool:
	var p := (what if what else _prop()) as Prop
	if p == null: return false
	_last[p.get_instance_id()] = now
	aim = "push " + String(p.kind)
	var y := p.global_position.y
	if y < 0.2: return await _do_steal(p)
	if not await get_up(p.global_position): return false
	var slow: bool = r.randf() < 0.55 or wish.get("when", {}).get("tag", "") in ["slow", "eyes"]
	var paw := cat.get_node("Paw") as CatPaw
	if wish.get("when", {}).get("tag", "") == "zoom":
		cat.energy_burst = 1.0                                     # the test does not wait for it
		await tap("zoomies")
	var tries := 0
	var eyes: bool = wish.get("when", {}).get("tag", "") == "eyes"
	var to := now + 24.0
	while now < to and not over() and not held() and is_instance_valid(p) and not p.is_broken and p.global_position.y > y - 0.15 and cat.global_position.y > y - 0.45:
		var out := _way_out(p)
		if trace: print("      %6.1f  %s, cat %s looks %s, way out %s, paw at %s, edge %s" % [now, CatWatch.v(p.global_position), CatWatch.v(cat.global_position), CatWatch.v(cat.ahead()), CatWatch.v(out), _name(paw.target), cat.at_edge])
		if paw.target != p or cat.ahead().dot(out) < 0.3:
			await _step(p.global_position - out * 0.24)
			await _face(p.global_position)
		if paw.target != p:                                     # as a person does: closer, or from another side
			tries += 1
			if tries > 8:
				lost_ways.append("%s at %s: the paw does not find it from %s, chooses %s" % [p.kind, CatWatch.v(p.global_position), CatWatch.v(cat.global_position), _name(paw.target)])
				break
			await _step(p.global_position + Vector3.FORWARD.rotated(Vector3.UP, r.randf() * TAU) * 0.24)
			await _face(p.global_position)
		if slow:
			t.hold("paw")
			await until(func() -> bool:
				if eyes and robin: nudge_view(yaw_to(cat.global_position, robin.global_position), -0.1, 0.3)          # the paw works, the eyes are somewhere else
				return not is_instance_valid(p) or p.global_position.y < y - 0.15 or p.is_broken, 6.0 if eyes else 2.4)
			if eyes: await pause_for(0.4)
			t.release("paw")
			await pause_for(0.15)
		else: await tap("paw", 0.08)
		await pause_for(0.45)
	await pause_for(0.6)
	return not is_instance_valid(p) or p.is_broken or p.global_position.y < y - 0.15


## A small step on furniture, never over the edge on purpose.
func _step(q: Vector3) -> void:
	var to := now + 1.8
	var y := cat.global_position.y
	while now < to and absf(cat.global_position.y - y) < 0.1:
		var d := Vector2(q.x - cat.global_position.x, q.z - cat.global_position.z).length()
		if d < 0.06: break
		nudge_view(yaw_to(cat.global_position, q), 0.35, 0.4)
		if absf(wrapf(yaw_to(cat.global_position, q) - cam.yaw, -PI, PI)) < 0.6 and not (cat.at_edge and cat.ahead().dot((q - cat.global_position).normalized()) > 0.8): t.hold("forward", 0.45)
		else: t.release("forward")
		await ticks()
	t.release("forward")
	await ticks(3)


## Turns the body to a place: a touch of the stick with the view behind it.
func _face(p: Vector3) -> void:
	for i in 100:
		nudge_view(yaw_to(cat.global_position, p), 0.3, 0.4)
		if cat.ahead().dot((Vector3(p.x, 0, p.z) - Vector3(cat.global_position.x, 0, cat.global_position.z)).normalized()) > 0.96: break
		if absf(wrapf(yaw_to(cat.global_position, p) - cam.yaw, -PI, PI)) < 0.3: t.hold("forward", 0.45)
		await ticks()
	t.release("forward")
	await ticks(8)


var _edge := 9.0                 ## how far the edge is, from the last _way_out()


## Flat direction from a thing to the nearest edge of what it stands on.
func _way_out(p: Prop) -> Vector3:
	var best := cat.ahead()
	var least := 9.0
	_edge = 9.0
	for i in 12:
		var d := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 12.0)
		for far: float in [0.12, 0.2, 0.3, 0.42, 0.6, 0.8]:
			var at := p.global_position + d * far + Vector3.UP * 0.06
			var wall := cat.ray(p.global_position + Vector3.UP * 0.05, at, World.L_WORLD | World.L_FURNITURE)
			if wall: break
			if cat.ray(at, at + Vector3.DOWN * 0.3, World.L_WORLD | World.L_FURNITURE).is_empty():
				if far < least:
					least = far
					_edge = far
					best = d
				break
	return best


func _do_steal(what: Variant) -> bool:
	var p := what as Prop
	if p == null:
		var top := INF
		for q in Props.all:
			if not is_instance_valid(q) or not q.can_carry or q.is_broken or q.carried or q.global_position.y > 1.2: continue
			var s := q.global_position.distance_to(cat.global_position) + r.randf() * 5.0 + _tired(q.get_instance_id(), 300.0) * 4.0
			if s < top:
				top = s
				p = q
	if p == null: return false
	_last[p.get_instance_id()] = now
	aim = "steal " + String(p.kind)
	if p.global_position.y > 0.2 and Plan.room_at(p.global_position) == &"bath" and p.global_position.y < 0.3:      # over the rim of the tub
		if not await get_up(Vector3(p.global_position.x + 0.35, 0.55, p.global_position.z), 0.6): return false
		await look_at(p.global_position)
		await leap()
	elif not await reach(p.global_position, 0.24): return false
	var m := cat.get_node("Mouth") as CatMouth
	for k in 5:
		if not is_instance_valid(p) or over() or held(): return false
		await walk(p.global_position, 0.2)
		await look_at(p.global_position)
		if m.near: await tap("mouth")
		await pause_for(0.7)
		if cat.holding: break
	if cat.holding == null: return false
	if wish_room != &"" and Plan.ROOMS.has(wish_room):
		await walk_to(_middle(wish_room), 0.8, true)
		await tap("mouth")
		await pause_for(0.5)
		return cat.holding == null
	var room := robin.global_position if robin and (aim_gift or r.randf() < 0.4) else Vector3(-3.0 + r.randf_range(-2, 2), 0, 1.5)
	await walk_to(room, 0.6, true)
	await tap("mouth")
	await pause_for(0.5)
	return cat.holding == null


var aim_gift := false


func _middle(room: StringName) -> Vector3:
	var c: Vector2 = (Plan.ROOMS[room] as Rect2).get_center()
	return Vector3(c.x, 0, c.y)


func _do_gift(_a: Variant) -> bool:
	aim_gift = true
	var ok := await _bring()
	aim_gift = false
	return ok


func _bring() -> bool:
	for p in Props.all: if is_instance_valid(p) and p.is_toy and p.can_carry and p.global_position.y < 0.3: return await _do_steal(p)
	return await _do_steal(null)


func _do_zoom(_a: Variant) -> bool:
	if cat.energy_burst < 1.0: return await _do_laps(null)
	await walk_to(Vector3(-1.0, 0, -1.7), 0.4)
	await tap("zoomies")
	if not cat.zooming: return false
	return await _do_laps(null)


func _do_laps(_a: Variant) -> bool:
	var ok := true
	for p: Vector3 in [Vector3(-2.6, 0, -1.4), Vector3(-3.6, 0, 0.6), Vector3(0.6, 0, -1.7)]:
		ok = await walk_to(p + Vector3(r.randf_range(-0.4, 0.4), 0, 0), 0.45, true) and ok
	return ok


func _do_tree(_a: Variant) -> bool:
	var tree := World.stage.find_child("FirTree", true, false) as Node3D
	if tree == null: return false
	return await _climb(tree.global_position + Vector3.UP * 0.9, 1.0)


func _do_curtain(same: Variant) -> bool:
	var l: Array[Node3D] = []
	for n in cat.get_tree().get_nodes_in_group(&"climbable"):
		var c := n as Node3D
		if c and str(c.get_path()).to_lower().contains("curtain"): l.append(c)
	if same: l.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_to(cat.global_position) > b.global_position.distance_to(cat.global_position))
	if same and l: return await _climb(l[-1].global_position, 0.7)
	return false if l.is_empty() else await _climb(l[r.randi() % l.size()].global_position, 0.7)


func _climb(p: Vector3, far: float) -> bool:
	var q := robin.map.near(Vector3(p.x, 0, p.z) + (Vector3(-1.5, 0, 1.5) - p).normalized() * far, 1.5)
	if q == Vector3.INF or not await walk_to(q, 0.2): return false
	for i in 3:
		await look_at(Vector3(p.x, 0.9, p.z))
		await leap()
		if cat.mode == Cat.Mode.CLIMB: break
		await walk(Vector3(p.x, 0, p.z), 0.6)
	if cat.mode != Cat.Mode.CLIMB: return false
	t.hold("forward")
	await pause_for(r.randf_range(2.0, 7.0))
	t.release("forward")
	await tap("jump")
	await until(func() -> bool: return is_calm() or held(), 3.0)
	return true


func _do_robot(_a: Variant) -> bool:
	var v := _find_robot()
	if v == null: return false
	if not await walk_to(v.global_position + (cat.global_position - v.global_position).normalized() * 0.35, 0.25): return false
	for i in uses(): if v.is_ancestor_of(i): return await _do_use(i)
	return false


func _find_robot() -> RobotVac:
	for n in World.stage.find_children("*", "", true, false): if n is RobotVac: return n
	return null


## Goes to Robin, looks at them, rubs, talks.
func _do_tease(_a: Variant) -> bool:
	if robin == null: return false
	for i in 4:
		if over() or held(): return true
		await walk_to(robin.global_position + (cat.global_position - robin.global_position).normalized() * 0.7, 0.4)
		var to := now + 3.0
		while now < to and not held():
			nudge_view(yaw_to(cat.global_position, robin.global_position), 0.0, 0.2)
			await ticks()
		if i == 1: await tap("meow")
		if i == 2: await tap("rest")
	return true


func _do_nap(place: Variant) -> bool:
	if place is Interact: pass
	elif str(place) == "bed.": place = "your bed"
	elif str(place) == "bed": place = "on the bed"
	var i: Interact = place if place is Interact else _use("curl " + (str(place).trim_suffix(".") if place else ""))
	if i == null: i = _use("get in the " + (str(place) if place else ""))
	if i == null: i = _use("sleep " + (str(place) if place else ""))
	if i: aim = "nap: " + i.prompt
	if i and await reach(i.global_position, 0.12):
		if i.global_position.y > 0.2: await _step(i.global_position)
		await look_at(i.global_position)
		await pause_for(0.3)
		await tap("use")
		await until(func() -> bool: return cat.pose == &"sleep" or not cat.acts.is_busy(), 6.0)
	if cat.pose != &"sleep":
		t.hold("rest")
		await pause_for(0.8 if cat.mode != Cat.Mode.RIDE else 1.8)          # in a box it sits ready to paddle first
		t.release("rest")
	var h: float = World.clock.hour
	await pause_for(r.randf_range(4.0, 7.0) if wish.is_empty() else 9.0)
	if held(): return true
	await tap("forward", 0.3)
	return World.clock.hour != h and cat.global_position != Vector3.ZERO


## Onto a thing that lies somewhere, such as the remote control.
func _do_step_on(p: Variant) -> bool:
	if p == null or not is_instance_valid(p): return false
	aim = "step on " + _name(p)
	if not await get_up((p as Node3D).global_position): return false
	for i in 7:
		if not is_instance_valid(p): break
		await _step((p as Node3D).global_position + Vector3(r.randf_range(-0.14, 0.14), 0, r.randf_range(-0.14, 0.14)))
	return true


## The nearest place on the floor with something low above it.
func hiding_place() -> Vector3:
	var best := Vector3.INF
	for x in range(-62, 63, 3):
		for z in range(-46, 47, 3):
			var p := Vector3(x * 0.1, 0.02, z * 0.1)
			if cat.ray(p, p + Vector3.UP * 0.20).is_empty() and not cat.ray(p + Vector3.UP * 0.2, p + Vector3.UP * 0.42).is_empty() and p.distance_to(cat.global_position) < best.distance_to(cat.global_position): best = p
	return best


## Below something low, and there it stays.
func _do_hide(_a: Variant) -> bool:
	var best := hiding_place()
	if best == Vector3.INF: return false
	await walk_to(best, 0.1)
	await pause_for(24.0 if cat.is_hidden() else 0.1)
	return cat.is_hidden()


## Sits on a soft place, awake.
func _do_rest_on(words: Variant) -> bool:
	var i := _use("curl " + str(words))
	if i == null or not await reach(i.global_position, 0.12): return false
	await _step(i.global_position)
	await tap("rest")
	await pause_for(minf(36.0, ends - now))
	return cat.acts.is_still()


## The birds behind the glass: onto the furniture in front of it.
func _do_tv(_a: Variant) -> bool:
	var tv := Television.now
	var in_front := tv.global_transform * Vector3(-0.2, -0.1, 0.13)
	var h := cat.ray(in_front, in_front + Vector3.DOWN * 0.7)
	if h.is_empty() or not await get_up(h.position, 0.7): return false
	var use := cat.get_node("Use") as CatUse
	for i in 6:
		await _step(h.position)
		await look_at(tv.global_transform * Vector3(0, -0.15, 0))
		await pause_for(0.3)
		if use.best is PawUse:
			await tap("use")
			await pause_for(1.0)
			return true
	lost_ways.append("birds: not offered, cat at %s, wanted %s" % [CatWatch.v(cat.global_position), CatWatch.v(h.position)])
	return false


func _do_wash(_a: Variant) -> bool:
	await tap("groom")
	await pause_for(6.0)
	var ok := cat.pose == &"groom"
	await tap("forward", 0.2)
	return ok


func _do_rest(_a: Variant) -> bool:
	await tap("rest")
	await pause_for(r.randf_range(4.0, 9.0))
	var ok := cat.acts.is_still()
	await tap("forward", 0.2)
	return ok


func _do_sneak(_a: Variant) -> bool:
	t.hold("sneak")
	var ok := await walk_to(Vector3(r.randf_range(-3, 1.5), 0, -1.7), 0.4)
	t.release("sneak")
	return ok


func _do_tour(seen: Variant) -> bool:
	if seen is Array and not wish.is_empty():
		for room: StringName in Plan.ROOMS: if room != &"entry" and not (seen as Array).has("room:%s" % room) and _tired(room, 40.0) < 0.1:
			_last[room] = now
			return await walk_to(_middle(room), 0.6, true)
	var rooms: Array[Vector3] = [Vector3(-3.4, 0, -2.6), Vector3(-0.4, 0, -3.2), Vector3(1.6, 0, -3.2), Vector3(4.6, 0, -2.6), Vector3(1.4, 0, 2.0), Vector3(-3.0, 0, 1.6), Vector3(3.4, 0, 0.6)]
	return await walk_to(rooms[r.randi() % rooms.size()], 0.5, r.randf() < 0.5)


## The highest places of the house: first onto something lower beside them, then the big jump.
func _do_high(high: Variant) -> bool:
	var most: float = high if high else 1.0
	var ways: Array = [[Vector3(-2.0, 1.80, -3.0)], [Vector3(-6.25, 0.93, 1.95), Vector3(-6.25, 1.47, 1.95)], [Vector3(-3.0, 0.92, -4.6), Vector3(-2.0, 1.80, -3.0)]]
	if most > 1.8: ways = [[Vector3(2.8, 0.85, 4.6), Vector3(2.95, 2.19, 3.1)], [Vector3(4.2, 0.62, 2.0), Vector3(2.95, 2.19, 2.5)]]
	var way: Array = ways[r.randi() % ways.size()]
	if not await get_up(way[0], 0.7): return false
	for p: Vector3 in way.slice(1):
		for i in 5:
			if cat.global_position.y > p.y - 0.2: break
			await look_at(p)
			await pause_for(0.3)
			var s := cat.finder.spot
			if s and s.now().y > cat.global_position.y + 0.3: await leap()
			else: await _step(cat.global_position.lerp(Vector3(p.x, cat.global_position.y, p.z), 0.3))
	if cat.global_position.y > most:
		await tap("rest")
		await pause_for(minf(ends - now - 1.0, 32.0))
		return true
	lost_ways.append("high: only %s, wanted %s" % [CatWatch.v(cat.global_position), CatWatch.v(way[-1])])
	return false


func _do_jumps(_a: Variant) -> bool:
	for i in 12: await leap()
	return true


## At full speed against a wall, with a hop.
func _do_kick(_a: Variant) -> bool:
	cat.energy_burst = 1.0
	await walk_to(Vector3(-1.2, 0, -1.7), 0.4)
	await tap("zoomies")
	await walk(Vector3(3.6, 0, -1.7), 0.2, true, 0.7)
	return true


## Claws: a post, or something that is not a post. Stands in front of it until the words are on the screen.
func _do_claw(post: Variant) -> bool:
	var list := []
	for n: Node in World.stage.find_children("*", "CollisionObject3D", true, false):
		var b := n as CollisionObject3D
		if b is Prop or b.is_in_group(&"climbable") != bool(post) or Interact.marked(b, &"scratch") == null or b.shape_owner_get_owner(0) == null: continue
		list.append([_tired(b.get_instance_id(), 300.0) * 4.0 + b.global_position.distance_to(cat.global_position) * 0.3 + r.randf(), b])
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var use := cat.get_node("Use") as CatUse
	for l: Array in list.slice(0, 5):
		var b := l[1] as CollisionObject3D
		_last[b.get_instance_id()] = now
		var mid: Vector3 = (b.shape_owner_get_owner(b.get_shape_owners()[0]) as Node3D).global_position if b.get_shape_owners() else b.global_position
		for i in 12:
			var out := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 12.0)
			var q := Vector3(mid.x, 0, mid.z) + out * 0.75
			var hit := cat.ray(q + Vector3.UP * 0.2, Vector3(mid.x, 0.2, mid.z))
			if hit.is_empty() or hit.collider != b or robin.map.near(q, 0.3) == Vector3.INF: continue
			if not await walk_to(q, 0.15): continue
			var stand: Vector3 = hit.position
			await walk(Vector3(stand.x, 0, stand.z), 0.2, false, 0.8)
			await _face(stand)
			await pause_for(0.3)
			if use.best and use.best.verb == &"scratch":
				aim = "claws on %s" % CatWatch._name(b)
				await tap("use")
				await pause_for(4.0)
				return true
	lost_ways.append("claws: nothing offered, %d things with marks" % list.size())
	return false


## Opens a tap that is shut, and drinks from it.
func _do_tap(drink: Variant) -> bool:
	var tap_: RunningTap = null
	for x in RunningTap.all: if is_instance_valid(x) and not x.is_bed and not (tap_ and _tired(tap_.get_instance_id(), 200.0) <= _tired(x.get_instance_id(), 200.0)): tap_ = x
	if tap_ == null: return false
	_last[tap_.get_instance_id()] = now
	aim = "tap in %s" % Plan.room_at(tap_.global_position)
	var foot := tap_.global_transform * Vector3(0, -tap_.bottom, 0)
	if not await get_up(foot, 0.7): return false
	var use := cat.get_node("Use") as CatUse
	for i in 10:
		if over() or held(): break
		await look_at(tap_.global_position)
		await pause_for(0.3)
		if use.best is RunningTap.Drink:
			if tap_.is_on and not drink: return true
			var was := tap_.is_on
			await tap("use")
			await pause_for(6.0 if was else 1.5)
			if was or tap_.is_on and not drink: return true
		else: await _step(foot + Vector3.FORWARD.rotated(Vector3.UP, r.randf() * TAU) * 0.27)
	lost_ways.append("%s: not offered, cat at %s, tap at %s" % [aim, CatWatch.v(cat.global_position), CatWatch.v(foot)])
	return false


func _do_knead(_a: Variant) -> bool:
	var use := cat.get_node("Use") as CatUse
	for bed in [Vector3(4.95, 0.62, 0.75), Vector3(4.6, 0.62, 0.4)]:
		if not await get_up(bed): continue
		for i in 8:
			await pause_for(0.3)
			if use.best and use.best.verb == &"knead":
				await tap("use")
				await pause_for(8.0)
				return true
			await _step(cat.global_position + Vector3.FORWARD.rotated(Vector3.UP, r.randf() * TAU) * 0.3)
	return false


## Right behind the feet of Robin, and round them when they stand.
func _do_follow(_a: Variant) -> bool:
	if robin == null: return false
	if not await walk_to(robin.global_position, 1.0): return false
	while not over() and not held() and ends - now > 5.0:
		var from := cat.global_position - robin.global_position
		from.y = 0.0
		await walk(robin.global_position + from.normalized().rotated(Vector3.UP, 0.7) * 0.75, 0.15, false, 0.6)
	return true


## Sits before Robin and looks into the eyes.
func _do_stare(_a: Variant) -> bool:
	if robin == null: return false
	var front := robin.global_position - robin.global_basis.z * 2.2
	var q := robin.map.near(Vector3(front.x, 0, front.z), 1.5)
	if q == Vector3.INF or not await walk_to(q, 0.3): return false
	var to := now + 14.0
	while now < to and not held():
		await look_at(robin.global_position + Vector3.UP * 1.3)
		await ticks(6)
	return true


func _do_meow(room: Variant) -> bool:
	if room and Plan.ROOMS.has(StringName(str(room))):
		var c: Rect2 = Plan.ROOMS[StringName(str(room))]
		await walk_to(Vector3(c.get_center().x, 0, c.get_center().y), 0.6)
	for i in 3:
		await tap("meow")
		await pause_for(1.3)
	return true


func _do_hunt(_a: Variant) -> bool:
	var toy: Prop = null
	for p in Props.all: if is_instance_valid(p) and p.is_toy and p.global_position.y < 0.15 and (toy == null or p.global_position.distance_to(cat.global_position) < toy.global_position.distance_to(cat.global_position)): toy = p
	if toy: await walk_to(toy.global_position + (cat.global_position - toy.global_position).normalized() * 0.9, 0.3)
	for i in 3:
		if is_instance_valid(toy): await look_at(toy.global_position)
		t.hold("stalk")
		await pause_for(1.0)
		t.release("stalk")
		await until(func() -> bool: return is_calm() or held(), 2.0)
	return true


func _do_paper(_a: Variant) -> bool:
	var n := World.stage.find_child("PaperRoll*", true, false) as Node3D
	if n == null: return false
	if not await walk_to(n.global_position + (Vector3(1.6, 0, -3.4) - n.global_position).normalized() * 0.4, 0.3): return false
	var use := cat.get_node("Use") as CatUse
	for i in 8:
		await look_at(n.global_position)
		if use.best and use.best.verb == &"scratch" and n.is_ancestor_of(use.best):          # "Unroll it. All of it"
			await tap("use")
			await until(func() -> bool: return not cat.acts.is_busy() or over(), 20.0)
			return true
		await tap("paw", 0.08)
		await pause_for(0.4)
	return true


## Over the keys of the piano or of the computer.
func _do_walk_on(what: Variant) -> bool:
	var at := Vector3.INF
	for l in PawPlaces._list:
		var n := l.node as Node3D
		if n and (n is LivingPiano) == (what == "piano") and (what == "piano" or Plan.room_at(n.global_position) == &"office"): at = n.global_transform * (l.box as AABB).get_center()
	if at == Vector3.INF or not await get_up(at): return false
	for i in 16: await _step(at + Vector3(r.randf_range(-0.3, 0.3), 0, r.randf_range(-0.1, 0.1)))
	return true
