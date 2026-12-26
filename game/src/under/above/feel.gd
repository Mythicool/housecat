extends RefCounted
## The scene of the fingers. They come out of the sleeve, walk about on their tips and feel what lies there. What the cat can do with them:
##   give    push or carry something to them: they take it up, think, and scream or are glad        bat    one swat, and they are gone
##   stroke  wait calmly beside them, or rub a cheek (the key that washes): they stroke the cat       sneeze at them: it is catching
## Without a cat they find something themselves.
##   phase, result: &"glad" &"scream" &"bat" &"stroke" &"sneeze" &"nothing"

const Loud := preload("res://src/under/above/loud.gd")
const Finger := preload("res://src/under/above/finger.gd")
const Fingers := preload("res://src/under/above/fingers.gd")

enum { COMES, WALKS, TAPS, TAKES, LIFTS, THINKS, RUBS, STROKES, LEAVES }

const STRIDE := 0.60
const PACE := 0.27               ## seconds for one step
const LONGEST := 32.0            ## seconds until they give up
const GIFT := 9.0                ## so long a thing counts as a gift of the cat
const CALM := 1.5                ## seconds beside them until they find the cat
const BESIDE := 0.72
const MOST := 3                  ## things that they pick up
const NEAR_CAT := 0.85           ## they never step on it

const EEK: Array[StringName] = [&"toy_mouse", &"chicken_bones", &"cucumber", &"feather", &"hairball", &"roast_chicken", &"sponge", &"egg", &"snow_head"]
const GLAD := {&"coin": "MONEY", &"dice": "DICE", &"sock": "SOCK", &"button": "BUTTON", &"keys": "KEYS", &"glasses": "GLASSES", &"hair_tie": "blah TIE", &"remote": "REMOTE", &"pen": "PEN", &"lip_balm": "LIP blah", &"spoon": "SPOON",
	&"phone": "PHONE", &"glove": "GLOVE", &"bell": "BELL", &"clothes_peg": "PEG", &"comb": "COMB", &"catnip_tin": "blah TIN", &"controller": "blah GAME"}
const COMING := ["blah blah SOMETHING blah.", "Come here blah blah."]
const HM := ["What is blah?", "Hm. blah blah soft.", "blah... round."]
const SCREAM := ["AAH! blah! MOUSE!", "AAH! It is WET! blah!", "NO! blah! What WAS that!"]
const NOT := ["blah. No.", "Hm. No. blah."]
const FUR := ["blah... FUR?", "Oh? blah WARM?"]
const GOOD := ["Oh. SMOKEY. GOOD CAT.", "SMOKEY! blah GOOD. GOOD CAT."]
const BITTEN := ["OW! blah BIT me!", "OW! blah! NO!"]
const CATCHING := ["blah... blah... DUST!", "Ah... AH... blah!"]
const NOTHING := ["blah. MICE.", "FINE. blah blah tomorrow."]

var phase := COMES
var result: StringName = &""
var thing: Prop                  ## what they hold
var taken: Array[Prop] = []      ## what they have carried away. It lies in its place again when they are gone
var time := 0.0
var strokes := 0

var _part: Node3D
var _f: Fingers
var _all := 0.0
var _goal := Vector3.ZERO
var _seek: Prop
var _foot := 0
var _taps := 0
var _count := 0
var _had: Array[Prop] = []
var _calm := 0.0
var _from := Vector3.ZERO
var _turn := Quaternion.IDENTITY
var _cheek: CheekRub
var _gift := false
var _below := 0.0                ## so far a thing hangs below the middle of the fingertips


func _init(part: Node3D) -> void:
	_part = part
	_f = part.fingers


func start() -> void:
	_begin(COMES)
	result = &""
	_all = 0.0
	_count = 0
	_had.clear()
	_calm = 0.0
	strokes = 0
	_seek = null
	_part.mouth.global_position = Vector3(19.4, 7.4, -1.6)


func _begin(p: int) -> void:
	phase = p
	time = 0.0


func tick(dt: float) -> bool:
	var before := time
	time += dt
	_all += dt
	var cat := World.cat as Cat
	match phase:
		COMES: _comes(cat, before)
		WALKS: _walks(cat, dt)
		TAPS: _pats(cat, dt)
		TAKES: _takes()
		LIFTS: _lifts(cat)
		THINKS: _thinks(cat)
		RUBS: _rubs(cat, dt)
		STROKES: _strokes(cat, before)
		LEAVES:
			_hold()
			if not _f.visible:
				_give_back()
				return time < 1.2
	if phase in [COMES, WALKS, TAPS] and cat.global_position.distance_to(_f.middle()) < 7.0: cat.attention = _f.middle()
	elif cat.attention is Vector3: cat.attention = null
	return true


func _comes(cat: Cat, before: float) -> void:
	if before == 0.0:
		Sfx.play(&"cloth", Fingers.SLEEVE, 16.0, 0.55)
		Sfx.play(&"curtain", Fingers.SLEEVE, 10.0, 0.6)
		if cat.global_position.distance_to(Fingers.SLEEVE) < 9.0: cat.launch(Vector3.UP * 1.3, &"fright")
	if before < 0.7 and time >= 0.7:
		_f.show_up()
		Loud.say(_part.mouth, COMING.pick_random(), &"busy", true)
	if _f.out >= 1.0: _choose()


# --- what next ---

## Something that lies in reach and that they do not know yet. What the cat has just brought comes first.
func _choose() -> void:
	if _count >= MOST or _all > LONGEST:
		_end(&"nothing")
		return
	_seek = null
	var least := INF
	for p in Props.near(_f.middle(), 3.6):
		if p.carried or p.is_broken or _had.has(p) or p.mass > 1.6 or not Fingers.reaches(p.center()): continue
		var score := p.center().distance_to(_f.middle()) - (5.0 if _is_gift(p) else 0.0)
		if score < least:
			least = score
			_seek = p
	if _seek: _goal = _seek.center()
	else: _goal = Vector3(randf_range(Fingers.LAND.position.x + 0.5, Fingers.LAND.end.x), Fingers.TOP, randf_range(Fingers.LAND.position.y, Fingers.LAND.end.y))
	_begin(WALKS)


## A present is more interesting than anything else.
func _look_for_gift() -> void:
	for p in Props.near(_f.middle(), 2.0):
		if p != _seek and _is_gift(p) and not p.carried and not _had.has(p) and Fingers.reaches(p.center()): _seek = p


static func _is_gift(p: Prop) -> bool: return p.who == &"cat" and Props.now() - p.who_time < GIFT


func _finds_cat(cat: Cat, dt: float) -> bool:
	var far := cat.global_position.distance_to(_f.middle() + Vector3.DOWN * Finger.TIP)
	if far < BESIDE + 0.35 and is_instance_valid(cat.holding) and cat.holding is Prop:          # it has something in its mouth
		var p := cat.holding as Prop
		var mouth := cat.get_node_or_null(^"Mouth") as CatMouth
		if mouth and not _had.has(p):
			mouth.drop(Vector3.ZERO)
			p.touch(&"cat")
			_seek = p
			_goal = p.center()
			_begin(TAKES)
			return true
	_calm = _calm + dt if far < BESIDE + 0.45 and cat.velocity.length() < 0.25 and cat.mode == Cat.Mode.GROUND and cat.gesture == &"" else 0.0
	if _calm < CALM: return false
	_begin_stroke()
	return true


func _walks(cat: Cat, dt: float) -> void:
	if _finds_cat(cat, dt): return
	if _all > LONGEST: return _end(&"nothing")
	if _seek and (not is_instance_valid(_seek) or _seek.carried or not Fingers.reaches(_seek.center())): return _choose()
	if _seek: _goal = _seek.center()
	if Engine.get_physics_frames() % 12 == 0: _look_for_gift()
	if _f.steps(0) or _f.steps(1): return
	var to := _goal - _f.middle()
	to.y = 0.0
	if to.length() < 0.34 or time > 6.0:
		_taps = 0
		_begin(TAPS)
		return
	# one after the other, as legs do
	_foot = 1 - _foot
	var side := Vector3(to.z, 0, -to.x).normalized() * Fingers.APART * (1.0 if _foot == 0 else -1.0)
	if side.z * Fingers._side_of(_foot) < 0.0: side = -side
	var at: Vector3 = _f.middle() + to.limit_length(STRIDE) + side
	var off := Vector3(at.x - cat.global_position.x, 0, at.z - cat.global_position.z)
	if off.length() < NEAR_CAT * 0.62 and absf(cat.global_position.y - _f.ground(at.x, at.z)) < 0.6: at += off.normalized() * (NEAR_CAT * 0.62 - off.length()) if off.length() > 0.01 else Vector3.RIGHT * 0.5
	_f.step(_foot, _f.stand(at.x, at.z), 0.34, PACE)


## Tap, tap, tap. What is that?
func _pats(cat: Cat, dt: float) -> void:
	if _finds_cat(cat, dt): return
	if _f.steps(0) or _f.steps(1): return
	if _taps >= (4 if _seek else 5):
		if is_instance_valid(_seek) and not _seek.carried: _begin(TAKES)
		else: _choose()
		return
	_taps += 1
	_foot = 1 - _foot
	var at: Vector3 = _f._at[_foot]
	_f.step(_foot, _f.stand(at.x + randf_range(-0.12, 0.12), at.z + randf_range(-0.12, 0.12)), 0.20, 0.17 if _taps % 3 != 0 else 0.34)


# --- a thing ---

func _half(p: Prop) -> float: return clampf(p.look.box.size[p.look.box.size.max_axis_index()] * 0.36, 0.01, 0.30)


func _takes() -> void:
	if not is_instance_valid(_seek) or _seek.is_broken: return _choose()
	if time < 0.05:
		_from = _seek.center()
		for i in 2: _f.step(i, _seek.center() + Vector3(0.05, Finger.TIP * 0.75, Fingers._side_of(i) * (_half(_seek) + Finger.TIP * 0.95)), 0.22, 0.42)
		_f.solid(false)
		time = 0.06
	if _f.steps(0): return
	_had.append(_seek)
	_count += 1
	_gift = _is_gift(_seek)
	if _seek.center().distance_to(_from) > 0.35 or not _seek.claim(&"above"):
		_f.solid(true)
		return _choose()
	thing = _seek
	_seek = null
	thing.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	thing.freeze = true
	thing.collision_layer = 0
	_from = thing.center()
	_turn = thing.global_basis.get_rotation_quaternion()
	Sfx.play(&"paw", _from, 4.0, 0.7)
	_begin(LIFTS)


func _hold() -> void:
	if not is_instance_valid(thing): return
	var at := (_f.tip(0) + _f.tip(1)) * 0.5 + Vector3.DOWN * _below
	var b := Basis(_turn)
	thing.global_transform = Transform3D(b, at - b * thing.look.box.get_center())


func _pinch(at: Vector3, rub := 0.0) -> void:
	for i in 2: _f.to(i, at + Vector3(0.05 * rub * Fingers._side_of(i), 0.04 * rub * Fingers._side_of(i), Fingers._side_of(i) * (_half(thing) + Finger.TIP * 0.86)))


func _lifts(_cat: Cat) -> void:
	var up := smoothstep(0.0, 0.8, time)
	_below = Finger.TIP * 0.75 * (1.0 - up)          # they do not go into the cushion for it, it hangs between the lowest skin
	_pinch(_from + Vector3(-0.35, 1.05, 0.0) * up + Vector3.UP * _below)
	_hold()
	if time > 0.85:
		_begin(THINKS)
		Loud.say(_part.mouth, HM.pick_random(), &"calm", true)


## They rub it between them. Then they know.
func _thinks(cat: Cat) -> void:
	var rub := sin(time * 8.0) * smoothstep(0.2, 0.5, time) * smoothstep(1.9, 1.6, time)
	_turn = Quaternion(Vector3.FORWARD, rub * 0.05) * _turn
	_pinch(_from + Vector3(-0.35, 1.05, 0.0), rub)
	_hold()
	if time < 2.3: return
	var at := thing.center()
	if thing.kind in EEK:
		Sfx.play(&"gasp", _part.mouth.global_position, 14.0, 0.6)
		Loud.say(_part.mouth, SCREAM.pick_random(), &"surprised")
		var p := thing
		_let_go()
		p.touch(&"cat" if _gift else &"")
		p.linear_velocity = Vector3(randf_range(5.0, 7.0), 4.5, randf_range(-1.5, 1.5))
		p.angular_velocity = Vector3(5, 3, 9)
		Bus.trick.emit(&"under_scream", "Not a sock", 50 if _gift else 25, at)
		cat.camera.kick(0.25)
		_f.shake(1.0)
		_end(&"scream", true)
	elif GLAD.has(thing.kind):
		Loud.say(_part.mouth, "OH! THERE you are! blah %s!" % GLAD[thing.kind], &"happy")
		Bus.trick.emit(&"under_found", "Lost and found", 40 if _gift else 15, at)
		_end(&"glad")
	else:
		Loud.say(_part.mouth, NOT.pick_random(), &"sigh", true)
		_let_go()
		_f.solid(true)
		_choose()


func _let_go() -> void:
	if is_instance_valid(thing): thing.unclaim(&"above")
	thing = null


## What they have taken with them lies in its old place again. A thing of the house, or one whose place is gone, lies below the sleeve.
func _give_back() -> void:
	if not is_instance_valid(thing): return
	var p := thing
	_let_go()
	var home := p.home if _part.under.BOX.has_point(p.home.origin) else Transform3D(p.global_basis, Vector3(22.9, Fingers.TOP + 0.25, 0.4))
	p.global_transform = home
	p.linear_velocity = Vector3.ZERO
	p.angular_velocity = Vector3.ZERO
	p.reset_physics_interpolation()
	p.sleeping = false
	if result == &"glad": _part.took.emit(p)


# --- the cat ---

## A cheek at a fingertip. They hold still for it. near: the finger.
func rub(cat: Cat) -> bool:
	if not phase in [WALKS, TAPS] or cat.mode != Cat.Mode.GROUND: return false
	var i := 0 if cat.global_position.distance_to(_f.tip(0)) < cat.global_position.distance_to(_f.tip(1)) else 1
	var off := cat.global_position - _f.tip(i)
	off.y = 0.0
	if off.length() > 0.85: return false
	for k in 2: _f.step(k, _f.stand(_f._at[k].x, _f._at[k].z), 0.0, 0.1)
	_cheek = CheekRub.new(cat)
	_part.add_child(_cheek)
	var n := off.normalized()
	if not _cheek.start({"id": &"finger", "body": _f.fingers[i], "point": _f.tip(i) + n * Finger.TIP, "normal": n}):
		_drop_cheek()
		return false
	_begin(RUBS)
	return true


func _rubs(cat: Cat, dt: float) -> void:
	if time < 1.6 and _cheek and _cheek.step(dt): return
	_drop_cheek()
	Bus.cute.emit(&"rub", cat.global_position, 0.6)
	_begin_stroke()


func _drop_cheek() -> void:
	if _cheek:
		_cheek.stop()
		_cheek.queue_free()
	_cheek = null


func _begin_stroke() -> void:
	_begin(STROKES)
	strokes = 0
	_f.solid(false)
	Loud.say(_part.mouth, FUR.pick_random(), &"surprised")


## One fingertip, much too big, from the ears to the tail. Three times, and clumsily.
func _strokes(cat: Cat, before: float) -> void:
	const FIND := 0.9
	const LONG := 1.15
	var back := cat.global_position + Vector3.UP * (0.235 + Finger.TIP * 0.90)
	var ahead := cat.ahead()
	var i := 0
	var j := 1
	var rest := back - ahead * 0.10 + Vector3(-0.25, 0.75, 0.0) + Vector3.BACK * 0.45
	_f.to(j, _f._at[j].lerp(rest, 0.09))
	if time < FIND:
		_f.to(i, _f._at[i].lerp(back + ahead * 0.22 + Vector3.UP * 0.25 * (1.0 - time / FIND), 0.13))
		return
	var u := fposmod(time - FIND, LONG) / LONG
	var n := int((time - FIND) / LONG)
	if n > strokes:
		strokes = n
		Sfx.play(&"rustle", back, 16.0, 0.6)
	var along := lerpf(0.24, -0.36, smoothstep(0.0, 0.72, u))
	var up := 0.0 if u < 0.72 else 0.34 * sin((u - 0.72) / 0.28 * PI)
	if u > 0.72: along = lerpf(-0.36, 0.24, smoothstep(0.72, 1.0, u))
	_f.to(i, _f._at[i].lerp(back + ahead * along + cat.global_basis.x * sin(time * 4.1) * 0.05 + Vector3.UP * up, 0.35))
	var m := cat.get_node_or_null(^"Motion") as CatMotion
	if m: m.mood_happy = maxf(m.mood_happy, 0.9)
	CatSounds.content = 1.0
	if u < 0.72: cat.draw_crouch = maxf(cat.draw_crouch, 0.55)
	if before < FIND + LONG and time >= FIND + LONG: Loud.say(_part.mouth, GOOD.pick_random(), &"baby_talk")
	if cat.velocity.length() > 0.6 or cat.mode != Cat.Mode.GROUND:
		CatSounds.content = -1.0
		_end(&"stroke" if strokes >= 1 else &"nothing")
		return
	if strokes < 3: return
	CatSounds.content = -1.0
	Bus.cute.emit(&"pet", cat.global_position, 1.0)
	Bus.trick.emit(&"under_stroke", "Clumsy, but nice", 55, cat.global_position)
	_end(&"stroke")


## A paw. They are gone before one can blink.
func batted(at: Vector3) -> void:
	if phase in [LEAVES, COMES] or _f.out < 0.9: return
	_drop_cheek()
	Loud.say(_part.mouth, BITTEN.pick_random(), &"scold")
	Bus.trick.emit(&"under_bat", "En garde", 30, at)
	_f.shake(1.0)
	_end(&"bat", true)


func blown() -> void:
	if phase in [LEAVES, COMES] or _f.out < 0.9: return
	_drop_cheek()
	Loud.say(_part.mouth, CATCHING.pick_random(), &"worried")
	Bus.trick.emit(&"under_catching", "It is catching", 35, _f.middle())
	_f.shake(1.0)
	_end(&"sneeze", true)
	_part.get_tree().create_timer(1.5).timeout.connect(func() -> void: if _part.is_physics_processing(): Sfx.play(&"sneeze_human", _part.mouth.global_position, 20.0, 0.55))


# --- the end ---

func _end(how: StringName, fast := false) -> void:
	if phase == LEAVES: return
	result = how
	if how != &"glad": _let_go()
	if how == &"nothing": Loud.say(_part.mouth, NOTHING.pick_random(), &"sigh", true)
	_f.solid(false)
	_f.pull_back(fast)
	_begin(LEAVES)


func stop() -> void:
	_drop_cheek()
	if is_instance_valid(thing): _give_back()
	if phase == STROKES: CatSounds.content = -1.0
	_f.away()
	_begin(COMES)
	result = &""
	if World.cat: (World.cat as Cat).attention = null
