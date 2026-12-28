class_name MirrorCat
extends Node3D
## Once in a whole life. Smokey sits on the counter of the bathroom and looks into the mirror, and there is a cat in it (MirrorView). It does what Smokey does. Then it does it a little later than Smokey.
## Then it puffs up first, finds all this beneath it, licks a paw, turns round and walks out of the picture. For one second nobody is in the mirror. Then everything is as always, for ever.
## The eye of the player leans in over the shoulder of Smokey meanwhile, or the other one would be as small as a stamp.
## The other cat is a SecondCat at the very place where Smokey sits, on a picture layer that only the mirror shows. Smokey is on the layer that the mirror does not show.
## It counts as seen as soon as something is wrong with it (over, in the saved life). Whoever jumps down before that can come back.
## Tests: off, "--mirror" or on = true switches it on.

enum { OFF, SAME, LATE, PUFF, WASHES, LEAVES, EMPTY, AGAIN, FADES }

const LONG := [0.0, 1.5, 2.3, 1.0, 2.2, 3.0, 1.0, 4.0, 0.4]          ## seconds of each part
const CALM := Vector2(0.5, 1.4)  ## seconds that Smokey is still before: sitting, standing
const LAG := 0.5                 ## seconds that it is late
const COUNTER := AABB(Vector3(-0.36, 0.78, 0.18), Vector3(0.72, 0.17, 0.38))
const LAYER := NineLives.LAYER
const LEAN := Vector3(0.26, 1.43, 0.96)      ## where the eye goes: beside the head of Smokey, in the space of the basin
const LEAN_AT := Vector3(-0.01, 1.35, 0.0)   ## and where it looks
const LEAN_FOV := 46.0
const DARK := 0.02               ## less light than this: nobody would see the other one

var on := false
var over := false                ## it has happened in this life
var stage := OFF
var view: MirrorView
var other: SecondCat
var cost_usec := 0
var _t := 0.0
var _calm := 0.0
var _film: Array = []            ## [seconds, how Smokey looked then]
var _now := 0.0
var _spot := Node3D.new()        ## where Smokey looks
var _lean := 0.0                 ## 0 = the eye is where it always is, 1 = over the shoulder
var _side := 1.0
var _guide_before := Callable()


func _init() -> void:
	name = "MirrorCat"
	on = not World.is_test or World.args.has("mirror")
	process_priority = 5                         # after the body of Smokey has its pose
	add_child(_spot)


func _process(dt: float) -> void:
	if World.state != &"playing" or not on or over and stage == OFF: return
	var t0 := Time.get_ticks_usec()
	var c := World.cat as Cat
	if stage == OFF:
		_calm = _calm + dt if _is_due(c) else 0.0
		if _calm > (CALM.y if c.pose == &"stand" else CALM.x): begin()
	else:
		_t += dt
		_now += dt
		_play(c, dt)
	cost_usec = Time.get_ticks_usec() - t0


static func _is_there(c: Cat) -> bool: return c.mode == Cat.Mode.GROUND and COUNTER.has_point(MirrorView.inside(c.global_position))


## Smokey is still before the mirror and looks into it, and the player would see the other one.
func _is_due(c: Cat) -> bool:
	if not _is_there(c) or not c.pose in [&"sit", &"stand", &"loaf", &"lie"] or c.locked or absf(c.speed) > 0.15 or c.ahead().dot(-BathParts.BASIN.basis.z) < 0.7: return false
	if c.driver.is_valid() or Ghosts.me.walls.on or Ghosts.me.lives.stage != NineLives.NONE or not Ghosts.me.lives.spares.is_empty(): return false
	# Robin at the basin would hide the only mirror scene inside a shoulder.
	if is_instance_valid(World.human) and (World.human.global_position - BathParts.BASIN.origin).slide(Vector3.UP).length() < 1.6: return false
	var light: float = World.light.bounce.brightness(c.global_position + Vector3.UP * 0.3, BathParts.BASIN.basis.z) if World.light else 0.0
	if light > 0.0 and light < DARK: return false            # 0: not known
	return MirrorView.inside(World.cam.global_position).z > 0.5 and World.cam.is_position_in_frustum(BathParts.BASIN * Vector3(0.0, 1.36, MirrorView.FRONT))


func begin() -> void:
	var c := World.cat as Cat
	_calm = 0.0
	_now = 0.0
	_film.clear()
	other = SecondCat.make(World.stage, &"smokey", LAYER)
	_throws_shadow(false)                        # it would also lie in the room
	SpareCat.to_lamps(other)
	other.apply_pose(SecondCat.snapshot(c.get_meta("body")))
	World.cam.cull_mask &= ~LAYER
	view = MirrorView.new(World.SEE_CAT)
	var paws := MirrorView.inside(c.global_position)
	_side = 1.0 if paws.x < 0.05 else -1.0
	view.low = MirrorView.low_for(LEAN, paws)
	add_child(view)
	_lean = 0.0
	_guide_before = c.camera.guide
	c.camera.guide = _lean_in
	_next(SAME)


func _next(to: int) -> void:
	stage = to
	_t = 0.0


func _play(c: Cat, dt: float) -> void:
	if stage != FADES and not _is_there(c): return _next(FADES)
	_lean = move_toward(_lean, float(stage not in [AGAIN, FADES]), dt / (1.3 if stage < AGAIN else 1.0))
	if stage != FADES: view.there = move_toward(view.there, 1.0, dt / 0.35)
	var ends: bool = _t > LONG[stage]
	match stage:
		SAME:
			_copy(c, 0.0)
			if ends:
				over = true
				_next(LATE)
		LATE:
			_copy(c, LAG * smoothstep(0.0, 0.5, _t))
			_look_round(c)
			if ends: _puff(c)
		PUFF:
			if _t > 0.45: c.look(&"mirror", {"puff": 0.85, "pupil": 1.0})
			if ends: _wash(c)
		WASHES:
			if _t > 0.5: c.look(&"mirror", {})
			if ends: _leave(c)
		LEAVES:
			if ends or _t > 0.5 and not _is_in_the_picture():
				other.set_active(false)
				_next(EMPTY)
		EMPTY:
			if ends:
				other.set_active(true)
				_copy(c, 0.0)
				_next(AGAIN)
				Ghosts.me.think("mirror", ["You saw NOTHING."])
		AGAIN:
			_copy(c, 0.0)
			if ends: _next(FADES)
		FADES:
			view.there = move_toward(view.there, 0.0, dt / LONG[FADES])
			if view.there <= 0.0 and _lean <= 0.0: stop()


## The eye leans in. Its own place under it goes on, so it comes back to where the player has turned it meanwhile.
func _lean_in(dt: float) -> void:
	if _guide_before.is_valid(): _guide_before.call(dt)
	var cam := (World.cat as Cat).camera
	var k := smoothstep(0.0, 1.0, _lean)
	if k <= 0.0: return
	var flip := Vector3(_side, 1.0, 1.0)
	var there := (BathParts.BASIN * Transform3D(Basis.IDENTITY, LEAN * flip)).looking_at(BathParts.BASIN * (LEAN_AT * flip), Vector3.UP)
	cam.global_transform = Transform3D(Basis(cam.global_basis.get_rotation_quaternion().slerp(there.basis.get_rotation_quaternion(), k)), cam.global_position.lerp(there.origin, k))
	cam.fov = lerpf(cam.fov, LEAN_FOV, k)


## The other one looks as Smokey looked so many seconds ago.
func _copy(c: Cat, late: float) -> void:
	_film.append([_now, SecondCat.snapshot(c.get_meta("body"))])
	while _film.size() > 1 and float(_film[1][0]) <= _now - late: _film.pop_front()
	other.apply_pose(_film[0][1])


## Smokey has a suspicion: a look to one side, one to the other. So one sees how late the other one is, also when nobody touches a key.
func _look_round(c: Cat) -> void:
	if c.attention != null and not is_same(c.attention, _spot): return
	var side := -1.0 if _t < 0.75 else (1.0 if _t < 1.5 else 0.0)
	_spot.global_position = c.global_position + Vector3.UP * 0.34 + c.ahead() * 0.5 + c.ahead().cross(Vector3.UP) * side * 0.75
	c.attention = _spot


func _look_away(c: Cat) -> void:
	if c and is_same(c.attention, _spot): c.attention = null


func _puff(c: Cat) -> void:
	_look_away(c)
	_next(PUFF)
	other.wake(0.16)
	var high := other.at.y
	other.ground = func(_x: float, _z: float) -> float: return high          # it walks on where the counter ends, nobody sees that
	other.mood(0.0, 1.0, 0.7)
	other.look_to(view.eye())
	other.act(&"arch")
	other.hiss(0.8)
	Sfx.play(&"hiss", BathParts.BASIN * Vector3(0.0, 1.4, 0.1), -7.0, 0.9)


func _wash(_c: Cat) -> void:
	_next(WASHES)
	other.mood(0.55, 0.0, 0.0)
	other.act(&"groom")
	other.look_to(null)


func _leave(c: Cat) -> void:
	_next(LEAVES)
	other.act(&"")
	var side := 1.0 if MirrorView.inside(other.at).x >= 0.0 else -1.0
	var from := MirrorView.inside(other.at)
	other.go([BathParts.BASIN * Vector3(side * 1.1, from.y, from.z)], 0.62)
	Bus.trick.emit(&"mirror", "Judged by yourself", 120, c.global_position)


func _is_in_the_picture() -> bool:
	for along: float in [-0.24, 0.0, 0.34]:
		for up: float in [0.05, 0.25]: if view.shows(other.at + Basis(Vector3.UP, other.yaw) * Vector3(0.0, up, along)): return true
	return false


func _throws_shadow(yes: bool) -> void:
	(other.body.skel.get_node(^"Shadow") as Node3D).visible = yes
	other.body.bell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if yes else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## At once, and nothing of it is left.
func stop() -> void:
	if stage == OFF: return
	stage = OFF
	_film.clear()
	var c := World.cat as Cat
	_look_away(c)
	if c:
		c.look(&"mirror", {})
		if c.camera and c.camera.guide == _lean_in: c.camera.guide = _guide_before
	if is_instance_valid(World.cam): World.cam.cull_mask |= LAYER
	if is_instance_valid(other):
		_throws_shadow(true)
		SpareCat.from_lamps(other)
		other.release()
	other = null
	if is_instance_valid(view): view.queue_free()
	view = null
