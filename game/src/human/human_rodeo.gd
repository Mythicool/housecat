class_name HumanRodeo
extends RefCounted
## The cat climbs up Robin with its claws and sits down on their head. Robin sees nothing, walks with small quick steps and groping hands, and the stick of the cat turns them left and right.
## It ends after LONG seconds (Robin lifts the cat down gently), with the jump key, or when Robin slips (the cat flies). Doors that swing away open with a bump, everything else is a wall: Robin stays on HumanMap.
## Robin can be climbed while the body "Solid" is in the group "climbable", see CatClimb.
##   on        the cat sits up there        climbs    the cat hangs on the trousers or on the sweater
## The scenes to it are in MindSlapstick (claws, rodeo). This works without a mind too.

signal began
signal ended(by: StringName)     ## jump, down (lifted off), thrown, lost

const LONG := 9.0
const PAUSE := 60.0
const TURN := 1.35               ## radians per second with the stick to the side
const UP := 1.16                 ## the paws are this high: from here it is one pull to the top
const SPEED := 0.80
const NEW_WAY := 0.15            ## seconds

## What the cat sits on. The stick comes from CatStunt.
class Seat extends Node3D:
	var rodeo: HumanRodeo
	var stick := Vector2.ZERO
	func steer(_cat: Cat, how: Vector2, _dt: float) -> void: stick = how
	func get_off(_cat: Cat) -> Vector3: return rodeo.speed() * 1.25
	func ride_words() -> String: return "jump off"

var human: Human
var on := false
var climbs := false
var time := 0.0                  ## seconds up there
var steered := 0.0               ## seconds of them with the stick to a side
var bumps := 0
var doors := 0

var _seat: Seat
var _from := Transform3D.IDENTITY
var _free_at := -1000.0          ## when the last ride ended
var _now := 0.0
var _next := 0.0
var _bend := 0.0
var _turns := false              ## stands before something and turns to where there is room
var _down := false               ## the cat is being lifted off
var _told := 0
var _tree := 0.0
var _shut := {}                  ## doors that count as a wall now
var _pushed := {}                ## door -> when they ran into it


func _init(of: Human) -> void:
	human = of
	_seat = Seat.new()
	_seat.name = "CatSeat"
	_seat.rodeo = self
	human.add_child(_seat)


func cat() -> Cat: return World.cat as Cat


func speed() -> Vector3: return -human.global_basis.z * human.speed


## Can the cat climb up now?
func _open() -> bool:
	var m := human.motion
	return not on and not _down and _now - _free_at > PAUSE and m.posture == &"stand" and not human.fall.holds() and not m.poses.moving and not human.hands.cat_on_arm and not m.face.asleep \
		and not (human.mind and human.mind.scene and human.mind.scene.id in MindEvents.ALL)


func tick(dt: float) -> void:
	_now += dt
	var c := cat()
	if c == null: return
	var open := _open()
	if human.solid.is_in_group(&"climbable") != open:
		if open: human.solid.add_to_group(&"climbable")
		else: human.solid.remove_from_group(&"climbable")
	var hangs := c.mode == Cat.Mode.CLIMB and c.climb.on == human.solid
	if hangs != climbs:
		climbs = hangs
		if hangs and human.mind: human.mind.want(&"claws", HumanMind.STERN, c, 2.0)
	if hangs:
		if not open and not on: c.climb.jump_off()
		elif c.global_position.y - human.global_position.y > UP: _mount(c)
	if on: _ride(dt, c)


# =====================================================================  up and down

func _mount(c: Cat) -> void:
	_from = human.global_transform.affine_inverse() * c.global_transform
	human.let_all_go()
	_seat.transform = _from
	_seat.reset_physics_interpolation()
	if not c.ride(_seat, Transform3D.IDENTITY, &"loaf"): return
	on = true
	_down = false
	time = 0.0
	steered = 0.0
	bumps = 0
	doors = 0
	_told = 0
	_bend = 0.0
	_next = 0.0
	_turns = false
	_shut.clear()
	_pushed.clear()
	human._style(&"blind")
	for i in 2: if human.hands.held[i]: human.hands.let_fall(i, human.global_basis * Vector3(0.0, 1.0, -0.6))
	if human.hands.broom: human.hands.throw_broom(-human.global_basis.z * 0.6)
	human.motion.face.mood = &"oh"
	human.look(null)
	human.motion.play(&"blind", null)
	Sfx.play(&"gasp", human.motion.head_at())
	began.emit()
	if human.mind: human.mind.want(&"rodeo", HumanMind.STARE, c, 3.0)


func _end(by: StringName) -> void:
	if not on: return
	on = false
	_free_at = _now
	human.pace = 1.0
	if human.playing() == &"blind": human.stop_play()
	human.motion.face.mood = &"rest"
	if human.style == &"blind": human._style(&"walk")
	if human.way and by != &"thrown": human.way.stop_after(human.gone, human.speed)
	ended.emit(by)


## Robin falls, and the cat goes on alone.
func throw_cat(ahead: Vector3) -> void:
	if not on: return
	_end(&"thrown")
	cat().launch(ahead.normalized() * 3.4 + Vector3.UP * 4.3, &"robin", Vector2(1.0, 0.0))


## Where the cat sits, in the space of Robin: on the hair, and it goes with the head, but softly.
func place() -> Transform3D:
	var r := human.motion.rig
	var tilt := Quaternion.IDENTITY.slerp(r.head, 0.55)
	return Transform3D(Basis(tilt), r.head_at + r.head * Vector3(0.0, 0.108, 0.005))


func _ride(dt: float, c: Cat) -> void:
	if c.mode != Cat.Mode.RIDE or c.stunt.on != _seat:
		if not _down: _end(&"jump" if c.mode in [Cat.Mode.FALL, Cat.Mode.LEAP] else &"lost")
		return
	time += dt
	var e := smoothstep(0.0, 1.0, time / 0.55)
	var x := _from.interpolate_with(place(), e)
	x.origin += Vector3(0.0, 0.10, 0.05) * sin(PI * e)
	_seat.transform = x
	if time > 0.9 and _told == 0:
		_told = 1
		Bus.trick.emit(&"shoulder", "Shoulder ride", 40, c.global_position)
	if absf(_seat.stick.x) > 0.3: steered += dt
	if steered > 5.0 and _told == 1:
		_told = 2
		Bus.trick.emit(&"shoulder", "Human, turn left", 60, c.global_position)
		Bus.moment.emit(0.4, c.global_position)
	if human.fall.holds(): return                # in a moment the cat flies, see throw_cat()
	if human.busy() or human.trip or human.motion.posture != &"stand":          # somebody else has an order for Robin
		_end(&"lost")
		c.get_off(human.global_basis * Vector3(1.2, 1.8, 0.0), &"")
		return
	if time > LONG:
		_down = true
		_end(&"down")
		human.cat_off_head()
		_down = false
		return
	if time < 0.45: return
	_steer(dt)
	_touch(dt)
	var cam := c.camera
	if cam and cam._quiet > 0.6:                 # the view comes round behind the driver, unless a hand is on the mouse
		var off := angle_difference(cam.yaw, human.yaw)
		cam.yaw = wrapf(cam.yaw + clampf(off * 2.4, -1.9, 1.9) * smoothstep(0.6, 1.4, cam._quiet) * dt, -PI, PI)


# =====================================================================  the way

## Is there room for Robin at this place, and no shut door that they would have to pull?
func _is_free(p: Vector3) -> bool:
	if human.map == null: return true
	if not human.map.can_stand(p) or human.map.room(p) < 0.185: return false
	for d: Door in _shut:
		var at := HumanTrip._place_at(d, p)
		if absf(at.y) < 0.24 and at.x > -0.1 and at.x < d.wide + 0.1: return false
	return true


## Metres that are free on an arc, and the points of it.
func _arc(from: Vector3, yaw: float, bend: float, points: PackedVector3Array) -> float:
	points.clear()
	points.append(from)
	var p := from
	var y := yaw
	for i in 30:
		y += bend / SPEED * 0.05
		p += Basis(Vector3.UP, y) * Vector3(0.0, 0.0, -0.05)
		if not _is_free(p): return i * 0.05
		if i % 2 == 1: points.append(p)
	return 1.5


func _steer(dt: float) -> void:
	var stick := _seat.stick
	var own := 0.35 * sin(time * 1.7) + 0.25 * sin(time * 2.9 + 1.0) if absf(stick.x) < 0.15 else 0.0       # without the stick they sway about
	_bend = lerpf(_bend, clampf(-stick.x * TURN + own, -TURN, TURN), 1.0 - exp(-9.0 * dt))
	human.pace = lerpf(human.pace, 1.0 + 0.30 * maxf(stick.y, 0.0) + 0.55 * minf(stick.y, 0.0), 1.0 - exp(-5.0 * dt))
	if _turns:
		human.yaw_goal = human.yaw + clampf(angle_difference(human.yaw, human.yaw_goal), -2.0, 2.0)
		if absf(angle_difference(human.yaw, human.yaw_goal)) > 0.25: return
		_turns = false
		_next = 0.0
	_next -= dt
	if _next > 0.0 and human.way: return
	_next = NEW_WAY
	var best := PackedVector3Array()
	var far := -1.0
	for more: float in [0.0, 0.5, -0.5, 1.1, -1.1, 1.8, -1.8]:
		var line := PackedVector3Array()
		var bend := _bend + more
		var free := _arc(human.global_position, human.yaw, bend, line)
		if absf(more) > 0.01 and signf(more) == signf(_bend): free -= 0.05          # with the stick rather than against it
		if free > far + 0.02:
			far = free
			best = line
		if more == 0.0 and free > 1.0 or free > 1.45: break
	if far < 0.32 or best.size() < 4:
		_bonk()
		return
	human.way = Human.Way.new(best, SPEED, PackedFloat32Array())
	human.gone = 0.0


## Something is in the way. Robin says sorry to it and turns to where there is most room.
func _bonk() -> void:
	human.way = null
	human.speed *= 0.3
	_turns = true
	var best := human.yaw + PI
	var far := -1.0
	var line := PackedVector3Array()
	for k in 16:
		var y := human.yaw + TAU * k / 16.0
		var free := _arc(human.global_position, y, 0.0, line) - absf(angle_difference(human.yaw, y)) * 0.10
		var side := signf(-_seat.stick.x)
		if side != 0.0 and signf(angle_difference(human.yaw, y)) == side: free += 0.35
		if free > far:
			far = free
			best = y
	human.yaw_goal = best
	if bumps > 0 and time - _bumped < 1.6: return
	bumps += 1
	_bumped = time
	Sfx.play(&"bonk", human.motion.head_at())
	Sfx.play(&"thud_wood", human.global_position + Vector3.UP, -3.0, 1.2)
	World.noise(human.global_position, 0.35, &"bump", human)
	human.motion.falls.jolt = 1.0


var _bumped := 0.0


## Doors, and the fir tree.
func _touch(dt: float) -> void:
	_tree -= dt
	var ahead := human.global_position - human.global_basis.z * 0.42
	for d: Door in human.doors.values():
		if d.locked or d.angle > HumanTrip.WIDE_OPEN - 0.25 or d.global_position.distance_squared_to(human.global_position) > 3.0:
			_shut.erase(d)
			continue
		var here := HumanTrip._place_at(d, human.global_position)
		if here.y > 0.0:                         # it swings to where they are: that is a wall
			_shut[d] = true
			continue
		var at := HumanTrip._place_at(d, ahead)
		if at.x < -0.05 or at.x > d.wide + 0.05 or absf(here.y) > 0.62 or time - float(_pushed.get(d, -9.0)) < 3.0: continue
		_pushed[d] = time
		doors += 1
		d.open_to(92.0, 6.0)
		Sfx.play(&"door_bump", d.global_position + Vector3.UP)
		World.noise(d.global_position, 0.6, &"door", human)
		human.speed *= 0.45
		human.motion.falls.jolt = 0.8
		if cat().camera: cat().camera.kick(0.12)
		Bus.trick.emit(&"shoulder", "Knock knock", 25, cat().global_position)
	var t := FirTree.now
	if t and _tree <= 0.0 and not t.is_down() and Vector2(t.global_position.x - ahead.x, t.global_position.z - ahead.z).length() < 0.95:
		_tree = 1.2
		t.shove(ahead + Vector3.UP * 1.2, (t.global_position - human.global_position).normalized() * 3.0)
		Sfx.play(&"baubles", t.global_position + Vector3.UP)
		human.motion.falls.jolt = 0.7
