extends Node3D
## The three records: a dance floor, a slingshot, a bridge. They hang together by crossed cords, so when one turns, all of them do, the smaller ones faster and each the other way round than the one before.
##   Under.now.part(&"vinyl").turns(0)       turns a minute of a record, 0 the large one, 1, 2 (sound, tests)
##   .needle(0)                              the needle of this record is down
##   signal scratched(i, at)                 a paw has put a needle down, or pushed it across
##   .spin(3.0)                              somebody else turns them: radians per second more for the large one

const ORDER := 30
const Giant := preload("res://src/under/giant.gd")
const Platter := preload("res://src/under/vinyl/platter.gd")
const Looks := preload("res://src/under/vinyl/looks.gd")
const Work := preload("res://src/under/shell_work.gd")
const Dancer := preload("res://src/under/vinyl/dancer.gd")

signal scratched(i: int, at: Vector3)

## Middle of the upper side, radius, gear, warp in radians. The gears are the radii: where two records are linked, their rims are equally fast.
const RECORDS := [[Vector3(28.5, 1.1, 14.5), 4.5, 1.0, 0.0085], [Vector3(36.5, 2.3, 19.5), 3.6, -1.25, 0.010], [Vector3(43.0, 3.6, 13.0), 2.8, 1.607, 0.013]]
const IDLE := 5.0 * TAU / 60.0         ## they never stand quite still: five turns a minute
const MOST := 80.0 * TAU / 60.0
const TRICKS := [[33.0, "33", 30], [45.0, "45", 55], [78.0, "78", 85]]
const AGAIN := 15.0                    ## under this many turns a minute the numbers can be earned again
const JERK := 0.42                     ## seconds that a scratch takes

var records: Array[Platter] = []
var feet: Array[Node3D] = []           ## what turns below them: plate and reels
var dancer: Dancer
var speed := IDLE                      ## radians per second of the large one
var cost_usec := 0
var _step := 0                         ## the next of TRICKS
var _jerk := 0.0
var _cord_mats: Array[ShaderMaterial] = []
var _run := 0.0                        ## metres that the first cord has run


func build(under: Node3D) -> void:
	process_physics_priority = -20       # the floor moves before the cat goes on it
	var zone: Node3D = under.call(&"zone", &"vinyl")
	for i in RECORDS.size():
		var p := Platter.new()
		var row: Array = RECORDS[i]
		p.setup(self, i, row[0], row[1], row[2], row[3])
		records.append(p)
		zone.add_child(p)
		feet.append(await Looks.dress(p, i, row[1], zone, under))
		await under.call(&"breath")
	_stand_on(zone)
	await _cords(zone, under)
	_lamps(under)
	dancer = Dancer.new(self)
	add_child(dancer)


## The plate and the reels do not move for a body: only what turns with a wide floor on it matters, and that is the record.
func _stand_on(zone: Node3D) -> void:
	for i in records.size():
		var at := records[i].position
		var r: float = Looks.PLATE.x if i == 0 else float(Looks.HUBS[i]) * 1.30
		var high: float = Looks.PLATE.y if i == 0 else at.y - 0.12 - Looks.FLOOR
		var b := StaticBody3D.new()
		b.name = "Foot%dBody" % (i + 1)
		b.collision_layer = World.L_FURNITURE
		b.collision_mask = 0
		var c := CollisionShape3D.new()
		var s := CylinderShape3D.new()
		s.radius = r
		s.height = high
		c.shape = s
		b.add_child(c)
		b.position = Vector3(at.x, at.y - 0.10 - high * 0.5, at.z)
		Kit.mark(b, &"metal" if i == 0 else &"wood")
		zone.add_child(b)


## The second cord hangs free: a cat can walk on it.
func _cords(zone: Node3D, under: Node3D) -> void:
	for i in 2:
		var line := Looks.crossed(records[i].position, Looks.HUBS[i], records[i + 1].position, Looks.HUBS[i + 1], Looks.LOW if i == 0 else Looks.HIGH)
		var mat := Looks.thread(Color(0.55, 0.42, 0.28) if i == 0 else Color(0.36, 0.13, 0.12), false)
		_cord_mats.append(mat)
		var made: Array[ArrayMesh] = []
		await under.call(&"aside", func() -> void: made.append(Looks.cord(line, Looks.CORD, mat)))
		Work.show(zone, "Cord%d" % (i + 1), made[0])
		if i == 0: continue
		for ends: Vector2i in [Vector2i(0, 10), Vector2i(34, 44)]:
			var a := line[ends.x]
			var b := line[ends.y]
			Giant.block(zone, Vector3(0.09, 0.08, a.distance_to(b)), Transform3D(Basis.looking_at(b - a), (a + b) * 0.5), &"fabric")


func _lamps(under: Node3D) -> void:
	var air: Node = under.get(&"air")
	if air == null or not air.has_method(&"spot"): return
	air.call(&"spot", &"vinyl", Vector3(39.5, 13.5, 25.5), Vector3(34.0, 1.5, 15.5), Color(1.0, 0.74, 0.42), 9.0, 30.0, 34.0, true)
	air.call(&"fill", &"vinyl_cool", Vector3(33.0, 7.0, 10.0), Color(0.50, 0.62, 0.82), 0.8, 14.0)


func wake() -> void:
	speed = IDLE
	_step = 0


func sleep() -> void:
	dancer.stop()
	_jerk = 0.0
	speed = IDLE
	for p in records: p.rest()
	for f in feet:
		f.basis = Basis.IDENTITY
		f.reset_physics_interpolation()


# --- what others ask ---

func turns(i: int) -> float: return records[i].rpm() if i >= 0 and i < records.size() else 0.0


func needle(_i: int) -> bool: return false


func spin(more: float) -> void: speed = clampf(speed + more, -MOST, MOST)


## All coins that are bodies at this moment.
func loose_coins() -> Array[RigidBody3D]: return []


## The record on which the cat stands, or null.
func below(cat: Cat) -> Platter:
	for p in records: if cat.floor_body == p and p.is_over(cat.global_position, 0.08): return p
	return null


## The nearest record gets the wind. It turns the way in which the wind passes its middle.
func blast(p: Platter, from: Vector3, way: Vector3, power: float) -> void:
	for q in records: if q != p and q.from_middle(from) - q.radius < p.from_middle(from) - p.radius: return
	var far := maxf(p.from_middle(from) - p.radius, 0.0)
	if far > 7.0: return
	var flat := Vector3(way.x, 0.0, way.z).normalized()
	var out := from + flat * minf(1.0 + far, 2.5) - p.global_position
	var side := (out.z * flat.x - out.x * flat.z) / p.radius
	if absf(side) < 0.25: side = 0.25 * (signf(side) if side != 0.0 else signf(p.speed))
	spin(side * power * (1.0 - far / 8.0) * 5.0 / p.gear)


# --- turning ---

func _physics_process(dt: float) -> void:
	var t0 := Time.get_ticks_usec()
	speed = dancer.before(speed, dt)
	# a heavy thing on a good bearing: it runs on for half a minute
	var calm := IDLE if speed >= 0.0 else -IDLE
	if absf(speed) > IDLE: speed = move_toward(speed, calm, (0.05 + 0.035 * absf(speed)) * dt)
	else: speed = move_toward(speed, calm, 0.12 * dt)
	var now := speed
	if _jerk > 0.0:
		_jerk -= dt
		var u := 1.0 - maxf(_jerk, 0.0) / JERK
		now -= (speed * 1.5 + signf(speed) * 1.6) * sin(u * PI)
	for p in records:
		p.turn(now, dt)
		p.carry(dt)
	_show_turning(now, dt)
	_pay()
	cost_usec = Time.get_ticks_usec() - t0


func _show_turning(w: float, dt: float) -> void:
	for i in feet.size(): feet[i].basis = Basis(Vector3.UP, records[i].angle)
	_run = fposmod(_run - w * float(Looks.HUBS[0]) * dt, 900.0)
	for i in _cord_mats.size(): _cord_mats[i].set_shader_parameter("runs", _run if i == 0 else -_run)


## 33, 45, 78: the record below the cat has got so fast, by its own paws or by those before.
func _pay() -> void:
	if turns(0) < AGAIN: _step = 0
	if dancer.on == null or _step >= TRICKS.size() or dancer.on.rpm() < TRICKS[_step][0]: return
	Bus.trick.emit(&"vinyl_spin", TRICKS[_step][1], TRICKS[_step][2], World.cat.global_position)
	_step += 1
