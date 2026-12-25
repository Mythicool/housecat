class_name HumanFall
extends RefCounted
## Robin loses their balance: when it can happen, why, which kind, and what flies out of their hands. Human.slip(cause, push) is the door for others. The movement is in HumanMotionFalls, what Robin says to it in MindSlapstick.
##
## While Robin falls (holds() is true, at most 1.3 s) no order moves them, new orders wait. After a fall onto the seat Robin sits on the floor (motion.posture is "floor") until the next order: every order gets them up first.
## Reasons that Robin finds with their own feet: a puddle, soap, small things that roll, a cat without bones that comes sliding, a thing that hits them.
##   blamed    set it to false before slip() when the cat has nothing to do with it. It is true again afterwards
##   last      {cause, kind, dropped, pos, day_count, seen_by_cat} of the last one

signal down                      ## Robin sits on the floor
signal done                      ## the balance is back: they stand, or they sit and may get up

const PAUSE := 12.0              ## seconds between two slips
const ROLLS: Array[StringName] = [&"ball", &"bauble", &"pen", &"lip_balm", &"toy_mouse", &"coin", &"button", &"rubber_duck", &"bouncy_ball"]
const FRESH := 120.0             ## seconds: so long a puddle of the cat is really dangerous
const RISKS := [0.70, 0.25]      ## for a foot that comes down in a fresh and in an old one
const HARD := 5.0                ## metres per second: a thing that hits Robin this fast is noticed
const HIT_FEET := 2.5            ## and a cat that slides against the legs
## What stands on the strip of paper. %s: the thing in the hand
const WORDS := {
	&"sit": ["Robin sits down", "Floor meets Robin", "Both feet, no floor", "Robin takes a seat"],
	&"windmill": ["The human windmill", "Robin tries to fly"],
	&"skate": ["Robin on ice", "Figure skating, socks"]}
const WORDS_MUG := ["Coffee in orbit", "One small step for a mug"]
const WORDS_THING := ["Look, no hands", "%s in orbit"]

var human: Human
var blamed := true
var count := 0                   ## slips of this day
var last := {}
var forced: StringName = &""     ## for tests: this kind and no other
var lucky := false               ## for tests: no dice
var time := 0.0

var _on := false                 ## the body is out of control
var _t := 0.0
var _kind: StringName = &""
var _then_sit := false
var _v := Vector3.ZERO
var _v0 := 0.0
var _long := 1.0                 ## seconds that the place still moves
var _last_at := -1000.0
var _last_kind: StringName = &""
var _thrown := false
var _cause: StringName = &""
var _blame := true
var _idle := 0.0
var _said := {}                  ## words -> how often, so they take turns
var _puddles := {}               ## puddle -> [time when it was first seen here, made by the cat]
var _careful := {}               ## puddle -> true: Robin has seen it as a danger
var _hits: Area3D
var _flinch := -100.0


func _init(of: Human) -> void:
	human = of
	Bus.spilled.connect(_on_spill)
	Bus.day_started.connect(func(_d: int) -> void: count = 0)
	_hits = Area3D.new()
	_hits.name = "Hits"
	_hits.collision_layer = 0
	_hits.collision_mask = World.L_PROPS
	_hits.monitorable = false
	var c := CollisionShape3D.new()
	var s := CapsuleShape3D.new()
	s.radius = 0.32
	s.height = 1.72
	c.shape = s
	c.position.y = 0.95
	_hits.add_child(c)
	human.add_child(_hits)
	_hits.body_entered.connect(_on_hit)


## Out of control: nobody gives orders now.
func holds() -> bool: return _on


## Sits on the floor after a fall, or is about to.
func is_down() -> bool: return human.motion.posture == &"floor"


# =====================================================================  can it be, and which one

func can() -> bool:
	var m := human.motion
	if _on or time - _last_at < PAUSE or m.posture != &"stand" or m.poses.moving or m.face.asleep or human.hands.cat_on_arm or m.low.at.y > 0.4 or m.low.at.x > 0.8: return false
	if human.trip and human.trip.state in [HumanTrip.GRASP, HumanTrip.SWING]: return false
	if human.mind and human.mind.scene and human.mind.scene.id in MindEvents.ALL: return false
	return not _in_door(human.global_position)


## Inside of a door, or where its leaf would hit somebody who falls.
func _in_door(p: Vector3) -> bool:
	for name: StringName in Plan.OPENINGS:
		var o: Dictionary = Plan.OPENINGS[name]
		if not o.kind in ["arch", "door"]: continue
		var along := p.x if o.run == "x" else p.z
		var off := absf((p.z if o.run == "x" else p.x) - o.at)
		if off < (0.62 if o.kind == "door" else 0.35) and along > o.from - 0.2 and along < o.to + 0.2: return true
	return false


func _free(from: float, to: float, need: float) -> bool:
	if human.map == null: return true
	var ahead := -human.global_basis.z
	var s := from
	while s <= to + 0.001:
		var q := human.global_position + ahead * s
		if not human.map.can_stand(q) or human.map.room(q) < need or _in_door(q) and s > 0.0 and s < to - 0.3: return false
		s += 0.10
	return true


## How far the place goes on while Robin falls.
func _way(kind: StringName, v: float) -> float:
	match kind:
		&"skate": return 0.80
		&"sit": return clampf(v, 0.35, 1.2) * 0.34
	return clampf(v, 0.0, 1.0) * 0.16


func _choose(cause: StringName, v: float) -> Array:
	var wet := cause in [&"puddle", &"soap"]
	var far := _way(&"sit", v)
	var sits := _free(-0.40, far + 0.62, 0.20)                # legs ahead, back behind
	var list := []
	if sits: list.append([&"sit", 0.60 if wet else 0.65, false])
	if wet or cause in [&"rug", &"sled"]:
		if _free(0.0, 1.80, 0.20): list.append([&"skate", 0.18, true])
		if _free(0.0, 0.95, 0.20): list.append([&"skate", 0.22, false])
	if _free(0.0, 0.30, 0.19): list.append([&"windmill", 0.15 if wet else 0.42, false])
	if forced != &"": list = list.filter(func(e: Array) -> bool: return e[0] == forced)
	var other := list.filter(func(e: Array) -> bool: return e[0] != _last_kind)
	if not other.is_empty() and forced == &"": list = other
	if list.is_empty(): return []
	var all := 0.0
	for e: Array in list: all += e[1]
	var r := randf() * all
	for e: Array in list:
		r -= e[1]
		if r <= 0.0: return e
	return list[-1]


# =====================================================================  the fall

## False when it cannot be now. push: from where it came, metres per second.
func slip(cause: StringName, push := Vector3.ZERO) -> bool:
	_blame = blamed
	blamed = true
	if not can(): return false
	var v := maxf(human.speed, minf(push.length() * 0.35, 1.2))
	var e := _choose(cause, v)
	if e.is_empty(): return false
	if World.args.has("trace"): print("    slips on %s, %s at %s" % [cause, e[0], human.global_position.snappedf(0.01)])
	_kind = e[0]
	_then_sit = e[2]
	_last_kind = _kind
	_last_at = time
	_cause = cause
	count += 1
	_on = true
	_t = 0.0
	_thrown = false
	_v = -human.global_basis.z
	if _kind == &"windmill" and push.length() > 1.0:              # a hit from the side is felt
		_v = (_v + Vector3(push.x, 0.0, push.z).normalized() * 0.6).normalized()
	human.let_all_go()
	var m := human.motion
	m.falls.lead = randi() % 2
	match _kind:
		&"sit":
			_go(_way(_kind, v), 0.72)
			m.falls.sit_down()
		&"skate":
			_go(1.15 if _then_sit else 0.80, 1.15)
			m.falls.skate(0.95)
		&"windmill":
			_go(_way(_kind, v), 0.35)
			m.falls.windmill()
	m.face.mood = &"oh"
	Sfx.play(&"slip_whistle", human.global_position)
	Sfx.play(&"skid_tile" if cause in [&"puddle", &"soap"] else &"skid_wood", human.global_position, 2.0)
	return true


## The place glides this far and gets slower until it stands after so many seconds.
func _go(metres: float, seconds: float) -> void:
	_long = seconds
	_v0 = 2.0 * metres / seconds


## Called by Human 60 times a second, before the orders.
func tick(dt: float) -> void:
	time += dt
	if not _on:
		_wait_down(dt)
		return
	_t += dt
	var m := human.motion
	if _t < _long:
		var step := _v * _v0 * (1.0 - _t / _long) * dt
		var to := human.global_position + step
		if human.map == null or human.map.can_stand(to): human.global_position = to
		else: _long = 0.0
	if not _thrown and _t > 0.10: _throw()
	if _kind == &"skate" and _then_sit and _t > 0.66:
		_kind = &"sit"
		_then_sit = false
		_t = 0.02
		var left := clampf(_v0 * 0.18, 0.0, 0.30)
		_go(left, 0.60)
		m.falls.sit_down(true)
	if _kind == &"sit" and _t - dt < m.falls.hit_at and _t >= m.falls.hit_at: _bump()
	if m.falls.kind != &"" and _t < 4.0: return
	_on = false
	_idle = 0.0
	done.emit()


func _bump() -> void:
	var at := human.global_transform * Vector3(0.0, 0.05, HumanMotionFalls.BACK)
	var hit := World.ray(at + Vector3.UP * 0.1, at + Vector3.DOWN * 0.2)
	var surf := World.surface(hit.collider) if not hit.is_empty() else &"wood"
	Sfx.play(StringName("thud_" + surf), at, 9.0, 0.72)
	World.noise(at, 0.55, &"bump", human)
	if World.cam and World.cam.global_position.distance_to(at) < 5.0:
		var cat := World.cat as Cat
		if cat and cat.camera: cat.camera.kick(0.10)
	for p in Props.near(at, 1.1):                                  # small things on the floor make a hop
		if p.global_position.y < 0.25 and not p.freeze and not p.carried and p.mass < 1.0: p.apply_central_impulse(Vector3.UP * p.mass * randf_range(0.5, 1.1))
	down.emit()


## Everything out of the hands and up.
func _throw() -> void:
	_thrown = true
	var things := []
	var mug := false
	var name := ""
	for i in 2:
		var p := human.hands.held[i] as Prop
		if p == null: continue
		mug = mug or p.holds != ""
		name = p.title if p.title != "" else String(p.kind).replace("_", " ")
		var up := sqrt(2.0 * 9.81 * clampf(2.05 + randf() * 0.15 - p.global_position.y, 0.35, 1.3))
		var out := human.global_basis * Vector3(randf_range(-0.12, 0.12) + 0.25 * HumanMotionRig.SIDE[i], 0.0, -0.75) + _v * _v0 * 0.35
		human.hands.let_fall(i, Vector3(out.x, up, out.z))
		p.angular_velocity = human.global_basis * Vector3(-randf_range(6.0, 9.0), randf_range(-2.0, 2.0), randf_range(-3.0, 3.0))
		if _blame: p.touch(&"cat")
		things.append(p)
		if p.holds != "" and World.props: _pour_soon(p)
	human.rodeo.throw_cat(_v)
	if human.hands.broom: things.append(human.hands.throw_broom(Vector3.UP * 2.6 + _v * 0.6))
	var at := human.global_position
	last = {"cause": _cause, "kind": _kind, "dropped": things, "pos": at, "blame": _blame, "count": count}
	Sfx.play(&"gasp", human.motion.head_at(), 1.0)
	World.noise(at, 0.35, &"steps", human)
	Bus.human_slipped.emit(_cause, things, at)
	if _blame: Bus.trick.emit(&"slip", _words(mug, name, not things.is_empty()), 70, at + Vector3.UP * 0.9)
	Bus.moment.emit(0.8, at + Vector3.UP * 0.8)
	if human.mind: human.mind.want(&"pratfall", HumanMind.PRATFALL, last, 4.0)


## At the top the mug is upside down, and what is in it goes its own way.
func _pour_soon(p: Prop) -> void:
	var kind: Array = PropKinds.HOLDS.get(p.holds, [])
	if not kind.is_empty() and Spills.LIQUIDS.has(kind[0]):          # a long tongue of it leaves the mug on the way up
		var tone := (Spills.LIQUIDS[kind[0]][0] as Color).lerp(Color(0.62, 0.42, 0.24) if Spills.LIQUIDS[kind[0]][1] > 0.5 else Color.WHITE, 0.35)
		for k in 5:
			human.get_tree().create_timer(0.05 + 0.055 * k, false, true).timeout.connect(func() -> void:
				if is_instance_valid(p) and not p.is_broken and not p.carried: Grains.toss(&"splash", p.center() + p.global_basis.y * 0.05, p.linear_velocity * (1.12 - 0.07 * k), 11, 0.9, tone))
	human.get_tree().create_timer(0.24, false, true).timeout.connect(func() -> void:
		if not is_instance_valid(p) or p.is_broken or p.carried or p.holds == "": return
		human.get_tree().create_timer(0.30, false, true).timeout.connect(func() -> void: if is_instance_valid(p) and not p.is_broken and p.holds != "": World.props.pour(p)))


func _words(mug: bool, name: String, thing: bool) -> String:
	var list: Array = WORDS[_kind if not _then_sit else &"skate"]
	if mug: list = WORDS_MUG
	elif thing and randf() < 0.6: list = WORDS_THING
	var best: String = list[0]
	for w: String in list: if int(_said.get(w, 0)) < int(_said.get(best, 0)): best = w
	_said[best] = int(_said.get(best, 0)) + 1
	return best % name.capitalize() if best.contains("%s") else best


## Nobody told Robin to get up: they do it by themselves.
func _wait_down(dt: float) -> void:
	if not is_down() or human.busy(): return
	_idle += dt
	if human.mind == null and _idle > 2.0 or _idle > 12.0:
		_idle = 0.0
		human.stand()


# =====================================================================  the reasons

func _on_spill(_kind_of: StringName, pos: Vector3, _liters: float, by_cat: bool) -> void:
	if _puddles.size() > 30: _puddles.clear()
	human.get_tree().create_timer(0.1).timeout.connect(func() -> void:
		var m := _mess(pos, 0.6)
		if m: _puddles[m.get_instance_id()] = [time, by_cat or _puddles.get(m.get_instance_id(), [0.0, false])[1]]
		if m: _careful.erase(m.get_instance_id()))


func _mess(p: Vector3, reach: float) -> Puddle:
	for n: Node in human.get_tree().get_nodes_in_group(&"mess"):
		if n is Puddle and not n.is_queued_for_deletion() and (n as Puddle).global_position.distance_to(p) < reach: return n
	return null


## The puddles near the way that Robin has seen as a danger: they walk round them. For HumanTrip.
func danger() -> Array:
	var all := []
	for n: Node in human.get_tree().get_nodes_in_group(&"mess"):
		if n is Puddle and is_careful(n) and human.global_position.distance_to(n.global_position) > 0.45: all.append([n.global_position, 0.30])
	return all


## Has Robin seen this puddle? They look at big ones when their eyes are free, never at small ones, and with full hands or in a hurry they see nothing at all.
func is_careful(n: Puddle) -> bool:
	if n.is_queued_for_deletion() or human.style == &"chase" or human.is_blind(): return false
	var id := n.get_instance_id()
	if not _careful.has(id):
		if n.liters < 0.12 or human.hands.holds(0) or human.hands.holds(1) or human.global_position.distance_to(n.global_position) > 4.0 or not human.sees_point(n.global_position + Vector3.UP * 0.05, 4.0): return false
		_careful[id] = randf() < 0.45 and not lucky
	return _careful[id]


## A foot comes down at this place while Robin walks.
func on_foot(at: Vector3) -> void:
	if _on or human.way == null and not human.is_blind(): return
	if human.speed < 0.30 or human.style == &"tiptoe" or not can(): return
	var ahead := -human.global_basis.z
	for n: Node in human.get_tree().get_nodes_in_group(&"mess"):
		if not n is Puddle or n.is_queued_for_deletion() or n.global_position.distance_squared_to(at) > 2.0: continue
		var wet := false
		for part: float in [0.0, 0.10, 0.18]: wet = wet or (n as Puddle).covers(Vector3(at.x + ahead.x * part, n.global_position.y, at.z + ahead.z * part))         # heel, middle, ball of the foot
		if not wet or is_careful(n): continue
		var known: Array = _puddles.get(n.get_instance_id(), [-1000.0, false])
		var fresh: bool = known[1] and time - float(known[0]) < FRESH
		if not lucky and randf() > RISKS[0 if fresh else 1] * (1.35 if human.style in [&"hurry", &"chase"] or human.is_blind() else 1.0): continue
		blamed = known[1]
		if slip(&"puddle"):
			_careful[n.get_instance_id()] = true
			last_puddle = weakref(n)
			return
	for p in Props.near(Vector3(at.x, 0.05, at.z) + ahead * 0.07, 0.22):
		if p.global_position.y > 0.12 or p.carried or not (p.kind == &"soap" or p.kind in ROLLS or p.has_meta(&"slips")): continue          # slips: a photocopy of a cat
		if p.who != &"cat" and not lucky: continue              # what lies there since ever, Robin knows
		var off := p.global_position - at
		if absf(off.dot(ahead) - 0.07) > 0.15 + p.look.box.size.x * 0.5 or absf(off.dot(human.global_basis.x)) > 0.055 + p.look.box.size.x * 0.5: continue
		blamed = p.who == &"cat"
		if not slip(&"soap" if p.kind == &"soap" else &"paper" if p.kind == &"paper" else &"ball", Vector3.ZERO): continue
		p.shove(p.global_position, (-human.global_basis.z * 3.2 + Vector3.UP * 0.7) * p.mass, p.who)
		return


var last_puddle: WeakRef


## A cat that slides, and a cat that flies.
func watch() -> void:
	var cat := World.cat as Cat
	if cat == null or _on or cat.mode in [Cat.Mode.CARRIED, Cat.Mode.RIDE, Cat.Mode.CLIMB]: return
	var v := cat.velocity
	if v.length_squared() < HIT_FEET * HIT_FEET: return
	var off := cat.global_position - human.global_position
	if off.y > 1.7 or off.y < -0.2: return
	var flat := Vector3(off.x, 0.0, off.z)
	if flat.length() > 0.50 or flat.dot(v) > 0.0: return
	var slides: bool = cat.mode == Cat.Mode.FLOP or cat.get(&"sliding") == true or cat.pose == &"slide" or cat.skid > 0.6 and v.length() > 3.0
	var flies: bool = cat.mode in [Cat.Mode.FALL, Cat.Mode.LEAP] and v.length() > 4.6 and cat.stunt.by != &""
	if (slides or flies) and flat.length() < 0.42: slip(&"cat", v)


func _on_hit(body: Node) -> void:
	var p := body as Prop
	if p == null or p.carried or _on or time - _flinch < 3.0 or p.who == &"human" or time < 1.0: return
	var v := p._v if p._v.length() > p.linear_velocity.length() else p.linear_velocity
	var away := v.dot(p.global_position - human.global_position) > 0.0               # the news comes when it has already bounced off, and slower
	var hard := v.length() * (1.65 if away else 1.0)
	if hard < HARD or human.motion.face.asleep: return
	_flinch = time
	Sfx.play(&"gasp", human.motion.head_at(), -2.0)
	if human.motion.posture == &"stand" and hard > 9.0 and p.mass > 0.15 and slip(&"thing", v): return
	if human.mind: human.mind.want(&"flinch", HumanMind.STERN, {"what": p, "pos": p.global_position}, 1.5)
