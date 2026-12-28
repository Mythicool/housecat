extends Node3D
## One fat orange cat, asleep in the south pan of the great scale. He does not mind anything: he is thrown across the hall, comes down on his feet, washes an ear, walks back without a look, and lies down again.
##   Under.now.part(&"sleeper").thrown(v)        somebody throws him (the scale does, a machine may)
##   Under.now.part(&"sleeper").where()          his middle
##   Under.now.part(&"sleeper").is_asleep()
## When his pan is taken he sleeps on the great record, and turns with it.

const ORDER := 55
const Marmalade := preload("res://src/under/bunnies/marmalade.gd")

enum { PAN, RECORD, FLIES, LANDS, WASHES, WALKS, JUMPS, WAITS }

const PAN_NO := 1
const LOAF_UP := 0.022                            ## metres. The chest of a loaf hangs so much below its elbows, and the brass would cut off the bib in a straight line
const DISC := 0
const DISC_AT := Vector3(1.15, 0.0, 0.0)          ## on the label, inside of the needles
const DISC_FAST := 58.0                           ## turns a minute that are too many, even for him
const UP := 5.6                                   ## metres per second²: the dusty air carries him as it carries the cat, see scale.gd
const DOWN := 8.6
const PACE := 0.75                                ## metres per second. He has time
const STEP := 0.45
const GIVES_UP := 50.0                            ## seconds of walking
const UNSEEN := 7.0                               ## after that he may simply be there again, when nobody looks
const FAR := 11.0                                 ## metres of the camera from which on nobody sees him breathe

var c: SecondCat
var state := PAN
var since := 0.0
var flights := 0
var cost_usec := 0

var _under: Node3D
var _scale: Node3D
var _vinyl: Node
var _bed: AnimatableBody3D                        ## what the other cat feels of him: something warm and soft
var _shade: Marmalade.Contact
var _shape: CollisionShape3D
var _v := Vector3.ZERO
var _to_disc := false
var _walked := 0.0
var _side := 1.0
var _look_again := 0.0
var _turn0 := 0.0                                 ## angle of the record when he lay down
var _place := DISC_AT
var _on_rim := false
var _ear := 0.0
var _ear_side := 1.0
var _eye := 0.0
var _eye_goal := 0.0
var _too_fast := 0.0
var _q := PhysicsRayQueryParameters3D.new()


func _init() -> void:
	process_priority = -2                         # after his motion (-5), before his body (0) reads the ears and the eyes
	set_process(false)
	_q.collision_mask = World.SOLID
	set_meta(&"kg", 5.2)


func build(under: Node3D) -> void:
	_under = under
	c = Marmalade.make(self)
	_shade = Marmalade.Contact.new(c.body.skel)
	add_child(_shade)
	c.set_active(false)
	c.landed.connect(_down)
	await under.call(&"breath")
	_bed = AnimatableBody3D.new()
	_bed.name = "SoftBody"
	_bed.collision_mask = 0
	_bed.collision_layer = 0
	_bed.sync_to_physics = false
	_shape = CollisionShape3D.new()
	var s := CylinderShape3D.new()
	s.radius = 0.17
	s.height = 0.15
	_shape.shape = s
	_shape.position.y = 0.075
	_bed.add_child(_shape)
	Kit.mark(_bed, &"fabric")
	_bed.set_meta(&"bounce", 0.6)
	_bed.set_meta(&"dust", 0.0)
	add_child(_bed)
	under.connect(&"storm", _storm)


func wake() -> void:
	var cliffs: Node = _under.call(&"part", &"cliffs")
	_scale = cliffs.get(&"scale_") if cliffs else null
	_vinyl = _under.call(&"part", &"vinyl")
	if _scale == null and _vinyl == null: return
	if not Bus.cat_meowed.is_connected(_called): Bus.cat_meowed.connect(_called)
	c.set_active(true)
	_eye_goal = 0.0
	if _scale: _lie_down(PAN)
	else: _lie_down(RECORD)
	set_process(true)


func sleep() -> void:
	set_process(false)
	_leave_pan()
	_soft(false)
	if c: c.set_active(false)


func where() -> Vector3: return c.at + Vector3.UP * 0.08
func is_asleep() -> bool: return state in [PAN, RECORD]


# --- what happens to him ---

## Asleep he goes, asleep he flies.
func thrown(v: Vector3) -> void:
	_leave_pan()
	_soft(false)
	flights += 1
	_v = v
	c.stop()
	c.at += Vector3.UP * 0.05
	_begin(FLIES)
	c.ground = _here
	c.act(Marmalade.SNOOZE)


func _called(_kind: StringName, at: Vector3) -> void:
	if not is_processing() or not is_asleep() or at.distance_to(c.at) > 8.0: return
	_ear = 0.55
	var d := at - c.at
	_ear_side = 1.0 if (Basis(Vector3.UP, c.yaw).x).dot(d) > 0.0 else -1.0


## The keys at the top are rung, everything falls up. That is worth one eye, and for that the head has to come up.
func _storm(on: bool, nozzle: Node3D) -> void:
	_eye_goal = 1.0 if on else 0.0
	if not is_processing() or not is_asleep(): return
	c.act(&"loaf" if on else Marmalade.SNOOZE)
	c.look_to(nozzle if on else null)


# --- states ---

func _begin(s: int) -> void:
	state = s
	since = 0.0


func _here(_x: float, _z: float) -> float: return c.at.y


func _leave_pan() -> void: if _scale: _scale.call(&"leave_seat", self)


func _soft(on: bool) -> void:
	if _bed: _bed.collision_layer = World.L_FURNITURE if on else 0
	if not on and _shade: _shade.visible = false


func _lie_down(s: int) -> void:
	_begin(s)
	c.stop()
	c.ground = _here
	c.look_to(null)
	if s == PAN:
		_scale.call(&"seat", PAN_NO, self)
		c.put(_scale.call(&"spot", PAN_NO), 2.3)              # the face to where one comes from
	else:
		_turn0 = _disc().get(&"angle")
		_place = _out() * DISC_AT.x
		c.put(_disc_place(), c.yaw)
		_too_fast = 0.0
	c.act(Marmalade.SNOOZE if _eye_goal == 0.0 else &"loaf")
	_soft(true)


func _disc() -> Node3D: return _vinyl.get(&"records")[DISC]


func _disc_place() -> Vector3:
	var d := _disc()
	return d.global_position + Vector3.UP * 0.005 + _place.rotated(Vector3.UP, float(d.get(&"angle")) - _turn0)


## Somebody or something lies in his pan.
func is_taken() -> bool:
	if _scale == null: return true
	var p: Vector3 = _scale.call(&"spot", PAN_NO)
	var d := World.cat.global_position - p
	if Vector2(d.x, d.z).length() < 0.95 and absf(d.y) < 0.7: return true
	for t in Props.near(p, 0.95): if t.mass > 0.35 and not t.is_broken and t.linear_velocity.length() < 0.5: return true
	return false


func _process(delta: float) -> void:
	var t0 := Time.get_ticks_usec()
	var dt := minf(delta, 0.05)
	since += dt
	match state:
		PAN: c.at = _scale.call(&"spot", PAN_NO) + Vector3.UP * LOAF_UP * smoothstep(0.0, 0.5, _eye)
		RECORD: _turns(dt)
		FLIES: _fly(dt)
		LANDS:
			if since > 0.7:
				c.act(&"groom")
				_begin(WASHES)
		WASHES:
			if since > 4.2:
				c.act(&"")
				_set_out()
		WALKS: _walk(dt)
		JUMPS: if since > 3.0: _arrive()          # he never came down
		WAITS: _wait()
	if is_asleep():
		_bed.global_transform = Transform3D(Basis.IDENTITY, c.at)
		# The raised rings in the pan are 4 mm high. The record label
		# rises 6 mm and shares the tilt of its rotating playing surface.
		var surface: Transform3D
		if state == PAN: surface = Transform3D(Basis.IDENTITY, _scale.spot(PAN_NO) + Vector3.UP * 0.005)
		else: surface = _disc().global_transform.translated_local(Vector3.UP * 0.007)
		var camera := get_viewport().get_camera_3d()
		_shade.follow(c.body.skel, surface, camera.global_position.distance_to(c.at) if camera else INF)
	_be_still()
	_face(dt)
	cost_usec = Time.get_ticks_usec() - t0 + c.cost_usec + c.motion.cost_usec


## Who sees him from far away sees something orange. That needs no bones.
func _be_still() -> void:
	var seen := not is_asleep() or _eye > 0.0 or since < 2.0 or World.cam == null or World.cam.global_position.distance_to(c.at) < FAR
	var how := Node.PROCESS_MODE_INHERIT if seen else Node.PROCESS_MODE_DISABLED
	if c.motion.process_mode != how: c.motion.process_mode = how


func _face(dt: float) -> void:
	c.body.puff = maxf(c.body.puff, Marmalade.PLUSH)
	_ear = maxf(_ear - dt, 0.0)
	if _ear > 0.0:
		var flick := sin(_ear * 26.0) * minf(_ear * 4.0, 1.0)
		if _ear_side > 0.0: c.body.ear_r += Vector2(0.75 * flick, 0.35 * absf(flick))
		else: c.body.ear_l += Vector2(0.75 * flick, 0.35 * absf(flick))
	_eye = move_toward(_eye, _eye_goal if is_asleep() else 0.0, dt * 1.2)
	if _eye > 0.0: c.body.wink = Vector2(smoothstep(1.0, 0.7, _eye), 1.0)          # the other one sleeps on
	elif c.body.wink != Vector2.ZERO: c.body.wink = Vector2.ZERO


func _turns(dt: float) -> void:
	c.at = _disc_place()
	c.yaw = wrapf(c.yaw + _disc().get(&"speed") * dt, -PI, PI)
	var rpm: float = _vinyl.call(&"turns", DISC)
	_too_fast = _too_fast + dt if rpm > DISC_FAST else 0.0
	if _too_fast > 0.8:
		var out := (c.at - _disc().global_position) * Vector3(1, 0, 1)
		thrown(out.normalized() * 3.0 + _disc().call(&"flow", c.at).limit_length(4.0) + Vector3.UP * 3.2)
	elif since > 25.0 and _scale and not is_taken() and World.cat.global_position.distance_to(c.at) > 6.0:
		_soft(false)
		c.act(&"")
		_set_out()


# --- through the air ---

func _fly(dt: float) -> void:
	_v.y -= (UP if _v.y > 0.0 else DOWN) * dt
	var to := c.at + _v * dt
	var h := _ray(c.at + Vector3.UP * 0.10, to + Vector3.UP * (0.0 if _v.y < 0.0 else 0.10))
	if not h.is_empty():
		var n: Vector3 = h.normal
		if n.y > 0.55 and _v.y <= 0.0:
			_come_down(h.position)
			return
		_v = _v.bounce(n) * 0.35
		to = c.at + n * 0.02
	c.at = to
	c.yaw = wrapf(c.yaw + 2.3 * dt, -PI, PI)          # like a cushion that somebody has thrown
	if since > 10.0 or c.at.y < -0.4:
		_arrive()
		return
	if _v.y < 0.0 and not _ray(c.at, c.at + Vector3.DOWN * (absf(_v.y) * 0.30 + 0.15)).is_empty(): c.act(&"")          # feet first, he is a cat after all


func _come_down(at: Vector3) -> void:
	c.act(&"")
	c.at = at
	c.ground = Callable()
	c.cat.recover = 1.0
	c.cat.landed.emit(minf(-_v.y, 6.0), 1.0)
	Sfx.impact(&"skin", &"fabric", 2.5, at, 0.7)
	World.noise(at, 0.25, &"thump", self)
	_begin(LANDS)


func _ray(a: Vector3, b: Vector3) -> Dictionary:
	_q.from = a
	_q.to = b
	return get_world_3d().direct_space_state.intersect_ray(_q)


# --- the way back ---

func _set_out() -> void:
	c.ground = Callable()
	_to_disc = _vinyl != null and is_taken()
	_walked = 0.0
	_look_again = 0.0
	_begin(WALKS)


## Where he jumps up from.
func _foot() -> Vector3:
	if _to_disc:
		var d := _disc().global_position
		return Vector3(d.x, 0.5, d.z) + _out() * (float(_disc().get(&"radius")) + 0.45)
	var p: Vector3 = _scale.call(&"spot", PAN_NO)
	return Vector3(p.x - 1.35, 0.5, p.z + 0.25)


func _walk(dt: float) -> void:
	_walked += dt
	if _walked > UNSEEN and not _is_seen() or _walked > GIVES_UP:
		_arrive()
		return
	_look_again -= dt
	if _look_again > 0.0: return
	_look_again = 0.22
	var foot := _foot()
	var d := (foot - c.at) * Vector3(1, 0, 1)
	if d.length() < 0.35 and absf(c.at.y - 0.5) < 0.4:
		_go_up()
		return
	for a: float in [0.0, 0.45, -0.45, 0.9, -0.9, 1.4, -1.4, 2.0, -2.0, 2.7]:
		var way := d.normalized().rotated(Vector3.UP, a * _side)
		var to := c.at + way * minf(STEP, d.length())
		if not _ray(c.at + Vector3.UP * 0.16, to + way * 0.25 + Vector3.UP * 0.16).is_empty(): continue
		var f := _ray(to + Vector3.UP * 0.35, to + Vector3.DOWN * 22.0)
		if f.is_empty() or (f.normal as Vector3).y < 0.6: continue
		if a != 0.0: _side = signf(a * _side)          # once round something, he goes on round it
		var p: Vector3 = f.position
		if c.at.y - p.y > 0.30:
			c.jump_to(p + way * 0.15, 0.06, 0.3)
			_look_again = 0.9 + sqrt((c.at.y - p.y) / 8.0)
		else: c.go([p + way * 0.2], PACE)
		return


func _go_up() -> void:
	if not _to_disc and is_taken():
		c.stop()
		c.act(&"sit")
		c.look_to(World.cat)
		_begin(WAITS)
		return
	_begin(JUMPS)
	_on_rim = false
	if _to_disc: c.jump_to(_disc().global_position + _out() * (float(_disc().get(&"radius")) - 0.6), 0.16, 0.45)
	else: c.jump_to(_scale.call(&"spot", PAN_NO), 0.16, 0.45)


## The paws are down again. On the record he needs a second jump to the label.
func _down(_at: Vector3) -> void:
	if state != JUMPS: return
	if _to_disc and not _on_rim:
		_on_rim = true
		since = 0.0
		c.jump_to(_disc().global_position + _out() * DISC_AT.x, 0.14, 0.12)
	else: _arrive()


func _out() -> Vector3:
	var d := (c.at - _disc().global_position) * Vector3(1, 0, 1)
	return d.normalized() if d.length() > 0.1 else Vector3.RIGHT


## Somebody sits in his pan. He looks for a while, and then he knows another bed.
func _wait() -> void:
	if not is_taken():
		c.act(&"")
		_go_up()
	elif since > 6.0:
		c.look_to(null)
		c.act(&"")
		_set_out()


func _arrive() -> void:
	if _to_disc and _vinyl or _scale == null: _lie_down(RECORD)
	else: _lie_down(PAN)


func _is_seen() -> bool:
	var cam := get_viewport().get_camera_3d()
	return cam != null and cam.global_position.distance_to(c.at) < 26.0 and (cam.is_position_in_frustum(c.at) or cam.is_position_in_frustum(_foot()))
