extends Node3D
## The tool of the Under: dust fills the nose, it tickles, and the key "meow" is a sneeze. What lies ahead flies away, and the cat flies backwards.
##   Under.now.part(&"sneeze").nose          0 .. 1 how full the nose is. From 0.25 on it can sneeze, from 0.6 on it shows, at 1 it comes by itself
##   Under.now.part(&"sneeze").coat          0 .. 1 how much dust hangs in the fur
##   Under.now.part(&"sneeze").dust_on(0.3)  dust falls on the cat: into the nose and on the fur
##   Under.now.part(&"sneeze").sneeze()      at once, without the key. False when the cat cannot
##   Under.now.part(&"sneeze").dust_at(p)    how dusty it is where the cat stands or could stand
## The rest is in src/under/sneeze/: nose.gd fills it, blast.gd says who flies and how fast, face.gd draws the tickle, drift.gd the deep dust, cloud.gd and swept.gd what one sees of it, at_home.gd the way home.
## A machine that wants to be started by it joins the group "under_blow" and has blown(from, way, power).

const ORDER := 60
const Nose := preload("res://src/under/sneeze/nose.gd")
const Blast := preload("res://src/under/sneeze/blast.gd")
const Face := preload("res://src/under/sneeze/face.gd")
const Drift := preload("res://src/under/sneeze/drift.gd")
const Dig := preload("res://src/under/sneeze/dig.gd")
const Cloud := preload("res://src/under/sneeze/cloud.gd")
const Swept := preload("res://src/under/sneeze/swept.gd")
const AtHome := preload("res://src/under/sneeze/at_home.gd")

enum { CALM, BREATH, AFTER }

const LEAST := 0.25              ## less than that is only a tickle
const SHOWS := 0.6
const BY_ITSELF := 4.0           ## seconds with a full nose
const DRAW := 0.25               ## seconds of drawing breath: the player can still turn
const OVER := 0.45               ## seconds until the face is a face again
const SLOWEST := 2.5             ## metres per second backwards
const FASTEST := 10.5
const FAR := 6.0                 ## metres of a flight that is worth a word
const TWICE := 1.6               ## seconds after a landing in dust in which a second sneeze counts as the same flight
const SOFT_AIR := 0.35           ## light bones of the cat down here: falls are long and slow
const GREAT := 0.85              ## a nose as full as that asks for slow motion
## x, z, radius, height. On the free floor beside spire, cliffs and records
const DRIFTS: Array[Vector4] = [Vector4(28.9, 4.5, 1.35, 0.44), Vector4(28.7, -4.7, 1.30, 0.42), Vector4(48.6, 21.6, 1.75, 0.52), Vector4(48.4, -21.6, 1.75, 0.50), Vector4(20.3, 12.2, 1.50, 0.46), Vector4(20.3, -12.6, 1.50, 0.46)]

var nose: float: get = _full
var coat := 0.0
var phase := CALM
var since := 0.0                 ## seconds in this phase
var power := 0.0                 ## of the last sneeze
var sneezes := 0
var last := {}                   ## what the last one did: {power, nose, way, v, things, machines}, for the tests
var drifts: Array[Drift] = []
var swept: Swept
var face: Face
var filler := Nose.new()
var home: AtHome
var cost_usec := 0

var _under: Node3D
var _wait := 0.0                 ## seconds with a full nose
var _in_air := false             ## the one sneeze of this flight is used up
var _from := Vector3.INF         ## where the flight began
var _landed_in := 1e9            ## seconds since a landing in dust at the end of such a flight
var _held := Vector2.ZERO        ## the stick at the moment of the sneeze
var _driver := Callable()        ## who had the stick before
var _has_stick := false
var _washing := 0.0


func _init() -> void: set_physics_process(false)


func at_home(under: Node3D) -> void:
	home = AtHome.new()
	home.name = "DustAtHome"
	under.add_child(home)


func build(under: Node3D) -> void:
	_under = under
	face = Face.new()
	face.sneeze = self
	add_child(face)
	swept = Swept.new()
	add_child(swept)
	var root: Node3D = under.get("place")
	for d in DRIFTS:
		var h := Drift.new()
		await h.build(under, d)
		root.add_child(h)
		drifts.append(h)
		Dig.new(h).put_on(root, h.position + Vector3.UP * 0.10, d.z * 0.72)          # not below the drift: that one is scaled, and no body stands this
		await under.call(&"breath")
	filler.drifts = drifts
	filler.swept = swept


func wake() -> void:
	(World.cat as Cat).light_bones = SOFT_AIR          # away.gd gives the old value back
	coat = maxf(coat, home.coat if home else 0.0)
	if home: home.stop()
	filler.start(World.cat)
	_calm_down()
	Cloud.warm(self)
	set_physics_process(true)


func sleep() -> void:
	set_physics_process(false)
	_give_stick_back()
	_calm_down()
	filler.full = 0.0
	var cat := World.cat as Cat
	cat.pace_by(&"dust", 1.0)
	face.stop()
	for d in drifts: d.settle()
	swept.clear()
	if home: home.start(coat)
	coat = 0.0


func _calm_down() -> void:
	phase = CALM
	since = 0.0
	_wait = 0.0
	_in_air = false
	_from = Vector3.INF
	_landed_in = 1e9


func _full() -> float: return filler.full


# --- for others ---

## Dust from above, from a machine, from a bunny. amount: 0 .. 1, a third is a good handful.
func dust_on(amount: float) -> void:
	filler.add(amount)
	coat = clampf(coat + amount, 0.0, 1.0)


func dust_at(p: Vector3) -> float: return filler.dust_at(World.cat, p)


func can_sneeze() -> bool:
	var cat := World.cat as Cat
	if phase == BREATH or cat == null or not _under.inside or _under.is_travelling: return false
	if cat.mode in [Cat.Mode.CARRIED, Cat.Mode.SQUEEZE]: return false
	return not (_in_air and Nose.flies(cat))


## Draws breath now, whatever is in the nose.
func sneeze() -> bool:
	if not can_sneeze(): return false
	(World.cat as Cat).acts.stop()
	phase = BREATH
	since = 0.0
	_wait = 0.0
	return true


# --- the key ---

## Before the cat hears of it, or it would meow as well.
func _input(e: InputEvent) -> void:
	if not is_physics_processing() or not e.is_action_pressed(&"meow") or not (World.cat as Cat).listening(): return
	if phase == BREATH or filler.full >= LEAST and sneeze(): get_viewport().set_input_as_handled()


# --- the tick, after that of the cat ---

func _physics_process(dt: float) -> void:
	var t0 := Time.get_ticks_usec()
	var cat := World.cat as Cat
	since += dt
	_landed_in += dt
	var before := filler.full
	filler.tick(cat, dt)
	coat = clampf(coat + maxf(filler.full - before, 0.0) * 0.8 + filler.on_fur - dt / 150.0, 0.0, 1.0)
	filler.on_fur = 0.0
	_wash(cat, dt)
	match phase:
		CALM:
			_wait = _wait + dt if filler.full >= 0.999 else 0.0
			if _wait > BY_ITSELF and cat.listening(): sneeze()
		BREATH:
			if since - dt < DRAW - 0.12 and since >= DRAW - 0.12: _sound(cat)
			if Nose.flies(cat) and cat.wish.length() > 0.2: cat.yaw = rotate_toward(cat.yaw, atan2(-cat.wish.x, -cat.wish.z), 9.0 * dt)
			if since >= DRAW: _go(cat)
		AFTER: if since > OVER: phase = CALM
	_fly(cat)
	for d in drifts: d.tick(dt, cat.global_position)
	cost_usec = Time.get_ticks_usec() - t0


## In the sound itself the breath takes 0.12 s, so it begins that much earlier.
func _sound(cat: Cat) -> void:
	var full := filler.full
	Sfx.play(&"sneeze", cat.global_position + Vector3.UP * 0.2, lerpf(6.0, 17.0, full), lerpf(1.12, 0.80, full))


# --- the sneeze ---

func _go(cat: Cat) -> void:
	phase = AFTER
	since = 0.0
	power = clampf(filler.full, 0.12, 1.0)
	filler.full = 0.0
	sneezes += 1
	var way := Blast.nose_of(cat)
	var share := clampf((power - LEAST) / (1.0 - LEAST), 0.0, 1.0)
	var v := Blast.back_of(cat, way) * lerpf(SLOWEST, FASTEST, pow(share, 0.8))
	var from := Blast.mouth_of(cat)
	var second := Nose.flies(cat) and cat.stunt.by == &"sneeze" or _landed_in < TWICE
	last = Blast.go(cat, from, way, power)
	last.merge({"power": power, "way": way, "v": v}, true)
	var far: float = last.reach
	Cloud.blow(self, from, way, far, power)
	swept.sweep(from, way, far, filler)
	for d in drifts: d.blow(from, way, far)
	if power > 0.5: Sfx.play(&"soot_puff", from, lerpf(-6.0, 3.0, power), 0.8)
	coat *= 0.72                                         # some of it leaves with the cat
	World.noise(from, lerpf(0.3, 0.9, share), &"sneeze", cat)
	_in_air = true
	_from = cat.global_position
	_landed_in = 1e9
	cat.launch(v, &"sneeze")
	_take_stick(cat)
	if cat.camera: cat.camera.kick(lerpf(0.12, 0.62, share))
	Bus.cat_did.emit(&"sneeze", null)
	Bus.trick.emit(&"under_sneeze", "Bless you", 10, from)
	if second: Bus.trick.emit(&"under_twice", "Twice", 60, from)
	if last.afar: Bus.trick.emit(&"sneeze_start", "From afar", 35, last.afar_at)
	if power >= GREAT: Bus.moment.emit(0.55, cat.global_position)


## From the blast until the paws are down.
func _fly(cat: Cat) -> void:
	if Nose.flies(cat):
		if cat.stunt.by == &"sneeze" and cat.mode == Cat.Mode.FALL: _lean(cat)
		return
	if phase == BREATH or since < 0.06 and phase == AFTER: return
	_in_air = false
	if _from == Vector3.INF: return
	var far := _from.distance_to(cat.global_position)
	_from = Vector3.INF
	if far > FAR: Bus.trick.emit(&"under_rocket", "Rocket cat", 45, cat.global_position)
	if filler.full >= LEAST: _landed_in = 0.0


## The motion turns the nose of every cat to where it flies to. This one flies the other way: nose down, tail first. Only drawn, and upright again before the paws touch.
func _lean(cat: Cat) -> void:
	var spin := cat.stunt.spin
	if spin.on or spin.pace > 0.0: return
	var v := cat.velocity
	var shown := clampf(atan2(v.y, maxf(Vector2(v.x, v.z).length(), 1.0)), -0.8, 1.15)
	shown *= 0.92 if v.y > 0.0 else 0.62
	var want := asin(clampf((last.way as Vector3).y, -1.0, 1.0)) * 0.7 - 0.12
	var much := smoothstep(0.12, 0.42, cat.air_left) * (1.0 - smoothstep(0.55, 1.1, since if phase == AFTER else 9.0) * 0.6)
	spin.q = Quaternion(Vector3.RIGHT, clampf(want - shown, -1.9, 0.6) * much)


## Who holds the stick turned the cat with it before the sneeze. That must not brake the flight: the stick counts again when it was let go, or points somewhere else.
func _take_stick(cat: Cat) -> void:
	if _has_stick or cat.stick.length() < 0.25: return
	_held = cat.stick
	_driver = cat.driver
	_has_stick = true
	cat.driver = _quiet_stick


func _quiet_stick(cat: Cat) -> void:
	if _driver.is_valid(): _driver.call(cat)
	if cat.stick.length() < 0.25 or absf(cat.stick.angle_to(_held)) > 0.9 or not Nose.flies(cat):
		_give_stick_back()
		return
	cat.wish = Vector3.ZERO


func _give_stick_back() -> void:
	if not _has_stick: return
	_has_stick = false
	var cat := World.cat as Cat
	if cat and cat.driver == _quiet_stick: cat.driver = _driver
	_driver = Callable()


# --- a clean cat ---

## Washing ends it, with a sneeze so small and polite that nobody flies anywhere.
func _wash(cat: Cat, dt: float) -> void:
	if cat.mode != Cat.Mode.GROUND or cat.acts.rest != &"groom":
		_washing = 0.0
		return
	_washing += dt
	coat = maxf(coat - dt * 0.16, 0.0)
	if _washing < 1.5 or filler.full < 0.05: return
	filler.full = 0.0
	face.polite()
	Sfx.play(&"sneeze", cat.global_position + Vector3.UP * 0.2, -5.0, 1.45)
	Cloud.puff(self, Blast.mouth_of(cat), 0.10)
	Bus.cat_did.emit(&"small_sneeze", null)
