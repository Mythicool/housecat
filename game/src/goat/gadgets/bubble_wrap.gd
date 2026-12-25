class_name BubbleWrap
extends Node3D
## A sheet of 0.6 x 0.8 m with 48 bubbles that comes with the parcel of the day. What is below a paw bursts, one sound for each. A run over it is a volley, a landing from high up a thunderstorm, a limp cat, a sled and the robot too.
## Robin looks at the ceiling, then at the cat. Then Robin puts one finger on it. Pop. Looks round. Pop pop. The two of them burst the rest together. In the dark Robin steps on it, and freezes on one leg.
##   BubbleWrap.now.lay(at)  bits (a bit for each burst one)  left()  pop(cell)  storm(at, radius)       scenes: pop_look pop_together pop_dark

const NX := 6
const NZ := 8
const CELL := 0.1
const R := 0.043
const TALL := 0.021
const ALL := (1 << 48) - 1
const PLACE := Vector3(1.86, 0.004, 2.92)
const PAD := 0.014               ## half of the width of a paw
const LEVEL := 0.12              ## a paw higher than this does not touch it
const AFTER := ["We tell nobody.", "...One more parcel. For science.", "That was the best part of my day. The BEST part.", "Same time tomorrow?"]
const DARK := ["What. Was. That.", "Nobody move.", "There is somebody in the house. It is me."]

static var now: BubbleWrap

var bits := 0
var laid := false
var day := -1                    ## of the last sheet
var by_cat := 0
var by_robin := 0
var together := false            ## they have done it with this sheet
var _mat := ShaderMaterial.new()
var _mesh: MeshInstance3D
var _queue: Array = []           ## [seconds, cell, who]
var _open := 1.0
var _box := 0                    ## the parcel from which the last one came
var _wait := 0.0
var _fresh := 0                  ## bursts of the cat that Robin has not heard yet
var _pitch := 0.0
var _hush := 0.0
var _froze := -1.0
var _foot := 0
var _dark_rest := 0.0
var _finger: Node3D
var _told_all := false


static func steps() -> Array:
	return [{"at": 747, "name": "Leaving one bubble whole", "run": func() -> void:
		if World.cat == null or Gadgets.me == null: return
		HumanMind.add_scene(&"pop_look", look_scene)
		HumanMind.add_scene(&"pop_together", together_scene)
		HumanMind.add_scene(&"pop_dark", dark_scene)
		World.stage.add_child(BubbleWrap.new())}]


func _init() -> void:
	name = "BubbleWrap"
	now = self
	process_physics_priority = 7


func _ready() -> void:
	_mat.shader = load("res://shaders/goat/bubble_wrap.gdshader")
	_mesh = MeshInstance3D.new()
	_mesh.mesh = _make()
	_mesh.material_override = _mat
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mesh.visibility_range_end = 9.0
	add_child(_mesh)
	_finger = Node3D.new()
	add_child(_finger)
	if World.is_booted: visible = false
	else: World.booted.connect(func() -> void: visible = laid, CONNECT_ONE_SHOT)          # drawn once behind the loading screen
	global_position = PLACE
	(World.cat as Cat).landed.connect(_landed)
	Bus.prop_fell.connect(func(p: Node, speed: float, cat: bool) -> void: if laid and p is Prop: storm((p as Prop).center(), clampf(speed * 0.02, 0.03, 0.12), &"cat" if cat else &"thing"))
	Bus.morning.connect(func(_d: int) -> void: if laid and bits == ALL: take_away())
	Gadgets.keep("bubbles", self)


func _exit_tree() -> void:
	if now == self: now = null


static func _make() -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var u := PackedVector2Array()
	var t := PackedInt32Array()
	for z in 33: for x in 13:                        # the film, fine enough to be rolled
		v.append(Vector3((x / 12.0 - 0.5) * NX * CELL, 0.0012, (z / 32.0 - 0.5) * NZ * CELL))
		n.append(Vector3.UP)
		u.append(Vector2(-1, 0))
	for z in 32: for x in 12:
		var a := z * 13 + x
		t.append_array([a, a + 1, a + 14, a, a + 14, a + 13])
	for i in NX * NZ:
		var c := middle(i)
		var first := v.size()
		for r in 6:
			var h := r / 5.0 * PI * 0.5
			var flat := pow(cos(h), 0.75)
			for s in 16:
				var a := s * TAU / 16.0
				v.append(c + Vector3(cos(a) * R * flat, 0.0012 + sin(h) * TALL, sin(a) * R * flat))
				n.append(Vector3(cos(a) * cos(h) * TALL, sin(h) * R + 0.004, sin(a) * cos(h) * TALL).normalized())
				u.append(Vector2(i, maxf(r / 5.0, 0.002)))
		for r in 5: for s in 16:
			var a := first + r * 16 + s
			var b := first + r * 16 + (s + 1) % 16
			t.append_array([a, b, b + 16, a, b + 16, a + 16])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_TEX_UV2] = u
	arrays[Mesh.ARRAY_INDEX] = t
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m


static func middle(i: int) -> Vector3: return Vector3((i % NX - (NX - 1) * 0.5) * CELL, 0.0, (i / NX - (NZ - 1) * 0.5) * CELL)


## The bubble at a place in the world, or -1.
func cell(p: Vector3) -> int:
	var q := global_transform.affine_inverse() * p
	if q.y > LEVEL or q.y < -0.1: return -1
	var x := floori(q.x / CELL + NX * 0.5)
	var z := floori(q.z / CELL + NZ * 0.5)
	return z * NX + x if x >= 0 and x < NX and z >= 0 and z < NZ else -1


func whole(i: int) -> bool: return i >= 0 and bits & (1 << i) == 0


func left() -> int:
	var n := 0
	for i in NX * NZ: if whole(i): n += 1
	return n


func _show() -> void:
	_mat.set_shader_parameter("low", bits & 0xFFFFFF)
	_mat.set_shader_parameter("high", bits >> 24)


# =====================================================================  it comes and goes

func lay(at := Transform3D(Basis(Vector3.UP, 0.16), PLACE), rolls := true) -> void:
	bits = 0
	laid = true
	visible = true
	together = false
	_told_all = false
	by_cat = 0
	by_robin = 0
	_fresh = 0
	_queue.clear()
	global_transform = at
	day = World.clock.day if World.clock else 1
	_open = 0.04 if rolls else 1.0
	_mat.set_shader_parameter("open", _open)
	if rolls: Sfx.play(&"unpack", at.origin, 0.0)
	_show()


func take_away() -> void:
	laid = false
	visible = false
	_queue.clear()


# =====================================================================  pop

func pop(i: int, who: StringName = &"cat") -> bool:
	if not laid or not whole(i): return false
	bits |= 1 << i
	_show()
	var at := global_transform * middle(i)
	_pitch = minf(_pitch + 0.035, 0.4) if _hush > 0.0 else 0.0
	_hush = 0.35
	Sfx.play(&"bubble_wrap", at, 3.0, randf_range(0.92, 1.08) + _pitch)
	World.noise(at, 0.22, &"pop", World.cat)
	if who == &"cat":
		by_cat += 1
		_fresh += 1
		Toys.trick(&"pop", "One more", 2, at)
	elif who == &"human": by_robin += 1
	if bits == ALL and not _told_all:
		_told_all = true
		if by_cat > 0: Toys.trick(&"pop_all", "All of them", 40, at)
		Bus.moment.emit(0.5, at)
	return true


## Everything within a circle, one after the other from the middle.
func storm(at: Vector3, radius: float, who: StringName = &"cat") -> void:
	if not laid: return
	var q := global_transform.affine_inverse() * at
	if q.y > 0.35 or q.y < -0.1: return
	var hits := []
	for i in NX * NZ:
		var d := Vector2(middle(i).x - q.x, middle(i).z - q.z).length()
		if whole(i) and d < radius + R * 0.6: hits.append([d, i])
	hits.sort()
	for k in hits.size(): _queue.append([k * randf_range(0.018, 0.034), hits[k][1], who])


func _landed(fall_speed: float, height: float) -> void:
	if laid and height > 0.25: storm((World.cat as Cat).global_position, clampf(0.05 + fall_speed * 0.065, 0.1, 0.42))


func _physics_process(dt: float) -> void:
	_hush -= dt
	_dark_rest -= dt
	_wait -= dt
	if _wait <= 0.0:
		_wait = 0.4
		if World.is_booted and World.state == &"playing": _post()
	if _froze >= 0.0: _froze += dt
	if not laid: return
	if _open < 1.0:
		_open = minf(_open + dt / 0.75, 1.0)
		_mat.set_shader_parameter("open", smoothstep(0.0, 1.0, _open) if _open < 1.0 else 1.0)
	for k in range(_queue.size() - 1, -1, -1):
		_queue[k][0] -= dt
		if _queue[k][0] <= 0.0:
			var e: Array = _queue[k]
			_queue.remove_at(k)
			pop(e[1], e[2])
	if World.state != &"playing": return
	_cat_on_it()
	_wheels()
	_robin_on_it()


func _cat_on_it() -> void:
	var cat := World.cat as Cat
	var q := global_transform.affine_inverse() * cat.global_position
	if absf(q.x) > 0.62 or absf(q.z) > 0.72 or q.y > 0.3 or q.y < -0.1 or cat.mode == Cat.Mode.CARRIED: return
	if cat.mode == Cat.Mode.FLOP or cat.mode == Cat.Mode.RIDE and q.y < 0.05 or cat.ground_move.slides or cat.mode == Cat.Mode.GROUND and cat.acts.pose() in [&"loaf", &"lie", &"sleep", &"side"]:
		var fwd := cat.ahead()
		for d: float in [-0.12, 0.0, 0.12]: pop(cell(cat.global_position + fwd * d))
		return
	if cat.mode != Cat.Mode.GROUND: return
	var m := Toys.motion()
	if m == null: return
	for i in 4:
		if m.paws.state[i] != CatMotionPaws.DOWN: continue
		for x: float in [-PAD, PAD]: for z: float in [-PAD, PAD]: pop(cell(m.paws.at[i] + global_basis * Vector3(x, 0.0, z)))          # a paw between two bubbles bursts both


## Boxes, bowls, the chair, the robot.
func _wheels() -> void:
	for s: Variant in Sled.all: if is_instance_valid(s) and s.awake and s.linear_velocity.length() > 0.3: _rolls(s, 0.16)
	if is_instance_valid(RobotVac.now): _rolls(RobotVac.now, 0.11)


func _rolls(what: Node3D, wide: float) -> void:
	if what.global_position.distance_squared_to(global_position) > 0.6: return
	var by := &"cat" if World.cat.mode == Cat.Mode.RIDE and World.cat.stunt.on == what else &"thing"
	for x: float in [-wide, 0.0, wide]: for z: float in [-wide, 0.0, wide]: pop(cell(what.global_transform * Vector3(x, 0.02, z)), by)


func _robin_on_it() -> void:
	var r := World.human as Human
	if r == null or r.global_position.distance_squared_to(global_position) > 1.2 or r.motion.posture != &"stand": return
	var f := r.motion.feet
	for i in 2:
		if f.state[i] != HumanMotionFeet.DOWN: continue
		var way := Vector3(-sin(f.yaw[i]), 0, -cos(f.yaw[i]))
		var any := false
		for d: float in [-0.03, 0.08, 0.17]: any = pop(cell(f.at[i] + way * d), &"human") or any
		if any and _froze < 0.0 and is_dark() and _dark_rest <= 0.0 and r.mind and not r.motion.face.asleep:
			_dark_rest = 90.0
			_foot = i
			r.mind.want(&"pop_dark", HumanMind.STERN, self, 1.5)


static func is_dark() -> bool:
	if Secrets.me and not Secrets.me._dark.is_empty(): return true
	return World.clock != null and (World.clock.hour > 22.1 or World.clock.hour < 6.85)


## The parcel is there: what was round it is the best of it. And what does Robin make of the noise?
func _post() -> void:
	var r := World.human as Human
	if r == null or r.mind == null: return
	if World.clock.day != day and World.clock.hour >= 13.9 and (not laid or bits == ALL) and not r.mind.boxes.is_empty():
		var box: Variant = r.mind.boxes.back()
		if is_instance_valid(box) and box.get_instance_id() != _box and not (box as Prop).carried and (box as Prop).global_position.y < 0.3:
			_box = box.get_instance_id()
			lay()
	if not laid or r.motion.face.asleep or r.is_blind(): return
	var far := r.global_position.distance_to(global_position)
	if _fresh >= 3 and far < 9.0:
		if not together and left() >= 6 and far < 7.5 and r.mind.love > 0.2 and r.mind.cool(&"pop_together", 25.0):
			_fresh = 0
			r.mind.want(&"pop_together", HumanMind.REACT, self, 25.0)
		elif r.mind.cool(&"pop_look", 30.0):
			_fresh = 0
			r.mind.want(&"pop_look", HumanMind.SMALL, self, 3.0)


# =====================================================================  Robin

static func look_scene(s: MindScene) -> void:
	s.most = 6.0
	s.look(s.human.motion.head_at() + Vector3(0, 1.2, 0) - s.human.global_basis.z * 0.5)
	await s.wait(1.1)
	s.look(World.cat)
	await s.wait(1.4)


func _next_for(r: Human) -> int:
	var best := -1
	var least := 9.0
	var mid := r.global_position - r.global_basis.z * 0.42 + r.global_basis.x * 0.10
	for i in NX * NZ:
		if not whole(i): continue
		var p := global_transform * middle(i)
		var d := Vector2(p.x - mid.x, p.z - mid.z).length() + randf() * 0.06
		if d < least:
			least = d
			best = i
	return best if least < 0.42 else -1


## One finger. Nobody has seen it.
static func together_scene(s: MindScene) -> void:
	s.most = 60.0
	var me := now
	var r := s.human
	if me == null or not me.laid: return
	s.look(r.motion.head_at() + Vector3(0, 1.2, 0) - r.global_basis.z * 0.5)
	await s.wait(0.9)
	s.look(World.cat)
	await s.wait(0.9)
	if not await s.near(me.global_position, 0.62) or s.over: return
	await s.empty_hands()
	if s.over: return
	s.look(me)
	await s.wait(0.8)
	await s.order(r.crouch.bind(34.0, 0.92), 3.0)
	if s.over: return
	s.tell(&"play")
	var first := true
	var alone := 0.0
	var n := 0
	while not s.over and me.laid:
		var i := me._next_for(r)
		if i < 0: break
		var p := me.global_transform * middle(i) + Vector3.UP * 0.05
		me._finger.global_position = p
		r.look(p)
		r.reach("r", me._finger, &"down", true)
		var haste := lerpf(1.0, 0.42, clampf(n / 14.0, 0.0, 1.0))             # it is like nuts: nobody eats them slower and slower
		if not await s.wait(1.0 if first else randf_range(0.30, 0.52) * haste): break
		me._finger.global_position = p - Vector3.UP * 0.045
		if not await s.wait(0.14 * haste): break
		me.pop(i, &"human")
		n += 1
		me._finger.global_position = p
		if first:                                    # and?
			first = false
			together_since(me)
			await s.wait(0.25)
			s.look(r.global_position + r.global_basis * Vector3(-2.5, 1.0, -1.2))
			await s.wait(0.6)
			s.look(r.global_position + r.global_basis * Vector3(2.5, 1.0, -1.2))
			await s.wait(0.6)
			s.look(World.cat)
			s.mood(&"happy")
			await s.wait(0.5)
		elif n < 10: await s.wait(randf_range(0.05, 0.45) * haste)
		if n % 9 == 0:
			s.look(World.cat)
			await s.wait(0.5)
		alone = alone + 1.0 if World.cat.global_position.distance_to(me.global_position) > 2.5 else 0.0
		if alone > 9.0: break
	r.let_go("r")
	if s.over: return
	r.look(World.cat)
	await s.order(r.crouch.bind(0.0, 0.0), 3.0)
	if s.over or n < 3: return
	if me.left() > 0 and me.left() < 40 and alone < 5.0:             # the others are too far away for a finger. But not for a foot
		s.look(me)
		await s.wait(0.5)
		await s.go(me.global_position, &"tiptoe")
		if s.over: return
		me.storm(me.global_position, 0.7, &"human")
		await s.wait(1.6)
		if s.over: return
	s.mind.gain(0.04)
	s.mind.patience = minf(s.mind.patience + 0.15, 1.0)
	if me.by_cat > 0: Bus.cute.emit(&"bubbles", me.global_position, 0.6)
	await s.wait(r.say(AFTER.pick_random(), &"happy") + 0.3)


static func together_since(me: BubbleWrap) -> void: me.together = true


## A sound, in the dark, below the own foot.
func _leg_up(p: PackedVector3Array, _dt: float) -> void:
	var up := smoothstep(0.0, 0.16, _froze) * (1.0 - smoothstep(2.9, 3.5, _froze))
	var s := 1.0 if _foot == 1 else -1.0
	p[HumanMotionPoses.FREE][_foot] = up
	p[HumanMotionPoses.LEG + _foot] = Vector3(0.95 + 0.02 * sin(_froze * 9.0), 0.10, 0.0)
	p[HumanMotionPoses.KNEE + _foot].x = 1.45
	p[HumanMotionPoses.HIPS].x -= 0.070 * s * up
	p[HumanMotionPoses.LOW].z += (0.12 + 0.02 * sin(_froze * 3.0)) * s * up
	p[HumanMotionPoses.HIGH].x -= 0.10 * up


static func dark_scene(s: MindScene) -> void:
	s.most = 7.0
	var me := now
	var r := s.human
	if me == null or r.motion.posture != &"stand": return
	r.stop()
	me._froze = 0.0
	r.motion.extra = me._leg_up
	r.play(&"blind")
	s.mood(&"oh")
	r.look(null)
	await s.wait(1.2)
	if not s.over: r.say(DARK.pick_random(), &"worried")
	await s.wait(1.8)
	if not s.over: r.stop_play()
	await s.wait(0.5)
	r.motion.extra = Callable()
	me._froze = -1.0


# =====================================================================  the saved life

func pack() -> Dictionary:
	if not laid: return {"day": day}
	var p := global_position
	return {"day": day, "bits": bits, "done": together, "at": [p.x, p.y, p.z, rotation.y]}


func unpack(d: Dictionary) -> void:
	take_away()
	day = int(d.get("day", -1))
	var a: Array = d.get("at", [])
	if a.size() != 4: return
	var was := day
	lay(Transform3D(Basis(Vector3.UP, a[3]), Vector3(a[0], a[1], a[2])), false)
	day = was
	bits = int(d.get("bits", 0)) & ALL
	together = bool(d.get("done", false))
	_told_all = bits == ALL
	_show()
