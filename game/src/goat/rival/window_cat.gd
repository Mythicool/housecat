class_name WindowCat
extends Node3D
## Maple, the orange neighbour of GardenDuel, comes to the windows of the house. It is the same cat with the same looks (GardenRivals.make), and it is never here while the lawn has it.
## Its body works only while somebody can see it through a pane. Else it is a place that moves along its way, and it comes just as punctually.
##   come(w, seconds)     over the fence of the garden to this window, up on the window box, sits down and looks in. Signal there(w)
##   run(w, seconds)      from the window where it is to another one                                               Signal there(w)
##   leave(seconds)       home over the fence. Signal gone         vanish()   not here any more, at once
##   tumble(hard)         backwards off the box into the snow, and gets up again. Signal up_again
##   pane()               the middle of the glass before it              pane_at(p, inside)   the place on the glass before somebody
##   bang(at, strong)     the pane rattles      knock()  it taps         mark()   where its paw meets the glass     voice(sound, seconds)    fog(at, strength)
##   seat                 metres from the middle of the window. sit_beside(cat) moves over so that the player sees it behind the glass
##   c                    the SecondCat, for faces and paws. Asleep while nobody sees it, but it may be told everything

signal there(window: StringName)
signal gone
signal up_again

enum { AWAY, COMES, SITS, RUNS, LEAVES, FALLEN }

const HOP := 0.75                ## seconds of a jump, with the crouch before it
const SLOWEST := 0.9
const FASTEST := 5.2
const STEP := 0.17               ## metres between two prints
const HIT := 0.17                ## seconds that a paw needs to the pane (CatMotionActs)
const GLOW := 1.4                ## in the evening the light of the room falls through the window on its face

var doing := AWAY
var window: StringName = &""     ## where it is, or where it goes
var seat := 0.0
var c: SecondCat
var shown := false
var left := 0.0                  ## seconds until it is there
var cost_usec := 0
var tracks := SnowTracks.new()
var _legs: Array[Dictionary] = []
var _i := 0                      ## it goes to _legs[_i]
var _at := Vector3.ZERO
var _unseen := 0.0
var _walked := 0.0
var _fall := 0.0
var _fog: Array[PaneFog] = []
var _glow := SpotLight3D.new()
var _glows := 0.0
var _look_again := 0.0


func _init() -> void:
	name = "WindowCat"
	process_priority = -12       # before SecondCat (-10)


func _ready() -> void:
	RivalWay.boxes(self)
	add_child(tracks)
	c = GardenRivals.make(self, 0, RivalWay.foot(&"living_south"), false)
	c.ground = RivalWay.floor_at
	c.stepped.connect(func(at: Vector3, _much: float) -> void: tracks.step(at, c.yaw))
	c.arrived.connect(func() -> void: _reached())
	c.landed.connect(func(_p: Vector3) -> void: _reached())
	_glow.name = "Glow"
	_glow.spot_angle = 23.0      # so narrow that it misses the cat inside, which is on the same layer
	_glow.spot_range = 1.7
	_glow.spot_attenuation = 0.6
	_glow.light_specular = 0.4
	_glow.light_color = Color(1.0, 0.86, 0.66)
	_glow.light_cull_mask = World.SEE_CAT
	_glow.shadow_enabled = false
	_glow.visible = false
	add_child(_glow)
	set_process(false)


func is_here() -> bool: return doing != AWAY
func at() -> Vector3: return c.at if shown else _at


# =====================================================================  where it goes

func come(w: StringName, seconds: float) -> void:
	c.body.bind_meshes(true)     # prepare on the way from the fence, before the first sight through a pane
	window = w
	seat = RivalWay.seat(w)
	var legs := RivalWay.from_fence(w)
	_at = legs[0].to
	c.put(_at, 0.0)
	c.body.powder = 0.10
	c.motion.purring = 0.0
	c.paw(null)
	c.mood(0.3, 0.0, 0.2)
	_walk(legs.slice(1), seconds, COMES)


func run(w: StringName, seconds: float) -> void:
	var legs := RivalWay.between(window, w)
	if doing == FALLEN: legs.pop_front()             # it lies in the snow already
	window = w
	seat = RivalWay.seat(w)
	_walk(legs, seconds, RUNS)


func leave(seconds: float) -> void:
	_walk(RivalWay.to_fence(window) if doing == SITS else RivalWay.home(at()), seconds, LEAVES)


## Beside this cat, so that the eye of the player sees both. While it is on its way it changes where it will land.
func sit_beside(of: Node3D) -> void:
	var eye := get_viewport().get_camera_3d()
	if eye == null or not doing in [SITS, COMES, RUNS]: return
	var x := RivalWay.beside(window, of.global_position, eye.global_position, seat)
	if absf(x - seat) < 0.02: return
	seat = x
	if doing != SITS:
		if _i < _legs.size() - 1 or not shown: _legs[-1].to = RivalWay.spot(window, seat).origin
		else: seat = RivalWay.local(window, _legs[-1].to).x          # it is in the air already
		return
	_at = RivalWay.spot(window, seat).origin
	if not shown: return
	c.paw(null)
	c.act(&"")
	c.go([_at], 0.75)


## It sits, and does not walk along its box.
func is_settled() -> bool: return doing == SITS and (not shown or not c.goes())


func vanish() -> void:
	doing = AWAY
	shown = false
	left = 0.0
	c.park()
	for f in _fog: f.wipe()
	_glow.visible = false
	_glow.light_energy = 0.0
	set_process(false)


func tumble(hard := false) -> void:
	if doing != SITS: return
	doing = FALLEN
	_fall = 1.5 if hard else 0.75
	var yaw := RivalWay.spot(window).basis.get_euler().y
	var to := RivalWay.foot(window)
	if not shown:
		_at = to
		return
	c.stop()
	c.jump_to(to, 0.16, 0.05)
	c.turn_to(yaw)               # it does not turn its back on such a thing


func _walk(legs: Array[Dictionary], seconds: float, what: int) -> void:
	_legs = legs
	_i = 0
	left = seconds
	doing = what
	c.look_to(null)
	c.hiss(0.0)
	set_process(true)
	if shown:
		c.stop()
		_go_on()


## Metres and jumps that are left.
func _rest() -> Vector2:
	var sum := Vector2.ZERO
	var p := at()
	for i in range(_i, _legs.size()):
		if _legs[i].hop: sum.y += 1.0
		else: sum.x += p.distance_to(_legs[i].to)
		p = _legs[i].to
	return sum


func _pace() -> float:
	var r := _rest()
	return clampf(r.x / maxf(left - r.y * HOP, 0.2), SLOWEST, FASTEST)


func _go_on() -> void:
	if _i >= _legs.size():
		_arrive()
		return
	if _legs[_i].hop:
		var fast := left < 9.0 and doing != LEAVES
		c.jump_to(_legs[_i].to, 0.10, 0.16 if fast else 0.32)
		return
	var way := []
	for i in range(_i, _legs.size()):
		if _legs[i].hop: break
		way.append(_legs[i].to)
	c.go(way, _pace())


## The real cat has come to the end of a walk or of a jump.
func _reached() -> void:
	if doing == SITS: _settle()
	if doing == FALLEN or doing == SITS or _i >= _legs.size(): return
	if _legs[_i].hop: _i += 1
	else: while _i < _legs.size() and not _legs[_i].hop: _i += 1
	_go_on()


func _arrive() -> void:
	left = 0.0
	if doing == LEAVES:
		vanish()
		gone.emit()
		return
	doing = SITS
	_at = RivalWay.spot(window, seat).origin
	_settle()
	there.emit(window)


func _settle() -> void:
	c.turn_to(RivalWay.spot(window).basis.get_euler().y)
	c.act(&"sit")


## Nobody looks. The same way in the same time.
func _advance(dt: float) -> void:
	var r := _rest()
	var far := r.x + r.y * HOP * 1.6
	var go := far * clampf(dt / maxf(left, dt), 0.0, 1.0)
	while _i < _legs.size():
		var to: Vector3 = _legs[_i].to
		var d := HOP * 1.6 if _legs[_i].hop else _at.distance_to(to)
		if _legs[_i].hop:
			_walked += go
			if _walked < d: return
			go = _walked - d
			_walked = 0.0
			_at = to
		elif go < d:
			_at = _at.move_toward(to, go)
			_walked += go
			while _walked > STEP:
				_walked -= STEP
				tracks.step(_at, atan2(_at.x - to.x, _at.z - to.z))
			return
		else:
			go -= d
			_at = to
		_i += 1
	_arrive()


# =====================================================================  seen or not

func _process(delta: float) -> void:
	var t0 := Time.get_ticks_usec()
	var dt := minf(delta, 0.1)
	left = maxf(left - dt, 0.0)
	var eye := get_viewport().get_camera_3d()
	var see := eye != null and RivalWay.sees(eye.global_position, at() + Vector3.UP * 0.2)
	_unseen = 0.0 if see else _unseen + dt
	if see and not shown: _wake()
	elif shown and _unseen > 0.4: _sleep()
	if doing == FALLEN: _lie(dt)
	elif doing != SITS and not shown: _advance(dt)
	elif doing != SITS and _i < _legs.size() and not _legs[_i].hop: c.hurry(_pace())
	_shine(dt)
	if shown:
		if doing != SITS: _at = c.at
		c.body.powder = move_toward(c.body.powder, 0.10, dt * 0.10)
	cost_usec = Time.get_ticks_usec() - t0


## As bright as the room behind the window is, and only when it is dark outside.
func _shine(dt: float) -> void:
	_look_again -= dt
	if _look_again <= 0.0 and World.light:
		_look_again = 0.8
		var f := Shell.frame(Plan.OPENINGS[window])
		var here := shown and doing == SITS
		var room: float = maxf(World.light.bounce.brightness(f * Vector3(0.0, 1.2, 0.8), -f.basis.z), 0.0) if here and World.light.night > 0.0 else 0.0
		_glows = GLOW * float(World.light.night) * clampf(room / 0.28, 0.0, 1.5)
		if here and _glows > 0.0:
			var y := RivalWay.sill(window)
			_glow.global_position = f * Vector3(seat, y + 0.85, 0.06)
			_glow.look_at(f * Vector3(seat, y + 0.22, -0.42), Vector3.UP)
	_glow.light_energy = move_toward(_glow.light_energy, _glows, dt * 2.5)
	_glow.visible = _glow.light_energy > 0.01


func _wake() -> void:
	shown = true
	_look_again = 0.0
	c.set_active(true)
	if doing == SITS:
		c.put(_at, RivalWay.spot(window).basis.get_euler().y)
		_settle()
	else:
		var to: Vector3 = _legs[mini(_i, _legs.size() - 1)].to if not _legs.is_empty() else _at + Vector3.FORWARD
		var d := to - _at
		if doing != FALLEN and _i < _legs.size() and not _legs[_i].hop: _at.y = RivalWay.floor_at(_at.x, _at.z)
		c.put(_at, atan2(-d.x, -d.z) if Vector2(d.x, d.z).length() > 0.05 else c.yaw)
		_walked = 0.0
		if doing != FALLEN: _go_on()


## It keeps its place on the way. In the middle of a jump it counts as landed.
func _sleep() -> void:
	shown = false
	if doing == FALLEN: _at = RivalWay.foot(window)
	elif doing != SITS: _at = c.at
	if doing != SITS and doing != FALLEN and _i < _legs.size():
		if _legs[_i].hop:
			_at = _legs[_i].to
			_i += 1
		else: _i = mini(_i + c.passed(), _legs.size() - 1)          # its walk covers several legs at once
	_walked = 0.0
	c.stop()
	c.set_active(false)


func _lie(dt: float) -> void:
	if _fall <= 0.0 or (shown and c.goes()): return
	_fall -= dt
	if shown and _fall > 0.25 and c.motion.title != &"side":
		c.act(&"side")
		c.body.powder = 0.75
	if _fall <= 0.0:
		c.act(&"")
		up_again.emit()          # whoever has thrown it down says where it goes now


# =====================================================================  the pane

func pane() -> Vector3: return RivalWay.glass(window, seat)
## The way into the room.
func into() -> Vector3: return Shell.frame(Plan.OPENINGS[window]).basis.z


## The place on the glass before somebody. inside: metres on this side of it.
func pane_at(p: Vector3, inside := 0.0) -> Vector3:
	var o: Dictionary = Plan.OPENINGS[window]
	var q := RivalWay.local(window, p)
	var half := Shell.width(o) * 0.5 - 0.09
	return Shell.frame(o) * Vector3(clampf(q.x, -half, half), clampf(p.y, float(o.sill) + 0.12, float(o.head) - 0.12), Openings.FRAME_Z + inside)


## Where its paw meets the glass: halfway to the paw of this cat.
func mark(of: Node3D = null) -> Vector3:
	if of == null: return pane()
	var o: Dictionary = Plan.OPENINGS[window]
	var x := seat + clampf((RivalWay.local(window, of.global_position).x - seat) * 0.5, -0.16, 0.16)
	return Shell.frame(o) * Vector3(x, float(o.sill) + 0.27, Openings.FRAME_Z - 0.02)


## The paw goes up beside its face, on the side of this cat, where the player sees it.
func lift_paw(of: Node3D) -> void:
	var side := 1.0 if RivalWay.local(window, of.global_position).x >= seat else -1.0
	c.paw(Shell.frame(Plan.OPENINGS[window]) * Vector3(seat + side * 0.12, RivalWay.sill(window) + 0.37, -RivalWay.OUT + 0.16))


## The pane rattles, and crumbs of snow fall from the frame.
func bang(at_pane: Vector3, strong := 1.0) -> void:
	Sfx.play(&"thud_glass", at_pane, 5.0 * strong, randf_range(0.80, 0.90))
	Sfx.play(&"hit_glass_m", at_pane, -8.0 + 5.0 * strong, 0.72)
	if not shown or World.props == null: return
	var top := RivalWay.before(window, 0.24, float(Plan.OPENINGS[window].head) - 0.05)
	Grains.toss(&"snow", Vector3(at_pane.x, top.y, at_pane.z).lerp(top, 0.5), Vector3.DOWN * 0.2, int(9 * strong), 0.25)


## Tap, tap. Is anybody there?
func knock() -> void:
	var here := pane()
	c.paw(here, true)
	get_tree().create_timer(HIT, false).timeout.connect(func() -> void: if doing == SITS: Sfx.play(&"thud_glass", here, 2.0, 1.05))
	get_tree().create_timer(0.42, false).timeout.connect(func() -> void: if doing == SITS: c.paw(null))


func voice(sound: StringName, long: float, db := 5.0, pitch := 0.84) -> void:
	c.speak(long)
	Sfx.play(sound, pane() - into() * 0.12, db, pitch)


## Breath on the glass, outside (its own) or inside (Smokey's).
func fog(at_pane: Vector3, strength := 0.8, wide := 0.11) -> void:
	var f: PaneFog = null
	for old in _fog: if old.is_free(): f = old
	if f == null:
		if _fog.size() >= 6: f = _fog.pop_front()
		else:
			f = PaneFog.new()
			add_child(f)
		_fog.append(f)
	f.breathe(at_pane, into(), strength, wide)
