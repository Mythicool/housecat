extends Charm
## Buttered toast on the back. Toast lands on the butter and a cat lands on its feet, so this cat does not land at all: it stops 25 cm above whatever is below and turns round its long axis, faster and faster.
## The stick steers. The key unties it and ties it again, as long as there is butter. Jump hops, flop turns it into a drill.
## use(o): height, speed, grip, roll (radians per second at the end), blow (metres), free_walls: walls give the speed back

const HIGH := 0.27
const SPEED := 3.0
const BUTTER := 8.0              ## seconds
const PAUSE := 10.0
const ROLL := [2.5, 17.0]
const DRILL := 0.62              ## seconds, at DRILL_SPEED metres per second
const DRILL_SPEED := 8.0

var butter := BUTTER
var drills := 0.0                ## seconds that the drill still goes
var time := 0.0                  ## seconds of floating since it was tied
var _o := {}
var _way := Vector3.FORWARD
var _hum := -1
var _slice: BoneAttachment3D
var _turn := 0
var _told := 0
var _dropped: Prop


func setup(of: Cat) -> void:
	super(of)
	title = "Buttered toast"
	words = "Toast lands on the butter. A cat lands on its feet. So?"
	note = [&"toaster_tick", 1.0, 6.0]
	cat.hit_wall.connect(_on_wall)


func use(o := {}) -> bool:
	if on:
		untie()
		return true
	if rest > 0.0 or cat.mode == Cat.Mode.CARRIED: return false
	_o = o
	time = 0.0
	_told = 0
	drills = 0.0
	now_on(true)
	_tie()
	Sfx.play(&"toaster_pop", middle(), -4.0, 1.4)
	if cat.mode == Cat.Mode.GROUND or cat.mode == Cat.Mode.RIDE and cat.stunt.on == null: _lift()
	return true


## Off the back. The cat falls on its feet, and what is left of the butter stays.
func untie() -> void:
	if not on: return
	_give_back()
	if cat.mode == Cat.Mode.FLOAT and cat.floating.how.get("who") == &"toast": cat.float_off(cat.floating.v)


func end(_why: StringName) -> void:
	if on: untie()


func _give_back() -> void:
	drills = 0.0
	Sfx.stop(_hum, 0.15)
	_hum = -1
	if _slice: _slice.visible = false
	now_on(false)


func _lift() -> void:
	if cat.mode == Cat.Mode.CARRIED: return
	cat.float_on({"who": &"toast", "kind": &"hover", "height": float(_o.get("height", HIGH)), "speed": float(_o.get("speed", SPEED)), "rise": 2.6, "grip": float(_o.get("grip", 4.0)), "roll": _roll(), "pose": &"fall", "on_key": _key, "on_end": _landed})
	if _hum < 0: _hum = Sfx.loop(&"toast_hover", cat, -4.0, 0.8)


func _roll() -> float: return lerpf(ROLL[0], float(_o.get("roll", ROLL[1])), clampf(time / 5.0, 0.0, 1.0))


## Something else moves the cat now. The toast is still there: tick() catches it again.
func _landed() -> void:
	Sfx.stop(_hum, 0.12)
	_hum = -1


func _key(key: StringName) -> bool:
	if key != &"flop" or drills > 0.0: return false
	drills = DRILL                               # the butter lets go
	_way = cat.wish.normalized() if cat.wish.length() > 0.2 else cat.ahead()
	cat.yaw = atan2(-_way.x, -_way.z)
	cat.floating.how.speed = DRILL_SPEED
	cat.floating.how.grip = 30.0
	cat.floating.how.roll = 30.0
	Toys.sound(&"whoosh_flip", &"jump", middle(), 4.0, 0.7)
	if cat.camera: cat.camera.kick(0.3)
	return true


## New butter.
func spread(dt: float) -> void: butter = minf(butter + dt * BUTTER / PAUSE, BUTTER)


## Not done yet.
func tired() -> void: Sfx.play(&"toaster_tick", middle(), 6.0, 1.3)


func tick(dt: float) -> void:
	if not on:
		spread(dt)
		return
	if cat.mode == Cat.Mode.FLOAT and cat.floating.how.get("who") == &"toast": _hover(dt)
	elif cat.mode == Cat.Mode.GROUND: _lift()
	elif cat.mode == Cat.Mode.FALL and cat.velocity.y < 0.0:
		var p := cat.global_position
		var h := cat.ray(p + Vector3.UP * 0.05, p + Vector3.DOWN * 2.0, World.SOLID | World.L_PROPS)
		if not h.is_empty() and p.y - float(h.position.y) < HIGH + 0.05 - cat.velocity.y * 0.10:
			var v := cat.velocity
			_lift()
			if cat.mode == Cat.Mode.FLOAT: cat.floating.v = Vector3(v.x, v.y * 0.6, v.z)
	butter -= dt
	if butter <= 0.0: _melt()


func _hover(dt: float) -> void:
	time += dt
	_turn += 1
	var f := cat.floating
	if drills > 0.0:
		drills -= dt
		f.v = Vector3(_way.x * DRILL_SPEED, f.v.y, _way.z * DRILL_SPEED)
		if drills <= 0.0:
			var v := _way * DRILL_SPEED * 0.8 + Vector3.UP * 1.6
			trick("Furry drill", 45)
			untie_and_throw(v)
			return
	else: f.how.roll = _roll()
	if _hum >= 0: Sfx.tune(_hum, -5.0, 0.75 + 0.6 * clampf(float(f.how.roll) / 17.0, 0.0, 1.8))
	if _turn % 6 == 0: _blow()
	if _turn % 34 == 0:
		var h := cat.ray(cat.global_position + Vector3.UP * 0.05, cat.global_position + Vector3.DOWN * 1.2)
		if not h.is_empty(): ShockRing.flat(h.position, 0.55, 0.35)
	if int(time) > _told:
		_told = int(time)
		trick("Perpetual motion", 12)


func untie_and_throw(v: Vector3) -> void:
	butter = minf(butter, 2.0)
	_give_back()
	cat.launch(v, &"charm", Vector2(0.0, 9.0))


## Light things below fly to all sides.
func _blow() -> void:
	var far: float = _o.get("blow", 0.55)
	var n := 0
	for p in Props.near(cat.global_position + Vector3.UP * 0.02, far):
		if p.carried or p.is_broken or p.mass > 0.6 or p.global_position.y > cat.global_position.y + 0.12: continue
		var d := p.center() - cat.global_position
		d.y = 0.0
		p.shove(p.center(), (d.normalized() * 1.3 + Vector3.UP * 0.5) * p.mass * (1.2 - d.length() / far))
		n += 1
		if n >= 8: return


func _on_wall(normal: Vector3, speed: float) -> void:
	if not on or cat.mode != Cat.Mode.FLOAT or cat.floating.how.get("who") != &"toast": return
	if drills > 0.0:
		drills = 0.0
		trick("Furry drill", 45)
		Sfx.impact(&"fur", &"wood", 5.0, middle(), 0.8)
		World.noise(middle(), 0.5, &"land", cat)
		if cat.camera: cat.camera.kick(0.45)
		untie_and_throw(normal * 3.2 + Vector3.UP * 3.4)
	elif _o.get("free_walls", false):
		var v := cat.floating.v
		cat.floating.v = v.bounce(normal) * 0.4 + normal * speed * 1.15
		Sfx.note(&"vibes", 60 + mini(int(speed * 3.0), 24), middle(), -4.0)
		trick("Air hockey", 10 + int(speed))


## The butter is gone: the toast slips off and lies on the floor, on the butter side of course.
func _melt() -> void:
	butter = 0.0
	rest = PAUSE
	var at := middle() + Vector3.UP * 0.12
	untie()
	Sfx.play(&"slip_whistle", at, -8.0, 1.5)
	if World.props == null: return
	if is_instance_valid(_dropped) and not _dropped.carried and not _dropped.is_broken: _dropped.queue_free()
	_dropped = Props.make(&"bread", Transform3D(Basis(Vector3.RIGHT, PI), at), {"title": "buttered toast", "buttered": true}, false)
	_dropped.add_collision_exception_with(cat)
	_dropped.touch(&"cat")
	_dropped.linear_velocity = Vector3(randf_range(-0.6, 0.6), 1.0, randf_range(-0.6, 0.6))


func _tie() -> void:
	if _slice == null:
		var b := body()
		if b == null: return
		_slice = BoneAttachment3D.new()
		b.skel.add_child(_slice)
		_slice.bone_name = "spine2"
		var x := CatBodyBones.unbind(CatBodyBones.ORDER.find("spine2"))
		var k := Kit.new()
		k.frame = x
		CharmShapes.toast(k, Transform3D(Basis(Vector3.UP, 0.12).scaled(Vector3.ONE * 1.05), Vector3(0.0, 0.283, 0.045)))
		var string := Mats.of("cotton", Color(0.62, 0.48, 0.30))
		for z: float in [0.022, 0.066]:              # two rounds of string about toast and belly
			var ring := []
			for i in 22:
				var a := i * TAU / 21.0
				ring.append(Vector3(sin(a) * 0.074, 0.206 + cos(a) * (0.088 if cos(a) > 0.0 else 0.078), z + 0.006 * sin(a * 2.0)))
			k.tube(ring, 0.0012, Kit.HERE, string, false, 0, 6)
		k.build(_slice, "Toast")
	_slice.visible = true
