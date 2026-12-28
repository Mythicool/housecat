class_name Guest
extends RefCounted
## Alex, who is no cat person, in black trousers. Sits stiffly on the armchair, drinks tea from the small table, and never looks into the eyes of the cat. So the cat has to go there.
## On the lap ("lap", 40): Alex does not move any more. Five seconds later, in a whisper: "Could you bring me my tea? I can't move." Robin comes (VisitRobin.tea).
## Gray fur stays on the trousers, more each time ("fur", 5 for each tuft, and it is still there at the next visit). Things that the cat brings onto the lap are looked at. Forty kilograms live here now.
## Who leaves in the moment when the tea comes has understood cats ("timing", 30). In the end Alex writes something down.

const STAY := 150.0
const MOST_POINTS := 12          ## tufts that give points in one visit
const NEAR := Vector3(-3.5, 0.0, 1.15)           ## tests begin here
const CHAIR := Vector3(-5.10, 0.0, 2.45)         ## before the armchair
const TEA_AT := Vector3(-4.30, 0.0, 2.68)        ## the small table beside the chair, see LivingRoom.PLACES

## On the screen only the words in capitals can be read, the rest is "blah": they have to carry the joke.
const LINES := {
	"hello": ["HELLO. Oh. A CAT.", "You did NOT say that you have a CAT.", "HELLO. Is it... LOOSE?"],
	"nobody": "HELLO? I come IN, then.",
	"bye": ["GOODBYE. It was very... FURRY.", "THANK YOU for the TEA. And the HAIR.", "Tell the CAT... tell it GOODBYE."],
	"sit": ["I am NOT a CAT PERSON.", "I am more of a PLANT PERSON.", "It does NOT come CLOSE, does it?"],
	"look": ["It LOOKS at me. WHY does it LOOK at me?", "If I DON'T LOOK, it GOES AWAY.", "What a NICE CEILING.", "They can SMELL FEAR.", "Is it STILL THERE? DON'T tell me."],
	"near": ["SHOO? PLEASE?", "NO. No, THANK YOU.", "It comes CLOSER."],
	"on": ["OH. NO. NO, NO, NO.", "It is ON me. It is ON ME.", "What do you WANT?"],
	"tea": ["Could you bring me my TEA? I CAN'T MOVE.", "EXCUSE ME? My TEA? I CAN'T MOVE.", "TEA. PLEASE. I am NOT ALLOWED to get UP."],
	"soft": ["It is WARM. WHY is it so WARM?", "It has a MOTOR. ROBIN! It has a MOTOR!", "HELLO, SMALL LION."],
	"left": ["OH. Was it something I SAID?", "GONE. That is GOOD. Is it GOOD?", "COME B... I mean, GOOD."],
	"again": ["AGAIN? Are you SURE?", "There is ANOTHER CHAIR. NO? No.", "YOUR place. I UNDERSTAND."],
	"heavy": ["I LIVE HERE now.", "My LEGS are GONE. That is FINE.", "How much does it EAT?"],
	"fur": ["These were BLACK.", "It is EVERYWHERE. HOW is it EVERYWHERE?", "ONE HAIR, last time. ONE."],
	"timing": ["OF COURSE.", "NOW? NOW you GO?"],
	"served": "THANK YOU. I will NEVER MOVE AGAIN.",
	"go": "I have to GO. SORRY. I am SO SORRY.",
	"short": "I can NOT stay LONG.",
	"note": "Do you think it LIKED me?",
}
const GIFTS := {&"sock": "A SOCK. NOT my SOCK.", &"toy_mouse": "A MOUSE. Is that... GOOD?", &"roast_chicken": "That is DINNER. That WAS DINNER.", &"bauble": "For ME? From the TREE?", &"spoon": "A SPOON. For my TEA. HOW did you KNOW?",
	&"rubber_duck": "A DUCK. THANK YOU. I THINK.", &"keys": "ROBIN? I have your KEYS. DON'T ask.", &"cucumber": "A VEGETABLE. How KIND.", &"pipe_wrench": "A WRENCH. WHOSE WRENCH?", &"glove": "ONE GLOVE. Is this a THREAT?"}

var v: Visits
var he: Caller
var mug: Prop
var at_once := false             ## for tests: without the way to the chair
var sits := false
var on_lap := false
var laps := 0                    ## times that the cat has chosen this lap
var tufts := 0                   ## of this visit
var asked := false               ## for the tea, and it has not come yet
var _asked_at := 0.0
var tea_came := -100.0           ## time of the visit
var timing := false
var gifts := {}
var _on_for := 0.0
var _off_for := 100.0
var _next_fur := 0.0
var _next_look := 2.0
var _next_word := 6.0
var _next_sip := 14.0
var _sip := 0                    ## 0 nothing, 1 reaches, 2 drinks, 3 puts it back
var _sip_t := 0.0
var _strokes := 0.0
var _hand: Node3D
var _busy := false               ## a gift lies there
var _table := Transform3D.IDENTITY


func _init(of: Visits) -> void:
	v = of
	he = of.he


func prepare() -> void:
	he.looks().furs.clear()
	var seed_ := RandomNumberGenerator.new()
	seed_.seed = 11
	for i in mini(v.hairs, 14):                  # Alex has brushed them. They stay
		var s := 1.0 if i % 2 == 0 else -1.0
		he.looks().put_fur(Vector3(s * seed_.randf_range(70.0, 150.0), seed_.randf_range(520.0, 860.0), seed_.randf_range(-105.0, -60.0)), seed_.randf_range(26.0, 40.0))
	_table = _tea_place()
	mug = Props.make(&"mug", _table, {"holds": "tea", "title": "tea of the guest", "color": Color(0.80, 0.82, 0.80)}, false)


## A free place on the small table beside the chair. Without the table the tea stands on the floor beside it.
func _tea_place() -> Transform3D:
	for off: Vector3 in [Vector3(0.05, 0, -0.10), Vector3(-0.08, 0, -0.07), Vector3(0.10, 0, 0.05), Vector3(0.0, 0, 0.0), Vector3(-0.12, 0, 0.06)]:
		var p := TEA_AT + off
		var h := World.ray(p + Vector3.UP * 1.1, p + Vector3.UP * 0.2, World.L_FURNITURE)
		if h.is_empty(): continue
		var top: Vector3 = h.position
		if top.y < 0.35 or not Props.near(top + Vector3.UP * 0.05, 0.075).is_empty(): continue
		return Transform3D(Basis(Vector3.UP, 0.6), top + Vector3.UP * 0.002)
	return Transform3D(Basis.IDENTITY, TEA_AT + Vector3(0.0, 0.46, -0.05))


# =====================================================================  the visit

func run(r: int) -> void:
	if at_once: he.teleport(CHAIR, 0.0)
	if not await v.order(r, he.use.bind(&"armchair"), 45.0):
		if v.alive(r): await v.talk(r, LINES.short)
		return
	sits = true
	he.moves().stiff = 1.0
	he.seated(true)
	_hand = Node3D.new()
	_hand.name = "HandOfAlex"
	World.stage.add_child(_hand)
	Sfx.play(&"leather_creak", he.global_position + Vector3.UP * 0.5)
	await v.talk(r, v._one(LINES.sit), &"calm")
	if not v.alive(r): return
	await v.until(r, func() -> bool: return v.stay_left <= 0.0 and not on_lap and not asked and _sip == 0 or v.stay_left < -70.0, 400.0)
	if not v.alive(r): return
	await _write(r)
	if not v.alive(r): return
	sits = false
	he.moves().lift = 0.0
	he.let_go("l")
	he.let_go("r")
	if on_lap:                                   # the cat has to be asked
		await v.talk(r, LINES.go, &"whisper")
		if not v.alive(r): return
	he.moves().stiff = 0.0
	he.seated(false)
	v.hairs = mini(v.hairs + tufts, 24)
	await v.order(r, he.stand, 6.0)


## A small note on the table: the question of the day.
func _write(r: int) -> void:
	he.look(TEA_AT + Vector3.UP * 0.5)
	_hand.global_position = he.global_transform * he.motion.lap().origin
	Sfx.play(&"ui_pencil", he.global_position + Vector3.UP * 0.7, -2.0)
	await v.wait(r, 1.6)
	if not v.alive(r): return
	if laps > 0:
		await v.talk(r, LINES.note, &"whisper")
		if not v.alive(r): return
	var on := Vector3(TEA_AT.x + 0.11, _table.origin.y, TEA_AT.z + 0.09)          # the free half of the table
	var top := World.ray(on + Vector3.UP * 0.3, on + Vector3.DOWN * 0.1, World.L_FURNITURE | World.L_PROPS)          # a book may lie there
	if not top.is_empty(): on.y = top.position.y
	var at := Transform3D(Basis(Vector3.UP, 2.2), on + Vector3.UP * 0.003)
	Props.make(&"letter", at, {"size": Vector3(0.105, 0.0006, 0.148), "title": "note of the guest", "text": LINES.note if laps > 0 else "NICE TEA. BIG EYES."}, false)
	he.look(null)


# =====================================================================  every tick

func tick(dt: float) -> void:
	if not sits: return
	var c := World.cat as Cat
	if c == null: return
	var on: bool = c.mode == Cat.Mode.GROUND and c.floor_body == he.lap
	if on and not on_lap: _lands(c)
	elif not on and on_lap: _leaves(c)
	on_lap = on
	if on:
		_on_for += dt
		_under_cat(c, dt)
	else:
		_off_for += dt
		_alone(c, dt)
	if asked and v.time - _asked_at > 45.0: asked = false                     # nobody came. Well
	_watch_gifts()


func _lands(c: Cat) -> void:
	_on_for = 0.0
	_put_mug_back()
	he.moves().lift = 1.0
	he.mood(&"oh")
	he.look(c)
	Sfx.play(&"leather_creak", he.global_position + Vector3.UP * 0.5, 2.0)
	Sfx.play(&"gasp", he.mouth.global_position, -2.0, 1.1)
	if _off_for < 2.5: return
	laps += 1
	he.say(v._one(LINES.on if laps == 1 else LINES.again), &"whisper")
	v.trick(&"lap", "Chosen", 40 if laps == 1 else 15, c.global_position)
	if laps == 1: Bus.moment.emit(0.6, c.global_position)
	_fur(c, 2)


func _leaves(c: Cat) -> void:
	_off_for = 0.0
	he.moves().lift = 0.0
	he.let_go("l")
	_fur(c, 1)
	if v.time - tea_came < 4.0 and not timing:   # the tea is here, the cat is not
		timing = true
		he.say(v._one(LINES.timing), &"sigh")
		v.trick(&"timing", "Perfect timing", 30, c.global_position)
	elif _on_for > 6.0: he.say(v._one(LINES.left), &"calm")
	if _on_for > 3.0 and v.stay_left > 6.0 and tufts > 1 and randf() < 0.5:
		he.get_tree().create_timer(2.6, false).timeout.connect(func() -> void:
			if is_instance_valid(he) and sits and not on_lap: he.say(v._one(LINES.fur), &"worried"))
	_next_word = maxf(_next_word, 6.0)


## The most important rule: do not move.
func _under_cat(c: Cat, dt: float) -> void:
	var before := _on_for - dt
	if _on_for > 1.8 and before <= 1.8: he.mood(&"rest")
	if _on_for > 5.0 and before <= 5.0 and v.time - tea_came > 30.0:
		asked = true
		_asked_at = v.time
		he.say(v._one(LINES.tea), &"whisper")
		var m := v._mind()
		if m and is_instance_valid(mug) and not mug.is_broken: m.want(&"caller_tea", m.REACT, he, 20.0)
	if _on_for > 9.0 and before <= 9.0:          # the hands come down. There is only one place where they can go
		he.moves().lift = 0.0
		he.reach("l", _hand, &"down", false)
	if c.heaviness() > 3.0 and _on_for > 3.0 and before <= 3.0:
		he.say(v._one(LINES.heavy), &"whisper")
		Sfx.play(&"leather_creak", he.global_position + Vector3.UP * 0.4, 6.0, 0.7)
	elif _on_for > 16.0 and before <= 16.0: he.say(v._one(LINES.soft), &"whisper")
	if _on_for > 9.0:                            # one finger. Then two
		_strokes += dt
		var way := sin(_strokes * 1.25)
		_hand.global_position = c.global_position + Vector3.UP * (0.165 + 0.02 * maxf(-cos(_strokes * 1.25), 0.0)) + c.global_basis.z * (0.07 * way)
		if absf(way) < 0.03 and _on_for > 12.0 and randf() < 0.3: Interact.give(&"comfort", 0.02)
	_next_fur -= dt
	if _next_fur <= 0.0:
		_next_fur = 4.0
		_fur(c, 1)
	if asked and v.time - tea_came < 1.0: asked = false


## Fur, where the cat sits or sat. It goes on the thighs, by the bone below.
func _fur(c: Cat, many: int) -> void:
	for i in many:
		var side := "r" if (he.global_transform.affine_inverse() * c.global_position).x > 0.0 else "l"
		if i > 0 or randf() < 0.35: side = "l" if side == "r" else "r"
		var rig := he.motion.rig
		var k := 0 if side == "l" else 1
		var a: Vector3 = rig.hip[k]
		var b: Vector3 = rig.knee[k]
		var p := he.global_transform * (a.lerp(b, randf_range(0.30, 0.95)) + Vector3(randf_range(-0.045, 0.045), 0.072, 0.0))
		he.looks().add_fur(p, "thigh_" + side, randf_range(34.0, 56.0))
		tufts += 1
		if tufts <= MOST_POINTS: v.trick(&"fur", "Black trousers", 5, p)


# ---------------------------------------------------------------------  without a cat on the lap

func _alone(c: Cat, dt: float) -> void:
	_next_look -= dt
	_next_word -= dt
	var far := c.global_position.distance_to(he.global_position)
	var near := far < 1.5 and he.sees(c, 4.0)
	if _next_look <= 0.0:
		_next_look = randf_range(1.6, 3.6)
		he.look(_away_from(c) if far < 4.5 else [null, TEA_AT + Vector3.UP * 0.5, he.global_position + Vector3(1.6, 2.0, -1.4)].pick_random())
	if _next_word <= 0.0 and he.talks <= 0.0 and _sip == 0:
		_next_word = randf_range(11.0, 19.0)
		if near: he.say(v._one(LINES.near), &"whisper")
		elif far < 5.0: he.say(v._one(LINES.look), &"calm")
	if near and absf(c.speed) < 0.1 and c.view_dir().dot((he.motion.head_at() - c.global_position).normalized()) > 0.85: he.mood(&"oh")
	else: he.mood(&"rest")
	_drink(dt, near)


## Never into the eyes. The ceiling, the knees, the other wall.
func _away_from(c: Cat) -> Vector3:
	var h := he.motion.head_at()
	var to := c.global_position - h
	var side := he.global_basis.x * (-1.0 if (he.global_basis.inverse() * to).x > 0.0 else 1.0)
	return h - he.global_basis.z * 1.4 + side * randf_range(0.6, 1.3) + Vector3.UP * [0.9, 0.25, -0.35].pick_random()


## A sip, with the little finger away.
func _drink(dt: float, near: bool) -> void:
	_next_sip -= dt
	_sip_t += dt
	match _sip:
		0:
			if _next_sip > 0.0 or near or not is_instance_valid(mug) or mug.is_broken or mug.carried or mug.claimed_by != &"" or mug.global_position.distance_to(_table.origin) > 0.16: return
			he.reach("r", mug.center(), &"side")
			_set_sip(1)
		1:
			if _sip_t < 0.95: return
			if not is_instance_valid(mug) or mug.carried or mug.is_broken:
				_set_sip(0)
				he.let_go("r")
				return
			he.hands.grab(1, mug)
			he.reach("r", he.lips, &"side", false)
			_set_sip(2)
		2:
			if _sip_t > 1.3 and _sip_t - dt <= 1.3: Sfx.play(&"gulp", he.mouth.global_position, -4.0, 0.8)
			if _sip_t < 2.6: return
			he.reach("r", _table.origin + Vector3.UP * 0.06, &"side")
			_set_sip(3)
		3:
			if _sip_t < 1.0: return
			_put_mug_back()


func _set_sip(what: int) -> void:
	_sip = what
	_sip_t = 0.0


func _put_mug_back() -> void:
	if _sip >= 2 and is_instance_valid(mug) and he.held("r") == mug:
		he.hands.let_fall(1)
		mug.global_transform = _table
		mug.linear_velocity = Vector3.ZERO
		mug.angular_velocity = Vector3.ZERO
		mug.reset_physics_interpolation()
		Sfx.play(&"hit_ceramic_s_soft", _table.origin, -4.0)
	if _sip > 0: he.let_go("r")
	_set_sip(0)
	_next_sip = randf_range(16.0, 28.0)


# ---------------------------------------------------------------------  the tea comes

## Where Robin stands to serve.
func serve_place() -> Transform3D:
	var ahead := -he.global_basis.z
	var side := (TEA_AT - he.global_position).normalized()
	var p := he.global_position + side * 0.55 + ahead * 0.62
	p.y = 0.0
	var to := he.global_position - p
	return Transform3D(Basis(Vector3.UP, atan2(-to.x, -to.z)), p)


func tea_at() -> Vector3: return he.motion.chest_at() - he.global_basis.z * 0.30 + Vector3.UP * 0.02


## Robin holds the mug before Alex. Gives the seconds of what is said.
func served() -> float:
	asked = false
	tea_came = v.time
	if not sits: return 0.0                      # Alex is already on the way out
	var h := World.human as Human
	if h and is_instance_valid(mug) and h.held("r") == mug:
		h.hands.let_fall(1)
		h.let_go("r")
		he.hands.grab(1, mug)
		he.reach("r", he.lips, &"side", false)
		_set_sip(2)
		_sip_t = -2.0                            # a long one
	return he.say(LINES.served if on_lap else "THANK YOU.", &"whisper")


# ---------------------------------------------------------------------  presents

## A thing that the cat has laid down on the lap or between the feet.
func _watch_gifts() -> void:
	if _busy or Engine.get_physics_frames() % 12 != 0: return
	var l := he.global_transform * he.motion.lap().origin
	for p: Prop in Props.near(l, 0.34):
		if p == mug or gifts.has(p.kind) or p.carried or p.is_broken or not p.by_cat() or p.linear_velocity.length() > 0.4: continue
		gifts[p.kind] = true
		_busy = true
		he.look(p)
		he.say(GIFTS.get(p.kind, "For ME? WHAT is it?"), &"surprised")
		v.trick(&"present", "For the guest", 20, p.global_position)
		he.get_tree().create_timer(3.5, false).timeout.connect(func() -> void: _busy = false)
		return


func clean() -> void:
	sits = false
	if is_instance_valid(_hand): _hand.queue_free()
	if is_instance_valid(mug) and is_instance_valid(he) and he.held("r") == mug: he.drop_now(1)
	if is_instance_valid(mug) and not mug.is_broken and mug.claimed_by == &"":
		# The mug waits until nobody sees it, even after this guest is gone.
		var cleanup := TeaCleanup.new()
		cleanup.mug = mug
		cleanup.name = "GuestTea%d" % mug.get_instance_id()
		mug.add_child(cleanup)
	mug = null


class TeaCleanup extends Timer:
	var mug: Prop

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		wait_time = 0.5
		timeout.connect(_tidy)
		Bus.state_changed.connect(_on_state)
		if World.sim:
			if (World.sim as Sim)._restoring: return unpack({})
			(World.sim as Sim).keepers[String(name)] = self
		_tidy()
		start()

	func _exit_tree() -> void:
		if is_instance_valid(World.sim): (World.sim as Sim).keepers.erase(String(name))

	func _on_state(_state: StringName) -> void: _tidy()

	func _tidy() -> void:
		if not is_instance_valid(mug):
			queue_free()
			return
		if World.state != &"playing" or mug.claimed_by == &"" and not Toys.is_seen(mug.global_position): unpack({})

	func pack() -> Dictionary: return {}

	func unpack(_data: Dictionary) -> void:
		Secrets.away(mug)
		queue_free()
