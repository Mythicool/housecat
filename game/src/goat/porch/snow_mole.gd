class_name SnowMole
extends Node3D
## Jump off the rail to break the crust, or take the ramp to walk on top.
## A submerged cat leaves a hole, then the tip of a tail goes for a swim.
## The stick steers it. It always comes back: with the jump key, at the rail, or by itself when it gets too cold, out of the snow and over the rail in one leap.
##   Porch.now.mole   on, way (metres of this swim), breach(), stop()

const FAST := 1.75
const UNDER := 0.31              ## the paws are this much below the snow, only the tail is longer
const FAR := 4.2                 ## metres behind the rail where it turns round
const LONG := 11.0               ## seconds until it has had enough
const TURN := 4.4
const MOST := 460                ## crumbs of the track that stay
const HOME := 0.55               ## so near to the rail it leaps: nearer, and the way up would be a wall

var on := false
var way := 0.0
var leaps := 0                   ## out of the snow and in again, since the cat went in
var swims := 0                   ## for the tests
var breaches := 0
var _t := 0.0
var _out := 99.0                 ## seconds since it was below the snow
var _v := Vector3.ZERO
var _yaw := 0.0
var _last := Vector3.INF
var _dive := 0.0                 ## time to hit the crust after a drop or a sled jump
var _track := MultiMeshInstance3D.new()
var _n := 0
var _hump: MeshInstance3D
var _mat := ShaderMaterial.new()
var _holes: Array[MeshInstance3D] = []


func _ready() -> void:
	name = "SnowMole"
	top_level = true
	_mat.shader = load("res://shaders/goat/snow_ball.gdshader")
	_mat.set_shader_parameter("fine", 1.0)
	var k := Kit.new()
	k.sheet(18, 10, func(u: float, v: float) -> Vector3:
		var a := TAU * u
		var d := v * (0.19 + 0.02 * sin(a * 3.0))
		return Vector3(cos(a) * d * 0.85, 0.070 * (1.0 - smoothstep(0.0, 1.0, v)) + 0.006 * sin(a * 5.0 + v * 9.0) * v * (1.0 - v) * 4.0 - 0.012, -sin(a) * d * 1.25), Kit.HERE, _mat)
	_hump = k.build(self, "Hump", Kit.HERE, false)
	_hump.visible = false
	# a piece of the crust, broken and pushed up
	var c := Kit.new()
	c.sheet(11, 8, func(u: float, v: float) -> Vector3:
		var q := Vector3(sin(PI * v) * cos(TAU * u), cos(PI * v), -sin(PI * v) * sin(TAU * u))
		return q * 0.040 * (1.0 + 0.85 * PorchMake.bumps(q * 1.5 + Vector3(2.0, 7.0, 1.0)) + 0.30 * PorchMake.bumps(q * 4.0)) * Vector3(1.15, 0.52, 0.95), Kit.HERE, _mat)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = c.mesh()
	mm.instance_count = MOST
	mm.custom_aabb = AABB(Vector3(-13, -1, 5), Vector3(18, 2, 10))
	# Submit only the clods already kicked up. The pool fills in order
	# before it starts replacing the oldest pieces.
	mm.visible_instance_count = 0
	_track.multimesh = mm
	_track.name = "Track"
	_track.top_level = true
	_track.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_track)


## The top of the snow, on the porch and behind it.
static func top(p: Vector3) -> float:
	var f := Porch.now.field
	var crust: float = World.house.garden.snow_level(p.x, p.z)
	return maxf(crust, f.top_at(p)) if f.has(p) else crust


func dive() -> void:
	_dive = 2.0


func tick(cat: Cat, dt: float) -> void:
	var p := cat.global_position
	if not on:
		_out += dt
		_dive = maxf(0.0, _dive - dt)
		if Porch.is_out(p) and cat.mode not in [Cat.Mode.CARRIED, Cat.Mode.RIDE, Cat.Mode.FLOAT]:
			var distance := Porch.beyond(p.x, p.z)
			var gap: float = p.y - World.house.garden.snow_level(p.x, p.z)
			var ramp := p.x > Porch.X1 and absf(p.z - Porch.GATE) < Porch.GAP * 0.5
			# Small drops stay in GROUND until there is more than 19 cm of air.
			# A pounce from the lawn should still land on the lawn.
			var falling := cat.mode == Cat.Mode.FALL or (cat.mode == Cat.Mode.GROUND and not cat.is_on_floor())
			var rail_jump: bool = cat.mode == Cat.Mode.LEAP and cat.jump.has("from") and cat.jump.from.y > 0.55
			if distance > 0.06 and distance < 1.1 and not ramp and gap > 0.065 and way <= 0.0 and (falling or rail_jump):
				dive()
			if distance <= 0.0 or ramp: _dive = 0.0
			if distance > 0.06 and gap < 0.035 and (_dive > 0.0 or gap < -0.10):
				_dive = 0.0
				_begin(cat)
				return
		if way > 0.0 and (cat.mode == Cat.Mode.GROUND or _out > 2.5): _tell(cat)
		return
	if cat.mode != Cat.Mode.RIDE or cat.stunt.on != self:
		_end(cat)
		return
	_t += dt


func _begin(cat: Cat) -> void:
	var p := cat.global_position
	var v := cat.velocity
	on = true
	if way <= 0.0:                                       # else it was only a leap in the middle of the swim
		swims += 1
		leaps = 0
		_t = 0.0
	_yaw = cat.yaw
	_v = Vector3(v.x, 0, v.z).limit_length(FAST)
	_last = p
	global_transform = Transform3D(Basis(Vector3.UP, _yaw), Vector3(p.x, top(p), p.z))
	reset_physics_interpolation()
	if not cat.ride(self, Transform3D(Basis.IDENTITY, Vector3.DOWN * UNDER), &"stand"):
		on = false
		return
	cat.lift = UNDER                                     # for the eye of the player: it stays above the snow
	_hump.visible = true
	SnowCat.puff(global_position, 46, 1.6, Vector3.UP * 1.4)
	Sfx.play(&"land_snow", global_position, 5.0, 0.8)
	Porch.now.cat_in.coat = 1.0
	Bus.cat_did.emit(&"snow_swim", self)
	if swims == 1: Bus.thought.emit("Where is everybody?", 2.5)


## Called by the ride in every tick.
func steer(cat: Cat, _stick: Vector2, dt: float) -> void:
	var p := global_position
	var wish := cat.wish
	var home := Vector3(clampf(p.x, Porch.X0 + 0.8, Porch.X1 - 0.8), 0, Porch.Z1 - 0.5) - Vector3(p.x, 0, p.z)
	var out := Porch.beyond(p.x, p.z)
	if out > FAR or p.z < Porch.Z0 + 0.25 or _t > LONG or absf(p.x) > 12.0: wish = home.normalized()
	elif wish.length() < 0.15 and _t > 3.0: wish = home.normalized() * 0.7
	_v = _v.move_toward(wish * FAST, dt * (5.0 if wish.length() > 0.1 else 1.6))
	if _v.length() > 0.15: _yaw = rotate_toward(_yaw, atan2(-_v.x, -_v.z), TURN * dt)
	var ahead := Basis(Vector3.UP, _yaw) * Vector3.FORWARD
	p += ahead * _v.length() * maxf(ahead.dot(_v.normalized()), 0.25) * dt if _v.length() > 0.02 else Vector3.ZERO
	p.y = top(p)
	global_transform = Transform3D(Basis(Vector3.UP, _yaw), p)
	cat.lift = UNDER
	var step := p.distance_to(_last)
	if step > 0.055:
		way += step
		_last = p
		_clod(p - ahead * 0.10)
		if _n % 3 == 0: SnowCat.puff(p + ahead * 0.16, 2, 0.5, ahead * 0.5)
		if _n % 5 == 0: Sfx.play(&"step_snow", p, -4.0, 0.7)
	if Porch.beyond(p.x, p.z) < HOME and _t > 0.5 and _v.dot(home) > 0.0 and p.z > Porch.Z0: breach(cat)


## The roof of the tunnel breaks: small crumbs in the middle, some plates at the edges.
func _clod(p: Vector3) -> void:
	for i in 4:
		var big := pow(randf(), 2.6)
		var q := p + Basis(Vector3.UP, _yaw) * Vector3(randfn(0.0, 0.034) + signf(randf() - 0.5) * 0.050 * big, 0.0, randf_range(-0.03, 0.03))
		q.y = top(q) - 0.004
		_track.multimesh.set_instance_transform(_n % MOST, Transform3D(Basis.from_euler(Vector3(randf_range(-0.7, 0.7), randf() * TAU, randf_range(-0.7, 0.7))).scaled(Vector3.ONE * lerpf(0.22, 1.0, big)), q))
		_n += 1
	if _track.multimesh.visible_instance_count < MOST:
		_track.multimesh.visible_instance_count = mini(_n, MOST)


## The tail stands up like a fin, the rest nobody sees.
func pose_rider(goal: PackedVector3Array, _dt: float) -> void:
	const P := preload("res://src/cat/cat_motion_poses.gd")
	goal[P.TAIL_UP] = Vector3(1.35, 1.50, 1.30)
	goal[P.TAIL_SIDE] = Vector3(0.0, 0.10, 0.45) * sin(_t * 7.0) * clampf(_v.length(), 0.2, 1.0)
	goal[P.HEAD].x -= 0.25


func ride_words() -> String: return "Out of here"


func get_off(cat: Cat) -> Vector3:
	breach(cat)
	return Vector3.ZERO


## Out of the snow: near the porch over the rail, elsewhere like a dolphin.
func breach(cat: Cat) -> void:
	if not on: return
	var p := global_position
	var from := Vector3(p.x, p.y + 0.02, p.z)
	var v: Vector3
	if Porch.beyond(p.x, p.z) < 1.5:
		# not from below the rail: there is no way up
		var c := Vector3(clampf(p.x, Porch.X0, Porch.X1), 0.0, clampf(p.z, Porch.Z0 + 0.3, Porch.Z1))
		var off := Vector3(p.x, 0.0, p.z) - c
		if off.length() < HOME:
			from += (off.normalized() if off.length() > 0.02 else Vector3.BACK) * (HOME - off.length())
			from.y = top(from) + 0.02
		# The bird table is solid now. Surface on the free side of its roof.
		if from.x > Porch.X1 - 0.10 and absf(from.z - Garden.FEEDER.z) < 0.96:
			from.z = Garden.FEEDER.z + 0.96 if from.z >= Garden.FEEDER.z else Garden.FEEDER.z - 0.96
			from.y = top(from) + 0.02
		v = _over_the_rail(from)
		breaches += 1
	else:
		var ahead := Basis(Vector3.UP, _yaw) * Vector3.FORWARD
		v = (cat.wish if cat.wish.length() > 0.2 else ahead) * 2.3 + Vector3.UP * 4.6
		dive()
		leaps += 1
		if leaps == 3: Bus.trick.emit(&"snow_dolphin", "Dolphin", 30, from)
	_end(cat)
	_out = 0.0
	cat.global_transform = Transform3D(Basis(Vector3.UP, atan2(-v.x, -v.z)), from)
	cat.yaw = atan2(-v.x, -v.z)
	cat.reset_physics_interpolation()
	SnowCat.puff(from, 60, 2.0, Vector3.UP * 2.6)
	Sfx.play(&"snow_burst", from, -3.0, 1.2)
	cat.launch(v, &"snow", Vector2(5.5, 0.0) if v.y > 5.5 else Vector2.ZERO)


## The lowest leap that ends on the porch and touches neither the rail nor its posts.
func _over_the_rail(from: Vector3) -> Vector3:
	var to := Vector3(clampf(from.x, Porch.X0 + 0.95, Porch.X1 - 0.75), 0.0, clampf(from.z, Porch.Z0 + 0.9, Porch.Z1 - 0.95))
	if absf(to.x + 3.8) < 1.1 and to.z > Porch.Z1 - 1.0: to.z = Porch.Z1 - 1.1
	to.y = Porch.floor_at(to.x, to.z) + 0.05
	var v := Vector3.UP * 6.0
	for i in 16:
		var over := 1.15 + 0.12 * i                      # above the place where it begins
		var up := sqrt(2.0 * CatArc.G * over)
		var time := (up + sqrt(maxf(up * up - 2.0 * CatArc.G * (to.y - from.y), 0.0))) / CatArc.G
		v = (to - from) * Vector3(1, 0, 1) / time + Vector3.UP * up
		var free := true
		for j in 24:
			var t := time * j / 24.0
			var q := from + v * t - Vector3.UP * 0.5 * CatArc.G * t * t
			if absf(Porch.beyond(q.x, q.z)) < 0.20 and q.y < Porch.DECK + Porch.RAIL + 0.16: free = false
			if absf(q.x - Garden.FEEDER.x) < 0.38 and absf(q.z - Garden.FEEDER.z) < 0.38 and q.y < Garden.FEEDER.y + 2.10: free = false
		if free: break
	return v


## Back on the boards: what was it worth?
func _tell(cat: Cat) -> void:
	if way >= 1.0: Bus.trick.emit(&"snow_shark", "Shark fin %d m" % int(way), mini(int(way) * 8, 120), cat.global_position)
	way = 0.0


func _end(cat: Cat) -> void:
	on = false
	_hump.visible = false
	cat.lift = 0.0


func stop() -> void:
	_dive = 0.0
	way = 0.0
	if not on: return
	var cat := World.cat as Cat
	_end(cat)
	if cat and cat.mode == Cat.Mode.RIDE and cat.stunt.on == self: cat.get_off()
