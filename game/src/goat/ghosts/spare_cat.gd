class_name SpareCat
extends RefCounted
## The cat that did not survive, for the rest of its visit. It lies there, gets up, sits, washes a paw, thinks about it, and goes round a corner, where it is gone. Nobody has ever seen it vanish.
## Whoever sniffs at it wakes it. Whoever touches it afterwards has met themselves, and there is nothing but a little fur.

enum { LIES, ROLLS, SITS, WASHES, JUMPS, GOES }

const LONG := Vector2(4.0, 5.5)  ## seconds that it lies there
const SNIFF := 0.55              ## metres
const TOUCH := 0.27
const UNSEEN := 0.35             ## seconds without anybody's eyes on it

var body: SecondCat
var is_gone := false
var stage := LIES
var _t := 0.0
var _lies := 4.5
var _lick := 0.0
var _unseen := 0.0
var _walks := 0


## Made while Smokey still falls about, and nobody sees it yet: so the change itself is not a long picture.
func _init() -> void:
	body = SecondCat.make(World.stage, &"smokey", NineLives.LAYER)
	body.set_active(false)
	_lies = randf_range(LONG.x, LONG.y)


## From now on it lies there. snap: how Smokey lies at this moment.
func lie(snap: Dictionary) -> void:
	body.body.dress()                            # the hit may have left something in the fur
	body.set_active(true)
	body.apply_pose(snap)
	to_lamps(body)


## The lamps treat it like the two others who always move (MoverLamps). Without that every lamp draws all its shadows again in every picture, for the bell on a collar.
## All cats of this picture layer share the lamps of the first one, two that choose for themselves would take them away from each other.
static func to_lamps(of: SecondCat) -> void:
	var lamps := _lamps()
	if lamps and not lamps.movers.any(func(m: Dictionary) -> bool: return m.bit == NineLives.LAYER): MoverLamps.add(of.body, NineLives.LAYER, 0.15)


## And everything as before. A lamp that did not light this cat would not light the next one either.
static func from_lamps(of: SecondCat) -> void:
	var lamps := _lamps()
	if lamps == null: return
	for i in range(lamps.movers.size() - 1, -1, -1):
		if not is_same(lamps.movers[i].root, of.body): continue
		lamps._forget(i)
		for id: StringName in World.light.lamps: (World.light.lamps[id].light as Light3D).light_cull_mask |= NineLives.LAYER


static func _lamps() -> MoverLamps: return World.light.get_node_or_null(^"MoverLamps") as MoverLamps if World.light else null


func tick(dt: float) -> void:
	if is_gone: return
	if not is_instance_valid(body):
		is_gone = true
		return
	_t += dt
	var far := body.at.distance_to(World.cat.global_position)
	match stage:
		LIES: if _t > _lies or _t > 1.6 and far < SNIFF: _get_up()
		ROLLS: if _t > 0.6: _sit_down()
		SITS: if _t > 1.7: _next(WASHES, &"groom")
		WASHES: _wash(dt)
		JUMPS: if not body.goes(): _go()
		GOES: _walk(dt)
	if stage != LIES and _t > 0.4 and far < TOUCH: _meet()


func _next(to: int, pose: StringName) -> void:
	stage = to
	_t = 0.0
	body.act(pose)


## First onto the belly, then it turns to the one who is in its place now, and sits down.
func _get_up() -> void:
	body.wake(0.45)
	body.look_to(World.cat)
	_next(ROLLS, &"lie")


func _sit_down() -> void:
	var to := World.cat.global_position - body.at
	if Vector2(to.x, to.z).length() > 0.1: body.turn_to(atan2(-to.x, -to.z))
	Sfx.play(&"meow_question", body.at + Vector3.UP * 0.2, -4.0, 0.94)
	_next(SITS, &"sit")


func _wash(dt: float) -> void:
	_lick -= dt
	if _lick < 0.0:
		_lick = randf_range(0.34, 0.48)
		Sfx.play(&"lick", body.nose(), 2.0)
	if _t < 2.8: return
	if body.at.y > 0.12 and _jump_down(): return
	_go()


## From a table or a cupboard to the floor before it.
func _jump_down() -> bool:
	for i in 24:
		var a := TAU * (i % 8) / 8.0
		var p := Vector3(body.at.x + cos(a) * (0.6 + 0.25 * (i / 8)), 0.0, body.at.z + sin(a) * (0.6 + 0.25 * (i / 8)))
		if (World.cat as Cat).finder.is_blocked(p) or not World.ray(body.at + Vector3.UP * 0.25, Vector3(p.x, body.at.y + 0.2, p.z), World.SOLID).is_empty(): continue
		_next(JUMPS, &"")
		body.jump_to(p)
		return true
	return false


## Round the nearest corner: through a doorway, and there beside it.
func _go() -> void:
	_next(GOES, &"")
	_unseen = 0.0
	_walks += 1
	var best := []
	var least := INF
	for n: StringName in Plan.OPENINGS:
		var o: Dictionary = Plan.OPENINGS[n]
		if not o.kind in ["arch", "door"] or o.kind == "door" and World.house.doors[n].angle < 0.7: continue
		var f := Shell.frame(o)
		for side: float in [1.0, -1.0]:
			if WallRing.of(Plan.room_at(f * Vector3(0.0, 0.0, -0.4 * side))) != WallRing.of(Plan.room_at(body.at)): continue
			for end: float in [1.0, -1.0]:
				var corner := f * Vector3(end * (Shell.width(o) * 0.5 + 0.45), 0.0, 0.42 * side)
				if (World.cat as Cat).finder.is_blocked(corner): continue
				var far := body.at.distance_to(corner) + randf() * 0.8 + (3.0 if corner.distance_to(World.cat.global_position) < 1.2 else 0.0)
				if far >= least: continue
				least = far
				best = [f * Vector3(0.0, 0.0, -0.3 * side), f * Vector3(0.0, 0.0, 0.35 * side), corner]
	if best.is_empty(): return body.act(&"loaf")
	var way := []
	var map: HumanMap = (World.human as Human).map if World.human else null
	var route := map.way(body.at, best[0]) if map else null
	if route: for p in route.points: way.append(p)
	body.go(way + best, 0.95)


## It is gone as soon as nobody looks. As long as somebody follows it, it goes on.
func _walk(dt: float) -> void:
	_unseen = 0.0 if Toys.is_seen(body.at + Vector3.UP * 0.1, 0.2) else _unseen + dt
	if _t > 1.0 and _unseen > UNSEEN: leave()
	elif not body.goes() and _t > 2.0 and _walks < 6: _go()
	elif not body.goes(): body.act(&"loaf")


## The player has met themselves.
func _meet() -> void:
	Ghosts.me.walls.signs.pop(body.at + Vector3.UP * 0.12)
	Grains.burst(&"fluff", body.at + Vector3.UP * 0.12, 16, 0.6, Color(0.52, 0.52, 0.54))
	Bus.trick.emit(&"met", "Met yourself", 40, body.at)
	Ghosts.me.think("met", ["You have met YOURSELF. You were both very polite."])
	leave()


func leave() -> void:
	if is_gone: return
	is_gone = true
	if not is_instance_valid(body): return
	from_lamps(body)
	body.release()
