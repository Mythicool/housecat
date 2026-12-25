extends Charm
## Rubber bones. A limp cat bounces off everything, and the first three walls make it faster. The stick bends the way out for a moment after each wall. The key lets go of the bones and throws the cat ahead.
## use(o): speed, walls (that make it faster)

const SPEED := 6.4
const WALLS := 3
const MORE := 1.24
const BEND := 35.0               ## degrees
const TIRED := 0.8               ## metres per second that a flight loses in a second
const LATE := 0.25               ## seconds after a wall in which the stick still bends the way
const TONES := [0, 2, 4, 7, 9]

signal walled(nr: int, at: Vector3, normal: Vector3)

var hits := 0
var time := 0.0
var _o := {}
var _fast := 0.0
var _late := 0.0
var _bent := 0.0


func setup(of: Cat) -> void:
	super(of)
	title = "Rubber bones"
	words = "Limp cats bounce. Aim for the ankles."
	note = [&"boing_soft", 1.5, 2.0]
	cat.hit_wall.connect(_on_wall)


func use(o := {}) -> bool:
	if rest > 0.0 or cat.mode == Cat.Mode.CARRIED: return false
	_o = o
	var v := cat.view_dir()
	var flat := Vector3(v.x, 0.0, v.z).normalized()
	if cat.mode != Cat.Mode.FLOP: cat.flop()
	if cat.mode != Cat.Mode.FLOP: return false
	_begin()
	var fast: float = o.get("speed", SPEED)
	cat.launch(flat * fast + Vector3.UP * (2.4 + 2.0 * maxf(v.y, 0.0)), &"charm")
	_fast = fast
	rest = 0.7
	Toys.sound(&"boing_soft", &"jump", middle(), 4.0, 1.2)
	return true


func _begin() -> void:
	hits = 0
	time = 0.0
	_late = 0.0
	_fast = cat.velocity.length()
	cat.rubber = 1.0
	now_on(true)


func tick(dt: float) -> void:
	if cat.mode != Cat.Mode.FLOP:
		if on: end(&"")
		return
	if not on: _begin()                          # the player has let go of the bones without the key
	time += dt
	if _late > 0.0:
		_late -= dt
		_bend(dt)
	_keep_going(dt)
	if cat.stunt.limp.lies > 0.3 and hits > 0:   # it lies still: the next flight counts from the beginning
		hits = 0


## Rubber loses little on the floor: it hops on until the flight has used up its speed.
func _keep_going(dt: float) -> void:
	_fast = maxf(_fast - TIRED * (1.0 + 0.16 * time) * dt * (1.0 if hits > 0 else 0.4), 0.0)          # and it gets tired sooner the longer it goes, or it would never lie still
	var limp := cat.stunt.limp
	if _fast < 1.6 and time > 1.0: cat.rubber = minf(cat.rubber, _fast / 1.6)          # the speed is used up: now it may come to rest and does not hop on the spot
	if _fast < 1.6 or not limp.on_floor: return
	var v := limp.linear_velocity
	var flat := Vector3(v.x, 0.0, v.z)
	if flat.length() < 0.35: return              # something holds it
	limp.sleeping = false
	limp.linear_velocity = flat.normalized() * _fast + Vector3.UP * maxf(v.y, minf(1.2 + _fast * 0.16, 2.6))
	if v.y < 1.0: Toys.sound(&"boing_soft", &"land_fabric", middle(), -9.0, 0.8)


func end(_why: StringName) -> void:
	if not on: return
	cat.rubber = 0.0
	now_on(false)


## The stick turns the way out, at most by BEND.
func _bend(dt: float) -> void:
	if cat.wish.length() < 0.2: return
	var limp := cat.stunt.limp
	var v := limp.linear_velocity
	var flat := Vector3(v.x, 0.0, v.z)
	if flat.length() < 1.0: return
	var most := deg_to_rad(BEND)
	var by := clampf(flat.signed_angle_to(cat.wish, Vector3.UP), -most - _bent, most - _bent)
	by = clampf(by, -most * dt / 0.10, most * dt / 0.10)
	_bent += by
	flat = flat.rotated(Vector3.UP, by)
	limp.linear_velocity = Vector3(flat.x, v.y, flat.z)


func _on_wall(normal: Vector3, speed: float) -> void:
	if not on or cat.mode != Cat.Mode.FLOP or speed < 0.9: return
	hits += 1
	_late = LATE
	_bent = 0.0
	var limp := cat.stunt.limp
	var v := limp.linear_velocity
	var walls: int = _o.get("walls", WALLS)
	_fast = minf(maxf(_fast, speed) * (MORE if hits <= walls else 0.90), CatStunt.FASTEST - 0.6)
	var flat := Vector3(v.x, 0.0, v.z)
	if flat.dot(normal) < speed * 0.6: flat += normal * (speed - flat.dot(normal))          # the wall has eaten too much of it
	flat = flat.normalized() * _fast
	limp.sleeping = false
	limp.linear_velocity = flat + Vector3.UP * clampf(maxf(v.y, 0.0) + 1.5, 1.8, 3.4)
	limp.angular_velocity += Vector3(randf_range(-6, 6), randf_range(-9, 9), randf_range(-6, 6))
	var at := middle()
	var step: int = TONES[(hits - 1) % 5] + 12 * mini((hits - 1) / 5, 1)
	Toys.sound(&"boing_soft", &"boing_soft", at, 4.0, pow(2.0, step / 12.0))
	Sfx.note(&"vibes", 62 + step, at, -5.0)
	World.noise(at, 0.4, &"bounce", cat)
	if cat.camera: cat.camera.kick(0.16)
	trick("Pinball", 9 + hits)
	if hits == 3: Bus.moment.emit(0.45, at)
	walled.emit(hits, at, normal)
