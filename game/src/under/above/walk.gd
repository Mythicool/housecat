extends RefCounted
## Somebody walks over the sky: heavy, slow, muffled. Boards bend, dust falls out of the joints onto whoever stands below, and the bright cracks go dark one after the other.
##   go_past(from cat)      from wall to wall, over the cat                  go_to(place)   and stops there       go_off()   away again from where the feet are
##   tick(dt)               false when the last step is over

const Loud := preload("res://src/under/above/loud.gd")
const Veil := preload("res://src/under/above/veil.gd")

const SKY := 24.0
const ENDS := 27.0               ## z where one comes from and goes to
const PACE := 0.92               ## seconds between two steps
const FEET := 1.0                ## metres from the middle to each foot
const DEEP := 0.17               ## so far a board gives way
const NEAR := 11.0               ## metres to the side: what is nearer trembles
const ON_IT := Vector2(2.6, 1.25)          ## x, z: so near below a joint the dust lands on the cat
## What else one hears from up there: name, louder, pitch, highs
const HOME := [[&"kettle", 8.0, 0.62, 900.0], [&"drawer_open", 10.0, 0.55, 700.0], [&"hum", 10.0, 0.60, 800.0], [&"cupboard_shut", 9.0, 0.6, 600.0], [&"phone_buzz", 9.0, 0.6, 700.0], [&"coffee", 7.0, 0.6, 800.0]]

var steps := 0                   ## of this walk
var feet: Array[Vector3] = []    ## where they came down, for the tests
var dusted := 0                  ## how often dust has reached the cat in this visit
var gives_dust := true

var _part: Node3D
var _way: Array[Vector3] = []
var _next := 0.0
var _pace := PACE
var _foot := 0
var _shaded := {}                ## crack -> seconds until it is bright again
var _falling: Array = []         ## [place of the joint, seconds]
var _home := -1.0


func _init(part: Node3D) -> void: _part = part


# --- where to ---

func go_past(cat: Vector3) -> void:
	var side := -1.0 if cat.z < 0.0 or absf(cat.z) < 1.0 and randf() < 0.5 else 1.0          # the longer half first, so that one hears it coming
	_plan(Vector3(cat.x, SKY, -side * ENDS), Vector3(cat.x, SKY, side * ENDS), cat)


## Seven to ten steps, the last two side by side.
func go_to(to: Vector3) -> void:
	var side := -1.0 if to.z >= 0.0 else 1.0
	_plan(Vector3(to.x, SKY, side * ENDS), Vector3(to.x, SKY, to.z), to)
	_way.append(Vector3(to.x + _side(_way.size()) * FEET, SKY, to.z))


func go_off(quick := 1.0) -> void:
	var at: Vector3 = feet[-1] if not feet.is_empty() else Vector3(36.0, SKY, 0.0)
	var side := 1.0 if at.z >= 0.0 else -1.0
	_plan(Vector3(at.x, SKY, at.z + side * 4.0), Vector3(at.x, SKY, side * ENDS), at, 5.2)
	_pace = PACE / quick


func _plan(from: Vector3, to: Vector3, over: Vector3, stride := 0.0) -> void:
	var far := absf(to.z - from.z)
	var n := clampi(roundi(far / 5.4), 7, 10) if stride <= 0.0 else maxi(ceili(far / stride), 1)
	_way.clear()
	for i in n:
		var p := from.lerp(to, i / maxf(n - 1.0, 1.0))
		_way.append(Vector3(clampf(over.x, 19.5, 52.5) + _side(i) * FEET + randf_range(-0.3, 0.3), SKY, p.z))
	steps = 0
	_next = 0.35
	_pace = PACE
	_home = randf_range(1.0, 2.6)


static func _side(i: int) -> float: return 1.0 if i % 2 == 0 else -1.0


func walks() -> bool: return not _way.is_empty()


## Where the feet are now, or were last.
func place() -> Vector3: return feet[-1] if not feet.is_empty() else Vector3(36.0, SKY, 0.0)


# --- the tick ---

func tick(dt: float) -> bool:
	_dust(dt)
	for i: int in _shaded.keys():
		_shaded[i] -= dt
		if _shaded[i] <= 0.0:
			_shaded.erase(i)
			_part.air.shade(i, 0.0)
	if _home > 0.0:
		_home -= dt
		if _home <= 0.0: _from_the_house()
	if _way.is_empty(): return false
	_next -= dt
	if _next > 0.0: return true
	_next = _pace * randf_range(0.92, 1.08)
	_step(_way.pop_front())
	return true


func _step(at: Vector3) -> void:
	steps += 1
	feet.append(at)
	if feet.size() > 40: feet.pop_front()
	_foot = 1 - _foot
	_part.boards.press(_foot, at, DEEP)
	_part.boards.press(1 - _foot, at, 0.0)
	var cat := World.cat as Cat
	var side := Vector2(at.x - cat.global_position.x, at.z - cat.global_position.z).length()
	Loud.dull(&"heavy_step", at, 13.0, randf_range(0.50, 0.56), 520.0)
	Loud.dull(&"thud_wood", at, 14.0, 0.48, 420.0)
	if randf() < 0.6: Loud.dull(&"floor_creak", at, 17.0, randf_range(0.42, 0.6), 1300.0)
	_shade_cracks(at)
	_shake_out(at, 1.0 if side < 9.0 else 0.6)
	if cat.camera: cat.camera.kick(lerpf(0.26, 0.03, clampf(side / 24.0, 0.0, 1.0)))
	if side < NEAR: _tremble(cat, 1.0 - side / NEAR)


## A crack is dark as long as the foot stands on it.
func _shade_cracks(at: Vector3) -> void:
	for i in _part.air.cracks.size():
		var c: Dictionary = _part.air.cracks[i]
		if absf(c.a.z - at.z) > 3.1 or at.x < c.a.x - 4.0 or at.x > c.b.x + 4.0: continue
		_part.air.shade(i, 0.92)
		_shaded[i] = _pace * 1.15


## Dust from the joint beside the foot, and from the next one too when it is a heavy step.
func _shake_out(at: Vector3, big: float) -> void:
	var joint := roundf(at.z / 3.2) * 3.2
	_let_fall(Vector3(at.x + randf_range(-0.8, 0.8), SKY - 0.05, joint), big)
	if big > 0.8: _let_fall(Vector3(at.x + randf_range(-1.6, 1.6), SKY - 0.05, joint + (3.2 if at.z > joint else -3.2)), big * 0.6)


func _let_fall(at: Vector3, big: float) -> void:
	Veil.fall(_part, at, big)
	_falling.append([at, 0.0, big])


## Whoever stands below a joint gets it, unless there is a roof over him.
func _dust(dt: float) -> void:
	var cat := World.cat as Cat
	for i in range(_falling.size() - 1, -1, -1):
		var f: Array = _falling[i]
		f[1] += dt
		var y: float = f[0].y - Veil.way(f[1])
		if y > cat.global_position.y + 0.25: continue
		_falling.remove_at(i)
		var off: Vector3 = f[0] - cat.global_position
		if not gives_dust or absf(off.x) > ON_IT.x or absf(off.z) > ON_IT.y: continue
		if not cat.ray(cat.global_position + Vector3.UP * 0.35, Vector3(cat.global_position.x, SKY - 0.6, cat.global_position.z)).is_empty(): continue
		dusted += 1
		var sneeze: Node = _part.under.part(&"sneeze")
		if sneeze and sneeze.has_method(&"dust_on"): sneeze.dust_on(0.30 * float(f[2]))


## Everything loose hums. What lies there only hops by some millimetres.
func _tremble(cat: Cat, much: float) -> void:
	var at := cat.global_position
	Loud.dull([&"baubles", &"cutlery", &"coin"][randi() % 3], at + Vector3(randf_range(-3, 3), 0.3, randf_range(-3, 3)), lerpf(-10.0, -1.0, much), 0.8, 5000.0)
	var n := 0
	for p in Props.near(at, 5.0):
		if p.carried or p.is_broken or p.freeze or p.mass > 1.0 or not p.sleeping and p.linear_velocity.length() > 0.2: continue
		p.shove(p.center(), Vector3(randf_range(-0.05, 0.05), 0.38 * much, randf_range(-0.05, 0.05)) * p.mass, &"")
		n += 1
		if n >= 8: break


func _from_the_house() -> void:
	var h: Array = HOME.pick_random()
	Loud.dull(h[0], place() + Vector3(randf_range(-9, 9), 2.0, randf_range(-6, 6)), h[1], h[2], h[3])


## Everything back at once.
func stop() -> void:
	_way.clear()
	_falling.clear()
	_shaded.clear()
	feet.clear()
	_home = -1.0
	dusted = 0
	for i in _part.air.cracks.size(): _part.air.shade(i, 0.0)
	_part.boards.rest()
