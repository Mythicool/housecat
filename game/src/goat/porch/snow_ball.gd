class_name SnowBall
extends RigidBody3D
## A limp cat that rolls over snow takes the snow along. The ball grows from 0.25 to 0.75 m, with four paws, a tail and a head outside, and the eyes go round. It rolls through the open door, over the living room and
## the kitchen, takes along what is small, and goes through Robin's legs. The stick steers it a little. A wall ends it, or the jump key: a cloud of snow, and in the middle a cat that washes itself as if nothing had happened.
## The heap on the porch stands in one line with the door.
##   Porch.now.ball   on, r (radius), gone (metres), rider, start(cat), burst(why), end(why)

const SMALL := 0.125             ## radius at the beginning
const BIG := 0.375
const GROW := 0.088              ## metres of radius for each metre over snow
const LOSE := 0.010              ## and what a floor takes away again
const STICKS := 0.28             ## metres that a limp cat slides over snow until it is a ball
const PUSH := 6.5                ## metres per second², the stick on snow
const PUSH_IN := 3.4             ## and indoors
const FAST := 7.0
const BENDS := 13.0              ## metres per second², how hard its way is bent towards the open door
const LANE := -3.60              ## here the way is free from the door to the far end of the kitchen, for a ball of 64 cm (measured on 25 December)
const HARD := 2.7                ## a wall at this speed ends it
const CLINGS := 9                ## things that stay on it
const PAWS := [Vector3(-0.115, 0.060, 0.180), Vector3(-0.115, 0.075, -0.150), Vector3(0.115, 0.060, 0.180), Vector3(0.115, 0.075, -0.150)]       ## where the soles go: away from the middle

var on := false
var r := SMALL
var gone := 0.0                  ## metres of this ride
var rooms := {}                  ## where it has been
var rider: Cat
var strikes := 0                 ## for the tests
var rides := 0
var why := &""
var cling: Array = []            ## [prop, its place in the ball]
var _stick := 0.0
var _shape := SphereShape3D.new()
var _core := Core.new()
var _looks := MeshInstance3D.new()
var _mat := ShaderMaterial.new()
var _was := Vector3.ZERO
var _slow := 0.0
var _t := 0.0
var _on_snow := false
var _floor := &"snow"
var _touch := false              ## it stands on something
var _hit := {}                   ## what the physics has met, for the next tick
var _hush := 0.0
var _sound := -1
var _trail: Trail
var _rest := {}                  ## bones that were moved, and where they belong
var _dirt := 0.0
var _bend := INF                 ## the speed along x that ends in the door, INF = nobody helps
var met := ""                    ## the last wall, for the tests
var _bare := false               ## the key has shaken the snow off. No new ball until the cat has stood, or the key would do nothing on snow
var _calm := -1.0                ## seconds since a cat has come out of it that washes itself as soon as it stands


## Where the cat sits: in the middle.
class Core extends Node3D:
	var ball: SnowBall
	func steer(cat: Cat, _stick: Vector2, dt: float) -> void: ball._steer(cat, dt)
	func get_off(_cat: Cat) -> Vector3:
		ball.burst(&"jump")
		return Vector3.ZERO
	func ride_words() -> String: return "Out of the ball"
	func pose_rider(goal: PackedVector3Array, _dt: float) -> void: ball._pose(goal)


## The wet way that it leaves indoors. In the group "mess", clean(share) wipes it away.
class Trail extends MeshInstance3D:
	var _p: Array = []
	var _mesh := ArrayMesh.new()
	var _wide := 0.1
	func _init() -> void:
		mesh = _mesh
		name = "SnowTrail"
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_to_group("mess")
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/goat/snow_trail.gdshader")
		material_override = m
	func add(at: Vector3, across: Vector3, half: float) -> void:
		_p.append([at, across * half, randf()])
		if _p.size() > 260: _p.pop_front()
		if _p.size() < 3: return
		var v := PackedVector3Array()
		var n := PackedVector3Array()
		var u := PackedVector2Array()
		var way := 0.0
		for i in _p.size():
			if i > 0: way += (_p[i][0] as Vector3).distance_to(_p[i - 1][0])
			for s: float in [-1.0, 1.0]:
				v.append((_p[i][0] as Vector3) + (_p[i][1] as Vector3) * s)
				n.append(Vector3.UP)
				u.append(Vector2(s, way))
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_TEX_UV] = u
		_mesh.clear_surfaces()
		_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP, a)
	func clean(share := 0.34) -> bool:
		var t := create_tween()
		t.tween_method(func(x: float) -> void: (material_override as ShaderMaterial).set_shader_parameter("dry", x), 1.0 - share, 1.0, 0.4)
		t.tween_callback(queue_free)
		remove_from_group("mess")
		return true
	func dries(seconds: float) -> void:
		var t := create_tween()
		t.tween_method(func(x: float) -> void: (material_override as ShaderMaterial).set_shader_parameter("dry", x), 0.0, 1.0, seconds)
		t.tween_callback(queue_free)


func _init() -> void:
	name = "SnowBall"
	top_level = true
	mass = 6.0
	freeze_mode = FREEZE_MODE_STATIC
	freeze = true
	collision_layer = 0
	collision_mask = 0
	continuous_cd = true
	can_sleep = false
	contact_monitor = true
	max_contacts_reported = 8
	angular_damp = 0.12
	linear_damp = 0.02
	gravity_scale = 1.35
	process_priority = -4                                # after the motion has written the bones, before the body is drawn
	var skin := PhysicsMaterial.new()
	skin.friction = 0.95
	skin.bounce = 0.10
	physics_material_override = skin
	set_meta("surf", &"snow")
	_shape.radius = SMALL
	var c := CollisionShape3D.new()
	c.shape = _shape
	add_child(c)
	_core.ball = self
	_core.name = "Core"
	add_child(_core)


func _ready() -> void:
	_mat.shader = load("res://shaders/goat/snow_ball.gdshader")
	var m := SphereMesh.new()
	m.radius = 1.0
	m.height = 2.0
	m.radial_segments = 72
	m.rings = 40
	_looks.mesh = m
	_looks.material_override = _mat
	_looks.custom_aabb = AABB(Vector3.ONE * -0.5, Vector3.ONE)
	_looks.visible = false
	add_child(_looks)


# =====================================================================  how it begins

## Called in every tick while somebody is near: does a limp cat slide over snow?
func watch(cat: Cat, dt: float) -> void:
	if on:
		_tick(cat, dt)
		return
	if _calm >= 0.0: _as_if_nothing(cat, dt)
	if cat.mode != Cat.Mode.FLOP:
		_stick = 0.0
		_bare = false
		return
	if _bare: return
	var limp := cat.stunt.limp
	var p := limp.global_position
	var v := limp.linear_velocity
	if Porch.beyond(p.x, p.z) > 0.0 or p.z < Porch.Z0 or p.y > Porch.now.field.top_at(p) + 0.10: return
	_stick += Vector3(v.x, 0, v.z).length() * dt
	if v.length() < 0.5: _stick = maxf(_stick - dt * 0.2, 0.0)
	if _stick > STICKS: start(cat)


func start(cat: Cat) -> void:
	if on or cat.mode == Cat.Mode.CARRIED: return
	var limp := cat.stunt.limp
	var x := limp.global_transform if cat.mode == Cat.Mode.FLOP else Transform3D(Basis(Vector3.UP, cat.yaw), cat.global_position + Vector3.UP * 0.13)
	var v := limp.linear_velocity if cat.mode == Cat.Mode.FLOP else cat.velocity
	r = SMALL
	_shape.radius = r
	global_transform = Transform3D(x.basis.orthonormalized(), x.origin + Vector3.UP * (r - CatFlop.THICK + 0.01))
	if not cat.ride(_core, Transform3D(Basis.IDENTITY, -CatFlop.CORE), &"stand"): return
	rider = cat
	on = true
	rides += 1
	gone = 0.0
	rooms = {}
	why = &""
	_stick = 0.0
	_slow = 0.0
	_t = 0.0
	_dirt = 0.0
	_bend = INF
	_calm = -1.0
	_hit = {}
	cat.collision_layer = 0
	if not cat in get_collision_exceptions(): add_collision_exception_with(cat)          # it sits inside, and it feels things: in the first moment the ball burst at its own cat
	freeze = false
	collision_layer = World.L_PROPS
	collision_mask = World.L_WORLD | World.L_FURNITURE | World.L_PROPS          # Robin is no wall for it: it would stand still before _strike has seen how fast it was
	linear_velocity = v
	angular_velocity = Vector3.UP.cross(v) / r
	_was = v
	reset_physics_interpolation()
	_looks.visible = true
	_grow(0.0)
	cat.set_meta(&"taste", Vector2(0.55, 0.30))
	SnowCat.puff(global_position, 24, 1.2)
	Sfx.play(&"land_snow", global_position, 4.0, 1.1)
	_sound = Toys.hum(&"snow_roll", &"", self, -4.0)
	Bus.cat_did.emit(&"snowball", self)
	if rides == 1: Bus.thought.emit("This is fine.", 2.5)


func _grow(by: float) -> void:
	r = clampf(r + by, 0.10, BIG)
	_shape.radius = r
	mass = 4.2 + 14.0 * pow(r / BIG, 3.0)
	_mat.set_shader_parameter("ball_radius", r)


# =====================================================================  the way

func _steer(cat: Cat, dt: float) -> void:
	if not on: return
	_find_the_way()
	var wish := cat.wish
	if wish.length() > 0.15 and _touch:
		var flat := linear_velocity * Vector3(1, 0, 1)
		var push := PUSH if _on_snow else PUSH_IN
		if flat.length() > 0.5 and wish.dot(flat.normalized()) > 0.3: push *= clampf(1.0 - flat.length() / (FAST * 0.62), 0.0, 1.0)      # it cannot make itself faster and faster
		apply_central_force(wish * push * mass)


## Out there everything rolls towards the open door. The wind helps: it bends the way of the ball, and pushes the door wide open just before the ball arrives.
## In the room it keeps the ball between the table and the plant, all the way past the bar into the kitchen. Whoever steers to the side gets no help.
func _find_the_way() -> void:
	_bend = INF
	var p := global_position
	var v := linear_velocity
	if v.z > -0.9 or p.z > Porch.Z1 or p.z < -1.2: return
	var side := rider.wish.x if rider else 0.0
	if p.z < 4.85:
		var by := LANE - p.x
		if absf(by) < 0.8 and absf(side) < 0.45: _bend = clampf(by * 2.2, -0.9, 0.9)
		return
	var door := Porch.now.door
	if door.leaf.value < 0.12: return
	var time := maxf((p.z - 5.12) / -v.z, 0.0)
	if time < 0.60 and door.leaf.amount < 0.9 and not door.leaf.is_moving():
		door.leaf.open(1.0, 3.4)
		Sfx.play(&"slider_stop", door.leaf.global_transform * door.leaf.handle, 2.0)
	var post := -3.25                                    # the gap lies between this post and the edge of the leaf
	var goal := clampf(LANE, post - door.leaf.travel + r + 0.05, post - r - 0.05) if door.leaf.travel > 2.0 * r + 0.1 else post - door.leaf.travel * 0.5
	var off := goal - p.x
	if time > 2.2 or absf(off) > 1.7 or side * signf(off) < -0.45: return
	_bend = clampf(off * clampf(2.6 / maxf(time, 0.1), 2.0, 7.0), -3.2, 3.2)          # less and less, so that it rolls straight on in the room


func _integrate_forces(s: PhysicsDirectBodyState3D) -> void:
	if not on: return
	_touch = false
	_hush -= s.step
	for i in s.get_contact_count():
		var n := s.get_contact_local_normal(i)
		var b := s.get_contact_collider_object(i)
		if b == null: continue
		if n.y > 0.45:
			_touch = true
			_floor = World.surface(b)
			continue
		if b == Porch.now.ground:                        # an edge inside of its net of triangles. The snow is no wall: the ball keeps its way
			_touch = true
			_floor = &"snow"
			s.linear_velocity = Vector3(_was.x, maxf(s.linear_velocity.y, 0.0), _was.z)
			continue
		var hard := -(_was - s.get_contact_collider_velocity_at_position(i)).dot(n)
		if hard > 0.5 and _hush <= 0.0 and (_hit.is_empty() or hard > float(_hit.hard)): _hit = {"what": b, "hard": hard, "at": s.get_contact_collider_position(i), "n": n, "v": _was}
	# it rolls and does not slide, whatever it rolls over
	if _touch:
		var v := s.linear_velocity
		var w := Vector3.UP.cross(v) / maxf(r, 0.1)
		s.angular_velocity = s.angular_velocity.lerp(Vector3(w.x, s.angular_velocity.y * 0.96, w.z), 1.0 - exp(-14.0 * s.step))
		var drag := 0.35 if _on_snow else (1.5 if _floor in [&"carpet", &"fabric"] else 0.42)
		var flat := Vector3(v.x, 0, v.z)
		flat = flat.move_toward(Vector3.ZERO, drag * s.step)
		s.linear_velocity = Vector3(flat.x, v.y, flat.z)
	if _bend != INF:                                     # the spin has to follow at once, or the snow below holds the ball in its old way
		var more := move_toward(s.linear_velocity.x, _bend, BENDS * s.step) - s.linear_velocity.x
		s.linear_velocity.x += more
		s.angular_velocity += Vector3.UP.cross(Vector3(more, 0.0, 0.0)) / maxf(r, 0.1)
	if s.linear_velocity.length() > FAST: s.linear_velocity = s.linear_velocity.limit_length(FAST)
	_was = s.linear_velocity


func _tick(cat: Cat, dt: float) -> void:
	if cat != rider or cat.mode != Cat.Mode.RIDE or cat.stunt.on != _core:
		if cat == rider and cat.mode == Cat.Mode.FLOP: burst(&"flop")            # the key: the snow falls off, the cat stays as it is
		elif cat == rider and cat.mode == Cat.Mode.CARRIED: burst(&"carried")    # a hand takes the cat out of it
		else: end(&"lost")
		return
	_t += dt
	var p := global_position
	var flat := Vector3(linear_velocity.x, 0, linear_velocity.z)
	var step := flat.length() * dt
	gone += step
	var field := Porch.now.field
	_on_snow = _floor == &"snow" and Porch.is_out(p)
	if _touch and _on_snow:
		_grow(step * GROW * lerpf(1.25, 0.8, r / BIG))
		if field.has(p):
			var low := maxf(p.y - r, Porch.floor_at(p.x, p.z))
			if Engine.get_physics_frames() % 2 == 0: field.press(p, minf(r * 0.72, 0.17), low + 0.02, 0.7)
	elif _touch:
		_grow(-step * LOSE * (3.5 if _floor in [&"carpet", &"fabric"] else 1.0))
		_dirt = minf(_dirt + step * 0.05, 0.8)
		_mat.set_shader_parameter("dirt", _dirt)
		_draw_trail(p, flat)
		_near_fire(p, dt)
	if not Porch.is_out(p): rooms[Plan.room_at(p)] = true
	_take_along(flat)
	if Porch.now.snowman.meets(self, flat):
		linear_velocity *= 0.8
		_was = linear_velocity
		_grow(0.03)
	_strike(cat, flat)
	if not on: return
	if not _hit.is_empty():
		var h := _hit
		_hit = {}
		_meets(h)
		if not on: return
	if _sound >= 0: Sfx.tune(_sound, lerpf(-30.0, 0.0, clampf(flat.length() / 3.0, 0.0, 1.0)) if _touch else -40.0, lerpf(1.25, 0.8, r / BIG))
	_slow = _slow + dt if linear_velocity.length() < 0.28 else 0.0
	if _slow > (1.6 if _on_snow else 0.9) or r < 0.115 or _t > 45.0: burst(&"rest")
	elif p.y < -0.55 or Porch.beyond(p.x, p.z) > 0.10 and p.z > Porch.Z0 + 0.1: burst(&"over")
	elif p.y < -0.2 and p.z < Porch.Z0 - 0.3: burst(&"lost")


## A wall, a cupboard, the glass.
func _meets(h: Dictionary) -> void:
	var o: Variant = h.what
	if not is_instance_valid(o) or o is Prop: return
	if o is CollisionObject3D and (o as CollisionObject3D).collision_layer & World.L_HUMAN: return
	if o is Object and (o as Object).has_method(&"shove"): (o as Object).call(&"shove", h.at, -(h.n as Vector3) * float(h.hard) * mass * 0.5)
	_hush = 0.10
	if float(h.hard) < HARD:
		# a chair or the leg of a table: it rolls round it, a little to the side where it was going, or to where the stick points
		var n := Vector3((h.n as Vector3).x, 0.0, (h.n as Vector3).z).normalized()
		var along := n.cross(Vector3.UP)
		var go := (h.v as Vector3) + (rider.wish * 2.0 if rider else Vector3.ZERO)
		if along.dot(go) < 0.0: along = -along
		linear_velocity += n * float(h.hard) * 0.40 + along * float(h.hard) * 0.55
		_was = linear_velocity
		if float(h.hard) > 1.0:
			SnowCat.puff(h.at, int(float(h.hard) * 7.0), 0.8, (h.n as Vector3) * 0.8)
			Sfx.play(&"land_snow", h.at, -2.0)
			World.noise(h.at, 0.2, &"thud", self)
		return
	if rider and rider.camera: rider.camera.kick(0.3)
	World.noise(h.at, 0.6, &"thud", self)
	met = "%s of %s at %s, %.1f m/s, normal %s" % [(o as Node).name, (o as Node).get_parent().name, (h.at as Vector3).snappedf(0.01), h.hard, (h.n as Vector3).snappedf(0.01)] if o is Node and (o as Node).get_parent() else str(o)
	burst(&"wall")


## Whoever stands in the way goes down. Robin is asked by the distance, not by a collision, so the ball still has its whole speed.
func _strike(cat: Cat, flat: Vector3) -> void:
	var h := World.human as Human
	if h == null or h.fall == null or h.fall.holds(): return
	var to := h.global_position - global_position
	to.y = 0.0
	if to.length() > r + 0.27 or absf(global_position.y - h.global_position.y) > 0.9: return
	if h.has_meta(&"snow_strike") and float(h.get_meta(&"snow_strike")) > World._time - 3.0: return
	if flat.length() < 0.9:                              # too slow for anybody: it stops at the feet
		if flat.dot(to) > 0.0:
			linear_velocity -= to.normalized() * flat.dot(to.normalized())
			_was = linear_velocity
		return
	h.set_meta(&"snow_strike", World._time)
	var at := global_position
	SnowCat.puff(at + Vector3.UP * r * 0.6, 50, 1.6, flat * 0.5 + Vector3.UP)
	Sfx.play(&"land_snow", at, 6.0, 0.7)
	if h.fall.slip(&"snow", flat):
		strikes += 1
		Toys.trick(&"snow_strike", "Strike", 60, at)
		Bus.moment.emit(0.7, at)
		linear_velocity *= 0.72
		_was = linear_velocity
	else:
		h.say(["Was that... a SNOWBALL? With EARS?", "SMOKEY?! SMOKEY!", "No. NO. Not in the HOUSE!"][randi() % 3], &"surprised")
		linear_velocity = -flat * 0.35 + Vector3.UP * 1.0
		_was = linear_velocity
	if cat.camera: cat.camera.look_also(h, 1.6)


## Small things stay on it, and turn with it.
func _take_along(flat: Vector3) -> void:
	if flat.length() < 0.5 or cling.size() >= CLINGS or Engine.get_physics_frames() % 3 != 0: return
	for q in Props.near(global_position, r + 0.24):
		if q.carried or q.is_broken or q.mass > 0.75 or q.options.get("hanging", false) or q.breaks_at > 0.0: continue
		var b := q.look.box.size
		if b[b.max_axis_index()] > 0.36 or q.center().distance_to(global_position) > r + b[b.min_axis_index()] * 0.5 + 0.035: continue
		if not q.claim(&"snowball"): continue
		q.touch(&"cat")
		q.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
		q.freeze = true
		q.collision_layer = 0
		q.collision_mask = 0
		var x := global_transform.affine_inverse() * q.global_transform
		x.origin = x.origin.normalized() * minf(x.origin.length(), r + 0.01)
		cling.append([q, x])
		SnowCat.puff(q.center(), 6, 0.6)
		Sfx.impact(&"fur", q.surf, 1.4, q.center(), 0.3)
		if cling.size() == 3: Toys.trick(&"snow_collect", "It picks things up", 30, global_position)
		if cling.size() >= CLINGS: return


func _carry_along() -> void:
	var x := get_global_transform_interpolated()
	for c: Array in cling:
		if not is_instance_valid(c[0]): continue
		var at: Transform3D = c[1]
		at.origin = at.origin.normalized() * maxf(at.origin.length(), r - 0.01)
		(c[0] as Prop).global_transform = x * at


func _draw_trail(p: Vector3, flat: Vector3) -> void:
	if _trail == null or not is_instance_valid(_trail):
		_trail = Trail.new()
		World.stage.add_child(_trail)
	if flat.length() < 0.15: return
	var foot := Vector3(p.x, p.y - r + 0.0030, p.z)
	if not _trail._p.is_empty() and (_trail._p[-1][0] as Vector3).distance_to(foot) < 0.07: return
	_trail.add(foot, Vector3.UP.cross(flat.normalized()), clampf(r * 0.42, 0.045, 0.15))
	if randf() < 0.30: Grains.toss(&"snow", foot + Vector3.UP * 0.03, flat * 0.2 + Vector3.UP * 0.4, 2, 0.4)


## Nobody has thought this through, the ball least of all.
func _near_fire(p: Vector3, dt: float) -> void:
	if Vector2(p.x + 6.4, p.z - 3.14).length() > 1.35: return
	_grow(-0.055 * dt)
	if randf() < dt * 9.0: Grains.toss(&"drops", p, Vector3.UP * 0.4, 2, 0.5)


# =====================================================================  how it ends

## A cloud, and a cat.
func burst(reason: StringName) -> void:
	if not on: return
	why = reason
	_bare = reason == &"flop"
	var cat := rider
	var p := global_position
	var v := linear_velocity
	var big := r
	var out := Porch.is_out(p)
	var stands := cat != null and cat.mode == Cat.Mode.RIDE
	SnowCat.puff(p, int(60 + 220 * big), 1.2 + 2.4 * big, Vector3(v.x, 0, v.z) * 0.25 + Vector3.UP * 1.1)
	SnowCat.puff(p, int(30 + 120 * big), 2.2 + 3.0 * big, Vector3.UP * 0.8)
	Sfx.play(&"snow_burst", p, linear_to_db(0.5 + big * 1.6)) if Sfx.find(&"snow_burst") != &"" else Sfx.play(&"land_snow", p, 6.0, 0.7)
	if not out and reason != &"lost": _leave_heap(p, big)
	_done()
	if cat == null: return
	if gone >= 1.0:
		var points := mini(int(gone) * 10, 150)
		Toys.trick(&"snowball", "Snowball %d m" % int(gone), points, p)
		if rooms.size() >= 3: Toys.trick(&"snow_tour", "Through %d rooms" % rooms.size(), 20 * rooms.size(), p)
	if reason == &"wall": Bus.moment.emit(0.5, p)
	Porch.now.cat_in.coat = 1.0
	if out and Porch.now.field.has(p): Porch.now.field.press(p, 0.24, Porch.floor_at(p.x, p.z) + 0.03, 2.0)
	if not stands: return
	var ground := World.ray(p, p + Vector3.DOWN * (big + 0.5))
	var y := float(ground.position.y) if not ground.is_empty() else p.y - big
	cat.global_transform = Transform3D(Basis(Vector3.UP, cat.yaw), Vector3(p.x, y + 0.04, p.z))
	cat.reset_physics_interpolation()
	cat.get_off(Vector3(v.x, 0, v.z) * (0.0 if reason == &"wall" else 0.3) + Vector3.UP * 1.5, &"snow")
	_calm = 0.0


## A cat that comes out of a snowball sits down and washes itself. It has always been here. Whoever holds the stick is in a hurry and does not.
func _as_if_nothing(cat: Cat, dt: float) -> void:
	_calm += dt
	if _calm > 3.0 or cat.mode in [Cat.Mode.FLOP, Cat.Mode.CARRIED, Cat.Mode.RIDE]: _calm = -1.0
	elif _calm > 0.7 and cat.mode == Cat.Mode.GROUND and cat.recover < 0.1 and cat.wish.length() < 0.2 and absf(cat.speed) < 0.4 and not cat.is_busy():
		_calm = -1.0
		if cat.acts.rest != &"groom": cat.acts.groom()


## Somebody else ends it: a menu, a hand, a teleport.
func end(reason: StringName) -> void:
	if not on: return
	why = reason
	var cat := rider
	_done()
	if cat and cat.mode == Cat.Mode.RIDE and cat.stunt.on == _core: cat.get_off()


func _done() -> void:
	on = false
	freeze = true
	collision_layer = 0
	collision_mask = 0
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	_looks.visible = false
	if _sound >= 0: Sfx.stop(_sound, 0.1)
	_sound = -1
	if is_instance_valid(_trail): _trail.dries(95.0)
	_trail = null
	for c: Array in cling:
		var q: Variant = c[0]
		if not is_instance_valid(q): continue
		(q as Prop).unclaim(&"snowball")
		(q as Prop).freeze = false
		(q as Prop).linear_velocity = ((q as Prop).global_position - global_position).normalized() * 1.6 + Vector3.UP * 1.4
	cling.clear()
	var cat := rider
	rider = null
	if cat:
		if cat.mode != Cat.Mode.FLOP: cat.collision_layer = World.L_CAT             # a limp cat has a body of its own (CatFlop)
		cat.remove_meta(&"taste")
		cat.look(&"snowball", {})
	var m := Toys.motion()
	if m:
		for b: int in _rest: m.rig.skel.set_bone_pose_position(b, _rest[b])
	_rest.clear()


## Snow on a floor. It lies there for a while, and then somebody slips on the water.
func _leave_heap(p: Vector3, big: float) -> void:
	var heap := Grains.heap(&"slush", p, int(260 + 900 * big), 0.13 + big * 0.45, 0.25, Vector3.ZERO, 0.22)
	World.noise(p, 0.3, &"spill", self)
	Bus.spilled.emit(&"snow", p, 1.0 + 6.0 * big, true)
	Bus.mischief.emit(&"spilled", self, 12, p)
	get_tree().create_timer(38.0).timeout.connect(func() -> void:
		if not is_instance_valid(heap) or heap.is_queued_for_deletion(): return
		Spills.pour(&"water", p + Vector3.UP * 0.05, 0.10 + 0.25 * big, Vector3.ZERO, false)
		heap.clean(1.0))


# =====================================================================  how the cat looks in it

func _pose(goal: PackedVector3Array) -> void:
	const P := preload("res://src/cat/cat_motion_poses.gd")
	var w := 0.022 * sin(_t * 13.0)
	for i in 4: goal[P.PAW + i] = (PAWS[i] as Vector3) + Vector3(0, w * (1.0 if i % 2 == 0 else -1.0), w)
	goal[P.LOOK] = Vector3(0, 0, 1)
	goal[P.TAIL_UP] = Vector3(0.1, 0.1, 0.0)
	goal[P.EARS] = Vector3(-0.3, 0.1, 0.3)
	goal[P.FACE] = Vector3(-0.25, 0.18, 0.0)


## The limbs are pushed out as far as the ball has grown. What is stretched is inside, nobody sees it.
## [the bone that is moved, a bone at the tip, how far the tip looks out of the snow]
const LIMBS := [["neck1", "head", 0.050], ["scapula_l", "hand_l", 0.030], ["scapula_r", "hand_r", 0.030], ["thigh_l", "hock_l", 0.022], ["thigh_r", "hock_r", 0.022], ["tail1", "tail2", 0.000]]

func _process(_dt: float) -> void:
	if not on or rider == null: return
	_carry_along()
	var m := Toys.motion()
	if m == null: return
	var s := m.rig.skel
	for l: Array in LIMBS:
		var b := s.find_bone(l[0])
		var tip := s.get_bone_global_pose(s.find_bone(l[1])).origin - CatFlop.CORE
		var more := r + float(l[2]) - tip.length()
		if more <= 0.0: continue
		if not _rest.has(b): _rest[b] = s.get_bone_rest(b).origin
		var over := s.get_bone_global_pose(s.get_bone_parent(b)).basis.orthonormalized()
		s.set_bone_pose_position(b, s.get_bone_pose_position(b) + over.inverse() * (tip.normalized() * more))
	# round and round
	m.body.gaze = Vector2(cos(_t * 9.0), sin(_t * 9.0)) * 0.42
	m.body.pupil = 0.8
	m.body.lids = -0.3
