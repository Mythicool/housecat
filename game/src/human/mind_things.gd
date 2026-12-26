class_name MindThings
extends Node3D
## Small things that Robin has in the hand for a scene (they come out of a pocket): cloth, phone, toothbrush, scoop, book, wand. And the point on the floor that a cloth rubs, the flash of the phone,
## Robin's mug, and an invisible barrier that keeps the cat inside while the front door stands open.

const LOOKS := {&"cloth": [&"hand_towel", {"size": Vector3(0.13, 0.014, 0.17), "color": Color(0.80, 0.62, 0.30)}], &"phone": [&"phone", {}], &"toothbrush": [&"toothbrush", {}],
	&"toast": [&"bread", {}], &"lens_cloth": [&"hand_towel", {"size": Vector3(0.062, 0.010, 0.080), "color": Color(0.83, 0.86, 0.90)}],
	&"scoop": [&"mug", {"color": Color(0.82, 0.83, 0.80), "size": 0.075}], &"book": [&"book", {"size": Vector3(0.130, 0.024, 0.195), "color": Color(0.20, 0.34, 0.30)}]}
const STICK := 0.46              ## metres of the wand before the hand
const STRING := 0.52

var human: Human
var rubber := Node3D.new()       ## the hand with the cloth follows it
var feather: Lure                ## the end of the wand, null when there is no wand
var mug: Prop

var _hand: Array = [null, null]  ## what each hand shows: MeshInstance3D or the wand
var _box: Array[AABB] = [AABB(), AABB()]
var _name: Array[StringName] = [&"", &""]
var _rub := Vector3.INF
var _t := 0.0
var _flash := OmniLight3D.new()
var _wall: StaticBody3D
var _string: MeshInstance3D


## The end of the wand. The paw of the cat can hit it.
class Lure extends AnimatableBody3D:
	var v := Vector3.ZERO
	var hits := 0
	var last_hit := -100.0

	func shove(_at: Vector3, impulse: Vector3) -> void:
		v += impulse.limit_length(0.4) * 5.0
		hits += 1
		last_hit = Props.now()


func _init(of: Human) -> void:
	human = of
	name = "Things"
	top_level = true
	process_priority = -3                        # after the motion
	rubber.name = "Rubber"
	add_child(rubber)
	_flash.visible = false
	_flash.light_energy = 5.0
	_flash.omni_range = 5.0
	_flash.shadow_enabled = false
	add_child(_flash)


## what: a name of LOOKS, &"wand", or &"" = nothing any more. side: 0 left, 1 right.
func give(what: StringName, side: int) -> void:
	if _name[side] == what: return
	_name[side] = what
	_rub = Vector3.INF
	if _hand[side]:
		_hand[side].queue_free()
		_hand[side] = null
		if feather and side == 1:
			if World.cat and is_same(World.cat.attention, feather): World.cat.attention = null
			feather.queue_free()
			_string.queue_free()
			feather = null
	if what == &"": return
	if what == &"wand":
		_make_wand(side)
		return
	var look := PropLooks.of(LOOKS[what][0], LOOKS[what][1])
	var m := MeshInstance3D.new()
	m.mesh = look.mesh
	m.scale = look.fit
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	_hand[side] = m
	_box[side] = look.box


func holds(side: int) -> StringName: return _name[side]


func clear() -> void:
	for i in 2: give(&"", i)


func rub(point: Vector3) -> void:
	_rub = point
	rubber.global_position = point + Vector3.UP * 0.03


func flash() -> void:
	_flash.global_position = human.motion.hand_at(1) - human.global_basis.z * 0.1
	_flash.visible = true
	get_tree().create_timer(0.09).timeout.connect(func() -> void: _flash.visible = false)


var _old_mugs: Array = []


## Robin's own mug, full of coffee. When it is broken there is another one the next morning.
func take_mug() -> void:
	if World.props == null: return
	if is_instance_valid(mug): _old_mugs.append(mug)
	for k in range(_old_mugs.size() - 1, -1, -1):              # those of the last days go as soon as nobody looks
		var old: Variant = _old_mugs[k]
		if is_instance_valid(old) and not old.is_broken and (old.carried or not human.mind.unseen(old.global_position)): continue
		_old_mugs.remove_at(k)
		if not is_instance_valid(old) or old.is_broken: continue
		Props.all.erase(old)
		old.queue_free()
	mug = Props.make(&"mug", human.motion.palm(1), {"color": Color(0.24, 0.36, 0.46), "holds": "coffee", "title": "Robin's mug", "worth": 18})
	mug.home = Transform3D(Basis.IDENTITY, Vector3(-3.20, 0.92, -4.62))
	human.hands.grab(1, mug)
	human.hands.take_up(1)


func block_door(on: bool) -> void:
	if on and _wall == null:
		_wall = StaticBody3D.new()
		_wall.collision_layer = World.L_FURNITURE
		_wall.collision_mask = 0
		var c := CollisionShape3D.new()
		c.shape = BoxShape3D.new()
		(c.shape as BoxShape3D).size = Vector3(1.2, 2.2, 0.06)
		_wall.add_child(c)
		add_child(_wall)
		_wall.global_position = Vector3(1.4, 1.1, 5.10)
	elif not on and _wall:
		_wall.queue_free()
		_wall = null


func _make_wand(side: int) -> void:
	var k := Kit.new()
	k.rod(Vector3(0, 0, 0.08), Vector3(0, 0, -STICK), 0.0035, Mats.of("birch"))
	_hand[side] = k.build(self, "Wand")
	_string = MeshInstance3D.new()
	var line := CylinderMesh.new()
	line.top_radius = 0.0008
	line.bottom_radius = 0.0008
	line.height = 1.0
	line.radial_segments = 4
	line.rings = 0
	line.material = Mats.of("cotton", Color(0.25, 0.22, 0.20))
	_string.mesh = line
	_string.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_string)
	feather = Lure.new()
	feather.sync_to_physics = false
	feather.collision_layer = World.L_INTERACT
	feather.collision_mask = 0
	feather.set_meta("surf", &"fabric")
	var c := CollisionShape3D.new()
	c.shape = SphereShape3D.new()
	(c.shape as SphereShape3D).radius = 0.055
	feather.add_child(c)
	for i in 3:
		var look := PropLooks.of(&"feather", {"color": [Color(0.75, 0.16, 0.12), Color(0.92, 0.70, 0.18), Color(0.20, 0.42, 0.55)][i]})
		var m := MeshInstance3D.new()
		m.mesh = look.mesh
		m.basis = Basis(Vector3.UP, TAU * i / 3.0) * Basis(Vector3.RIGHT, -1.0) * Basis.from_scale(look.fit * 1.3)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		feather.add_child(m)
	add_child(feather)
	feather.global_position = human.motion.hand_at(side) - human.global_basis.z * STICK + Vector3.DOWN * STRING


func _process(dt: float) -> void:
	_t += dt
	if _rub != Vector3.INF: rubber.global_position = _rub + Vector3(0.11 * sin(_t * 5.2), 0.028, 0.055 * sin(_t * 2.6 + 0.7)).rotated(Vector3.UP, human.yaw)
	elif feather: rubber.global_position = human.global_transform * Vector3(0.26 + 0.14 * sin(_t * 1.7), 0.98 + 0.13 * sin(_t * 2.3), -0.42)
	for i in 2:
		if _hand[i] == null: continue
		var palm := human.motion.palm(i)
		if _name[i] == &"wand": _wave(palm, dt)
		else: (_hand[i] as Node3D).global_transform = _in_palm(i, palm)


## Flat in the palm, the long side along the fingers. A cup stands upright.
func _in_palm(i: int, palm: Transform3D) -> Transform3D:
	var box := _box[i]
	var out := -palm.basis.x * HumanMotionRig.SIDE[i]
	var fit: Vector3 = (_hand[i] as Node3D).scale
	if _name[i] == &"scoop":
		var flat := Vector3(out.x, 0.0, out.z).normalized()
		return Transform3D(Basis(palm.basis.y.normalized().lerp(Vector3.UP, 0.7).normalized().cross(flat).normalized(), Vector3.UP, flat).orthonormalized().scaled_local(fit), palm.origin + flat * 0.03 - Vector3.UP * 0.03)
	var long := box.size.max_axis_index()
	var thin := box.size.min_axis_index()
	var ax := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	ax[long] = -palm.basis.y if _name[i] != &"toothbrush" else -palm.basis.z
	ax[thin] = out
	var third := 3 - long - thin
	ax[third] = (ax[(third + 1) % 3] as Vector3).cross(ax[(third + 2) % 3])
	var turn := Basis(ax[0], ax[1], ax[2]).orthonormalized()
	return Transform3D(turn.scaled_local(fit), palm.origin + out * (box.size[thin] * 0.5 - 0.008) - palm.basis.y * 0.02 - turn * box.get_center())


## The stick points ahead and up from the hand, the feathers swing on the string.
func _wave(palm: Transform3D, dt: float) -> void:
	var ahead := (-human.global_basis.z * 0.9 + Vector3.UP * 0.18 + human.global_basis.x * 0.25 * sin(_t * 2.1)).normalized()
	var stick := Transform3D(Basis.looking_at(ahead), palm.origin)
	(_hand[1] as Node3D).global_transform = stick
	var tip := stick * Vector3(0.0, 0.0, -STICK)
	var h := minf(dt, 0.033)
	var p := feather.global_position
	feather.v += Vector3.DOWN * 7.0 * h
	feather.v *= 1.0 - 1.3 * h
	p += feather.v * h
	var rope := p - tip
	if rope.length() > STRING:                   # the string is tight
		var n := rope.normalized()
		p = tip + n * STRING
		feather.v -= n * maxf(feather.v.dot(n), 0.0)
	p.y = maxf(p.y, 0.03)
	if p.distance_to(tip) > 3.0: p = tip + Vector3.DOWN * STRING
	feather.global_position = p
	var line := p - tip
	var y := line.normalized()
	var x := y.cross(Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.BACK).normalized()
	_string.global_transform = Transform3D(Basis(x, y * maxf(line.length(), 0.01), x.cross(y)), tip + line * 0.5)
