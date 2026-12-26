class_name GardenHunt
extends Node3D
## A quiet cat gets time to aim. A noisy one has to intercept the mouse on its way to cover.
## Only a real landing or paw contact counts. After a catch the mouse is safe until the next outing.

const Mouse := preload("res://src/goat/hunt/field_mouse.gd")
const Run := preload("res://src/goat/hunt/mouse_run.gd")
const FIRST := Vector2(-2.74, 11.93)
const REACH := 0.31
const WHO := &"field_mouse"
enum Phase { FORAGE, LISTEN, FLEE, CAUGHT, RELEASED, HIDDEN }

var mouse: Mouse
var phase := Phase.FORAGE
var catches := 0
var escapes := 0
var active := false
var _cat: Cat
var _run: Run
var _rng := RandomNumberGenerator.new()
var _pos := FIRST
var _goal := FIRST
var _yaw := 0.0
var _speed := 0.0
var _wait := 0.0
var _sleep := 0.0
var _watching := false
var _hinted := false
var _aimed := false
var _hole := 0


func _ready() -> void:
	name = "GardenHunt"
	hide()
	_cat = World.cat as Cat
	var paw := _cat.get_node_or_null(^"Paw") as CatPaw
	if paw: paw.swatted.connect(_swatted)
	Bus.cat_did.connect(_did)
	Bus.cat_meowed.connect(_meow)
	Bus.spells_end.connect(_end)


func _exit_tree() -> void:
	_watch(false)


func _end(why: StringName) -> void:
	_watch(false)
	if why != &"paused":
		active = false
		hide()


func _wake() -> void:
	if not mouse:
		_run = Run.new()
		add_child(_run)
		mouse = Mouse.new()
		add_child(mouse)
	active = true
	show()
	_hinted = false
	_aimed = false
	phase = Phase.FORAGE
	_wait = 2.8
	_speed = 0.0
	_yaw = -0.86
	_place(FIRST)


func _place(p: Vector2) -> void:
	_pos = p
	_goal = p
	_run.start(p)
	mouse.show()
	_draw(0.0)
	mouse.reset_physics_interpolation()


func _physics_process(dt: float) -> void:
	if not active:
		_sleep -= dt
		if _sleep > 0.0: return
		_sleep = 0.22
	if World.state != &"playing": return
	var cat := _flat(_cat.global_position)
	if cat.y < 7.8 or cat.y > 16.0 or cat.x > 3.5 or cat.x < -11.0:
		if active: _end(&"left")
		return
	if not active: _wake()
	_wait -= dt
	if phase == Phase.HIDDEN:
		if _wait <= 0.0: _emerge(cat)
		return
	var gap := cat.distance_to(_pos)
	var facing := (_pos - cat).normalized().dot(_flat(_cat.ahead()))
	_watch(gap < 3.65 and facing > 0.18 and _cat.mode == Cat.Mode.GROUND and not _cat.is_busy())
	if phase == Phase.CAUGHT:
		# Lift a paw, walk off or simply wait. Never lock the cat to the mouse.
		if _wait <= 0.0 or cat.distance_to(_goal) > 0.18 or _cat.mode != Cat.Mode.GROUND:
			_bolt(true)
		else:
			_pos = _pos.move_toward(_goal + _flat(_cat.ahead()) * 0.28, dt * 2.0)
	elif phase == Phase.FORAGE or phase == Phase.LISTEN:
		_listen(gap, facing)
	if phase != Phase.CAUGHT: _move(dt)
	if phase != Phase.HIDDEN: _draw(dt)


func _listen(gap: float, facing: float) -> void:
	if not _hinted and gap < 4.3 and _cat.global_position.z > 9.25 and _cat.mode == Cat.Mode.GROUND:
		_hinted = true
		Bus.thought.emit("A mouse! Hold %s to stalk. Let go to pounce." % KeyCap.word("stalk"), 3.6)
		Sfx.play(&"rustle", mouse.global_position, 7.0)
	var pouncing := _cat.mode == Cat.Mode.LEAP and _cat.leap.kind == &"pounce"
	if pouncing: return
	var quiet := _cat.stalking or _cat.sneaking
	var speed := _flat(_cat.velocity).length()
	if gap < 0.19 or (gap < 2.85 and speed > 2.2) or (gap < 1.72 and not quiet and speed > 0.62):
		_bolt(false)
		return
	if not quiet: _aimed = false
	if gap < 2.7 and (quiet or gap < 1.65):
		if phase != Phase.LISTEN:
			phase = Phase.LISTEN
			_goal = _pos
			_wait = 7.5
		if _wait <= 0.0:
			_bolt(false)
		elif not _aimed and facing > 0.8 and _cat.stalking and _cat.wiggle > 0.80 and _on_target():
			_aimed = true
			Bus.thought.emit("Now! Let go.", 1.0)
		elif not _aimed and gap < 0.49 and facing > 0.85 and _cat.sneaking:
			_aimed = true
			Bus.thought.emit("Tap %s. Soft paws." % _paw_key(), 1.4)
	elif phase == Phase.LISTEN or (_wait <= 0.0 and _goal == _pos):
		phase = Phase.FORAGE
		var dart := Vector2.RIGHT.rotated(_rng.randf_range(-PI, PI)) * _rng.randf_range(0.42, 1.15)
		_goal = (_pos + dart).clamp(Vector2(-6.1, 10.45), Vector2(-1.05, 12.93))
		_wait = _rng.randf_range(1.75, 3.3)
		if _cat.global_position.z > 9.2: Sfx.play(&"rustle", mouse.global_position, 4.0)


## Tell the player when the current stalk would land within reach. The actual catch is checked on arrival.
func _on_target() -> bool:
	var d := _flat(_cat.acts.stalk_face())
	var far := clampf(d.length(), 0.3, lerpf(1.2, CatActs.REACH, _cat.wiggle))
	var landing := _flat(_cat.global_position) + d.normalized() * (far + 0.08)
	return landing.distance_to(_pos) < REACH - 0.03


func _move(dt: float) -> void:
	var hiding := phase == Phase.FLEE or phase == Phase.RELEASED
	var delta := _goal - _pos
	if delta.length() > 0.001:
		var target := atan2(-delta.x, -delta.y)
		_yaw = rotate_toward(_yaw, target, dt * 21.0)
		var pace := 2.38 if hiding else 0.93
		if absf(angle_difference(_yaw, target)) > 0.85: pace = 0.0
		_speed = move_toward(_speed, pace, dt * 14.0)
		_pos = _pos.move_toward(_goal, _speed * dt)
		_run.step(_pos)
		return
	_pos = _goal
	_speed = 0.0
	if not hiding: return
	if phase == Phase.FLEE:
		escapes += 1
		Bus.thought.emit("Gone underground. Watch the grass.", 2.2)
	phase = Phase.HIDDEN
	_wait = _rng.randf_range(2.2, 3.4)
	_watch(false)
	SnowCat.puff(mouse.global_position, 7, 0.62)
	Sfx.play(&"rustle", mouse.global_position, 6.0)
	mouse.hide()


func _draw(dt: float) -> void:
	mouse.transform = Transform3D(Run.slope(_pos) * Basis(Vector3.UP, _yaw), Run.on_snow(_pos))
	mouse.animate(dt, _speed, phase == Phase.LISTEN or phase == Phase.CAUGHT)


func _watch(on: bool) -> void:
	if not is_instance_valid(_cat): return
	if _watching != on:
		_watching = on
		_cat.look(WHO, {"pupil": 0.94} if on else {})
	if on and _cat.attention == null: _cat.attention = mouse
	elif not on and _cat.attention is Node3D and _cat.attention == mouse: _cat.attention = null


func _can_catch() -> bool:
	return active and World.state == &"playing" and phase in [Phase.FORAGE, Phase.LISTEN, Phase.FLEE]


func _did(verb: StringName, _what: Node) -> void:
	if verb != &"pounce_hit" or not _can_catch(): return
	var near := (_cat.global_position + _cat.ahead() * 0.08).distance_to(mouse.global_position)
	if near < REACH: _catch(true)
	elif near < 1.9: _bolt(false)


func _swatted(what: Node, at: Vector3) -> void:
	if not active or World.state != &"playing": return
	if phase == Phase.CAUGHT:
		_bolt(true)
		return
	if not _can_catch() or what is Prop: return
	var to := mouse.global_position - _cat.global_position
	if to.dot(_cat.ahead()) > 0.10 and to.length() < 0.48 and at.distance_to(mouse.global_position + Vector3.UP * 0.055) < 0.21:
		_catch(false)
	elif to.length() < 1.2: _bolt(false)


func _meow(_kind: StringName, at: Vector3) -> void:
	if _can_catch() and at.distance_to(mouse.global_position) < 3.5: _bolt(false)


func _catch(leap: bool) -> void:
	phase = Phase.CAUGHT
	catches += 1
	_goal = _flat(_cat.global_position)
	_speed = 0.0
	_wait = 1.7
	SnowCat.puff(mouse.global_position, 13, 0.83)
	Sfx.play(&"rustle", mouse.global_position, 10.0)
	Bus.trick.emit(WHO, "Mouse pounce" if leap else "Velvet paws", 55 if leap else 70, mouse.global_position)
	Bus.thought.emit("Got you. Tap %s to let go." % _paw_key(), 1.6)


func _paw_key() -> String:
	return KeyCap.word("paw") if Ui.pad else "left mouse"


func _bolt(released: bool) -> void:
	if phase == Phase.FLEE: return
	phase = Phase.RELEASED if released else Phase.FLEE
	var away := (_pos - _flat(_cat.global_position)).normalized()
	var best := -INF
	for i in Run.HOLES.size():
		var d: Vector2 = Run.HOLES[i] - _pos
		var score := d.normalized().dot(away) * 2.1 - d.length() + _rng.randf_range(0.0, 0.45)
		if score > best and d.length() > 0.36:
			best = score
			_hole = i
	_goal = Run.HOLES[_hole]
	Sfx.play(&"rustle", mouse.global_position, 9.0)
	if released: Bus.thought.emit("Same time tomorrow? Or now?", 1.6)


func _emerge(cat: Vector2) -> void:
	# Never pop up under the cat, even if it camps at the last exit.
	var options: Array[int] = []
	for i in Run.HOLES.size():
		if i != _hole and cat.distance_to(Run.HOLES[i]) > 2.15: options.append(i)
	_hole = options[_rng.randi_range(0, options.size() - 1)]
	phase = Phase.FORAGE
	_place(Run.HOLES[_hole])
	_goal = _pos.move_toward(FIRST, _rng.randf_range(1.15, 1.85))
	_wait = 4.0
	SnowCat.puff(mouse.global_position, 6, 0.55)
	Sfx.play(&"rustle", mouse.global_position, 8.0)


static func _flat(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)
