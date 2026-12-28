extends Node3D
## The place in the sun. The light of a crack falls on a round cushion on top of the southern hill. Whoever lies down there makes the hall quieter: the light gets warmer, the organ softer, the lint nearly stands still.
## After 3.5 seconds is_loafing() is true, and whoever lives here may come and sit down (T7).

const Work := preload("res://src/under/shell_work.gd")
const Wool := preload("res://src/under/dunes/wool.gd")
const Land := preload("res://src/under/dunes/land.gd")
const Wear := preload("res://src/under/dunes/wear.gd")
const WIDE := 0.80
const LOOPS := 48
const PROFILE := [Vector2(0.004, 0.0), Vector2(0.10, 0.0), Vector2(0.22, 0.008), Vector2(0.34, 0.03),
	Vector2(0.46, 0.07), Vector2(0.56, 0.105), Vector2(0.65, 0.115), Vector2(0.73, 0.095),
	Vector2(0.785, 0.045), Vector2(WIDE, -0.02), Vector2(0.78, -0.10), Vector2(0.70, -0.24)]
const HOLLOW := 0.10                           ## the cushion stands so high above the wool in the middle, its rim is higher
const COMES := 3.5
const DYES: Array[Color] = [Color(0.34, 0.25, 0.14, 0.0), Color(0.36, 0.20, 0.07, 0.0), Color(0.36, 0.10, 0.05, 0.0)]
const REST: Array[StringName] = [&"loaf", &"lie", &"sleep", &"curl", &"groom"]
const QUIET := -7.0                            ## decibels for everything but the cat

var place := Vector3.ZERO
var calm := 0.0
var since := 0.0                               ## seconds of rest
var _nest: Interact
var _air: Node
var _lamp: OmniLight3D
var _tell := 0.0
var _bus := {}                                 ## bus -> its loudness before the rest


func build(under: Node3D, land: RefCounted, mat: Material) -> void:
	name = "SunPlace"
	_air = under.get(&"air")
	var at := Vector3(Land.SUN.x, land.at(Land.SUN.x, Land.SUN.z), Land.SUN.z)
	place = at + Vector3.UP * HOLLOW
	var made: Array[ArrayMesh] = []
	var body := ConcavePolygonShape3D.new()
	await under.call(&"aside", func() -> void:
		var buf := _cushion(at)
		made.append(buf.mesh(mat))
		body.set_faces(buf.faces()))
	Work.show(self, "Cushion", made[0])
	var b := StaticBody3D.new()
	b.name = "CushionBody"
	b.collision_layer = World.L_FURNITURE
	b.collision_mask = 0
	var c := CollisionShape3D.new()
	c.shape = body
	b.add_child(c)
	Kit.mark(b, &"fabric")
	b.set_meta(&"bounce", 0.75)
	b.set_meta(&"warm", true)
	add_child(b)
	_nest = Uses.Nest.new()
	_nest.prompt = "Lie in the sun"
	_nest.rank = 1.6
	_nest.spot = Transform3D(Basis(Vector3.UP, -0.5), place)
	_nest.put_on(self, place + Vector3.UP * 0.05, 0.45)
	if _air: _lamp = _air.call(&"fill", &"dunes_sun", place + Vector3(0.0, 1.5, 0.6), Color(1.0, 0.74, 0.42), 0.0, 5.0)


static func _loop(j: int, i: int) -> Vector3:
	var q: Vector2 = PROFILE[j]
	var a := TAU * i / LOOPS
	var scallop := 1.0 + 0.012 * cos(a * 16.0) * smoothstep(0.5, WIDE, q.x)
	return Vector3(cos(a) * q.x * scallop, HOLLOW + q.y, sin(a) * q.x * scallop)


## The lower rim overhangs the steep side of the hill. Turn the crochet
## underneath until it meets the blanket. Leave the walkable rings alone.
static func finish(wear: Wear) -> void:
	var at := Vector3(Land.SUN.x, wear.land.at(Land.SUN.x, Land.SUN.z), Land.SUN.z)
	var rows := []
	var uvs := []
	var dyes := []
	var marks := []
	var way := 0.0
	for j in range(1, PROFILE.size()): way += PROFILE[j].distance_to(PROFILE[j - 1])
	for section: Vector3 in [Vector3(0.70, 0.0, 1.0), Vector3(0.65, 0.052, 0.78),
			Vector3(0.56, 0.095, 0.60), Vector3(0.42, 0.131, 0.46), Vector3(0.26, 0.148, 0.39)]:
		var points := PackedVector3Array()
		var uv := PackedVector2Array()
		for i in LOOPS + 1:
			var rim := _loop(PROFILE.size() - 1, i)
			var p := at + Vector3(rim.x * section.x / 0.70, rim.y - section.y, rim.z * section.x / 0.70)
			points.append(p)
			uv.append(Vector2(i, (way + Vector2(section.x - 0.70, section.y).length()) / 0.052))
		rows.append(points)
		uvs.append(uv)
		dyes.append(DYES[2] * section.z)
		marks.append(Vector2.ZERO)
	wear.buf.grid(rows, uvs, dyes, marks, true, at)
	# One stitch per loop, between the gold and rust bands.
	for i in LOOPS:
		var left := _loop(10, i)
		var right := _loop(10, i + 1)
		var mid := left.lerp(right, 0.5)
		var out := mid.normalized()
		var a := left.lerp(right, 0.26).lerp(_loop(11, i).lerp(_loop(11, i + 1), 0.26), 0.23)
		var b := left.lerp(right, 0.74).lerp(_loop(9, i).lerp(_loop(9, i + 1), 0.74), 0.40)
		wear.thread([at + a - out * 0.016, at + a.lerp(mid, 0.28) + out * 0.005,
			at + mid + out * 0.009, at + b.lerp(mid, 0.28) + out * 0.005, at + b - out * 0.016],
			[0.006, 0.009, 0.010, 0.009, 0.006], Color(0.62, 0.43, 0.19), 6, null, out)


## Crocheted in rounds, from the middle outwards, over the rim and down.
func _cushion(at: Vector3) -> Wool.Buf:
	var buf := Wool.Buf.new()
	var rows := []
	var uvs := []
	var dyes := []
	var marks := []
	var way := 0.0
	for j in PROFILE.size():
		if j > 0: way += PROFILE[j].distance_to(PROFILE[j - 1])
		var r := PackedVector3Array()
		var u := PackedVector2Array()
		for i in LOOPS + 1:
			r.append(at + _loop(j, i))
			u.append(Vector2(i, way / 0.052))
		# each round of crochet has its own wool. Where the colour changes, the same ring stands there twice
		for dye: Color in ([DYES[(j - 1) / 2 % 3], DYES[j / 2 % 3]] if j > 1 and j % 2 == 0 else [DYES[j / 2 % 3]]):
			rows.append(r)
			uvs.append(u)
			dyes.append(dye)
			marks.append(Vector2.ZERO)
	buf.grid(rows, uvs, dyes, marks, true, at + Vector3.DOWN * 1.0)
	return buf


func is_loafing() -> bool: return since > COMES


func _is_here(cat: Cat) -> bool:
	if cat.mode != Cat.Mode.GROUND or absf(cat.speed) > 0.15 or cat.global_position.distance_to(place) > 0.75: return false
	return cat.acts.what == _nest or StringName(cat.pose) in REST


func tick(cat: Cat, dt: float) -> void:
	since = since + dt if _is_here(cat) else 0.0
	var want := smoothstep(0.4, COMES, since)
	if want == 0.0 and calm == 0.0: return
	calm = move_toward(calm, want, dt * (0.4 if want > calm else 0.9))
	if _air:
		if calm > 0.05: _air.call(&"shine", 1.0 + 0.35 * calm, 0.3)
		_lamp.light_energy = 0.9 * calm
	_hush(calm)
	if since <= COMES: return
	_tell -= dt
	if _tell <= 0.0:
		_tell = 5.0
		Bus.cute.emit(&"purr", cat.global_position, 0.9)


## Steps, coins and ticking get softer. The voice of the cat stays.
func _hush(much: float) -> void:
	if _bus.is_empty():
		for i in AudioServer.bus_count:
			var n := AudioServer.get_bus_name(i)
			if n in ["Effects", "Ambience"]: _bus[n] = true
	for n: String in _bus:
		var i := AudioServer.get_bus_index(n)
		if i >= 0:
			var level := Space._db(Cfg.v(Space.GROUPS[n]))
			AudioServer.set_bus_volume_db(i, level + QUIET * much)
	if much <= 0.0: _bus.clear()


func sleep(_cat: Cat) -> void:
	since = 0.0
	calm = 0.0
	if _lamp: _lamp.light_energy = 0.0
	if not _bus.is_empty(): _hush(0.0)
