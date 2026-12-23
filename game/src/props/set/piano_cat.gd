class_name PianoCat
extends Node
## A cat on the keys: every paw plays what lies below it, and holds it down until it is lifted. Robin's piano is LivingPiano, this only listens to the paws.
## Bus.mischief: piano 6 for every twelve notes. Bus.cat_did(&"piano") with the first note of a piece.

var piano: LivingPiano
var notes := 0
var _held := [[], [], [], []]
var _last := -100.0


static func place(p: LivingPiano) -> PianoCat:
	var c := PianoCat.new()
	c.piano = p
	c.name = "PianoCat"
	p.add_child(c)
	PawPlaces.add(p, AABB(Vector3(-0.64, 0.66, -0.60), Vector3(1.28, 0.12, 0.21)), c._down, c._up)
	return c


func _down(i: int, at: Vector3) -> void:
	# a paw is wider than a key: mostly two, sometimes three neighbours
	var keys := {}
	for x: float in ([-0.012, 0.012] if randf() < 0.75 else [-0.016, 0.0, 0.016]):
		var key := piano.key_at(at + piano.global_basis.x * x)
		if key >= 0: keys[key] = true
	var cat := World.cat as Cat
	var hard := clampf(0.35 + absf(cat.speed) * 0.5 + cat.recover, 0.3, 1.0)
	for key: int in keys:
		piano.press(key, 1.0)
		Sfx.note(&"piano", key + 21, at, linear_to_db(hard))
		_held[i].append(key)
		notes += 1
		if notes % 12 == 0: Bus.mischief.emit(&"piano", piano, 6, at)
	if keys.is_empty(): return
	World.noise(at, 0.30 + 0.35 * hard, &"piano", piano)
	if Props.now() - _last > 8.0: Bus.cat_did.emit(&"piano", piano)
	_last = Props.now()


func _up(i: int) -> void:
	for key: int in _held[i]: piano.press(key, 0.0)
	_held[i].clear()
