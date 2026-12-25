extends Charm
## Static fur. Every hair stands up, and small light things fly to the cat and stay on its fur. Again, or a touch of metal or of Robin: ZAP, and all of them shoot away.
## Sliding on a carpet and rolling about limp charges the fur: from there it reaches further.
## use(o): reach, most (things), kilos (heaviest thing), shot (metres per second), off (metres: things fly in circles at this distance), about (Callable -> Vector3: they fly about this place, not on the fur)

const REACH := [1.5, 2.6]        ## without and with a full charge
const MOST := 12
const KILOS := 0.16
const SHOT := 7.0
const KINDS := [&"button", &"clothes_peg", &"sponge", &"twig", &"hair_tie", &"feather", &"toy_mouse", &"sticky_notes", &"spring", &"dice", &"light_bulb_box", &"toothbrush", &"lip_balm", &"pen", &"tape"]
## Where things stick: bone, place on the coat of a standing cat, away from the body
const SPOTS := [
	["spine2", Vector3(0.0, 0.276, 0.05), Vector3(0, 1, 0)], ["head", Vector3(0.0, 0.332, -0.196), Vector3(0, 1, 0.15)], ["spine3", Vector3(0.071, 0.232, 0.0), Vector3(1, 0.4, 0)], ["spine2", Vector3(-0.071, 0.228, 0.055), Vector3(-1, 0.4, 0)],
	["hips", Vector3(0.064, 0.235, 0.125), Vector3(1, 0.5, 0.2)], ["chest", Vector3(-0.064, 0.230, -0.055), Vector3(-1, 0.4, -0.1)], ["hips", Vector3(-0.060, 0.240, 0.140), Vector3(-1, 0.6, 0.3)], ["chest", Vector3(0.063, 0.215, -0.075), Vector3(1, 0.2, -0.2)],
	["chest", Vector3(0.0, 0.284, -0.045), Vector3(0, 1, 0)], ["tail3", Vector3(0.0, 0.214, 0.236), Vector3(0, 1, 0)], ["hips", Vector3(0.0, 0.262, 0.165), Vector3(0, 0.8, 0.6)], ["spine3", Vector3(0.0, 0.132, 0.02), Vector3(0, -1, 0)],
]

## One thing on the fur.
class Stuck:
	var p: Prop
	var from: Transform3D
	var t := 0.0
	var long := 0.3
	var bone := 0
	var at := Transform3D.IDENTITY           ## in the space of the bone
	var high := 0.0
	var there := false


var stuck: Array[Stuck] = []
var charge := 0.0
var _shot := SHOT
var _count := 0                  ## that arrived
var _turn := 0
var _rubs := 0.0
var _grace := 0.0
var _off := 0.0
var _about := Callable()
var _time := 0.0
var _q := PhysicsShapeQueryParameters3D.new()


func setup(of: Cat) -> void:
	super(of)
	title = "Static fur"
	words = "Everything loves the cat. Do not touch the radiator."
	note = [&"thud_fabric", 2.2, 0.0]
	process_priority = 2                     # after the body has its bones
	set_process(false)
	ZapFlash.make(World.stage)
	var s := CapsuleShape3D.new()            # from the tail to a little before the nose
	s.radius = 0.125
	s.height = 0.68
	_q.shape = s
	_q.collision_mask = World.SOLID | World.L_HUMAN


func use(o := {}) -> bool:
	if on:
		zap(&"key")
		return true
	if rest > 0.0: return false
	_shot = o.get("shot", SHOT)
	_off = o.get("off", 0.0)
	_about = o.get("about", Callable())
	var reach: float = o.get("reach", lerpf(REACH[0], REACH[1], charge))
	charge = 0.0
	_count = 0
	_grace = 0.5
	now_on(true)
	set_process(true)
	cat.look(&"static", {"puff": 1.0, "pupil": 0.95})
	Toys.sound(&"crackle", &"curtain", middle(), 0.0, 1.5)
	for i in 4: ZapFlash.now.tickle(middle())
	take(reach, int(o.get("most", MOST)), float(o.get("kilos", KILOS)))
	return true


## Things nearby come. Returns how many.
func take(reach: float, most := MOST, kilos := KILOS) -> int:
	var n := 0
	for p in Props.near(middle(), reach):
		if stuck.size() >= most: break
		if not _likes(p, kilos) or not _is_free(p) or not p.claim(&"static"): continue
		p.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
		p.freeze = true
		p.collision_layer = 0
		p.collision_mask = 0
		p.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		var s := Stuck.new()
		s.p = p
		s.from = p.global_transform
		s.long = 0.16 + 0.13 * p.center().distance_to(middle()) + 0.045 * n
		s.high = 0.10 + 0.10 * randf()
		_place(s, stuck.size())
		stuck.append(s)
		n += 1
	return n


func _likes(p: Prop, kilos: float) -> bool:
	if p.carried or p.is_broken or p.kind == &"cushion": return false
	if kilos > KILOS: return p.mass <= kilos and p.look.box.get_longest_axis_size() < 0.42
	return p.kind in KINDS or p.mass <= kilos and p.surf in [&"paper", &"fabric"] and p.look.box.get_longest_axis_size() < 0.34


## Straight, or up and over an edge. Not through a wall and not out of a drawer that is shut.
func _is_free(p: Prop) -> bool:
	var to := p.center() + Vector3.UP * 0.01
	if cat.ray(middle(), to).is_empty(): return true
	var over := to + Vector3.UP * 0.30
	return cat.ray(to, over).is_empty() and cat.ray(over, Vector3(middle().x, maxf(over.y, middle().y), middle().z)).is_empty()


## The flat side of the thing lies on the coat.
func _place(s: Stuck, nr: int) -> void:
	var row: Array = SPOTS[nr % SPOTS.size()]
	s.bone = CatBodyBones.ORDER.find(row[0])
	var n := (row[2] as Vector3).normalized()
	var box := s.p.look.box
	var thin := box.size.min_axis_index()
	var side := n.cross(Vector3.FORWARD if absf(n.z) < 0.9 else Vector3.UP).normalized()
	var b := Basis(side, n, side.cross(n))                          # y points away from the body
	var turn := Basis.IDENTITY                                       # the thin side of the thing becomes y
	if thin == 0: turn = Basis(Vector3.BACK, PI * 0.5)
	elif thin == 2: turn = Basis(Vector3.RIGHT, PI * 0.5)
	b = b * Basis(Vector3.UP, randf_range(-1.2, 1.2)) * Basis(Vector3.RIGHT, randf_range(-0.22, 0.22)) * turn
	var out := box.size[thin] * 0.35 + 0.006 + 0.012 * int(nr / SPOTS.size()) + _off * (0.7 + 0.12 * (nr % 5))
	s.at = CatBodyBones.unbind(s.bone) * Transform3D(b, (row[1] as Vector3) + n * out - b * box.get_center())


# --- while it works ---

func tick(dt: float) -> void:
	if not on:
		_rub(dt)
		return
	_grace -= dt
	_turn += 1
	if _turn % 20 == 0:
		for s in stuck: if is_instance_valid(s.p): Props.follow_room(s.p)
	if _turn % 9 == 0 and randf() < 0.35 and _count > 0: ZapFlash.now.tickle(middle() + Vector3(randf_range(-0.1, 0.1), 0.06, randf_range(-0.1, 0.1)))
	if _grace < 0.0 and _turn % 3 == 0 and not _about.is_valid():
		var what := _touches()
		if what != null: zap(&"touch", what)


## Fur on a carpet, or a cat that rolls about.
func _rub(dt: float) -> void:
	var fast := cat.velocity.length()
	var rubs := cat.mode == Cat.Mode.FLOP and cat.stunt.limp.on_floor and fast > 0.4 or cat.mode == Cat.Mode.GROUND and cat.ground_move.slides and cat.floor_surf in [&"carpet", &"fabric"]
	if rubs and charge < 1.0:
		charge = minf(charge + dt * clampf(fast, 0.5, 4.0) * 0.45, 1.0)
		_rubs += dt
		if _rubs > 0.16:
			_rubs = 0.0
			Toys.sound(&"crackle", &"curtain", middle(), -6.0, 1.4 + 0.5 * charge)
			ZapFlash.now.tickle(middle())
	elif not rubs and charge > 0.0: charge = maxf(charge - dt * 0.03, 0.0)
	if charge > 0.0 or _rubs > 0.0: cat.look(&"charge", {"puff": 0.55 * charge} if charge > 0.02 else {})


## Metal of the house, a radiator, or Robin.
func _touches() -> Node3D:
	_q.transform = Transform3D(cat.global_basis.orthonormalized() * Basis(Vector3.RIGHT, PI * 0.5), middle() + cat.ahead() * 0.06)
	for h: Dictionary in cat.space.intersect_shape(_q, 12):
		var b := h.collider as Node3D
		if b == null or b is Prop or b == cat.stunt.limp: continue
		if (b as CollisionObject3D).collision_layer & World.L_HUMAN: return b
		if String(b.name).begins_with("Warm_") or b.has_meta("warm") and World.surface(b) == &"metal": return b
		if World.surface(b) == &"metal" and _is_big(b): return b
	return null


static func _is_big(b: Node3D) -> bool: return String(b.get_path()).contains("Fridge") or b is Leaf and (b as Leaf).sound in [&"fridge", &"washer", &"oven", &"dishwasher"]


func _process(_dt: float) -> void:
	if cat == null: return
	var b := body()
	if b == null: return
	var dt := _dt
	_time += dt
	var mid: Variant = _about.call() if _about.is_valid() else null
	for i in range(stuck.size() - 1, -1, -1):
		var s := stuck[i]
		if not is_instance_valid(s.p) or s.p.is_broken or s.p.claimed_by != &"static":
			stuck.remove_at(i)
			continue
		var to := b.skel.global_transform * b.skel.get_bone_global_pose(s.bone) * s.at
		to = to.orthonormalized()
		if mid != null:
			var a := _time * 5.0 + i * TAU / maxf(stuck.size(), 1.0)
			to.origin = mid + Vector3(cos(a) * 0.17, 0.05 * sin(a * 2.0 + i), sin(a) * 0.17)
			to.basis = Basis(Vector3.UP, -a) * Basis(Vector3.RIGHT, _time * 3.0 + i)
		if s.there:
			s.p.global_transform = to
			continue
		s.t += dt / s.long
		var u := clampf(s.t, 0.0, 1.0)
		var e := u * u * (1.6 - 0.6 * u)
		var x := Transform3D(s.from.basis.get_rotation_quaternion().slerp(to.basis.get_rotation_quaternion(), e), s.from.origin.lerp(to.origin, e))
		x.origin.y += sin(PI * u) * s.high
		s.p.global_transform = x
		if u >= 1.0:
			s.there = true
			_count += 1
			Toys.sound(&"crackle", &"sock", to.origin, 0.0, pow(2.0, _count / 12.0))
			Sfx.note(&"vibes", 65 + _count, to.origin, -9.0)
			ZapFlash.now.tickle(to.origin)
			if stuck.all(func(q: Stuck) -> bool: return q.there): trick("Static × %d" % _count if _count > 1 else "Static", 8 * _count)


# --- the end ---

## Everything shoots away, and the spark jumps on to what stands near.
func zap(how: StringName, what: Node3D = null) -> void:
	if not on: return
	var from := middle()
	var n := stuck.size()
	var to: Array = []
	if what:
		var at := what.global_position
		var h := cat.ray(from, Vector3(at.x, from.y, at.z), World.SOLID | World.L_HUMAN)
		to.append(h.position if not h.is_empty() else from.lerp(at, 0.5))
	for s in stuck: if is_instance_valid(s.p) and to.size() < 9: to.append(s.p)
	_shoot(_shot)
	to.append_array(_appliances(from))
	for i in 3: to.append(from + Vector3(randf_range(-1, 1), randf_range(-0.3, 1), randf_range(-1, 1)).normalized() * randf_range(0.18, 0.34))
	ZapFlash.now.zap(from, to, 1.0, 0.34)
	Toys.sound(&"zap", &"spring", from, 5.0, 1.0)
	World.noise(from, 0.4, &"zap", cat)
	if cat.camera: cat.camera.kick(0.25)
	if n > 0: trick("ZAP × %d" % n if n > 1 else "ZAP", 10 + 4 * n)
	_shock(what, from)
	_over(0.35)


## All of them into one direction, like shot out of a gun.
func shoot_along(from: Vector3, way: Vector3, fast: float) -> void:
	var n := 0
	for s in stuck:
		if not is_instance_valid(s.p) or s.p.claimed_by != &"static": continue
		n += 1
		var v := (way + Vector3(randf_range(-0.16, 0.16), randf_range(-0.04, 0.16), randf_range(-0.16, 0.16))).normalized() * fast * randf_range(0.8, 1.05)
		var at := from + way * 0.12 + Vector3(randf_range(-1, 1), randf_range(-0.6, 1), randf_range(-1, 1)) * 0.06
		if cat.ray(middle(), at).is_empty(): s.p.global_position = at
		_free(s.p, v)
	stuck.clear()
	if n > 0: ZapFlash.now.zap(from, [from + way * 0.5, from + way * 0.4 + Vector3.UP * 0.1], 0.8)
	_over(0.35)


func _shoot(fast: float) -> void:
	var c := middle()
	for s in stuck:
		if not is_instance_valid(s.p) or s.p.claimed_by != &"static": continue
		var p := s.p
		var away := (p.center() - c).normalized()
		if fast > 0.0: away = (away + Vector3(randf_range(-0.25, 0.25), 0.28, randf_range(-0.25, 0.25))).normalized()
		_free(p, away * fast + cat.velocity * 0.5)
	stuck.clear()


## Back into the house: not inside of a wall, and it does not hit the cat.
func _free(p: Prop, v: Vector3) -> void:
	var mid := p.center()
	var h := cat.ray(middle(), mid)
	p.unclaim(&"static")
	if not h.is_empty(): p.global_position += (h.position + h.normal * 0.05) - mid
	p.freeze = false
	p.start_again()
	p.touch(&"cat")
	p.linear_velocity = v
	p.angular_velocity = Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9)) if v.length() > 2.0 else Vector3.ZERO
	p.add_collision_exception_with(cat)
	p.add_collision_exception_with(cat.stunt.limp)
	var id := p.get_instance_id()
	get_tree().create_timer(0.35).timeout.connect(func() -> void:
		var q := instance_from_id(id) as Prop
		if q and is_instance_valid(cat):
			q.remove_collision_exception_with(cat)
			q.remove_collision_exception_with(cat.stunt.limp))


## Toaster, television, record player, robot: the spark reaches each of them once. Returns where they are.
func _appliances(from: Vector3) -> Array:
	var l := []
	for a: Array in [[Toaster.now, &"push"], [Television.now, &"tv"], [RecordPlayer.now, &"play"], [RobotVac.now, &"rage"]]:
		var n := a[0] as Node3D
		if not is_instance_valid(n) or n.global_position.distance_to(from) > 2.5: continue
		if not cat.ray(from, n.global_position + Vector3.UP * 0.1, World.L_WORLD).is_empty(): continue
		l.append(n.global_position + Vector3.UP * 0.05)
		match a[1]:
			&"push": (n as Toaster).push()
			&"tv": (n as Television).switch(true)
			&"play": (n as RecordPlayer).play()
			&"rage":
				if n.has_method(&"rage"): n.call(&"rage", &"static")
				else: (n as RobotVac).start(&"cat")
	return l


func _shock(what: Node3D, from: Vector3) -> void:
	var h := World.human as Human
	if h == null or h.motion.face.asleep: return
	var hit := what is CollisionObject3D and (what as CollisionObject3D).collision_layer & World.L_HUMAN != 0
	if hit and h.mind: call_robin(&"shocked", cat, 1.5)
	elif hit: h.play(&"flinch")
	elif h.mind and h.global_position.distance_to(from) < 3.0 and h.sees(cat): h.mind.want(&"shocked_far", HumanMind.REACT, cat, 1.5)


func _over(pause: float) -> void:
	rest = pause
	cat.look(&"static", {})
	cat.look(&"charge", {})
	charge = 0.0
	set_process(false)
	now_on(false)


func end(_why: StringName) -> void:
	charge = 0.0
	cat.look(&"charge", {})
	if not on: return
	_shoot(0.0)
	_over(0.0)
