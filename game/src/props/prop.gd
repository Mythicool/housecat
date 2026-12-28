class_name Prop
extends RigidBody3D
## A loose thing. It sleeps until something touches it. It knows who moved it last, tells when it falls, and breaks when it hits something hard fast enough.
## Make one with Props.make(kind, at, options). Move it with shove(), never by hand, or nobody knows who did it.

signal carried_changed           ## A claim or a hand can move a sleeping thing without waking it.

var kind: StringName
var options := {}
var title := ""
var surf: StringName = &"wood"
var worth := 2
var breaks_at := 0.0             ## metres per second on a hard floor, 0 = never
var holds := ""                  ## what is inside, "" when it is empty
var can_carry := false
var is_toy := false
var home := Transform3D.IDENTITY ## where it belongs. The human puts it back there
var room: StringName = &""
var look: PropLooks.Look
var who: StringName = &""        ## who moved it last: cat, human, or nothing
var who_time := -100.0           ## seconds of the game clock
var slow_push := false           ## the cat pushed it slowly and with intent
var carried := false:            ## in the mouth of the cat, in a hand, or claimed by somebody else: nobody takes it, pushes it on purpose or puts it away
	set(value):
		if carried == value: return
		carried = value
		carried_changed.emit()
var claimed_by: StringName = &"" ## see claim
var is_broken := false
var worst_hit := 0.0             ## hardest hit so far, for the tests

var _v := Vector3.ZERO           ## speed before the last step, a hit is judged by it
var _w := Vector3.ZERO
var _air := 0.0
var _top := 0.0
var _quiet := 0.0
var _sails := false
var _opens := false
var _area := 0.0
var _fill: MeshInstance3D
var _throws: Array[MeshInstance3D] = []       ## the meshes that throw its shadow
var _throws_now := true
var _stirs := 0                  ## picture layer of its shadow while it moves, 0 = that of its looks. See StirLamps
var _twins := {}                 ## a mesh that throws its shadow itself -> the shadow that stands in for it while it moves
var _before := {}                ## what claim has found, unclaim gives it back


func setup(of_kind: StringName, o: Dictionary) -> void:
	kind = of_kind
	options = o
	var row := PropKinds.of(kind)
	look = PropLooks.of(kind, o)
	var size := look.box.size
	mass = maxf(row[0] if row[0] > 0.0 else -row[0] * size.x * size.y * size.z, 0.0015)
	surf = StringName(row[1])
	breaks_at = row[3]
	worth = int(o.get("worth", row[4]))
	title = o.get("title", String(kind).replace("_", " "))
	holds = str(o.get("holds", {&"plant_pot": "soil", &"milk_carton": "milk", &"cereal_box": "corn flakes", &"egg": "egg", &"snow_globe": "glitter", &"perfume": "perfume"}.get(kind, "")))
	can_carry = PropKinds.has_flag(kind, "c")
	is_toy = PropKinds.has_flag(kind, "t")
	_sails = PropKinds.has_flag(kind, "s")
	_opens = PropKinds.has_flag(kind, "o") and holds != ""
	_area = size.x * size.z
	var skin := PhysicsMaterial.new()
	skin.friction = row[5]
	skin.bounce = row[6]
	physics_material_override = skin
	collision_layer = World.L_PROPS
	collision_mask = World.L_WORLD | World.L_FURNITURE | World.L_PROPS | World.L_CAT | World.L_HUMAN | World.L_PAW | World.L_DEBRIS
	contact_monitor = true
	max_contacts_reported = 4
	continuous_cd = true                         # at 15 m/s a mug moves 25 cm in one tick, that is through a wall
	angular_damp = 0.4 if row[2] in ["ball", "roll"] else 0.1
	linear_damp = 0.05
	set_meta("surf", surf)
	for s: Array in look.shapes:
		var c := CollisionShape3D.new()
		c.shape = s[0]
		c.transform = s[1]
		add_child(c)
	_mesh(look.mesh, look.shade)
	if look.fill: _fill = _mesh(look.fill, look.fill_shade)


func _mesh(m: Mesh, shade: Mesh = null) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = m
	i.scale = look.fit
	i.visibility_range_end = look.sight
	add_child(i)
	if look.box.get_longest_axis_size() < 0.05:
		i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return i
	if shade:
		i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var s := MeshInstance3D.new()
		s.mesh = shade
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		s.visibility_range_end = minf(look.sight, 8.0)
		i.add_child(s)                           # it hangs on the looks, so it has their size and disappears with them
		_throws.append(s)
	else: _throws.append(i)
	return i


## It lies still, and does not hang on a paw, in a mouth or in a hand.
func rests() -> bool:
	return (sleeping or freeze) and not carried and not is_broken


## Its own shadow on or off: while it rests, RestingShadows throws it together with those of its neighbours.
func throw_shadow(yes: bool) -> void:
	if yes == _throws_now: return
	_throws_now = yes
	_cast()


## Its shadow goes to a picture layer of its own, its looks stay where they are. 0: back to them. Only StirLamps calls this.
func stir(layer: int) -> void:
	if layer == _stirs: return
	_stirs = layer
	_cast()


func _cast() -> void:
	for m in _throws:
		if m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			m.visible = _throws_now
			RoomShadows.to_layer(m, _stirs if _stirs else (m.get_parent() as MeshInstance3D).layers)
			continue
		var twin: MeshInstance3D = _twins.get(m)
		if _stirs and _throws_now and twin == null:
			twin = MeshInstance3D.new()
			twin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			twin.visibility_range_end = m.visibility_range_end
			m.add_child(twin)
			_twins[m] = twin
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if _throws_now and not _stirs else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if twin == null: continue
		twin.mesh = m.mesh                       # somebody may have given it other looks
		if _stirs: RoomShadows.to_layer(twin, _stirs)
		twin.visible = _throws_now and _stirs != 0


func _exit_tree() -> void:
	if not is_queued_for_deletion(): return
	Props.all.erase(self)
	Props.leave_room(self)


## It is somewhere else now. The way there was no fall and no hit.
func start_again() -> void:
	_air = 0.0
	_top = global_position.y
	_v = Vector3.ZERO
	_w = Vector3.ZERO
	who = &""


## Its shards take its place. The meshes go, not the node: a room that comes into view again shows its nodes.
func vanish() -> void:
	visible = false
	for c in get_children():
		if c is MeshInstance3D: (c as MeshInstance3D).visible = false


## Somebody moves it. by: cat or human. The impulse is in newton seconds at a point in the world.
func shove(at: Vector3, impulse: Vector3, by: StringName = &"cat") -> void:
	touch(by)
	apply_impulse(impulse, at - global_position)


func touch(by: StringName, slowly := false) -> void:
	who = by
	who_time = Props.now()
	slow_push = slowly
	var was_asleep := sleeping
	if freeze and not carried: freeze = false
	sleeping = false
	# A manual wake sends no signal. A loose mug would keep the resting shadow layer until the next sweep.
	if was_asleep: sleeping_state_changed.emit()


## It belongs to somebody for a while: mouth, static, catnip, tablecloth ... From now on that one may change layers, freeze, gravity and damping as it likes, and nobody else can take it
## (carried is true: mouth, paw, Robin and the robot leave it alone). False: it is broken, in a hand, or belongs to somebody else.
func claim(by: StringName) -> bool:
	if claimed_by == by: return true
	if claimed_by != &"" or carried or is_broken or is_queued_for_deletion(): return false
	claimed_by = by
	_before = {"collision_layer": collision_layer, "collision_mask": collision_mask, "freeze_mode": freeze_mode, "freeze": freeze, "gravity_scale": gravity_scale, "linear_damp": linear_damp,
		"angular_damp": angular_damp, "physics_interpolation_mode": physics_interpolation_mode, "at": global_transform}
	carried = true
	return true


## Gives it back to the house as it was found, in the room where it is now. A thing that was moved is not frozen any more, so it falls. Call touch(&"cat") afterwards when the cat is the reason.
func unclaim(by: StringName) -> void:
	if claimed_by != by or by == &"": return
	claimed_by = &""
	carried = false
	var was := _before
	_before = {}
	var at: Transform3D = was.at
	was.erase("at")
	if at.origin.distance_to(global_position) > 0.01 or at.basis.y.dot(global_basis.y) < 0.999: was.freeze = false
	if is_broken: return
	for k: String in was: set(k, was[k])
	Props.follow_room(self)
	reset_physics_interpolation()
	if not freeze: sleeping = false


func by_cat() -> bool:
	return who == &"cat" and Props.now() - who_time < 7.0


func center() -> Vector3:
	return global_transform * look.box.get_center()


## Empties it, the looks of the contents disappear.
func empty() -> void:
	holds = ""
	_opens = false
	if _fill: _fill.visible = false


func _integrate_forces(s: PhysicsDirectBodyState3D) -> void:
	var n := s.get_contact_count()
	var best := 0.0
	var which := -1
	var stands := false              # something carries it. A wall that it scrapes along does not end a fall
	for i in n:
		var at := s.get_contact_local_position(i)
		var normal := s.get_contact_local_normal(i)
		stands = stands or normal.y > 0.4
		var hit := -(_v + _w.cross(at - s.transform.origin) - s.get_contact_collider_velocity_at_position(i)).dot(normal)
		if hit > best:
			best = hit
			which = i
		var other := s.get_contact_collider_object(i) as Prop
		if other and other.freeze and not other.carried and s.linear_velocity.length_squared() > 0.01: other.set_deferred(&"freeze", false)
		if other and other.who == &"cat" and other.who_time > who_time and other.by_cat() and other.linear_velocity.length_squared() > 0.0025:      # one thing pushes the next one
			who = &"cat"
			who_time = other.who_time
			slow_push = other.slow_push
	_quiet -= s.step
	if not stands:
		_air += s.step
		_top = maxf(_top, s.transform.origin.y)
		if _sails and n == 0: _sail(s)
	var fell := _top - s.transform.origin.y if stands and _air > 0.1 else 0.0
	if best > 0.28 and (_quiet <= 0.0 or best > 1.2 or fell > 0.14):
		_quiet = 0.07
		worst_hit = maxf(worst_hit, best)
		Props.hits.append([self, s.get_contact_collider_object(which), best, s.get_contact_local_position(which), s.get_contact_local_normal(which), fell])
	if stands:
		_air = 0.0
		_top = s.transform.origin.y
	if _opens and s.transform.basis.y.y < 0.35 and Props.now() > 1.0:
		_opens = false
		Props.tipped.append(self)
	_v = s.linear_velocity
	_w = s.angular_velocity


## Air under a sheet of paper: it glides to one side, tips over and glides back.
func _sail(s: PhysicsDirectBodyState3D) -> void:
	var up := s.transform.basis.y
	var through := s.linear_velocity.dot(up)
	var push := clampf(0.75 * _area * through * absf(through) / mass * s.step, -absf(through) * 0.6, absf(through) * 0.6)
	s.linear_velocity -= up * push
	var side := s.linear_velocity - up * s.linear_velocity.dot(up)
	s.angular_velocity += up.cross(side) * 1.6 * s.step - s.angular_velocity * minf(2.2 * s.step, 1.0)
