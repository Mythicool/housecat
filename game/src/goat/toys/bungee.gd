class_name Bungee
extends MeshInstance3D
## An elastic line out of a ball of yarn. With the ball in the mouth, beside a door, a chair, the robot, a box, any piece of furniture or Robin's foot: hold the key "mouth" for TIE seconds, and its end is tied there.
## Then run. From SLACK on it gets tight and sings, higher and higher. Whoever loses the ground (a jump, a flop) is shot back along the line, and who lets go of the ball shoots the other end:
## a box comes sliding, the office chair rolls, a door shuts with a bang. Things that are heavier than a cat stay, and the ball flies to them.
##   Bungee.now   can_tie(cat) -> Dictionary   tie(cat, where)   snap(why)      signal ended(why): shot, dropped, snapped, spell
## One line at a time. It breaks at LONGEST metres and after LASTS seconds. Robin who walks into a tight line slips (&"yarn").

signal ended(why: StringName)

const TIE := 0.3
const SLACK := 1.3
const LONGEST := 6.0
const LASTS := 20.0
const REACH := 0.42
const PULL := 13.0               ## newtons for each metre of stretch, as the cat feels it
const SHOT := Vector2(2.6, 2.3)  ## metres per second: at once, and for each metre of stretch
const FASTEST := 9.5
const LIGHT := 3.5               ## kilograms. What is heavier does not come

static var now: Bungee

var cat: Cat
var ball: Prop
var body: Node3D                 ## what the end is tied to
var local := Vector3.ZERO
var foot := -1                   ## 0 or 1: it is Robin's
var stretch := 0.0
var time := 0.0
var _note := 0
var _hum := 0.0                  ## how strongly the line trembles
var _last := Vector3.ZERO
var _mat := StandardMaterial3D.new()


static func steps() -> Array:
	return [{"at": 728, "name": "Winding up the yarn", "run": func() -> void:
		Bus.spells_end.connect(func(_w: StringName) -> void: if is_instance_valid(now): now.snap(&"spell"))}]


## What the thread could be tied to now: {body, at, foot} or {}. Only with a ball of yarn in the mouth.
static func can_tie(of: Cat) -> Dictionary:
	if is_instance_valid(now) or of.mode != Cat.Mode.GROUND or not is_instance_valid(of.holding) or not of.holding is Prop or (of.holding as Prop).kind != &"yarn_ball": return {}
	var nose := of.global_transform * Vector3(0.0, 0.12, -0.22)
	var human: Variant = World.human
	if CatGrips.Sock.can(human):
		for i in 2: if CatGrips.Sock.place(human, i).distance_to(nose) < REACH: return {"body": human, "at": CatGrips.Sock.place(human, i), "foot": i}
	var q := PhysicsShapeQueryParameters3D.new()
	var s := SphereShape3D.new()
	s.radius = REACH
	q.shape = s
	q.transform.origin = nose + Vector3.UP * 0.05
	q.collision_mask = World.L_FURNITURE | World.L_PROPS
	var best := {}
	var least := INF
	for h: Dictionary in of.space.intersect_shape(q, 24):
		var o := h.collider as Node3D
		if o is Prop or o == null: continue
		var worse := 0.25
		if o is ToyBody.Solids: o = (o as ToyBody.Solids).toy
		if o is ToyBody or o is Door or o is RobotVac: worse = 0.0
		var p := CatGrips.near_point((o as ToyBody).solids if o is ToyBody else o, nose + Vector3.UP * 0.06)
		if o is Door: p = o.global_transform * Vector3((o as Door).wide - 0.07, 0.955, 0.0)
		if p == Vector3.INF: continue
		var far := (0.0 if o is Door else p.distance_to(nose)) + worse
		if far < least:
			least = far
			best = {"body": o, "at": p, "foot": -1}
	return best


static func tie(of: Cat, where: Dictionary) -> Bungee:
	var b := Bungee.new()
	b.name = "Bungee"
	b.cat = of
	b.ball = of.holding as Prop
	b.body = where.body
	b.foot = where.foot
	b.local = b.body.global_transform.affine_inverse() * (where.at as Vector3)
	b._mat.albedo_color = b.ball.options.get("color", Color(0.72, 0.10, 0.09))
	World.stage.add_child(b)
	now = b
	Sfx.play(&"toy_mouse", where.at, -4.0)
	Bus.thought.emit("Tied. Now run.", 2.0)
	Bus.cat_did.emit(&"tie", b.body)
	return b


func _init() -> void:
	mesh = ArrayMesh.new()
	_mat.albedo_color = Color(0.40, 0.055, 0.05)
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material_override = _mat
	custom_aabb = AABB(Vector3(-7, -3, -7), Vector3(14, 6, 14))
	process_priority = 4


func _exit_tree() -> void: if now == self: now = null


func anchor() -> Vector3:
	if foot >= 0: return CatGrips.Sock.place(body, foot)
	return body.global_transform * local


func end_at() -> Vector3:
	var m := cat.get_node_or_null(^"Motion") as CatMotion
	return m.mouth().origin if m else cat.global_transform * Vector3(0, 0.15, -0.25)


func _physics_process(dt: float) -> void:
	time += dt
	if not is_instance_valid(body) or not is_instance_valid(ball) or ball.is_broken or not body.is_inside_tree():
		snap(&"snapped")
		return
	var a := anchor()
	var m := cat.global_position + Vector3.UP * 0.14
	var way := a - m
	var far := way.length()
	stretch = maxf(far - SLACK, 0.0)
	if far > LONGEST or time > LASTS:
		snap(&"snapped")
		return
	if cat.mode == Cat.Mode.CARRIED or cat.mode == Cat.Mode.RIDE or cat.mode == Cat.Mode.FLOAT:
		snap(&"spell")
		return
	if cat.holding != ball:                          # the key: the ball is gone, and the other end comes
		_shoot_end(a, way)
		return
	if cat.mode == Cat.Mode.GROUND:
		var n := int(stretch / 0.32)
		if n > _note:
			_hum = 1.0
			Sfx.play(&"spring", m, -6.0, 0.8 * pow(2.0, mini(n, 14) * 2.0 / 12.0))
		_note = n
		if stretch > 0.0:
			var flat := Vector3(way.x, 0.0, way.z).normalized()
			var out := -cat.ground_move.vel.dot(flat)
			var j := PULL * stretch * maxf(1.0 + out * 0.10, 0.4) / cat.weight * dt
			cat.ground_move.vel += flat * j
			if foot >= 0 and stretch > 1.0 and body.call(&"slip", &"yarn", (m - a).normalized() * 2.0):
				Bus.trick.emit(&"bungee", "Shoelace", 50, a)
				snap(&"snapped")
				return
			if Engine.get_physics_frames() % 4 == 0: _trip(a, m)
	elif stretch > 0.25: _shoot_cat(way)
	elif cat.mode != Cat.Mode.LEAP and cat.mode != Cat.Mode.FALL and cat.mode != Cat.Mode.FLOP and cat.mode != Cat.Mode.GLIDE and cat.mode != Cat.Mode.CLIMB: snap(&"spell")
	_hum = maxf(_hum - dt * 2.2, 0.0)


func _speed() -> float: return minf(SHOT.x + SHOT.y * stretch, FASTEST)


## Off the ground: the cat is the lighter side, except for a box. Then both meet in the middle.
func _shoot_cat(way: Vector3) -> void:
	var flat := Vector3(way.x, 0.0, way.z).normalized()
	var v := _speed()
	var up := clampf(way.y * 1.2 + 2.2 + stretch * 0.55, 1.6, 5.2)
	var at := cat.global_position
	if _comes(): _pull_end(-flat, v * 0.6)
	cat.launch(flat * v + Vector3.UP * up, &"bungee")
	if foot >= 0: body.call(&"slip", &"yarn", -flat * 2.0)
	_done(at)
	snap(&"shot")


## The ball is let go. What is light comes, else the ball goes there.
func _shoot_end(a: Vector3, way: Vector3) -> void:
	if stretch < 0.3:
		snap(&"dropped")
		return
	var flat := Vector3(way.x, 0.0, way.z).normalized()
	if _comes() or body is Door:
		_pull_end(-flat, _speed())
		_done(a)
	else:
		ball.linear_velocity = way.normalized() * minf(_speed() * 1.2, 11.0) + Vector3.UP * 1.4
		ball.touch(&"cat")
		_done(cat.global_position)
	snap(&"dropped")


func _comes() -> bool: return body is RigidBody3D and (body as RigidBody3D).mass < LIGHT or body is SwivelChair


func _pull_end(to: Vector3, v: float) -> void:
	if body is ToyBody:
		(body as ToyBody).wake()
		(body as ToyBody).apply_central_impulse((to * minf(v, 7.0) + Vector3.UP * 0.8) * (body as RigidBody3D).mass)
	elif body is Door:
		var d := body as Door
		d.pull((Vector3.UP * d._side).cross(anchor() - d.global_position).normalized().dot(to) * 5.0)
		World.noise(anchor(), 0.5, &"door", d)


func _done(at: Vector3) -> void:
	if stretch < 0.8: return
	Bus.trick.emit(&"bungee", "Elastic %.1f m" % (stretch + SLACK), 50, at)
	Bus.moment.emit(clampf(0.4 + stretch * 0.12, 0.4, 0.9), at)


## Whoever walks through it at the height of the shins.
func _trip(a: Vector3, m: Vector3) -> void:
	var h: Variant = World.human
	if foot >= 0 or h == null or h.get(&"fall") == null or stretch < 0.2 or h.speed < 0.2: return
	var p := Geometry3D.get_closest_point_to_segment(h.global_position + Vector3.UP * 0.2, a, m)
	if Vector2(p.x - h.global_position.x, p.z - h.global_position.z).length() > 0.20 or p.y - h.global_position.y > 0.7: return
	if h.slip(&"yarn", Vector3.ZERO):
		_hum = 1.0
		Bus.trick.emit(&"bungee", "Tripwire", 60, p)
		snap(&"snapped")


func snap(why: StringName) -> void:
	if now != self: return
	now = null
	Sfx.play(&"spring", anchor() if is_instance_valid(body) else cat.global_position, -2.0, 0.6 if why == &"snapped" else 1.5)
	ended.emit(why)
	set_physics_process(false)
	_last = anchor() if is_instance_valid(body) else cat.global_position
	_gone = 0.001
var _gone := 0.0


# =====================================================================  the thread

func _process(dt: float) -> void:
	var a := _last
	var b := end_at() if is_instance_valid(cat) else a
	if _gone > 0.0:                                  # both ends run together
		_gone += dt / 0.16
		if _gone >= 1.0:
			queue_free()
			return
		b = a.lerp(b, 1.0 - _gone)
	elif is_instance_valid(body): a = anchor()
	global_position = a
	reset_physics_interpolation()
	var far := a.distance_to(b)
	var sag := maxf(SLACK - far, 0.0) * 0.55
	var thick := lerpf(0.0034, 0.0016, clampf(stretch / 4.0, 0.0, 1.0))
	var way := (b - a).normalized() if far > 0.01 else Vector3.RIGHT
	var side := way.cross(Vector3.UP).normalized()
	if side.length() < 0.5: side = Vector3.RIGHT
	var up := side.cross(way)
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var id := PackedInt32Array()
	var low := cat.global_position.y + 0.006 if is_instance_valid(cat) else -INF
	const PARTS := 18
	for i in PARTS + 1:
		var t := i / float(PARTS)
		var p := a.lerp(b, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t) + up * sin(t * PI * 3.0) * sin(time * 95.0) * 0.022 * _hum
		p.y = maxf(p.y, minf(low, minf(a.y, b.y)))
		for k in 5:
			var d := (side * cos(TAU * k / 5.0) + up * sin(TAU * k / 5.0))
			v.append(p - a + d * thick)
			n.append(d)
			if i < PARTS:
				var c := i * 5 + k
				var e := i * 5 + (k + 1) % 5
				id.append_array([c, e, c + 5, e, e + 5, c + 5])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_INDEX] = id
	(mesh as ArrayMesh).clear_surfaces()
	(mesh as ArrayMesh).add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
