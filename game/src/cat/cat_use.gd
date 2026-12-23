class_name CatUse
extends Node
## Key "use" (node "Use" of the cat): eat, drink, scratch, open, curl up. Ten times a second it looks for the best thing in reach. best is an Interact or null, words() is the text for the screen.
## Pressing the key again ends what the cat does.

signal changed(best: Interact)

var cat: Cat
var best: Interact
var _wait := 0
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


func _physics_process(_dt: float) -> void:
	_wait -= 1
	var busy := cat.acts.is_busy()
	if _wait <= 0:
		_wait = 6
		var was: Variant = best
		best = null if busy or cat.mode != Cat.Mode.GROUND or cat.locked or cat.stalking or cat.holding or absf(cat.speed) > 1.6 else _find()
		if not is_same(was, best): changed.emit(best)
	if not Input.is_action_just_pressed(&"use") or World.state != &"playing": return
	if busy: cat.acts.stop()
	elif is_instance_valid(best) and best.can(cat): cat.do_verb(best.verb, best)


func _find() -> Interact:
	var nose := cat.global_transform * Vector3(0, 0.10, -0.18)
	_q.transform.origin = nose
	var list := _own.duplicate()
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
