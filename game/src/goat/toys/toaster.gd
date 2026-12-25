class_name Toaster
extends StaticBody3D
## The toaster. A paw on the lever, or a landing on top, and it ticks faster and faster for three seconds. Then everything that stands on it flies: toast, mugs, eggs, the cat.
## KitchenPlaces builds it with place() and puts it in front of the wall cupboards, so the way up is free.

const TIME := 3.0                ## seconds until it pops: enough to get on top
const REST := 4.0                ## and so long nothing happens after it
const UP := 6.6                  ## metres per second. That is 1.35 m higher, onto the wall cupboards
const OUT := 0.95                ## away from the wall, or the cat hits the cupboard from below
const TOP := 0.166
const LEVER := Vector3(-0.1455, 0.115, 0.032)
const HIGH := 1.75               ## what is higher than this counts as "up there": the refrigerator and the cupboards
const MOST := 8                  ## pieces of toast that may lie around

static var now: Toaster

var left := 0.0                  ## seconds until it pops, 0 = off
var pops := 0
var _rest := 0.0
var _tick := 0.0
var _lever := Node3D.new()
var _slices := Node3D.new()
var _glow: MeshInstance3D
var _lamp := OmniLight3D.new()
var _toast: Array[Prop] = []


## In a worker thread, the node is not in the tree yet. at: on the counter, -z is the front.
static func place(root: Node3D, at: Transform3D, tint: Color) -> void:
	var t := Toaster.new()
	t.name = "Toaster"
	t.transform = at
	root.add_child(t)
	var k := Kit.new()
	KitchenSmall.toaster(k, tint)
	k.build(t, "Housing")
	t.add_child(t._lever)
	k = Kit.new()
	k.box(Vector3(0.022, 0.007, 0.030), LEVER, KitchenParts.m(k, &"plastic", Color(0.03, 0.03, 0.032)), 0.002)
	k.box(Vector3(0.010, 0.004, 0.008), LEVER + Vector3(0.008, 0, 0), KitchenParts.m(k, &"chrome"), 0.001)
	k.build(t._lever, "Lever")
	t.add_child(t._slices)
	k = Kit.new()
	for z: float in [-0.033, 0.033]: _slice(k, Kit.put(0.0, 0.154, z, 0, 0, 2.0 * signf(z)))
	k.build(t._slices, "Slices")
	k = Kit.new()
	var hot := Fixtures.glow_mat(Color(1.0, 0.20, 0.03))
	for z: float in [-0.033, 0.033]: k.box(Vector3(0.21, 0.0008, 0.016), Vector3(0, 0.1664, z), hot, 0.0)
	t._glow = k.build(t, "Glow", Kit.HERE, false)
	t._glow.set_instance_shader_parameter(&"on", 1.0)
	t._glow.visible = false
	t._lamp.position = Vector3(0, 0.21, 0)
	t._lamp.light_color = Color(1.0, 0.38, 0.12)
	t._lamp.omni_range = 0.8
	t._lamp.shadow_enabled = false
	t._lamp.visible = false
	t.add_child(t._lamp)
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(0.29, 0.168, 0.165)
	c.shape = b
	c.position.y = 0.084
	t.add_child(c)
	t.collision_layer = World.L_FURNITURE
	t.collision_mask = 0
	Kit.mark(t, &"metal", Mats.color("gloss", tint), Vector3(0.30, 0.17, 0.17))


static func _slice(k: Kit, at: Transform3D) -> void:
	k.extrude(Kit.round_rect(0.105, 0.068, 0.018), 0.014, at, KitchenParts.m(k, &"paper", Color(0.27, 0.095, 0.026)), 0.003)
	for s: float in [-1.0, 1.0]: k.extrude(Kit.round_rect(0.096, 0.06, 0.016), 0.0007, at * Kit.put(0, 0.001, s * 0.0072), KitchenParts.m(k, &"paper", Color(0.68, 0.43, 0.17)), 0.0002)


static func steps() -> Array:
	return [{"at": 720, "name": "Crumbling into the toaster", "run": func() -> void:
		var cat := World.cat as Cat
		if cat == null or not is_instance_valid(now): return
		Toys.on_landing(func(on: Node, _v: Vector3) -> void: if on == now: now.push())
		var use := PawUse.add(now, Vector3(LEVER.x - 0.02, LEVER.y, LEVER.z), 0.12, now._words, func(_at: Vector3) -> void: now.push())
		use.low = -0.35
		use.rank = 1.7}]


func _ready() -> void:
	now = self
	set_physics_process(false)


func _exit_tree() -> void:
	if now == self: now = null


func _words() -> String:
	return "Push the lever" if left <= 0.0 and _rest <= 0.0 else ""


## Every paw and every head that bumps into it finds the lever.
func shove(_at: Vector3, impulse: Vector3) -> void:
	if impulse.length() > 0.2: push()


func push() -> void:
	if left > 0.0 or _rest > 0.0: return
	left = TIME
	_tick = 0.0
	_slices.visible = true
	_glow.visible = true
	_lamp.visible = true
	Sfx.impact(&"metal", &"metal", 2.2, to_global(LEVER), 0.16)
	Toys.sound(&"toaster_lever", &"drawer_shut", global_position, -6.0, 1.7)
	World.noise(global_position, 0.2, &"toaster", self)
	set_physics_process(true)


func _physics_process(dt: float) -> void:
	if left <= 0.0:
		_rest -= dt
		_help(World.cat as Cat, dt)
		if _rest <= 0.0: set_physics_process(false)
		return
	left -= dt
	var gone := 1.0 - maxf(left, 0.0) / TIME
	var down := smoothstep(0.0, 0.10, TIME - left)
	_lever.position.y = -0.052 * down
	_slices.position.y = -0.052 * down
	_glow.set_instance_shader_parameter(&"on", gone * (0.85 + 0.15 * sin(left * 50.0)))
	_lamp.light_energy = 0.16 * gone
	# it trembles before it goes off
	var shake := maxf(gone - 0.55, 0.0) * 0.0016
	(_lever.get_parent().get_node("Housing") as Node3D).position = Vector3(randf_range(-shake, shake), 0, randf_range(-shake, shake))
	_tick -= dt
	if _tick <= 0.0:
		_tick = lerpf(0.30, 0.055, gone)
		Toys.sound(&"toaster_tick", &"clock_tick", global_position, 10.0, 1.3 + gone * 0.8)
	if left <= 0.0: pop()


## Above the cupboards the stick is worth more: the cat gets just the speed that brings it onto what lies there in that direction. Else nobody would be quick enough.
func _help(cat: Cat, dt: float) -> void:
	if cat == null or cat.mode != Cat.Mode.FALL or cat.stunt.by != &"toaster" or cat.wish.length() < 0.2 or cat.stunt.spin.steers(): return
	var p := cat.global_position
	var way := cat.wish.normalized()
	var flat := cat.leap.flat_speed()
	for d: float in [0.0, 0.16, 0.30, 0.45, 0.60, 0.80, 1.0, 1.2, 1.4]:          # as far as OUT may carry the cat away from the cupboards
		var h := cat.ray(p + way * d + Vector3.UP * 0.32, p + way * d + Vector3.DOWN * 0.9)
		if h.is_empty() or h.normal.y < 0.8 or h.position.y < HIGH: continue
		var vy := cat.velocity.y
		var high: float = p.y - h.position.y
		var time := (vy + sqrt(vy * vy + 2.0 * CatArc.G * maxf(high, 0.0))) / CatArc.G
		var want := 0.9 if d == 0.0 else (minf((d + 0.12) / maxf(time, 0.05), 4.5) if high > 0.02 else 2.2)          # over it: slowly. Below its edge: to the wall, and the front paws catch it
		cat.leap.push((way * want - flat).limit_length(1.1))
		if vy < 1.0 and high > -0.34: cat.leap.push(Vector3.UP * CatArc.G * (0.5 if high > 0.12 else 1.3) * dt)          # and a moment more in the air
		return
	# still below them: the stick must not pull it under the cupboards, there it would only bump its head
	var out := -global_basis.z
	if cat.velocity.y > 0.0 and way.dot(out) < 0.0 and flat.dot(out) < OUT: cat.leap.push(out * (OUT - flat.dot(out)))


func pop() -> void:
	left = 0.0
	_rest = REST
	pops += 1
	_glow.visible = false
	_lamp.visible = false
	_lever.position.y = 0.0
	_slices.position.y = 0.0
	_slices.visible = false
	var top := to_global(Vector3(0, TOP, 0))
	Toys.sound(&"toaster_pop", &"spring", top, 8.0)
	Toys.sound(&"ding", &"bell", top, 0.0)
	World.noise(top, 0.6, &"toaster", self)
	var out := -global_basis.z
	for p in Props.near(top, 0.34):
		var at := to_local(p.center())
		if absf(at.x) > 0.17 or absf(at.z) > 0.11 or at.y < TOP or at.y > TOP + 0.30: continue
		p.touch(&"cat")
		p.linear_velocity = Vector3.UP * randf_range(4.6, 5.6) + out * randf_range(0.4, 1.0) + global_basis.x * at.x * 4.0
		p.angular_velocity = Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9))
	_throw_toast(out)
	var cat := World.cat as Cat
	if cat == null: return
	var here := to_local(cat.global_position)
	if absf(here.x) < 0.20 and absf(here.z) < 0.135 and here.y > TOP - 0.05 and here.y < TOP + 0.22 and cat.mode != Cat.Mode.CARRIED:
		cat.launch(Vector3.UP * UP + out * OUT, &"toaster")
		Toys.trick(&"toaster", "Toaster", 45, top)
		Bus.moment.emit(0.4, top)


func _throw_toast(out: Vector3) -> void:
	_toast.assign(_toast.filter(func(p: Variant) -> bool: return is_instance_valid(p) and not (p as Prop).is_broken))
	for i in 2:
		var side := i * 2.0 - 1.0
		var at := global_transform * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(side * 0.02, TOP + 0.05, side * 0.033))
		var p: Prop
		if _toast.size() >= MOST and not Toys.is_seen(_toast[0].global_position, 0.1) and not _toast[0].carried:
			p = _toast.pop_front()
			p.global_transform = at
			p.reset_physics_interpolation()
			p.start_again()
		elif _toast.size() >= MOST: continue
		else: p = Props.make(&"bread", at, {"title": "burnt toast", "burnt": true} if randf() < 0.18 else {"title": "toast"}, false)
		_toast.append(p)
		Props.follow_room(p)
		p.touch(&"cat")
		p.linear_velocity = Vector3.UP * randf_range(3.6, 5.0) + out * randf_range(0.3, 0.9) + global_basis.x * side * randf_range(0.2, 0.8)
		p.angular_velocity = Vector3(randf_range(-14, 14), randf_range(-4, 4), randf_range(-14, 14))
