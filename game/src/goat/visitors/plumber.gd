class_name Plumber
extends RefCounted
## Pat. He lies below the kitchen sink, and only his legs, his belly and one hand are to be seen. The hand feels about for the wrench. What the cat puts there is what he takes.
## He is the most patient man of the world. phase:
##   feel    the hand looks for the wrench on its cloth     take, show, try, back    he has got something: looks at it, tries it politely, puts it back ("assistant", 20 for each new kind)
##   work    he has the wrench          hold    both hands hold the open pipe, and the wrench lies there, alone ("wrench", 50, for who takes it)
##   water   the pipe is open and nothing is there to shut it         done
## Somebody lands on his belly: he sits up, and there is a sink. If the cat was the one who gave him the right thing, the tap runs golden in the end. Only the cat sees that.

const STAY := 175.0
const X := KitchenCabinets.SINK
const FRONT := Vector3(X, 0.0, -3.84)            ## before the shut doors of the sink
const NEAR := Vector3(X, 0.0, -2.9)              ## tests begin here
const STAND := Vector3(X, 0.0, -3.66)            ## with his back to it. From here he lies down
const SPOT := Vector3(X - 0.375, 0.0, -4.04)     ## the cloth where the wrench has to lie
const LOST := Vector3(X - 0.60, 0.0, -3.56)      ## the wrench at first: he put it down somewhere
const BOX := Vector3(X - 1.02, 0.0, -3.52)
const PIPE := Vector3(X + 0.050, 0.470, -4.632)
const GRAB := 0.23               ## what lies so near to the hand is what he finds
const PATIENCE := 26.0           ## seconds that he feels for a wrench before he stretches out for it
const HOLDS := 21.0
const WATER := 13.0

## On the screen only the words in capitals can be read, the rest is "blah": they have to carry the joke.
const LINES := {
	"hello": ["HELLO! Where is the PIPE?", "GOOD MORNING. I hear a DRIP.", "HELLO, HELLO. Where does it HURT?"],
	"nobody": "It is OPEN! I come IN!",
	"bye": ["BYE, CAT. GOOD WORK today.", "The CAT gets HALF.", "BYE! Next time, ASK the CAT."],
	"down": ["DOWN we go.", "Let me SEE. DOWN we go."],
	"feel": ["WRENCH. WRENCH, WRENCH, WRENCH.", "Where is my WRENCH?", "The WRENCH, PLEASE? Somebody?", "It must be HERE somewhere."],
	"stretch": ["There. HELLO, my FRIEND.", "GOT it. GOOD WRENCH."],
	"work": ["And TURN. And TURN.", "COME ON, old GIRL.", "TIGHTY. No. The OTHER way."],
	"hold": ["Now NOBODY TOUCHES that WRENCH.", "The WRENCH stays THERE. It ALWAYS stays THERE.", "GOOD. DON'T MOVE, WRENCH."],
	"gone": ["It was HERE. A moment ago it was HERE.", "My WRENCH? MY WRENCH?"],
	"water": ["Ah. WATER.", "That is WATER. YES.", "COLD. VERY COLD. GOOD to know."],
	"by_hand": ["Then by HAND. Like my FATHER.", "There. GOOD THUMB."],
	"right": ["Now THAT is a WRENCH. GOOD CAT.", "WRENCH! THANK YOU. Finally somebody LISTENS.", "A WRENCH! YOU know PIPES."],
	"bonk": ["OW. HELLO.", "OOF. GOOD MORNING.", "OW. YES. HELLO, up THERE.", "MY HEAD. NEVER MIND."],
	"warm": ["WARM. STAY. I work AROUND you.", "FINE. YOUR place now.", "Who needs to BREATHE."],
	"up": ["I have to get UP. SORRY. SORRY.", "And UP. CAREFUL, CAT."],
	"cat": ["SOFT. TOO SOFT for a WRENCH.", "That is a CAT. HELLO, CAT.", "It PURRS. A WRENCH does NOT PURR."],
	"hired": "THREE WRONG ones. You are HIRED.",
	"keep": "KEEP the WRENCH. You EARNED it.",
	"paws": ["NO. But THANK YOU.", "Not THIS one. CLOSE.", "Hm. NO. VERY KIND."],
	"no_way": "I COME BACK when there is ROOM.",
}
## kind of the thing -> [what he says, the sound of trying it]
const WRONG := {
	&"spoon": ["A SPOON. LATER. For the SOUP.", &"cutlery"], &"rubber_duck": ["YELLOW. A quarter inch DUCK.", &"squeak"], &"sock": ["A SOCK. Still WARM.", &"cloth"],
	&"cucumber": ["CUCUMBER. NOT the WORST IDEA today.", &"crunch"], &"toy_mouse": ["This one has a TAIL. MINE has NO TAIL.", &"squeak"], &"keys": ["KEYS. WRONG DOOR, my FRIEND.", &"keys"],
	&"glove": ["ONE GLOVE. Where is its BROTHER?", &"cloth"], &"sponge": ["A SPONGE. That is THINKING AHEAD.", &"cloth"], &"baguette": ["BREAD. THANK YOU. I had BREAKFAST.", &"crunch"],
	&"feather": ["LIGHT. VERY LIGHT TOOL.", &"cloth"], &"yarn_ball": ["ROUND. WOOLLY. NO.", &"cloth"], &"ball": ["A BALL. We PLAY LATER.", &"hit_plastic_s"], &"bouncy_ball": ["This one wants to LEAVE.", &"hit_plastic_s"],
	&"pen": ["A PEN. Do I SIGN the PIPE?", &"hit_plastic_s"], &"comb": ["A COMB. Is it THAT BAD?", &"hit_plastic_s"], &"toothbrush": ["A BRUSH. For the PIPE? CLEVER. NO.", &"hit_plastic_s"], &"bauble": ["SHINY. TAKE it. QUICK.", &"cutlery"],
	&"roast_chicken": ["A CHICKEN. A WHOLE CHICKEN. WHO ARE YOU?", &"cloth"], &"chicken_bones": ["BONES. I ask NOTHING.", &"hit_wood_s"], &"plunger": ["CLOSER! MUCH CLOSER!", &"squeak"], &"spring": ["BOING. NO.", &"spring"],
	&"hair_tie": ["That could HOLD for a WEEK.", &"cloth"], &"catnip_bag": ["Smells of HOLIDAYS.", &"cloth"], &"pet_cam": ["Somebody LOOKS at me OUT of this.", &"hit_plastic_s"], &"egg": ["An EGG. CAREFUL. CAREFUL.", &"hit_plastic_s"],
	&"mug": ["COFFEE? No. NO COFFEE. PITY.", &"hit_ceramic_s_soft"], &"remote": ["VOLUME DOWN. The PIPE does NOT care.", &"hit_plastic_s"], &"slipper": ["A SLIPPER. MY SIZE, too.", &"cloth"], &"orange": ["An ORANGE. VITAMINS.", &"cloth"], &"apple": ["An APPLE a DAY.", &"cloth"],
}

var v: Visits
var he: Caller
var at_once := false             ## for tests: without the way to the sink
var under := false               ## he lies below the sink
var phase: StringName = &""
var t := 0.0                     ## seconds of this phase
var box: Prop
var wrench: Prop
var loose := false               ## the pipe is open
var right := false               ## the cat has given him the wrench
var thing: Prop                  ## what he holds and did not ask for
var tried := {}                  ## kinds, in this visit
var stolen := false
var turns := 0                   ## how many times a joint was closed
var bonks := 0
var golden := false
var _gold: GoldenTap
var _r := 0
var _hand: Array[Node3D] = []
var _rag: MeshInstance3D
var _lamp: Node3D
var _light: OmniLight3D
var _leaves: Array[Leaf] = []
var _pat := 0.0
var _spoke := 0.0
var _look := 0.0
var _on := false                 ## the cat sits on him
var _on_for := 0.0
var _bonk_next := 0.0
var _cat_next := 0.0
var _startled: Cat
var _reaction_left := 0.0
var _wet := 0.0
var _jet: PipeJet
var _pour := 0.0
var _back_to := Vector3.ZERO
var _left_at := LOST             ## where he himself has put the wrench down


func _init(of: Visits) -> void:
	v = of
	he = of.he
	_r = of._run


# =====================================================================  the way there and back

## Before he comes in: the box is in his left hand.
func prepare() -> void:
	box = Props.make(&"toolbox", Transform3D(Basis.IDENTITY, he.global_position + Vector3(-0.35, 0.3, 0.0)), {"title": "red toolbox"}, false)
	box.set_meta(&"no_kick", true)
	he.hands.grab(0, box)
	he.hands.take_up(0, 0.1)


func run(r: int) -> void:
	if at_once:
		_start_below()
		await v.until(r, func() -> bool: return phase == &"done", 400.0)
		if v.alive(r): await _come_out(r)
		return
	await v.order(r, he.go_to.bind(Transform3D(Basis.IDENTITY, FRONT), &"walk"), 46.0)
	if not v.alive(r): return
	if Vector2(he.global_position.x - FRONT.x, he.global_position.z - FRONT.z).length() > 0.7:
		await v.talk(r, LINES.no_way)
		return
	he.look(PIPE)
	he.say(v._one(LINES.down))
	await _open_sink(r)
	if not v.alive(r): return
	await _unpack(r)
	if not v.alive(r): return
	await v.order(r, he.go_to.bind(Transform3D(Basis(Vector3.UP, PI), STAND)), 8.0)
	if not v.alive(r): return
	he.look(null)
	await v.order(r, func() -> void: he._begin(&"lie", [[he.moves().crawl_in, he.motion.settled]], true), 7.0)
	if not v.alive(r): return
	_lie_down()
	await v.until(r, func() -> bool: return phase == &"done", 400.0)
	if not v.alive(r): return
	await _come_out(r)


func _start_below() -> void:
	he.teleport(STAND, PI)
	_find_leaves()
	for l in _leaves: l.open(1.0, 4.0)
	he.hands.let_fall(0)
	box.global_transform = Transform3D(Basis(Vector3.UP, 0.30), BOX)
	box.reset_physics_interpolation()
	_lay_cloth()
	_drop_wrench()
	he.moves().put_in()
	_lie_down()


func _find_leaves() -> void:
	for n: String in ["SinkLeft", "SinkRight"]:
		var l := World.house.find_child(n, true, false) as Leaf
		if l: _leaves.append(l)


func _lay_cloth() -> void:
	_rag = _cloth()
	World.stage.add_child(_rag)
	_rag.global_position = _on_floor(SPOT)


func _drop_wrench() -> void:
	wrench = Props.make(&"pipe_wrench", Transform3D(Basis(Vector3.UP, 1.9), LOST + Vector3.UP * 0.004), {"title": "pipe wrench"}, false)
	wrench.set_meta(&"no_kick", true)


func _open_sink(r: int) -> void:
	_find_leaves()
	for i in _leaves.size():
		he.reach("r", _leaves[i].global_transform * _leaves[i].handle, &"side")
		await v.wait(r, 0.4)
		if not v.alive(r): return
		_leaves[i].open(1.0, 2.2)
	he.let_go("r")


## The box on the floor, the cloth beside it, and the wrench... somewhere.
func _unpack(r: int) -> void:
	await v.order(r, he.put_down.bind("l", Transform3D(Basis(Vector3.UP, 0.30), BOX)), 9.0)
	if not v.alive(r): return
	if he.held("l"): he.drop("l")
	Sfx.play(&"hit_metal_l", BOX, -2.0, 0.8)
	_lay_cloth()
	he.crouch(34.0, 0.55)
	he.reach("r", LOST + Vector3.UP * 0.05, &"down")
	await v.wait(r, 0.9)
	if not v.alive(r): return
	_drop_wrench()
	Sfx.play(&"hit_metal_m", LOST, 0.0, 0.9)
	await v.wait(r, 0.3)
	if not v.alive(r): return
	he.let_go("r")
	he.crouch(0.0, 0.0)
	await v.wait(r, 0.5)


func _lie_down() -> void:
	under = true
	he.sleeper.remove_meta("human")              # so his legs are in the way when Robin plans a way
	((he._sleep_shapes[0] as CollisionShape3D).shape as CapsuleShape3D).radius = 0.155
	for i in 2:
		var n := Node3D.new()
		n.name = "HandOfPat%d" % i
		World.stage.add_child(n)
		n.global_position = PIPE if i == 0 else SPOT + Vector3.UP * 0.05
		_hand.append(n)
	he.reach("l", _hand[0], &"side", false)
	he.reach("r", _hand[1], &"down", false)
	_make_lamp()
	_learn()
	Bus.thought.emit("A man lies under your sink. You help.", 6.0)
	_to(&"feel")


## Robin's map of the free floor, once when he lies down and once when he is up again.
func _learn() -> void:
	var h := World.human as Human
	if h and h.map: h.learn_house()


func _come_out(r: int) -> void:
	_end_reaction()
	he.look(null)
	for n in _hand: if is_instance_valid(n): n.queue_free()
	_hand.clear()
	he.let_go("l")
	he.let_go("r")
	if _on:                                      # one does not simply get up with a cat on the belly
		he.say(v._one(LINES.up), &"calm")
		await v.until(r, func() -> bool: return not _on, 6.0)
		if not v.alive(r): return
	under = false                                # from here the body takes the cat off him when he moves
	_on = false
	await v.order(r, func() -> void: he._begin(&"stand", [[he.moves().crawl_out, he.motion.settled]], true), 8.0)
	if not v.alive(r): return
	_learn()
	if is_instance_valid(_light): _light.queue_free()
	if is_instance_valid(_lamp): _lamp.queue_free()
	await v.order(r, he.go_to.bind(Transform3D(Basis.IDENTITY, FRONT + Vector3(0.0, 0.0, 0.02))), 6.0)
	if not v.alive(r): return
	for l in _leaves: l.close()
	await _try_tap(r)
	if not v.alive(r): return
	if is_instance_valid(_rag): _rag.queue_free()
	if is_instance_valid(wrench) and wrench.global_position.distance_to(he.global_position) < 1.5 and not wrench.carried and wrench.claimed_by == &"":
		await v.order(r, he.pick_up.bind(wrench, "r"), 7.0)
		if not v.alive(r): return
		if he.held("r") == wrench:               # into the box with it
			he.hands.let_fall(1)
			wrench.queue_free()
			Sfx.play(&"hit_metal_m", BOX, 0.0, 0.9)
	elif is_instance_valid(wrench) and stolen:
		await v.talk(r, LINES.keep, &"laugh")
		if not v.alive(r): return
		wrench = null                            # it belongs to the cat now
	if is_instance_valid(box) and not box.carried and box.claimed_by == &"":
		await v.order(r, he.pick_up.bind(box, "l"), 10.0)
		if not v.alive(r): return
		if he.held("l") != box and box.global_position.distance_to(he.global_position) < 1.6:
			he.hands.grab(0, box)
			he.hands.take_up(0)


## Does it run? It does. And how.
func _try_tap(r: int) -> void:
	var tap := _tap()
	he.look(KitchenLife.SPOUT)
	he.reach("r", KitchenLife.SPOUT + Vector3(-0.09, -0.10, -0.12), &"ahead")
	await v.wait(r, 0.7)
	if not v.alive(r): return
	if tap: tap.open(&"human")
	he.let_go("r")
	if right:
		golden = true
		_gold = GoldenTap.new()
		World.stage.add_child(_gold)
		_gold.global_position = KitchenLife.SPOUT
		v.trick(&"golden", "The golden tap", 60, KitchenLife.SPOUT)
		Bus.thought.emit("Gold. It runs gold. You did that.", 5.0)
		Bus.moment.emit(0.7, KitchenLife.SPOUT)
	await v.wait(r, 4.2 if right else 1.8)
	if tap: tap.shut()
	if not v.alive(r): return
	he.look(null)


func _tap() -> RunningTap:
	for x in RunningTap.all: if is_instance_valid(x) and x.global_position.distance_to(KitchenLife.SPOUT) < 0.5: return x
	return null


# =====================================================================  every tick below the sink

func _to(what: StringName) -> void:
	phase = what
	t = 0.0
	_spoke = 0.0


func tick(dt: float) -> void:
	if not under: return
	t += dt
	_spoke += dt
	_bonk_next -= dt
	_cat_next -= dt
	if _reaction_left > 0.0:
		_reaction_left -= dt
		if _reaction_left <= 0.0: _end_reaction()
	_sits(dt)
	var h1 := PIPE + Vector3(0.012 * sin(t * 1.1), 0.006 * sin(t * 1.7), 0.0)
	var h2 := h1
	match phase:
		&"feel": h2 = _feel(dt)
		&"take", &"show", &"try", &"back": h2 = _wrong()
		&"work":
			var turn := fposmod(t * 0.85, 1.0)
			var a := lerpf(-0.75, 0.75, smoothstep(0.0, 0.6, turn) - smoothstep(0.6, 1.0, turn))
			h2 = PIPE + Vector3(sin(a) * 0.16 - 0.10, -0.035, 0.045 + cos(a) * 0.05)
			if _beat(0.85, 0.30): Sfx.play(&"hit_metal_s", PIPE, -2.0, randf_range(0.80, 0.95))
			if t > 1.0 and _said(1.0): he.say(v._one(LINES.work), &"calm")
			if t > 7.5: _worked()
		&"hold":
			h2 = PIPE + Vector3(-0.05, 0.05, 0.03)
			if t > 2.0 and he.moves().tap <= 0.0 and t < 14.0:
				he.moves().tap = 9.0
				Sfx.play(&"hum", he.mouth.global_position, -4.0, 0.72)
			if _stolen_now(): stolen = true
			if t > HOLDS: _to(&"feel")
		&"water": h2 = _water(dt)
	if _hand.size() == 2 and is_instance_valid(_hand[1]):
		var k := 1.0 - exp(-9.0 * dt)
		_hand[0].global_position = _hand[0].global_position.lerp(h1, k)
		_hand[1].global_position = _hand[1].global_position.lerp(h2, k)
	he.grip("l", 0.62)
	if thing == null and he.held("r") == null: he.grip("r", 0.12 if phase == &"feel" else 0.6)
	if v.stay_left <= 0.0 and phase == &"feel" and not loose and turns > 0: _to(&"done")


## True once in every period, at a certain point of it.
func _beat(each: float, at: float) -> bool:
	var dt := he.get_physics_process_delta_time()
	return fposmod(t - at * each, each) < dt


func _said(after: float) -> bool:
	if _spoke < after or he.talks > 0.0: return false
	_spoke = -1000.0
	return true


# ---------------------------------------------------------------------  the hand on the floor

func _feel(_dt: float) -> Vector3:
	if t < 0.05: he.look(PIPE)
	_pat += he.get_physics_process_delta_time()
	var around := Vector3(0.10 * sin(_pat * 1.15), 0.0, 0.085 * sin(_pat * 1.9 + 0.6))
	var up := maxf(sin(_pat * 5.2), 0.0)
	var at := SPOT + around + Vector3.UP * (0.026 + 0.050 * up)
	if fposmod(_pat * 5.2, TAU) > PI and fposmod((_pat - 0.017) * 5.2, TAU) <= PI: Sfx.play(&"hit_fabric_s", at, -6.0, 0.8)
	if t > 1.2 and _said(0.0): he.say(v._one(LINES.gone if loose else LINES.feel), &"calm")
	if t > 0.9:
		var p := _nearest() if Engine.get_physics_frames() % 5 == 0 else null
		if p:
			_take(p)
			return at
		_meet_cat(at)
	if loose and t > 4.5 and not _has_wrench_near():
		_burst()
		return at
	if not loose and t > PATIENCE:               # then he makes himself long
		var there: Vector3 = wrench.global_position if is_instance_valid(wrench) else SPOT
		if is_instance_valid(wrench) and not wrench.carried and wrench.claimed_by == &"" and there.distance_to(SPOT) < 0.85:
			at = there + Vector3.UP * 0.02
			if t > PATIENCE + 1.1:
				he.say(v._one(LINES.stretch), &"happy")
				_grab_wrench(false)
		elif t > PATIENCE + 6.0:                 # it is nowhere: he has a small one in his pocket
			_worked()
	return at


func _nearest() -> Prop:
	var best: Prop = null
	var near := GRAB
	for p: Prop in Props.near(SPOT + Vector3.UP * 0.05, GRAB + 0.12):
		if p == box or p.is_broken or p.carried or p.claimed_by != &"" or p.has_meta(&"tried_now") or p.linear_velocity.length() > 0.5: continue
		var size := p.look.box.size
		if maxf(size.x, maxf(size.y, size.z)) > 0.62 or p.mass > 1.7: continue
		var far := Vector2(p.center().x - SPOT.x, p.center().z - SPOT.z).length()
		if far < near and p.center().y < 0.30:
			near = far
			best = p
	return best


func _has_wrench_near() -> bool: return is_instance_valid(wrench) and not wrench.carried and Vector2(wrench.center().x - SPOT.x, wrench.center().z - SPOT.z).length() < GRAB + 0.10


## The hand does not find a wrench, it finds a cat.
func _meet_cat(at: Vector3) -> void:
	var c := World.cat as Cat
	if c == null or _cat_next > 0.0 or c.mode != Cat.Mode.GROUND or _on: return
	if Vector2(c.global_position.x - SPOT.x, c.global_position.z - SPOT.z).length() > 0.20 or c.global_position.y > 0.15: return
	_cat_next = 16.0
	_startled = c
	_reaction_left = 1.2
	c.look(&"plumber", {"pupil": 0.8})
	if c.attention == null: c.attention = he.mouth
	he.say(v._one(LINES.cat), &"calm")
	Sfx.play(&"rustle", at, 6.0)


func _end_reaction() -> void:
	if is_instance_valid(_startled):
		_startled.look(&"plumber", {})
		if is_instance_valid(he) and is_same(_startled.attention, he.mouth): _startled.attention = null
	_startled = null
	_reaction_left = 0.0


func _take(p: Prop) -> void:
	if p == wrench:
		var gave := p.by_cat() or stolen or Vector2(p.global_position.x - _left_at.x, p.global_position.z - _left_at.z).length() > 0.15
		_grab_wrench(gave)
		return
	thing = p
	he.hands.grab(1, p)
	he.grip("r", he.hands.grip_of(p))
	_back_to = Vector3(SPOT.x - 0.05 + randf_range(-0.03, 0.03), 0.0, SPOT.z + 0.34)
	Sfx.play(&"cloth", SPOT, -4.0)
	_to(&"take")


func _grab_wrench(gave: bool) -> void:
	he.hands.grab(1, wrench)
	he.grip("r", 0.78)
	if gave and not right:
		right = true
		he.say(v._one(LINES.right), &"happy")
		he.moves().tap = 3.0
		v.trick(&"right_tool", "The RIGHT tool", 30, SPOT)
	stolen = false
	_spoke = 0.0
	if loose and _wet > 0.0: _stop_water()
	_to(&"work")


# ---------------------------------------------------------------------  a duck is not a wrench

func _wrong() -> Vector3:
	var face := he.motion.head_at() + Vector3(-0.055, 0.235, 0.105)
	if not is_instance_valid(thing) or he.held("r") != thing:                    # a cat with better ideas has taken it back
		thing = null
		_to(&"feel")
		return SPOT + Vector3.UP * 0.05
	match phase:
		&"take":
			if t > 0.55: _to(&"show")
			return SPOT.lerp(face, smoothstep(0.1, 0.55, t)) + Vector3.UP * 0.12
		&"show":
			if t < 0.05: he.look(thing)
			if t > 0.75 and _said(0.0):
				var w: Array = WRONG.get(thing.kind, [])
				_look = he.say(w[0] if not w.is_empty() else v._one(LINES.paws), &"calm")
				_count(thing.kind)
			if t > maxf(1.9, 0.9 + _look): _to(&"try")
			return face
		&"try":
			if t < 0.05: he.look(PIPE)
			if _beat(0.55, 0.5): Sfx.play((WRONG.get(thing.kind, ["", &"hit_plastic_s"]) as Array)[1], PIPE, 0.0, randf_range(0.9, 1.1))
			if t > 1.9: _to(&"back")
			return PIPE + Vector3(0.03 * sin(t * 11.4), -0.05, 0.05)
	# back: politely, to where it came from
	if t < 0.05: he.look(null)
	if t > 0.85:
		var p := thing
		thing = null
		he.hands.let_fall(1)
		p.set_meta(&"tried_now", true)
		he.get_tree().create_timer(5.0, false).timeout.connect(_forget_tried.bind(p.get_instance_id()))
		if tried.size() == 3 and not tried.has(&"said"):
			tried[&"said"] = true
			he.say(LINES.hired, &"laugh")
		_to(&"feel")
	return SPOT.lerp(_back_to, smoothstep(0.2, 0.7, t)) + Vector3.UP * lerpf(0.22, 0.055, smoothstep(0.35, 0.8, t))


static func _forget_tried(id: int) -> void:
	var p := instance_from_id(id) as Prop if is_instance_id_valid(id) else null
	if p: p.remove_meta(&"tried_now")


func _count(what: StringName) -> void:
	if tried.has(what): return
	tried[what] = true
	v.trick(&"assistant", "The wrong tool", 20, SPOT + Vector3.UP * 0.2)


# ---------------------------------------------------------------------  the pipe

## One joint is done: first it comes loose, then it is tight again.
func _worked() -> void:
	if not loose:
		loose = true
		_lay_wrench()
		he.say(v._one(LINES.hold), &"calm")
		_to(&"hold")
		return
	loose = false
	turns += 1
	_stop_water()
	_lay_wrench()
	Sfx.play(&"hit_metal_m", PIPE, 2.0, 0.8)
	if turns >= 2 or v.stay_left <= 12.0: _to(&"done")
	else: _to(&"feel")


## Onto the cloth, always onto the cloth.
func _lay_wrench() -> void:
	if not is_instance_valid(wrench) or he.held("r") != wrench: return
	he.hands.let_fall(1)
	wrench.global_transform = Transform3D(Basis(Vector3.UP, 0.25), _on_floor(SPOT) + Vector3.UP * 0.008)
	wrench.reset_physics_interpolation()
	wrench.linear_velocity = Vector3.ZERO
	wrench.touch(&"human")
	_left_at = SPOT
	Sfx.play(&"hit_metal_s", SPOT, -1.0, 0.8)


## The wrench is not where it was, and it did not walk.
func _stolen_now() -> bool:
	if stolen or not is_instance_valid(wrench): return false
	var c := World.cat as Cat
	var held := wrench.claimed_by == &"mouth" or wrench.carried and he.held("r") != wrench
	if not held and wrench.global_position.distance_to(SPOT) < 0.45: return false
	return held or wrench.by_cat() or c and c.global_position.distance_to(wrench.global_position) < 1.0


func _burst() -> void:
	_to(&"water")
	_wet = 0.01
	Sfx.play(&"pipe_rumble", PIPE, 2.0, 1.3)
	Sfx.play(&"splash", PIPE, 4.0)
	_jet = PipeJet.new()
	World.stage.add_child(_jet)
	_jet.global_position = PIPE
	World.noise(PIPE, 0.8, &"splash", he)
	if stolen or not _has_wrench_near():
		v.trick(&"wrench", "Union break", 50, SPOT)
		Bus.moment.emit(0.8, PIPE)
	var tap := _tap()                            # Robin finds the water below it, and wipes it up later
	if tap: Bus.mischief.emit(&"flood", tap, 12, SPOT)
	he.look(PIPE)


func _water(dt: float) -> Vector3:
	_wet = minf(_wet + dt / 7.0, 1.0)
	he.looks().wet = _wet
	if t > 1.3 and _said(0.0): he.say(v._one(LINES.water), &"calm")
	_pour -= dt
	if _pour <= 0.0:
		_pour = 0.55
		Spills.pour(&"water", Vector3(X + randf_range(-0.42, 0.42), 0.35, -4.18 + randf_range(0.0, 0.75)), 0.10, Vector3.ZERO, true)
		if randf() < 0.6: Sfx.play(&"splash", PIPE + Vector3(0, -0.2, 0.5), -5.0, randf_range(0.9, 1.2))
	if t > 1.0 and _has_wrench_near():           # brought back. By whom?
		_grab_wrench(true)
		return SPOT
	if t > WATER:
		he.say(v._one(LINES.by_hand), &"calm")
		_worked()
	var a := t * 7.0
	return PIPE + Vector3(-0.05 + 0.03 * sin(a), 0.03 * cos(a * 1.3), 0.05)


func _stop_water() -> void:
	if is_instance_valid(_jet): _jet.stop()
	_jet = null


# ---------------------------------------------------------------------  the belly

func _sits(dt: float) -> void:
	var c := World.cat as Cat
	var on: bool = c != null and c.mode == Cat.Mode.GROUND and c.floor_body == he.sleeper
	if on and not _on:
		_on_for = 0.0
		if _bonk_next <= 0.0 and c.global_position.z < STAND.z - 0.16:
			_bonk_next = 7.0
			bonks += 1
			he.moves().bonk()
			he.get_tree().create_timer(0.16, false).timeout.connect(_hits_his_head)
	_on = on
	he.moves().press = 1.0 if on else 0.0
	if not on: return
	_on_for += dt
	if _on_for > 4.0 and _on_for - dt <= 4.0:
		he.say(v._one(LINES.warm), &"calm")
		he.moves().tap = 6.0


func _hits_his_head() -> void:
	if not is_instance_valid(he) or not under: return
	var at := he.motion.head_at()
	Sfx.play(&"bonk", at, 3.0)
	Sfx.play(&"hit_ceramic_m_soft", at, 0.0, 0.7)
	World.noise(at, 0.55, &"bonk", he)
	he.mood(&"oh")
	v.trick(&"belly", "Bonk", 15, at)
	he.get_tree().create_timer(0.55, false).timeout.connect(func() -> void:
		if not is_instance_valid(he) or not under: return
		he.mood(&"rest")
		he.say(v._one(LINES.bonk), &"calm"))


# =====================================================================  things

## The top of what lies there: tiles or the striped runner.
func _on_floor(at: Vector3) -> Vector3:
	var h := World.ray(at + Vector3.UP * 0.25, at + Vector3.DOWN * 0.1, World.L_FURNITURE | World.L_WORLD)
	return at if h.is_empty() else Vector3(at.x, h.position.y, at.z)


func _cloth() -> MeshInstance3D:
	var k := Kit.new()
	k.sheet(16, 16, func(u: float, w: float) -> Vector3:
		return Vector3((u - 0.5) * 0.25, 0.0025 + 0.0045 * absf(sin(u * 9.0 + w * 3.0) * sin(w * 7.0 + u * 2.0)), (w - 0.5) * 0.22), Kit.HERE, Mats.of("cotton", Color(0.42, 0.10, 0.075)), Vector2(0.25, 0.22), 0.0015)
	var m := MeshInstance3D.new()
	m.name = "RagOfPat"
	m.mesh = k.mesh()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


## A small work lamp in the cupboard, or nobody would see his face.
func _make_lamp() -> void:
	var k := Kit.new()
	k.cylinder(0.024, 0.052, Transform3D(Basis(Vector3.RIGHT, 1.0), Vector3.ZERO), Mats.plain(Color(0.92, 0.58, 0.04), 0.4), 0.004)
	k.cylinder(0.020, 0.004, Transform3D(Basis(Vector3.RIGHT, 1.0), Vector3(0.0, -0.0150, 0.0230)), Mats.plain(Color(1.0, 0.96, 0.86), 0.3), 0.001)
	k.rod(Vector3(0.0, 0.0, 0.0), Vector3(0.0, 0.055, -0.02), 0.004, Mats.of("black_metal"), 1)
	_lamp = MeshInstance3D.new()
	_lamp.name = "LampOfPat"
	(_lamp as MeshInstance3D).mesh = k.mesh()
	World.stage.add_child(_lamp)
	_lamp.global_position = Vector3(X + 0.33, 0.585, -4.60)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.86, 0.66)
	_light.light_energy = 0.55
	_light.omni_range = 1.35
	_light.shadow_enabled = false
	World.stage.add_child(_light)
	_light.global_position = Vector3(X + 0.27, 0.53, -4.50)


## Whatever happens to the visit: his things go with him. What the cat has carried here stays.
func clean() -> void:
	under = false
	_end_reaction()
	_stop_water()
	if thing and is_instance_valid(thing) and is_instance_valid(he) and he.held("r") == thing: he.drop_now(1)
	thing = null
	for n: Variant in [_rag, _lamp, _light, _gold] + _hand: if is_instance_valid(n): (n as Node).queue_free()
	_hand.clear()
	for p: Variant in [wrench, box]:
		if not is_instance_valid(p): continue
		var q := p as Prop
		if is_instance_valid(he): for i in 2: if he.hands.held[i] == q: he.drop_now(i)
		var c := World.cat as Cat
		if q.claimed_by != &"" or c and c.bite.on and c.bite.what == q: continue           # it is in somebody's mouth: it stays in the house
		q.queue_free()
	for l in _leaves: if is_instance_valid(l): l.close()
	_learn()
