extends RefCounted
## How full the nose is, and what fills it. All numbers are for one second in the deepest dust, and count as much as the place is dusty.
## How dusty a place is: the metadata "dust" of the body below the paws. On the floor of the hall it is what one sees: little on the trodden ways, much in the corners, nothing where somebody has just sneezed.

const Ground := preload("res://src/under/shell_floor.gd")
const Drift := preload("res://src/under/sneeze/drift.gd")
const Swept := preload("res://src/under/sneeze/swept.gd")

const WALK := 0.03
const RUN := 0.10
const SLIDE := 0.60              ## only on smooth things: felt holds the belly at once
const ROLL := 0.80               ## two seconds on the open floor are enough for a good one
const DIG := 0.30
const LANDING := 0.08            ## for each metre
const LANDING_MOST := 0.30
const DIVE := 0.5                ## into deep dust, at once
const WADE := 0.10               ## up to the belly in it
const CLEARS := 0.012            ## a second, on clean ground

var full := 0.0
var on_fur := 0.0                ## dust that went into the fur in this tick without passing the nose
var here := 0.0                  ## how dusty it is where the cat is now
var deep := 0.0                  ## metres of dust around the cat, only in a drift
var in_drift: Drift
var dives := 0
var drifts: Array[Drift] = []
var swept: Swept

var _up := false
var _top := 0.0
var _fell := 0.0                 ## speed downwards in the tick before
var _last := Vector3.INF
var _look := 0


func start(cat: Cat) -> void:
	full = 0.0
	here = 0.0
	deep = 0.0
	in_drift = null
	_up = false
	_top = cat.global_position.y
	_last = Vector3.INF


func add(amount: float) -> void: full = clampf(full + amount, 0.0, 1.0)


## Nothing below the paws, also without bones.
static func flies(cat: Cat) -> bool:
	match cat.mode:
		Cat.Mode.FALL, Cat.Mode.FLOAT, Cat.Mode.GLIDE: return true
		Cat.Mode.LEAP: return not cat.jump.is_empty() and float(cat.jump.ready) >= 1.0
		Cat.Mode.FLOP: return not cat.stunt.limp.on_floor and not cat.stunt.limp.sleeping
	return false


func tick(cat: Cat, dt: float) -> void:
	var p := cat.global_position
	var up := flies(cat)
	if up:
		if not _up: _top = p.y
		_top = maxf(_top, p.y)
		_fell = -cat.velocity.y
		_up = true
		in_drift = null
		deep = 0.0
		return
	_look -= 1
	if _look <= 0 or _up:
		_look = 6
		here = dust_at(cat, p)
	_find_drift(p)
	if _up:
		_up = false
		_land(cat, p, _top - p.y)
	var rate := _rate(cat)
	if rate > 0.0: add(rate * here * dt)
	elif here < 0.05: add(-CLEARS * dt)
	_wade(cat, p, dt)


## What the cat does, for one second in the deepest dust.
func _rate(cat: Cat) -> float:
	if cat.mode == Cat.Mode.FLOP:
		var b := cat.stunt.limp
		return ROLL if b.linear_velocity.length() > 0.25 or b.angular_velocity.length() > 1.2 else 0.0
	if cat.mode != Cat.Mode.GROUND: return 0.0
	if cat.pose == &"dig": return DIG
	var v := Vector2(cat.speed, cat.side).length()
	if cat.ground_move.slides and v > 0.3: return SLIDE
	var rate := 0.0
	if v > 2.6: rate = RUN
	elif v > 0.1: rate = WALK
	if deep > 0.10 and v > 0.1: rate += WADE * minf(deep / 0.3, 1.0)
	return rate


func dust_at(cat: Cat, p: Vector3) -> float:
	var d := drift_at(p)
	if d:
		var depth := d.deep_at(p)
		if depth > 0.05 and p.y <= d.position.y + depth + 0.04: return 1.0
	var h := cat.ray(p + Vector3.UP * 0.08, p + Vector3.DOWN * 0.4)
	if h.is_empty(): return 0.0
	var low := (h.position as Vector3).y < 0.56
	var much: float = (h.collider as Object).get_meta(&"dust", 0.25 if low else 0.0)
	if low:
		var at := Vector2(p.x, p.z)
		much *= lerpf(0.5, 2.0, clampf(Ground.depth(at, Ground.trodden(at)) / 0.09, 0.0, 1.0))
	if swept: much *= swept.left_at(p)
	return clampf(much, 0.0, 1.0)


func drift_at(p: Vector3) -> Drift:
	for d in drifts: if d.has(p): return d
	return null


func _find_drift(p: Vector3) -> void:
	in_drift = drift_at(p) if p.y < 1.0 else null
	if in_drift == null: deep = 0.0


func _land(cat: Cat, p: Vector3, height: float) -> void:
	if in_drift:
		var much := in_drift.deep_at(p)
		if much > 0.10 and (height > 0.30 or cat.velocity.length() > 2.0):
			dives += 1
			var how := smoothstep(0.05, 0.28, much)
			add(DIVE * how)
			on_fur += 0.75 * how
			in_drift.dive(p, clampf(0.24 + 0.02 * _fell, 0.24, 0.42), _fell)
			Bus.cat_did.emit(&"dust_dive", null)
			return
	if height < 0.15: return
	add(minf(LANDING * height, LANDING_MOST) * here)
	if here > 0.3 and height > 1.0: Grains.toss(&"fluff", p + Vector3.UP * 0.02, Vector3.UP * 0.5, mini(4 + int(height * 2.0), 14), 0.7, Color(0.62, 0.58, 0.53))


## Through deep dust one goes slowly, and leaves a trench.
func _wade(cat: Cat, p: Vector3, dt: float) -> void:
	if in_drift == null:
		if _last != Vector3.INF:
			_last = Vector3.INF
			cat.pace_by(&"dust", 1.0)
		return
	var ahead := cat.ahead()
	deep = maxf(in_drift.deep_at(p + ahead * 0.24), in_drift.deep_at(p + ahead * 0.10))
	cat.pace_by(&"dust", lerpf(1.0, 0.62, smoothstep(0.05, 0.30, deep)))
	if _last != Vector3.INF and p.distance_to(_last) < 0.030: return
	_last = p
	var low := p.y + 0.015
	if cat.mode == Cat.Mode.FLOP: in_drift.press(p, 0.13, low)
	else:
		in_drift.press(p + ahead * 0.13, 0.070, low)
		in_drift.press(p - ahead * 0.10, 0.070, low)
	on_fur += 0.03 * minf(deep / 0.3, 1.0)
