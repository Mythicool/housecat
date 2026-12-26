class_name FirTree
extends Node3D
## The fir tree in the living room. It sways with the weight of the cat, and falls when the cat overdoes it.
## One can climb around the outside of it (an Area3D in the group "climbable"), walk below the branches, and drink the water in the stand.
## It leans like a mass on a spring. A firm stand holds it up to FIRM. Every near miss works the stand looser, down to TIP, so it takes some climbs. When the lean is more than that, the feet leave the floor and it falls into the room, slides along what it hits, and lies there.
##   FirTree.now.is_down()    raise(seconds)    puts it up again      loose_balls()  whole balls that lie around      hang(ball)  puts one back on its hook
## Bus.mischief: tree_down (100), tree_shake (6, a near miss).

enum { STAND, FALL, DOWN, RAISE }
const TIP := 0.165               ## radians of lean that it survives in a loose stand
const FIRM := 0.30               ## and in a firm one
const STIFF := 1.5               ## a firm stand holds so many times stronger than a loose one
const WORKS_LOOSE := 0.4         ## of the way from firm to loose, for every near miss
const SPRING := 13.0             ## how the stand holds it (1/s²): sways 0.57 times per second
const DAMP := 0.75
const PULL := 0.24               ## how far the weight of the cat bends it: radians/s² per metre and metre of height
const FOOT := 0.20               ## the stand tips over this edge
const FLAT := 1.665              ## it lies on the floor
const WAYS := 32                 ## directions for which we know how far it can fall
const REDS: Array[Color] = [Color(0.62, 0.035, 0.03), Color(0.45, 0.02, 0.03), Color(0.70, 0.07, 0.05)]

static var now: FirTree

var state := STAND
var lean := Vector2.ZERO         ## x and z part of the lean, radians
var hooks: Array[Dictionary] = []          ## {at, drop, ball: Prop or null, look, set, nr, phase}
var star: Prop
var crown: Area3D                ## the surface that can be climbed
var trunk: AnimatableBody3D

var _speed := Vector2.ZERO
var _way := 0.0                  ## direction of the fall
var _way_speed := 0.0
var _far := 0.0                  ## lean while it falls
var _far_speed := 0.0
var _limit := PackedFloat32Array()
var _all := Node3D.new()         ## tips over the edge of the stand
var _top := Node3D.new()         ## sways inside of the stand
var _stand: AnimatableBody3D
var _mats: Array[ShaderMaterial] = []
var _sets := {}                  ## look of the ball -> MultiMeshInstance3D
var _lamp := Node3D.new()
var _calm := 0.0
var _lying := 0.0               ## seconds since it stopped moving
var _awake := true
var _open := 0.0
var _swing := Vector2.ZERO       ## of the balls, against the tree
var _swing_speed := Vector2.ZERO
var _shook := -100.0
var loose := 0.0                 ## the stand: 0 firm .. 1 loose. raise() makes it firm again
var _gives_in := 0.0             ## seconds until the last near miss has made it looser
var _tip := TIP                  ## the part of the lean that bends in the stand, the rest tips over its edge. Glides to TIP in a fall, so the fall begins without a jump
var _needles := 0
var _next_needles := 0.0
var _jingle := 0.0
var _time := 0.0
var _slow := 0
var _half := 0                   ## which half of the balls moves in this tick
var _raise := [0.0, 1.0, 0.0]    ## time, seconds, lean at the start
var _to_drop: Array[Dictionary] = []
var _by_cat := false


static func place(root: Node3D, at: Vector3) -> FirTree:
	var t := FirTree.new()
	t.name = "FirTree"
	t.position = at
	root.add_child(t)
	return t


func _ready() -> void:
	now = self
	add_child(_all)
	_all.add_child(_top)
	var green := _material("set_fir")
	var bark := _material("set_fir_wood")
	var dark := _material("set_fir_shadow")
	var f := FirMake.new(bark)
	var half := f.twigs.size() / 2
	for i in 2:
		var a := i * half
		var b := half if i == 0 else f.twigs.size()
		FirMake.many(_top, "Needles%d" % i, FirMake.twig(i), f.twigs.slice(a, b), f.tones.slice(a, b), green).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	FirMake.many(_top, "Shade", FirMake.shadow_twig(), f.twigs, PackedColorArray(), dark).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	_build_stand()
	_build_lights(f)
	_build_bodies()
	_hang_all(f)
	f.wood.build(_top, "Wood")                   # includes the wire hooks left on the boughs
	for n in _top.find_children("*", "GeometryInstance3D", true, false): (n as GeometryInstance3D).extra_cull_margin = 0.6
	_pose()


func _exit_tree() -> void:
	if now == self: now = null


func _material(file: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/props/%s.gdshader" % file)
	_mats.append(m)
	return m


## A cast iron foot with four claws and a bowl for water. Three screws hold the trunk, not very well.
func _build_stand() -> void:
	var k := Kit.new()
	var iron := Mats.of("black_metal", Color(0.88, 1.74, 1.17))
	var steel := Mats.of("brushed_metal")
	# A rolled lip, a pinstripe and a low bead on the enamelled casting.
	k.lathe([[0, 0.028], [0.090, 0.028], [0.098, 0.031], [0.103, 0.037],
		[0.105, 0.042], [0.105, 0.045], [0.103, 0.047], [0.112, 0.119],
		[0.116, 0.122], [0.117, 0.125], [0.115, 0.128], [0.108, 0.128],
		[0.105, 0.126], [0.104, 0.120], [0.094, 0.050], [0.089, 0.044],
		[0.078, 0.040], [0, 0.040]], Kit.HERE, iron, 0, 32)
	k.tint = Color(0.86, 0.64, 0.36)
	k.lathe([[0.1052, 0.062], [0.1055, 0.064]], Kit.HERE, steel, 0, 32)
	k.tint = Color.WHITE
	for i in 4:
		k.frame = Transform3D(Basis(Vector3.UP, -TAU * i / 4.0 - 0.5), Vector3.ZERO)
		_stand_foot(k, iron)
	for i in 3:
		k.frame = Transform3D(Basis(Vector3.UP, -TAU * i / 3.0), Vector3.UP * 0.112)
		_clamp(k, iron, steel)
	k.frame = Kit.HERE
	# The water climbs the wall a little. A few fallen needles lie flat on it.
	var water := Mats.of("glass", Color(0.78, 0.88, 0.80))
	k.lathe([[0.101, 0.089], [0.099, 0.0874], [0.096, 0.087],
		[0.034, 0.087], [0.028, 0.0885]], Kit.HERE, water, 0, 32)
	for i in 7:
		var a := i * 2.72 + 0.46
		var p := Vector3(cos(a), 0, sin(a)) * (0.054 + 0.006 * i) + Vector3.UP * 0.0871
		var d := Vector3(cos(0.7 * i), 0, sin(0.7 * i))
		var h := d.cross(Vector3.UP) * 0.0009
		k.tint = Color(0.96, 0.87, 0.53) if i % 3 else Color(0.74, 0.65, 0.35)
		k.quad(p - h * 0.4 + d * 0.009, p + h * 0.4 + d * 0.009,
			p + h - d * 0.008, p - h - d * 0.008, iron)
	k.build(_all, "Stand")
	_stand = AnimatableBody3D.new()
	_stand.sync_to_physics = false
	_stand.collision_layer = World.L_FURNITURE
	_stand.collision_mask = 0
	_stand.set_meta("surf", &"metal")
	var c := CollisionShape3D.new()
	var s := CylinderShape3D.new()
	s.radius = 0.118
	s.height = 0.128
	c.shape = s
	c.position.y = 0.064
	_stand.add_child(c)
	_all.add_child(_stand)
	var drink := Water.new()
	drink.tree = self
	drink.verb = &"drink"
	drink.prompt = "Drink the tree's water"
	drink.rank = 1.1
	drink.put_on(_all, Vector3(0, 0.10, 0), 0.13)


## Each rib rises from a flat sole into a wide shoulder. It keys into
## the outer half of the bowl wall, clear of the water inside.
static func _stand_foot(k: Kit, iron: Material) -> void:
	k.extrude([[0.101, 0.054], [0.124, 0.054], [0.148, 0.048], [0.164, 0.038],
		[0.185, 0.013], [0.198, 0.000], [0.222, 0.000], [0.227, 0.005],
		[0.226, 0.011], [0.219, 0.016], [0.205, 0.020], [0.179, 0.052],
		[0.157, 0.070], [0.132, 0.080], [0.104, 0.090]], 0.026, Kit.HERE, iron, 0.0026)
	k.tint = Color(0.66, 0.79, 0.74)
	k.tube([Vector3(0.105, 0.087, 0), Vector3(0.132, 0.080, 0),
		Vector3(0.157, 0.070, 0), Vector3(0.179, 0.052, 0), Vector3(0.205, 0.020, 0),
		Vector3(0.216, 0.015, 0)], [0.007, 0.005, 0.004, 0.0035, 0.003, 0.001],
		Kit.HERE, iron, false, 0, 7)
	k.tint = Color.WHITE


## Pressure foot against the bark, threaded shank, hex boss and sliding T.
static func _clamp(k: Kit, iron: Material, steel: Material) -> void:
	var shaft := Kit.put(0, 0, 0, 0, 0, -90)
	k.lathe([[0.009, 0.027], [0.009, 0.032], [0.005, 0.034],
		[0.0042, 0.035], [0.0042, 0.133], [0.005, 0.134], [0.005, 0.141],
		[0.004, 0.142], [0, 0.142]], shaft, steel, 0, 8)
	k.lathe([[0.004, 0.101], [0.010, 0.101], [0.010, 0.113],
		[0.0085, 0.115], [0.004, 0.115]], shaft, iron, 0, 8)
	k.tint = Color(0.91, 0.72, 0.45)
	k.lathe([[0.008, 0.114], [0.008, 0.119], [0.0065, 0.120],
		[0.004, 0.120]], shaft, steel, 0, 6)
	k.tint = Color(0.55, 0.47, 0.38)
	for i in 4:
		var x := 0.121 + i * 0.003
		k.lathe([[0.0043, x], [0.0043, x + 0.0012]], shaft, steel, 0, 8)
	k.tint = Color.WHITE
	k.lathe([[0, -0.017], [0.0036, -0.016], [0.0036, -0.014],
		[0.0026, -0.013], [0.0026, 0.013], [0.0036, 0.014], [0.0036, 0.016], [0, 0.017]],
		Kit.put(0.138, 0, 0, 0, 90), steel, 0, 8)


func _build_lights(f: FirMake) -> void:
	_top.add_child(_lamp)
	_lamp.name = "Lights"
	var k := Kit.new()
	var warm := Fixtures.glow_mat(Color(1.0, 0.60, 0.22))
	(warm as ShaderMaterial).set_shader_parameter("body", Color(0.90, 0.80, 0.62))
	(warm as ShaderMaterial).set_shader_parameter("power", 16.0)
	k.lathe([[0.0, 0.0], [0.0034, 0.0015], [0.0042, 0.006], [0.0030, 0.012], [0.0, 0.017]], Kit.HERE, warm, 0.0, 8)
	k.lathe([[0.0013, -0.007], [0.0033, -0.0055], [0.0033, -0.002],
		[0.0042, -0.0015], [0.0042, 0.0014], [0.0028, 0.0018]],
		Kit.HERE, Mats.of("plastic", Color(0.08, 0.16, 0.08)), 0.0, 7)
	var places := []
	for i in f.lights.size():
		var p := f.lights[i]
		var out := Vector3(p.x, 0, p.z).normalized()
		var pose := Transform3D(Basis(out.cross(Vector3.UP), 0.5 + 0.7 * sin(i * 2.3)), p + Vector3.UP * 0.008)
		places.append(pose)
		f.wood.tube([p, pose * Vector3(0, -0.005, 0)], 0.0013, Kit.HERE, _mats[1], false, 0, 5)
	FirMake.many(_lamp, "Bulbs", k.mesh(), places).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if World.light == null: return
	World.light.add_lamp(&"fir", _lamp, Color(1.0, 0.66, 0.32), 0.42, 3.2, Vector3(0, 0.95, 0))
	var l: OmniLight3D = World.light.lamps[&"fir"].light
	l.shadow_enabled = false                       # a hundred small lights throw no shadow, and the tree itself would be in the way
	l.light_specular = 0.2


func _build_bodies() -> void:
	trunk = Trunk.new()
	(trunk as Trunk).tree = self
	trunk.sync_to_physics = false
	trunk.collision_layer = World.L_FURNITURE
	trunk.collision_mask = 0
	trunk.set_meta("surf", &"wood")
	var c := CollisionShape3D.new()
	var s := CylinderShape3D.new()
	s.radius = 0.034
	s.height = 1.80
	c.shape = s
	c.position.y = 1.02
	trunk.add_child(c)
	_top.add_child(trunk)
	# what the claws hold on to: the shape of the tree, a hand deep in the needles
	crown = Area3D.new()
	crown.collision_layer = World.L_INTERACT
	crown.collision_mask = 0
	crown.monitoring = false
	crown.set_meta("surf", &"plant")
	crown.add_to_group(&"climbable")
	var points := PackedVector3Array()
	for y: float in [0.34, 0.8, 1.3, 1.78, 1.86]:
		for i in 14: points.append(Vector3(cos(TAU * i / 14.0) * _hold(y), y, sin(TAU * i / 14.0) * _hold(y)))
	var h := ConvexPolygonShape3D.new()
	h.points = points
	var hc := CollisionShape3D.new()
	hc.shape = h
	crown.add_child(hc)
	_top.add_child(crown)


static func _hold(y: float) -> float:
	return maxf(FirMake.radius(y) - 0.13, 0.05)


# =====================================================================  balls

func _hang_all(f: FirMake) -> void:
	var n := RandomNumberGenerator.new()
	n.seed = 8
	var places := f.tips.duplicate()
	for i in range(places.size() - 1, 0, -1):
		var j := n.randi_range(0, i)
		var x: Dictionary = places[i]
		places[i] = places[j]
		places[j] = x
	var lists := {}
	for p: Dictionary in places:
		if hooks.size() >= 46: break
		var at: Vector3 = p.at
		if hooks.any(func(h: Dictionary) -> bool: return (h.at as Vector3).distance_to(at) < 0.155): continue
		var r: float = [0.026, 0.031, 0.036][n.randi() % 3] * (1.0 if at.y < 1.4 else 0.85)
		var o := {"size": r, "title": "red bauble"}
		match n.randi() % 6:
			0, 1:
				o.clear = true
				o.title = "glass bauble"
			2:
				o.color = Color(0.80, 0.56, 0.26)
				o.title = "gold bauble"
			3:
				o.color = REDS[1]
				o.shiny = false
			_: o.color = REDS[n.randi() % 3]
		var h := {"at": at + Vector3(0, -0.008, 0), "drop": r * 2.12 + 0.012, "ball": null, "look": o, "set": null, "nr": 0, "phase": n.randf_range(0.6, 1.4), "yaw": n.randf() * TAU}
		hooks.append(h)
		_wire_hook(f.wood, at, p.yaw, h.yaw, _mats[1])
		if at.y > 0.62:                            # only the paw makes a difference between a picture and a real thing
			var key := str(o)
			lists.get_or_add(key, []).append(h)
	for key: String in lists:
		var list: Array = lists[key]
		var set_ := FirMake.many(self, "Balls", PropLooks.of(&"bauble", (list[0] as Dictionary).look).mesh, list.map(func(_h: Dictionary) -> Transform3D: return Transform3D.IDENTITY))
		set_.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		set_.top_level = true
		set_.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		set_.custom_aabb = AABB(global_position - Vector3(2.4, 0.2, 2.4), Vector3(4.8, 2.6, 4.8))
		set_.transform = Transform3D.IDENTITY
		_sets[key] = set_
		for i in list.size():
			list[i].set = set_
			list[i].nr = i
	for h in hooks:
		if h.set == null: _make_real(h)
	star = Props.make(&"tree_star", global_transform * Transform3D(Basis(Vector3.UP, -0.9), Vector3(0, FirMake.HIGH - 0.055, 0)), {"title": "star of the tree"})
	star.freeze = true


## The hook stays on the branch if the ornament falls. Twist the lower
## return across the bauble's own wire loop, 11 mm below the bough.
static func _wire_hook(k: Kit, p: Vector3, branch: float, yaw: float, mat: Material) -> void:
	var side := Vector3(-sin(branch), 0.0, cos(branch))
	var crossbar := Basis(Vector3.UP, yaw).z
	if side.dot(crossbar) < 0.0: crossbar = -crossbar
	k.tint = Color(0.77, 0.59, 0.31)
	k.tube([-side * 0.003 - Vector3.UP * 0.002, -side * 0.003 + Vector3.UP * 0.0017,
		Vector3.UP * 0.0029, side * 0.003 + Vector3.UP * 0.0016,
		side * 0.003 - Vector3.UP * 0.002, crossbar * 0.003 - Vector3.UP * 0.009,
		crossbar * 0.002 - Vector3.UP * 0.012, -crossbar * 0.002 - Vector3.UP * 0.012,
		-crossbar * 0.003 - Vector3.UP * 0.008], 0.0006, p, mat, false, 0, 4)


## The place of a ball: it hangs straight down, and swings.
func _hanging(h: Dictionary, top := _top.global_transform) -> Transform3D:
	var at := top * (h.at as Vector3)
	var s: Vector2 = _swing * h.phase
	var b := Basis(Vector3(s.y, 0, -s.x).normalized(), s.length()) if s.length() > 0.0005 else Basis.IDENTITY
	return Transform3D(b * Basis(Vector3.UP, h.yaw), at - b.y * float(h.drop))


## A ball becomes a loose thing that hangs still, until something touches it.
func _make_real(h: Dictionary) -> Prop:
	var p := Props.make(&"bauble", _hanging(h), h.look)
	p.freeze = true
	p.home = p.global_transform
	h.ball = p
	if h.set: ((h.set as MultiMeshInstance3D).multimesh).set_instance_transform(h.nr, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -9, 0)))
	h.set = null
	return p


static func _hangs(h: Dictionary) -> bool:
	return h.ball != null and is_instance_valid(h.ball) and (h.ball as Prop).freeze and not (h.ball as Prop).carried and not (h.ball as Prop).is_broken


## Whole balls of the tree that lie somewhere in the house.
func loose_balls() -> Array[Prop]:
	var list: Array[Prop] = []
	for h in hooks:
		if h.set == null and is_instance_valid(h.ball) and not (h.ball as Prop).is_broken and not (h.ball as Prop).freeze: list.append(h.ball)
	return list


## Back on its hook. Robin calls it, one ball after the other.
func hang(ball: Prop) -> bool:
	if ball == star:
		star.freeze = true
		star.global_transform = _star_at()
		return true
	for h in hooks:
		if not is_instance_valid(h.ball) or h.ball != ball or state != STAND: continue
		ball.linear_velocity = Vector3.ZERO
		ball.angular_velocity = Vector3.ZERO
		ball.freeze = true
		ball.global_transform = _hanging(h)
		return true
	return false


func _drop(h: Dictionary, push: Vector3) -> void:
	if h.set == null and not _hangs(h): return
	var p: Prop = h.ball if h.set == null else _make_real(h)
	p.freeze = false
	p.sleeping = false
	p.linear_velocity = push + Vector3(randf_range(-0.5, 0.5), randf_range(0.0, 0.5), randf_range(-0.5, 0.5))
	p.angular_velocity = Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9))
	if _by_cat: p.touch(&"cat")


func _star_at() -> Transform3D:
	return _top.global_transform * Transform3D(Basis(Vector3.UP, -0.9), Vector3(0, FirMake.HIGH - 0.055, 0))


# =====================================================================  moving

func is_down() -> bool:
	return state == DOWN


## Something hits it. at: place in the world, impulse in newton seconds.
func shove(at: Vector3, impulse: Vector3) -> void:
	wake()
	_by_cat = true
	var high := clampf(at.y - global_position.y, 0.1, 2.0)
	_speed += Vector2(impulse.x, impulse.z) * high * 0.16


## Teeth pull at the garland. force: newtons, flat, a cat has 28. After two or three seconds of it the tree comes, to the side where the cat stands.
func pull(at: Vector3, force: Vector3, dt: float) -> void:
	wake()
	_by_cat = true
	var beat := 1.0 + 0.35 * sin(_time * 3.6)                # a cat pulls in jerks, and that works the stand loose
	_speed += Vector2(force.x, force.z) * (0.265 * beat * clampf(at.y - global_position.y + 0.55, 0.6, 1.3) * dt)


func wake() -> void:
	_awake = true
	_calm = 0.0


func climber() -> Cat:
	var cat := World.cat as Cat
	return cat if cat and cat.mode == Cat.Mode.CLIMB and not cat.climbing.is_empty() and cat.climbing.get("body") == crown else null


func _physics_process(dt: float) -> void:
	_time += dt
	if not _awake:
		_slow += 1
		if _slow % 6 == 0:
			_hours()
			if climber(): wake()
		return
	var cat := climber()
	match state:
		STAND: _sway(dt, cat)
		FALL: _fall(dt)
		RAISE: _go_up(dt)
	_swing_balls(dt)
	_pose()
	_open = move_toward(_open, 1.0 if cat else 0.0, dt * 3.0)
	_mats[0].set_shader_parameter("open_up", _open)
	var moves := cat != null or state == FALL or state == RAISE or _speed.length() > 0.004 or _swing.length() + _swing_speed.length() > 0.01 or _open > 0.0 or _gives_in > 0.0 or not _to_drop.is_empty()
	_calm = 0.0 if moves else _calm + dt
	if _calm > 0.4:
		_awake = false
		_pose(true)


func _sway(dt: float, cat: Cat) -> void:
	var push := Vector2.ZERO
	if cat:
		var p := cat.global_transform * Vector3(0, 0.07, 0) - global_position
		push = Vector2(p.x, p.z) * maxf(p.y, 0.0) * maxf(p.y, 0.0) * PULL * 9.8
		push *= 1.0 + 0.35 * absf(cat.speed)
		if cat.zooming or cat.running: push *= 1.25
		elif cat.sneaking: push *= 0.82               # a careful cat can reach the star
	if _gives_in > 0.0:
		_gives_in -= dt
		if _gives_in <= 0.0: loose = minf(loose + WORKS_LOOSE, 1.0)
	_speed += (push - lean * SPRING * lerpf(STIFF, 1.0, loose) - _speed * DAMP) * dt
	lean += _speed * dt
	var far := lean.length()
	if far > 0.085 and _time - _shook > 20.0:
		_shook = _time
		_gives_in = 4.0                            # not in the same swing, or the first near miss would already be the fall
		Bus.mischief.emit(&"tree_shake", self, 6, global_position + Vector3.UP * 1.2)
		World.noise(global_position + Vector3.UP, 0.35, &"tree", self)
	_shake_off(dt, _speed.length() + (0.15 if cat and absf(cat.speed) > 0.1 else 0.0))
	if far > lerpf(FIRM, TIP, loose): _begin_fall()


## Needles trickle, balls ring, and now and then one comes off.
func _shake_off(dt: float, how: float) -> void:
	_jingle -= dt
	_next_needles -= dt
	if how < 0.14: return
	if _jingle < 0.0:
		_jingle = randf_range(0.25, 0.7)
		Sfx.play(&"baubles", _top.global_transform * Vector3(0, randf_range(0.6, 1.6), 0), linear_to_db(clampf(how * 1.5, 0.12, 1.0)))
		World.noise(global_position + Vector3.UP, 0.12 + how * 0.2, &"tree", self)
	if _next_needles < 0.0 and _needles < 14:
		_next_needles = randf_range(1.1, 2.2)
		_needles += 1
		var a := randf() * TAU
		var y := randf_range(0.5, 1.3)
		Grains.burst(&"needles", _top.global_transform * Vector3(cos(a) * _hold(y), y, sin(a) * _hold(y)), 16, 0.35)
	if how > 0.32 and randf() < dt * 1.6:
		var h: Dictionary = hooks.pick_random()
		_drop(h, Vector3(_speed.x, 0, _speed.y))


func _swing_balls(dt: float) -> void:
	var pull := -_speed * 5.0 if state == STAND else -Vector2(cos(_way), sin(_way)) * minf(_far_speed, 2.0) * 3.0
	_swing_speed += (pull - _swing * 70.0 - _swing_speed * 1.6) * dt
	_swing += _swing_speed * dt


## Puts everything where the lean says.
func _pose(all := false) -> void:
	var tip := 0.0
	var l := lean
	if state != STAND:
		var d := Vector2(cos(_way), sin(_way))
		l = d * minf(_far, _tip)
		tip = maxf(_far - _tip, 0.0)
		var edge := Vector3(d.x, 0, d.y) * FOOT
		var turn := Basis(Vector3(d.y, 0, -d.x), tip)
		_all.transform = Transform3D(turn, edge - turn * edge)
	else: _all.transform = Transform3D.IDENTITY
	var far := l.length()
	var foot := Vector3(0, 0.09, 0)
	var b := Basis(Vector3(l.y, 0, -l.x) / far, far) if far > 1e-5 else Basis.IDENTITY
	_top.transform = Transform3D(b, foot - b * foot)
	var x := _top.global_transform
	var slow := -_speed * 0.10 if state == STAND else -Vector2(cos(_way), sin(_way)) * _far_speed * 0.10
	var cat := climber()
	var lag := Vector3(slow.x, -slow.length() * 0.2, slow.y)
	var weight := Vector4(cat.global_position.x, cat.global_position.y, cat.global_position.z, 1.0) if cat else Vector4.ZERO
	for m in _mats:
		m.set_shader_parameter(&"axis_at", x.origin)
		m.set_shader_parameter(&"axis_up", x.basis.y)
		m.set_shader_parameter(&"lag", lag)
		m.set_shader_parameter(&"weight", weight)
	# while it only sways, every tick moves half of the balls: nobody sees that, and it costs half
	_half = 1 - _half
	var step := 1 if all or state != STAND else 2
	for i in range(0 if step == 1 else _half, hooks.size(), step):
		var h := hooks[i]
		if h.set: (h.set as MultiMeshInstance3D).multimesh.set_instance_transform(h.nr, _hanging(h, x))
		elif _hangs(h): (h.ball as Prop).global_transform = _hanging(h, x)
	if star and is_instance_valid(star) and star.freeze and not star.carried and not star.is_broken: star.global_transform = _star_at()


# =====================================================================  falling

func _begin_fall() -> void:
	if _limit.is_empty(): _measure()
	state = FALL
	_way = atan2(lean.y, lean.x)
	_far = lean.length()
	_tip = _far
	_far_speed = maxf(_speed.dot(lean.normalized()), 0.22)
	_way_speed = 0.0
	_by_cat = true
	trunk.collision_layer = 0                      # it must not press the cat into the floor
	_stand.collision_layer = 0
	Sfx.play(&"door_creak", global_position + Vector3.UP * 0.2)
	World.noise(global_position + Vector3.UP, 0.4, &"tree", self)
	_to_drop = hooks.duplicate()
	_to_drop.shuffle()
	_to_drop.resize(int(_to_drop.size() * 0.8))


func _reach(way: float) -> float:
	var x := fposmod(way / TAU, 1.0) * WAYS
	var i := int(x) % WAYS
	return lerpf(_limit[i], _limit[(i + 1) % WAYS], x - floorf(x))


func _fall(dt: float) -> void:
	_tip = move_toward(_tip, TIP, dt * 0.25)
	_far_speed += (5.6 * sin(minf(_far, PI * 0.5)) * smoothstep(0.0, 0.5, _far) + 0.35) * dt
	_far += _far_speed * dt
	_way += _way_speed * dt
	var end := _reach(_way)
	if _far >= end:
		_far = end
		if _far_speed > 0.8: _bang(_far_speed)
		_far_speed = -_far_speed * 0.16 if _far_speed > 0.5 else 0.0
	if end < 1.3 and _far > end - 0.12:            # it leans on something: it slides to where there is more room
		var step := TAU / WAYS
		var slope := (_reach(_way + step) - _reach(_way - step)) / (2.0 * step)
		if absf(slope) < 0.02: slope = 0.05 if sin(_way) > 0.0 else -0.05        # exactly in the middle of the wall: to the open side of the room
		_way_speed += clampf(slope, -1.2, 1.2) * 5.0 * dt
	_way_speed *= 1.0 - 1.4 * dt
	if _far_speed > 0.5 and _to_drop.size() > 0 and randf() < 0.35 + _far * 0.4: _let_fall(1)
	if absf(_far_speed) < 0.05 and absf(_way_speed) < 0.03 and _far > end - 0.02:
		_lying += dt
		if _lying > 0.5: _settle()
	else: _lying = 0.0


func _let_fall(count: int) -> void:
	for i in count:
		if _to_drop.is_empty(): return
		var d := Vector3(cos(_way), 0, sin(_way))
		_drop(_to_drop.pop_back(), d * _far_speed * 0.7)


## The crown hits the floor or the furniture.
func _bang(speed: float) -> void:
	var x := _top.global_transform
	var at := x * Vector3(0, 1.3, 0)
	var loud := clampf(speed / 3.0, 0.2, 1.0)
	Sfx.impact(&"wood", &"wood", speed * 1.6, x * Vector3(0, 0.9, 0), 1.2)
	Sfx.play(&"baubles", at, linear_to_db(loud))
	Sfx.play(&"rustle", at, linear_to_db(loud))
	World.noise(at, loud, &"tree", self)
	if World.cam and World.cam.has_method(&"kick"): World.cam.kick(0.5 * loud)
	if loud < 0.5: return
	for i in 5:
		var p := x * Vector3(0, 0.45 + i * 0.36, 0)
		Props.later(func() -> void: Grains.heap(&"needles", p + Vector3.UP * 0.12, 620, 0.46, 0.35))
	if star and is_instance_valid(star) and star.freeze:
		star.touch(&"cat" if _by_cat else &"")
		star.linear_velocity = Vector3(cos(_way), 0.4, sin(_way)) * 1.1
		star.angular_velocity = Vector3(randf_range(-5, 5), 3, randf_range(-5, 5))
	for p in Props.near(at, 1.1):
		if p.freeze or p.kind == &"bauble": continue
		var q := p.global_position - x.origin
		var beside := q - x.basis.y * q.dot(x.basis.y)
		if beside.length() < 0.45: p.shove(p.center(), (beside.normalized() * 0.8 + Vector3.UP * 0.5) * p.mass * loud)


func _settle() -> void:
	state = DOWN
	_calm = 0.0
	_speed = Vector2.ZERO
	lean = Vector2.ZERO
	_let_fall(3)
	_to_drop.clear()
	trunk.collision_layer = World.L_FURNITURE
	_stand.collision_layer = World.L_FURNITURE
	Bus.mischief.emit(&"tree_down", self, 100, _top.global_transform * Vector3(0, 1.0, 0))
	Bus.cat_did.emit(&"tree_down", self)


## Puts it up again. Robin holds it meanwhile.
func raise(seconds := 2.8) -> void:
	if state != DOWN: return
	state = RAISE
	_raise = [0.0, seconds, _far]
	trunk.collision_layer = 0
	wake()
	Sfx.play(&"rustle", global_position + Vector3.UP * 0.6)


func _go_up(dt: float) -> void:
	_raise[0] += dt / _raise[1]
	var s: float = clampf(_raise[0], 0.0, 1.0)
	var before := _far
	_far = _raise[2] * (1.0 - s * s * (3.0 - 2.0 * s))
	_far_speed = (_far - before) / dt
	if s < 1.0: return
	state = STAND
	_gives_in = 0.0
	loose = 0.0                                   # somebody has tightened the screws
	lean = Vector2.ZERO
	_far_speed = 0.0
	_speed = Vector2(cos(_way), sin(_way)) * -0.12
	_needles = 0
	trunk.collision_layer = World.L_FURNITURE


## How far it can fall in every direction before the trunk meets something. The floor is in all of them.
func _measure() -> void:
	var space := get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var s := SphereShape3D.new()
	s.radius = 0.09
	q.shape = s
	q.collision_mask = World.SOLID
	q.exclude = [trunk.get_rid(), _stand.get_rid()]
	_limit.resize(WAYS)
	for i in WAYS:
		var a := TAU * i / WAYS
		var d := Vector3(cos(a), 0, sin(a))
		_limit[i] = FLAT
		var far := TIP
		while far < FLAT and _limit[i] == FLAT:
			far += 0.06
			var up := d * sin(far) + Vector3.UP * cos(far)
			for y: float in [1.95, 1.6, 1.25, 0.9, 0.55]:
				var p := global_position + d * FOOT * (1.0 - cos(far - TIP)) + Vector3.UP * FOOT * sin(far - TIP) + up * y
				if p.y < 0.14: continue
				q.transform.origin = p
				if not space.intersect_shape(q, 1).is_empty():
					_limit[i] = far - 0.03
					break


# =====================================================================  the rest

func _hours() -> void:
	if World.light == null or not World.light.automatic or World.clock == null: return
	World.light.switch(&"fir", World.clock.hour >= 16.3 and World.clock.hour < 22.6 and state != DOWN)


## The trunk can be hit by a paw.
class Trunk extends AnimatableBody3D:
	var tree: FirTree

	func shove(at: Vector3, impulse: Vector3) -> void:
		tree.shove(at, impulse)


## Every cat prefers the water in the stand to the water in the bowl.
class Water extends Interact:
	var tree: FirTree

	func can(cat: Cat) -> bool:
		if tree.state != FirTree.STAND: return false
		mouth = global_position + Vector3(0, -0.012, 0)
		var at: Variant = around(cat, global_position, 0.30)
		if at == null: return false
		spot = at
		return true

	func tick(cat: Cat, dt: float) -> bool:
		time += dt
		give(&"water", dt / 6.0)
		if fmod(time, 1.6) < dt and time > 1.0: tree.shove(cat.global_position + Vector3.UP * 0.3, Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)))
		return time < 6.0
