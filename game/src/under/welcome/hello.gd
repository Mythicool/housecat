extends RefCounted
## Somebody was here first. A dust bunny sits at the end of the cushion while the cat comes down the slide, looks, gets a fright, and hops away over the bridge to the tower. There it looks back once, and is dust.
## It is the bravest one of the herd (parts/bunnies.gd), borrowed for ten seconds: as long as `whole` is a little below 1 the herd lets it be.

const Bunny := preload("res://src/under/bunnies/bunny.gd")

const SITS := Vector3(24.98, 2.40, 0.40)
# The rounded cushion extends to 25.50, but its flat top ends at 25.40.
const ROAD: Array[Vector3] = [Vector3(25.36, 2.4, 0.18), Vector3(28.2, 2.6, -0.12), Vector3(30.95, 3.2, 0.10), Vector3(31.75, 3.2, 0.95), Vector3(32.6, 3.2, 1.55)]
const LOOKS_BACK := 2                ## at this place of ROAD
const HOPS := Vector2(0.40, 0.58)    ## metres: in peace, and with a cat behind it
const TAKES := Vector2(0.27, 0.22)   ## seconds
const CAUGHT := 0.30                 ## metres
const MINE := 0.9                    ## of `whole`

var bunny: Bunny
var _next := 0
var _wait := 0.0
var _fright := -1.0
var _looked := false


## None when the herd is not there, as in the tests of single parts.
func begin(under: Node3D) -> void:
	var part: Node = under.call(&"part", &"bunnies")
	bunny = part.herd.list[0] if part and part.get("herd") else null
	if bunny == null: return
	_next = 0
	_wait = 0.0
	_fright = -1.0
	_looked = false
	bunny.fly(Vector3.ZERO)          # nobody holds it, no seat, no home
	bunny.gather(SITS)
	bunny.whole = MINE
	bunny.proud = 1.0                # the largest and roundest of all
	bunny.yaw = PI * 0.5
	bunny.yaw_to(PI * 0.5)


## The cat has landed.
func startle(at: Vector3) -> void:
	if bunny == null or _fright >= 0.0: return
	_fright = 0.0
	bunny.hear(at, 0.9)
	bunny.start_up()
	bunny.hop(SITS, 0.15, 0.34)


func tick(dt: float) -> void:
	if bunny == null: return
	if bunny.state == Bunny.DUST or bunny.state in [Bunny.ROLL, Bunny.FLY, Bunny.SEAT]:
		bunny = null                 # something has happened to it: the herd knows what to do
		return
	bunny.whole = minf(bunny.whole, MINE)
	if _fright < 0.0: return
	_fright += dt
	bunny.tremble = maxf(1.0 - _fright * 0.8, 0.0)
	var cat := World.cat as Cat
	var far := bunny.global_position.distance_to(cat.global_position)
	if far < CAUGHT and _fright > 0.4:
		bunny.burst()
		bunny = null
		return
	if bunny.state != Bunny.SIT or _fright < 0.36: return
	_wait -= dt
	if _wait > 0.0 and far > 1.3: return
	if _next == LOOKS_BACK and not _looked:
		_looked = true
		_wait = 0.8
		bunny.face(cat.global_position)
		return
	_hop_on(far)


func _hop_on(far: float) -> void:
	if _next >= ROAD.size():
		bunny.burst()
		bunny = null
		return
	var hurry := smoothstep(2.4, 0.8, far)
	var to := ROAD[_next] - bunny.global_position
	to.y = 0.0
	var long := lerpf(HOPS.x, HOPS.y, hurry)
	if to.length() < long: _next += 1
	var p := bunny.global_position + to.limit_length(long)
	# A vertical ray in a crack may hit the steep end of a peg well
	# below its top. Try a paw's width on either side before landing.
	for dx: float in [0.0, 0.085, -0.085]:
		var at := p + Vector3.RIGHT * dx
		var hit := World.ray(at + Vector3.UP * 0.5, at + Vector3.DOWN * 0.9)
		if hit.is_empty() or hit.normal.y < 0.6: continue
		p = hit.position
		break
	bunny.hop(p, lerpf(0.09, 0.13, hurry), lerpf(TAKES.x, TAKES.y, hurry))
	_wait = lerpf(0.05, 0.0, hurry)
