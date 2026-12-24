class_name CatUse
extends Node
## Key "use" (node "Use" of the cat): eat, drink, scratch, open, curl up. Ten times a second it looks for the best thing in reach. best is an Interact or null, words() is the text for the screen.
## Pressing the key again ends what the cat does.

signal changed(best: Interact)

const EARLY := 0.7

var cat: Cat
var best: Interact
var _wait := 0
var _early := 0.0                          ## the key came a little before the thing was in reach, or in a run: it still counts for so long
var _own: Array[Interact] = []             ## not hanging on a thing: scratching what is in front, kneading what is below
var _q := PhysicsShapeQueryParameters3D.new()


func _init(of: Cat) -> void:
	cat = of
	name = "Use"
	var s := SphereShape3D.new()
	s.radius = 0.36
	_q.shape = s
	_q.collision_mask = World.L_INTERACT
	_q.collide_with_areas = true
	_q.collide_with_bodies = false
	_own = [Uses.Scratch.new(), Uses.Knead.new()]
	for i in _own: add_child(i)


func words() -> String:
	return best.prompt if is_instance_valid(best) else ""


func _physics_process(dt: float) -> void:
	_wait -= 1
	var busy := cat.acts.is_busy()
	if _wait <= 0:
		_wait = 6
		var was: Variant = best
		best = null if busy or cat.mode != Cat.Mode.GROUND or cat.locked or cat.stalking or cat.holding or absf(cat.speed) > 1.6 else _find()
		if not is_same(was, best): changed.emit(best)
	_early -= dt
	if World.state != &"playing":
		_early = 0.0
		return
	if Input.is_action_just_pressed(&"use"):
		if busy:
			cat.acts.stop()
			return
		_early = EARLY
	if _early > 0.0 and not busy and (not is_instance_valid(best) or best in _own) and Engine.get_physics_frames() % 3 == 0 and cat.mode == Cat.Mode.GROUND and not cat.locked and not cat.stalking and not cat.holding:
		var more := _find(0.75)
		if more: best = more                   # in a run it jumps right in, and to what it has bumped away it walks
	if _early <= 0.0 or busy or not is_instance_valid(best) or best.can(cat) != true: return
	if best in _own and _early > 0.05 and Sled.all.any(func(b: Variant) -> bool: return is_instance_valid(b) and b.awake and b.global_position.distance_to(cat.global_position) < 1.0): return          # nobody wants to scratch the box that slides away before the nose
	_early = 0.0
	cat.do_verb(best.verb, best)


func _find(far := 0.36) -> Interact:
	var nose := cat.global_transform * Vector3(0, 0.10, -0.18 if far < 0.5 else -0.45)
	(_q.shape as SphereShape3D).radius = far
	_q.transform.origin = nose
	var list := _own.duplicate() if far < 0.5 else []
	for h: Dictionary in cat.space.intersect_shape(_q, 16):
		if h.collider is Interact: list.append(h.collider)
	var aim := cat.view_dir()
	var eye := cat.view_from()
	var top := 0.0
	var found: Interact = null
	for i: Interact in list:
		var score := i.rank
		if not i in _own:
			var flat := i.global_position - cat.global_position
			flat.y = 0.0
			score += (flat.normalized().dot(cat.ahead()) if flat.length() > 0.10 else 1.0) * 0.6 + (i.global_position - eye).normalized().dot(aim) * 1.1 - i.global_position.distance_to(nose) * 1.7
		else: score += 1.0
		if i == best: score += 0.2
		if score > top and i.can(cat):
			top = score
			found = i
	return found
