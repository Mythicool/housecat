class_name Door
extends AnimatableBody3D
## A door leaf that hangs on hinges. It has weight and friction of its own: the cat pushes it open with head and shoulders, people use open_to() and close(),
## a paw or anything else can shove(). The origin is the hinge axis at floor height, the leaf lies along +x when the angle is 0.

signal moved_by_cat
signal shut

const THICK := 0.040
const GAP := 0.008               ## air under the leaf. Enough for a cat, see CatSqueeze
const SHUT := 0.03               ## radians. Less than that is shut
const RATTLE := 0.02             ## radians that a held leaf gives way

var title: StringName            ## name of the opening in Plan
var angle := 0.0                 ## how far it stands open, radians
var speed := 0.0                 ## radians per second, positive = opening
var limit := deg_to_rad(104.0)
var locked := false              ## a locked door does not move when pushed
var wide := 0.8                  ## width of the leaf
var sill := 0.0                  ## height of the board on the floor below it, see Shell._threshold
var _side := 1.0                 ## turning direction around +y that opens the door
var _rest: Transform3D           ## place of the closed door
var _goal := -1.0
var _goal_speed := 1.4
var _creak := 0.0
var _holds := {}                 ## who -> true: the leaf stays where it is, see hold()


static func make(name: StringName, o: Dictionary) -> Door:
	var d := Door.new()
	d.name = "Door_" + name
	d.title = name
	var f := Shell.frame(o)
	var along := f.basis.x
	var from_end := Vector3(o.from, 0, o.at) if o.run == "x" else Vector3(o.at, 0, o.from)
	var to_end := Vector3(o.to, 0, o.at) if o.run == "x" else Vector3(o.at, 0, o.to)
	var hinge := from_end if o.hinge == "from" else to_end
	var latch := to_end if o.hinge == "from" else from_end
	along = (latch - hinge).normalized()
	var n := f.basis.z
	if Plan.room_at(f * Vector3(0, 0, 0.3)) != o.into and not Shell.is_outer(o): n = -n
	var face := 0.0 if Shell.is_outer(o) else Shell.HALF
	d.wide = Shell.width(o) - 0.052 - 0.006
	d._rest = Transform3D(Basis(along, Vector3.UP, along.cross(Vector3.UP)), hinge + along * 0.029 + n * (face + 0.001))
	d._side = -1.0 if along.cross(Vector3.UP).dot(n) > 0.0 else 1.0
	d.angle = deg_to_rad(o.ajar)
	d.locked = o.kind == "front"
	var there: StringName = Plan.room_at(f * Vector3(0, 0, 0.3))
	var here: StringName = Plan.room_at(f * Vector3(0, 0, -0.3))
	d.sill = 0.018 if Shell.is_outer(o) else 0.010 if Plan.FLOORS.get(there, &"oak_floor") != Plan.FLOORS.get(here, &"oak_floor") else 0.0
	d._leaf(o)
	d._apply()
	return d


func _leaf(o: Dictionary) -> void:
	collision_layer = World.L_FURNITURE
	collision_mask = 0
	sync_to_physics = true
	var front: bool = o.kind == "front"
	var h: float = o.head - 0.030 - GAP
	var zc := THICK * 0.5 * _side             # the leaf lies on the side of the hinge line that points away from the room
	var w := wide
	var paint := Mats.of("painted_wood", Color(0.215, 0.305, 0.285)) if front else Mats.of("painted_wood", Color(0.975, 0.97, 0.955))
	var brass := Mats.of("brass", Color(0.94, 0.90, 0.84))
	var k := Kit.new()
	k.frame = Transform3D(Basis.IDENTITY, Vector3(0, GAP, zc))
	var st := 0.108                           # width of the upright boards
	var rails := [[0.0, 0.215], [0.80, 0.965], [h - 0.112, h]]       # bottom, lock and top rail
	for x: float in [st * 0.5, w - st * 0.5]: k.box(Vector3(st, h, THICK), Vector3(x, h * 0.5, 0), paint, 0.0 if front else 0.002)
	# On the outside door, meet the stiles flush. Even a submillimetre
	# step there catches the bright sky along the whole vertical edge.
	var overlap := 0.0 if front else 0.004
	var depth := THICK if front else THICK - 0.0008
	for r: Array in rails: k.box(Vector3(w - st * 2.0 + overlap, r[1] - r[0], depth), Vector3(w * 0.5, (r[0] + r[1]) * 0.5, 0), paint, 0.0 if front else 0.0015)
	for i in 2:
		var y0: float = rails[i][1]
		var y1: float = rails[i + 1][0]
		k.box(Vector3(0.095, y1 - y0 + overlap, depth), Vector3(w * 0.5, (y0 + y1) * 0.5, 0), paint, 0.0 if front else 0.0015)
		for s: float in [-1.0, 1.0]:
			var pw := (w - st * 2.0 - 0.095) * 0.5
			var c := Vector3(w * 0.5 + s * (0.0475 + pw * 0.5), (y0 + y1) * 0.5, 0)
			var glass := front and i == 1
			if glass: _panes(k, c, Vector2(pw, y1 - y0), paint)
			else:
				k.box(Vector3(pw + 0.01, y1 - y0 + 0.01, 0.014), c, paint, 0.0)
				k.extrude(Kit.round_rect(pw - 0.062, y1 - y0 - 0.062, 0.0), 0.024, c, paint, 0.009 if front else 0.0055)      # raised middle of the panel
			for z: float in [-1.0, 1.0]:      # moulding between frame and panel
				var q := Vector3(pw * 0.5, (y1 - y0) * 0.5, 0)
				var ring := []
				for e: Vector2 in ([Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)] if z > 0.0 else [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]): ring.append(c + Vector3(e.x * q.x, e.y * q.y, 0))
				if front:
					# The glazing bead returns to the pane and beds into the
					# bevel on the rail. A butt joint here lets daylight through.
					k.trim([[0.024 if glass else 0.021, 0.0 if glass else 0.005],
							[0.015, 0.011], [0.012, 0.0115], [0.006, 0.0165],
							[0.0025, 0.0205], [-0.001, 0.0209], [-0.005, 0.018]], ring, Vector3(0, 0, z), paint, true, 0.0008)
				else:
					k.trim([[0.018, 0.007], [0.012, 0.0125], [0.004, 0.0165], [0.0, 0.0192]], ring, Vector3(0, 0, z), paint, true, 0.0015)
	_handles(k, w - 0.058, 0.955, brass, front)
	if front: _letter_plate(k, w * 0.5, brass)
	# hinges: a brass barrel at the edge and a leaf on the door
	for y: float in [0.22, h * 0.5 + 0.1, h - 0.22]:
		k.cylinder(0.0065, 0.085, Vector3(-0.004, y - 0.0425, -(zc + 0.004 * _side) * 1.0 - 0.002 * _side), brass, 0.001)
		for e: float in [-0.0425, 0.0425]: k.sphere(0.0068, Vector3(-0.004, y + e, -(zc + 0.004 * _side) - 0.002 * _side), brass, 8)
	if front: _weather_bar(k, paint, brass)
	k.build(self, "Leaf")
	var c := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(w, h, THICK)
	c.shape = box
	c.position = Vector3(w * 0.5, GAP + h * 0.5, zc)
	add_child(c)
	set_meta("surf", &"wood")
	var b := Node3D.new()                     # for the bounce light: the box is not centred on the hinge
	b.position = c.position
	Kit.mark(b, &"wood", Color(0.30, 0.37, 0.35) if front else Color(0.92, 0.91, 0.89), box.size)
	add_child(b)


## The nose clears the oak by 5 mm. Cut a throat underneath so water
## falls off the lip instead of tracking back to the foot of the leaf.
func _weather_bar(k: Kit, paint: Material, brass: Material) -> void:
	var face := Kit.put(wide * 0.5, sill + 0.005 - GAP, THICK * 0.5 * _side, 180.0 if _side < 0.0 else 0.0)
	var end := wide * 0.5 - 0.014   # leave 5 mm at each stop
	var path := []
	for i in 11:
		path.append(face * Vector3(lerpf(-end, end, i / 10.0), 0, 0))
	var wood: Kit.Buf = k._bufs[paint]
	var first := wood.v.size()
	k.trim([[-0.0008, 0.004], [0.018, 0.004], [0.020, 0.010], [0.024, 0.010],
			[0.026, 0.000], [0.033, 0.000], [0.036, 0.003], [0.036, 0.012],
			[0.036, 0.026], [0.035, 0.029], [0.032, 0.031], [0.005, 0.048],
			[0.004, 0.051], [0.0025, 0.0525], [-0.0008, 0.0525]], path, Vector3.UP, paint, false, 0.001)
	# Uneven damp along the bottom edge, fading into the original paint.
	var local := (k.frame * face).inverse()
	for i in range(first, wood.v.size()):
		var p := local * wood.v[i]
		var damp := 0.73 + 0.18 * sin(37.0 * p.x) + 0.09 * cos(15.0 * p.x)
		var stain := Color.WHITE.lerp(Color("d2c9b9"), damp * (1.0 - smoothstep(0.0, 0.020, p.y)))
		var groove := 1.0 - smoothstep(0.002, 0.005, absf(p.z - 0.022))
		wood.c[i] = stain.lerp(Color("61584a"), groove * (1.0 - smoothstep(0.010, 0.014, p.y)))
	for i in 4:
		var x := lerpf(0.060 - end, end - 0.060, i / 3.0)
		Shell._screw(k, face * Kit.put(x, 0.016, 0.036, 0, 0, 47 * i - 18), brass)


## The flap and the draught cover travel with the door.
func _letter_plate(k: Kit, x: float, brass: Material) -> void:
	for s: float in [-1.0, 1.0]:
		var face := Kit.put(x, 0.885, THICK * 0.5 * s, 180.0 if s < 0.0 else 0.0)
		k.extrude(Kit.round_rect(0.274, 0.064, 0.008, 4), 0.006, face * Kit.put(0, 0, 0.0015), brass, 0.0018)
		k.tint = Color("402c20")
		k.extrude(Kit.round_rect(0.231, 0.040, 0.004, 3), 0.0015, face * Kit.put(0, -0.002, 0.0047), brass, 0.0)
		k.tint = Color.WHITE
		k.extrude(Kit.round_rect(0.226, 0.036, 0.003, 3), 0.0035, face * Kit.put(0, -0.001, 0.0064, 0, -2), brass, 0.001)
		for j: float in [-1.0, 1.0]:
			k.tube([Vector3(j * 0.066, 0.018, 0.007), Vector3(j * 0.099, 0.018, 0.007)], 0.0036, face, brass, false, 1, 10)
			k.sphere(Vector3(0.0035, 0.0035, 0.0016), face * Kit.put(j * 0.126, 0, 0.0045), brass, 10)
			k.tint = Color("382823")
			k.box(Vector3(0.0054, 0.0008, 0.00045), face * Kit.put(j * 0.126, 0, 0.0059, 0, 0, j * 37), brass, 0.0)
			k.tint = Color.WHITE


## Small window lights of the front door.
func _panes(k: Kit, c: Vector3, size: Vector2, paint: Material) -> void:
	for y: float in [-1.0 / 6.0, 1.0 / 6.0]: k.box(Vector3(size.x, 0.022, 0.026), c + Vector3(0, y * size.y, 0), paint, 0.002)
	Openings.pane(self, Transform3D(Basis.IDENTITY, k.frame.origin + c), size)


## A lever on both sides, on a round plate.
func _handles(k: Kit, x: float, y: float, mat: Material, front: bool) -> void:
	for s: float in [-1.0, 1.0]:
		var z := s * THICK * 0.5
		k.lathe([[0.0, 0.0], [0.026, 0.0], [0.026, 0.004], [0.020, 0.0075], [0.011, 0.0085], [0.011, 0.012], [0.0, 0.012]], Transform3D(Basis(Vector3.RIGHT, PI * 0.5 * s), Vector3(x, y, z)), mat, 0.001)
		var p := [Vector3(x, y, z + s * 0.008), Vector3(x, y, z + s * 0.040), Vector3(x - 0.012, y, z + s * 0.050), Vector3(x - 0.055, y + 0.002, z + s * 0.051), Vector3(x - 0.108, y - 0.004, z + s * 0.048)]
		k.tube(p, [0.0085, 0.0085, 0.0088, 0.0082, 0.0066], Kit.HERE, mat, true, 2)
		var low := y - 0.075
		k.lathe([[0.0, 0.0], [0.0145, 0.0], [0.0145, 0.003], [0.0, 0.0045]], Transform3D(Basis(Vector3.RIGHT, PI * 0.5 * s), Vector3(x, low, z)), mat, 0.0008)
		if front:
			var face := Kit.put(x, y + 0.16, z, 180.0 if s < 0.0 else 0.0)
			k.lathe([[0.024, -0.001], [0.024, 0.005], [0.022, 0.007], [0.020, 0.007],
					[0.016, 0.012], [0.014, 0.013], [0.0, 0.013]], face * Kit.put(0, 0, 0, 0, 90), mat, 0.0006, 24)
			k.tint = Color("4f4134")
			k.lathe([[0.011, 0.012], [0.011, 0.0134], [0, 0.0134]], face * Kit.put(0, 0, 0, 0, 90), mat, 0.0, 20)
			k.tint = Color.WHITE
			k.lathe([[0.010, 0.013], [0.010, 0.014], [0.009, 0.015], [0, 0.015]], face * Kit.put(0, 0, 0, 0, 90), mat, 0.0, 20)
			if s == _side:
				k.tint = Color("251b14")
				k.extrude([[-0.002, 0.007], [0.001, 0.007], [0.001, 0.002], [0.003, 0.001],
						[0.001, -0.001], [0.001, -0.007], [-0.002, -0.007]], 0.0005, face * Kit.put(0, 0, 0.015), mat, 0.0)
				k.tint = Color.WHITE
			else:
				k.extrude(Kit.round_rect(0.036, 0.009, 0.004, 4), 0.013, face * Kit.put(0, 0, 0.021), mat, 0.0024)


# =====================================================================  motion
func _apply() -> void:
	transform = _rest * Transform3D(Basis(Vector3.UP, angle * _side), Vector3.ZERO)


## Where the leaf stands in the world when the door is open by this angle, radians.
func pose_at(a: float) -> Transform3D:
	return get_parent_node_3d().global_transform * _rest * Transform3D(Basis(Vector3.UP, a * _side), Vector3.ZERO)


## 0 closed .. 1 fully open
func openness() -> float:
	return angle / limit


func is_shut() -> bool: return angle < SHUT


## Flat, from the leaf into the room into which it opens.
func into() -> Vector3:
	var x := pose_at(PI * 0.5).basis.x
	return Vector3(x.x, 0.0, x.z).normalized()


## A place beside the shut leaf. x: metres along it from the hinge, y: metres from its middle, + = in the room into which it opens.
func beside(p: Vector3) -> Vector2:
	var shut_ := pose_at(0.0)
	var v := p - shut_.origin
	return Vector2(v.dot(shut_.basis.x), v.dot(into()) + THICK * 0.5)


## The other way round: the place on the floor that has these numbers.
func place(along: float, deep: float) -> Vector3:
	var shut_ := pose_at(0.0)
	return shut_.origin + shut_.basis.x * along + into() * (deep - THICK * 0.5)


## Something lies under the leaf or before it (a cat that flows through, a shoe, somebody who leans on it): nobody and nothing turns it until release(). It rattles, and wants_open() tells who has it below.
func hold(who: StringName) -> void: _holds[who] = true


func release(who: StringName) -> void: _holds.erase(who)


func is_held() -> bool: return not _holds.is_empty()


## Somebody has a hand on it and would like to open it.
func wants_open() -> bool: return _goal > angle + 0.01


## A cat that sneaks does not push a shut door open, it goes below it.
func _is_careful(cat: Node3D) -> bool: return is_shut() and cat is Cat and ((cat as Cat).sneaking or (cat as Cat).mode == Cat.Mode.SQUEEZE)


## Somebody opens the door by hand. degrees 0 closes it.
func open_to(degrees: float, turn_speed := 1.4) -> void:
	_goal = clampf(deg_to_rad(degrees), 0.0, limit)
	_goal_speed = turn_speed


func close() -> void:
	open_to(0.0)


## A push at a place, impulse in kg m/s. A paw is about 0.3, a running cat 6, a person 20.
func shove(at: Vector3, impulse: Vector3) -> void:
	if locked or is_held() or World.cat and _is_careful(World.cat) and at.distance_to(World.cat.global_position) < 0.5: return
	var arm := at - global_position
	arm.y = 0.0
	var turn := arm.cross(impulse).y * _side
	speed = clampf(speed + turn / 4.5, -5.0, 5.0)        # 4.5 kg m2: a light inner door of 20 kg around its edge
	_goal = -1.0


## Teeth pull at it (CatBite). more: radians per second.
func pull(more: float) -> void:
	if locked or is_held(): return
	speed = clampf(speed + more, -5.0, 5.0)
	_goal = -1.0


func _physics_process(delta: float) -> void:
	var before := angle
	if is_held():
		speed = 0.0
		if not wants_open() or not is_shut():
			_apply()
			return
		_creak -= delta                       # somebody shakes the handle
		if _creak < 0.0:
			_creak = 0.55
			Sfx.play(&"door_latch", global_position + global_basis.x * wide + Vector3.UP, -6.0)
		transform = _rest * Transform3D(Basis(Vector3.UP, (angle + RATTLE * maxf(sin(Time.get_ticks_msec() * 0.045), 0.0)) * _side), Vector3.ZERO)
		return
	if _goal >= 0.0:
		speed = clampf((_goal - angle) * 5.0, -_goal_speed, _goal_speed)
		if absf(_goal - angle) < 0.004:
			angle = _goal
			speed = 0.0
			_goal = -1.0
	elif not locked and not (World.cat is Cat and (World.cat as Cat).bite.what == self): _feel_cat(delta)
	if speed == 0.0 and angle == before: return
	angle += speed * delta
	if angle < 0.0:
		angle = 0.0
		if speed < -0.25:
			World.noise(global_position, clampf(-speed * 0.25, 0.08, 0.7), &"door", self)
			Sfx.play(&"door_shut", global_position)
			shut.emit()
		speed = -speed * 0.12 if speed < -1.0 else 0.0
	elif angle > limit:
		angle = limit
		if speed > 1.2:
			World.noise(global_position, 0.3, &"door", self)
			Sfx.play(&"door_bump", global_position)
		speed *= -0.25
	speed = move_toward(speed, 0.0, (0.55 + absf(speed) * 0.9) * delta)      # friction of the hinges and air
	_creak -= delta
	if absf(speed) > 0.35 and _creak < 0.0:
		_creak = 1.7
		Sfx.play(&"door_creak", global_position, -8.0, 0.9 + 0.2 * openness())
	_apply()


## The cat is a moving shape without weight for the physics engine, so the door looks for it: whatever part of the cat touches the leaf pushes it away.
func _feel_cat(delta: float) -> void:
	var cat := World.cat
	if cat == null or _is_careful(cat): return
	var here := global_transform.affine_inverse() * cat.global_position
	if here.y > 1.9 or here.y < -0.3 or here.length_squared() > 2.6: return
	var fwd := global_transform.basis.inverse() * (-cat.global_transform.basis.z)
	var zc := THICK * 0.5 * _side
	var push := 0.0
	for part: float in [0.21, 0.02, -0.17]:           # head, chest, hips
		var p := here + fwd * part
		var x := clampf(p.x, 0.0, wide)
		var d := Vector2(p.x - x, p.z - zc)
		var deep := 0.085 + THICK * 0.5 + 0.030 - d.length()
		if deep <= 0.0 or x < 0.10: continue
		push += clampf(deep / 0.03, 0.0, 1.5) * (x / wide) * (1.0 if p.z * _side > zc * _side else -1.0)
	if push == 0.0: return
	# a cat on the far side of the leaf (away from the room) opens the door, a cat inside the room closes it
	var walk := clampf(absf(float(cat.get("speed") if cat.get("speed") != null else 0.7)), 0.25, 5.0)
	var want := clampf(push, -1.0, 1.0) * walk / maxf(wide * 0.6, 0.3)
	var old := speed
	speed = move_toward(speed, want, 9.0 * delta)
	if absf(old) < 0.05 and absf(speed) >= 0.05: moved_by_cat.emit()
