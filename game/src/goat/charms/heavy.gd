extends Charm
## The heavy cat. Everybody knows that a cat that lies on you weighs forty kilograms, and for ten seconds it is true: steps thud, landings make the plates hop, limp it goes through things like a bowling ball,
## the tree falls at a touch, the robot below it stands still, nobody can lift it.
## The key again: in the air it drops like an anvil. On something soft it is thrown higher than by anything else. Else it stamps.
## use(o): seconds, kilos, quake (metres)

const LONG := 10.0
const PAUSE := 4.0
const KILOS := 40.0
const QUAKE := 1.8

var left := 0.0
var _o := {}
var _stamp := 0.0
var _beep := 0.0
var _anvil := false
var _sled: RigidBody3D
var _sled_mass := 0.0
var _loaded := 0.0
var _told := false
var _step := 0


func setup(of: Cat) -> void:
	super(of)
	title = "The heavy cat"
	words = "A cat that lies on you weighs forty kilograms."
	note = [&"heavy_step", 1.0, 2.0]
	cat.landed.connect(_on_landed)
	cat.stepped.connect(_on_step)
	cat.bumped.connect(_on_bump)
	Bus.human_reacted.connect(func(kind: StringName, _about: Node) -> void:
		if kind == &"too_heavy" and on and World.human and World.human.get("mind"): (World.human as Human).mind.want(&"lift_forty", HumanMind.STERN, cat, 4.0))


func use(o := {}) -> bool:
	if on:
		_again()
		return true
	if rest > 0.0: return false
	_o = o
	left = o.get("seconds", LONG)
	_told = false
	_stamp = 0.0
	_anvil = false
	now_on(true)
	cat.weight = o.get("kilos", KILOS)
	cat.pace_by(&"heavy", 0.74)
	cat.look(&"heavy", {"puff": 0.42, "breath": 1.0, "pupil": 0.1})          # one sees it: a round cat
	Toys.sound(&"heavy_step", &"thud_wood", middle(), 6.0, 0.7)
	if cat.mode == Cat.Mode.GROUND: quake(0.55)
	var h := World.human as Human
	if h and h.mind and not h.motion.face.asleep and h.global_position.distance_to(cat.global_position) < 3.0 and h.sees(cat): h.mind.want(&"lift_forty", HumanMind.STERN, cat, 6.0)
	return true


## The stomach.
func tired() -> void: Sfx.play(&"radiator_gurgle", middle(), 18.0, 1.5)


func _again() -> void:
	if _stamp > 0.0: return
	_stamp = 0.6
	match cat.mode:
		Cat.Mode.GROUND:
			var soft := CatBounce.of(cat.floor_body)
			if soft > 0.0:
				var at := cat.global_position
				cat.weight = Cat.MASS                       # the spring has forty kilograms to give back, and the cat has only four
				left = 0.0
				CatBounce.shake(at, 7.0)
				Toys.sound(&"boing_big", &"boing_big", at, 4.0, 0.75)
				ShockRing.flat(at, 1.4)
				cat.launch(cat.wish * 2.2 + Vector3.UP * lerpf(7.5, 9.2, soft), &"charm")
				trick("Forty kilograms up", 60)
			else: quake(0.85)
		Cat.Mode.FALL, Cat.Mode.LEAP, Cat.Mode.FLOAT, Cat.Mode.GLIDE:
			_anvil = true
			cat.launch(Vector3(cat.velocity.x * 0.25, -10.0, cat.velocity.z * 0.25), &"charm")
			Sfx.play(&"slip_whistle", middle(), -2.0, 0.8)
		Cat.Mode.FLOP: cat.launch(Vector3(cat.velocity.x, -9.0, cat.velocity.z), &"charm")


func end(_why: StringName) -> void:
	if not on: return
	cat.weight = Cat.MASS
	cat.pace_by(&"heavy", 1.0)
	cat.look(&"heavy", {})
	_give_sled_back()
	_anvil = false
	now_on(false)


func tick(dt: float) -> void:
	if not on: return
	left -= dt
	_stamp -= dt
	if left <= 0.0:
		end(&"")
		rest = PAUSE
		return
	var r := cat.stunt.on as RigidBody3D if cat.mode == Cat.Mode.RIDE and is_instance_valid(cat.stunt.on) else null
	if r != _sled:
		_give_sled_back()
		if r:
			_sled = r
			_sled_mass = r.mass
			r.mass += cat.weight * 0.7                      # nothing stops it any more
			_loaded = r.mass
	var t := FirTree.now
	if t and not t.is_down() and t.state == FirTree.STAND and cat.velocity.length() > 0.3 and Vector2(cat.global_position.x - t.global_position.x, cat.global_position.z - t.global_position.z).length() < 0.60 and cat.global_position.y < 1.9:
		t.shove(t.global_position + Vector3.UP * 1.6, (t.global_position - cat.global_position).normalized() * 2.6)
		_first()
	_beep -= dt
	var v := RobotVac.now
	if _beep <= 0.0 and v and cat.mode == Cat.Mode.GROUND and cat.floor_body == v:
		_beep = 0.7
		if v.state in [RobotVac.DRIVE, RobotVac.TURN]:
			v.state = RobotVac.TURN
			v._turn = 0.35 if randf() < 0.5 else -0.35
		Sfx.play(&"robot_sad", v.global_position, 0.0, randf_range(0.8, 1.1))
		_first()


func _give_sled_back() -> void:
	if is_instance_valid(_sled) and is_equal_approx(_sled.mass, _loaded): _sled.mass = _sled_mass          # else box or bowl have seen themselves that the cat is out
	_sled = null


func _first() -> void:
	if _told: return
	_told = true
	trick("Forty kilograms", 30)


## Everything that stands near hops. how: 0 a step .. 1 dropped from a cupboard. place: somewhere else than under the cat
func quake(how: float, place: Variant = null) -> void:
	var at: Vector3 = place if place != null else cat.global_position
	var far: float = float(_o.get("quake", QUAKE)) * lerpf(0.5, 1.0, how)
	var n := 0
	for p in Props.near(at, far):
		if p.carried or p.is_broken or absf(p.global_position.y - at.y) > 1.3: continue
		if not cat.ray(at + Vector3.UP * 0.12, p.center(), World.L_WORLD).is_empty(): continue
		var near := 1.0 - 0.6 * p.center().distance_to(at) / far
		var out := p.center() - at
		out.y = 0.0
		p.shove(p.center() + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * p.look.box.size * 0.3, (Vector3.UP * (1.1 + 1.9 * how) + out.normalized() * 0.7 * how) * near * p.mass)
		n += 1
		if n >= 24: break
	Toys.sound(&"heavy_step", &"thud_wood", at, lerpf(-4.0, 9.0, how), lerpf(1.0, 0.72, how))
	World.noise(at, lerpf(0.3, 0.9, how), &"thud", cat)
	if cat.camera: cat.camera.kick(lerpf(0.12, 0.6, how))
	if how > 0.4:
		ShockRing.flat(at, far * 0.8, how)
		if place == null: _first()
	var t := FirTree.now
	if t and not t.is_down() and t.global_position.distance_to(at) < far + 0.4: t.shove(t.global_position + Vector3.UP, (t.global_position - at).normalized() * 2.4 * how)
	var h := World.human as Human
	if how > 0.6 and h and h.global_position.distance_to(at) < 1.5 and absf(h.global_position.y - at.y) < 0.5: h.slip(&"cat", (h.global_position - at).normalized() * 0.8)


func _on_landed(fall_speed: float, _height: float) -> void:
	if not on: return
	quake(1.0 if _anvil else clampf(fall_speed / 7.0, 0.15, 1.0))
	if _anvil: trick("Anvil", 40)
	_anvil = false


func _on_step(_beat: int, strength: float) -> void:
	if not on: return
	_step += 1
	Toys.sound(&"heavy_step", &"thud_wood", cat.global_position, -9.0 + 5.0 * strength, randf_range(0.92, 1.1))
	if cat.camera: cat.camera.kick(0.05)
	if _step % 3: return
	for p in Props.near(cat.global_position, 0.6): if not p.carried and p.rests() and p.mass < 0.5: p.shove(p.center(), Vector3.UP * p.mass * 0.7)


func _on_bump(what: Object, at: Vector3, speed: float) -> void:
	if not on or speed < 0.5: return
	var t := FirTree.now
	if t and what is Node and t.is_ancestor_of(what as Node) and not t.is_down():
		t.shove(at + Vector3.UP * 0.8, (t.global_position - cat.global_position).normalized() * 9.0)
		_first()
