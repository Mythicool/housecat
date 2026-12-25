class_name HouseMemory
extends Node
## The house remembers. What the cat has done today changes something tomorrow (keeper "social", part "memory"):
##   mug      a mug that the cat threw down     -> next morning one stands in the middle of the coffee table, in a blob of putty. Three swats, then it is loose
##   vase     a vase that the cat threw down    -> it (or the best one that is left) wears a scarf: one fall is free, then the scarf is off
##   drawer   a door or drawer that was opened  -> a child lock of tape. Teeth
##   counter  the cat stood on the kitchen counter for a while -> a folded card: NO. Pushed over the edge there comes a bigger one, a still bigger one, and then a small one that says "please"
## At most one of each. They come at half past six, as soon as nobody looks, and go the next morning.

const KEYS := ["mug", "vase", "drawer", "counter"]
const SIGNS := {"mug": ^"Putty", "vase": ^"Scarf", "drawer": ^"Tape"}      ## the node by which one sees that it still holds
const TABLE := Vector3(-1.24, 0.415, 1.20)           ## the middle of the coffee table
const LONG := 4.0                                    ## seconds on the counter that count
const NO := [30, 45, 60, 100]
const LINES := {
	"mug": ["PUTTY. Now TRY THAT.", "It STAYS. For EVER."],
	"vase": ["It was COLD. And now it is SOFT.", "It wears a SCARF. LAUGH if you WANT."],
	"drawer": ["For BABIES. And for CATS.", "TAPE. TAPE is the ANSWER."],
	"counter": ["It says NO. N. O.", "BIGGER. So that you can READ IT.", "Can you READ IT NOW?", "I am ASKING. NICELY."],
}
const TRY := ["Go on. TRY.", "Ha. PUSH. PUSH HARDER.", "SCIENCE. That is SCIENCE."]
const PUSHED := ["Can you not READ?", "It was BIG. It was SO BIG.", "WHY do I even WRITE.", "I said PLEASE."]

static var me: HouseMemory

var today := {}                  ## what has happened since the morning: key -> facts
var stands := {}                 ## what stands there today because of yesterday: key -> facts
var things := {}                 ## key -> the node that stands there
var level := 0                   ## of the card, 1 .. 4
var pushed := true               ## the last card went over the edge
var told := {}                   ## Robin has said their line today
var _wait: Array[String] = []    ## to be put up as soon as nobody looks
var _next := 0.0
var _up := 0.0


static func steps() -> Array:
	return [{"at": 714, "name": "Remembering yesterday", "run": func() -> void:
		if World.cat == null or World.props == null or Social.me == null: return
		HumanMind.add_scene(&"house_rule", _rule)
		HumanMind.add_scene(&"no_pushed", _no_pushed)
		Social.me.add_child(HouseMemory.new())}]


func _init() -> void:
	name = "HouseMemory"
	me = self


func _ready() -> void:
	Bus.prop_fell.connect(_on_fell)
	Bus.mischief.connect(_on_mischief)
	Bus.morning.connect(_on_morning)
	Social.keep("memory", self)


func _exit_tree() -> void:
	if me == self: me = null


# --- what happens today ---

func _on_fell(what: Node, _speed: float, by_cat: bool) -> void:
	var p := what as Prop
	if p == null or not by_cat: return
	if things.get("counter") == p: _card_fell(p)
	elif p.kind == &"mug" and _mine(p): today["mug"] = {"color": _color(p), "title": p.title}
	elif p.kind == &"vase" and _mine(p): today["vase"] = {"title": p.title}


## A thing that somebody sent flying for a joke is not remembered as Robin's own.
static func _mine(p: Prop) -> bool: return p.claimed_by == &"" and p.global_position.is_finite()


static func _color(p: Prop) -> String:
	var c: Variant = p.options.get("color")
	return (c as Color).to_html(false) if c is Color else "9fbdc7"


func _on_mischief(kind: StringName, what: Node, _points: int, _pos: Vector3) -> void:
	var l := what as Leaf
	if kind != &"opened" or l == null or things.get("drawer") == l: return
	var at := l.global_transform * Vector3.ZERO if l.amount < 0.02 else _home(l)
	today["drawer"] = {"name": String(l.name), "at": [at.x, at.y, at.z]}


## Where a leaf is when it is shut.
static func _home(l: Leaf) -> Vector3:
	var up := l.get_parent() as Node3D
	return up.global_transform * l.pose_at(0.0).origin if up and not l.top_level else l.pose_at(0.0).origin


func _physics_process(dt: float) -> void:
	_next -= dt
	if _next > 0.0 or World.state != &"playing" or World.cat == null: return
	_next = 0.5
	var c := World.cat as Cat
	var p := c.global_position
	if c.mode == Cat.Mode.GROUND and p.y > 0.86 and p.y < 1.0 and Plan.room_at(p) == &"kitchen":
		_up += 0.5
		if _up >= LONG and absf(c.speed) < 0.1: today["counter"] = {"at": [p.x, p.y, p.z], "yaw": c.yaw}
	if not _wait.is_empty(): _try_put()
	if not things.is_empty(): _watch(c)


# --- the next morning ---

func _on_morning(_day: int) -> void:
	clear()
	told.clear()
	stands = {}
	for k: String in KEYS: if today.has(k): stands[k] = today[k]
	if today.has("counter"):
		if pushed: level = mini(level + 1, 4)
		pushed = false
		stands["counter"]["level"] = level
	today = {}
	_up = 0.0
	_wait.assign(stands.keys())


## Everything of the last morning goes.
func clear() -> void:
	for k: String in things: _take_away(k)
	things.clear()
	_wait.clear()


func _take_away(k: String) -> void:
	var n: Variant = things[k]
	if not is_instance_valid(n): return
	match k:
		"mug": for c in (n as Node).get_children(): if c is Putty: (c as Putty).free_it(false)
		"vase": for c in (n as Node).get_children(): if c is VaseScarf: (c as VaseScarf).take_off(false)
		"drawer": for c in (n as Node).get_children(): if c is DrawerTape: (c as DrawerTape).rip(false)
		"counter": Secrets.away(n)


func _try_put() -> void:
	for k in _wait.duplicate():
		var d: Dictionary = stands[k]
		var n := _put(k, d)
		if n == null: continue
		_wait.erase(k)
		if n != self: things[k] = n


func _hidden(at: Vector3) -> bool:
	var r := World.human as Human
	if (World.cat as Cat).global_position.distance_to(at) < 0.5: return false
	return r == null or r.mind == null or r.mind.unseen(Vector3(at.x, 0.0, at.z)) and r.mind.unseen(at)


## null: not now, somebody looks. self: there is no such thing any more.
func _put(k: String, d: Dictionary) -> Node:
	match k:
		"mug":
			if not _hidden(TABLE): return null
			var at: Variant = free_top(TABLE, 0.07)
			if at == null: return null
			var old: Prop = null                 # it is the same mug, wherever it lies: moved and not copied
			for p in Props.all:
				if not is_instance_valid(p) or p.is_queued_for_deletion() or p.kind != &"mug" or p.is_broken or p.title != d.title or _color(p) != str(d.color): continue
				if old == null or p.global_position.distance_squared_to(TABLE) < old.global_position.distance_squared_to(TABLE): old = p
			if old:
				if old.carried or not old.rests() or old.claimed_by != &"" or not _hidden(old.global_position): return null
				Secrets.away(old)
			var m := Props.make(&"mug", Transform3D(Basis(Vector3.UP, 0.7), at), {"color": Color(str(d.color)), "title": d.title, "worth": 25})
			m.add_child(Putty.new())
			return m
		"vase":
			var best: Prop = null
			for p in Props.all:
				if not is_instance_valid(p) or p.kind != &"vase" or not p.rests() or p.look.box.size.y < 0.12: continue
				if best == null or (p.worth + (100 if p.title == d.title else 0)) > (best.worth + (100 if best.title == d.title else 0)): best = p
			if best == null: return self
			if not _hidden(best.global_position): return null
			if best.global_position.distance_to(best.home.origin) > 0.3 or best.global_basis.y.y < 0.9:
				best.global_transform = best.home
				best.linear_velocity = Vector3.ZERO
				best.angular_velocity = Vector3.ZERO
				best.start_again()
				best.reset_physics_interpolation()
				Props.follow_room(best)
			best.add_child(VaseScarf.new())
			return best
		"drawer":
			var l := _leaf(d)
			if l == null: return self
			if not _hidden(l.global_position) or l.amount > 0.02: return null
			l.add_child(DrawerTape.new())
			return l
		"counter":
			var p := Vector3(d.at[0], d.at[1], d.at[2])
			if not _hidden(p): return null
			return NoCard.stand(p, int(d.level))         # null: something stands there now, it comes later
	return self


static func _leaf(d: Dictionary) -> Leaf:
	var p := Vector3(d.at[0], d.at[1], d.at[2])
	for l: Node in World.stage.find_children(str(d.name), "AnimatableBody3D", true, false):
		if l is Leaf and _home(l).distance_to(p) < 0.12: return l
	return null


## A free place on a top, as near to a point as it can be. Vector3 or null.
static func free_top(near: Vector3, r: float, most := 0.36) -> Variant:
	var q := PhysicsShapeQueryParameters3D.new()
	var s := CylinderShape3D.new()
	s.radius = r
	s.height = 0.12
	q.shape = s
	q.collision_mask = World.SOLID | World.L_PROPS | World.L_CAT
	var space := World.stage.get_world_3d().direct_space_state
	for ring in 7:
		for k in (1 if ring == 0 else 8):
			var p := near + Vector3(ring * 0.06, 0, 0).rotated(Vector3.UP, TAU * k / 8.0)
			if ring * 0.06 > most: return null
			var h := World.ray(p + Vector3.UP * 0.25, p + Vector3.DOWN * 0.15, World.L_WORLD | World.L_FURNITURE)
			if h.is_empty() or absf((h.position as Vector3).y - near.y) > 0.03: continue
			q.transform.origin = (h.position as Vector3) + Vector3.UP * 0.075
			if space.intersect_shape(q, 1).is_empty(): return h.position
	return null


# --- Robin and the things ---

## Once a day for each of them: Robin sees the cat beside it and explains.
func _watch(c: Cat) -> void:
	var r := World.human as Human
	if r == null or r.mind == null or not r.mind.senses.seen or c.mode != Cat.Mode.GROUND: return
	for k: String in things:
		if told.has(k) or not is_instance_valid(things[k]): continue
		var n := things[k] as Node3D
		if n.global_position.distance_to(c.global_position) > 1.1 or r.global_position.distance_to(n.global_position) > 4.5 or not r.mind.cool(&"house_rule", 20.0): continue
		told[k] = true
		r.mind.want(&"house_rule", HumanMind.SMALL, n, 6.0)


static func _rule(s: MindScene) -> void:
	s.most = 12.0
	var n := s.thing()
	if n == null or me == null: return
	var k: Variant = me.things.find_key(n)
	if k == null: return
	await s.face(n.global_position)
	s.look(n)
	s.mood(&"happy")
	if s.human.held("r") == null and s.human.motion.posture == &"stand": s.play(&"point", 0.0, n.global_position)
	var l: Array = LINES[k]
	await Social.tell(s, l[clampi(me.level - 1, 0, 3)] if k == "counter" else l.pick_random(), &"happy")
	s.look(World.cat)
	await s.wait(1.2)
	if not s.over: s.human.stop_play()


## Asked by TwoHands: a mug that stands in putty needs no hand.
func smiles_at(p: Prop) -> bool:
	if not p.has_node(^"Putty"): return false
	var r := World.human as Human
	if r and r.mind and r.mind.cool(&"putty", 9.0) and (r.mind.scene == null or r.mind.scene.level < HumanMind.REACT):
		r.look(p)
		r.mood(&"happy")
		r.say(TRY.pick_random(), &"happy")
	return true


func _card_fell(p: Prop) -> void:
	things.erase("counter")
	pushed = true
	Bus.trick.emit(&"no", "No means yes", NO[clampi(level, 1, 4) - 1], p.global_position)
	Bus.moment.emit(0.4, p.global_position)
	var r := World.human as Human
	if r and r.mind and r.sees_point(p.global_position + Vector3.UP * 0.2): r.mind.want(&"no_pushed", HumanMind.REACT, p, 6.0)


static func _no_pushed(s: MindScene) -> void:
	s.most = 14.0
	var p := s.thing()
	if p == null or me == null: return
	if s.human.way: s.human.stop()
	s.mood(&"oh")
	s.look(p)
	s.tell(&"notice")
	await s.wait(1.4)                            # nobody says anything
	s.look(World.cat)
	await s.wait(0.6)
	await Social.tell(s, PUSHED[clampi(me.level - 1, 0, 3)], &"sigh")


# --- the saved life ---

func pack() -> Dictionary:
	var still := stands.duplicate(true)          # what the cat has got rid of does not come back with the saved life
	for k: String in SIGNS:
		if things.has(k) and (not is_instance_valid(things[k]) or not (things[k] as Node).has_node(SIGNS[k])): still.erase(k)
	return {"today": today, "stands": still, "level": level, "pushed": pushed, "told": told}


func unpack(d: Dictionary) -> void:
	clear()
	today = d.get("today", {})
	stands = d.get("stands", {})
	level = int(d.get("level", 0))
	pushed = bool(d.get("pushed", true))
	told = d.get("told", {})
	_up = 0.0
	for k: String in stands.keys(): if not k in KEYS: stands.erase(k)
	for k: String in stands: if k != "counter" or not pushed: _wait.append(k)
