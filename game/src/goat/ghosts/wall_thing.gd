class_name WallThing
extends RefCounted
## One of fifteen. Nobody has ever seen one, and that is because there is nothing to see: it is a point that runs along the walls (WallRing) and hides behind vases.
## What shows that it is there: WallSigns. Who wants it where: WallHunt.
## It moves like a gecko: a short burst, a stop, a burst. A cat that runs at it frightens it, a cat that creeps does not. Now and then one crosses the open floor and stops there to listen: run_past().

enum { RUN, SIT, HOP, DROP }

const LOW := 0.05                ## on the skirting board
const CROWN := 2.45              ## below the moulding
const PACE := Vector2(1.5, 2.6)  ## metres per second
const FLIGHT := 3.6              ## when it flees
const JUMP := 3.6                ## through the air
const HIDES: Array[StringName] = [&"vase", &"plant_pot", &"jar", &"bottle", &"mug", &"glass", &"wine_glass", &"figure", &"snow_globe", &"picture_frame", &"candle", &"tin_can", &"cereal_box",
	&"milk_carton", &"alarm_clock", &"metronome", &"cotton_jar", &"perfume", &"toothbrush_cup", &"pen_cup", &"camera", &"rubber_duck"]

static var hides: Array[Prop] = []           ## in the room of the cat, see WallSigns.look_round

var nr := 0
var ring: WallRing
var p := Vector2.ZERO            ## its place on the strip
var on_wall := true
var at := Vector3.ZERO           ## its place in the world
var normal := Vector3.UP
var way := Vector3.FORWARD       ## where it runs
var speed := 0.0
var state := SIT
var behind: Prop                 ## it sits behind this
var dazed := 0.0                 ## seconds that it cannot run: it has fallen off the ceiling
var fear := 0.0                  ## 1 = it runs away
var landed := false              ## it has just come down somewhere, for the signs
var on_feet := false             ## a hop that is none: it runs over the floor
var _legs: Array[Vector2] = []
var _pace := 2.0
var _wait := 0.0
var _burst := 0.0                ## seconds until the next short stop
var _turn := 1.0                 ## the way along the strip that it likes now
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _t := 0.0
var _time := 1.0
var _high := 0.0
var _goal := Vector2.INF         ## where on the strip a jump ends
var _around := 0.0               ## where it sits around the thing that hides it
var _stay := 1.0                 ## seconds that it stops in the open


func _init(number: int) -> void: nr = number


## It is there from now on. Nobody has seen how it came.
func put(on: WallRing, where: Vector2) -> void:
	ring = on
	p = where
	on_wall = true
	behind = null
	state = SIT
	dazed = 0.0
	fear = 0.0
	_legs.clear()
	_wait = randf_range(0.1, 0.5)
	at = ring.place(p)
	normal = ring.normal(p)


func is_high() -> bool: return at.y > 1.3


## It sits still and may be surprised.
func is_quiet() -> bool: return state == SIT


# --- every tick ---

func step(dt: float, cat: Vector3, high: float) -> void:
	var was := at
	landed = false
	dazed = maxf(dazed - dt, 0.0)
	match state:
		RUN: _run(dt)
		SIT: _sit(dt, cat, high)
		HOP: _fly(dt)
		DROP: _fall(dt)
	speed = at.distance_to(was) / dt
	if speed > 0.3: way = (at - was).normalized()


func _run(dt: float) -> void:
	_burst -= dt
	if _burst < 0.0:
		if _burst > -0.09: return                  # it stops and listens
		_burst = randf_range(0.25, 0.9)
	var to := _legs[0]
	p = p.move_toward(to, _pace * dt)
	at = ring.place(p)
	normal = ring.normal(p)
	if not p.is_equal_approx(to): return
	_legs.pop_front()
	if _legs.is_empty(): _rest(randf_range(0.25, 1.6))


func _rest(seconds: float) -> void:
	state = SIT
	_wait = seconds
	p.x = fposmod(p.x, ring.long)


func _sit(dt: float, cat: Vector3, high: float) -> void:
	if behind:
		if not is_instance_valid(behind) or behind.carried or behind.is_broken or behind.linear_velocity.length() > 0.5: return flee(cat)
		_go_around(dt, cat)
	if dazed > 0.0: return
	_wait -= dt
	if _wait > 0.0: return
	if not on_wall: return _home(LOW if randf() < 0.7 else 0.5)
	if randf() < 0.24 and _hide(cat): return
	_wander(high)


## Like a squirrel around a trunk: the thing stays between it and the cat.
func _go_around(dt: float, cat: Vector3) -> void:
	var c := behind.center()
	var want := atan2(c.x - cat.x, c.z - cat.z)
	var step := clampf(angle_difference(_around, want), -5.0 * dt, 5.0 * dt)
	_around += step
	at = _behind(_around)


func _behind(angle: float) -> Vector3:
	var b := behind.look.box.size
	return behind.center() + Vector3(sin(angle), 0.0, cos(angle)) * (maxf(b.x, b.z) * 0.5 + 0.03) + Vector3.DOWN * (b.y * 0.5 - 0.03)


# --- where it goes ---

## high: how many of them like it high up, 0 .. 1
func _wander(high: float) -> void:
	if randf() < 0.25: _turn = -_turn
	if not ring.holds(Vector2(p.x + _turn * 0.3, p.y)): _turn = -_turn          # a doorway: the other way
	var to := p.y
	if randf() < 0.45: to = _lane(high)
	_go(p.x + _turn * randf_range(0.7, 2.6), to, randf_range(PACE.x, PACE.y))


static func _lane(high: float) -> float:
	var r := randf()
	if r < lerpf(0.10, 0.34, high): return Plan.CEIL + randf_range(0.1, 1.1)
	if r < lerpf(0.18, 0.55, high): return CROWN
	if r < lerpf(0.34, 0.75, high): return randf_range(1.2, 1.9)
	if r < 0.55 + 0.25 * high: return randf_range(0.25, 0.8)
	return LOW


## Along the wall, and on the way up or down to another height where there is a wall to climb on.
func _go(x: float, y: float, pace: float) -> void:
	_legs.clear()
	_pace = pace
	_burst = randf_range(0.3, 0.9)
	state = RUN
	var side := signf(x - p.x)
	var here := p
	if absf(y - p.y) > 0.03:
		var up := p.x + side * randf_range(0.1, 0.35)
		if ring.climbs(up, p.y, y) and ring.climbs(up + side * 0.15, p.y, y):
			_legs.append(Vector2(up, p.y))
			here = Vector2(up + side * 0.15, y)
			_legs.append(here)
	_legs.append(Vector2(ring.run_to(here, x), here.y))


## Behind something that stands near the wall. hides: what there is in this room.
func _hide(cat: Vector3) -> bool:
	if at.y > 2.2: return false
	var near := hides.filter(func(q: Prop) -> bool: return is_instance_valid(q) and q.rests() and q.center().distance_to(at) < 1.6 and q.center().distance_to(cat) > 0.8)
	if near.is_empty(): return false
	var q: Prop = near.pick_random()
	if not World.ray(at + normal * 0.06, q.center() + Vector3.UP * 0.12, World.SOLID).is_empty(): return false
	hop_behind(q, cat)
	return true


func hop_behind(q: Prop, cat: Vector3) -> void:
	behind = q
	var c := q.center()
	_around = atan2(c.x - cat.x, c.z - cat.z)
	_hop(_behind(_around), Vector2.INF)


## Back to the nearest wall: over the floor, or with a jump from a table.
func _home(y: float) -> void:
	behind = null
	var x := ring.nearest(at) + randf_range(-0.5, 0.5)
	if at.y < 0.1: y = LOW
	_hop(ring.place(Vector2(x, y)), Vector2(x, y) if ring.holds(Vector2(x, y)) else Vector2(x, LOW))


## Through the air, or over the floor when both ends lie there. goal: where on the strip it ends, INF = not on a wall.
func _hop(to: Vector3, goal: Vector2) -> void:
	state = HOP
	on_wall = false
	_goal = goal
	_from = at
	_to = ring.place(goal) if goal != Vector2.INF else to
	_t = 0.0
	on_feet = at.y < 0.1 and _to.y < 0.1
	_time = maxf(at.distance_to(_to) / (FLIGHT if on_feet else JUMP), 0.16)
	_high = 0.0 if on_feet else 0.06 + 0.13 * at.distance_to(_to)


func _fly(dt: float) -> void:
	_t = minf(_t + dt / _time, 1.0)
	at = _from.lerp(_to, _t) + Vector3.UP * _high * 4.0 * _t * (1.0 - _t)
	if _t < 1.0: return
	landed = true
	if _goal != Vector2.INF:
		p = _goal
		on_wall = true
		normal = ring.normal(p)
		_rest(randf_range(0.05, 0.4))
	else:
		normal = Vector3.UP
		_rest(randf_range(3.0, 8.0) if behind else _stay)


# --- the cat ---

## It runs from there, fast.
func flee(from: Vector3) -> void:
	if dazed > 0.0: return
	fear = 0.0
	if state == HOP or state == DROP: return
	if not on_wall: return _home(LOW)
	var side := signf(ring.along(p.x).dot(at - from))
	_turn = side if side != 0.0 else 1.0
	_go(p.x + _turn * randf_range(1.3, 2.6), p.y, FLIGHT)


## Over the floor, past the nose of the cat. It stops where everybody can see that nobody is there, for so many seconds.
func run_past(on: WallRing, from: Vector3, to: Vector3, seconds: float) -> void:
	put(on, Vector2(on.nearest(from), LOW))
	at = from
	_hop(to, Vector2.INF)
	on_feet = true
	_high = 0.0
	_time = maxf(from.distance_to(to) / 2.2, 0.2)
	_stay = seconds


## Along the wall, when there is no floor before the cat. from: where on the strip it begins
func pass_by(on: WallRing, from: Vector2, side: float) -> void:
	put(on, from)
	_turn = side
	_go(from.x + side * randf_range(1.8, 2.6), from.y, 2.0)


## A meow has shaken it off the ceiling.
func drop() -> void:
	var h := World.ray(at + Vector3.DOWN * 0.03, at + Vector3.DOWN * 3.0, World.SOLID)
	state = DROP
	on_wall = false
	behind = null
	_from = at
	_to = (h.position as Vector3) + Vector3.UP * 0.03 if not h.is_empty() else Vector3(at.x, 0.03, at.z)
	_t = 0.0


func _fall(dt: float) -> void:
	_t += dt
	at.y = maxf(_from.y - 4.9 * _t * _t, _to.y)
	if at.y > _to.y: return
	normal = Vector3.UP
	landed = true
	dazed = 1.8
	_rest(1.8)
