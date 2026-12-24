class_name LampSwing
extends Node3D
## A lamp on a cord. Look at it and jump, from a sofa, a bed or a table (aimed()): jump at it, and the claws hold: it swings, the stick pumps, the jump key leaves it. Past 40 degrees the cord creaks, and a jump in that moment goes far.
## Only the shade swings. The light itself stays where it is, or it would draw all its shadows anew in every picture. It gets a little weaker and stronger, and that is what one sees on the walls.
## After 25 seconds with a cat on it, or a hard hit by a limp cat, the cord gives way a little, and the lamp hangs crooked until Robin has put it right.
##   LampSwing.all: room -> LampSwing.   shade: hang something on it (a lost bell), it swings with it.   push(v): a blow, metres per second.   is_crooked()   put_right()
## The origin is the hook under the ceiling. deep: metres from there to the middle of the shade, wide: its radius.

const G := 9.81
const MOST := 0.96               ## 55 degrees
const CREAK := 0.70              ## 40 degrees
const MOMENT := 0.30             ## seconds of the creak
const FAR := 2.0                 ## metres per second more in that moment
const TIRED := 25.0
const SAG := 0.20                ## how much lower and how crooked it hangs then
const TILT := 0.30
const REACH := 0.25              ## the paws find the shade from this far

static var all := {}
static var cost_usec := 0

var room: StringName
var id: StringName = &""          ## of its light
var deep := 0.4
var wide := 0.2
var shade := Node3D.new()
var rider: Cat
var angle := Vector2.ZERO        ## radians: x is a swing towards +x, y towards +z
var speed := Vector2.ZERO
var crooked := 0.0               ## 0 .. 1
var _sag := 0.0
var _held := 0.0                 ## seconds with a cat on it, all rides together
var _ride := 0.0
var _top := 0.0                  ## widest swing of this ride
var _creak := -9.0
var _side := 0.0                 ## where the cat hangs, around the cord
var _spin := 0.0
var _turn := 0.0
var _left := -9.0
var _clock := 0.0
var _wants := 0.0
var _drift := Vector3.ZERO
var _seat := Seat.new()


class Seat extends Node3D:
	var lamp: LampSwing
	func steer(cat: Cat, _stick: Vector2, dt: float) -> void: lamp._carry(cat, dt)
	func get_off(cat: Cat) -> Vector3: return lamp._let_go(cat)
	func ride_words() -> String: return "Jump off"
	func look_here() -> Vector3: return lamp.global_position + Vector3.DOWN * (lamp.deep + 0.42) + lamp._drift          ## for the camera: below the lamp, or it would hang under the ceiling and see nothing but the shade


static func steps() -> Array:
	return [{"at": 728, "name": "Testing the cords", "run": func() -> void:
		HumanMind.add_scene(&"lamp_right", _scene)
		CatStunt.catchers.append(aimed)
		for l: LampSwing in all.values(): if is_instance_valid(l): l.begin()}]


## The jump that brings the cat to the lamp that the player looks at, from a sofa, a bed, a table or a cupboard. ZERO: none is near enough, or the eye looks elsewhere.
static func aimed(cat: Cat) -> Vector3:
	if World.cam == null or not World.cam.has_method(&"aim_dir"): return Vector3.ZERO
	var eye: Vector3 = World.cam.call(&"aim_from")
	var look: Vector3 = World.cam.call(&"aim_dir")
	var feet := cat.global_position
	for l: LampSwing in all.values():
		if not is_instance_valid(l) or l.rider != null: continue
		var to := l.middle() + Vector3.DOWN * 0.14 - feet
		var far := Vector2(to.x, to.z).length()
		if far > 2.3 or to.y > 1.75 or to.y < -0.3: continue
		var from_eye := l.middle() - eye
		if from_eye.angle_to(look) > 0.20 + atan(l.wide / maxf(from_eye.length(), 0.5)): continue
		if not cat.ray(feet + Vector3.UP * 0.2, l.middle() + Vector3.DOWN * 0.1, World.SOLID).is_empty(): continue
		var up := sqrt(2.0 * CatArc.G * (maxf(to.y, 0.0) + 0.06))
		var time := (up + sqrt(maxf(up * up - 2.0 * CatArc.G * to.y, 0.0))) / CatArc.G
		var flat := Vector3(to.x, 0.0, to.z) / time
		return flat.limit_length(5.5) + Vector3.UP * up
	return Vector3.ZERO


## parent: the node of the lamp. Its meshes that move go into shade.
static func hang(parent: Node3D, in_room: StringName, hook: float, middle: float, radius: float) -> LampSwing:
	var l := LampSwing.new()
	l.name = "Swing"
	l.room = in_room
	l.id = StringName("ceiling_" + in_room)
	l.position.y = hook
	l.deep = hook - middle
	l.wide = radius
	parent.add_child(l)
	l.shade.name = "Shade"
	l.add_child(l.shade)
	all[in_room] = l
	return l


func _init() -> void: set_physics_process(false)


func _exit_tree() -> void:
	if all.get(room) == self: all.erase(room)


func begin() -> void:
	_seat.lamp = self
	add_child(_seat)
	Bus.morning.connect(func(_day: int) -> void: if rider == null: put_right())
	Bus.state_changed.connect(func(s: StringName) -> void: if s == &"title": _calm())
	set_physics_process(true)


func is_crooked() -> bool: return crooked > 0.5


## In the world: the middle of the shade as it hangs now.
func middle() -> Vector3: return shade.global_transform * Vector3(0, -deep, 0)


## A blow. v: metres per second at the shade.
func push(v: Vector3) -> void: speed += Vector2(v.x, v.z) / deep


func put_right() -> void:
	if crooked <= 0.0: return
	crooked = 0.0
	_held = 0.0
	Sfx.play(&"lamp_creak", global_position, -4.0, 0.8)


## At once, when the life ends.
func _calm() -> void:
	if rider: rider.get_off()
	rider = null
	angle = Vector2.ZERO
	speed = Vector2.ZERO
	crooked = 0.0
	_sag = 0.0
	_held = 0.0
	_place()
	_shine(true)


func _physics_process(dt: float) -> void:
	_clock += dt
	var cat := World.cat as Cat
	if rider and (rider.mode != Cat.Mode.RIDE or rider.stunt.on != _seat): _part()               # a hand has taken it, or it has lost its bones
	if rider == null and cat: _wait_for(cat)
	if rider == null and angle.length_squared() < 0.0004 and speed.length_squared() < 0.0004 and absf(_sag - crooked) < 0.01:
		if crooked > 0.0: _ask_robin(dt)
		return
	if rider: return                              # then _carry moves it, before the cat follows
	_swing(dt, 0.55)


func _swing(dt: float, brake: float) -> void:
	var t0 := Time.get_ticks_usec()
	var a := angle.length()
	if a > 0.0001: speed -= angle / a * (G / deep * sin(a)) * dt
	speed *= exp(-brake * dt)
	angle += speed * dt
	a = angle.length()
	if a > MOST:                                 # the cord is short: at the widest point it has to turn
		var out := angle / a
		angle = out * MOST
		if speed.dot(out) > 0.0: speed -= out * speed.dot(out) * 1.15
	_sag = move_toward(_sag, crooked, dt * 3.0)
	_spin *= exp(-0.5 * dt)
	_turn += _spin * dt
	_place()
	_shine(false)
	cost_usec += Time.get_ticks_usec() - t0


func _place() -> void:
	var tip := angle + Vector2(TILT, TILT * 0.35) * _sag
	var a := tip.length()
	var axis := Vector3(tip.y, 0.0, -tip.x) / a if a > 0.0001 else Vector3.RIGHT          # +x swing turns the hanging thing towards +x
	shade.transform = Transform3D(Basis(axis, -a) * Basis(Vector3.UP, _turn), Vector3.DOWN * SAG * 0.5 * _sag)


## The light on the walls breathes with the swing.
func _shine(still: bool) -> void:
	var l: Dictionary = World.light.lamps.get(id, {}) if World.light else {}
	if l.is_empty() or not l.on: return
	var sway := 0.0 if still else angle.length() / MOST
	(l.light as Light3D).light_energy = float(l.full) * float(l.bright) * (1.0 - 0.30 * sway - (0.12 * crooked if not still else 0.0))


# =====================================================================  the cat

func _wait_for(cat: Cat) -> void:
	if cat.global_position.y < 0.9 or cat.mode != Cat.Mode.FALL and cat.mode != Cat.Mode.LEAP and cat.mode != Cat.Mode.FLOP or _clock - _left < 0.7: return
	var c := cat.global_position + Vector3.UP * 0.12
	var to := middle() - c
	if Vector2(to.x, to.z).length() > wide + REACH or absf(to.y) > wide + REACH: return
	if cat.mode == Cat.Mode.FLOP:
		_left = _clock
		var v := cat.velocity
		push(v * 0.7)
		Sfx.play(&"lamp_creak", global_position, 2.0, 0.8)
		if v.length() > 4.5: _give_way()
		return
	if cat.mode == Cat.Mode.LEAP and (cat.jump.is_empty() or float(cat.jump.get("ready", 1.0)) < 1.0 or cat.velocity.length() < 0.5): return
	_grab(cat)


func _grab(cat: Cat) -> void:
	var v := cat.velocity
	var from := shade.global_transform.affine_inverse() * (cat.global_position + Vector3.UP * 0.12)
	_side = atan2(from.x, from.z)
	_seat.global_transform = _place_of_cat()
	_seat.reset_physics_interpolation()
	if not cat.ride(_seat, Transform3D.IDENTITY, &"slide"): return
	rider = cat
	_ride = 0.0
	_top = angle.length()
	_creak = -9.0
	push(Vector3(v.x, 0, v.z) * 0.75)
	_spin += (v.x * cos(_side) - v.z * sin(_side)) * 0.8
	Sfx.play(&"claw_fabric", middle(), 3.0)
	Sfx.play(&"lamp_creak", global_position, 1.0)
	World.noise(middle(), 0.35, &"lamp", self)
	Bus.cat_did.emit(&"lamp", self)


## The cat hugs the shade from the side, nose up, belly to the cloth.
func _place_of_cat() -> Transform3D:
	var out := Vector3(sin(_side), 0.0, cos(_side))
	var b := Basis(out.cross(Vector3.DOWN), out, Vector3.DOWN)          # y: away from the shade, z: the tail hangs down
	return shade.global_transform * Transform3D(b, Vector3.DOWN * (deep + 0.07) + out * (wide + 0.005))


func _carry(cat: Cat, dt: float) -> void:
	var wish := Vector2(cat.wish.x, cat.wish.z)
	if wish.length() > 0.2: speed += wish * (6.5 if speed.dot(wish) >= 0.0 else 1.2) * dt          # it throws its weight along, never against it
	if cat.camera:                               # the cord twists until the cat hangs on the side of the player: behind the shade nobody would see it
		var off := angle_difference(_turn + _side, cat.camera.yaw)
		_spin += (off * 16.0 - _spin * 5.0) * dt
	_drift = _drift.lerp(Vector3(angle.x, 0.0, angle.y) * deep * 0.3, 1.0 - exp(-5.0 * dt))
	_ride += dt
	_held += dt
	_creak -= dt
	var before := angle.length()
	_swing(dt, 0.10)
	var now := angle.length()
	_top = maxf(_top, now)
	if before < CREAK and now >= CREAK:
		_creak = MOMENT
		Sfx.play(&"lamp_creak", global_position, 6.0, 1.55)
	elif before > 0.06 and speed.dot(angle) > 0.0 and before < 0.2 and now >= 0.2: Sfx.play(&"lamp_creak", global_position, -7.0 + 8.0 * _top, 0.85)
	if _held > TIRED and not is_crooked(): _give_way()
	cat.crouch = 0.0
	_seat.global_transform = _place_of_cat()


## The jump key.
func _let_go(cat: Cat) -> Vector3:
	var v3 := Vector3(speed.x, 0, speed.y) * deep
	var out := angle.normalized() if angle.length() > 0.15 else speed.normalized()
	var good := _creak > -0.12 or angle.length() > CREAK - 0.14 and speed.dot(angle) > 0.0          # a hand that hears the creak is late, and one that waits for it is early
	if cat.wish.length() > 0.3: out = Vector2(cat.wish.x, cat.wish.z).normalized()
	var v := v3 * 1.1
	if good: v = Vector3(out.x, 0, out.y) * (3.4 + FAR) + Vector3.UP * 1.3
	elif v.length() < 1.2: v = Vector3(out.x, 0, out.y) * 1.2
	if good: Sfx.play(&"whoosh_flip", cat.global_position, 2.0, 0.9)
	cat.yaw = atan2(-v.x, -v.z)
	_part(good)
	return v


func _part(good := false) -> void:
	var cat := rider
	rider = null
	_left = _clock
	speed *= 0.55
	if cat == null: return
	if _ride > 0.8 or _top > 0.5: Toys.trick(&"lamp", "Chandelier" if not good else "Off the chandelier", 50 if not good else 70, cat.global_position)


## Not what it was bought for.
func _give_way() -> void:
	if is_crooked(): return
	crooked = 1.0
	_wants = 6.0
	speed += Vector2(1.5, 0.8)
	Sfx.play(&"lamp_creak", global_position, 6.0, 0.6)
	Sfx.play(&"bonk", global_position, -8.0, 1.6)
	Grains.burst(&"drops", global_position + Vector3.DOWN * 0.03, 14, 0.5, Color(0.93, 0.92, 0.9))               # plaster
	World.noise(global_position, 0.5, &"lamp", self)


# =====================================================================  Robin

func _ask_robin(dt: float) -> void:
	_wants -= dt
	if _wants > 0.0 or World.human == null: return
	_wants = 40.0
	var mind: HumanMind = World.human.get("mind")
	if mind: mind.want(&"lamp_right", HumanMind.CHORE, self, 25.0)


const SAYS := [["It was straight. I own a spirit level.", &"sigh"], ["How did you even get UP there?", &"surprised"], ["This is a lamp. Not a swing.", &"scold"], ["I am not going to ask.", &"calm"]]

## Robin stands right under it and looks up for a while. That is a mistake.
static func _scene(s: MindScene) -> void:
	var l := s.thing() as LampSwing
	if l == null or not l.is_crooked(): return
	s.most = 30.0
	var under := l.middle()
	if not await s.near(Vector3(under.x, 0, under.z), 0.42) or s.over or not is_instance_valid(l): return
	s.look(under)
	await s.wait(2.4)
	if s.over: return
	var line: Array = SAYS[randi() % SAYS.size()]
	await s.wait(s.human.say(line[0], line[1]))
	if s.over or not is_instance_valid(l): return
	s.human.reach("r", l.middle(), &"ahead")
	await s.wait(1.3)
	if is_instance_valid(l) and not s.over and l.rider == null: l.put_right()
	await s.wait(0.5)
	if not s.over: s.human.let_go("r")
	s.tell(&"clean")
