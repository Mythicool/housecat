class_name Human
extends Node3D
## Robin, the person of the house (World.human). This file has the place, the way, the orders and the solid shape. The looks are in HumanBody, all movement of the body in HumanMotion.
##
## Orders. A new order takes the place of the old one, and Robin gets up first when it is needed:
##   go_to(where, style)   where: the name of a station (Plan.stations) or a point. Robin finds the way, opens doors by hand, goes round the cat, and looks where the station looks. Signal "arrived", or "lost"
##   use(station)          goes there and does what the station is for: stands before it, sits down, or lies down
##   walk(points, style)   along points on free floor. style: walk, tired, hurry, tiptoe. Signal "arrived".     stop()   face(direction)
##   sit(at, lean)         at: the middle of the seat, -z ahead (as in Plan.stations). Robin walks before it, turns and sits down.   stand()
##   lie(at, roll)         at: the place of the hips on the mattress, -z to the head. Robin has to sit on its edge, see sit().   turn_over(roll)
##   crouch(bend, squat)   bends (degrees) and squats (0 .. 1) until crouch(0, 0) or the next order
## Signal finished(order) when an order is done, busy() while one runs. Arms and looks work beside all of this:
##   sees(node)   say(line, mood) -> seconds
##   reach(side, point, palm)  let_go(side)  grip(side, 0 .. 1)  look(point)  play(name, spot)  stop_play()        side: "l" or "r"
## Hands. All of these are orders: Robin goes near first, and says "lost" when they cannot get there:
##   pick_up(thing, side)  put_down(side, place)  put_back(side)  open(leaf, amount)  close(leaf)  take_cat()  put_cat(place)  stroke_cat()  sweep(place)     at once: drop(side)  held(side)
##   shut(door)            of a room
## With wake_mind() Robin lives a life of their own (HumanMind): patience, love, activity. Then nobody else gives orders.
## Points may be a Vector3 or a Node3D that moves. Everything is in metres and world space.

signal arrived
signal lost(order: StringName)                   ## there is no way to that place
signal finished(order: StringName)
signal tripped(cat: Node3D)                      ## Robin has stumbled over the cat
signal wait_for_cat                              ## the cat is in the way and Robin waits

const TURN := 2.7                ## fastest turn, radians per second
const GAIN := 1.25               ## m/s in a second
const BRAKE := 0.95
const SPEEDS := {&"walk": 0.95, &"tired": 0.52, &"hurry": 1.65, &"tiptoe": 0.42, &"blind": 0.80, &"chase": 2.15}

var style: StringName = &"walk"
var yaw := 0.0
var yaw_goal := 0.0
var turning := 0.0               ## radians per second
var speed := 0.0
var way: Way                     ## null while Robin does not walk
var gone := 0.0                  ## metres done on it
var trip: HumanTrip              ## null while Robin does not go anywhere by go_to()
var map: HumanMap                ## the free floor of the house, made at the start
var _next_map: HumanMap          ## a newer one that another thread works on
var _learning := -1
var _learn_again := false
var pace := 1.0                  ## all speeds are multiplied by this
var over := Vector3.ZERO         ## a thing on the way that Robin steps over: from, to (metres of the way), height. z = 0: nothing
var clumsy := 0.4                ## how likely it is that a cat between the feet makes Robin stumble
var doors := {}                  ## name of the opening -> Door
var order: StringName = &""      ## the last order
var body: HumanBody
var motion: HumanMotion
var solid: AnimatableBody3D      ## the cat cannot walk through it, layer L_HUMAN
var lap: StaticBody3D            ## a warm place for the cat, only while Robin sits

var hands: HumanHands
var fall: HumanFall              ## Robin loses their balance, see slip()
var rodeo: HumanRodeo            ## the cat on their head
var mind: HumanMind              ## null in most tests: then nobody gives orders but the test
var bed_lamp := false            ## Robin is up at night and has switched it on
var trip_lost_by_cat := false    ## the last trip ended because the cat did not move
var shuts_doors := true          ## Robin shuts doors again that were shut before
var patience: float:             ## 0 .. 1, see HumanMind
	get: return mind.patience if mind else 0.85
var love: float:                 ## 0 .. 1
	get: return mind.love if mind else 0.55
var activity: StringName:        ## what Robin does: sleep desk call cook tv feed ... or the name of a reaction
	get: return mind.activity if mind else &"idle"

var sleeper: StaticBody3D        ## the body of a lying Robin: warm, and a cat can walk on it
var mouth: Node3D                ## the voice comes from here

var _sleep_shapes: Array[CollisionShape3D] = []
var _talk_left := 0.0
var _job_time := 0.0             ## seconds since the present job began
var _jobs: Array = []            ## [[start, is it done], ...]
var _rounds := PackedFloat32Array()              ## how round the corners of these points are
var _hold_up := 0.0              ## seconds that Robin waits on the way
var _after: Array = []           ## points of the next way, as soon as the present one has ended
var _started := false
var _legs: CollisionShape3D
var _trunk: CollisionShape3D
var _lap_shape: CollisionShape3D
var _quiet := 3                  ## ticks until the solid shape works again after a jump through space


func _init() -> void:
	name = "Human"
	process_physics_priority = -5                # before the cat, or a carried cat lags behind
	solid = AnimatableBody3D.new()
	solid.name = "Solid"
	solid.sync_to_physics = false
	solid.collision_layer = World.L_HUMAN
	solid.collision_mask = 0
	solid.set_meta("surf", &"fabric")
	_legs = _capsule(0.135, 0.95, 0.475)
	_trunk = _capsule(0.165, 0.80, 1.28)
	add_child(solid)
	lap = StaticBody3D.new()
	lap.name = "Lap"
	lap.collision_layer = World.L_FURNITURE
	lap.collision_mask = 0
	lap.set_meta("surf", &"fabric")
	lap.set_meta("warm", true)
	lap.set_meta("human", true)
	_lap_shape = CollisionShape3D.new()
	_lap_shape.shape = BoxShape3D.new()
	(_lap_shape.shape as BoxShape3D).size = Vector3(0.38, 0.10, 0.36)
	_lap_shape.disabled = true
	lap.add_child(_lap_shape)
	add_child(lap)
	sleeper = StaticBody3D.new()
	sleeper.name = "Sleeper"
	sleeper.collision_layer = World.L_FURNITURE
	sleeper.collision_mask = 0
	sleeper.set_meta("surf", &"fabric")
	sleeper.set_meta("warm", true)
	sleeper.set_meta("human", true)
	for r: float in [0.135, 0.090, 0.090, 0.065, 0.065]:         # trunk, thighs, shins
		var c := CollisionShape3D.new()
		c.shape = CapsuleShape3D.new()
		(c.shape as CapsuleShape3D).radius = r
		c.disabled = true
		sleeper.add_child(c)
		_sleep_shapes.append(c)
	add_child(sleeper)
	mouth = Node3D.new()
	mouth.name = "Mouth"
	mouth.position.y = 1.55
	add_child(mouth)


func _capsule(radius: float, high: float, at: float) -> CollisionShape3D:
	var c := CollisionShape3D.new()
	var s := CapsuleShape3D.new()
	s.radius = radius
	s.height = high
	c.shape = s
	c.position.y = at
	c.disabled = true
	solid.add_child(c)
	return c


func _ready() -> void:
	yaw = rotation.y
	yaw_goal = yaw
	body = HumanBody.new()
	body.name = "Body"
	add_child(body)
	motion = HumanMotion.new()
	motion.name = "Motion"
	motion.human = self
	motion.body = body
	add_child(motion)
	motion.feet.landed.connect(_step)
	hands = HumanHands.new(self)
	fall = HumanFall.new(self)
	rodeo = HumanRodeo.new(self)
	add_child(hands)


## Robin begins to live a life of their own.
func wake_mind() -> void:
	mind = HumanMind.new(self)
	add_child(mind)


# --- orders ---

func walk(points: Array, how: StringName = &"walk") -> void:
	_style(how)
	_begin(&"walk", [[set_off.bind(points), func() -> bool: return way == null]])


## where: a name in Plan.stations, a Vector3 on the floor, or a Transform3D that looks along -z.
func go_to(where: Variant, how: StringName = &"walk") -> void:
	_style(how)
	_begin(&"go_to", [_trip_job(where)])


## Goes to a station and does there what it is for.
func use(station: StringName, how: StringName = &"walk") -> void:
	var s: Dictionary = Plan.stations[station]
	_style(how)
	match s.pose:
		&"sit": sit(s.at)
		&"lie":
			var edge: StringName = {&"bed": &"bed_edge", &"sofa_nap": &"sofa"}.get(station, &"")
			if edge == &"": lie(s.at)
			else:
				sit(Plan.stations[edge].at, 0.0)
				_jobs.append([motion.lie.bind((s.at as Transform3D).orthonormalized(), INF), motion.settled])
				order = &"lie"
		_: go_to(station, how)


## Where Robin stands for a station: [place on the floor, direction as an angle, has it to be this very place]
func stand_place(where: Variant) -> Array:
	if where is Vector3: return [where, INF, false]
	if where is Transform3D: return [where.origin, _yaw_of(where), true]
	var s: Dictionary = Plan.stations[{&"bed": &"bed_edge", &"sofa_nap": &"sofa"}.get(where, where)]
	var at: Transform3D = s.at
	if s.pose != &"sit": return [at.origin, _yaw_of(at), at.origin.y < 0.1]              # Robin does not climb into the bath tub
	return [_before_seat(at), _yaw_of(at), true]


static func _yaw_of(at: Transform3D) -> float: return atan2(at.basis.z.x, at.basis.z.z)


func _before_seat(at: Transform3D) -> Vector3:
	var ahead := -at.basis.orthonormalized().z
	ahead.y = 0.0
	var p := at.origin + ahead.normalized() * seat_way(at.origin.y - global_position.y)
	return Vector3(p.x, global_position.y, p.z)


func _trip_job(where: Variant) -> Array:
	var p := stand_place(where)
	return [func() -> void: trip = HumanTrip.new(self, p[0], p[1], p[2]), func() -> bool: return trip == null]


func _style(how: StringName) -> void:
	style = how if SPEEDS.has(how) else &"walk"
	motion.feet.style = style


## Robin stops on the way for some seconds and then goes on.
func hold_up(seconds: float) -> void: _hold_up = maxf(_hold_up, maxf(seconds, 0.02))


## From here to there on the way (x, y) no foot comes down, and the feet go higher than z. The legs are no wall for the cat meanwhile. Vector3.ZERO ends it.
func step_over(what: Vector3) -> void:
	if over == what: return
	if over.z == 0.0 or what.z == 0.0:
		var high := 0.95 if what.z == 0.0 else 0.45
		(_legs.shape as CapsuleShape3D).height = high
		_legs.position.y = 0.95 - high * 0.5
	over = what


## The foot hangs on the cat: a lurch, a gasp, and on.
func stumble(cat: Node3D) -> void:
	speed *= 0.35
	hold_up(0.75)
	motion.play(&"stumble", null)
	look(cat)
	Sfx.play(&"gasp", motion.head_at(), -2.0)
	World.noise(global_position, 0.5, &"steps", self)
	tripped.emit(cat)


## Robin loses their balance. cause: puddle soap ball cat robot sled ... push: what hit them, metres per second. False when it cannot be now. See HumanFall.
func slip(cause: StringName, push := Vector3.ZERO) -> bool: return fall.slip(cause, push)


## Every order ends at once, whatever it was.
func let_all_go() -> void:
	var what := order
	var had := busy() or trip != null
	if trip:
		trip.end()
		trip = null
	for i in 2: hands.unfollow(i)
	hands.strokes = false
	hands.cancel_down()
	step_over(Vector3.ZERO)
	_jobs.clear()
	_after.clear()
	_started = false
	_hold_up = 0.0
	way = null
	gone = 0.0
	speed = 0.0
	turning = 0.0
	yaw_goal = yaw
	motion.crouch = Vector2.ZERO
	order = &""
	if had: lost.emit(what)


## The cat sits on their head: they see nothing.
func is_blind() -> bool: return rodeo.on


## The hand that is free, the wanted one if it can be. "" = both are full.
func free_hand(wanted: String) -> String:
	if not hands.holds(_side(wanted)): return wanted
	var other := "l" if wanted == "r" else "r"
	return "" if hands.holds(_side(other)) else other


func door(o: Dictionary) -> Door:
	if doors.is_empty() and World.house:
		for d: Door in World.house.find_children("*", "Door", true, false): doors[d.title] = d
	return doors.get(Plan.OPENINGS.find_key(o))


## The map of the free floor. It takes 0.2 s, so the game makes it at the start. When something new came into the house, another thread makes the next map, and Robin uses the old one until it is ready.
func learn_house() -> void:
	if map:
		_learn_again = true
		return
	map = HumanMap.new(World.stage, global_position)
	door(Plan.OPENINGS.front)


func _learn() -> void:
	if _next_map == null:
		if not _learn_again: return
		_learn_again = false
		_next_map = HumanMap.new(World.stage, global_position, true)
	elif _learning < 0:
		if _next_map.look(1500.0): _learning = WorkerThreadPool.add_task(_next_map.work)
	elif WorkerThreadPool.is_task_completed(_learning):
		WorkerThreadPool.wait_for_task_completion(_learning)
		_learning = -1
		map = _next_map
		_next_map = null


func stop() -> void:
	_begin(&"stop", [[func() -> void:
		if way: way.stop_after(gone, speed), func() -> bool: return way == null]], true)


func face(direction: Vector3) -> void:
	_begin(&"face", [_turn_job(atan2(-direction.x, -direction.z))])


func sit(at: Transform3D, lean := 6.0) -> void:
	var ahead := -at.basis.orthonormalized().z
	ahead.y = 0.0
	ahead = ahead.normalized()
	var seat := Transform3D(Basis.looking_at(ahead), at.origin)
	var before := _before_seat(at)
	var jobs := []
	if motion.posture in [&"stand", &"floor"]:
		if map and before.distance_to(global_position) > 0.6:
			jobs.append([func() -> void: trip = HumanTrip.new(self, before, _yaw_of(seat), true), func() -> bool: return trip == null])
		elif before.distance_to(global_position) > 0.03: jobs.append([func() -> void: set_off([before]), func() -> bool: return way == null])
		jobs.append(_turn_job(atan2(-ahead.x, -ahead.z)))
	jobs.append([motion.sit.bind(seat, lean), motion.settled])
	_begin(&"sit", jobs, not motion.posture in [&"stand", &"floor"])


## How far before the middle of a seat Robin stands to sit down on it.
static func seat_way(high: float) -> float: return lerpf(0.43, 0.33, smoothstep(0.50, 0.74, high))


func stand() -> void: _begin(&"stand", [])


## roll: 1 on the left side, 0 on the back, -1 on the right side. Without it Robin lies on the side and looks to where they came from.
func lie(at: Transform3D, roll := INF) -> void:
	if motion.posture == &"lie":
		if roll != INF: turn_over(roll)
		return
	var jobs := []
	if motion.posture in [&"stand", &"floor"]:               # no edge was chosen: the nearer side of the bed
		var p := at.affine_inverse() * global_position
		var side := signf(p.x) if p.x != 0.0 else 1.0
		var edge := Transform3D(at.basis.orthonormalized() * Basis(Vector3.UP, -PI * 0.5 * side), at * Vector3(0.62 * side, 0.0, 0.30))
		sit(edge, 0.0)
		jobs = _jobs
	jobs.append([motion.lie.bind(at.orthonormalized(), roll), motion.settled])
	_begin(&"lie", jobs, true)


func turn_over(roll: float) -> void: _begin(&"turn_over", [[motion.turn_over.bind(roll), motion.settled]], true)


func crouch(bend_degrees: float, squat: float) -> void:
	_begin(&"crouch", [[func() -> void: motion.crouch = Vector2(deg_to_rad(bend_degrees), squat), motion.settled]])


func busy() -> bool: return not _jobs.is_empty()


## Is there a move between two postures, a step or a turn?
func still() -> bool: return _jobs.is_empty() and way == null and absf(turning) < 0.01 and motion.settled() and not motion.feet.busy


## keep: Robin stays in the present posture, else the first job is to stand up.
func _begin(what: StringName, jobs: Array, keep := false) -> void:
	order = what
	for i in 2: hands.unfollow(i)
	hands.strokes = false
	if trip:
		trip.end()
		trip = null
	if not keep:
		motion.crouch = Vector2.ZERO
		if motion.posture == &"lie": jobs.push_front([func() -> void: motion.sit(motion._sat, 0.0), motion.settled])
		if motion.posture != &"stand" or motion.poses.moving:
			jobs.insert(1 if motion.posture == &"lie" else 0, [func() -> void:
				if motion.posture != &"stand": motion.rise(), motion.settled])
		elif motion.low.at.x > 0.05 or motion.low.at.y > 0.05: jobs.push_front([func() -> void: pass, func() -> bool: return motion.low.at.x < 0.12 and motion.low.at.y < 0.08 or _job_time > 1.2])           # a broom in low hands keeps Robin bent until they walk
	if what != &"walk" and what != &"go_to" and what != &"stop" and what != &"shut" and way and not jobs.is_empty(): way.stop_after(gone, speed)
	_jobs = jobs
	_started = false
	_after.clear()


func _turn_job(to: float) -> Array:
	return [func() -> void: yaw_goal = to, func() -> bool: return absf(angle_difference(yaw, yaw_goal)) < 0.01 and absf(turning) < 0.05 and not motion.feet.busy]


## Walks along points now. rounds: how early each corner is cut, one number for every point.
func set_off(points: Array, rounds := PackedFloat32Array()) -> void:
	_after.clear()
	var cuts := PackedFloat32Array([0.0])
	var list := PackedVector3Array([global_position])
	if way and speed > 0.15 and not points.is_empty():           # on the move: the new way begins in the old direction, and to go back Robin stops first
		var ahead := way.at(gone + 0.05) - way.at(gone - 0.05)
		var to := Vector3(points[0].x - global_position.x, 0.0, points[0].z - global_position.z)
		if ahead.angle_to(to) > 1.75:
			way.stop_after(gone, speed)
			_after = points
			_rounds = rounds
			return
		if ahead.angle_to(to) > 0.10:
			list.append(global_position + ahead.normalized() * minf(0.12 + 0.32 * speed, to.length() * 0.45))
			cuts.append(Way.ROUND)
	for i in points.size():
		var q := Vector3(points[i].x, global_position.y, points[i].z)
		if q.distance_to(list[-1]) <= 0.02: continue
		list.append(q)
		cuts.append(rounds[i] if i < rounds.size() else Way.ROUND)
	gone = 0.0
	way = Way.new(list, SPEEDS[style], cuts, haste()) if list.size() > 1 else null
	if way == null and trip == null: arrived.emit()


## Who runs after a cat starts, stops and turns harder than one who walks.
func haste() -> float: return 2.4 if style == &"chase" else 1.0


# --- arms, eyes, small plays, clothes ---

static func _side(side: String) -> int: return 0 if side.begins_with("l") else 1


## The hand goes to a point and stays there. Robin bends, squats and turns as far as it is needed. palm: side, down, up, ahead or nothing (it fits the height). by_tip: the tip of the index finger
## goes there. False when the point is too far away: Robin has to walk nearer first.
func reach(side: String, point: Variant, palm: StringName = &"", by_tip := false) -> bool:
	var i := _side(side)
	motion.arms.reach(i, point, palm, by_tip)
	return motion.arms.can(i, motion.arms.point(i, global_transform.affine_inverse()), by_tip)


func let_go(side: String) -> void: motion.rest_arm(_side(side), 0.75)


## 0 = flat hand, 1 = fist, -1 = as it comes. A mug wants 0.6.
func grip(side: String, how: float) -> void: motion.arms.grip[_side(side)] = how


func look(point: Variant) -> void: motion.face.target = point


func mood(what: StringName) -> void: motion.face.mood = what


func sleep(on := true) -> void: motion.face.asleep = on


## See HumanMotionPlays for the names. spot: the place in the world that the play is about.
func play(what: StringName, spot: Variant = null) -> bool:
	if not HumanMotionPlays.has(what): return false
	motion.play(what, spot)
	return true


func stop_play() -> void: motion.stop_play()


func playing() -> StringName: return motion.plays.title


## Pyjama in the night, bathrobe for breakfast, else day clothes.
static func outfit_at(hour: float) -> String:
	if hour < 6.4 or hour >= 22.0: return "pyjama"
	return "robe" if hour < 8.2 else "day"


func dress(hour: float) -> void:
	var o := outfit_at(hour)
	if body.outfit != o: body.wear(o)
	body.glasses = o != "pyjama"


## Puts Robin somewhere at once, standing.
func teleport(pos: Vector3, to_yaw := 0.0) -> void:
	_jobs.clear()
	_after.clear()
	if trip: trip.end()
	trip = null
	step_over(Vector3.ZERO)
	_hold_up = 0.0
	way = null
	speed = 0.0
	turning = 0.0
	yaw = to_yaw
	yaw_goal = to_yaw
	global_transform = Transform3D(Basis(Vector3.UP, to_yaw), pos)
	_quiet = 3
	_shapes(false)
	reset_physics_interpolation()
	motion.restart()


# --- to see and to speak ---

## Is it in the view of Robin, with nothing in between? node: the cat, a thing, anything. most: metres.
func sees(node: Node3D, most := 9.0) -> bool:
	if not is_instance_valid(node) or motion.face.asleep: return false
	var points := PackedVector3Array()
	if node is Cat:
		var ahead := -node.global_basis.z
		points = PackedVector3Array([node.global_position + Vector3.UP * 0.10, node.global_position + ahead * 0.20 + Vector3.UP * (0.20 if (node as Cat).crouch < 0.5 else 0.10), node.global_position - ahead * 0.16 + Vector3.UP * 0.10])
	elif node is Prop: points.append((node as Prop).center())
	else: points.append(node.global_position)
	return _sees_one(points, node, most)


## The same for a place in the world.
func sees_point(point: Vector3, most := 9.0) -> bool:
	return not motion.face.asleep and _sees_one(PackedVector3Array([point]), null, most)


func _sees_one(points: PackedVector3Array, node: Node3D, most: float) -> bool:
	var from := motion.head_at() + Vector3.UP * 0.04
	var view := motion._x.basis * (Basis(motion.rig.head) * Vector3.FORWARD)
	for p in points:
		var v := p - from
		var far := v.length()
		if far > most or view.angle_to(v) > (1.05 if far > 1.6 else 1.35): continue               # what is near is also seen out of the corner of the eye
		var hit := World.ray(from, p, World.SOLID, [lap.get_rid(), sleeper.get_rid()])
		if hit.is_empty() or node != null and hit.collider == node or hit.position.distance_to(p) < 0.03: return true
	return false


## Speaks from the mouth, with moving lips. Words in capitals are clear, see Voice, and on the screen the others are "blah". Returns how many seconds it takes.
func say(line: String, how: StringName = &"calm") -> float:
	var long := Voice.say(line, how, mouth)
	_talk_left = long + 0.6
	Bus.human_said.emit(MindWords.heard(line), how, mouth.global_position)
	return long


func _process(dt: float) -> void:
	mouth.global_position = motion.head_at() + motion._x.basis * (Basis(motion.rig.head) * Vector3(0.0, -0.045, -0.10))
	if _talk_left > 0.0:
		_talk_left -= dt
		motion.face.talk = Voice.mouth() if _talk_left > 0.0 else 0.0


# --- the hands ---

func _give_up() -> void:
	var what := order
	_begin(&"", [])
	lost.emit(what)


## The hands are full, or there is nothing to do it with.
func _refuse(what: StringName) -> void: lost.emit.call_deferred(what)


## Goes so near that a hand gets to a point. where: a Callable that gives the point, because it may move. The hand is chosen here and stays in _with.
func _near_job(where: Callable, side := "", leaf: Leaf = null, to := 1.0, both := false) -> Array:
	return [func() -> void:
		var p: Vector3 = where.call()
		_with = side
		var here := global_transform.affine_inverse() * p
		var s := side if side != "" else free_hand("r" if here.x > -0.05 else "l")
		if both: s = "r"
		var beside := absf(atan2(-here.x, -here.z))
		if s != "" and beside < 0.7 and Vector2(here.x, here.z).length() < (0.45 if both else 0.62) and motion.arms.can(_side(s), here) and (leaf == null or not hands._in_leaf(leaf, global_position, to)):
			_with = s
			return
		var spot := hands.spot(p, side if not both else "r", leaf, to, both)
		if spot.is_empty():
			_give_up.call_deferred()
			return
		_with = spot[2]
		trip = HumanTrip.new(self, spot[0], spot[1], true), func() -> bool: return trip == null and way == null]


var _with := "r"


func _hand_is_there(i: int, p: Vector3, most: float) -> bool:
	return _job_time > most or _job_time > 0.45 and motion.hand_at(i).distance_to(p) < 0.022


## Takes a loose thing into a hand. side: "l", "r" or "" (the better one).
func pick_up(thing: Prop, side := "") -> void:
	if side == "" and free_hand("r") == "" or side != "" and hands.holds(_side(side)):
		_refuse(&"pick_up")
		return
	var at := func() -> Vector3: return thing.center()
	_begin(&"pick_up", [_near_job(at, side),
		[func() -> void:
			var i := _side(_with)
			var g := hands.grab_point(i, thing, thing.global_transform)
			look(thing)
			motion.arms.grip[i] = 0.05
			reach(_with, g[0], g[1]), func() -> bool: return _hand_is_there(_side(_with), hands.grab_point(_side(_with), thing, thing.global_transform)[0], 1.7)],
		[func() -> void:
			var i := _side(_with)
			if not is_instance_valid(thing) or thing.carried or thing.is_broken or motion.hand_at(i).distance_to(thing.center()) > 0.35:
				let_go(_with)
				grip(_with, -1.0)
				_give_up.call_deferred()
				return
			motion.arms.grip[i] = hands.grip_of(thing), func() -> bool: return _job_time > 0.22],
		[func() -> void:
			var i := _side(_with)
			if not is_instance_valid(thing) or thing.carried or thing.is_broken:          # while the fingers closed somebody else has taken it
				let_go(_with)
				grip(_with, -1.0)
				look(null)
				_give_up.call_deferred()
				return
			hands.grab(i, thing)
			hands.take_up(i)
			look(null), func() -> bool: return _job_time > 0.6]])


func held(side: String) -> Prop: return hands.held[_side(side)] as Prop


## Puts the thing of a hand down. place: the middle of its underside, a Vector3 or a Transform3D.
func put_down(side: String, place: Variant) -> void:
	var i := _side(side)
	var thing := held(side)
	if thing == null: return
	var to: Transform3D = place if place is Transform3D else Transform3D(Basis(Vector3.UP, thing.global_basis.get_euler().y), place)
	var goal := func() -> Array: return hands.grab_point(i, thing, to)
	_begin(&"put_down", [_near_job(func() -> Vector3: return to * thing.look.box.get_center(), side),
		[func() -> void:
			var g: Array = goal.call()
			look(to.origin)
			reach(side, (g[0] as Vector3) + Vector3.UP * 0.012, g[1])
			motion.arms.grip[i] = hands.grip_of(thing), func() -> bool: return _hand_is_there(i, goal.call()[0] + Vector3.UP * 0.012, 1.7)],
		[hands.set_down.bind(i, to), func() -> bool: return hands.held[i] == null],
		[func() -> void:
			motion.arms.grip[i] = 0.05, func() -> bool: return _job_time > 0.18],
		[func() -> void:
			let_go(side)
			grip(side, -1.0)
			look(null), func() -> bool: return _job_time > 0.45]])


## Back to where the thing belongs.
func put_back(side: String) -> void:
	if held(side): put_down(side, held(side).home)


func drop(side: String) -> void:
	hands.let_fall(_side(side), global_basis * Vector3(0.0, 0.0, -speed))
	let_go(side)


## Opens a cupboard, a drawer, the refrigerator. to: 0 shut .. 1 as far as it goes.
func open(leaf: Leaf, to := 1.0) -> void:
	_begin(&"open" if to > leaf.amount else &"close", [_near_job(func() -> Vector3: return leaf.global_transform * leaf.handle, "", leaf, to),
		[func() -> void:
			look(leaf.global_transform * leaf.handle)
			hands.follow(_side(_with), leaf, leaf.handle, &"" if leaf.slides else &"side", 0.62), func() -> bool: return _hand_is_there(_side(_with), leaf.global_transform * leaf.handle, 1.5)],
		[func() -> void: leaf.open(to, 0.0 if leaf.slides else 1.15), func() -> bool:
			var i := _side(_with)
			if hands._follow[i] and _far_from_hand(leaf.global_transform * leaf.handle): hands.unfollow(i)
			return _job_time > 0.2 and not leaf.is_moving() or _job_time > 6.0],
		[func() -> void:
			hands.unfollow(_side(_with))
			look(null), func() -> bool: return _job_time > 0.4]])


func close(leaf: Leaf) -> void: open(leaf, 0.0)


## Shuts the door of a room by hand, from the side where Robin is.
func shut(d: Door) -> void:
	_begin(&"shut", [[func() -> void:
		trip = HumanTrip.new(self, global_position)
		trip.shut_first(d), func() -> bool: return trip == null]])


func _far_from_hand(p: Vector3) -> bool:
	var v := global_transform.affine_inverse() * p
	return Vector2(v.x, v.z).length() > 0.74 or v.z > 0.12


## Goes to the cat, bends down and takes it on the arm. "lost" when the cat does not wait.
func take_cat() -> void:
	var cat := World.cat as Cat
	if cat == null or cat.mode == Cat.Mode.CARRIED or hands.holds(0) or hands.holds(1):
		_refuse(&"take_cat")
		return
	var at := func() -> Vector3: return cat.global_position + Vector3.UP * 0.10
	_begin(&"take_cat", [_near_job(at, "", null, 1.0, true),
		[func() -> void:
			look(cat)
			var g := hands.cat_points(cat)
			for i in 2: hands.follow(i, cat, g[i], &"side", 0.16), func() -> bool: return _job_time > 1.5 or _job_time > 0.7 and motion.hand_at(0).distance_to(at.call()) < 0.17 and motion.hand_at(1).distance_to(at.call()) < 0.17],
		[func() -> void:
			if cat.heaviness() > 3.0: Bus.human_reacted.emit(&"too_heavy", cat)          # forty kilograms (src/goat/charms/heavy.gd)
			if cat.heaviness() > 3.0 or cat.mode != Cat.Mode.GROUND or motion.hand_at(0).distance_to(at.call()) > 0.32 or motion.hand_at(1).distance_to(at.call()) > 0.32:
				look(null)
				_give_up.call_deferred()
				return
			hands.lift_cat(), func() -> bool: return not hands.cat_moves() and motion.low.at.length() < 0.12 or _job_time > 5.0],
		[look.bind(null), func() -> bool: return true]])


## Sets the cat down. place: a point on the floor or on furniture, or nothing: right here.
func put_cat(place: Variant = null) -> void:
	if not hands.cat_on_arm: return
	var spot := [Vector3.ZERO]
	var jobs := []
	if place is Vector3: jobs.append(_near_job(func() -> Vector3: return place + Vector3.UP * 0.10, "", null, 1.0, true))
	jobs.append([func() -> void:
		spot[0] = place if place is Vector3 else global_transform * Vector3(0.0, 0.0, -0.40)
		look(spot[0])
		hands.lower_cat(Transform3D(Basis(Vector3.UP, yaw + 0.9), (spot[0] as Vector3) + Vector3.UP * 0.02)), func() -> bool: return not hands.cat_moves()])
	jobs.append([hands.free_cat, func() -> bool: return _job_time > 0.5])
	jobs.append([look.bind(null), func() -> bool: return true])
	_begin(&"put_cat", jobs)


## The cat sits on their head: both hands take it, and it is set down on the floor.
func cat_off_head() -> void:
	_begin(&"cat_off_head", [
		[func() -> void: if way: way.stop_after(gone, speed), func() -> bool: return way == null and _job_time > 0.35],
		[func() -> void: if World.cat and (World.cat as Cat).mode == Cat.Mode.RIDE: hands.lift_cat(), func() -> bool: return not hands.cat_moves()],
		[func() -> void:
			if not hands.cat_on_arm: return
			var spot: Vector3 = global_transform * Vector3(0.0, 0.0, -0.40)
			look(spot)
			hands.lower_cat(Transform3D(Basis(Vector3.UP, yaw + 0.9), spot + Vector3.UP * 0.02)), func() -> bool: return not hands.cat_moves()],
		[hands.free_cat, func() -> bool: return _job_time > 0.5],
		[look.bind(null), func() -> bool: return true]], true)


## The cat on the arm is stroked until stop_stroke() or the next order. A cat that lies or sits within reach is stroked where it is.
func stroke_cat(seconds := 6.0) -> void:
	var cat := World.cat as Cat
	if cat == null: return
	if hands.cat_on_arm:
		_begin(&"stroke", [[func() -> void: hands.strokes = true, func() -> bool: return _job_time > seconds], [func() -> void: hands.strokes = false, func() -> bool: return true]], true)
		return
	var from := cat.global_position
	var first := _near_job(func() -> Vector3: return cat.global_position + Vector3.UP * 0.18)
	if motion.posture == &"sit" and global_position.distance_to(cat.global_position) < 1.05:                # on the lap or beside it: Robin stays seated
		first = [func() -> void: _with = "r" if (global_transform.affine_inverse() * cat.global_position).x > -0.05 else "l", func() -> bool: return true]
	_begin(&"stroke", [first,
		[func() -> void:
			look(cat)
			hands.follow(_side(_with), cat, Vector3(0.0, 0.26, -0.12), &"down", 0.10), func() -> bool: return _job_time > 0.8],
		[func() -> void: from = cat.global_position, func() -> bool:
			var f: Variant = hands._follow[_side(_with)]
			if f == null or cat.global_position.distance_to(from) > 0.35: return true
			var k := fposmod(_job_time / 1.6, 1.0)
			var on := smoothstep(0.0, 0.7, k) - smoothstep(0.7, 1.0, k)
			var high: float = {&"lie": 0.150, &"loaf": 0.185, &"sleep": 0.145, &"curl": 0.145, &"sit": 0.300}.get(cat.pose, 0.245)
			f[1] = Vector3(0.0, high - (0.10 * on if cat.pose == &"sit" else 0.0) + 0.05 * sin(PI * clampf((k - 0.7) / 0.3, 0.0, 1.0)), lerpf(-0.13, 0.13, on))
			return _job_time > seconds],
		[func() -> void:
			hands.unfollow(_side(_with))
			look(null), func() -> bool: return _job_time > 0.5]], motion.posture == &"sit")


## Fetches the broom, goes to a place and sweeps there for some seconds.
func sweep(place: Variant, seconds := 8.0) -> void:
	if hands.held[0] or hands.held[1] or hands.cat_on_arm:
		_refuse(&"sweep")
		return
	var jobs := []
	if hands.broom == null:
		if map and Plan.stations.has(&"broom"): jobs.append(_trip_job(&"broom"))
		jobs.append([hands.take_broom.bind(true), func() -> bool: return _job_time > 0.8])
	if map: jobs.append(_trip_job(place))
	jobs.append([func() -> void: play(&"sweep"), func() -> bool: return _job_time > seconds])
	jobs.append([stop_play, func() -> bool: return _job_time > 0.6])
	_begin(&"sweep", jobs)


func put_broom() -> void:
	if hands.broom == null: return
	_begin(&"put_broom", [_trip_job(&"broom"), [hands.take_broom.bind(false), func() -> bool: return _job_time > 0.6]])


# --- 60 times a second ---

func _exit_tree() -> void:
	if _learning >= 0: WorkerThreadPool.wait_for_task_completion(_learning)
	_learning = -1
	_next_map = null


func _physics_process(dt: float) -> void:
	_learn()
	fall.tick(dt)
	rodeo.tick(dt)
	if fall.holds():
		hands.tick(dt)
		global_transform = Transform3D(Basis(Vector3.UP, yaw), global_position)
		_follow()
		return
	fall.watch()
	_work()
	hands.tick(dt)
	if trip:
		trip.tick(dt)
		if trip.done:
			var gave_up := trip.lost
			trip_lost_by_cat = trip.by_cat
			trip = null
			if gave_up:
				_jobs.clear()
				lost.emit(order)
			else: arrived.emit()
	_travel(dt)
	_turn(dt)
	global_transform = Transform3D(Basis(Vector3.UP, yaw), global_position)
	_follow()


func _work() -> void:
	if _jobs.is_empty(): return
	_job_time += get_physics_process_delta_time()
	if not _started:
		_started = true
		_job_time = 0.0
		(_jobs[0][0] as Callable).call()
		return
	if not (_jobs[0][1] as Callable).call(): return
	_jobs.pop_front()
	_started = false
	if _jobs.is_empty(): finished.emit(order)


func _travel(dt: float) -> void:
	if way == null:
		speed = move_toward(speed, 0.0, 3.0 * dt)
		return
	var left := way.length - gone
	yaw_goal = way.yaw(gone + 0.10 + 0.22 * speed)
	var off := absf(angle_difference(yaw, yaw_goal))
	var top := way.speed(gone) * pace * (1.0 - smoothstep(0.55, 1.15, off))                 # a wrong direction is turned away on the spot
	if _hold_up > 0.0:
		_hold_up -= dt
		speed = move_toward(speed, 0.0, 3.0 * dt)
	else: speed = move_toward(speed, maxf(top, 0.03 if off < 0.8 else 0.0), (GAIN * haste() if top > speed else 2.4 * haste()) * dt)
	var step := minf(speed * dt, left)
	gone += step
	var p := way.at(gone)
	global_position = Vector3(p.x, global_position.y, p.z)
	if way.length - gone < 0.002:
		speed = 0.0
		yaw_goal = way.yaw(way.length)
		way = null
		gone = 0.0
		step_over(Vector3.ZERO)
		if not _after.is_empty(): set_off(_after.duplicate(), _rounds)
		elif trip == null: arrived.emit()


func _turn(dt: float) -> void:
	var left := angle_difference(yaw, yaw_goal)
	if absf(left) < 0.002 and absf(turning) < 0.06:
		yaw = yaw_goal
		turning = 0.0
		return
	var want := clampf(left * 4.6, -TURN, TURN)
	turning = move_toward(turning, want, 11.0 * dt)
	yaw = wrapf(yaw + turning * dt, -PI, PI)


## The solid shapes go with the body. The lap is there while Robin sits still.
func _follow() -> void:
	if _quiet > 0:
		_quiet -= 1
		if _quiet == 0: _shapes(true)
	var r := motion.rig
	var stands := motion.posture == &"stand" and not motion.poses.moving
	if stands and motion.low.at == Vector3.ZERO:
		_trunk.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.28, 0.0))
	else:
		var a := r.hips_at
		var y := (r.neck_at - a).normalized()
		var x := y.cross(Vector3.BACK if absf(y.z) < 0.9 else Vector3.UP).normalized()
		_trunk.transform = Transform3D(Basis(x, y, x.cross(y)), a.lerp(r.neck_at, 0.5) + y * 0.04)
	var sits := motion.posture == &"sit" and not motion.poses.moving
	if sits:
		var l := motion.lap()
		_lap_shape.transform = Transform3D(l.basis, l.origin + l.basis.y * 0.028)
	if _lap_shape.disabled == sits:
		_lap_shape.disabled = not sits
		if not sits: _cat_off_lap()
	var floor_sit := motion.posture == &"floor"
	var lies := motion.posture == &"lie" and not motion.poses.moving or floor_sit and motion.falls.t > motion.falls.hit_at
	if _sleep_shapes[0].disabled == lies: _lie_solid(lies)


## The lying body as five capsules. When Robin turns over or gets up, a cat on it makes a small hop and lands on the bed.
func _lie_solid(on: bool) -> void:
	var r := motion.rig
	var ends := [[r.hips_at, r.neck_at], [r.hip[0], r.knee[0]], [r.hip[1], r.knee[1]], [r.knee[0], r.ankle[0]], [r.knee[1], r.ankle[1]]]
	for k in 5:
		var c := _sleep_shapes[k]
		c.disabled = not on
		if not on: continue
		var a: Vector3 = ends[k][0]
		var b: Vector3 = ends[k][1]
		var y := (b - a).normalized()
		var x := y.cross(Vector3.UP if absf(y.y) < 0.9 else Vector3.BACK).normalized()
		c.transform = Transform3D(Basis(x, y, x.cross(y)), a.lerp(b, 0.5))
		var s := c.shape as CapsuleShape3D
		s.height = maxf(a.distance_to(b) + s.radius * 1.2, s.radius * 2.0 + 0.01)
	_legs.disabled = on or _quiet > 0 or fall.holds()            # the upright shape stands beside the bed and means nothing now
	var cat := World.cat as Cat
	if on or cat == null or cat.mode != Cat.Mode.GROUND or cat.floor_body != sleeper: return
	cat.acts.stop()
	cat.leap.fall(-cat.global_basis.z * 0.3, 1.3)


## A cat on the lap jumps down when Robin gets up, ahead and to the side, so that it does not fall between legs and seat.
func _cat_off_lap() -> void:
	var cat := World.cat as Cat
	if cat == null or cat.mode != Cat.Mode.GROUND or cat.floor_body != lap: return
	var side := 1.0 if (global_transform.affine_inverse() * cat.global_position).x >= 0.0 else -1.0
	cat.acts.stop()
	cat.leap.fall(global_basis * Vector3(1.15 * side, 0.0, -1.25), 1.5)


func _shapes(on: bool) -> void:
	_legs.disabled = not on
	_trunk.disabled = not on


func _step(_i: int, at: Vector3, surf: StringName) -> void:
	fall.on_foot(at)
	var floor_is := &"foot_sock_wood"
	if surf == &"tile" or surf == &"stone" or surf == &"ceramic": floor_is = &"foot_sock_tile"
	elif surf == &"carpet" or surf == &"fabric": floor_is = &"foot_sock_carpet"
	Sfx.play(floor_is, at, {&"tiptoe": -14.0, &"hurry": 3.0, &"tired": -2.0}.get(style, 0.0) if motion.feet.walks else -7.0)


## A way over the floor: corners are cut round, and it knows how fast one can go at every place.
class Way extends RefCounted:
	const STEP := 0.04
	const ROUND := 0.50              ## a corner begins this much before its point
	var length := 0.0
	var _at := PackedVector3Array()
	var _yaw := PackedFloat32Array()
	var _fast := PackedFloat32Array()
	var _gap := STEP
	var _hard := 1.0                 ## see haste()


	func _init(points: PackedVector3Array, top: float, rounds := PackedFloat32Array(), hard := 1.0) -> void:
		_hard = hard
		var fine := PackedVector3Array([points[0]])
		for i in range(1, points.size() - 1):
			var p := points[i]
			var a := points[i - 1] - p
			var b := points[i + 1] - p
			var r := minf(rounds[i] if i < rounds.size() else ROUND, minf(a.length(), b.length()) * 0.48)
			var from := p + a.normalized() * r
			var to := p + b.normalized() * r
			for k in 11:
				var u := k / 10.0
				fine.append(from.lerp(p, u).lerp(p.lerp(to, u), u))
		fine.append(points[-1])
		var far := PackedFloat32Array([0.0])
		for i in range(1, fine.size()): far.append(far[-1] + fine[i].distance_to(fine[i - 1]))
		length = far[-1]
		var n := maxi(ceili(length / STEP), 2)
		_gap = length / n
		var k := 0
		for i in n + 1:
			var s := minf(i * _gap, length)
			while k < far.size() - 2 and far[k + 1] < s: k += 1
			_at.append(fine[k].lerp(fine[k + 1], clampf((s - far[k]) / maxf(far[k + 1] - far[k], 0.00001), 0.0, 1.0)))
		for i in n + 1:
			var d := _at[mini(i + 1, n)] - _at[maxi(i - 1, 0)]
			_yaw.append(atan2(-d.x, -d.z))
		for i in n + 1:
			var bend := absf(angle_difference(_yaw[maxi(i - 1, 0)], _yaw[mini(i + 1, n)])) / (2.0 * _gap)
			_fast.append(minf(top, sqrt(0.95 * hard / maxf(bend, 0.001))))
		_brake()


	func _brake() -> void:
		_fast[-1] = 0.0
		for i in range(_fast.size() - 2, -1, -1): _fast[i] = minf(_fast[i], sqrt(_fast[i + 1] * _fast[i + 1] + 2.0 * Human.BRAKE * _hard * _gap))


	func at(s: float) -> Vector3:
		var f := clampf(s / _gap, 0.0, _at.size() - 1.001)
		var i := int(f)
		return _at[i].lerp(_at[i + 1], f - i)


	func yaw(s: float) -> float:
		var f := clampf(s / _gap, 0.0, _yaw.size() - 1.001)
		var i := int(f)
		return lerp_angle(_yaw[i], _yaw[i + 1], f - i)


	## The fastest speed at a place, so that the end is reached softly.
	func speed(s: float) -> float:
		var f := clampf(s / _gap, 0.0, _fast.size() - 1.001)
		var i := int(f)
		var a := _fast[i]
		var b := _fast[i + 1]
		return sqrt(lerpf(a * a, b * b, f - i))


	## Cuts the way so short that Robin stops as soon as it goes well.
	func stop_after(gone: float, v: float) -> void:
		var end := minf(gone + maxf(v * v / (2.0 * Human.BRAKE * _hard), 0.05) + 0.12, length)
		var n := clampi(ceili(end / _gap), 1, _at.size() - 1)
		_at.resize(n + 1)
		_yaw.resize(n + 1)
		_fast.resize(n + 1)
		length = n * _gap
		_brake()
