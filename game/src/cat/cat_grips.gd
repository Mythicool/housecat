class_name CatGrips
extends RefCounted
## All that the teeth of the cat can hold (CatBite). A Grip knows where the bitten place is now, how easily it gives way, and what a pull does to the thing.

class Grip extends RefCounted:
	var body: Node3D
	var local := Vector3.ZERO    ## the bitten place in the space of the body
	var bite: CatBite
	var _old := Vector3.INF
	var _v := Vector3.ZERO

	func begin(b: CatBite) -> void:
		bite = b
		_old = Vector3.INF
	func end(_why: StringName) -> void: pass
	func tick(dt: float) -> void:                    ## in every tick, before the pull
		var p := at()
		if _old != Vector3.INF: _v = _v.lerp(((p - _old) / dt).limit_length(12.0), 0.6)
		_old = p
	func is_there() -> bool: return is_instance_valid(body) and body.is_inside_tree() and not body.is_queued_for_deletion()
	func at() -> Vector3: return body.global_transform * local
	func at_now() -> Vector3: return body.get_global_transform_interpolated() * local
	func v() -> Vector3: return _v                   ## its speed, metres per second
	func speed() -> Vector3: return v()              ## of the whole thing
	func give(_n: Vector3) -> float: return 0.0      ## metres per second that one newton second gives it in this direction. 0 = it does not move
	func pull(_j: Vector3, _dt: float) -> void: pass ## newton seconds
	func fly(_v: Vector3) -> void: pass              ## thrown away with this speed
	func far() -> float: return CatBite.TEAR
	func owns(o: Object) -> bool: return o == body
	func surf() -> StringName: return World.surface(body)
	func words() -> String: return "Thing"
	func is_heavy() -> bool: return true             ## it is pulled with the face to it
	func can_trail() -> bool: return false           ## and with the run key it comes along behind
	func can_fly() -> bool: return false
	func is_carried() -> bool: return false          ## the mouth lifts it, it does not lift the cat
	func goes_alone() -> bool: return false          ## it moves by itself and takes the cat along
	func is_soft() -> bool: return false             ## no rays, no hanging: paper, a sheet
	func minds_walls() -> bool: return not is_soft() ## a wall in between tears it off
	func slows() -> float: return 1.0


## A loose thing or any other rigid body.
class Loose extends Grip:
	var rigid: RigidBody3D
	var prop: Prop
	var _lift := -1.0            ## seconds since a person has lifted it with a cat on it

	func _init(b: RigidBody3D, p: Vector3) -> void:
		body = b
		rigid = b
		prop = b as Prop
		local = b.global_transform.affine_inverse() * p

	func begin(b: CatBite) -> void:
		super(b)
		if not _in_hand(): _wake()
		b.cat.add_collision_exception_with(rigid)
		b.cat.stunt.limp.add_collision_exception_with(rigid)

	func end(_why: StringName) -> void:
		if not is_instance_valid(rigid): return
		var id := rigid.get_instance_id()
		var cat := bite.cat
		cat.get_tree().create_timer(0.3).timeout.connect(func() -> void:
			var r := instance_from_id(id) as RigidBody3D
			if r and is_instance_valid(cat) and not (cat.bite.on and cat.bite.what == r):
				cat.remove_collision_exception_with(r)
				cat.stunt.limp.remove_collision_exception_with(r))
		if prop: Props.follow_room(prop)

	func _wake() -> void:
		if prop: prop.touch(&"cat")
		elif rigid is ToyBody:
			(rigid as ToyBody).wake()
			(rigid as ToyBody)._still = 0.0
		else:
			rigid.freeze = false
			rigid.sleeping = false

	func is_there() -> bool: return super() and not (prop and (prop.is_broken or prop.claimed_by != &"" or prop.carried and not _in_hand()))

	func _in_hand() -> bool: return prop != null and prop.carried and World.human != null and World.human.get("hands") != null and World.human.hands.side_of(prop) >= 0

	func tick(dt: float) -> void:
		super(dt)
		if _in_hand():
			if _lift < 0.0: _lift = 0.0
			_ride_up(dt)
			return
		_lift = -1.0
		_wake()
		rigid.angular_velocity *= exp(-3.0 * dt)
		if prop and Engine.get_physics_frames() % 20 == 0: Props.follow_room(prop)

	## They lift a sock with a cat on it, look at it, gasp, and both fly up.
	func _ride_up(dt: float) -> void:
		var cat := bite.cat
		if cat.mode != Cat.Mode.FLOP: return
		var human: Variant = World.human       # no type: the cat must not need all of Robin to be compiled
		if _lift == 0.0 and at().y - human.global_position.y < 0.42: return
		var before := _lift
		_lift += dt
		human._hold_up = maxf(human._hold_up, 0.3)
		human.look(cat.global_position)
		if before == 0.0: human.motion.face.mood = &"oh"
		if before < 0.75 and _lift >= 0.75: Sfx.play(&"gasp", human.motion.head_at(), 2.0)
		if _lift < 0.95: return
		var i: int = human.hands.side_of(prop)
		var away: Vector3 = cat.global_position - human.global_position
		away = Vector3(away.x, 0.0, away.z).normalized()
		var b := bite
		b.hangs = false
		b.let_go(&"thrown")
		b.sack = true
		human.hands.let_fall(i, Vector3(-away.x * 0.3, 3.9, -away.z * 0.3))
		prop.angular_velocity = Vector3(randf_range(-7, 7), randf_range(-3, 3), randf_range(-7, 7))
		prop.touch(&"cat")
		cat.launch(away * 2.3 + Vector3.UP * 5.4, &"robin")          # without bones, all paws in the air
		cat.stunt.limp.angular_velocity += Vector3.UP.cross(away) * 7.0
		human.fall.forced = &"windmill"
		human.slip(&"cat", -away * 1.5)
		human.fall.forced = &""
		World.noise(cat.global_position, 0.5, &"gasp", human)
		Bus.trick.emit(&"lift", "Room service", 40, cat.global_position)
		Bus.moment.emit(0.8, cat.global_position)
		if human.mind: human.mind.want(&"flinch", human.mind.STERN, {"what": cat, "pos": cat.global_position}, 2.0)

	func at_now() -> Vector3: return prop.global_transform * local if _in_hand() else super()

	func v() -> Vector3:
		if _in_hand() or rigid.freeze: return _v
		return rigid.linear_velocity + rigid.angular_velocity.cross(at() - rigid.global_position)

	func give(n: Vector3) -> float:
		if _in_hand() or rigid.freeze: return 0.0
		var r := at() - rigid.global_transform * rigid.center_of_mass
		return 1.0 / rigid.mass + n.dot((rigid.get_inverse_inertia_tensor() * r.cross(n)).cross(r))

	func pull(j: Vector3, _dt: float) -> void:
		if _in_hand(): return
		if prop: prop.touch(&"cat")
		rigid.apply_impulse(j, at() - rigid.global_position)

	func speed() -> Vector3: return Vector3.ZERO if _in_hand() else rigid.linear_velocity

	func fly(to: Vector3) -> void:
		if _in_hand(): return
		rigid.linear_velocity = to
		rigid.angular_velocity = rigid.angular_velocity.limit_length(9.0) + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4))
		if prop: prop.touch(&"cat")

	func owns(o: Object) -> bool: return o == rigid or rigid is ToyBody and o == (rigid as ToyBody).solids
	func surf() -> StringName: return prop.surf if prop else World.surface((rigid as ToyBody).solids if rigid is ToyBody else rigid)
	func words() -> String: return String(prop.kind).replace("_", " ").capitalize() if prop else (rigid as ToyBody).title.capitalize() if rigid is ToyBody else "Thing"
	func is_heavy() -> bool: return _in_hand() or rigid.mass > CatBite.HEAVY or prop != null and prop.look.box.get_longest_axis_size() > 0.30
	func can_trail() -> bool: return not _in_hand() and rigid.mass < 4.0
	func can_fly() -> bool: return not _in_hand() and rigid.mass < 4.5 and not rigid is ToyBody
	func is_carried() -> bool: return not _in_hand() and rigid.mass < 3.0
	func goes_alone() -> bool: return _in_hand()
	func slows() -> float: return 1.0 / (1.0 + rigid.mass * 0.32)


## A door, a drawer, a lid, the door of a room. Shut ones hold for a moment and then come with a jerk.
class Leafy extends Grip:
	var _push := 0.0

	func _init(b: Node3D, p: Vector3) -> void:
		body = b
		local = b.global_transform.affine_inverse() * p

	func _arm() -> Vector3: return at() - body.global_position

	## The way of the bitten place when it opens, times metres for each unit of the leaf.
	func _way() -> Vector3:
		if body is Leaf:
			var l := body as Leaf
			var axis := (l.global_basis * l._axis).normalized()
			return axis if l.slides else axis.cross(_arm())
		return (Vector3.UP * (body as Door)._side).cross(_arm())

	func _speed() -> float: return body.get("speed")
	func _shut() -> bool: return (body as Leaf).value <= 0.0 if body is Leaf else (body as Door).angle <= 0.001
	func _wide() -> bool: return (body as Leaf).value >= (body as Leaf).travel - 0.001 if body is Leaf else (body as Door).angle >= (body as Door).limit - 0.001

	func _inertia() -> float:
		if body is Leaf:
			var l := body as Leaf
			return l.mass if l.slides else maxf(l.mass * l._reach * l._reach / 3.0, 0.004)
		return 4.5

	func v() -> Vector3: return _way() * _speed()

	func give(n: Vector3) -> float:
		if body.get("locked"): return 0.0
		var a := n.dot(_way())
		if _shut() and a <= 0.0 or _wide() and a > 0.0: return 0.0
		return a * a / _inertia()

	func pull(j: Vector3, dt: float) -> void:
		var more := j.dot(_way())
		if _shut():
			if more <= 0.0: return
			_push += more / dt
			if _push < 260.0: return               # a third of a second with all paws
			_push = 0.0
			more = _inertia() * (1.5 if body is Leaf and (body as Leaf).slides else 3.2)
			World.noise(at(), 0.3, &"door", body)
			if bite.cat.camera: bite.cat.camera.kick(0.06)
		body.call(&"pull", more / _inertia())


## The robot vacuum. It does not feel a cat. In its dock it is pulled until it wakes up.
class Robot extends Grip:
	var _t := 0.0

	func _init(b: Node3D, p: Vector3) -> void:
		body = b
		var to := b.global_transform.affine_inverse() * p
		to.y = 0.0
		if to.length() < 0.02: to = Vector3.BACK
		local = to.normalized() * (RobotVac.RADIUS - 0.004) + Vector3.UP * 0.066

	## It would take the cat on its tail for a wall, and never leave the room.
	func _hide(yes: bool) -> void:
		var cat := bite.cat
		if yes:
			cat.collision_layer = 0
			cat.stunt.limp.collision_layer = 0
			return
		if cat.mode == Cat.Mode.FLOP: cat.stunt.limp.collision_layer = World.L_CAT
		else: cat.collision_layer = World.L_CAT

	func begin(b: CatBite) -> void:
		super(b)
		b.cat.stunt.limp.add_collision_exception_with(body)          # it would press a limp cat through the floor when it turns round

	func end(_why: StringName) -> void:
		_hide(false)
		if is_instance_valid(body): bite.cat.stunt.limp.remove_collision_exception_with(body)

	func tick(dt: float) -> void:
		super(dt)
		_hide(true)
		if bite.cat.mode == Cat.Mode.FLOP:               # instead it pushes the cat aside
			var l := bite.cat.stunt.limp
			var way := l.global_position - body.global_position
			way.y = 0.0
			var deep := RobotVac.RADIUS + 0.075 - way.length()
			if deep > 0.0 and way.length() > 0.001:
				var n := way.normalized()
				l.linear_velocity += n * maxf(minf(deep * 14.0, 1.5) - l.linear_velocity.dot(n), 0.0)
		var r := body as RobotVac
		if r.state != RobotVac.DOCK or bite.strain < 0.2 and bite.cat.mode != Cat.Mode.FLOP: return
		_t += dt
		if _t > 0.6:
			_t = -1000.0
			r.start(&"cat")

	func goes_alone() -> bool: return true
	func surf() -> StringName: return &"plastic"


class Drape extends Grip:                            ## a curtain. It comes along a little, and its rings go one by one
	var u := 0.0

	func _init(c: Curtain, p: Vector3) -> void:
		body = c
		local = c.global_transform.affine_inverse() * p
		local.x = clampf(local.x, -c.wide * 0.5, c.wide * 0.5)
		local.z = 0.0

	func is_there() -> bool: return super() and not (body as Curtain).is_down()
	func at() -> Vector3: return (body as Curtain).cloth_at(local)
	func at_now() -> Vector3: return at()
	func v() -> Vector3: return (body as Curtain).cloth_v(local)
	func give(n: Vector3) -> float:                  # it comes along for half a metre, then the rings hold it
		var off := at() - body.global_transform * local
		return 1.6 * clampf(1.0 - off.length() / 0.42, 0.0, 1.0) if off.dot(n) > 0.0 else 1.6
	func pull(j: Vector3, dt: float) -> void: (body as Curtain).pull(at(), j / dt, dt, local)
	func minds_walls() -> bool: return false
	func surf() -> StringName: return &"fabric"
	func far() -> float: return 0.7


class Branch extends Grip:                           ## the garland of the fir tree
	func _init(t: FirTree, p: Vector3) -> void:
		body = t
		local = t.crown.global_transform.affine_inverse() * p

	func is_there() -> bool: return super() and (body as FirTree).state == FirTree.STAND
	func at() -> Vector3: return (body as FirTree).crown.global_transform * local
	func at_now() -> Vector3: return at()
	func pull(_j: Vector3, _dt: float) -> void: pass
	func tick(dt: float) -> void:
		super(dt)
		var cat := bite.cat
		var to := bite.mouth_at() - at()
		var hard := bite.strain
		if cat.mode == Cat.Mode.FLOP:
			to = cat.global_position - (body as FirTree).global_position
			hard = 1.0
		hard *= lerpf(0.25, 1.0, smoothstep(0.0, 2.2, bite.held))              # first it only sways
		(body as FirTree).pull(at(), Vector3(to.x, 0.0, to.z).normalized() * hard * CatBite.TUG, dt)
	func surf() -> StringName: return &"plant"
	func minds_walls() -> bool: return false


class Tissue extends Grip:                            ## the end of the toilet paper. It weighs nothing, and there are 18 metres of it
	var trail: PaperTrail

	func _init(r: PaperRoll) -> void: body = r
	func begin(b: CatBite) -> void:
		super(b)
		var r := body as PaperRoll
		trail = PaperTrail.begin(r.global_transform * Vector3(0.0, 0.0, 0.075 + r.radius()), at())
		Sfx.play(&"paper", at())
	func at() -> Vector3: return bite.mouth_at() if bite else body.global_transform * Vector3(0.0, -0.45, 0.13)
	func at_now() -> Vector3:
		var m := bite.cat.get_node_or_null(^"Motion") as CatMotion
		return m.mouth().origin if m else at()
	func tick(_dt: float) -> void:
		var r := body as PaperRoll
		if not is_instance_valid(trail):
			bite.let_go(&"gone")
			return
		r.run_off(trail.follow(at_now()))
		if r.left <= 0.0: bite.let_go(&"gone")
	func end(_why: StringName) -> void: if is_instance_valid(trail): trail.drop()
	func give(_n: Vector3) -> float: return 20.0
	func is_heavy() -> bool: return false
	func is_soft() -> bool: return true
	func surf() -> StringName: return &"paper"


## Robin's sock, or the hem of the trousers when the sock is gone.
class Sock extends Grip:
	const SAY := ["My SOCK!", "That is my sock!", "Let go of my sock!", "Not the sock!"]
	var side := 0
	var _t := 0.0

	func _init(human: Node3D, i: int) -> void:
		body = human
		side = i

	static func place(human: Variant, i: int) -> Vector3: return human.motion._x * (human.motion.feet.place[i] + Vector3(0.0, 0.01, 0.035))
	static func can(human: Variant) -> bool: return human != null and human.get(&"motion") != null and human.motion.posture == &"stand" and not human.motion.face.asleep

	func begin(b: CatBite) -> void:
		super(b)
		var h: Variant = body
		h.look(b.cat)
		h.motion.face.mood = &"oh"
		if not has_sock(h, side): h.say("My TROUSERS!", &"surprised")
		else: h.say(SAY.pick_random(), &"surprised")
		if h.speed < 0.2: h.play(&"claws")

	func end(_why: StringName) -> void:
		var h: Variant = body
		if not is_instance_valid(body): return
		if h.playing() == &"claws": h.stop_play()
		h.motion.face.mood = &"rest"
		h.look(null)

	func is_there() -> bool: return super() and can(body)
	func at() -> Vector3: return place(body, side)
	func at_now() -> Vector3: return at()
	func goes_alone() -> bool: return true
	func surf() -> StringName: return &"fabric"
	func minds_walls() -> bool: return false

	func tick(dt: float) -> void:
		super(dt)
		var h: Variant = body
		if h.speed > 0.25: _t += dt * (1.0 if bite.strain > 0.25 else 0.3)
		elif bite.strain > 0.5 and bite.cat.wish != Vector3.ZERO: _t += dt
		if h.speed > 0.25 and _t > 1.4:
			_t = 1.1                                 # not possible here? Then a moment later
			var way: Vector3 = (bite.cat.global_position - h.global_position).normalized() * 2.0
			if h.slip(&"cat", way): bite.let_go(&"thrown")
		elif h.speed <= 0.25 and _t > 1.1:
			if has_sock(h, side): _off()
			else:
				_t = 0.0
				if h.slip(&"cat", Vector3.ZERO): bite.let_go(&"thrown")

	## Off it comes. Robin dances on one leg, and then they want it back.
	func _off() -> void:
		var h: Variant = body
		var b := bite
		var p := Props.make(&"sock", Transform3D(Basis(Vector3.UP, b.cat.yaw), at()), {"title": "sock of Robin", "color": Color(0.80, 0.74, 0.62)}, false)
		strip(h, side, true)
		b.seize(Loose.new(p, p.center()))
		p.touch(&"cat")
		Sfx.play(&"tear_cloth", at(), -8.0, 1.6)
		h.fall.forced = &"windmill"
		h.slip(&"cat", (b.cat.global_position - h.global_position).normalized() * 1.5)
		h.fall.forced = &""
		Bus.trick.emit(&"sock", "Sock thief", 50, at())
		Bus.moment.emit(0.6, at())
		var cat := b.cat
		cat.get_tree().create_timer(1.6, false, true).timeout.connect(func() -> void:
			if is_instance_valid(h) and is_instance_valid(p) and h.mind and (cat.holding == p or cat.bite.what == p): h.mind.want(&"chase", h.mind.STERN, p, 6.0))

	static func has_sock(h: Variant, i: int) -> bool: return not h.get_meta(&"bare_%d" % i, false)

	## The foot is bare until the next morning.
	static func strip(h: Variant, i: int, off: bool) -> void:
		h.set_meta(&"bare_%d" % i, off)
		var m := h.body.clothes.material_override as ShaderMaterial
		m.set_shader_parameter(&"bare", Vector2(float(h.get_meta(&"bare_0", false)), float(h.get_meta(&"bare_1", false))))


# =====================================================================  the search

## Robin has a drawer full of them.
static func new_socks() -> void:
	var h: Variant = World.human
	if h == null or h.get(&"body") == null: return
	for i in 2: if not Sock.has_sock(h, i): Sock.strip(h, i, false)


## The nearest point of a box, cylinder or other shape of a body.
static func near_point(body: Node3D, from: Vector3) -> Vector3:
	var best := Vector3.INF
	for c in body.get_children():
		if not c is CollisionShape3D or (c as CollisionShape3D).disabled or (c as CollisionShape3D).shape == null: continue
		var s := (c as CollisionShape3D).shape
		var half := Vector3.ONE * 0.05
		if s is BoxShape3D: half = (s as BoxShape3D).size * 0.5
		elif s is SphereShape3D: half = Vector3.ONE * (s as SphereShape3D).radius * 0.8
		elif s is CylinderShape3D: half = Vector3((s as CylinderShape3D).radius * 0.8, (s as CylinderShape3D).height * 0.5, (s as CylinderShape3D).radius * 0.8)
		elif s is CapsuleShape3D: half = Vector3((s as CapsuleShape3D).radius * 0.8, (s as CapsuleShape3D).height * 0.5, (s as CapsuleShape3D).radius * 0.8)
		var x := (c as Node3D).global_transform
		var p := x * (x.affine_inverse() * from).clamp(-half, half)
		if best == Vector3.INF or p.distance_squared_to(from) < best.distance_squared_to(from): best = p
	return best


static func around(bite: CatBite, nose: Vector3, reach: float) -> Array:
	var cat := bite.cat
	var list := []
	var q := PhysicsShapeQueryParameters3D.new()
	var s := SphereShape3D.new()
	s.radius = reach
	q.shape = s
	q.transform.origin = nose
	q.collide_with_areas = true
	q.collision_mask = World.L_PROPS | World.L_FURNITURE | World.L_INTERACT
	var ground := cat.mode == Cat.Mode.GROUND
	var ahead := cat.ahead()
	var seen := {}
	for h: Dictionary in cat.space.intersect_shape(q, 32):
		var o := h.collider as Node3D
		if o == null or seen.has(o): continue
		seen[o] = true
		var g: Grip = null
		var p := Vector3.INF
		var worse := 0.0
		if o is Prop:
			var prop := o as Prop
			if prop.is_broken or prop.carried: continue
			if ground and prop.can_carry: continue          # a tap takes it
			var b := prop.look.box
			p = prop.global_transform * (prop.global_transform.affine_inverse() * nose).clamp(b.position * 0.96 + b.get_center() * 0.04, b.end * 0.96 + b.get_center() * 0.04)
			g = Loose.new(prop, p)
		elif o is ToyBody or o is ToyBody.Solids:
			var toy: ToyBody = o if o is ToyBody else (o as ToyBody.Solids).toy
			if seen.has(toy) and o != toy or toy.get("rider") != null: continue
			seen[toy] = true
			p = near_point(toy.solids, nose)
			g = Loose.new(toy, p)
			worse = 0.04
		elif o is RobotVac:
			g = Robot.new(o, nose)
			p = g.at()
		elif o is Leaf or o is Door:
			if o.get("locked"): continue
			p = near_point(o, nose)
			g = Leafy.new(o, p)
			worse = 0.08
		elif o is Area3D and o.get_parent() is Curtain:
			p = near_point(o, nose)
			g = Drape.new(o.get_parent() as Curtain, p)
			worse = 0.05
		elif FirTree.now and o == FirTree.now.crown:
			p = nose + ((FirTree.now.global_position + Vector3.UP * (nose.y + 0.1)) - nose).normalized() * 0.12
			g = Branch.new(FirTree.now, p)
			worse = 0.10
		elif o is RigidBody3D:
			p = near_point(o, nose)
			g = Loose.new(o as RigidBody3D, p)
		if g == null or p == Vector3.INF: continue
		var to := p - cat.global_position
		if ground and Vector3(to.x, 0.0, to.z).dot(ahead) < 0.06: continue
		var from := cat.global_position + Vector3.UP * 0.13 if ground else nose
		var hit := cat.ray(from, from.lerp(p, 0.96), World.SOLID)
		if not hit.is_empty() and not g.owns(hit.collider): continue
		list.append([g, p.distance_to(nose) + worse])
	# what Robin holds has no body, and Robin's own things have no shape
	if PaperRoll.now and PaperRoll.now.left > 0.0 and ground:
		var far := PaperRoll.now._tab.global_position.distance_to(nose + Vector3.UP * 0.1)
		if far < reach + 0.05: list.append([Tissue.new(PaperRoll.now), maxf(far - 0.15, 0.0)])
	var human: Variant = World.human
	if Sock.can(human):
		for i in 2:
			var p := Sock.place(human, i)
			var far := p.distance_to(nose)
			if far < reach and (not ground or (p - cat.global_position).dot(ahead) > 0.0): list.append([Sock.new(human, i), far - 0.06])
	if human and human.get(&"hands"):
		for i in 2:
			if not is_instance_valid(human.hands.held[i]): continue          # gone in this very tick: casting it ends the search, and the teeth hold nothing
			var p: Prop = human.hands.held[i] as Prop
			if p == null or p.is_broken: continue
			var near := p.global_transform * (p.global_transform.affine_inverse() * nose).clamp(p.look.box.position, p.look.box.end)
			if near.distance_to(nose) < reach: list.append([Loose.new(p, near), near.distance_to(nose) - 0.05])
	return list
