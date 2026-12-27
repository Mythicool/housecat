extends RefCounted
## The scene of the great eye. Cloth rustles, a knee knocks, a torch goes on, and an eye looks through the crack. It searches where the noise was, and there are four ways to end it:
##   hidden   the beam never finds the cat                                   cushion  it finds something, and that something does not move at all
##   love     the cat looks up and blinks slowly, and the eye blinks back    dust     a sneeze goes straight up into it
## Who runs about in the light is only looked at ("lost"): it is never a punishment.
##   phase: COMES SEARCH PASSED BACK STARE ENDS        result: how it ended

const Loud := preload("res://src/under/above/loud.gd")
const Lean := preload("res://src/under/above/lean.gd")
const Cloud := preload("res://src/under/sneeze/cloud.gd")

enum { COMES, SEARCH, PASSED, BACK, STARE, ENDS }

const FLOOR := 0.5
const BAYS: Array[float] = [23.1, 29.1, 35.1, 41.1, 47.1]          ## x where eye and torch have room between two beams
const TURNS := 5                 ## places that it looks at before it comes to where the cat is
const STILL := 3.2               ## seconds without a move: a cushion
const LOVE := 1.0                ## seconds of looking up calmly, then the cat blinks
const LONGEST := 15.0            ## seconds of looking at a cat that does nothing of all that
const DUST_WAY := 0.9            ## seconds until a sneeze has arrived up there

const COMING := ["blah blah there?", "blah. SMOKEY?", "What blah blah down there."]
const SEEN := ["SMOKEY?", "blah... SMOKEY?!"]
const THING := ["Is that... a CUSHION?", "Hm. blah blah CUSHION?"]
const CUSHION := ["My CUSHION. blah blah years.", "NICE. blah. CUSHION."]
const AWW := ["Aww. SMOKEY. blah GOOD.", "Oh. SMOKEY. LOVE blah."]
const OUCH := ["OW! blah! DUST!", "OW. blah. DUST. OW."]
const NOBODY := ["blah blah. MICE.", "Nobody. blah. MICE."]
const LOST := ["SMOKEY! blah blah MY blah!", "How blah blah blah. FINE."]

var phase := COMES
var result: StringName = &""
var time := 0.0                  ## in this phase
var still := 0.0
var love := 0.0
var lean := Lean.new()

var _part: Node3D
var _eye: Node3D
var _ways: Array[Vector3] = []
var _v := Vector3.ZERO           ## speed of the lit patch
var _heard := Vector3.ZERO
var _blinks := 0
var _dust := -1.0
var _found := 0                  ## how often the beam has caught the cat
var _away := 0.0
var _all := 0.0
var _rustles := 0
var _place := [0, 0.0]           ## crack and x of the eye that is about to come
var _last_looks := 0
var _knows := false              ## it has seen the cat move, so that is no cushion any more


func _init(part: Node3D) -> void:
	_part = part
	_eye = part.eye


# --- which crack ---

## The crack from which one sees the cat best: [number, x]. Without a free view the nearest.
static func choose(air: Node, cat: Cat) -> Array:
	var best := [0, 41.1]
	var least := INF
	var head := cat.global_position + Vector3.UP * 0.3
	for i in air.cracks.size():
		var c: Dictionary = air.cracks[i]
		for x in BAYS:
			if x < c.a.x + 2.0 or x > c.b.x - 2.6: continue          # the black lid above the boards begins there
			var cost := Vector2(x - head.x, c.a.z - head.z).length()
			if cost > least: continue
			if not cat.ray(head, Vector3(x, 23.6, c.a.z)).is_empty(): cost += 14.0
			if cost < least:
				least = cost
				best = [i, x]
	return best


# --- from the beginning to the end ---

func start() -> void:
	var cat := World.cat as Cat
	var at := choose(_part.air, cat)
	_begin(COMES)
	result = &""
	_all = 0.0
	_found = 0
	_away = 0.0
	_dust = -1.0
	_blinks = 0
	_rustles = 0
	_heard = cat.global_position
	_part.mouth.global_position = Vector3(at[1] - 2.2, 23.8, _part.air.cracks[at[0]].a.z)
	_eye.crack = at[0]
	_eye.aim = Vector3(at[1] + 3.0, FLOOR, _part.air.cracks[at[0]].a.z)
	_v = Vector3.ZERO
	_place = at


func _begin(p: int) -> void:
	phase = p
	time = 0.0


## Somebody makes a noise below: there it looks next.
func heard(at: Vector3) -> void:
	_heard = at
	if phase == SEARCH: _ways.push_front(at)


func tick(dt: float) -> bool:
	time += dt
	_all += dt
	var cat := World.cat as Cat
	match phase:
		COMES: _comes()
		SEARCH: _search(cat, dt)
		PASSED:
			if time < 0.45: _slide(_eye.aim + _v * 0.5, dt)
			else: _v = Vector3.ZERO
			if time > 1.0:
				_begin(BACK)
				Loud.say(_part.mouth, "blah?", &"surprised")
		BACK:
			_slide(cat.global_position, dt, 2.2)
			_eye.look_to(_eye.aim)
			if _eye.lights(cat.global_position, 0.5) or time > 1.6: _begin_stare(cat)
		STARE: _stare(cat, dt)
		ENDS:
			if time > 2.6 and _eye.here >= 1.0: _eye.leave()
			if time > 2.6 and _eye.here <= 0.0:
				lean.drop()
				return false
	_flying_dust(dt)
	if _eye.visible and phase != ENDS: cat.attention = _eye.place()
	if _eye.visible: lean.lead(_eye.place(), phase == COMES and _eye.here > 0.0 and cat.mode == Cat.Mode.GROUND or (phase == SEARCH and _all < 5.0 or phase == STARE and time < 2.2) and cat.wish.length() < 0.1 or phase == ENDS and time < 1.6 and result in [&"love", &"dust"])
	return true


func _comes() -> void:
	var at: Vector3 = _part.mouth.global_position
	if _rustles == 0:
		_rustles = 1
		Loud.dull(&"cloth", at, 30.0, 0.5, 2500.0)
		Loud.dull(&"sit", at, 20.0, 0.5, 900.0)
	if _rustles == 1 and time > 0.55:
		_rustles = 2
		_part.boards.press(0, at + Vector3(-1.0, 0, 2.0), 0.24)
		Loud.dull(&"knock", at, 18.0, 0.42, 500.0)
		Loud.dull(&"thud_wood", at, 16.0, 0.5, 400.0)
		_part.walk._let_fall(Vector3(at.x, 23.95, at.z + 3.2), 0.7)
		(World.cat as Cat).camera.kick(0.22)
	if _rustles == 2 and time > 1.2:
		_rustles = 3
		_eye.come(_place[0], _place[1])
		Loud.dull(&"beam", at, 24.0, 0.5, 2000.0)
		Loud.dull(&"floor_creak", at, 22.0, 0.5, 2000.0)
	if _rustles == 3 and time > 2.1:
		_rustles = 4
		_eye.wide = 1.0
	if _rustles == 4 and time > 2.7:
		_rustles = 5
		_eye.light(true)
		_eye.pupil = 0.35
	if time > 3.4:
		Loud.say(_part.mouth, COMING.pick_random(), &"calm")
		_plan_ways()
		_begin(SEARCH)


## Around the place of the noise, nearer each time. Where the cat is now comes last.
func _plan_ways() -> void:
	_ways.clear()
	var turn := randf() * TAU
	for i in TURNS:
		var far := lerpf(7.5, 3.4, i / (TURNS - 1.0))
		turn += randf_range(1.7, 2.6)
		_ways.append(_inside(_heard + Vector3(cos(turn), 0, sin(turn)) * far))


static func _inside(p: Vector3) -> Vector3: return Vector3(clampf(p.x, 18.5, 53.5), p.y, clampf(p.z, -27.0, 27.0))


func _search(cat: Cat, dt: float) -> void:
	if _ways.is_empty():
		_end(&"hidden", cat)
		return
	var to: Vector3 = _ways[0]
	_slide(to, dt)
	_eye.look_to(_eye.aim)
	if Vector2(_eye.aim.x - to.x, _eye.aim.z - to.z).length() < 0.9:
		_ways.pop_front()
		if _ways.is_empty() and _last_looks < 2:          # twice right over the cat before it gives up
			_last_looks += 1
			_ways.append(_inside(cat.global_position + Vector3(randf_range(-0.8, 0.8), 0, randf_range(-0.8, 0.8))))
			_ways.append(_inside(cat.global_position + Vector3(randf_range(-6, 6), 0, randf_range(-6, 6))))
	if _sees(cat):
		_found += 1
		_last_looks = 0
		_begin(PASSED)


## The lit patch goes there, with a hand that is not quite calm. It lies on whatever is below, not only on the floor.
func _slide(to: Vector3, dt: float, quick := 1.0) -> void:
	var off: Vector3 = to - _eye.aim
	off.y = 0.0
	var want: Vector3 = off.limit_length(7.0) * 1.9 * quick
	if want.length() < 3.4 * quick and off.length() > 1.0: want = off.normalized() * 3.4 * quick
	_v = _v.lerp(want, 1.0 - exp(-dt * 6.0 * quick))
	var p: Vector3 = _eye.aim + _v * dt + Vector3(sin(_all * 5.1), 0, cos(_all * 4.3)) * 0.004
	var from: Vector3 = _eye.lamp_at()
	p.y = FLOOR
	var hit := (World.cat as Cat).ray(from, p + (p - from).normalized() * 0.2)
	if not hit.is_empty(): p.y = lerpf(_eye.aim.y, clampf((hit.position as Vector3).y, FLOOR, 20.0), 1.0 - exp(-dt * 8.0))
	_eye.aim = p


func _sees(cat: Cat, cone := 0.85) -> bool:
	var at := cat.global_position + Vector3.UP * 0.16
	return _eye.lights(at, cone) and is_free(cat)


## Nothing between the torch and the cat.
func is_free(cat: Cat) -> bool:
	var from: Vector3 = _eye.lamp_at()
	return cat.ray(cat.global_position + Vector3.UP * 0.30, Vector3(from.x, 23.5, from.z)).is_empty()


# --- it has found something ---

func _begin_stare(cat: Cat) -> void:
	_begin(STARE)
	still = 0.0
	love = 0.0
	_blinks = 0
	_away = 0.0
	_eye.wide = 1.22
	_eye.pupil = 0.10
	Bus.thought.emit(["...", "I am a cushion.", "It is looking. At me."].pick_random(), 2.4)
	if cat.velocity.length() > 0.3: _moved()


func _moved() -> void:
	if _knows: return
	_knows = true
	Loud.say(_part.mouth, SEEN.pick_random(), &"surprised")


func _stare(cat: Cat, dt: float) -> void:
	if time > LONGEST:
		_end(&"lost", cat)
		return
	_slide(cat.global_position, dt, 1.5 if cat.velocity.length() < 3.0 else 0.8)
	_eye.look_to(cat.global_position)
	_eye.wide = lerpf(_eye.wide, 1.0, dt * 0.35)
	if _sees(cat, 1.1): _away = 0.0
	else: _away += dt
	if _away > 2.2:
		if _found >= 3 or _all > 45.0: _end(&"lost", cat)
		else:
			_heard = cat.global_position
			_knows = false
			_plan_ways()
			_ways = _ways.slice(2)
			_begin(SEARCH)
		return
	var calm := cat.velocity.length() < 0.12 and cat.mode == Cat.Mode.GROUND and cat.wish.length() < 0.1
	if calm: still += dt
	else:
		if time > 0.5: _moved()
		still = 0.0
		love = 0.0
	var facing := calm and _away == 0.0 and Lean.looks_at(_eye.place())
	if not facing:
		_blinks = 0
		love = 0.0
	if _blinks > 0:
		if _blinks == 1 and love > 1.5:          # the cat has blinked, now the eye
			_blinks = 2
			_eye.blink(true)
			_eye.pupil = 0.75
			Bus.cute.emit(&"slow_blink", cat.global_position, 0.8)
		if _blinks == 2 and love > 3.7: _end(&"love", cat)
		love += dt
		return
	if facing: love += dt
	if love > LOVE:
		_blinks = 1
		love = 0.0
		_blink_of(cat)
		return
	if still > 1.4 and still - dt <= 1.4 and not _knows: Loud.say(_part.mouth, THING.pick_random(), &"worried")
	if still > STILL and not _knows and love <= 0.0: _end(&"cushion", cat)


## The slow blink of a cat: I like you.
static func _blink_of(cat: Cat) -> void:
	var m := cat.get_node_or_null(^"Motion") as CatMotion
	if m == null: return
	m.face._slow = true
	m.face._blink_t = 0.0
	m.face._blink_in = 6.0


# --- dust ---

## A sneeze that points up there. The draught of the hall helps, so it need not hit the crack.
func sneezed(way: Vector3, from: Vector3) -> void:
	if _dust >= 0.0 or phase == ENDS or phase == COMES and _rustles < 4: return
	var to: Vector3 = (_eye.place() - from).normalized()
	if way.y < 0.25 or rad_to_deg(way.angle_to(to)) > 62.0: return
	_dust = 0.0
	Cloud.blow(_part, from, to, 9.0, 1.0)


func _flying_dust(dt: float) -> void:
	if _dust < 0.0: return
	var before := _dust
	_dust += dt
	if before < DUST_WAY and _dust >= DUST_WAY:
		var at: Vector3 = _eye.place()
		Cloud.puff(_part, at + Vector3.DOWN * 0.8, 1.6)
		_eye.squeeze_shut(3.4)
		_end(&"dust", World.cat as Cat)
	if _dust > DUST_WAY + 1.7 and _dust - dt <= DUST_WAY + 1.7: _part.tear.fall(_eye.place())


# --- the end ---

func _end(how: StringName, cat: Cat) -> void:
	if phase == ENDS: return
	_begin(ENDS)
	result = how
	_last_looks = 0
	_knows = false
	cat.attention = null
	var at := cat.global_position
	match how:
		&"hidden":
			Loud.say(_part.mouth, NOBODY.pick_random(), &"sigh")
			Bus.trick.emit(&"under_hide", "Nobody. Mice.", 15, at)
		&"cushion":
			Loud.say(_part.mouth, CUSHION.pick_random(), &"happy")
			Bus.trick.emit(&"under_cushion", "Is that a cushion?", 45, at)
		&"love":
			Loud.say(_part.mouth, AWW.pick_random(), &"baby_talk")
			Bus.trick.emit(&"under_love", "I like you too", 60, at)
		&"dust":
			Loud.say(_part.mouth, OUCH.pick_random(), &"scold")
			Bus.trick.emit(&"under_dust_eye", "Bless your eye", 50, at)
		&"lost": Loud.say(_part.mouth, LOST.pick_random(), &"sigh")
	if how != &"dust": _eye.wide = 0.8


## Everything back at once.
func stop() -> void:
	lean.drop()
	_eye.gone()
	_dust = -1.0
	_last_looks = 0
	_knows = false
	_begin(COMES)
	if World.cat: (World.cat as Cat).attention = null
