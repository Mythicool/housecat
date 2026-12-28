extends Node3D
## What fourteen dust bunnies want. They sit in the dust and nibble, watch the cat, follow it when it walks away slowly, flee from running paws, hide behind each other, hop with the metronome, and let themselves be driven, also into the slipper.
##   herd.list                      all of them, bunnies/bunny.gd
##   herd.in_slipper()              how many sit in it
## The bed on the cat is in blanket.gd.

const Bunny := preload("res://src/under/bunnies/bunny.gd")
const Slipper := preload("res://src/under/bunnies/slipper.gd")
const Cloud := preload("res://src/under/sneeze/cloud.gd")

const COUNT := 14
const HOME := Vector3(27.5, 0.5, -7.5)         ## between the overlook and the dunes, beside a drift
const WIDE := 1.7
const SCARE_RUN := 1.9                          ## metres: so near a running cat makes them flee
const SCARE_WALK := 0.95                        ## so near a walking one only pushes them ahead, like sheep
const SCARE_LAND := 1.3
const RUNS := 2.1                               ## metres per second from which on it is running
const FOLLOW := 7.0
const DANCE := 7.5                              ## metres from the metronome. At home it is too far away, the cat has to bring them
const LOST := 14.0                              ## further from home than that, and alone: it goes to pieces and gathers at home
const SHEPHERD := &"under_flock"

var list: Array[Bunny] = []
var slipper: Slipper
var blanket: RefCounted                         ## blanket.gd
var is_paid := false
var cost_usec := 0

var _still := 0.0                               ## seconds that the cat has not moved
var _middle := HOME
var _sounds := 0.0
var _picture := 0
var _party := 0.0
var _answer := 0.0


func setup(of: Slipper) -> void:
	slipper = of
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in COUNT:
		var b := Bunny.new()
		b.name = "Bunny%d" % (i + 1)
		b.num = i
		b.share = fposmod(0.137 + i * 0.618034, 1.0)
		b.brave = 1.0 - i / float(COUNT - 1)
		b.small = lerpf(0.043, 0.060, fposmod(i * 0.381966 + 0.2, 1.0))
		b.position = HOME + Vector3.UP * 0.02
		b.burst_at.connect(_burst)
		b.came_down.connect(_down)
		add_child(b)
		list.append(b)


## Everybody at home again, as at the beginning.
func settle() -> void:
	is_paid = false
	_still = 0.0
	_party = 0.0
	for b in list:
		b.home = false
		b.offended = 0.0
		b.proud = 0.0
		b.tremble = 0.0
		b.press = 0.0
		b.seat = Callable()
		b.seat_no = -1
		var a := TAU * b.share
		var at: Variant = null
		for k in 12:
			var p := HOME + Vector3(cos(a + k), 0, sin(a + k)) * WIDE * lerpf(0.25, 1.0, fposmod(b.share * 7.3 + k * 0.4, 1.0))
			b.global_position = p + Vector3.UP * 0.05
			at = b.way_to(p)
			if at != null and _room(at, b): break
		b.gather(at if at != null else HOME)
		b.whole = 1.0
		b.wait = randf() * 2.0


func in_slipper() -> int:
	var n := 0
	for b in list: n += int(b.home and b.state == Bunny.SIT)
	return n


# --- what they hear ---

func heard(at: Vector3, loud: float, source: Node) -> void:
	for b in list:
		var d := b.global_position.distance_to(at)
		var felt := loud * clampf(1.0 - d / 14.0, 0.0, 1.0)
		if felt < 0.05: continue
		b.hear(at, felt)
		if felt > 0.42 and b.state == Bunny.SIT and source != self: b.wait = minf(b.wait, 0.1 + randf() * 0.2)


## The cat has said something. All tufts turn, everything stops, and then the bravest one hops once, as an answer.
func called(at: Vector3) -> void:
	for b in list:
		if b.global_position.distance_to(at) > 9.0: continue
		b.hear(at, 0.3)
		b.wait = maxf(b.wait, 1.1)
	_answer = 1.0


func ticked(at: Vector3) -> void:
	for b in list:
		if b.state != Bunny.SIT or b.tremble > 0.2 or b.global_position.distance_to(at) > DANCE or b.wait > 1.0 and not b.home: continue
		b.hop(b.global_position, 0.05 + 0.03 * b.share, 0.24)


func _burst(at: Vector3, big: float) -> void:
	Cloud.puff(self, at, 0.26 * big)
	Sfx.play(&"soot_puff", at, -13.0, randf_range(1.75, 2.1))
	var sneeze: Node = get_parent().call(&"other", &"sneeze")
	if sneeze and at.distance_to(World.cat.global_position) < 0.7: sneeze.call(&"dust_on", 0.10)


func _down(b: Bunny, hard: float) -> void:
	if _sounds > 0.0 or hard < 0.045 or b.global_position.distance_to(World.cat.global_position) > 5.0: return
	_sounds = 0.07
	Sfx.play(&"soot_trickle", b.global_position, -9.0, randf_range(1.5, 1.9))


# --- each picture ---

func _process(delta: float) -> void:
	var t0 := Time.get_ticks_usec()
	var dt := minf(delta, 0.05)
	var cat := World.cat as Cat
	_still = _still + dt if cat.speed < 0.12 and cat.mode == Cat.Mode.GROUND else 0.0
	_sounds -= dt
	_middle = _where_most()
	blanket.call(&"tick", cat, dt)
	_wash(cat, dt)
	_say_hello(cat, dt)
	_picture += 1
	for b in list:
		b.is_new = true
		if b.is_calm():
			b.owed += dt
			b.is_new = (_picture + b.num) % 2 == 0
			if not b.is_new: continue
		var step := minf(maxf(b.owed, dt), 0.05)
		b.owed = 0.0
		b.tick(step)
		if b.state == Bunny.DUST and b.gathers_in <= 0.0: _gather(b)
		elif b.state == Bunny.SIT and b.whole > 0.9: _think(b, cat, step)
	_slipper_full(dt)
	cost_usec = Time.get_ticks_usec() - t0


func _where_most() -> Vector3:
	var sum := Vector3.ZERO
	var n := 0
	for b in list:
		if b.state in [Bunny.SIT, Bunny.HOP] and not b.home:
			sum += b.global_position
			n += 1
	return sum / n if n > 0 else HOME


func _think(b: Bunny, cat: Cat, dt: float) -> void:
	var c := cat.global_position
	var to := b.global_position - c
	if b.wait > 0.0 and to.length_squared() > 16.0:
		b.tremble = maxf(b.tremble - dt * 0.7, 0.0)
		return
	var high := absf(to.y)
	to.y = 0.0
	var d := to.length()
	var way := to / maxf(d, 0.01)
	var fast := cat.velocity.length()
	var near := d < 6.0 and high < 1.5
	var runs := cat.zooming and fast > 1.0 or fast > RUNS
	var scare := SCARE_RUN if runs else SCARE_WALK * lerpf(1.15, 0.8, b.brave)
	var afraid := near and d < scare * 1.5 and (runs or cat.stalking and d < 1.6)
	b.tremble = move_toward(b.tremble, 1.0 if afraid and high < 1.0 else 0.0, dt * (6.0 if afraid else 0.7))
	if b.home:
		_at_home(b, cat, d, runs)
		return
	if near and high < 0.6 and cat.mode == Cat.Mode.GROUND:
		if runs and d < scare:
			_flee(b, way, d, cat)
			return
		var comes := cat.velocity.dot(way)
		if not runs and comes > 0.10 and d < scare and b.wait < 0.35:
			_driven(b, way, cat)
			return
	if b.wait > 0.0: return
	if blanket.call(&"wants", b): return
	if near and cat.velocity.dot(way) < -0.05 and fast < RUNS and fast > 0.12 and d > lerpf(0.8, 1.6, 1.0 - b.brave) and d < FOLLOW:
		_hop_to(b, c + way * 0.7, 0.20 + 0.12 * b.brave)
		b.wait = randf_range(0.03, 0.22)
		return
	if near and _still > 0.0: _watch(b, c, way, d, cat)
	else: _idle(b)


## Away, all in about the same direction. Who is too late is a ball that rolls.
func _flee(b: Bunny, way: Vector3, d: float, cat: Cat) -> void:
	if d < 0.34:
		b.roll((way + cat.velocity.normalized() * 0.6).normalized() * minf(1.2 + cat.velocity.length() * 0.5, 3.0))
		return
	var together := _middle - b.global_position
	together.y = 0.0
	var go := (way + together.limit_length(1.0) * 0.30 + _any() * 0.25).normalized()
	if not _into_slipper(b, go): _hop_to(b, b.global_position + go * 0.6, randf_range(0.34, 0.46), 0.13, 0.25)
	b.wait = 0.02


func _driven(b: Bunny, way: Vector3, cat: Cat) -> void:
	var together := _middle - b.global_position
	together.y = 0.0
	var go := (way * 0.8 + cat.velocity.normalized() * 0.35 + together.limit_length(1.0) * 0.45 + _any() * 0.12).normalized()
	if not _into_slipper(b, go): _hop_to(b, b.global_position + go * 0.4, randf_range(0.20, 0.27), 0.075, 0.24)
	b.wait = randf_range(0.02, 0.14)


## A warm dark hole. Who is driven past it thinks that it was its own idea.
func _into_slipper(b: Bunny, go: Vector3) -> bool:
	if slipper == null: return false
	var door: Vector3 = slipper.door()
	var d := door - b.global_position
	d.y = 0.0
	if d.length() > 1.25 or d.length() > 0.35 and d.normalized().dot(go) < 0.25: return false
	if d.length() > 0.45:
		_hop_to(b, door, 0.27, 0.08, 0.24)
		return true
	b.home = true
	b.hop(slipper.place(b.num), 0.24, 0.36)
	return true


func _at_home(b: Bunny, cat: Cat, d: float, runs: bool) -> void:
	if b.wait > 0.0: return
	if d < 0.45 and runs or _party < -1.0 and _party > -50.0 and cat.global_position.distance_to(b.global_position) > 0.6:
		b.home = false
		var door := slipper.door()
		var landing := door
		if b.way_to(door) != null:
			var beyond: Variant = b.way_to(door + slipper.out() * randf_range(0.2, 0.6) + _any() * 0.3)
			if beyond != null: landing = beyond
		b.hop(landing, 0.28, 0.40)
		return
	b.wait = randf_range(0.6, 3.0)
	if randf() < 0.4: b.nibble()
	else: b.face(cat.global_position if d < 5.0 else slipper.door())


## The cat sits still. The brave ones come closer, and the shy ones find out how well one is hidden behind a friend.
func _watch(b: Bunny, c: Vector3, way: Vector3, d: float, cat: Cat) -> void:
	b.wait = randf_range(0.5, 1.9)
	if cat.acts.rest == &"" and d < 0.32 and cat.gesture == &"":
		_hop_to(b, c + way * 0.6, 0.2)
		return
	var rests := cat.acts.rest != &""
	var best := lerpf(1.7, 0.45 if rests else 0.75, b.brave)
	if _still > 3.0 and d > best + 0.25:
		_hop_to(b, c + way.rotated(Vector3.UP, randf_range(-0.5, 0.5)) * best, randf_range(0.10, 0.22) if d < best + 1.0 else randf_range(0.20, 0.30), 0.06, 0.23)
		b.wait = randf_range(0.2, 1.6 - b.brave) * (1.0 if d < best + 1.0 else 0.4)
		return
	if b.brave < 0.55 and d < 2.2 and not rests and randf() < 0.7:
		var friend: Bunny = null
		for o in list:
			if o == b or not o.is_free() or o.home or o.global_position.distance_to(b.global_position) > 0.8: continue
			var e := o.global_position.distance_to(c)
			if e < d and (friend == null or e < friend.global_position.distance_to(c)): friend = o
		if friend:
			var behind := friend.global_position + (friend.global_position - c).normalized() * (friend.radius() + b.radius()) * 1.25
			if behind.distance_to(b.global_position) > 0.06: _hop_to(b, behind, 0.22, 0.05, 0.22, friend)
			b.shut = 1.0 if randf() < 0.5 else 0.0          # who sees nothing is not seen
			b.wait = randf_range(1.0, 2.5)
			b.face(c)
			return
	b.shut = 0.0
	if b.offended > 0.0 or randf() < 0.75: b.face(c)
	if randf() < 0.3: b.nibble()


func _idle(b: Bunny) -> void:
	b.shut = 0.0
	b.wait = randf_range(0.5, 2.8)
	var away := b.global_position - HOME
	away.y = 0.0
	if away.length() > LOST and b.global_position.distance_to(World.cat.global_position) > 7.0:
		b.burst()
		b.gathers_in = 2.0 + randf() * 3.0
		return
	var r := randf()
	if away.length() > WIDE * 1.3 and r < 0.75:
		_hop_to(b, HOME + _any() * WIDE * 0.6, randf_range(0.18, 0.30))
		b.wait = randf_range(0.15, 0.9)
	elif r < 0.45: b.nibble()
	elif r < 0.70: b.yaw_to(b.yaw + randf_range(-1.4, 1.4))
	else: _hop_to(b, b.global_position + _any() * 0.5, randf_range(0.10, 0.24), 0.05, 0.22)


# --- hops ---

func _any() -> Vector3: return Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)


## One hop of this length towards a place, round whatever stands in the way.
func _hop_to(b: Bunny, p: Vector3, long: float, high := 0.075, seconds := 0.25, beside: Bunny = null) -> bool:
	var d := p - b.global_position
	d.y = 0.0
	var step := minf(long, d.length())
	if step < 0.03: return false
	d = d.normalized()
	for a: float in [0.0, 0.6, -0.6, 1.2, -1.2, 2.0, -2.0]:
		var at: Variant = b.way_to(b.global_position + d.rotated(Vector3.UP, a) * step)
		if at == null or not _room(at, b, beside): continue
		b.hop(at, high + maxf((at as Vector3).y - b.global_position.y, 0.0), seconds * randf_range(0.92, 1.1))
		return true
	return false


## Nobody hops onto somebody else. They are soft, so they may touch.
func _room(p: Vector3, b: Bunny, beside: Bunny = null) -> bool:
	for o in list:
		if o == b or o == beside or not o.is_there(): continue
		var q := o.goal if o.state == Bunny.HOP else o.global_position
		if q.distance_squared_to(p) < pow((o.radius() + b.radius()) * 0.92, 2.0): return false
	return true


## The dust comes together again, somewhere else. Mostly near the others.
func _gather(b: Bunny) -> void:
	var at := _free_place(b, _middle if _middle.distance_to(HOME) < LOST else HOME, 0.5, 1.8)
	b.gather(at)
	b.offended = 5.0
	b.face(World.cat.global_position)


func _free_place(b: Bunny, by: Vector3, from: float, to: float) -> Vector3:
	for k in 16:
		var p := by + _any() * randf_range(from, to)
		var f := b.floor_at(p + Vector3.UP * 0.2)
		if f.is_empty(): continue
		var at := Vector3(p.x, f.y, p.z)
		if at.distance_to(World.cat.global_position) > 0.35 and _room(at, b): return at
	return HOME


# --- what the cat does to them ---

## It lands on somebody, or the paw goes through somebody.
func landed_on(at: Vector3, reach: float) -> int:
	var n := 0
	for b in list:
		if not b.is_there() or b.state == Bunny.SEAT or b.state == Bunny.HOP and b.seat.is_valid(): continue
		var d := b.global_position - at
		if absf(d.y) > 0.35: continue
		d.y = 0.0
		if d.length() < reach + b.radius():
			b.burst()
			n += 1
		elif d.length() < SCARE_LAND and b.state == Bunny.SIT and not b.home:
			b.hop(_away(b, d.normalized()), 0.20, 0.32)
	return n


func _away(b: Bunny, way: Vector3) -> Vector3:
	var p: Variant = b.way_to(b.global_position + way * randf_range(0.2, 0.4))
	return p if p != null else b.global_position


func batted(at: Vector3, way: Vector3) -> bool:
	for b in list:
		if not b.is_there() or b.middle().distance_to(at) > b.radius() + 0.16 or b.state == Bunny.SEAT: continue
		b.home = false
		b.fly((way + Vector3.UP * 0.9).normalized() * 2.3)
		Cloud.puff(self, b.middle(), 0.10)
		Sfx.play(&"soot_puff", at, -17.0, 2.1)
		return true
	return false


## The tongue makes one rounder, and it holds quite still for that.
func _wash(cat: Cat, dt: float) -> void:
	if cat.acts.rest != &"groom": return
	var nose := cat.global_transform * Vector3(0, 0.0, -0.32)
	var best: Bunny = null
	for b in list:
		if b.state != Bunny.SIT or b.whole < 1.0 or b.global_position.distance_to(nose) > 0.42: continue
		if best == null or b.global_position.distance_to(nose) < best.global_position.distance_to(nose): best = b
	if best == null: return
	best.wait = 0.8
	best.shut = 1.0
	best.offended = 0.0
	best.face(cat.global_position)
	var before := best.proud
	best.proud = minf(best.proud + dt / 3.0, 1.0)
	if before < 1.0 and best.proud >= 1.0:
		best.shut = 0.0
		best.start_up()
		best.hop(best.global_position, 0.14, 0.34)
		Bus.cute.emit(&"bunny", best.global_position, 0.6)
		Bus.trick.emit(&"under_barber", "Fluffed up", 15, best.global_position)


func _say_hello(cat: Cat, dt: float) -> void:
	if _answer <= 0.0: return
	_answer -= dt
	if _answer > 0.0: return
	for b in list:
		if b.state != Bunny.SIT or b.home or b.global_position.distance_to(cat.global_position) > 5.0: continue
		b.face(cat.global_position)
		b.hop(b.global_position, 0.13, 0.32)
		return


func _slipper_full(dt: float) -> void:
	if _party != 0.0:
		_party -= dt
		if _party < -12.0:
			_party = 0.0
			is_paid = false
		return
	if is_paid or in_slipper() < COUNT: return
	is_paid = true
	_party = 14.0
	Bus.trick.emit(SHEPHERD, "Good shepherd", 70, slipper.door())
	for i in COUNT:                                 # and one after the other looks out
		var b := list[i]
		b.wait = 0.5
		get_tree().create_timer(0.15 + i * 0.07, false).timeout.connect(func() -> void: if b.state == Bunny.SIT and b.home: b.hop(b.global_position, 0.17, 0.36))
