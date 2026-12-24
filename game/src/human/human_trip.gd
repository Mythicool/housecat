class_name HumanTrip
extends RefCounted
## One way through the house, made by Human.go_to(). It asks the map for a way to the next door that needs a hand, or to the goal, and lets Robin walk it.
##
## Doors: an open one (75 degrees or more) is walked through. One that stands ajar and swings away from Robin is pushed open in walking. A shut one gets a hand on the lever first.
## One that swings towards Robin is pulled: Robin stands beside its circle, pulls the leaf past, and goes. A door that was shut is shut again afterwards.
## When the cat stands in the way of the leaf, the door waits.
##
## The cat on the way: Robin walks round it. Where there is no room they step over it when it lies, or wait and look at it, and step over it at last. One that sits too broad in a narrow
## place for longer than PATIENCE ends the trip (lost). A cat that runs between the feet makes Robin stop, or stumble now and then (Human.tripped).
##
## done: the trip has ended. lost: there was no way. Human calls tick() 60 times a second, before it moves.

enum { THINK, WALK, GRASP, SWING, LAST, TURN }

const WIDE_OPEN := 1.309         ## radians, 75 degrees: nobody needs to touch the door
const AJAR := 0.16               ## less than that is shut: the lever has to go down first
const FULL := 90.0               ## degrees, how far Robin opens a door
const LEVER := 0.963             ## height
const WORK_USEC := 1500          ## time for the search in one tick

const BESIDE := 0.36             ## the middle of Robin passes the back of the cat at this distance
const PATIENCE := 9.0

var done := false
var lost := false
var by_cat := false              ## lost because the cat did not move
var state := THINK
var goal := Vector3.ZERO
var yaw := INF                   ## where Robin looks in the end
var exact := false               ## the last steps go to the very place, even if it is narrow there (before a seat)
var used_doors: Array[StringName] = []           ## for the tests

var _h: Human
var _search: HumanMap.Search
var _t := 0.0                    ## seconds in this state
var _stop: Array = []            ## [door, from inside] at the end of this leg, or nothing
var _push: Array = []            ## [door, along, into] of doors that are pushed in walking, in their order
var _behind: Array = []          ## doors that were shut before
var _leg_doors: Array = []       ## doors that this leg goes through without a stop
var _hand := ""                  ## l or r, the hand on a door
var _mark := Node3D.new()        ## where the hand holds the door
var _on := Vector3.ZERO          ## the same in the space of the leaf
var _door: Door
var _still := 0.0
var _tries := 0
var _reached := false
var _closing: Door               ## Robin is about to shut this one
var _clicked := false
var _route: HumanMap.Route
var _leg_goal := Vector3.ZERO
var _round_about: HumanMap.Route
var _around: HumanMap.Search     ## a way round the cat
var _seen_at := Vector3.INF      ## where the cat was when Robin thought about it
var _no_room := false            ## there is no way round it
var _waits := 0.0                ## seconds that Robin has waited for the cat
var _calls := 0.0
var _stumbled := 99.0
var _careless := false


func _init(h: Human, to: Vector3, look_yaw := INF, very_place := false) -> void:
	_h = h
	goal = Vector3(to.x, h.global_position.y, to.z)
	yaw = look_yaw
	exact = very_place
	_mark.name = "HandOnDoor"
	_mark.top_level = true
	h.add_child(_mark)


## The way begins with shutting this door.
func shut_first(d: Door) -> void: _closing = d


## Robin's hand is on this door, or about to be: nobody else moves it.
func holds_door(d: Door) -> bool: return _door == d


## Lets go of everything. The trip must not be used afterwards.
func end() -> void:
	_let_go()
	_h.pace = 1.0
	_h.step_over(Vector3.ZERO)
	if is_instance_valid(_mark): _mark.queue_free()
	done = true


func _to(what: int) -> void:
	state = what
	_t = 0.0


func tick(dt: float) -> void:
	_t += dt
	match state:
		THINK: _think()
		WALK: _walk(dt)
		GRASP: _grasp(dt)
		SWING: _swing()
		LAST:
			if _h.way == null: _turn_to_goal()
		TURN:
			if absf(angle_difference(_h.yaw, _h.yaw_goal)) < 0.02 and absf(_h.turning) < 0.05 and not _h.motion.feet.busy or _t > 4.0: end()


# --- the plan ---

func _think() -> void:
	if _h.map == null:                           # a studio without a house
		_h.set_off([goal])
		_to(WALK)
		return
	if _search == null:
		var to := _plan()
		_leg_goal = to
		_search = _h.map.search(_h.global_position, to, _leaves() + (_cat_blocks() + _h.fall.danger() if _tries == 0 else []))
	if not _search.work(WORK_USEC): return
	var r := _search.route
	_search = null
	if r and _tries == 0 and _round_about == null and not _cat_on_floor().is_empty() and r.length > _h.global_position.distance_to(_leg_goal) * 1.15 + 1.0:
		_round_about = r                         # is it that far only because of the cat? Then Robin rather goes to it and steps over it
		_search = _h.map.search(_h.global_position, _leg_goal, _leaves())
		return
	if _round_about and (r == null or r.length > _round_about.length - 1.8): r = _round_about
	_round_about = null
	if r == null:
		_tries += 1
		if _tries > 3 or _h.map.near(goal) == Vector3.INF:
			lost = true
			end()
		else: _to(THINK)
		return
	_route = r
	_tries = 0
	_seen_at = Vector3.INF
	_h.step_over(Vector3.ZERO)
	_h.set_off(Array(r.points.slice(1)), r.rounds.slice(1))
	_still = 0.0
	_to(WALK)


## The end of the next leg: a place before a door that needs a hand, or the goal.
func _plan() -> Vector3:
	_stop = []
	_push = []
	_leg_doors = []
	var here := _h.global_position
	if _closing:
		var inside := _place_at(_closing, here).y > 0.0
		_stop = [_closing, inside]
		return pull_place(_closing, _closing.angle) if inside else _out_of(_closing, _closing.wide * 0.5 + 0.06, -0.26)
	for g: Array in _h.map.gates(here, goal):
		if g[0].kind != "door": continue
		var d := _h.door(g[0])
		if d == null: continue
		var inside := _place_at(d, here).y > 0.0
		if _h.shuts_doors and d.angle < AJAR and not _behind.has(d) and _door != d: _behind.append(d)
		if d.angle < WIDE_OPEN and _door != d:
			if inside:
				_stop = [d, true]
				return pull_place(d, d.angle)
			if d.angle < AJAR:
				_stop = [d, false]
				return _out_of(d, d.wide * 0.58, -0.47)
			_push.append(d)
		elif _door == d and d.angle < WIDE_OPEN and not inside: _push.append(d)
		_leg_doors.append(d)
		here = _out_of(d, d.wide * 0.5, -0.5 if inside else 0.5)
	return goal


## Leaves that stand somewhere else than the map thinks, in the rooms of this leg: circles that the way has to keep out of.
func _leaves() -> Array:
	var all := []
	for d: Door in _h.doors.values():
		if absf(d.angle - HumanMap.OPEN) < 0.22 or _leg_doors.has(d) or d.locked: continue
		var at := d.pose_at(d.angle)
		for r: float in [0.10, 0.38, 0.66]: all.append([at * Vector3(r, 0.0, 0.0), 0.27])
	return all


## Place of a point beside a door: x along the shut leaf from the hinge, y into the room into which it swings.
static func _place_at(d: Door, p: Vector3) -> Vector2:
	var a := d.pose_at(0.0)
	var v := p - a.origin
	return Vector2(v.dot(a.basis.x), v.dot(d.pose_at(PI * 0.5).basis.x))


func _out_of(d: Door, along: float, into: float) -> Vector3:
	var a := d.pose_at(0.0)
	var p := a.origin + a.basis.x * along + d.pose_at(PI * 0.5).basis.x * into
	return Vector3(p.x, _h.global_position.y, p.z)


## A place inside of the room, outside of the circle of the leaf, from which a hand gets to it when it stands open by a.
func pull_place(d: Door, a: float) -> Vector3:
	var best := _out_of(d, d.wide + 0.25, 0.42)
	var least := INF
	var hold := Vector2.from_angle(a) * (d.wide - 0.06)
	for ring in 5:
		for k in 13:
			var r := d.wide + 0.24 + 0.07 * ring
			var q := Vector2.from_angle(deg_to_rad(8.0 + 6.0 * k)) * r
			if q.y < 0.27: continue
			var p := _out_of(d, q.x, q.y)
			if not _h.map.can_stand(p): continue
			var far := q.distance_to(hold)
			var score := absf(far - 0.45) * 2.0 + p.distance_to(_h.global_position) * 0.12 + maxf(0.30 - _h.map.room(p), 0.0) * 2.0 + maxf(q.angle() - a, 0.0) * 0.25
			if score < least:
				least = score
				best = p
	return best


# --- walking ---

func _walk(dt: float) -> void:
	_push_doors()
	if _h.way == null:
		_h.pace = 1.0
		_h.step_over(Vector3.ZERO)
		_leg_done()
		return
	if _h.map and _push.is_empty(): _watch_cat(dt)
	if done: return
	_still = _still + dt if _h.speed < 0.02 and _t > 1.0 and _held_up() == false else 0.0
	if _still > 4.0: _again()
	for d: Door in _behind:                      # it was shut before, so it gets shut again
		if d.angle < 0.9 or not used_doors.has(d.title) or _hand != "": continue
		var p := _place_at(d, _h.global_position)
		if absf(p.y) > 0.80 and absf(p.y) < 1.3 and not _is_ahead(d):
			_closing = d
			_behind.erase(d)
			_again()
			return
	for d: Door in _leg_doors:                   # somebody shuts a door before the nose of Robin
		if _push.has(d) or d.angle >= WIDE_OPEN - 0.12 or d == _door: continue
		var p := _place_at(d, _h.global_position)
		if absf(p.y) < 1.6 and absf(p.y) > 0.35 and _is_ahead(d):
			_again()
			return


func _is_ahead(d: Door) -> bool:
	var to := _out_of(d, d.wide * 0.5, 0.0) - _h.global_position
	return to.dot(-_h.global_basis.z) > 0.0


func _held_up() -> bool: return _waits > 0.0


## Everything is planned anew from here.
func _again() -> void:
	_let_go()
	_door = null
	_search = null
	if _h.way: _h.way.stop_after(_h.gone, _h.speed)
	_to(THINK)


func _leg_done() -> void:
	if not _stop.is_empty():
		_door = _stop[0]
		_reached = false
		var at := _door.pose_at(_door.angle)
		var to := at * Vector3(_door.wide * 0.8, 0.0, 0.0) if _stop[1] or _closing else _out_of(_door, _door.wide * 0.55, 0.3)
		_h.yaw_goal = _yaw_to(to)
		_to(GRASP)
		return
	if exact and _h.global_position.distance_to(goal) > 0.03 and _h.global_position.distance_to(goal) < 0.8:
		_h.set_off([goal])
		_to(LAST)
	else: _turn_to_goal()


func _turn_to_goal() -> void:
	if yaw != INF: _h.yaw_goal = yaw
	_to(TURN)


func _yaw_to(p: Vector3) -> float:
	var v := p - _h.global_position
	return atan2(-v.x, -v.z)


# --- the cat ---

## The cat as circles on the floor, when it is on the floor.
func _cat_blocks() -> Array:
	var all := []
	for p in _cat_on_floor(): all.append([p, BESIDE + 0.03])
	return all


func _cat_on_floor() -> PackedVector3Array:
	var cat := World.cat as Cat
	var on := PackedVector3Array()
	if cat == null or cat.mode == Cat.Mode.CARRIED or cat.global_position.y - _h.global_position.y > 0.30 or cat.global_position.distance_squared_to(_h.global_position) > 64.0 or cat.global_position.distance_to(goal) < 0.75: return on          # whoever goes to the cat does not go round it
	for part: float in [0.17, 0.0, -0.15]: on.append(cat.global_position - cat.global_basis.z * part)
	return on


## Where the cat lies on the way: x the metres of the way at which it begins, y at which it ends. x < 0: it does not.
func _on_way(cat: PackedVector3Array) -> Vector2:
	var way := _h.way
	var found := Vector2(-1.0, -1.0)
	var s := _h.gone + 0.06
	while s < minf(_h.gone + 1.9, way.length):
		var p := way.at(s)
		var near := INF
		for c in cat: near = minf(near, Vector2(c.x - p.x, c.z - p.z).length())
		if near < BESIDE - 0.05:
			if found.x < 0.0: found.x = s
			found.y = s
		s += 0.06
	if found.x < 0.0: return found
	var from := way.at(found.x)                  # the real extent of the cat along the way, without the half of Robin
	var ahead := (way.at(found.x + 0.1) - from).normalized()
	var low := INF
	var high := -INF
	for c in cat:
		low = minf(low, (c - from).dot(ahead))
		high = maxf(high, (c - from).dot(ahead))
	return Vector2(found.x + low - 0.08, found.x + high + 0.08)


func _watch_cat(dt: float) -> void:
	_stumbled += dt
	if _h.over.z > 0.0:                          # on the way over it
		if _h.gone > _h.over.y + 0.34:
			_h.step_over(Vector3.ZERO)
			_h.pace = 1.0
		return
	var body := _cat_on_floor()
	var on := _on_way(body) if not body.is_empty() else Vector2(-1.0, -1.0)
	if on.y < 0.0:
		_free_again()
		return
	var cat := World.cat as Cat
	var left := on.x - _h.gone                   # metres until the toes would touch it
	if absf(cat.speed) > 0.25:
		_seen_at = Vector3.INF
		if left > 0.95: return
		if _stumbled > 25.0 and _h.speed > 0.5 and absf(cat.speed) > 0.5:         # does Robin see it in time?
			_stumbled = 0.0
			_careless = World.rng.randf() < _h.clumsy
		if _careless:
			if left > 0.48: return
			_careless = false
			_h.stumble(cat)
			return
		_wait(dt, 0.12)
		return
	if _seen_at.distance_to(cat.global_position) > 0.12:
		_seen_at = cat.global_position
		_no_room = false
		_around = _h.map.search(_h.global_position, _leg_goal, _leaves() + _cat_blocks())
	if _around and _around.work(WORK_USEC):
		var r := _around.route
		_around = null
		if r and r.length < _h.way.length - _h.gone + 1.8 and r.missing < _route.missing + 0.25:
			_route = r
			_h.set_off(Array(r.points.slice(1)), r.rounds.slice(1))
			return
		_no_room = true
	if left > 0.50 + _h.speed * _h.speed * 0.55: return
	var low := cat.pose in [&"lie", &"loaf", &"sleep"]
	if _no_room and (low or _waits > 3.5) and on.y - on.x < 0.40 and on.y + 0.40 < _h.way.length:
		_h.pace = 0.55
		_waits = 0.0
		_h.step_over(Vector3(on.x, on.y, 0.24 if low else 0.36))
		_h.look(cat)
		return
	_wait(dt, 0.12)
	if _waits > PATIENCE:
		by_cat = true
		lost = true
		end()


func _wait(dt: float, seconds: float) -> void:
	_h.hold_up(seconds)
	if _waits == 0.0: _h.look(World.cat)
	_waits += dt
	_calls -= dt
	if _calls < 0.0 and _waits > 0.5:
		_calls = 3.0
		_h.wait_for_cat.emit()


func _free_again() -> void:
	_around = null
	_seen_at = Vector3.INF
	if _waits > 0.0 and is_same(_h.motion.face.target, World.cat): _h.look(null)
	_waits = 0.0


# --- doors ---

## z of the face of the leaf that looks into its room (inside) or away from it, with some room for the hand.
static func _face(d: Door, inside: bool, off: float) -> float: return -d._side * off if inside else d._side * (Door.THICK + off)


func _hold(d: Door, on: Vector3, palm: StringName, how: float) -> void:
	_door = d
	_on = on
	_mark.global_transform = Transform3D(Basis.IDENTITY, d.pose_at(d.angle) * on)
	_mark.reset_physics_interpolation()
	var local := _h.global_transform.affine_inverse() * _mark.global_position
	_hand = _h.free_hand("r" if local.x > 0.0 else "l")
	if _hand == "": return
	_h.reach(_hand, _mark, palm)
	_h.grip(_hand, how)


func _let_go() -> void:
	if _hand != "":
		_h.let_go(_hand)
		_h.grip(_hand, -1.0)
	_hand = ""


func _follow_leaf(d: Door) -> void: _mark.global_position = d.pose_at(d.angle) * _on


## Is the cat where the leaf wants to go? a: the angle that is wanted.
func cat_in_leaf(d: Door, a: float) -> bool:
	var cat := World.cat as Cat
	if cat == null or cat.mode == Cat.Mode.CARRIED or cat.global_position.y > 1.9: return false
	for part: float in [0.18, 0.0, -0.16]:
		var p := _place_at(d, cat.global_position - cat.global_basis.z * part)
		if p.length() > d.wide + 0.08: continue
		var off := angle_difference(d.angle, p.angle())
		var room := 0.13 / maxf(p.length(), 0.15)
		if a > d.angle and off > 0.0 and off < a - d.angle + room or a < d.angle and off < 0.0 and off > a - d.angle - room: return true
	return false


## In walking: the hand lies on the leaf, and the leaf goes ahead of Robin.
func _push_doors() -> void:
	if _push.is_empty(): return
	var d: Door = _push[0]
	var p := _place_at(d, _h.global_position)
	if p.y < -0.95: return
	if _hand == "" and _door != d: _hold(d, Vector3(d.wide * 0.62, 1.13, _face(d, false, 0.035)), &"ahead", 0.12)
	_door = d
	_h.pace = 0.68
	var need := clampf(atan2(maxf(p.y + 0.46, 0.0), 0.40), 0.0, 1.5)
	if p.y > 0.12 or need > 1.18 or d.angle > 1.25:
		d.open_to(FULL, 1.9)
		_finish_door(d)
		_push.pop_front()
		_h.pace = 1.0
		return
	if cat_in_leaf(d, need + 0.2):
		d.open_to(rad_to_deg(d.angle))
		_h.hold_up(0.2)
	elif d.angle < need + 0.30:
		d.open_to(rad_to_deg(need) + 24.0, 2.6)
		if d.angle < need - 0.10: _h.hold_up(0.0)
	_follow_leaf(d)


func _finish_door(d: Door) -> void:
	_let_go()
	if not used_doors.has(d.title): used_doors.append(d.title)


## Standing before a door: turn to it, take hold of it.
func _grasp(dt: float) -> void:
	var inside: bool = _stop[1]
	if not _reached:
		if absf(angle_difference(_h.yaw, _h.yaw_goal)) > 0.25 and _t < 2.0: return
		_reached = true
		_t = 0.0
		var shut := _door.angle < 0.30
		var on := Vector3(_door.wide - 0.112, LEVER, _face(_door, inside, 0.045)) if shut else Vector3(_door.wide - 0.015, 1.08, _face(_door, false, -0.02))
		if _closing and not (_h.motion.arms.can(0, _h.global_transform.affine_inverse() * (_door.pose_at(_door.angle) * on)) or _h.motion.arms.can(1, _h.global_transform.affine_inverse() * (_door.pose_at(_door.angle) * on))):
			_stop_closing()
			return
		_hold(_door, on, &"ahead" if shut else &"side", 0.62 if shut else 0.42)
		return
	_follow_leaf(_door)
	if _t < (0.62 if _hand != "" else 0.1): return
	if _door.angle < 0.03 and not _clicked:
		_clicked = true
		Sfx.play(&"door_latch", _mark.global_position, -8.0)
	_to(SWING)


## The leaf comes past Robin (pull), or it gives way a little and Robin walks on (push).
func _swing() -> void:
	var inside: bool = _stop[1]
	var to := 0.0 if _closing else deg_to_rad(FULL) if inside else 0.42
	if cat_in_leaf(_door, clampf(to, _door.angle - 0.5, _door.angle + 0.5)):
		_door.open_to(rad_to_deg(_door.angle))
		if _t > 0.6: _h.wait_for_cat.emit()
		_t = 0.0
		_follow_leaf(_door)
		return
	_door.open_to(rad_to_deg(to), 1.35 if inside else 1.0)
	_follow_leaf(_door)
	if _hand != "" and _h.global_position.distance_to(Vector3(_mark.global_position.x, _h.global_position.y, _mark.global_position.z)) > 0.66: _let_go()
	if _closing:
		if _door.angle < 0.02 or _t > 5.0: _stop_closing()
	elif inside and _door.angle > 1.12:
		_finish_door(_door)
		_clicked = false
		_to(THINK)
	elif not inside and _door.angle > 0.30:
		if not used_doors.has(_door.title): used_doors.append(_door.title)
		_clicked = false
		_to(THINK)
	elif _t > 5.0: _again()


func _stop_closing() -> void:
	_let_go()
	_closing = null
	_door = null
	_to(THINK)
