class_name MindSenses
extends RefCounted
## The senses of Robin: what they see (the cat, things that went wrong), what they hear through how many doors, and what they find later. HumanMind calls look() five times a second.
## A finding is something that has to be put right: {kind, what, pos, points, time, seen, tries}. It is not known before Robin has seen it.

## Mischief that leaves something behind. The number says what is done first.
const TRACES := {&"flood": 9, &"tap_on": 8, &"tree_down": 7, &"broke": 6, &"spilled": 5, &"record_hangs": 5, &"tv_on": 4, &"curtain_down": 3, &"paper_all": 3, &"robot_sock": 3, &"opened": 2, &"record_on": 2, &"letter_sent": 2, &"fell": 1}
const DEAF := {&"steps": true, &"sniff": true}

var mind: HumanMind
var human: Human
var seen := false                ## Robin sees the cat now
var seen_for := 0.0              ## seconds without a break
var unseen_for := 60.0
var findings: Array[Dictionary] = []
var noises := 0                  ## heard in the last half minute, counts slowly down
var _best := {}                  ## the loudest noise since the last look
var _next := 0
var _links := []                 ## [room, room, door or null]


func _init(of: HumanMind) -> void:
	mind = of
	human = of.human
	Bus.noise.connect(_hear)
	Bus.mischief.connect(_mischief)
	Bus.cute.connect(_cute)
	Bus.cat_meowed.connect(func(kind: StringName, pos: Vector3) -> void: mind.on_meow(kind, pos, loudness(pos, 0.45)))


func cat() -> Cat: return World.cat as Cat


## Is the cat this near?
func near_cat(metres: float) -> bool: return cat() != null and cat().global_position.distance_to(human.global_position) < metres


func look(dt: float) -> void:
	var c := cat()
	seen = c != null and human.sees(c)
	if seen:
		seen_for += dt
		if unseen_for > 0.0 and seen_for > 0.3:
			mind.on_cat_seen(unseen_for)
			unseen_for = 0.0
	else:
		seen_for = 0.0
		unseen_for += dt
	noises = maxi(noises - 1, 0) if randf() < dt / 6.0 else noises
	_look_at_findings()
	mind.acts.watch(dt)
	if not _best.is_empty():
		var b := _best
		_best = {}
		mind.on_noise(b.pos, b.loud, b.kind, b.source if is_instance_valid(b.source) else null)


# --- to see ---

func _look_at_findings() -> void:
	for k in range(findings.size() - 1, -1, -1):
		if done(findings[k]): findings.remove_at(k)
	if findings.is_empty() or human.motion.face.asleep: return
	for i in mini(3, findings.size()):
		_next = (_next + 1) % findings.size()
		var f := findings[_next]
		f.pos = place(f)
		if f.seen or not human.sees_point(f.pos + Vector3.UP * 0.06, 7.0): continue
		f.seen = true
		mind.on_found(f)
		return


## Robin looks right at this place: whatever is wrong there is known now.
func notice(at: Vector3, reach: float) -> void:
	for f in findings:
		if not f.seen and f.pos.distance_to(at) < reach and Plan.room_at(f.pos) == Plan.room_at(human.global_position):
			f.seen = true
			mind.on_found(f)
			return


## Where it is now.
func place(f: Dictionary) -> Vector3:
	if is_instance_valid(f.what) and f.what is Prop and f.kind == &"fell": return (f.what as Prop).center()
	return f.pos


## Has it been put right, by anybody?
func done(f: Dictionary) -> bool:
	if f.tries > 2: return true
	var w: Variant = f.what
	match f.kind:
		&"fell":
			if not is_instance_valid(w): return true
			var p := w as Prop
			return p == null or p.is_broken or p.carried and human.hands.side_of(p) < 0 or p.global_position.distance_to(p.home.origin) < 0.25 or p.is_toy and p.kind != &"sock"
		&"broke": return mess_at(f.pos, 1.5) == null and PropShards.near(f.pos, 1.5).is_empty() and mind.time - f.time > 3.0
		&"spilled": return mess_at(f.pos, 1.0) == null and mind.time - f.time > 3.0
		&"tree_down": return FirTree.now == null or not FirTree.now.is_down() and FirTree.now.state != FirTree.RAISE
		&"tap_on", &"flood": return not is_instance_valid(w) or not (w as RunningTap).is_on and (f.kind == &"tap_on" or mess_at(f.pos, 1.4) == null)
		&"tv_on": return Television.now == null or not Television.now.is_on
		&"record_on", &"record_hangs": return RecordPlayer.now == null or not RecordPlayer.now.is_on
		&"curtain_down": return not is_instance_valid(w) or not (w as Curtain).is_down()
		&"paper_all": return PaperRoll.now == null or PaperRoll.now.left > 0.0
		&"robot_sock": return RobotVac.now == null or not RobotVac.now.is_stuck()
		&"opened": return not is_instance_valid(w) or (w as Leaf).amount < 0.1
		&"letter_sent": return TypingCat.now == null or mind.time - f.time > 240.0
	return mind.time - f.time > 200.0


## The nearest puddle or heap around a point.
func mess_at(p: Vector3, reach: float) -> Node3D:
	var best: Node3D = null
	for n: Node in human.get_tree().get_nodes_in_group(&"mess"):
		if not n is Node3D or n.is_queued_for_deletion(): continue
		var far := (n as Node3D).global_position.distance_to(p)
		if far < reach:
			reach = far
			best = n
	return best


## The most important thing that Robin knows of and can do now.
func next_finding() -> Dictionary:
	var best := {}
	var top := -INF
	for f in findings:
		if not f.seen or mind.time < f.get("later", 0.0): continue
		var score: float = float(TRACES.get(f.kind, 0)) - human.global_position.distance_to(f.pos) * 0.12 - f.tries * 2.0
		if score > top:
			top = score
			best = f
	return best


func add(kind: StringName, what: Node, points: int, pos: Vector3, known: bool) -> Dictionary:
	for f in findings:
		if f.kind == kind and (f.what == what and what != null or f.pos.distance_to(pos) < 0.8 and kind in [&"broke", &"spilled"]):
			f.seen = f.seen or known
			f.points = maxi(f.points, points)
			return f
	var n := {"kind": kind, "what": what, "pos": pos, "points": points, "time": mind.time, "seen": known, "tries": 0, "later": 0.0}
	findings.append(n)
	if findings.size() > 24: findings.pop_front()
	return n


func _mischief(kind: StringName, what: Node, points: int, pos: Vector3) -> void:
	if what == null and kind == &"spilled": pass
	var known: bool = not human.motion.face.asleep and (seen or human.sees_point(pos + Vector3.UP * 0.05, 8.0))
	if TRACES.has(kind): add(kind, what, points, pos, known)
	mind.on_mischief(kind, what, points, pos, known, known and (seen or human.sees(cat())))


func _cute(kind: StringName, pos: Vector3, amount: float) -> void:
	mind.on_cute(kind, pos, amount, seen or near_cat(1.5) and not human.motion.face.asleep)


# --- to hear ---

func _hear(pos: Vector3, loud: float, kind: StringName, source: Node) -> void:
	if source == human or DEAF.has(kind) or loud < 0.1 or kind == &"meow": return
	if kind == &"door" and human.trip != null and pos.distance_to(human.global_position) < 2.4: return
	if source is Leaf and pos.distance_to(human.global_position) < 1.3 and human.busy(): return
	if source and human.hands.side_of(source) >= 0: return
	var l := loudness(pos, loud)
	if l < 0.05 or l <= _best.get("loud", 0.0): return
	_best = {"pos": pos, "loud": l, "kind": kind, "source": source}


## How loud a noise is at the ears of Robin: less with the distance, much less through a wall, a little less through every open door.
func loudness(pos: Vector3, loud: float) -> float:
	var far := pos.distance_to(human.motion.head_at())
	var l := loud / (1.0 + far * far / 40.0) * _through(Plan.room_at(pos), Plan.room_at(human.global_position))
	if human.motion.face.asleep: l *= 0.75
	if mind.activity == &"call" or mind.activity == &"shower": l *= 0.6
	if human.has_meta(&"covered"): l *= 0.08                 # water in both ears. Not even the flush beside them
	return l


## 1 in the same room, 0.35 behind walls. In between: the best way through the doors.
func _through(from: StringName, to: StringName) -> float:
	if from == to: return 1.0
	if _links.is_empty(): _learn_links()
	var best := {from: 1.0}
	for round_ in 4:
		for l: Array in _links:
			var pass_ := 0.85 if l[2] == null else lerpf(0.40, 0.80, clampf((l[2] as Door).angle, 0.0, 1.0))
			for k in 2:
				var a: StringName = l[k]
				var b: StringName = l[1 - k]
				if best.has(a) and best[a] * pass_ > best.get(b, 0.0): best[b] = best[a] * pass_
	return maxf(best.get(to, 0.0), 0.30)


func _learn_links() -> void:
	_links.append([&"hall", &"entry", null])
	for name: StringName in Plan.OPENINGS:
		var o: Dictionary = Plan.OPENINGS[name]
		if not o.kind in ["arch", "door"]: continue
		var mid: float = (o.from + o.to) * 0.5
		var p := Vector3(mid, 0, o.at) if o.run == "x" else Vector3(o.at, 0, mid)
		var n := Vector3(0, 0, 0.3) if o.run == "x" else Vector3(0.3, 0, 0)
		_links.append([Plan.room_at(p - n), Plan.room_at(p + n), human.door(o)])
