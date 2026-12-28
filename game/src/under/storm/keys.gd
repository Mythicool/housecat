extends Node3D
## Forty lost keys on a brass ring below the sky, and a red tassel that hangs through the middle of it. The cat bites the tassel, the stick swings it, and after two good swings all keys ring together.
##   rang                    all of them, that is what the house above hears
##   struck(number, loud)    each single one, for whoever makes the sound (T10). own_sound = false: then this file is silent
##   end()                   where the tassel can be bitten            has_cat()
##   wind(much)              0 .. 1: they fall upwards                 blown(from, way, power)   a sneeze
## Ring and tassel are two pendulums on one nail. The cat hangs on the tassel, the ring follows it late, and that is why the keys clash.

signal rang()
signal struck(no: int, loud: float)

const Shapes := preload("res://src/under/storm/key_shapes.gd")
const Work := preload("res://src/under/shell_work.gd")
const Close := preload("res://src/under/close.gd")
const Giant := preload("res://src/under/giant.gd")

const HOOK := Vector3(36.0, 23.9, 0.0)
const DEEP := 3.1                ## from the nail to the ring
const LONG := 3.5                ## and to the end of the tassel
const SOFT := 0.55               ## of the tassel can be bitten, metres from its end
const FORGIVES := 0.50           ## metres between teeth and velvet that still count
const PULL := 15.0               ## metres per second², a cat on a string swings fast
const PUSH := 3.3                ## of the stick
const GOOD := 0.33               ## radians: a good swing
const SWINGS := 2
const MOST := Vector2(0.24, 0.62)          ## x: the beams are near, z: free
const RESTS := 0.45
const CATCH := 4.4               ## metres to the side from which the jump key finds the tassel
const MISSED := 7.0              ## metres of a fall after which it was a miss
## Bell ringers call it rounds: eight bells, five times, and in each round some of them have changed their places. Half tones from the deepest.
const PEAL: Array[int] = [12, 11, 9, 7, 5, 4, 2, 0,  11, 12, 7, 9, 4, 5, 0, 2,  11, 7, 12, 4, 9, 0, 5, 2,  7, 11, 4, 12, 0, 9, 2, 5,  12, 11, 9, 7, 5, 4, 2, 0]
const STROKE := 0.085

var own_sound := true
var swings := 0                  ## good ones of this bite
var may_ring := true
var misses := 0
var cost_usec := 0

var _ring: Node3D
var _tassel: Node3D
var _mat: ShaderMaterial
var _t := Vector2.ZERO           ## angle of the tassel along x and z
var _tv := Vector2.ZERO
var _b := Vector2.ZERO           ## and of the ring
var _bv := Vector2.ZERO
var _s := Vector2.ZERO           ## how the keys hang in the ring
var _sv := Vector2.ZERO
var _shiver := 0.0
var _lift := 0.0
var _lift_to := 0.0
var _clock := 0.0
var _peak := 0.0
var _peal := -1.0                ## seconds since all of them ring
var _next := 0
var _jingle := 0.0
var _bite: CatBite
var _v_end := Vector3.ZERO
var _near := false               ## the cat has jumped past it
var _finder := Callable()


class Hold extends CatGrips.Grip:
	var keys: Node3D
	func begin(b: CatBite) -> void:
		super(b)
		keys.call(&"_taken", b)
	func end(_why: StringName) -> void: if is_instance_valid(keys): keys.call(&"_freed")
	func v() -> Vector3: return keys.get(&"_v_end")
	func minds_walls() -> bool: return false
	func far() -> float: return 1.0
	func surf() -> StringName: return &"fabric"
	func words() -> String: return "Forty keys"


func build(under: Node3D) -> void:
	name = "Keys"
	position = HOOK
	process_physics_priority = -20          # before the cat, so that the teeth know where it is now
	add_to_group(&"under_blow")
	set_meta(&"blow_box", AABB(HOOK + Vector3(-1.9, -LONG, -1.9), Vector3(3.8, 1.4, 3.8)))
	_mat = ShaderMaterial.new()
	Close.need_cracks()
	_mat.shader = load("res://shaders/under/storm_keys.gdshader")
	Close.give_maps(_mat)
	var red := Giant.old("velvet", Color(1.05, 0.075, 0.095), 1.0, {"dust": 0.25, "worn": 0.0, "grime": 0.35})
	var iron := Giant.old("black_metal", Color(1.2, 0.95, 0.8), 6.0, {"dust": 0.2, "worn": 0.7, "grime": 0.9})
	await under.call(&"breath")
	_ring = Node3D.new()
	_ring.name = "Ring"
	add_child(_ring)
	_tassel = Node3D.new()
	_tassel.name = "Tassel"
	add_child(_tassel)
	var keys := Work.show(_ring, "FortyKeys", await Work.mesh(under, func(k: Kit) -> void: Shapes.all(k, _mat)))
	keys.position.y = -DEEP
	keys.custom_aabb = AABB(Vector3(-3.0, -1.4, -3.0), Vector3(6.0, 3.2, 6.0))
	Work.show(_ring, "Cords", await Work.mesh(under, func(k: Kit) -> void: _cords(k, red, _mat)))
	Work.show(_tassel, "Velvet", await Work.mesh(under, func(k: Kit) -> void: _velvet(k, red, _mat)))
	Work.show(self, "Nail", await Work.mesh(under, func(k: Kit) -> void:
		k.tube([Vector3(0.02, 0.3, 0), Vector3(0, 0.04, 0), Vector3(0.10, -0.04, 0), Vector3(0.0, -0.13, 0), Vector3(-0.12, -0.05, 0), Vector3(-0.10, 0.04, 0)], [0.05, 0.05, 0.05, 0.05, 0.045, 0.02], Kit.HERE, iron, true, 1, 12)), false)
	_show()


## Two strands around each other.
static func _cord(k: Kit, a: Vector3, b: Vector3, r: float, mat: Material) -> void:
	var way := b - a
	var side := way.cross(Vector3(0.3, 0.1, 1.0)).normalized()
	var other := way.normalized().cross(side)
	var n := int(way.length() / 0.055)
	for s: float in [0.0, PI]:
		var p := []
		for i in n + 1:
			var w := i * 0.62 + s
			p.append(a + way * (i / float(n)) + (side * cos(w) + other * sin(w)) * r * 0.55)
		k.tube(p, r * 0.62, Kit.HERE, mat, true, 1, 7)


static func _cords(k: Kit, red: Material, metal: Material) -> void:
	for i in 3:
		# Leave the keys on either side free to swing past the knot.
		var a := (roundf(i * Shapes.COUNT / 3.0) + 1.5) * TAU / Shapes.COUNT
		var foot := Vector3(cos(a) * Shapes.RING, -DEEP, sin(a) * Shapes.RING)
		_cord(k, Vector3(cos(a) * 0.05, -0.10, sin(a) * 0.05), foot + Vector3.UP * 0.10, 0.040, red)
		var loop := []
		for j in 17: loop.append(foot + Vector3(cos(a), 0, sin(a)) * sin(j * TAU / 16.0) * 0.075 + Vector3.UP * cos(j * TAU / 16.0) * 0.091)
		k.tube(loop, 0.034, Kit.HERE, red, false, 0, 9)
		k.sphere(Vector3(0.075, 0.095, 0.075), foot + Vector3.UP * 0.15, red, 14)
	k.tint = Color(0.72, 0.50, 0.23, Shapes.NONE)
	k.lathe([[0.02, 0.0], [0.085, 0.01], [0.095, 0.05], [0.06, 0.09], [0.02, 0.10]], Vector3(0, -0.20, 0), metal, 0.006, 20)


static func _velvet(k: Kit, red: Material, metal: Material) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 40
	_cord(k, Vector3(0, -0.10, 0), Vector3(0, -2.36, 0), 0.046, red)
	k.sphere(Vector3(0.135, 0.120, 0.135), Vector3(0, -2.42, 0), red, 24)
	k.tint = Color(0.72, 0.50, 0.23, Shapes.NONE)
	k.lathe([[0.03, 0.0], [0.150, 0.0], [0.169, 0.012], [0.169, 0.021], [0.151, 0.029],
		[0.151, 0.080], [0.167, 0.088], [0.166, 0.097], [0.130, 0.110], [0.03, 0.116]], Vector3(0, -2.62, 0), metal, 0.003, 36)
	# Interlaced gilt wire on the ferrule. It swings with the tassel.
	k.tint = Color(0.92, 0.71, 0.36, Shapes.NONE)
	for side in [-1.0, 1.0]:
		var wire := []
		for j in 73:
			var a := TAU * j / 72.0
			wire.append(Vector3(0.154 * cos(a), -2.566 + side * 0.023 * cos(a * 12.0), 0.154 * sin(a)))
		k.tube(wire, 0.006, Kit.HERE, metal, false, 0, 6)
	# The knot ends well above the loose strands. From the crown the cat
	# sees into the bundle, including the darker ends inside the fringe.
	k.tint = Color(0.46, 0.31, 0.32)
	k.lathe([[0.0, 0.0], [0.066, 0.040], [0.131, 0.19], [0.140, 0.44], [0.118, 0.63]], Vector3(0, -3.24, 0), red, 0.018, 24)
	for i in 134:
		var outer := i < 68
		var a := i * 2.399963 + rng.randf_range(-0.012, 0.012)
		var out := Vector3(cos(a), 0, sin(a))
		var tangent := out.cross(Vector3.UP)
		var r := rng.randf_range(0.171, 0.201) if outer else 0.151 * sqrt((i - 67.5) / 66.0)
		var long := rng.randf_range(0.79, 0.89) if outer else rng.randf_range(0.80, 0.90)
		var twist := rng.randf_range(-0.023, 0.023)
		var curl := rng.randf_range(-0.013, 0.018)
		var shade := rng.randf_range(0.74, 1.16) if outer else rng.randf_range(0.46, 0.83)
		k.tint = Color(shade, shade * 0.93, shade * 0.91)
		var strand := []
		for j in 7:
			var f := j / 6.0
			var radius := lerpf(minf(0.136, r), r, 1.0 - pow(1.0 - f, 3)) + curl * sin(PI * f)
			var sideways := twist * f + 0.008 * sin(f * 5.0 + i) * f
			strand.append(Vector3(0, -2.60 - long * f, 0) + out * radius + tangent * sideways)
		# The cut ends open into smaller yarns. Keep the last fibre at
		# the bite height, with the others curling away a little sooner.
		var tip: Vector3 = strand.pop_back()
		var split := tip.lerp(strand.back(), 0.24 + 0.11 * sin(i * 1.35))
		strand.append(split)
		strand.append(split.lerp(tip, 0.54))
		k.tube(strand, [0.014, 0.016, 0.017, 0.017, 0.017, 0.016, 0.013, 0.002], Kit.HERE, red, false, 0, 6)
		for j in 3:
			var turn := TAU * j / 3.0 + i * 0.73
			var splay := out * cos(turn) + tangent * sin(turn)
			var bend := splay.cross(Vector3.UP) * sin(i + j * 1.71)
			var end := tip + splay * (0.013 + 0.006 * cos(i + j)) + bend * 0.009
			if j > 0: end.y += 0.006 * j + 0.004 * sin(i * 1.1)
			var gleam := shade * (1.12 + 0.22 * sin(turn))
			k.tint = Color(gleam, gleam * 0.96, gleam)
			k.tube([split + splay * 0.005, split.lerp(end, 0.4) - bend * 0.004,
				split.lerp(end, 0.8) + bend * 0.002, end], [0.0075, 0.0066, 0.0045, 0.0006], Kit.HERE, red, false, 0, 5)
	k.tint = Color.WHITE


# --- coming and going ---

func wake() -> void:
	if not _finder.is_valid(): _finder = _find
	if not CatBite.finders.has(_finder): CatBite.finders.append(_finder)
	if not CatStunt.catchers.has(aimed): CatStunt.catchers.append(aimed)
	_still()
	set_physics_process(true)


func sleep() -> void:
	CatBite.finders.erase(_finder)
	CatStunt.catchers.erase(aimed)
	if has_cat(): _bite.let_go(&"gone")
	_bite = null
	_still()
	set_physics_process(false)


func _still() -> void:
	_t = Vector2.ZERO
	_tv = Vector2.ZERO
	_b = Vector2.ZERO
	_bv = Vector2.ZERO
	_s = Vector2.ZERO
	_sv = Vector2.ZERO
	_v_end = Vector3.ZERO
	_shiver = 0.0
	_lift = 0.0
	_lift_to = 0.0
	_peal = -1.0
	_near = false
	may_ring = true
	_show()


# --- the teeth ---

func has_cat() -> bool: return is_instance_valid(_bite) and _bite.on and _bite.grip is Hold


func end() -> Vector3: return _tassel.global_transform * Vector3(0, -LONG, 0)


func _find(bite: CatBite, nose: Vector3, reach: float) -> Array:
	if not is_visible_in_tree() or nose.distance_squared_to(end()) > 9.0: return []
	var p := _tassel.global_transform.affine_inverse() * nose
	var at := Vector3(0, clampf(p.y, -LONG, -LONG + SOFT), 0)
	var far := p.distance_to(at)
	if far > reach + FORGIVES: return []
	var cat := bite.cat
	if cat.mode == Cat.Mode.LEAP and not cat.jump.is_empty() and float(cat.jump.t) > 0.0: cat.leap.fall(cat.velocity, cat.velocity.y)          # in the middle of a hop: now the teeth decide where it goes
	var g := Hold.new()
	g.keys = self
	g.body = _tassel
	g.local = at
	return [[g, minf(maxf(far - FORGIVES, 0.0), reach - 0.02)]]


func _taken(b: CatBite) -> void:
	_bite = b
	_near = false
	swings = 0
	_peak = 0.0
	var v := b.cat.velocity
	_tv += Vector2(v.x, v.z) / LONG * 0.55
	_shiver = maxf(_shiver, 0.18)
	b.cat.set_meta(&"taste", Vector2(1.3, 0.12))
	Sfx.play(&"cloth", end(), 6.0, 0.7)
	_clash(0.45)
	World.noise(end(), 0.3, &"keys", b.cat)


func _freed() -> void:
	if is_instance_valid(_bite): _bite.cat.remove_meta(&"taste")
	_bite = null


## For CatStunt.catchers: the speed that brings the teeth to the velvet, or ZERO.
func aimed(cat: Cat) -> Vector3:
	if not is_visible_in_tree() or World.cam == null or not World.cam.has_method(&"aim_dir"): return Vector3.ZERO
	var goal := end() + Vector3.UP * 0.12
	var feet := cat.global_position
	var off := goal - feet
	var flat := Vector3(off.x, 0.0, off.z)
	if flat.length() > CATCH or off.y < 0.5 or off.y > 3.2: return Vector3.ZERO
	var eye: Vector3 = World.cam.call(&"aim_from")
	if (goal - eye).angle_to(World.cam.call(&"aim_dir")) > (0.75 if flat.length() < 1.4 else 0.55): return Vector3.ZERO
	var ahead := flat.normalized() if flat.length() > 0.15 else cat.ahead()
	var d := goal - ahead * 0.26 - Vector3.UP * 0.165 - feet
	var pull := cat.leap.pull()
	# it arrives a little before the top of its way, so there is a moment in which the teeth can close
	var t := sqrt(2.0 * maxf(d.y + 0.12, 0.2) / pull) * 0.86
	t = maxf(t, Vector2(d.x, d.z).length() / 6.4)
	return Vector3(d.x / t, d.y / t + 0.5 * pull * t, d.z / t)


# --- others ---

func wind(much: float) -> void: _lift_to = clampf(much, 0.0, 1.0)


func blown(_from: Vector3, way: Vector3, power: float) -> void:
	_bv += Vector2(way.x, way.z) * power * 1.6
	_tv += Vector2(way.x, way.z) * power * 1.8
	_shiver = maxf(_shiver, 0.5 * power)
	_clash(power)


func kick(v: Vector2, much: float) -> void:
	_bv += v
	_shiver = maxf(_shiver, much)


# --- the tick ---

func _physics_process(dt: float) -> void:
	var t0 := Time.get_ticks_usec()
	var cat := World.cat as Cat
	var held := has_cat()
	_clock += dt * (1.0 + 1.4 * _lift)
	_lift = lerpf(_lift, _lift_to, 1.0 - exp(-2.2 * dt))
	var push := Vector2(cat.wish.x, cat.wish.z) * PUSH if held else Vector2.ZERO
	var before := end()
	var old := _tv
	_tv += (-_t * PULL / LONG + push / LONG - _tv * (0.10 if held else 0.55)) * dt
	_t += _tv * dt
	_hit_beam(held)
	_bv += (-_b * PULL / DEEP * 1.3 - _bv * 0.35 + (_t - _b) * (7.0 if held else 1.2)) * dt
	_b += _bv * dt
	_b = _b.clamp(-MOST, MOST)
	# what hangs in the ring hangs straight down, and comes there too late
	_sv += ((-_b * 1.15 - _s) * 34.0 - _sv * 2.6 - (_bv - _sv * 0.1) * 1.8) * dt
	_s += _sv * dt
	_shiver = maxf(_shiver * exp(-1.5 * dt), maxf(clampf(_bv.length() * 0.10, 0.0, 0.16), _lift * 0.22))
	_show()
	_v_end = _v_end.lerp((end() - before) / dt, 0.7)
	if held: _count(old)
	else: _watch(cat)
	_sound(dt)
	cost_usec = Time.get_ticks_usec() - t0


## Along x a beam is in the way: the ring strikes it, that is loud, and it comes back.
func _hit_beam(held: bool) -> void:
	for i in 2:
		if absf(_t[i]) <= MOST[i]: continue
		_t[i] = signf(_t[i]) * MOST[i]
		if absf(_tv[i]) > 0.25:
			_clash(clampf(absf(_tv[i]) * 0.5, 0.2, 0.8))
			_shiver = maxf(_shiver, 0.3)
			if held and World.cam and World.cat.camera: World.cat.camera.kick(0.08)
		_tv[i] *= -0.45


func _show() -> void:
	_tassel.basis = _hang(_t)
	_ring.basis = _hang(_b)
	if _mat == null: return
	_mat.set_shader_parameter("sway", Vector3(_s.x, 0.0, _s.y))
	_mat.set_shader_parameter("shiver", _shiver)
	_mat.set_shader_parameter("lift", _lift)
	_mat.set_shader_parameter("clock", _clock)


static func _hang(a: Vector2) -> Basis:
	return Basis(Quaternion(Vector3.DOWN, Vector3(sin(a.x), -cos(a.length()), sin(a.y)).normalized())) if a.length_squared() > 1e-9 else Basis.IDENTITY


## A swing is good when it turns around far enough outside.
func _count(old: Vector2) -> void:
	_peak = maxf(_peak, _t.length())
	if old.dot(_t) <= 0.0 or _tv.dot(_t) > 0.0: return          # it has not turned around in this tick
	var loud := clampf(_peak / GOOD, 0.0, 1.3)
	_clash(0.30 + 0.5 * loud)
	_shiver = maxf(_shiver, 0.25 * loud)
	World.noise(end(), 0.25 + 0.2 * loud, &"keys", World.cat)
	if _peak >= GOOD * (0.62 if absf(_t.x) > absf(_t.y) else 1.0):
		swings += 1
		if swings >= SWINGS and may_ring: ring()
	_peak = 0.0


## All forty.
func ring() -> void:
	if not may_ring: return
	may_ring = false
	swings = 0
	_peal = 0.0
	_next = 0
	_shiver = 1.1
	World.noise(end(), 1.0, &"keys", World.cat)
	rang.emit()


# --- what one hears ---

func _sound(dt: float) -> void:
	_jingle -= dt
	if _peal >= 0.0:
		_peal += dt
		_shiver = maxf(_shiver, lerpf(0.9, 0.2, _peal / (STROKE * PEAL.size())))
		while _next < PEAL.size() and _peal >= _next * STROKE:
			_strike(_next, 1.0)
			_next += 1
		if _next >= PEAL.size(): _peal = -1.0
	elif _jingle <= 0.0 and _shiver > 0.09:
		_jingle = lerpf(0.42, 0.10, clampf(_shiver * 1.6, 0.0, 1.0)) * randf_range(0.7, 1.3)
		_strike(randi() % PEAL.size(), clampf(_shiver, 0.08, 0.5))


func _strike(no: int, loud: float) -> void:
	struck.emit(no, loud)
	if not own_sound: return
	var at := HOOK + Vector3(cos(no * 2.4) * 1.7, -DEEP - 0.5, sin(no * 2.4) * 1.7)
	var db := 20.0 * log(maxf(loud, 0.05)) / 2.302585
	Sfx.play(&"bell_found", at, db + 9.0, pow(2.0, (PEAL[no % PEAL.size()] - 5) / 12.0))
	if no % 2 == 0: Sfx.play(&"keys", at, db + 20.0, randf_range(0.40, 0.62))


func _clash(loud: float) -> void:
	if own_sound: Sfx.play(&"keys", HOOK + Vector3.DOWN * (DEEP + 0.4), 20.0 * log(maxf(loud, 0.05)) / 2.302585 + 23.0, randf_range(0.34, 0.46))
	for i in 3: _strike(randi() % PEAL.size(), loud * 0.5)


# --- beside it ---

## Whoever jumps at it and closes the teeth on nothing falls for a long time.
func _watch(cat: Cat) -> void:
	if cat.mode == Cat.Mode.FALL or cat.mode == Cat.Mode.FLOP:
		var far := cat.global_position.distance_to(end())
		if far < 1.5:
			if not _near: kick(Vector2(cat.velocity.x, cat.velocity.z) * 0.06, 0.25)
			_near = true
		elif _near and end().y - cat.global_position.y > MISSED and cat.velocity.y < -2.0:
			_near = false
			misses += 1
			cat.look(&"keys", {"pupil": 1.0, "puff": 0.7})
			get_tree().create_timer(1.6, false).timeout.connect(func() -> void: if is_instance_valid(cat): cat.look(&"keys", {}))
			Bus.trick.emit(&"under_postponed", "Audit postponed", 20, cat.global_position)
			Bus.moment.emit(0.95, cat.global_position)
	elif cat.mode != Cat.Mode.LEAP: _near = false
