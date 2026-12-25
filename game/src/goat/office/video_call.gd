class_name VideoCall
extends Node3D
## The video call on the desk screen. Six people in small windows talk about numbers until a cat is in the picture. Then nobody works any more.
## Robin has one every day at ten. At other times somebody calls when the cat is in the office: any paw on the keys takes the call, and so does the green key at the upper right at any time.
## Four buttons on the screen lie over the four quarters of the keyboard, front paws press them: mute, another background, share the screen, raise a hand (and then meow).
##   VideoCall.now   on, seen_for (seconds of cat in this call), present (calls with a cat in this life)    join(by_cat)   leave(why)   press(button)   gasp(kind)
##   signals began, ended(why), pressed(button), noticed(what)

signal began(by_cat: bool)
signal ended(why: StringName)
signal pressed(button: StringName)
signal noticed(what: StringName)

enum {BORED, SMILE, AWW, SHOCK, LAUGH, WAITS, DEAF, SAD}
enum {BOSS, FROZEN, EATS, DOG, BALD, INES}
const BUTTONS: Array[StringName] = [&"mute", &"back", &"share", &"hand"]
const NAMES := ["gloria", "tom", "bo", "priya", "otto", "ines", "robin"]
const VOICES := [{"size": 0.98, "base": 188.0}, {"size": 0.90, "base": 118.0}, {"size": 0.84, "base": 98.0}, {"size": 1.08, "base": 222.0}, {"size": 0.87, "base": 136.0}, {"size": 1.03, "base": 204.0}]
const RINGS := 21.0              ## seconds until they give up
const COUNTS := 9.0              ## seconds of cat until the call is hers
const VIEW := Vector2(-0.52, 0.50)               ## for the camera: metres farther away, steepness
const LONELY := 16.0             ## seconds without anybody before the lens until they go

const WORK := ["the numbers for the third quarter, by friday.", "i think we should put a pin in that.", "can everybody see my screen?", "let us circle back on the budget.", "as i said in my last letter,", "there is a small problem with the big problem."]
const FIRST := [[BOSS, "WAIT. IS that a CAT?"], [DOG, "OH! A KITTY!"], [EATS, "LOOK! A CAT!"]]
const LOVE := ["HELLO KITTY!", "GOOD KITTY. GOOD KITTY.", "COME HERE, SMOKEY!", "OH, LOOK at the KITTY!", "WHO is a GOOD KITTY?"]
const BEHIND := [[BOSS, "THAT is... the OTHER END."], [BALD, "OH. OH NO."], [EATS, "I am EATING!"]]
const TAIL := [[BALD, "WHO switched off the LIGHT?"], [BOSS, "I see... a SNAKE?"], [EATS, "IS that a DUSTER?"]]
const EYE := [[DOG, "HELLO, big EYE!"], [BOSS, "It LOOKS into my SOUL."], [INES, "SO CLOSE!"]]
const ASLEEP := [[BOSS, "SHH. everybody WHISPER."], [DOG, "It SLEEPS. NOBODY MOVE."]]
const GONE := [[BOSS, "WHERE is the KITTY?"], [EATS, "COME BACK, KITTY!"], [DOG, "I MISS the CAT."]]
const MUTED := [[BOSS, "YOU are on MUTE."], [BALD, "MUTE! YOU are on MUTE!"], [EATS, "we can NOT HEAR you!"]]
const DUCKS := [[BOSS, "IS that... THIRTY NINE?"], [BALD, "WHY? WHY?"], [EATS, "I WANT one."]]
const BEACH := [[BOSS, "ARE you on a BEACH?"], [EATS, "TAKE ME with you."], [BALD, "HALF of you is GONE!"]]
const AGREED := [[BOSS, "GOOD point. VERY GOOD."], [BALD, "YES. WHAT the CAT SAID."], [DOG, "FINALLY somebody SAYS it."]]
const BYE := [[BOSS, "same time TOMORROW. BRING the CAT."], [EATS, "BYE, KITTY!"]]

static var now: VideoCall

var on := false
var by_cat := false              ## the cat has taken this call
var ringing := 0.0
var age := 0.0                   ## seconds of this call
var seen_for := 0.0
var counted := false
var present := 0
var last_end: StringName = &""
var muted := false
var hand := 0.0
var sharing := 0.0
var back := 0
var view: CallView
var heads: Array[Node3D] = []    ## one node for each voice
var moods := [0, 0, 0, 0, 0, 0]
var for_robin: Array[StringName] = []      ## what has happened, for the scene of Robin
var _kb: TypingCat
var _until := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var _talk := PackedFloat32Array([0, 0, 0, 0, 0, 0])
var _lines: Array = []           ## [seconds, who, words, mood of the voice]
var _pause := 0.0                ## nobody speaks before this is over
var _said := {}
var _here := 0.0
var _pin := 0.0
var _what: StringName = &""
var _what_for := 0.0
var _empty := 0.0
var _absent := 0.0
var _idle := 3.0
var _ring_in := 50.0
var _clap := 0.0
var _dog := 0.0
var _dog_for := 0.0
var _dip := 0.0
var _cam5 := false
var _froze := 1.0
var _key := -1
var _again := {}
var _ring_sound := 0
var _key_light: StandardMaterial3D
var _tried := false              ## Robin has spoken while nobody could hear it
var _going := 0.0
var _tick := 0.0
var _doze := 0.0
var _nr := 0                     ## what was planned in the last call does not happen in this one


static func steps() -> Array:
	return [{"at": 746, "name": "Waiting for the others to join", "run": func() -> void:
		if TypingCat.now == null or Office.me == null or World.cat == null: return
		var c := VideoCall.new()
		c._kb = TypingCat.now
		Office.me.add_child(c)}]


func _init() -> void:
	name = "VideoCall"
	now = self


func _ready() -> void:
	view = CallView.new()
	add_child(view)
	for i in 6:
		var n := Node3D.new()
		n.name = "Voice%d" % i
		add_child(n)
		n.global_position = Vector3(4.90 + 0.14 * (i % 3), 1.10 + 0.14 * (1 - i / 3), -4.72)
		heads.append(n)
	_tell("lens", view.texture())
	_names()
	_green_key()
	_kb.call_ = self
	Bus.cat_meowed.connect(_on_meow)
	Bus.human_said.connect(_on_said)
	Bus.trick.connect(_on_trick)
	Bus.human_slipped.connect(func(_c: StringName, _d: Array, at: Vector3) -> void: if on and _in_office(at): _pratfall())
	Bus.state_changed.connect(func(s: StringName) -> void: if s in [&"title", &"diary"]: leave(&"off"))
	Bus.spells_end.connect(func(why: StringName) -> void: if why in [&"bath_day", &"vet", &"title", &"quit"]: leave(&"off"))
	if TypingCat.laptop: TypingCat.laptop._lid.shut.connect(func() -> void: leave(&"lid"))          # the big screen hangs on the laptop beside it
	var pat := World.cat.get_node_or_null(^"Paw") as CatPaw
	if pat: pat.swatted.connect(func(_what_: Node, at: Vector3) -> void: _swat(at))
	Office.keep("call", self)
	_draw()


func _exit_tree() -> void:
	if now == self: now = null
	for h in heads: Voice.hush(h)


func _tell(what: String, to: Variant) -> void: _kb._mat.set_shader_parameter(what, to)


func _names() -> void:
	var i := Image.create(8, 7, false, Image.FORMAT_R8)
	for row in 7:
		var w: String = label(row)
		for k in mini(w.length(), 8): i.set_pixel(k, row, Color8(maxi(TypingCat.LETTERS.find(w[k]), 0), 0, 0))
	_tell("names", ImageTexture.create_from_image(i))


## Since the cat is the boss, the boss is not the boss any more.
func label(row: int) -> String:
	var boss := CatBoss.is_boss()
	if row == BOSS: return "ex-boss" if boss else "boss"
	if row == 6 and boss: return "boss"
	return NAMES[row]


## The key at the upper right takes a call at any time. It shines while somebody calls.
func _green_key() -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.0185, 0.0040, 0.0195)
	m.mesh = b
	_key_light = StandardMaterial3D.new()
	_key_light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_key_light.albedo_color = Color(0.10, 0.42, 0.18)
	_key_light.emission_enabled = true
	_key_light.emission = Color(0.12, 0.9, 0.3)
	_key_light.emission_energy_multiplier = 0.02
	m.material_override = _key_light
	_kb._keys.add_child(m)
	m.position = Vector3(0.1538, 0.0212, -0.046)


# =====================================================================  paws, from TypingCat

## True: the call has used the step.
func paw(i: int, at: Vector3) -> bool:
	var q := _kb._keys.global_transform.affine_inverse() * at
	if not on:
		if ringing <= 0.0 and not (q.x > 0.135 and q.z < -0.028): return false
		Sfx.play(&"key", at)
		join(true)
		return true
	Sfx.play(&"key", at)
	if i & 1 == 0 or age < 0.8: return true          # the hind paws only come along
	press(clampi(int((q.x / 0.175 + 1.0) * 2.0), 0, 3))
	return true


func lift(_i: int) -> void: pass


## 0 mute 1 background 2 share 3 hand
func press(b: int) -> void:
	if not on: return
	_key = b
	get_tree().create_timer(0.35).timeout.connect(func() -> void: if _key == b: _key = -1)
	if _again.get(b, 0.0) > age: return
	_again[b] = age + 0.7
	match b:
		0:
			muted = not muted
			_tried = false
			Sfx.play(&"call_mute", _kb._keys.global_position)
			if muted: for_robin.append(&"muted")
		1:
			back = (back + 1) % 3
			Sfx.play(&"mouse_click", _kb._keys.global_position, 4.0)
			if back > 0:
				all(LAUGH if back == 1 else SMILE, 2.6)
				if back == 1: line_of(BEACH, &"surprised", 0.4)
		2:
			sharing = 0.0 if sharing > 0.0 else 7.0
			Sfx.play(&"mouse_click", _kb._keys.global_position, 4.0)
			if sharing > 0.0:
				var g := OrderShop.now.next_of(0) if OrderShop.now else &""
				_tell("goods", Vector3(float(OrderShop.GOODS[g].nr) if g != &"" else 1.0, 0, 0))
				all(SHOCK, 1.8)
				Sfx.play(&"call_ooh", heads[BOSS].global_position)
				line_of(DUCKS, &"surprised", 1.3)
				_after(3.2, func() -> void: if sharing > 0.0: laugh(2.5))
				for_robin.append(&"share")
				if _once(&"share"): Bus.mischief.emit(&"call_share", _kb, 12, _kb.global_position)
		3:
			hand = 0.0 if hand > 0.0 else 9.0
			sharing = 0.0
			if hand > 0.0:
				Sfx.play(&"call_hand", _kb._keys.global_position)
				_lines.clear()
				for h in heads: Voice.hush(h)
				all(WAITS, 9.0)
				_pause = 1.1
				_say(1.1, BOSS, "YES, SMOKEY?", &"calm")
	pressed.emit(BUTTONS[b])


# =====================================================================  the call

func ring() -> void:
	if on or ringing > 0.0: return
	ringing = RINGS
	_ring_sound = 0


func join(cat_did: bool) -> void:
	if on or World.state != &"playing": return
	on = true
	_nr += 1
	by_cat = cat_did
	ringing = 0.0
	age = 0.0
	seen_for = 0.0
	counted = false
	muted = false
	hand = 0.0
	sharing = 0.0
	back = 0
	_here = 0.0
	_pin = 0.0
	_what = &""
	_what_for = 0.0
	_empty = 0.0
	_absent = 0.0
	_idle = 3.0
	_clap = 0.0
	_dog = 0.0
	_dog_for = 0.0
	_dip = 0.0
	_cam5 = false
	_key = -1
	_going = 0.0
	_pause = 0.0
	_said.clear()
	_again.clear()
	_lines.clear()
	for_robin.clear()
	moods = [0, 0, 0, 0, 0, 0]
	_until = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	if _kb.page: _kb.page.shut()
	_names()
	Sfx.play(&"call_join", heads[BOSS].global_position)
	if cat_did: Bus.mischief.emit(&"call", _kb, 5, _kb.global_position)
	if CatBoss.is_boss() and cat_did:
		_say(0.9, BOSS, "GOOD morning, BOSS!", &"happy")
		_after(1.0, func() -> void: clap(2.0))
	_draw()
	began.emit(cat_did)


func leave(why: StringName = &"end") -> void:
	ringing = 0.0
	if not on: return
	on = false
	last_end = why
	view.rest()
	_no_dog()
	_ask_for_a_view()
	_lines.clear()
	for h in heads: Voice.hush(h)
	if why != &"off": Sfx.play(&"call_leave", heads[BOSS].global_position)
	_ring_in = randf_range(150.0, 260.0)
	_draw()
	ended.emit(why)


## Good-bye, and then it is over.
func finish() -> void:
	if not on or _going > 0.0: return
	_going = 2.6
	_lines.clear()
	line_of(BYE, &"happy", 0.0)
	all(SMILE if seen_for < 3.0 else SAD, 3.0)


## Called by the keyboard in every tick of the physics. True: the screen belongs to the call.
func tick(dt: float) -> bool:
	if World.state != &"playing": return on
	_tick += dt
	if not on:
		_wait_for_a_call(dt)
		return false
	age += dt
	_here = minf(_here + dt * 5.0, 6.0)
	view.tick(dt)
	_ask_for_a_view()
	_watch(dt)
	_speak(dt)
	hand = maxf(hand - dt, 0.0)
	sharing = maxf(sharing - dt, 0.0)
	_clap = maxf(_clap - dt, 0.0)
	_dog_for -= dt
	if _dog_for <= 0.0 and _dog == 2.0: _no_dog()
	if _dog_for <= 0.0: _dog = 1.0 if view.what != &"" else 0.0
	_dip = lerpf(_dip, 1.0 if moods[BALD] in [AWW, SHOCK, LAUGH] else 0.42 if moods[BALD] == WAITS else 0.0, 1.0 - exp(-dt * 7.0))
	_pin = move_toward(_pin, 1.0 if sharing > 0.0 or hand > 0.0 or _what_for > 0.7 or _empty > 0.0 and _empty < 3.0 and seen_for > 1.0 else 0.0, dt * 2.2)
	for i in 6: if age > _until[i]: moods[i] = BORED if view.what == &"" and seen_for < 1.0 else SAD if _empty > 3.0 and seen_for > 1.0 else SMILE if view.what != &"" else BORED
	if _going > 0.0:
		_going -= dt
		if _going <= 0.0:
			leave()
			return false
	_draw()
	return true


func _wait_for_a_call(dt: float) -> void:
	if ringing > 0.0:
		ringing -= dt
		if ringing <= 0.0: _ring_in = randf_range(120.0, 200.0)
		elif int(ringing / 3.4) != int((ringing + dt) / 3.4) or ringing + dt >= RINGS:
			Sfx.play(&"call_ring", heads[BOSS].global_position)
			World.noise(heads[BOSS].global_position, 0.3, &"phone", self)
		_tell("ring", smoothstep(0.0, 0.4, ringing) * smoothstep(RINGS, RINGS - 0.5, ringing))
		_key_light.emission_energy_multiplier = 0.2 + 0.9 * absf(sin(ringing * 4.5)) if ringing > 0.0 else 0.02
		return
	_doze += dt
	if _doze < 0.25: return                      # nobody calls: four looks a second are enough
	dt = _doze
	_doze = 0.0
	var cat := World.cat as Cat
	if cat == null or not _in_office(cat.global_position): return
	_ring_in -= dt
	var h: float = World.clock.hour
	if _ring_in <= 0.0 and h > 8.0 and h < 18.0 and cat.pose != &"sleep" and not _kb_busy(): ring()


func _kb_busy() -> bool: return _kb.page != null and _kb.page.on


## The faces are small. While the cat is at the keyboard and looks at them, the eye of the player comes nearer and higher, so that they are above the cat and not behind it.
func _ask_for_a_view() -> void:
	var cat := World.cat as Cat
	var there: bool = on and cat.mode == Cat.Mode.GROUND and cat.global_position.y > 0.7 and cat.global_position.distance_to(_kb._keys.global_position) < 0.55 and World.cam is CatCamera and absf(angle_difference((World.cam as CatCamera).yaw, 0.0)) < 1.1
	if there: cat.set_meta(&"taste", VIEW)
	elif cat.has_meta(&"taste"): cat.remove_meta(&"taste")


## What is before the lens, and what they think of it.
func _watch(dt: float) -> void:
	var w := view.what
	if w == _what: _what_for = _what_for + dt if w != &"" else 0.0
	elif (w == &"") == (_what == &""):
		_what = w
		if _what_for > 0.7: _what_for = 0.35            # another end of the same cat
	else:
		_what = w
		_what_for = 0.0
	if w != &"":
		seen_for += dt
		_empty = 0.0
		if _what_for > 0.3 and age > 1.4: _notice(w)
	else: _empty += dt
	if _empty > 3.5 and seen_for > 2.0 and _going <= 0.0 and _once(&"gone"):
		line_of(GONE, &"sad", 0.0)
		Sfx.play(&"dog_whine", heads[DOG].global_position, -4.0)
	_absent = 0.0 if w != &"" or view.robin_there else _absent + dt
	if _absent > LONELY: finish()
	if not counted and seen_for > COUNTS and age > 14.0:
		counted = true
		present += 1
		Toys.trick(&"call", "Hostile takeover", 50, heads[BOSS].global_position)
		CatBoss.after(present)


func _notice(w: StringName) -> void:
	if not _once(w, 11.0): return
	noticed.emit(w)
	for_robin.append(w)
	match w:
		&"cat":
			if _once(&"first"):
				all(AWW, 3.4)
				Sfx.play(&"call_aww", heads[BOSS].global_position)
				line_of(FIRST, &"surprised", 1.5)
				_after(1.2, func() -> void: if on and not _cam5: _camera_on())
			else:
				all(AWW, 2.4)
				line_of(LOVE.map(func(l: String) -> Array: return [[BOSS, EATS, DOG, INES].pick_random(), l]), &"baby_talk", 0.3)
		&"eye":
			_once(&"first")
			all(AWW, 3.0)
			Sfx.play(&"call_aww", heads[BOSS].global_position)
			line_of(EYE, &"baby_talk", 1.3)
		&"behind":
			_once(&"first")
			all(SHOCK, 1.4)
			Sfx.play(&"call_ooh", heads[BOSS].global_position)
			line_of(BEHIND, &"surprised", 1.0)
			_after(1.6, func() -> void: laugh(2.6))
		&"tail":
			_once(&"first")
			all(SHOCK, 1.6)
			line_of(TAIL, &"surprised", 0.2)
		&"sleep":
			all(AWW, 6.0)
			_lines.clear()
			line_of(ASLEEP, &"whisper", 0.2)


## The one without a camera has a camera after all.
func _camera_on() -> void:
	_cam5 = true
	Sfx.play(&"mouse_click", heads[INES].global_position, 0.0)
	moods[INES] = AWW
	_until[INES] = age + 3.0


# =====================================================================  what else they hear and see

static func _in_office(at: Vector3) -> bool: return Plan.room_at(at) == &"office"


func _on_meow(_kind: StringName, at: Vector3) -> void:
	if not on or at.distance_to(CallView.LENS) > 4.5: return
	if muted:
		all(DEAF, 2.4)
		_say(0.7, BOSS, "KITTY? we can NOT HEAR the KITTY.", &"worried")
		return
	if hand > 0.0:
		hand = 0.0
		all(LAUGH, 1.0)
		_lines.clear()
		Voice.hush(heads[BOSS])
		clap(3.2)
		line_of(AGREED, &"happy", 1.0)
		if _once(&"agreed"): Bus.mischief.emit(&"call_voice", _kb, 10, _kb.global_position)
		return
	all(AWW, 2.0)
	_bark()
	if _once(&"meow", 5.0): Sfx.play(&"call_aww", heads[BOSS].global_position, -3.0)


## There is a dog in the television of Robin, and it looks at me.
func _bark() -> void:
	_dog = 2.0
	_dog_for = 1.3
	Sfx.play(&"dog_woof", heads[DOG].global_position)
	var cat := World.cat as Cat
	if view.what == &"" or not cat.mode == Cat.Mode.GROUND: return
	cat.look(&"call", {"puff": 0.45, "pupil": 1.0})
	if cat.attention == null: cat.attention = heads[DOG]


func _no_dog() -> void:
	var cat := World.cat as Cat
	if not is_instance_valid(cat): return
	cat.look(&"call", {})
	if is_same(cat.attention, heads[DOG]): cat.attention = null


## A paw against the glass: whoever sits there ducks.
func _swat(at: Vector3) -> void:
	if not on or absf(at.z + 4.732) > 0.12 or absf(at.x - 5.04) > 0.29 or absf(at.y - 1.175) > 0.17: return
	var x := (at.x - 5.04) / 0.545 + 0.5
	var i := clampi(int(x * 6.0), 0, 5) if _pin > 0.5 else clampi(int(x * 3.0), 0, 2) + (3 if at.y < 1.19 else 0)
	moods[i] = SHOCK
	_until[i] = age + 1.5
	if i == DOG:
		_dog = 0.0
		_dog_for = 3.0
		Sfx.play(&"dog_whine", heads[DOG].global_position)
	elif _lines.is_empty() and _once(&"ow", 3.0): _say(0.2, i if i != FROZEN else BOSS, ["OW! HEY!", "NOT the NOSE!", "OH! CLAWS!"].pick_random(), &"surprised")


func _on_said(_w: String, _m: StringName, at: Vector3) -> void:
	if not on or World.human == null or at.distance_to((World.human as Human).mouth.global_position) > 0.15 or not _in_office(World.human.global_position): return          # the six speak too
	_pause = maxf(_pause, 1.6)
	if muted:
		all(DEAF, 3.0)
		line_of(MUTED, &"calm", 2.0)
		if not _tried:
			_tried = true
			Toys.trick(&"mute", "You are on mute", 30, heads[BOSS].global_position)


## Whatever happens in the office happens before an audience.
func _on_trick(id: StringName, _w: String, points: int, at: Vector3) -> void:
	if not on or id in [&"call", &"mute", &"promoted"] or not _in_office(at): return
	if points >= 60:
		all(SHOCK, 1.0)
		Sfx.play(&"call_ooh", heads[BOSS].global_position)
		_after(1.0, func() -> void: clap(3.0))
	elif _once(&"trick", 4.0): clap(2.6)


## Robin falls. Nobody says anything for a long time.
func _pratfall() -> void:
	_lines.clear()
	_clap = 0.0
	for h in heads: Voice.hush(h)
	all(SHOCK, 3.0)
	_pause = 2.6
	_say(2.6, BALD, "YOU are NOT MUTED." if not muted else "YOU ARE MUTED.", &"calm")
	_after(4.2, func() -> void: laugh(2.4))
	_froze += 1.0


func clap(seconds: float) -> void:
	if not on: return
	_clap = seconds
	all(LAUGH, seconds)
	_froze += 1.0
	Sfx.play(&"call_applause", heads[BOSS].global_position)


func laugh(seconds: float) -> void:
	if not on: return
	all(LAUGH, seconds)
	Sfx.play(&"giggle", heads[INES].global_position, -6.0, 1.1)
	Sfx.play(&"laugh", heads[EATS].global_position, -7.0, 0.8)


# =====================================================================  faces and voices

## Everybody, one after the other, because people are not a choir.
func all(m: int, seconds: float) -> void:
	for i in 6:
		_after(0.0 if i == 0 else randf_range(0.0, 0.32), func() -> void:
			moods[i] = m
			_until[i] = age + seconds)
	_froze += 1.0


func _after(s: float, what: Callable) -> void:
	if s <= 0.0:
		what.call()
		return
	var mine := _nr
	get_tree().create_timer(s, false, true).timeout.connect(func() -> void: if on and _nr == mine: what.call())


## True once in every so many seconds, 0: once in a call.
func _once(what: StringName, seconds := 0.0) -> bool:
	if _said.has(what) and (seconds <= 0.0 or age - _said[what] < seconds): return false
	_said[what] = age
	return true


func line_of(list: Array, m: StringName, s: float) -> void:
	var l: Array = list.pick_random()
	_say(s, l[0], l[1], m)


func _say(s: float, who: int, words: String, m: StringName) -> void:
	if _lines.size() >= 2: _lines.pop_back()
	_lines.append([age + s, who, words, m])


func _speaks() -> bool:
	for h in heads: if Voice.speaks(h): return true
	return false


func _speak(dt: float) -> void:
	_pause -= dt
	for i in 6: _talk[i] = Voice.mouth(heads[i])
	if not _lines.is_empty() and age >= _lines[0][0] and _pause <= 0.0 and not _speaks():
		var l: Array = _lines.pop_front()
		var words: String = String(l[2]).replace("SMOKEY", str(Cfg.v("game/cat_name")).to_upper())
		var how: Dictionary = VOICES[l[1]].duplicate()
		how["dull"] = true
		if l[1] == INES and not _cam5: _camera_on()
		_pause = Voice.say(words, l[3], heads[l[1]], 3.0, how) + 0.25
		Bus.human_said.emit(MindWords.heard(words), l[3], heads[l[1]].global_position)
		return
	_idle -= dt
	if _idle > 0.0 or not _lines.is_empty() or _pause > 0.0 or _going > 0.0 or hand > 0.0: return
	_idle = randf_range(3.0, 6.0) if view.what == &"" else randf_range(5.0, 10.0)
	if view.what == &"sleep": return
	if view.what != &"":
		if randf() < 0.6: _say(0.0, [BOSS, EATS, DOG, INES, BALD].pick_random(), LOVE.pick_random(), &"baby_talk")
		else: _bark()
	elif seen_for < 1.0 and age > 2.0: _say(0.0, [BOSS, BALD, EATS].pick_random(), WORK.pick_random(), &"busy")
	if randf() < 0.3: Sfx.play(&"call_munch", heads[EATS].global_position)


func _draw() -> void:
	_tell("call", 1.0 if on else 0.0)
	_tell("ring", 0.0)
	_key_light.emission_energy_multiplier = 0.35 if on else 0.02
	if not on: return
	var m := PackedFloat32Array()
	var h := PackedFloat32Array()
	for i in 6:
		m.append(float(moods[i]))
		h.append(1.0 if _here > i else 0.0)
	_tell("mood", m)
	_tell("here", h)
	_tell("talk", _talk)
	_tell("pin", _pin)
	_tell("look", Vector2(0.6 * sin(_tick * 0.8), 0.2) if _pin < 0.5 else Vector2(0.2 * sin(_tick * 1.3), -1.0))
	_tell("clap", clampf(_clap * 3.0, 0.0, 1.0))
	_tell("dog", _dog)
	_tell("dip", _dip)
	_tell("cam5", 1.0 if _cam5 else 0.0)
	_tell("froze", _froze)
	_tell("muted", 1.0 if muted else 0.0)
	_tell("hand", 1.0 if hand > 0.0 else 0.0)
	_tell("back", float(back))
	_tell("share", 1.0 if sharing > 0.0 else 0.0)
	_tell("key", float(_key))
	if back > 0: _tell("body", view.places)


func pack() -> Dictionary: return {"present": present}


func unpack(d: Dictionary) -> void:
	leave(&"off")
	present = int(d.get("present", 0))
	_ring_in = 50.0
	_names()
