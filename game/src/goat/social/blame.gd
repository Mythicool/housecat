class_name Blame
extends Node
## It was the robot. Something that was stolen, thrown down or broken lies on the robot vacuum or in its way, and Robin has not seen how it got there: then the robot gets the talking-to and has to go to its corner.
## Nothing of it falls on the cat, but Robin must not have seen the cat do it.
##   Blame.me.takes(f)   asked by MindActs when Robin finds something (a finding of MindSenses): is there somebody else to blame?      witnessed   things that Robin saw the cat put there

const NEAR := 0.75               ## metres between the robot and what it is blamed for
const REST := 45.0
const FIRST := ["Did YOU do that? YOU?", "WHAT is that. ROBOT.", "NO. NO! BAD ROBOT."]
const AGAIN := ["AGAIN?", "AGAIN. It is ALWAYS YOU.", "EVERY DAY. EVERY single DAY."]
const TALK := ["We have TALKED about THIS.", "The CAT never does THAT.", "LOOK at me when I TALK to you.", "I am not ANGRY. I am DISAPPOINTED."]
const CORNER := ["Go to your CORNER.", "CORNER. NOW.", "And NO socks TODAY."]

static var me: Blame

var talks := 0                   ## in this life
var witnessed := {}              ## id of a thing -> time
var rest_until := -1.0
var _held: RobotVac              ## stands still while Robin talks to it
var _next := 0.0
var _rode := {}                  ## id -> seconds on the robot


static func steps() -> Array:
	return [
		{"at": 716, "name": "Looking for somebody to blame", "run": func() -> void:
			if World.cat == null or World.props == null or Social.me == null: return
			HumanMind.add_scene(&"blame_robot", _scene)
			Social.me.add_child(Blame.new())},
		{"at": 792, "name": "Robin suspects the robot", "run": func() -> void:
			var robin := World.human as Human
			if me and robin and robin.mind: robin.mind.blames = me.takes}]


func _init() -> void:
	name = "Blame"
	me = self


func _ready() -> void:
	Social.keep("blame", self)
	Bus.cat_did.connect(_on_cat_did)
	var paw := World.cat.get_node_or_null(^"Paw") as CatPaw
	if paw:
		paw.swatted.connect(func(p: Node, _at: Vector3) -> void: _on_cat_did(&"drop", p))
		paw.pushing.connect(func(p: Node, _seconds: float) -> void: _on_cat_did(&"drop", p))
	Bus.spells_end.connect(func(_why: StringName) -> void: _let_go())


func _exit_tree() -> void:
	_let_go()
	if me == self: me = null


func pack() -> Dictionary: return {"talks": talks}


func unpack(d: Dictionary) -> void:
	talks = int(d.get("talks", 0))
	witnessed.clear()
	_let_go()


## Robin sees the cat put something down on the robot: that one counts as seen.
func _on_cat_did(verb: StringName, what: Node) -> void:
	var r := World.human as Human
	if verb != &"drop" or what == null or r == null or r.mind == null or not r.mind.senses.seen: return
	witnessed[what.get_instance_id()] = Props.now()


func _robot() -> RobotVac:
	var v := RobotVac.now
	return v if v and is_instance_valid(v) and v.state != RobotVac.RAGE else null


## Nobody else but the robot can have been it.
func _free() -> bool:
	var r := World.human as Human
	return Props.now() > rest_until and r and r.mind and not r.motion.face.asleep and not r.hands.cat_on_arm and not (r.mind.scene and r.mind.scene.id == &"blame_robot")


func takes(f: Dictionary) -> bool:
	var v := _robot()
	if v == null or not _free(): return false
	if not f.kind in [&"fell", &"broke", &"spilled", &"robot_sock"]: return false
	var at: Vector3 = f.pos
	if f.kind != &"robot_sock" and Vector2(at.x - v.global_position.x, at.z - v.global_position.z).length() > NEAR or absf(at.y - v.global_position.y) > 0.5: return false
	var what: Variant = f.what
	if is_instance_valid(what) and witnessed.has((what as Node).get_instance_id()): return false
	(World.human as Human).mind.want(&"blame_robot", HumanMind.STERN, f, 6.0)
	return true


func _physics_process(dt: float) -> void:
	if _held and (_talking() == null or not is_instance_valid(_held)): _let_go()
	_next -= dt
	if _next > 0.0 or World.state != &"playing": return
	_next = 0.4
	var v := _robot()
	if v == null: return
	# what drives about on its back
	var rides := cargo(v)
	for p in rides: _rode[p.get_instance_id()] = float(_rode.get(p.get_instance_id(), 0.0)) + 0.4
	if rides.is_empty():
		_rode.clear()
		return
	var r := World.human as Human
	if r == null or not _free() or not r.sees(v, 6.0): return
	for p in rides:
		if p.who != &"cat" and p.home.origin.distance_to(p.global_position) < 0.6 or p.get_meta(&"blamed", -1.0) == p.who_time: continue        # each deed once
		if p.who == &"cat" and r.mind.senses.seen and Props.now() - p.who_time < 1.0 or p.is_toy and p.kind != &"sock": witnessed[p.get_instance_id()] = Props.now()
		if witnessed.has(p.get_instance_id()) or float(_rode[p.get_instance_id()]) < 0.8: continue
		r.mind.want(&"blame_robot", HumanMind.REACT, p, 4.0)
		return


## The loose things that lie on the robot.
static func cargo(v: RobotVac) -> Array[Prop]:
	var list: Array[Prop] = []
	for p in Props.near(v.global_position + Vector3.UP * 0.12, 0.26):
		var at := v.global_transform.affine_inverse() * p.center()
		if not p.carried and not p.is_broken and at.y > RobotVac.HIGH - 0.01 and Vector2(at.x, at.z).length() < RobotVac.RADIUS + 0.03: list.append(p)
	return list


func _talking() -> MindScene:
	var r := World.human as Human
	return r.mind.scene if r and r.mind and r.mind.scene and r.mind.scene.id == &"blame_robot" else null


func _hold(v: RobotVac) -> void:
	_held = v
	v.set_physics_process(false)


func _let_go() -> void:
	if is_instance_valid(_held): _held.set_physics_process(true)
	_held = null


static func _scene(s: MindScene) -> void: if me: await me._play(s)


func _play(s: MindScene) -> void:
	s.most = 34.0
	var v := _robot()
	var r := s.human
	if v == null: return
	var thing := s.thing()
	var at: Vector3 = s.about.pos if s.about is Dictionary else thing.global_position if thing else v.global_position
	if r.way or r.trip: r.stop()
	s.mood(&"oh")
	s.tell(&"notice")
	s.look(thing if thing else at)
	await s.wait(0.9)
	s.look(v)                                    # aha
	await s.wait(0.7)
	if s.over: return
	if v.is_stuck():
		await s.near(v.global_position, 0.55)
		if s.over: return
		v.help()
	else: await s.near(v.global_position, 0.9)
	if s.over or not is_instance_valid(v) or v.state == RobotVac.RAGE: return
	_hold(v)
	await s.face(v.global_position)
	if s.over: return
	if r.motion.posture == &"stand": r.crouch(20.0, 0.30)
	s.play(&"point", 0.0, v.global_position + Vector3.UP * 0.1)
	s.mood(&"angry")
	Sfx.play(&"robot_beep", v.global_position, -3.0, 0.8)
	await Social.tell(s, FIRST.pick_random() if talks == 0 else AGAIN[mini(talks - 1, 2)], &"scold")
	if s.over: return
	s.look(thing if is_instance_valid(thing) else at)
	await s.wait(0.6)
	s.look(v)
	Sfx.play(&"robot_sad", v.global_position, 0.0)
	await Social.tell(s, TALK[talks % TALK.size()], &"scold")
	if s.over: return
	talks += 1
	if is_instance_valid(thing) and thing is Prop: thing.set_meta(&"blamed", (thing as Prop).who_time)
	rest_until = Props.now() + REST
	Bus.trick.emit(&"blame", "It was like that", 40, v.global_position)
	Bus.moment.emit(0.3, v.global_position)
	Bus.human_reacted.emit(&"scold_robot", v)
	Sfx.play(&"robot_beep", v.global_position, -3.0, 0.7)
	await s.wait(0.7)
	Social.tell(s, CORNER[talks % CORNER.size()], &"scold", false)
	await s.wait(1.1)
	_let_go()
	if s.over: return
	if v.state != RobotVac.DOCK:
		v.go_home()
		if v.state == RobotVac.DRIVE: v._ashamed = 6.0
	await s.wait(1.6)
	if s.over: return
	r.stop_play()
	r.crouch(0.0, 0.0)
	if s.mind.senses.near_cat(4.0):              # and this one here has never done anything
		s.look(World.cat)
		s.mood(&"happy")
		await Social.tell(s, "GOOD %s. YOU would NEVER." % s.mind.cat_name.to_upper(), &"baby_talk")
		s.mind.gain(0.03)
