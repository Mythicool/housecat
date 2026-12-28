class_name TwoHands
extends Node
## The cat pushes something slowly to an edge and Robin stands near: a hand goes below the edge and catches it. And the next one, with the other hand. For the third one there is no hand.
##   TwoHands.me.takes(p)     asked by MindActs before the stare: does Robin come to catch this one?
##   state for tests and others: caught, missed, slipped, given, on
## Nothing here is magic: the hand is a real place that moves at the speed of a hand, and a thing is caught only when it falls through this place, not too fast and not too heavy.

const NEAR := 3.0                ## metres to Robin
const EDGE := 0.62               ## metres from the thing to the edge, along the push
const HAND_SPEED := 1.7          ## metres per second
const PALM := 0.10               ## so near to the palm has the falling thing to come
const FASTEST := 3.0             ## it falls faster than that: too late
const ASIDE := 0.75              ## it flies away over the hand faster than that: a hard swat
const HEAVY := 0.8
const REST := 40.0               ## seconds until Robin tries it again
const OUT := 0.10                ## where the hand waits: so far outside of the edge
const BELOW := 0.075             ## and so far below the top
const APART := 0.25              ## from the middle of the body to a hand that holds something up
const SLIP := 0.12               ## how often a caught thing slips out again

const SEE := ["I can SEE what you are doing.", "Oh NO. Not THIS time.", "I am STANDING right HERE."]
const FIRST := ["GOT IT.", "Ha! GOT IT.", "And... GOT IT."]
const SECOND := ["ALSO GOT IT.", "And THIS ONE. Ha!", "TWO. That is TWO."]
const FULL := ["I have TWO HANDS.", "NO. No no. I have TWO HANDS.", "TWO HANDS. I only have TWO."]
const SPARED := ["Oh. THANK YOU?", "Oh. That is... NICE?", "You CAN be GOOD."]
const GONE := ["Of COURSE.", "I ALMOST had it.", "And that was THREE."]
const MISSED := ["Oh. MISSED IT.", "Too... FAST.", "I NEARLY had that."]
const OOPS := ["NO NO NO NO!", "Oh. That was ME.", "SLIPPERY."]
const PUTS := ["And they STAY THERE.", "NOBODY TOUCHES these.", "There. ALL IS WELL."]

static var me: TwoHands

var on := false                  ## the scene plays
var caught := 0                  ## of this encounter
var missed := 0
var slipped := 0
var given := {}                  ## tricks of this encounter
var luck := SLIP                 ## how likely a slip is, for the tests
var rest_until := -1.0
var from_cat: Array[Prop] = []   ## what this encounter was about

var _s: MindScene
var _aim: Array[Node3D] = []     ## where a hand is
var _out: Array[bool] = [false, false]           ## this hand waits for something
var _p: Prop                     ## the thing in danger
var _high := 0.0                 ## where its underside was on the table
var _edge := Vector3.ZERO        ## the point of the edge that it will cross
var _dir := Vector3.FORWARD
var _pushed := -9.0              ## time of the last push
var _since := 0.0                ## seconds of this push
var _new: Prop                   ## another thing that is pushed
var _was := Vector3.ZERO
var _ready_for := 0.0            ## seconds that the hand is out
var _got := -1                   ## the hand that has caught it
var _asked: Prop
var _asked_at := -9.0
var _answer := false
var _paw: CatPaw


static func steps() -> Array:
	return [{"at": 712, "name": "Teaching Robin to catch", "run": func() -> void:
		if World.cat == null or World.props == null or Social.me == null: return
		HumanMind.add_scene(&"two_hands", _scene)
		Social.me.add_child(TwoHands.new())},
		{"at": 791, "name": "Robin wakes their hands", "run": func() -> void:
			var robin := World.human as Human
			if me and robin and robin.mind: robin.mind.takes_push = me.takes}]


func _init() -> void:
	name = "TwoHands"
	me = self


func _ready() -> void:
	set_physics_process(false)
	process_physics_priority = -5                # after the mind, before Human and its hands
	for i in 2:
		var n := Node3D.new()
		n.name = "Catch%d" % i
		add_child(n)
		_aim.append(n)
	_paw = World.cat.get_node_or_null(^"Paw") as CatPaw
	if _paw: _paw.pushing.connect(_on_push)


func _exit_tree() -> void:
	if me == self: me = null


static func _scene(s: MindScene) -> void: if me: await me._play(s)


# --- does it begin? ---

func takes(p: Prop) -> bool:
	# Staff help the cat push instead of protecting the mugs.
	if is_instance_valid(HouseStaff.now) and HouseStaff.now.left > 0.0: return false
	if HouseMemory.me and HouseMemory.me.smiles_at(p): return true
	if on: return true                           # this scene looks after it
	var now := Props.now()
	if p == _asked and now - _asked_at < 0.25: return _answer
	_asked = p
	_asked_at = now
	_answer = _may(p)
	if _answer:
		_p = p
		(World.human as Human).mind.want(&"two_hands", HumanMind.STARE, p, 1.5)
	return _answer


func _may(p: Prop) -> bool:
	var r := World.human as Human
	if Props.now() < rest_until or not _good(p) or p.global_position.distance_to(r.global_position) > NEAR + p.global_position.y: return false
	if r.hands.cat_on_arm or r.hands.broom or r.fall.is_down() or r.is_blind() or r.motion.posture == &"lie" or r.hands.holds(0) and r.hands.holds(1): return false
	if Plan.room_at(p.global_position) != Plan.room_at(r.global_position) and Vector2(p.global_position.x - r.global_position.x, p.global_position.z - r.global_position.z).length() > 1.6: return false
	var yes := find_edge(p, _way_of_push(p))
	if not yes and World.args.has("trace"): print("    two hands: no edge from %s along %s" % [p.center().snappedf(0.01), _way_of_push(p).snappedf(0.01)])
	return yes


static func _good(p: Prop) -> bool:
	return p.mass <= HEAVY and p.look.box.get_longest_axis_size() < 0.42 and p.global_position.y > 0.30


func _way_of_push(p: Prop) -> Vector3:
	var d := _paw._dir if _paw and _paw.mode != CatPaw.NONE else p.center() - World.cat.global_position
	d.y = 0.0
	return d.normalized()


## Where does the thing go down when it goes on like this? False: nowhere near.
func find_edge(p: Prop, way: Vector3) -> bool:
	if way.length() < 0.5: return false
	var c := p.center()
	c.y = p.global_position.y + 0.04
	var skip: Array[RID] = [p.get_rid()]
	for i in range(1, 32):
		var far := i * 0.02
		if far > EDGE: return false
		var q := c + way * far
		if not World.ray(c, q + way * 0.10, World.L_WORLD | World.L_FURNITURE, skip).is_empty(): return false          # a wall
		if not World.ray(q, q + Vector3.DOWN * 0.26, World.L_WORLD | World.L_FURNITURE, skip).is_empty(): continue
		_edge = Vector3(q.x, p.global_position.y, q.z) - way * 0.01
		_dir = way
		_high = p.global_position.y
		return true
	return false


func _on_push(what: Node, seconds: float) -> void:
	if not on or not what is Prop: return
	var p := what as Prop
	if p != _p:
		if seconds > 0.30 and _good(p) and not p in from_cat and find_edge_of(p): _new = p
		return
	_pushed = Props.now()
	_since = seconds
	if not is_falling() and Engine.get_physics_frames() % 6 == 0: find_edge(p, _way_of_push(p))


## Looks for an edge without forgetting the present one.
func find_edge_of(p: Prop) -> bool:
	var before := [_edge, _dir, _high]
	var yes := find_edge(p, _way_of_push(p))
	_edge = before[0]
	_dir = before[1]
	_high = before[2]
	return yes


## Seconds since the paw was on it.
func quiet() -> float: return Props.now() - _pushed


func is_gone() -> bool: return not is_instance_valid(_p) or _p.is_broken or _p.is_queued_for_deletion()


## It has left the table.
func is_falling() -> bool: return is_gone() or _p.global_position.y < _high - 0.03 and (_p.center() - _edge).dot(_dir) > -0.03 or _p.linear_velocity.y < -0.45


func has_fallen() -> bool: return is_gone() or not _p.carried and _p.global_position.y < _high - 0.22


# --- the hands, every tick ---

func _physics_process(dt: float) -> void:
	if _s == null or _s.over or World.human == null:
		_end()
		return
	if is_gone() or _got >= 0: return
	var r := _s.human
	for i in 2:
		if not _out[i]: continue
		_ready_for += dt
		var c := _p.center()
		var goal := _edge + _dir * OUT + Vector3.DOWN * BELOW
		if r.hands.held[i]: goal = _edge + _dir * 0.16 + Vector3.UP * 0.05                 # with something in it: it can only wish
		elif is_falling():
			var soon := c + _p.linear_velocity * 0.05
			goal = Vector3(soon.x, minf(soon.y - _p.look.box.size.y * 0.35, _high - 0.05), soon.z)
		_aim[i].global_position = _aim[i].global_position.move_toward(goal, HAND_SPEED * dt)
	if _out[0] or _out[1]: _try()
	_was = _p.center()


func _try() -> void:
	if _p.carried or not is_falling(): return
	var r := _s.human
	var v := _p.linear_velocity
	for i in 2:
		if not _out[i] or r.hands.held[i] or _ready_for < 0.35: continue
		var palm := r.motion.hand_at(i)
		var near := Geometry3D.get_closest_point_to_segment(palm, _was, _p.center())
		var body := _p.look.box
		var half := minf(minf(body.size.x, body.size.z), 0.10) * 0.5
		if near.distance_to(palm) > PALM + half or v.length() > FASTEST or Vector2(v.x, v.z).length() > ASIDE: continue
		_got = i
		r.hands.grab(i, _p)
		Sfx.impact(&"skin", _p.surf, 1.6, palm, 0.1)
		Sfx.play(&"swat", palm, -12.0, 0.8)
		return


func _hand_out(i: int) -> void:
	var r := _s.human
	_aim[i].global_position = r.motion.hand_at(i)
	_ready_for = 0.0
	_out[i] = true
	r.hands.follow(i, _aim[i], Vector3.ZERO, &"side" if r.hands.held[i] else &"up", r.hands.grip_of(r.hands.held[i]) if r.hands.held[i] else 0.12)


func _hands_in() -> void:
	var r := World.human as Human
	for i in 2:
		if not _out[i]: continue
		_out[i] = false
		if r == null: continue
		if r.hands.held[i]: r.hands.take_up(i)
		elif r.hands._follow[i] and r.hands._follow[i][0] == _aim[i]: r.hands.unfollow(i)


func _end() -> void:
	_hands_in()
	on = false
	_s = null
	_new = null
	_p = null
	from_cat.clear()
	rest_until = Props.now() + REST
	set_physics_process(false)


# --- the scene ---

func full() -> bool: return _s.human.hands.holds(0) and _s.human.hands.holds(1)


func _give(id: StringName, words: String, points: int) -> void:
	if given.has(id): return
	given[id] = true
	Bus.trick.emit(id, words, points, World.cat.global_position)


func _play(s: MindScene) -> void:
	s.most = 100.0
	_s = s
	on = true
	caught = 0
	missed = 0
	slipped = 0
	given = {}
	_got = -1
	_new = null
	from_cat.clear()
	var p := s.thing() as Prop
	set_physics_process(true)
	while p and not s.over:
		_take(p)
		if full(): await _third(s)
		else: await _guard(s)
		if s.over: break
		p = await _next(s, 3.2)
		if p: continue
		if s.human.hands.holds(0) or s.human.hands.holds(1): p = await _put_down(s)
	if _s == s:
		_end()
		if caught + missed == 0: rest_until = Props.now() + 8.0


func _take(p: Prop) -> void:
	_p = p
	_new = null
	_got = -1
	_was = p.center()
	_pushed = Props.now()
	find_edge(p, _way_of_push(p))
	from_cat.append(p)


## Is there another one? Waits a little for it.
func _next(s: MindScene, seconds: float) -> Prop:
	await s.until(func() -> bool: return is_instance_valid(_new), seconds)
	return _new if is_instance_valid(_new) and not s.over else null


func _over_or_new() -> bool: return has_fallen() or _got >= 0 or is_instance_valid(_new) and quiet() > 0.8


## A hand goes below the edge.
func _guard(s: MindScene) -> void:
	var r := s.human
	if r.way or r.trip: r.stop()
	s.look(_p)
	s.mood(&"oh")
	s.tell(&"notice")
	if caught == 0: Social.tell(s, SEE.pick_random(), &"calm", false)
	var i := await _stand_ready(s)
	if s.over: return
	if i >= 0 and not _out[i]: _hand_out(i)
	await s.until(func() -> bool: return _over_or_new() or quiet() > 4.0, 20.0)
	if s.over: return
	if _got >= 0:
		await _hold_up(s, _got)
		return
	if not has_fallen():
		_hands_in()
		if not is_instance_valid(_new):
			s.mood(&"happy")
			await Social.tell(s, "GOOD cat.", &"calm")
			from_cat.erase(_p)
		return
	missed += 1
	s.mood(&"oh")
	await s.wait(0.9)
	_hands_in()
	s.look(World.cat)
	s.mind.lose(0.03)
	await Social.tell(s, MISSED.pick_random(), &"surprised")


## Goes so near that a free hand gets below the edge. Returns the hand, -1 when there is no place for it.
func _stand_ready(s: MindScene) -> int:
	var r := s.human
	for tries in 3:
		var p := _edge + _dir * OUT + Vector3.DOWN * BELOW
		var here := r.global_transform.affine_inverse() * p
		var i := 1 if here.x > -0.05 else 0
		if r.hands.holds(i): i = 1 - i
		var flat := Vector2(here.x, here.z).length()
		if r.motion.posture == &"stand" and absf(atan2(-here.x, -here.z)) < 0.9 and flat < 0.62 and flat > 0.2 and r.motion.arms.can(i, here): return i
		var spot := r.hands.spot(p, "l" if i == 0 else "r")
		if spot.is_empty(): return -1
		var from := _edge
		if not await _go(s, spot, i) or s.over: return -1 if s.over or has_fallen() else i
		if _edge.distance_to(from) < 0.15 or has_fallen(): return i
	return 1 if not r.hands.holds(1) else 0


## A dash, with the arm already stretched out for the last metre.
func _go(s: MindScene, spot: Array, i: int) -> bool:
	var r := s.human
	var to := Vector2(spot[0].x - r.global_position.x, spot[0].z - r.global_position.z).length()
	if to < 0.08: return await s.face(_edge)
	r.stop_play()
	return await s.order(r.go_to.bind(Transform3D(Basis(Vector3.UP, spot[1]), spot[0]), &"chase" if to > 0.7 else &"hurry"), 12.0, func() -> void:
		if has_fallen(): s.lost = true
		elif not _out[i] and Vector2(_edge.x - r.global_position.x, _edge.z - r.global_position.z).length() < 1.05: _hand_out(i))


## Up with it, so that everybody can see it.
func _hold_up(s: MindScene, i: int) -> void:
	var r := s.human
	_out[i] = false
	var p := _p
	caught += 1
	var side: float = HumanMotionRig.SIDE[i]
	await s.wait(0.25)
	if s.over or r.hands.held[i] != p: return
	r.hands.follow(i, r, Vector3(APART * side, 1.30, -0.40), &"side", r.hands.grip_of(p))
	s.look(p)
	if randf() < luck:
		await _slips(s, i, p)
		return
	s.mood(&"happy")
	if full(): _give(&"both_hands", "Both occupied", 35)
	else: _give(&"caught", "Helpful human", 20)
	s.mind.gain(0.02)
	await Social.tell(s, (SECOND if full() else FIRST).pick_random(), &"happy")
	if s.over: return
	s.look(World.cat)
	await s.wait(0.3)
	if not s.over and r.hands.held[i] == p: _keep_up(i)


## It stays where it is seen: beside the body, not before the chest where two mugs would stand together.
func _keep_up(i: int) -> void:
	var r := _s.human
	r.hands.follow(i, r, Vector3(APART * HumanMotionRig.SIDE[i], 1.12, -0.36), &"side", r.hands.grip_of(r.hands.held[i]))


## And there it goes. Robin did that alone.
func _slips(s: MindScene, i: int, p: Prop) -> void:
	await s.wait(0.55)
	if s.over or s.human.hands.held[i] != p: return
	slipped += 1
	caught -= 1
	var r := s.human
	r.hands.let_fall(i, r.global_basis * Vector3(-0.35 * HumanMotionRig.SIDE[i], 1.7, -0.25))
	p.angular_velocity = r.global_basis * Vector3(3.0, 1.0, 2.0)
	s.mood(&"oh")
	Social.tell(s, OOPS[0], &"surprised", false)
	await s.wait(1.5)
	if s.over: return
	r.hands.unfollow(i)
	s.look(World.cat)
	await s.wait(0.8)
	await Social.tell(s, OOPS[1 + randi() % 2], &"calm")


## One hand, the other hand, the mug.
func _third(s: MindScene) -> void:
	var r := s.human
	if r.way or r.trip: r.stop()
	s.mood(&"oh")
	if r.motion.posture == &"stand": r.crouch(16.0, 0.42)                  # down to the cat, so that both can see each other's faces
	for i in 2:
		if r.hands.held[i]: r.hands.follow(i, r, Vector3((APART + 0.04) * HumanMotionRig.SIDE[i], 0.98, -0.42), &"side", r.hands.grip_of(r.hands.held[i]))
	for i in 2:
		s.look(r.held("l" if i == 0 else "r"))
		await s.until(has_fallen, 0.38)
	if s.over: return
	if not is_gone(): s.look(_p)
	await s.until(has_fallen, 0.25)
	if not has_fallen():
		Social.tell(s, FULL.pick_random(), &"worried", false)
		if r.motion.posture == &"stand" and _edge.distance_to(r.global_position + Vector3.UP * _edge.y) < 0.95:
			for i in 2: _hand_out(i)
	await s.until(func() -> bool: return has_fallen() or quiet() > 3.0, 20.0)
	if s.over: return
	if has_fallen():
		_give(&"capacity", "Capacity exceeded", 50)
		await s.wait(1.3)                        # nobody says anything
		_hands_in()
		for i in 2: if r.hands.held[i]: _keep_up(i)
		s.look(World.cat)
		s.mind.lose(0.04)
		if s.over: return
		r.crouch(0.0, 0.0)
		s.sound(&"sigh")
		await s.wait(0.6)
		await Social.tell(s, GONE.pick_random(), &"sigh")
		return
	_give(&"mind_changed", "Changed my mind", 60)
	_hands_in()
	for i in 2: if r.hands.held[i]: _keep_up(i)
	s.look(World.cat)
	s.mood(&"happy")
	s.mind.gain(0.04)
	from_cat.erase(_p)
	r.crouch(0.0, 0.0)
	await Social.tell(s, SPARED.pick_random(), &"surprised")


## Everything back on the table, one by one. Another push, and Robin is back at the edge: returns that thing.
func _put_down(s: MindScene) -> Prop:
	var r := s.human
	s.look(null)
	for side: String in ["l", "r"]:
		var p := r.held(side)
		if p == null: continue
		r.hands.take_up(Human._side(side))
		var at: Variant = s.mind.surface_near(p)
		if at == null and p.home.origin.distance_to(r.global_position) < 4.0: at = p.home
		if at == null: continue
		var done := await s.order(r.put_down.bind(side, at), 14.0, func() -> void: if is_instance_valid(_new): s.lost = true)
		if s.over: return null
		if done: from_cat.erase(p)
		if is_instance_valid(_new):
			r.stop()
			return _new
	if r.held("l") or r.held("r"): await s.empty_hands()
	if s.over: return null
	s.look(World.cat)
	await Social.tell(s, PUTS.pick_random(), &"calm")
	return null
