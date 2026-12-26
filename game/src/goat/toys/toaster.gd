class_name Toaster
extends StaticBody3D
## The toaster. A paw on the lever, or a landing on top, and it ticks faster and faster for three seconds. Then everything that stands on it flies: toast, mugs, eggs, the cat.
## KitchenPlaces builds it with place() and puts it in front of the wall cupboards, so the way up is free.

const TIME := 3.0                ## seconds until it pops: enough to get on top
const REST := 4.0                ## and so long nothing happens after it
const UP := 6.6                  ## metres per second. That is 1.35 m higher, onto the wall cupboards
const OUT := 0.5                   ## away from the wall, or the cat hits the cupboard from below. With 0.95 a stick that comes 0.4 s late does not bring it back
const TOP := 0.166
const HEAT_LIGHT := 0.029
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
	# Only the narrow metal tongue enters the gate. The ribbed pad clears
	# the guide at both ends of its throw, even while the housing trembles.
	var paddle := Transform3D(Basis.IDENTITY, LEVER + Vector3(-0.0067, 0, 0))
	var nickel := KitchenParts.m(k, &"chrome")
	k.box(Vector3(0.014, 0.0038, 0.005), LEVER + Vector3(0.002, 0, 0), nickel, 0.0)
	k.box(Vector3(0.007, 0.001, 0.025), paddle * Kit.put(0, -0.003, 0), nickel, 0.0)
	var grip := KitchenParts.m(k, &"plastic", Color(0.062, 0.057, 0.052))
	k.extrude(Kit.round_rect(0.0086, 0.030, 0.0035, 3), 0.006, paddle * KitchenParts.FLAT, grip, 0.00085)
	for i in range(-2, 3):
		k.box(Vector3(0.0058, 0.00065, 0.0013), paddle * Kit.put(0, 0.00315, 0.0048 * i), grip, 0.0)
	k.build(t._lever, "Lever")
	t.add_child(t._slices)
	k = Kit.new()
	for z: float in [-0.033, 0.033]: _slice(k, Kit.put(0.0, 0.154, z, 0, 0, 2.0 * signf(z)))
	var slices := k.build(t._slices, "Slices")
	var baked := ShaderMaterial.new()
	baked.shader = preload("res://shaders/house/toast_crumb.gdshader")
	slices.material_override = baked
	k = Kit.new()
	var hot := Fixtures.glow_mat(Color(1.0, 0.285, 0.035)) as ShaderMaterial
	hot.set_shader_parameter(&"body", Color("3a180e"))
	hot.set_shader_parameter(&"power", 2.6)
	# One folded ribbon behind each set of guards. Both ends clear the
	# wire returns, with room for the housing to shake around the coils.
	for z: float in [-0.033, 0.033]:
		for side: float in [-1.0, 1.0]:
			k.sheet(48, 1, func(u: float, v: float) -> Vector3:
				var lift := 0.0044 * cos(PI * 48.0 * u)
				return Vector3(0.204 * (u - 0.5), lift + 0.0012 * (v - 0.5), 0.0005 * (v - 0.5) * side),
				Vector3(0, 0.150, z + 0.00925 * side), hot)
	t._glow = k.build(t, "Glow", Kit.HERE, false)
	t._glow.set_instance_shader_parameter(&"on", 1.0)
	t._glow.visible = false
	t._lamp.position = Vector3(0, 0.188, 0)
	t._lamp.light_color = Color(1.0, 0.38, 0.12)
	t._lamp.omni_range = 0.184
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
	# A shallow tin loaf. The shoulders curl under the crust and the high
	# point of each slice sits on a different side of the crown.
	var outline := [Vector2(-0.044, -0.034), Vector2(0.043, -0.034), Vector2(0.0465, -0.032),
		Vector2(0.0475, -0.028), Vector2(0.046, 0.005), Vector2(0.0464, 0.008), Vector2(0.050, 0.011),
		Vector2(0.0525, 0.016), Vector2(0.052, 0.021), Vector2(0.049, 0.025), Vector2(0.043, 0.028),
		Vector2(0.031, 0.0315), Vector2(0.016, 0.0335), Vector2(-0.003, 0.034), Vector2(-0.016, 0.033),
		Vector2(-0.026, 0.033), Vector2(-0.038, 0.030), Vector2(-0.047, 0.026), Vector2(-0.051, 0.022),
		Vector2(-0.0525, 0.0165), Vector2(-0.051, 0.012), Vector2(-0.046, 0.008), Vector2(-0.0455, 0.004),
		Vector2(-0.0475, -0.029), Vector2(-0.046, -0.0325)]
	var front := at.origin.z < 0.0
	var crumb := []
	for i in outline.size():
		var p: Vector2 = outline[i]
		if front: p.x = -p.x
		outline[i] = p
		crumb.append(p * Vector2(0.096 / 0.105, 0.060 / 0.068))
	var shift := k.shift
	k.shift = false
	var crust := Color(0.32, 0.134, 0.049) if front else Color(0.36, 0.168, 0.057)
	var toast := Color(0.72, 0.45, 0.21) if front else Color(0.78, 0.53, 0.26)
	k.extrude(outline, 0.014, at, KitchenParts.m(k, &"paper", crust), 0.0018)
	for s: float in [-1.0, 1.0]:
		k.extrude(crumb, 0.0007, at * Kit.put(0, 0.001, s * 0.0072), KitchenParts.m(k, &"paper", toast), 0.0002)
	k.shift = shift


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
	_lamp.light_energy = HEAT_LIGHT * gone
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
