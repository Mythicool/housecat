class_name WallHunt
extends Node3D
## Things in the walls. Hold the key of the senses before a bare wall and meow at it: it knocks back, and then fifteen of something run out of it, along skirting boards, over the ceiling, up the curtains, behind vases.
## Nobody can see them, and nobody will believe it. But Smokey can: the head always turns to the nearest one, so the player hunts by watching their own cat, by dust, by a patter and by what trembles.
##   stalk and pounce   on one: "Caught nothing", and one and a half seconds of speed for the next one, which comes along at once
##   meow               they answer with a knock from where they sit, and those on the ceiling above fall down
##   running            frightens them, creeping does not. They like to sit behind vases
## Three minutes, or until all fifteen are caught. The number that was caught is kept as the best hunt of this life (Ghosts). A pause only stops the clock, everything else that ends spells ends the hunt.
## What it has borrowed: the pupils, the eyes and the pace of the cat, and the lamps that Robin has switched on (WallRobin). stop() gives it all back.

signal began
signal caught(count: int)
signal ended(count: int)

const MANY := 15
const LONG := 180.0
const REST := 25.0               ## seconds until the wall answers again
const BARE := 1.7                ## metres from the cat to the wall that it meows at
const HERE := 6                  ## so many of them are in the room of the cat, the others run about in the house
const REACH := 0.36              ## metres from the chest of the cat in a jump
const SWAT := 0.17               ## from a paw
const FRIGHT := 2.3              ## a cat that runs frightens them from here on
const HURRY := 1.45              ## how much faster the cat is after a catch
const HURRY_TIME := 1.5
const ROW := 7.0                 ## seconds in which the next one still counts as one after the other
const WORDS := [["Caught nothing", 35], ["Nothing, twice", 45], ["Three times nothing", 60], ["A whole lot of nothing", 80], ["Nothing can stop you", 100], ["Nothing. Nothing. Nothing", 110]]
const WHO := &"greeble"

var signs := WallSigns.new()
var on := false
var left := 0.0                  ## seconds
var count := 0                   ## caught in this hunt
var things: Array[WallThing] = []
var rest := 0.0
var cost_usec := 0
var _row := 0
var _since := 99.0               ## seconds since the last catch
var _calm := 0.0                 ## seconds since one was near enough to be hunted
var _start := 0.0                ## seconds until they come out of the wall
var _door := Vector2.ZERO        ## where they come out
var _hurry := 0.0
var _think := 0.0
var _was := Vector3.INF          ## chest of the cat in the last tick
var _air := 0.0                  ## seconds that a jump still counts after the landing
var _eye := Node3D.new()         ## the cat looks at this
var _watched: WallThing
var _watch_for := 0.0
var _hinted := 0.0               ## seconds since they came out
var _ear := 0.0                  ## seconds until the walls answer to a meow again
var _asked := 0.0                ## seconds until Robin is asked to come and look
var _tally: WallTally


func _init() -> void:
	name = "WallHunt"
	add_child(signs)
	_eye.top_level = true
	add_child(_eye)
	set_physics_process(false)


func _ready() -> void:
	Bus.cat_meowed.connect(_on_meow)
	var c := World.cat as Cat
	var m := Toys.motion()
	if m: m.struck.connect(func(_side: int, at: Vector3) -> void: if on: _swat(at))
	if c: (c.get_node(^"Paw") as CatPaw).swatted.connect(func(what: Node, at: Vector3) -> void: if on: _swat(at, what))


# =====================================================================  it begins

func _on_meow(_kind: StringName, _pos: Vector3) -> void:
	if World.state != &"playing": return
	if on: _answer()
	elif rest <= 0.0 and Input.is_action_pressed(&"sense"):
		var w := bare_wall()
		if not w.is_empty(): begin(w[0], w[1])


## The bare wall that the cat looks at: [WallRing, place on it], or [].
func bare_wall() -> Array:
	var c := World.cat as Cat
	if c == null or c.mode != Cat.Mode.GROUND: return []
	var ring := WallRing.of(Plan.room_at(c.global_position))
	if ring == null: return []
	var from := c.global_position + Vector3.UP * 0.22
	for turn: float in [0.0, 0.45, -0.45, 0.9, -0.9]:
		var h := World.ray(from, from + c.ahead().rotated(Vector3.UP, turn) * BARE, World.SOLID)
		if h.is_empty() or absf((h.normal as Vector3).y) > 0.2: continue
		var p := Vector2(ring.nearest(h.position), (h.position as Vector3).y)
		if ring.hole(p).is_empty() and ring.place(p).distance_to(h.position) < WallRing.OUT + 0.03: return [ring, p]
	return []


func begin(ring: WallRing, p: Vector2) -> void:
	on = true
	left = LONG
	count = 0
	_row = 0
	_since = 99.0
	_calm = 0.0
	_hinted = 0.0
	_start = 1.9
	_asked = 9.0
	_door = p
	_was = Vector3.INF
	things.clear()
	for i in MANY:
		var t := WallThing.new(i)
		t.put(ring, p)
		things.append(t)
	set_physics_process(true)
	(World.cat as Cat).look(WHO, {"pupil": 1.0})
	_look_at(ring.place(p))
	signs.later(0.55, func() -> void: if on: signs.knock(ring.place(p), ring.out(p.x), 3))
	began.emit()


## Out of one place in all directions.
func _come_out() -> void:
	var ring := things[0].ring
	var at := ring.place(_door)
	signs.ring(at, 0.7, 1.0, 0.6)
	signs.pictures.shake(at, 2.0)
	for i in 10: signs.puff(at, ring.out(_door.x) * randf_range(0.2, 0.7) + Vector3(randf_range(-0.5, 0.5), randf_range(-0.3, 0.6), randf_range(-0.5, 0.5)), 0.05)
	for t in things:
		var side := 1.0 if t.nr % 2 == 0 else -1.0
		t.pass_by(ring, Vector2(_door.x + side * 0.05, WallThing.LOW), side)
		if t.nr > 5: t._go(_door.x + side * randf_range(0.6, 2.4), WallThing._lane(0.9), 2.6)
	Ghosts.me.think("walls", ["There are FIFTEEN of them. You can see them. Nobody else can.", "They are back."])
	if World.ui == null or not (World.ui as Ui).hud.visible: return
	_tally = WallTally.new()
	(World.ui as Ui).hud.add_child(_tally)        # The hunt paper belongs only to the playing view.


# =====================================================================  the hunt

func _physics_process(dt: float) -> void:
	var c := World.cat as Cat
	if c == null or World.state != &"playing": return
	var t0 := Time.get_ticks_usec()
	rest = maxf(rest - dt, 0.0)
	if not on:
		if rest <= 0.0: set_physics_process(false)
		return
	_ear = maxf(_ear - dt, 0.0)
	if _start > 0.0:
		_start -= dt
		if _start <= 0.0: _come_out()
		return
	left -= dt
	_since += dt
	_hurry_on(dt, c)
	_direct(dt, c)
	signs.forget()
	var high := count / float(MANY)
	for t in things:
		t.step(dt, c.global_position, high)
		_frighten(t, dt, c)
		if t.at.distance_to(c.global_position) < 7.0: signs.show_it(t, dt)
	_watch(dt, c)
	_pounce(dt, c)
	_teach(dt)
	_fetch_robin(dt)
	if _tally: _tally.time(left / LONG)
	if on and left <= 0.0: finish()
	cost_usec = Time.get_ticks_usec() - t0


## They are where the cat is. Nobody sees how they get from one room to another, they go through the walls.
func _direct(dt: float, c: Cat) -> void:
	_think -= dt
	if _think > 0.0: return
	_think = 0.4
	var ring := WallRing.of(Plan.room_at(c.global_position))
	if ring == null: return
	WallThing.hides = signs.look_round(ring.space)
	var here := things.filter(func(t: WallThing) -> bool: return t.ring == ring)
	var need := mini(things.size(), HERE) - here.size()
	for t in things:
		if need <= 0: break
		if t.ring == ring: continue
		t.put(ring, _far_place(ring, c))
		need -= 1
	var near := things.any(func(t: WallThing) -> bool: return t.ring == ring and not t.is_high() and t.at.distance_to(c.global_position) < 2.2)
	_calm = 0.0 if near else _calm + 0.4
	if _calm > 3.5: lure(c)


func _far_place(ring: WallRing, c: Cat) -> Vector2:
	for i in 8:
		var p := Vector2(randf() * ring.long, WallThing._lane(0.5))
		if ring.holds(p) and ring.place(p).distance_to(c.global_position) > 1.2: return p
	return Vector2(ring.nearest(c.global_position) + ring.long * 0.5, WallThing.LOW)


## One of them runs over the floor before the nose of the cat and stops in the open. The more are caught, the shorter it stops. On a cupboard: along the wall beside it.
func lure(c: Cat) -> void:
	_calm = 0.0
	var ring := WallRing.of(Plan.room_at(c.global_position))
	if ring == null: return
	var best: WallThing = null
	for t in things: if t.behind == null and t.dazed <= 0.0 and (best == null or t.at.distance_to(c.global_position) < best.at.distance_to(c.global_position)): best = t
	if best == null: return
	var view := c.view_dir().slide(Vector3.UP).normalized()
	var side := 1.0 if randf() < 0.5 else -1.0
	for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.7, -1.7]:
		var way := view.rotated(Vector3.UP, turn)
		var spot := _open_floor(c, c.global_position + way * randf_range(1.15, 1.5))
		if spot == Vector3.INF: continue
		best.run_past(ring, spot - way.cross(Vector3.UP) * side * 1.3, spot, lerpf(3.0, 1.5, count / float(MANY)))
		return signs.patter(best, 4.0)
	best.pass_by(ring, Vector2(ring.nearest(c.global_position + view * 0.8) - side * 0.9, clampf(c.global_position.y + 0.12, WallThing.LOW, 2.3)), side)
	signs.patter(best, 4.0)


## The floor below this place, if the cat can see it and jump there. Else INF.
func _open_floor(c: Cat, at: Vector3) -> Vector3:
	if not World.ray(c.global_position + Vector3.UP * 0.16, at + Vector3.UP * 0.10, World.SOLID).is_empty(): return Vector3.INF
	var h := World.ray(at + Vector3.UP * 0.12, at + Vector3.DOWN * 0.5, World.SOLID)
	return (h.position as Vector3) + Vector3.UP * 0.02 if not h.is_empty() and (h.normal as Vector3).y > 0.9 else Vector3.INF


## A cat that comes fast frightens them, one that creeps does not. After a catch they are too surprised to run.
func _frighten(t: WallThing, dt: float, c: Cat) -> void:
	var far := t.at.distance_to(c.global_position)
	if far > FRIGHT or _hurry > 0.0:
		t.fear = maxf(t.fear - dt, 0.0)
		return
	var fast := c.velocity.length()
	if c.mode == Cat.Mode.GROUND and (c.stalking or c.sneaking or fast < 0.6): t.fear = maxf(t.fear - dt * 0.7, 0.0)
	elif c.mode == Cat.Mode.GROUND: t.fear += dt * (1.0 - far / FRIGHT) * clampf(fast * 0.6, 0.4, 2.2) * lerpf(3.0, 5.0, count / float(MANY))
	if t.fear > 1.0: t.flee(c.global_position)


## The head of the cat follows the nearest one. That is how the player knows.
func _watch(dt: float, c: Cat) -> void:
	_watch_for -= dt
	if _watched == null or not _watched in things or _watch_for <= 0.0:
		_watch_for = 0.9
		var best: WallThing = null
		var least := 5.0
		for t in things:
			var to := t.at - c.global_position
			var d := to.length() * (1.0 if to.normalized().dot(c.ahead()) > 0.0 else 2.2) + (1.5 if t.is_high() else 0.0) - (0.5 if t == _watched else 0.0)
			if d >= least or t.ring != WallRing.of(Plan.room_at(c.global_position)): continue
			least = d
			best = t
		_watched = best
	if _watched: _look_at(_watched.at)
	else: _look_away()


func _look_at(at: Vector3) -> void:
	_eye.global_position = at
	(World.cat as Cat).attention = _eye


func _look_away() -> void:
	var c := World.cat as Cat
	if c and c.attention is Node3D and c.attention == _eye: c.attention = null


# =====================================================================  caught, nothing

## Between two ticks the chest of a cat in the air has gone this way.
func _pounce(dt: float, c: Cat) -> void:
	var chest := c.global_transform * Vector3(0.0, 0.13, -0.14)
	var was := chest if _was == Vector3.INF or _was.distance_to(chest) > 1.0 else _was
	_was = chest
	_air = 0.12 if c.mode in [Cat.Mode.LEAP, Cat.Mode.FALL, Cat.Mode.GLIDE] else _air - dt
	if _air <= 0.0: return
	var reach := REACH if c.leap.kind == &"pounce" else REACH * 0.8
	for t in things:
		var on_way := Geometry3D.get_closest_point_to_segment(t.at, was, chest)
		if on_way.distance_to(t.at) < reach and _is_free(on_way, t.at): return _catch(t, c)


func _swat(at: Vector3, what: Node = null) -> void:
	for t in things:
		if t.behind != null and t.behind == what or t.at.distance_to(at) < SWAT and _is_free(at, t.at): return _catch(t, World.cat)


## No wall between the cat and the thing. It sits right before its own wall.
func _is_free(from: Vector3, to: Vector3) -> bool: return World.ray(from, to.lerp(from, 0.05), World.L_WORLD).is_empty()


func _catch(t: WallThing, c: Cat) -> void:
	things.erase(t)
	count += 1
	_row = _row + 1 if _since < ROW else 1
	_since = 0.0
	signs.pop(t.at)
	var w: Array = WORDS[mini(_row, WORDS.size()) - 1]
	Bus.trick.emit(WHO, w[0], w[1], t.at)
	if c.global_position.y > 0.75 or c.stunt.kicks > 0: Bus.trick.emit(&"greeble_air", "Out of thin air", 60, t.at)
	if t.behind: _spill(t.behind, c)
	_hurry = HURRY_TIME
	c.pace_by(WHO, HURRY)
	caught.emit(count)
	if _tally: _tally.add()
	if things.is_empty(): return _all_of_them(t.at)
	signs.later(0.35, func() -> void: if on: lure(World.cat))
	Ghosts.me.think("caught", ["You caught NOTHING. It was this big.", "NOTHING again. You are very good at this."])


## It was behind a vase. Now the vase is where the cat wanted to be.
func _spill(q: Prop, c: Cat) -> void:
	if not is_instance_valid(q) or q.is_broken or q.carried: return
	var to := (q.center() - c.global_position).slide(Vector3.UP).normalized()
	q.shove(q.center() + Vector3.UP * q.look.box.size.y * 0.2, (to * 1.5 + Vector3.UP * 0.5) * q.mass, &"cat")


func _hurry_on(dt: float, c: Cat) -> void:
	if _hurry <= 0.0: return
	_hurry -= dt
	if _hurry <= 0.0: c.pace_by(WHO, 1.0)


# =====================================================================  a meow

## Whoever sits still knocks. Those on the ceiling lose their hold.
func _answer() -> void:
	if _start > 0.0 or _ear > 0.0: return
	_ear = 2.0
	var c := World.cat as Cat
	var n := 0
	for t in things:
		var far := t.at.distance_to(c.global_position)
		if far > 4.5: continue
		if t.at.y > 2.2 and Vector2(t.at.x - c.global_position.x, t.at.z - c.global_position.z).length() < 1.9: t.drop()
		elif t.is_quiet():
			var at := t.at
			var out := t.normal
			signs.later(0.35 + 0.16 * n, func() -> void: if on: signs.knock(at, out, 2, -4.0))
			t._wait = maxf(t._wait, 1.6)
		else: continue
		n += 1


# =====================================================================  words, and the end

func _teach(dt: float) -> void:
	_hinted += dt
	if _hinted > 5.5 and _hinted - dt <= 5.5: Ghosts.me.think("head", ["Watch your own HEAD. It knows where they are.", "Watch your own HEAD. It knows where they are."])
	if _hinted > 13.0 and _hinted - dt <= 13.0 and count == 0: Ghosts.me.think("stalk", ["They are afraid of speed. Hold %s and creep. Let go to pounce." % KeyCap.word("stalk"), "Creep, then pounce. %s." % KeyCap.word("stalk").capitalize()])
	if _hinted > 24.0 and _hinted - dt <= 24.0: Ghosts.me.think("answer", ["Meow (%s). They answer, and what sits up there falls DOWN." % KeyCap.word("meow")])


## Once in every hunt Robin comes to see what the cat sees.
func _fetch_robin(dt: float) -> void:
	_asked -= dt
	if _asked > 0.0: return
	_asked = 4.0
	if WallRobin.can_come(): WallRobin.call_them()


func _all_of_them(at: Vector3) -> void:
	Bus.trick.emit(&"greeble_all", "All of the nothing", 250, at)
	_end(["You have caught ALL of the nothing.", "ALL of the nothing. There is none left."])


## The time is over: they go back where they came from.
func finish() -> void:
	var rest_of_them := things.size()
	for t in things: if t.at.distance_to(World.cat.global_position) < 6.0: signs.patter(t, -2.0)
	_end(["%d times nothing. %d of them are still in there." % [count, rest_of_them], "%d times nothing, and %d still in there." % [count, rest_of_them]] if count > 0 else ["They are gone. They are laughing.", "They are gone."])


func _end(words: Array) -> void:
	var c := World.cat as Cat
	var near := WallRing.of(Plan.room_at(c.global_position))
	var last := count == MANY
	stop()
	rest = REST
	set_physics_process(true)
	Ghosts.me.hunted(count)
	Ghosts.me.think("over", words)
	ended.emit(count)
	if near == null: return
	var p := Vector2(near.nearest(c.global_position), 0.5)          # one more knock, when nobody expects it
	if not near.holds(p): p.y = 0.05
	signs.later(6.5, func() -> void:
		if on or World.state != &"playing": return
		signs.knock(near.place(p), near.out(p.x), 1 if last else 2, -2.0)
		if last: Ghosts.me.think("last", ["ALMOST all of it.", "ALMOST."]))


## At once and without a word: a save, a pause, sleep, an arm.
func stop() -> void:
	if not on: return
	on = false
	things.clear()
	_watched = null
	_hurry = 0.0
	signs.clear()
	if _tally: _tally.away()
	_tally = null
	if World.light: World.light.keep_lit(WHO)
	var c := World.cat as Cat
	if c:
		c.look(WHO, {})
		c.pace_by(WHO, 1.0)
	_look_away()
