extends Node3D
## The real things that fall up: whatever lies loose under an open sky, the lightest first, at most forty. They turn, meet under the boards, follow the nozzle, hang still for one breath and fall. Nothing breaks, nothing is lost.
##   list                    who flies now (Caught)         has(prop)
##   home_again(...)         back to their places while nobody looks. One of four stays where it came down, until sleep()
## Some great buttons and coins of its own lie around in the hall, so that there is always something to ride on.

const Way := preload("res://src/under/storm/way.gd")
const Giant := preload("res://src/under/giant.gd")
const Under := preload("res://src/under/under.gd")

const MOST := 40
const WIDE := 5.2                ## radius of the column in which things are taken
const LOW := 0.25                ## gravity while they come down: slow, because they are big
const FIRST_HOME := 18.0         ## seconds after the rain
const LAST_HOME := 58.0
const OWN: Array[Array] = [          ## kind, times, options, place. The floor is looked up when the hall is built
	[&"button", 19.0, {"color": Color(0.60, 0.07, 0.05), "kg": 1.3}, Vector2(33.6, -8.7)], [&"button", 16.0, {"color": Color(0.80, 0.72, 0.55), "kg": 1.0}, Vector2(45.6, -5.6)], [&"button", 22.0, {"color": Color(0.07, 0.17, 0.30), "kg": 1.6}, Vector2(47.6, 3.6)],
	[&"button", 17.0, {"color": Color(0.10, 0.26, 0.15), "kg": 1.1}, Vector2(28.6, 6.6)], [&"coin", 9.0, {"kg": 0.8}, Vector2(28.0, -3.4)], [&"coin", 12.0, {"kg": 1.2}, Vector2(46.6, 8.4)], [&"dice", 11.0, {"kg": 1.2}, Vector2(29.8, 4.4)],
	[&"dice", 9.0, {"color": Color(0.62, 0.06, 0.05), "kg": 0.9}, Vector2(44.0, -9.8)], [&"book", 2.2, {"kg": 2.6}, Vector2(27.2, 8.8)], [&"yarn_ball", 4.5, {"color": Color(0.74, 0.50, 0.12), "kg": 0.5}, Vector2(47.0, -1.0)]]

class Caught:
	var p: Prop
	var start: Transform3D
	var since := 0.0
	var gravity := 1.0
	var breaks := 0.0
	var opens := false
	var spin := Vector3.ZERO
	var lane := 0.0              ## 0..1, its own place in the column
	var stays := false           ## it lies elsewhere until the next visit
	var is_home := false
	var restored := false

var list: Array[Caught] = []
var own: Array[Prop] = []
var ridden: Prop                 ## the cat sits on it, somebody else steers it (cat_air.gd)
var steer := Vector3.ZERO
var cost_usec := 0

var _known := {}                 ## prop -> Caught
var _shut := {}                  ## what lies under a roof
var _moved: Array[Caught] = []   ## of this visit
var _turn := 0
var _look := 0
var _rattle := 0.0
var _q := PhysicsRayQueryParameters3D.new()


func build(under: Node3D) -> void:
	name = "Flock"
	# Older house builds signal mouth pickups only, newer props report every kind of claim.
	var mouth := World.cat.get_node_or_null(^"Mouth")
	if mouth: mouth.connect(&"took", _claimed)
	_q.collision_mask = World.SOLID
	for a: Array in OWN:
		await Giant.prepare(under, a[0], a[1], _skin(a[2]))
		var p: Vector2 = a[3]
		var o := _skin(a[2])
		o["kg"] = a[2].kg
		own.append(Giant.loose(self, a[0], a[1], Transform3D(Basis(Vector3.UP, p.x), Vector3(p.x, _floor(p), p.y)), o))
		await under.call(&"breath")


static func _skin(o: Dictionary) -> Dictionary:
	var r := {"dust": 0.35}
	for n: String in o: if n != "kg": r[n] = o[n]
	return r


func _floor(p: Vector2) -> float:
	_q.from = Vector3(p.x, 6.0, p.y)
	_q.to = Vector3(p.x, 0.0, p.y)
	var h := get_world_3d().direct_space_state.intersect_ray(_q)
	return 0.51 if h.is_empty() else float(h.position.y) + 0.01


func has(p: Variant) -> bool: return _known.has(p)


# --- up ---

## One tick of wind. now: second of the storm, pull: Way.pulls(now).
func blow(now: float, pull: float, dt: float) -> void:
	var t0 := Time.get_ticks_usec()
	_take(now, pull)
	var c := Way.at(now)
	var push := Way.speed(now)
	_turn += 1
	for i in list.size():
		var f := list[i]
		if not is_instance_valid(f.p) or f.p.carried or f.p.is_broken: continue
		f.since += dt
		if (i + _turn) % 2 == 0 or f.p == ridden: _carry(f, now, c, push, pull, dt if f.p == ridden else dt * 2.0)
	_sound(dt, pull)
	cost_usec = Time.get_ticks_usec() - t0


## Some of all loose things in each tick. The heavier it is, the longer it holds out.
func _take(now: float, pull: float) -> void:
	if pull < 0.4 or list.size() >= MOST or Props.all.is_empty(): return
	var foot := Way.lean(now, 1.0)
	for _k in 12:
		_look = (_look + 1) % Props.all.size()
		var p := Props.all[_look]
		if not is_instance_valid(p) or _known.has(p) or p.carried or p.is_broken or p.freeze or _shut.has(p): continue
		var at := p.global_position
		if Vector2(at.x - foot.x, at.z - foot.z).length() > WIDE or now < p.mass * 1.6 - 0.3 or not Under.is_in(at): continue
		if World.cat.bite.on and World.cat.bite.what == p: continue
		_q.from = p.center()
		_q.to = Vector3(at.x, 20.5, at.z)
		if not get_world_3d().direct_space_state.intersect_ray(_q).is_empty():
			_shut[p] = true
			continue
		catch(p)
		if list.size() >= MOST: return


func catch(p: Prop) -> Caught:
	if p.carried or p.is_broken: return null
	if _known.has(p): return _known[p]
	var f := Caught.new()
	f.p = p
	f.start = p.global_transform
	for m in _moved:          # it was moved by an earlier storm already, its place is still the old one
		if m.p == p:
			f.start = m.start
			_moved.erase(m)
			break
	f.gravity = p.gravity_scale
	f.breaks = p.breaks_at
	f.opens = p._opens
	f.spin = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * randf_range(1.2, 3.4)
	f.lane = randf()
	p.breaks_at = 0.0
	p._opens = false
	p.touch(&"")
	p.gravity_scale = 0.0
	p.angular_velocity = f.spin
	list.append(f)
	_moved.append(f)
	_known[p] = f
	if p.has_signal(&"carried_changed"): p.connect(&"carried_changed", _claimed.bind(p))
	return f


## A new claim copies the live gravity before it announces itself. Give the owner
## the ordinary value for both the current body and its eventual unclaim().
func _claimed(p: Prop) -> void:
	if not p.carried or not _known.has(p): return
	var f: Caught = _known[p]
	_as_before(f)
	_shut[p] = true
	_known.erase(p)
	list.erase(f)
	_moved.erase(f)


func _carry(f: Caught, now: float, c: Vector3, push: Vector3, pull: float, dt: float) -> void:
	var p := f.p
	var at := p.global_position
	var high := clampf(at.y / Way.SKY, 0.0, 1.0)
	var axis := Way.lean(now, at.y)
	var off := Vector3(at.x - axis.x, 0.0, at.z - axis.z)
	var r := off.length()
	var size := p.look.box.get_longest_axis_size() * 0.5
	var in_it := smoothstep(WIDE + 2.0, WIDE - 0.5, r)
	var top := minf(Way.top(at.x), Way.top(at.x + push.x * 0.25)) - size
	var v := Vector3.ZERO
	if p == ridden: v = steer + Vector3.UP * 0.5 * pull + push * 0.5 * in_it
	else:
		var goal := lerpf(1.2, 3.8, f.lane)
		v = off.cross(Vector3.DOWN) / maxf(r, 0.5) * 2.4 * in_it                                   # round
		v += off / maxf(r, 0.4) * clampf(goal - r, -2.0, 1.0) * in_it                              # each on its own circle
		v += push * lerpf(0.75, 0.95, high) * in_it
		v.y = pull * (lerpf(4.6, 2.2, clampf(p.mass / 5.0, 0.0, 1.0)) * lerpf(0.35, 1.0, in_it))
		if in_it < 0.1 and at.y > 17.0: v += (c - at) * Vector3(1, 0, 1) * 0.10          # it rattles along behind
	if at.y > top - 1.2: v.y = minf(v.y, (top - at.y) * 3.0)
	v = v.limit_length(9.0)
	p.linear_velocity = p.linear_velocity.lerp(v, 1.0 - exp(-2.6 * dt))
	p.sleeping = false
	if p == ridden:
		var up := p.global_basis.y
		if up.y < 0.0: up = -up
		p.angular_velocity = up.cross(Vector3.UP) * 5.0 + Vector3.UP * 0.5
	elif p.angular_velocity.length() < 0.8: p.angular_velocity = p.angular_velocity.lerp(f.spin, 0.1)


## What hangs under the boards knocks against them.
func _sound(dt: float, pull: float) -> void:
	_rattle -= dt
	if _rattle > 0.0 or pull <= 0.2 or list.is_empty(): return
	_rattle = randf_range(0.10, 0.30)
	var f: Caught = list.pick_random()
	if is_instance_valid(f.p) and f.p.global_position.y > 19.5: Sfx.impact(f.p.surf, &"wood", randf_range(1.5, 3.5), f.p.global_position, 0.4)


# --- still, and down ---

func hang(dt: float) -> void:
	for f in list:
		if not is_instance_valid(f.p) or f.p.carried or f.p.is_broken: continue
		f.p.linear_velocity *= exp(-5.0 * dt)
		f.p.angular_velocity *= exp(-2.0 * dt)
		f.p.sleeping = false


func fall() -> void:
	for f in list:
		if not is_instance_valid(f.p) or f.p.carried or f.p.is_broken: continue
		f.p.gravity_scale = maxf(LOW, minf(f.gravity, 0.45)) * randf_range(0.85, 1.25)
		f.p.linear_velocity = Vector3(randf_range(-0.5, 0.5), randf_range(-0.6, 0.0), randf_range(-0.5, 0.5))
		f.p.start_again()
		f.stays = randf() < 0.25
	list.clear()


## since: seconds after the rain has begun. Three of four are put back when nobody sees the old place nor the new one.
func home_again(since: float) -> bool:
	if since < FIRST_HOME: return false
	var left := 0
	for f in _moved:
		if f.is_home: continue
		if not is_instance_valid(f.p) or f.p.is_broken:
			f.is_home = true
			continue
		if f.p.sleeping or f.p.carried or since >= LAST_HOME: _as_before(f)
		if f.stays and f.restored: continue
		left += 1
		if f.p.carried or not f.p.sleeping and since < LAST_HOME: continue
		if _seen(f.p.global_position) or _seen(f.start.origin): continue
		_put(f)
	return left == 0


func _as_before(f: Caught) -> void:
	if f.restored: return
	f.restored = true
	if f.p.has_signal(&"carried_changed") and f.p.is_connected(&"carried_changed", _claimed.bind(f.p)):
		f.p.disconnect(&"carried_changed", _claimed.bind(f.p))
	if f.p.carried and f.p._before.has("gravity_scale"): f.p._before.gravity_scale = f.gravity
	f.p.gravity_scale = f.gravity
	f.p.breaks_at = f.breaks
	f.p._opens = f.opens


static func _seen(at: Vector3) -> bool:
	var cam := World.cat.get_viewport().get_camera_3d()
	return cam != null and cam.global_position.distance_to(at) < 30.0 and (cam.is_position_in_frustum(at) or cam.global_position.distance_to(at) < 2.0)


func _put(f: Caught) -> void:
	f.is_home = true
	_as_before(f)
	_known.erase(f.p)
	f.p.global_transform = f.start
	f.p.linear_velocity = Vector3.ZERO
	f.p.angular_velocity = Vector3.ZERO
	f.p.reset_physics_interpolation()
	f.p.start_again()
	f.p.sleeping = true


## Before the next storm: who still lies elsewhere may be taken again.
func again() -> void:
	# A second storm may be started during rain in tests. Never take the rain's
	# temporary gravity as a prop's permanent setting.
	for f in _moved:
		if is_instance_valid(f.p): _as_before(f)
	_known.clear()
	_shut.clear()
	list.clear()


## The cat goes home: everything of the hall is where it was. What it carries in its mouth stays there.
func sleep() -> void:
	for f in _moved: if is_instance_valid(f.p) and not f.p.is_broken and not f.is_home:
		if f.p.carried: _as_before(f)
		else: _put(f)
	_moved.clear()
	ridden = null
	again()


func awake() -> int:
	var n := 0
	for p in Props.all: n += int(is_instance_valid(p) and not p.sleeping and not p.freeze)
	return n
