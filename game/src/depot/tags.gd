extends Node
## The labels. What wears a label is treated as the label says: the cat, a loose thing, a mover, the hand of the arm. Here are only the rules, part "labels" draws, prints and throws them.
## Each machine asks orders(bearer) for what lies before it and acts for itself.

signal put_on(bearer: Node3D, kind: StringName, by_cat: bool)
signal taken_off(bearer: Node3D, kind: StringName, why: StringName)        ## why: done, old, off, passed, pushed (too many), slippery, home

const KINDS: Array[StringName] = [&"express", &"fragile", &"dangerous", &"heavy", &"cat", &"return"]
## goal: where it wants to go. pace: how much faster everybody does it. distance: metres that machines keep from it. crew: how many movers carry it.
const ORDERS := {
	&"express": {"goal": &"tube", "pace": 2.0, "distance": 0.0, "crew": 1}, &"fragile": {"goal": &"table", "pace": 0.3, "distance": 0.6, "crew": 1},
	&"dangerous": {"goal": &"away", "pace": 1.6, "distance": 4.0, "crew": 0}, &"heavy": {"goal": &"scale", "pace": 0.5, "distance": 0.0, "crew": 6},
	&"cat": {"goal": &"box", "pace": 1.0, "distance": 0.0, "crew": 1}, &"return": {"goal": &"van", "pace": 1.0, "distance": 0.0, "crew": 1},
}
const LASTS := 40.0                            ## seconds
const LASTS_LESS := {&"dangerous": 12.0}
const MOST := 8                                ## live labels in the whole hall
const EACH := 2                                ## and on one bearer
const HARD := 1.0                              ## metres per second: a harder bump passes a label on
const LOCK := 1.0                              ## seconds in which it does not go back to where it came from. On to a third one it may go at once
const FUSS := 4.0                              ## for a label that the cat has put on a machine

var _live: Array[Dictionary] = []              ## the oldest first: {bearer, kind, left, by_cat, at, normal, from, lock}
var _slippery := {}


func _physics_process(dt: float) -> void:
	for i in range(_live.size() - 1, -1, -1):
		if i >= _live.size(): continue          # whoever heard of the last one has taken off more
		var l := _live[i]
		l.left -= dt
		l.lock -= dt
		if not is_instance_valid(l.bearer): _live.remove_at(i)
		elif l.left <= 0.0: _drop(l, &"old")


## at and normal: the place on the bearer, in the world. False: nothing sticks.
func put(bearer: Node3D, kind: StringName, by_cat := false, at := Vector3.INF, normal := Vector3.UP) -> bool:
	if not can_wear(bearer) or not ORDERS.has(kind): return false
	var again := _find(bearer, kind)
	if not again.is_empty(): _live.erase(again)          # the same once more: it begins anew, and nobody has to hear of it
	else: _make_room(bearer)
	var here := bearer.global_transform.affine_inverse()
	_live.append({"bearer": bearer, "kind": kind, "left": float(LASTS_LESS.get(kind, LASTS)), "by_cat": by_cat,
		"at": here * at if at != Vector3.INF else Vector3.INF, "normal": (here.basis * normal).normalized(), "from": null, "lock": 0.0})
	if not again.is_empty(): return true
	if by_cat and is_machine(bearer): _pulse_add()
	put_on.emit(bearer, kind, by_cat)
	return true


## The newest one, &"" none.
func of(bearer: Node3D) -> StringName:
	for i in range(_live.size() - 1, -1, -1): if is_same(_live[i].bearer, bearer): return _live[i].kind
	return &""


func has(bearer: Node3D, kind: StringName) -> bool: return not _find(bearer, kind).is_empty()


## The original sender stays with the paper, even after a collision.
func by_cat(bearer: Node3D, kind: StringName) -> bool:
	return _find(bearer, kind).get("by_cat", false)


## All labels of a bearer, the oldest first.
func kinds(bearer: Node3D) -> Array[StringName]:
	var list: Array[StringName] = []
	for l in _live: if is_same(l.bearer, bearer): list.append(l.kind)
	return list


## Its job is done, or it fell off. All labels of the bearer, or only this kind.
func off(bearer: Node3D, why: StringName = &"done", kind: StringName = &"") -> void:
	for l: Dictionary in _live.duplicate():
		if is_same(l.bearer, bearer) and (kind == &"" or l.kind == kind) and _live.has(l): _drop(l, why)


func bearers(kind: StringName = &"") -> Array[Node3D]:
	var list: Array[Node3D] = []
	for l in _live: if is_instance_valid(l.bearer) and (kind == &"" or l.kind == kind) and not list.has(l.bearer): list.append(l.bearer)
	return list


## {goal, pace, distance, crew}, empty without a label. Two labels: the goal of the newer one, the larger crew and distance, the paces multiplied.
func orders(bearer: Node3D) -> Dictionary:
	var all := {}
	for l in _live:
		if not is_same(l.bearer, bearer): continue
		var o: Dictionary = ORDERS[l.kind]
		if all.is_empty(): all = o.duplicate()
		else: all = {"goal": o.goal, "pace": all.pace * o.pace, "distance": maxf(all.distance, o.distance), "crew": maxi(all.crew, o.crew)}
	return all


## Where a label sticks, in the space of its bearer: {at, normal, left}. at is INF when nobody has said it.
func place_of(bearer: Node3D, kind: StringName) -> Dictionary:
	var l := _find(bearer, kind)
	return {} if l.is_empty() else {"at": l.at, "normal": l.normal, "left": l.left}


## Two things have hit each other. The label of the first one goes over, or else that of the second one.
func bump(a: Node3D, b: Node3D, speed: float) -> bool:
	if speed <= HARD or a == b: return false
	return _pass_on(a, b) or _pass_on(b, a)


## Peanuts in the fur: what sticks falls off, and nothing new sticks.
func slippery(bearer: Node3D, on: bool) -> void:
	if on:
		_slippery[bearer.get_instance_id()] = true
		off(bearer, &"slippery")
	else: _slippery.erase(bearer.get_instance_id())


func can_wear(bearer: Node3D) -> bool:
	if not is_instance_valid(bearer) or _slippery.has(bearer.get_instance_id()): return false
	return bearer is Cat or bearer is Prop or is_machine(bearer)


static func is_machine(n: Node3D) -> bool: return n.is_in_group(&"depot_mover") or n.is_in_group(&"depot_arm")


## The cat goes home.
func sleep() -> void:
	while not _live.is_empty(): _drop(_live[0], &"home")
	_slippery.clear()


func _find(bearer: Node3D, kind: StringName) -> Dictionary:
	for l in _live: if is_same(l.bearer, bearer) and l.kind == kind: return l
	return {}


func _make_room(bearer: Node3D) -> void:
	var worn := kinds(bearer)
	if worn.size() >= EACH: off(bearer, &"pushed", worn[0])
	if _live.size() >= MOST: _drop(_live[0], &"pushed")


func _drop(l: Dictionary, why: StringName) -> void:
	_live.erase(l)
	if is_instance_valid(l.bearer): taken_off.emit(l.bearer, l.kind, why)


func _pass_on(a: Node3D, b: Node3D) -> bool:
	if not can_wear(b): return false
	for i in range(_live.size() - 1, -1, -1):
		var l := _live[i]
		if not is_same(l.bearer, a) or l.lock > 0.0 and is_same(l.from, b) or has(b, l.kind): continue
		var worn := kinds(b)
		if worn.size() >= EACH: off(b, &"pushed", worn[0])
		l.bearer = b
		l.from = a
		l.lock = LOCK
		l.at = Vector3.INF
		_live.erase(l)          # on its new bearer it is the newest
		_live.append(l)
		taken_off.emit(a, l.kind, &"passed")
		if l.by_cat and is_machine(b): _pulse_add()
		put_on.emit(b, l.kind, l.by_cat)
		return true
	return false


func _pulse_add() -> void: get_parent().get_parent().pulse.add(FUSS, &"label")
