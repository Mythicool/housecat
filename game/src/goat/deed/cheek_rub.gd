class_name CheekRub
extends Node3D
## The cheek along the edge of a thing, then the flank, then the tail. The cat walks beside whatever is there: along a sofa, round a corner, round the leg of a table or of Robin, for as long as the key is held.
## It is what CatActs calls `what`: it says where the cat stands (spot), and that place moves. This node itself is where the cheek touches, the pose turns the head to it.
##   feel()  the nearest thing that can be owned, or {}        start(found)  step(dt)  stop()        path: where the cheek has been

const REACH := 0.36              ## metres from the cat to the thing
const RAYS := 48                 ## a leg of a table is four centimetres wide
const FEEL_AT: Array[float] = [0.12, 0.20]
const FLANK_AT: Array[float] = [0.12, 0.145, 0.20]           ## a low shelf is a thin board, just as high as a belly
const GAP := 0.092               ## from the middle of the cat to the thing: the fur touches it
const GAP_LEG := 0.068           ## trousers give way, and the solid shape of a person is wider than a leg
const WALK := 0.27               ## metres per second
const FASTER := 0.46             ## with the stick along the edge
const TURN := 3.4                ## radians per second round a corner
const PRESS := 0.16              ## seconds until the cheek lies on it
const CHEEK := 0.17              ## metres ahead of the middle of the cat
const STEP := 0.045              ## a floor may be so much higher or lower
const FAN := 4                   ## rays to each side
const SPREAD := 0.26             ## radians between two of them

var pose: StringName = &"rub"
var spot := Transform3D.IDENTITY
var on := false
var target := {}                 ## {id, body, point, normal} of what it touches now
var path := PackedVector3Array() ## places of the cheek, one every few centimetres
var gone := 0.0                  ## metres along the edge
var time := 0.0
var stick := Vector3.ZERO        ## where the player pushes meanwhile, in the world
var push := Vector2.ZERO         ## the same as the fingers do it. The camera turns with the cat, so only here a new push can be told from the old one, and only a new one leads away
var leaves := false              ## the player walks away from the thing

var cat: Cat
var _ahead := Vector3.FORWARD
var _side := 1.0                 ## 1 = the thing is at the right
var _away := Vector3.BACK        ## flat, from the thing to the cat
var _face := Vector3.BACK        ## the same for the last side that was flat
var _far := 0.0
var _v := 0.0
var _turned := 0.0
var _lost := 0.0


func _init(of: Cat) -> void:
	cat = of
	name = "CheekRub"
	top_level = true


# =====================================================================  what is there

## The nearest thing beside the cat that can be owned. Walls are in the way, but nobody owns a wall.
func feel() -> Dictionary:
	var best := {}
	var least := INF
	var mid := cat.global_position
	var ahead := cat.ahead()
	for high in FEEL_AT:
		for i in RAYS:
			var a := TAU * i / RAYS
			var way := Vector3(sin(a), 0.0, cos(a))
			var from := mid + Vector3.UP * high
			var h := cat.ray(from, from + way * REACH, World.SOLID | World.L_PROPS | World.L_HUMAN)
			if h.is_empty() or absf(h.normal.y) > 0.75: continue
			var score := from.distance_to(h.position) + 0.05 * (1.0 - way.dot(ahead)) + (0.03 if high > 0.15 else 0.0)
			if score >= least: continue
			var id := Belongings.find(h.collider, h.position)
			if id == &"": continue
			least = score
			best = {"id": id, "body": h.collider, "point": h.position, "normal": Vector3(h.normal.x, 0.0, h.normal.z).normalized()}
	return best


# =====================================================================  along it

## Begins where the cat stands now. False when it cannot.
func start(found: Dictionary) -> bool:
	target = found
	_away = found.normal
	_face = _away
	var along := Vector3(-_away.z, 0.0, _away.x)
	var want := stick if stick.length() > 0.3 else cat.ahead()
	if want.dot(along) < 0.0: along = -along
	if absf(want.normalized().dot(along)) < 0.35 and _free_way(-along) > _free_way(along) + 0.15: along = -along          # nose to the wood: to the side with more room
	_side = 1.0 if (-_away).dot(_right(along)) > 0.0 else -1.0
	_ahead = cat.ahead()
	_v = 0.0
	_turned = 0.0
	_lost = 0.0
	_goal = along
	_meant = Vector2.ZERO
	gone = 0.0
	time = 0.0
	leaves = false
	path.clear()
	spot = Transform3D(Basis(Vector3.UP, cat.yaw), cat.global_position)
	global_position = found.point
	on = cat.do_verb(&"rub", self)
	return on


var _goal := Vector3.FORWARD     ## the way that the nose should point
var _meant := Vector2.ZERO       ## the push that the cat follows now


static func _right(ahead: Vector3) -> Vector3: return Vector3(-ahead.z, 0.0, ahead.x)


func _free_way(way: Vector3) -> float:
	var from := cat.global_position + Vector3.UP * 0.12 + _away * 0.05
	var h := cat.ray(from, from + way * 0.8, World.SOLID)
	return 0.8 if h.is_empty() else from.distance_to(h.position)


## Moves the place of the cat along the thing. Called before the cat itself in every tick. False: there is nothing any more.
func step(dt: float) -> bool:
	if not on or not is_instance_valid(target.body): return false
	time += dt
	var p := spot.origin
	# A moving floor can leave the fixed rubbing place behind.
	if _floor(p) == INF: return false
	var gap := GAP_LEG if target.id == Belongings.ROBIN else GAP
	var h := _nearest(p)
	if h.is_empty():                             # it ends here: round the end of it
		_lost += dt
		if _lost > 1.1: return false
		var turn := -_side * TURN * dt * smoothstep(0.0, 0.1, _v)
		_goal = _goal.rotated(Vector3.UP, turn)
		_away = _away.rotated(Vector3.UP, turn)
	else:
		_lost = 0.0
		var flat := Vector3(h.normal.x, 0.0, h.normal.z).normalized()
		var off_it := Vector3(p.x - h.position.x, 0.0, p.z - h.position.z)
		var corner := off_it.length() > 0.01 and off_it.normalized().dot(flat) < 0.97
		if corner:                               # or only a small step in the same side? The arm of a sofa stands out a little from its seat
			var more := _touch(p + _goal * CHEEK, -_face)
			var on_it := Vector3.ZERO if more.is_empty() else p + _goal * CHEEK - (more.position as Vector3)
			if not more.is_empty() and (more.normal as Vector3).dot(_face) > 0.9 and absf(on_it.dot(_face) - gap) < 0.07:
				corner = false
				flat = _face
				off_it = on_it
		if not corner: _face = flat
		_away = off_it.normalized() if corner else flat          # at a corner: away from the edge. The normals of its two sides would send the cat to and fro
		_far = off_it.dot(_away)
		var along := _right(_away) * _side
		var lean := clampf((_far - gap) * 5.0, -0.5, 0.7)
		var want := (along * cos(lean) - _away * sin(lean)).normalized()
		_goal = _goal.rotated(Vector3.UP, clampf(_goal.signed_angle_to(want, Vector3.UP), -TURN * 2.0 * dt, TURN * 2.0 * dt))
		target.point = h.position
		target.normal = _away
		if h.collider != target.body:
			var id := Belongings.find(h.collider, h.position)
			if id != &"":
				if id != target.id: path.clear()
				target.id = id
				target.body = h.collider
	# the nose comes round at the beginning, quickly but not at once
	var off := _ahead.signed_angle_to(_goal, Vector3.UP)
	var quick := lerpf(9.0, 6.0, smoothstep(0.0, 0.5, time))
	_turned = clampf(off * 12.0, -quick, quick)
	_ahead = _ahead.rotated(Vector3.UP, _turned * dt).normalized()
	var want_v := WALK
	if stick.length() > 0.3:
		if _meant.length() < 0.3 or absf(_meant.angle_to(push)) > 0.5:
			_meant = push
			leaves = stick.normalized().dot(_away) > 0.6 or stick.normalized().dot(_goal) < -0.8
		want_v = FASTER
	else: _meant = Vector2.ZERO
	if absf(off) > 0.5: want_v *= 0.35
	if _blocked(p): want_v = 0.0
	_v = move_toward(_v, want_v * smoothstep(0.05, 0.35, time), 1.6 * dt)
	var go := _ahead * _v * dt
	if not h.is_empty(): go -= _away * clampf(_far - gap, -0.6 * dt, (0.55 if time < 0.6 else 0.2) * dt)              # to the thing
	var next := p + go
	var y := _floor(next)
	if y == INF or _floor(next + _ahead * 0.13) == INF:
		_v = 0.0
		next = p
	else: next.y = move_toward(p.y, y, 0.4 * dt)
	gone += next.distance_to(p)
	spot = Transform3D(Basis(Vector3.UP, atan2(-_ahead.x, -_ahead.z)), next)
	_put_cheek(h)
	return true


## From where it looks best (a yaw for the camera): from the free side and a little from behind. So nothing comes between at a corner.
func view() -> float:
	var look := _ahead * 0.65 - _away * 0.75
	return atan2(-look.x, -look.z)


## The nearest place of the thing, felt with a fan of rays on the side where it was a moment ago.
func _nearest(p: Vector3) -> Dictionary:
	var best := {}
	var least := INF
	var to := 0.0
	for k in FAN * 2 + 5:
		var a := (k - FAN) * SPREAD
		if k > FAN * 2:                          # finer, round the best of them. A flat side does not need that
			if best.is_empty() or (best.normal as Vector3).dot((-_away).rotated(Vector3.UP, to)) < -0.97: break
			a = to + [0.5, -0.5, 0.25, -0.25][k - FAN * 2 - 1] * SPREAD
		var h := _touch(p, (-_away).rotated(Vector3.UP, a))
		if h.is_empty(): continue
		var far := Vector2(h.position.x - p.x, h.position.z - p.z).length() + (0.0 if h.collider == target.body else 0.03)
		if far >= least: continue
		least = far
		best = h
		if k <= FAN * 2: to = a
	return best


func _touch(p: Vector3, way: Vector3) -> Dictionary:
	var best := {}
	var least := INF
	for high in FLANK_AT:
		var from := p + Vector3.UP * high
		var h := cat.ray(from, from + way * (REACH + 0.04), World.SOLID | World.L_PROPS | World.L_HUMAN)
		if h.is_empty() or absf(h.normal.y) > 0.75 or from.distance_to(h.position) >= least: continue
		least = from.distance_to(h.position)
		best = h
	return best


## Where the cheek lies on it: a little ahead, at the height of the head.
func _put_cheek(h: Dictionary) -> void:
	var from := spot.origin + _ahead * CHEEK + Vector3.UP * 0.20
	var at := cat.ray(from, from - _away * REACH, World.SOLID | World.L_PROPS | World.L_HUMAN)
	var touches := not at.is_empty() and absf(at.normal.y) < 0.75
	if touches: global_position = at.position + (at.normal as Vector3) * 0.006
	elif not h.is_empty(): global_position = (h.position as Vector3) + Vector3.UP * 0.05
	if not touches or time < PRESS + 0.2: return
	if path.is_empty() or path[-1].distance_to(global_position) > 0.045: path.append(global_position)


func _blocked(p: Vector3) -> bool:
	for high: float in [FLANK_AT[0], FLANK_AT[1]]:
		var from := p + Vector3.UP * high
		var h := cat.ray(from, from + _ahead * 0.29, World.SOLID | World.L_HUMAN)
		if not h.is_empty() and (h.normal as Vector3).dot(_ahead) < -0.5: return true
	return false


func _floor(p: Vector3) -> float:
	var h := cat.ray(p + Vector3.UP * (STEP + 0.02), p + Vector3.DOWN * (STEP + 0.02), World.SOLID | World.L_PROPS)
	return INF if h.is_empty() else (h.position as Vector3).y


func stop() -> void:
	on = false
	if is_instance_valid(cat) and cat.acts.what == self: cat.acts.stop()


# =====================================================================  called by CatActs

func begin(_cat: Cat) -> void: pass


## The legs walk: the speed that the cat has after its brake is the speed of the place that moves.
func tick(c: Cat, dt: float) -> bool:
	if not on: return false
	c.ground_move.vel = _ahead * (_v / (1.0 - minf(18.0 * dt, 0.9)))
	c.turn = _turned + signf(_turned) * 170.0 * dt if absf(_turned) > 0.02 else 0.0
	return true


func end(_cat: Cat) -> void: on = false


func cancel(_cat: Cat) -> void: on = false
