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
##   reach(side, point, palm)  let_go(side)  grip(side, 0 .. 1)  look(point)  play(name, spot)  stop_play()        side: "l" or "r"
## Points may be a Vector3 or a Node3D that moves. Everything is in metres and world space.

signal arrived
signal lost(order: StringName)                   ## there is no way to that place
signal finished(order: StringName)
signal tripped(cat: Node3D)                      ## Robin has stumbled over the cat
signal wait_for_cat                              ## the cat is in the way and Robin waits

const TURN := 2.7                ## fastest turn, radians per second
const GAIN := 1.25               ## m/s in a second
const BRAKE := 0.95
const SPEEDS := {&"walk": 0.95, &"tired": 0.52, &"hurry": 1.65, &"tiptoe": 0.42}

var style: StringName = &"walk"
var yaw := 0.0
var yaw_goal := 0.0
var turning := 0.0               ## radians per second
var speed := 0.0
var way: Way                     ## null while Robin does not walk
var gone := 0.0                  ## metres done on it
var trip: HumanTrip              ## null while Robin does not go anywhere by go_to()
var map: HumanMap                ## the free floor of the house, made at the start
var pace := 1.0                  ## all speeds are multiplied by this
var over := Vector3.ZERO         ## a thing on the way that Robin steps over: from, to (metres of the way), height. z = 0: nothing
var clumsy := 0.4                ## how likely it is that a cat between the feet makes Robin stumble
var doors := {}                  ## name of the opening -> Door
var order: StringName = &""      ## the last order
var body: HumanBody
var motion: HumanMotion
var solid: AnimatableBody3D      ## the cat cannot walk through it, layer L_HUMAN
var lap: StaticBody3D            ## a warm place for the cat, only while Robin sits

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


## The hand that is free, the wanted one if it can be. "" = both are full.
func free_hand(wanted: String) -> String: return wanted


func door(o: Dictionary) -> Door:
	if doors.is_empty() and World.house:
		for d: Door in World.house.find_children("*", "Door", true, false): doors[d.title] = d
	return doors.get(Plan.OPENINGS.find_key(o))


## The map of the free floor. It takes 0.2 s, so the game makes it at the start.
func learn_house() -> void:
	map = HumanMap.new(World.stage, global_position)
	door(Plan.OPENINGS.front)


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
	if motion.posture == &"stand":
		if map and before.distance_to(global_position) > 0.6:
			jobs.append([func() -> void: trip = HumanTrip.new(self, before, _yaw_of(seat), true), func() -> bool: return trip == null])
		elif before.distance_to(global_position) > 0.03: jobs.append([func() -> void: set_off([before]), func() -> bool: return way == null])
		jobs.append(_turn_job(atan2(-ahead.x, -ahead.z)))
	jobs.append([motion.sit.bind(seat, lean), motion.settled])
	_begin(&"sit", jobs, motion.posture != &"stand")


## How far before the middle of a seat Robin stands to sit down on it.
static func seat_way(high: float) -> float: return lerpf(0.43, 0.33, smoothstep(0.50, 0.74, high))


func stand() -> void: _begin(&"stand", [])


## roll: 1 on the left side, 0 on the back, -1 on the right side. Without it Robin lies on the side and looks to where they came from.
func lie(at: Transform3D, roll := INF) -> void:
	if motion.posture == &"lie":
		if roll != INF: turn_over(roll)
		return
	var jobs := []
	if motion.posture == &"stand":               # no edge was chosen: the nearer side of the bed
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
	if trip:
		trip.end()
		trip = null
	if not keep:
		motion.crouch = Vector2.ZERO
		if motion.posture == &"lie": jobs.push_front([func() -> void: motion.sit(motion._sat, 0.0), motion.settled])
		if motion.posture != &"stand" or motion.poses.moving:
			jobs.insert(1 if motion.posture == &"lie" else 0, [func() -> void:
				if motion.posture != &"stand": motion.rise(), motion.settled])
		elif motion.low.at.x > 0.05 or motion.low.at.y > 0.05: jobs.push_front([func() -> void: pass, func() -> bool: return motion.low.at.x < 0.12 and motion.low.at.y < 0.08])
	if what != &"walk" and what != &"go_to" and what != &"stop" and way and not jobs.is_empty(): way.stop_after(gone, speed)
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
	way = Way.new(list, SPEEDS[style], cuts) if list.size() > 1 else null
	if way == null and trip == null: arrived.emit()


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


# --- 60 times a second ---

func _physics_process(dt: float) -> void:
	_work()
	if trip:
		trip.tick(dt)
		if trip.done:
			var gave_up := trip.lost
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
	if not _started:
		_started = true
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
	else: speed = move_toward(speed, maxf(top, 0.03 if off < 0.8 else 0.0), (GAIN if top > speed else 2.4) * dt)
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


	func _init(points: PackedVector3Array, top: float, rounds := PackedFloat32Array()) -> void:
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
			_fast.append(minf(top, sqrt(0.95 / maxf(bend, 0.001))))
		_brake()


	func _brake() -> void:
		_fast[-1] = 0.0
		for i in range(_fast.size() - 2, -1, -1): _fast[i] = minf(_fast[i], sqrt(_fast[i + 1] * _fast[i + 1] + 2.0 * Human.BRAKE * _gap))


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
		var end := minf(gone + maxf(v * v / (2.0 * Human.BRAKE), 0.05) + 0.12, length)
		var n := clampi(ceili(end / _gap), 1, _at.size() - 1)
		_at.resize(n + 1)
		_yaw.resize(n + 1)
		_fast.resize(n + 1)
		length = n * _gap
		_brake()
