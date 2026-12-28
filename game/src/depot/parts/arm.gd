extends Node3D
## Station 04. The same two links place a box, change their mind and give
## a passenger a ride. No animation owns the cat after the jump key.
const ORDER := 40
const Depot := preload("res://src/depot/depot.gd")
const Iron := preload("res://src/depot/arm/iron.gd")
const Parcels := preload("res://src/depot/arm/parcels.gd")
const Paper := preload("res://src/depot/arm/paper.gd")
const Wear := preload("res://src/depot/wear.gd")
const Carton := preload("res://src/depot/carton.gd")
const REST := Vector3(-1.55, 1.88, 1.54)
const OFFER := Vector3(-1.58, 1.027, 2.06)
const REACH := 3.20
const BLOCKED := [&"cat", &"fragile", &"dangerous"]
const STRIKE := Vector3(-1.52, 1.0, 1.94)
var patience := 4
var love := 0
var hand: StaticBody3D
var mood: StringName = &"work"
var iron := Iron.new()
var parcels := Parcels.new()
var paper := Paper.new()
var _hall: Node3D
var _cat: Cat
var _paw: CatPaw
var _labels: Node
var _gift: Node3D
var _cover: Node3D
var _clock := 0.0
var _for := 0.0
var _cycle := 0.0
var _order: StringName = &""
var _at := REST
var _velocity := Vector3.ZERO
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _watch: Variant
var _watch_left := 0.0
var _seat := 0.0
var _last_pose: StringName = &""
var _swatted := false
var _stamped := false
var _lifted := false
var _cool := 0.0
var _recover := 0.0
var _wave := -1.0
var _pleased := false


func build(depot: Node3D) -> void:
	_hall = depot
	_cat = World.cat
	_paw = _cat.get_node(^"Paw")
	_labels = depot.part(&"labels")
	position = Depot.at(11, 0, -14.5)
	iron.station(self)
	await depot.breath()
	iron.boom = iron.beam(self, true)
	await depot.breath()
	iron.link = iron.beam(self, false)
	await depot.breath()
	iron.gripper(self, self)
	hand = iron.hand
	iron.solve(REST, Vector3(-2, 1, 2), 0.0, 1.0)
	await depot.breath()
	parcels.build(self, depot, hand)
	paper.build(self)
	_gift = Carton.open(self, Transform3D(Basis.IDENTITY, OFFER), Vector3(0.61, 0.214, 0.43), {"hole": true, "seed": 44})
	_gift.flaps(1.0)
	_gift.visible = false
	_gift.body.collision_layer = 0
	_cover = Carton.open(self, Kit.HERE, Wear.COVER, {"hole": true, "seed": 7, "tape": false, "label": &"white"})
	_cover.body.collision_layer = 0
	_cover.visible = false
	add_to_group(&"depot_look")
	add_to_group(&"depot_tidy")


func wake() -> void:
	if not _paw.swatted.is_connected(_swat): _paw.swatted.connect(_swat)
	_at = REST
	_velocity = Vector3.ZERO
	_order = &""
	patience = 4
	love = 0
	_watch_left = 0.0
	_cool = 0.0
	_recover = 0.0
	_wave = -1.0
	_pleased = false
	paper.sheet.visible = false
	_seat = 0.0
	_last_pose = &""
	_swatted = false
	_begin(&"work", 0.0)
	iron.solve(_at, Parcels.START, 0.0, 1.0)
	hand.reset_physics_interpolation()


func sleep() -> void:
	if _paw.swatted.is_connected(_swat): _paw.swatted.disconnect(_swat)
	Wear.off(false)
	_wave = -1.0
	_order = &""
	paper.sheet.visible = false
	_begin(&"work", 0.0)
	parcels.reset()
	_watch = null


func tidy(_seconds: float) -> void:
	parcels.clear_stack()
	patience = 4


func is_busy() -> bool:
	return mood != &"work" or _order in BLOCKED or is_instance_valid(parcels.held) or is_instance_valid(parcels.pending)


func give(p: Prop) -> bool:
	if not _hall.inside or is_busy(): return false
	if not parcels.accept(p): return false
	_cycle = 0.0
	return true


func stare(what: Variant, seconds: float) -> void:
	_watch = what
	_watch_left = seconds


func lay_over(cat: Cat) -> void:
	if cat != _cat or not _hall.inside or _hall.is_travelling: return
	if _available():
		_begin(&"cover", 1.68)
	elif love >= 2 and is_instance_valid(cat.floor_body) and cat.floor_body.has_meta(&"warm"):
		_begin(&"tuck", 1.34)
		paper.begin(hand)


func _available() -> bool:
	return _hall.inside and not _hall.is_travelling and _cat.mode == Cat.Mode.GROUND and not _cat.locked and _reachable(to_local(_cat.global_position))


func _reachable(p: Vector3) -> bool:
	return Vector2(p.x, p.z).length() <= REACH and p.y < 2.6


func _aboard() -> bool:
	return _cat.mode == Cat.Mode.RIDE and _cat.stunt.on == iron.socket


func _begin(next: StringName, seconds: float) -> void:
	var replacing_hood := mood == &"peek"
	if _aboard(): _cat.get_off()
	parcels.drop()
	_cover.visible = false
	_gift.visible = next == &"offer"
	_gift.rotation.x = 0.0
	_gift.body.collision_layer = World.L_FURNITURE if _gift.visible else 0
	iron.hood.visible = next == &"sulk"
	mood = next
	_clock = 0.0
	_cycle = 0.0
	_for = seconds
	_stamped = false
	_lifted = false
	_from = to_local(_cat.global_position)
	# A set-down goes onto clear floor to the east of the table.
	_to = Vector3(0.86, 0.035, clampf(_from.z, 0.84, 2.31))
	if next == &"sulk" and not replacing_hood:
		Bus.trick.emit(&"depot_sulk", "It will not look at you", 40, hand.global_position)
	if next == &"ride":
		Bus.trick.emit(&"depot_love", "It loves you", 60, hand.global_position)


func annoy() -> void:
	if not _available(): return
	_pleased = false
	_recover = 0.0
	_hall.pulse.add(3.0, &"arm")
	if mood == &"sulk":
		_begin(&"peek", 1.1)
		return
	patience = maxi(0, patience - 1)
	match patience:
		3: _begin(&"startled", 0.65)
		2: _begin(&"move", 1.96)
		1: lay_over(_cat)
		0: _begin(&"sulk", 20.0)


func fond() -> void:
	if not _available(): return
	_pleased = true
	love = mini(4, love + 1)
	patience = mini(4, patience + 1)
	match love:
		1: _begin(&"startled", 1.12)
		2: _begin(&"admire", 2.2)
		3: _begin(&"offer", 16.0)
		4: _begin(&"ride", 60.0)


## At floor height the cups are far overhead. The orange pedestal takes
## the same tickets, but only on an actual paw hit. A miss labels the cat.
func _swat(what: Node, _at_paw: Vector3) -> void:
	if what != iron.pedestal or not _available() or not _labels: return
	var kind: StringName = _labels.held()
	if kind == &"" or kind == &"return": return
	if _labels.stick(hand, kind, true):
		_labels.hold(&"")
		stare(_cat, 0.6)


func _notice(p: Vector3, dt: float) -> void:
	_cool = maxf(0.0, _cool - dt)
	var paw := _cat.gesture == &"swat" or Input.is_action_just_pressed(&"paw")
	if _available() and _cool <= 0.0 and not _hall.pulse.is_stopped():
		var table := p.x > -3.2 and p.x < -0.32 and absf(p.z - 2.0) < 0.79 and p.y > 0.96
		var near := p.distance_to(hand.position) < 1.15 or Vector2(p.x, p.z).length() < 0.99
		if paw and not _swatted and (near or table) and (not _labels or _labels.held() == &""):
			annoy()
			_cool = 0.48
		elif _cat.pose in [&"rub", &"groom"] and _last_pose != _cat.pose and (near or table):
			fond()
			_cool = 0.6
		elif _cat.pose in [&"sit", &"loaf", &"curl"] and table and not Wear.now:
			_seat += dt
			if _seat >= 0.66:
				_seat = 0.0
				_cool = 2.2
				if mood == &"offer" and p.distance_to(OFFER) < 0.42: fond()
				elif mood == &"work": lay_over(_cat)
		else: _seat = 0.0
		if mood == &"work" and _hall.tags.of(_cat) == &"fragile":
			_begin(&"gentle", 2.4)
	else: _seat = 0.0
	_swatted = paw
	_last_pose = _cat.pose


func _physics_process(dt: float) -> void:
	if not _hall or not _hall.inside or _hall.is_travelling or World.state != &"playing": return
	var p := to_local(_cat.global_position)
	_notice(p, dt)
	var speed := absf(_hall.pulse.speed) / 0.8
	var kind: StringName = _hall.tags.of(hand)
	if _order != kind:
		_order = kind
		if kind == &"heavy": _begin(&"slam", 1.08)
		elif kind in BLOCKED: _begin(&"work", 0.0)
	var elapsed := dt * speed
	# Throughput follows the belts. A passenger gets a minute on the arm
	# even during the great sort, and a sulk lasts twenty seconds.
	var active := dt if speed > 0.001 else 0.0
	if _wave >= 0.0 and not _hall.pulse.is_stopped(): _ripple(active)
	if patience < 4 and mood not in [&"sulk", &"peek"]:
		_recover += active
		if _recover >= 30.0:
			patience += 1
			_recover = 0.0
	_clock += elapsed if mood == &"work" else active
	if mood != &"work" and _clock >= _for:
		if mood == &"peek": _begin(&"sulk", 20.0)
		else:
			if mood == &"sulk": patience = 4
			_begin(&"work", 0.0)
	var target := _goal(p, elapsed)
	_look(p, target, dt, speed, elapsed)
	parcels.follow(hand)
	paper.tick(active, _cat, hand)
	if _cover.visible:
		_cover.position = hand.position - Vector3.UP * Wear.COVER.y
		_cover.rotation.y = _cat.yaw + PI * 0.5
	if _aboard():
		iron.socket.position = hand.position - Vector3.UP * 0.33
		iron.socket.rotation.y = _cat.yaw
	if parcels.bow.visible: parcels.bow.position = p + Vector3.UP * 0.31


func _look(p: Vector3, target: Vector3, dt: float, speed: float, elapsed: float) -> void:
	var face := p + Vector3.UP * 0.21
	var roll := sin(_clock * 2.0) * 0.047
	var color := Color("70dfad")
	var nod := 0.0
	if mood == &"work" and love < 2 and p.length() > 3.75: face = Parcels.START
	if parcels.relay.visible:
		face = to_local(parcels.relay.focus())
		color = Color("ff3821") if fmod(_clock, 0.32) < 0.22 else Color("ffb130")
	if mood == &"sulk":
		face = Vector3(3, 1.0, -4)
		roll = -0.31
	elif mood in [&"startled", &"offer", &"peek"]: roll = 0.43 if _pleased or mood == &"offer" else -0.45
	elif mood == &"admire" or love >= 2: roll = 0.13 + 0.18 * sin(_clock * 4.0)
	if mood in [&"sulk", &"peek", &"move", &"slam"] or mood == &"startled" and not _pleased:
		color = Color("ff6528")
	elif mood in [&"admire", &"offer", &"ride", &"gentle", &"tuck"] or mood == &"startled" and _pleased:
		color = Color("ff91ba")
		if _clock <= 0.90: nod = 0.32 * sin(_clock * TAU / 0.45)
	if _watch_left > 0.0:
		_watch_left -= dt
		if _watch is Vector3: face = to_local(_watch)
		elif is_instance_valid(_watch): face = to_local(_watch.global_position) + Vector3.UP * 0.21
	if speed > 0.001:
		# Substeps keep the spring stable even with the EXPRESS sticker at full fuss.
		var h := minf(elapsed, 0.085)
		if _order == &"express" and mood == &"work": h *= 2.35
		var steps := maxi(1, ceili(h * 70.0))
		h /= steps
		for i in steps:
			_velocity += ((target - _at) * 256.0 - _velocity * 24.0) * h
			_at += _velocity * h
	iron.solve(_at, face, roll, dt, nod, 1.6 if mood == &"sulk" else 5.3)
	iron.signal_light(color, speed > 0.01 and (mood != &"sulk" or fmod(_clock, 1.6) < 0.1))


func _goal(p: Vector3, dt: float) -> Vector3:
	var t := _clock
	if mood in [&"sulk", &"ride", &"offer", &"admire"]: parcels.backlog(dt)
	match mood:
		&"startled", &"peek": return REST + Vector3.UP * 0.4
		&"sulk": return Vector3(0.71, 1.35, -1.13)
		&"tuck":
			var throw_to := Vector3(-2.72, 1.89, -0.92)
			return REST.lerp(throw_to, smoothstep(0.0, 0.43, t))
		&"admire": return p + Vector3(0.24, 0.64 + 0.06 * sin(t * 10.0), 0.1)
		&"offer":
			_gift.rotation.x = -0.10 * sin(PI * minf(1.0, t * 1.3))
			return OFFER + Vector3(0, 0.45, -0.48)
		&"move", &"ride", &"gentle": return _carry(p)
		&"cover":
			if not _stamped:
				_cover.visible = true
				if t > 0.84:
					_cover.visible = false
					if _available() and p.distance_to(_from) < 0.58:
						Wear.put()
						Bus.trick.emit(&"depot_packed", "Handled", 15, _cat.global_position)
						Sfx.play(&"depot_stamp", hand.global_position)
					_stamped = true
				return _from + Vector3.UP * lerpf(1.17, 0.42, smoothstep(0.18,0.69,t))
			return _from + Vector3.UP * (0.411 + 0.15 * absf(sin((t - 0.84) * TAU / 0.84)))
		&"slam":
			if t > 0.46 and not _stamped:
				_stamped = true
				_shock()
			return STRIKE + Vector3.UP * (0.023 + 0.95 * (1.0 - smoothstep(0.22,0.37,t)))
	if _order == &"cat": return Vector3(-0.52, 0.76 + 0.022 * sin(t * 13), 0.75)
	if _order == &"fragile": return Vector3(-1.54, 1.30 + 0.33 * absf(sin(t * 3.2)), 2.04)
	if _order == &"dangerous": return Vector3(-2.26, 1.24, 1.73 + 0.51 * sin(t * 5.1))
	if _hall.tags.of(_cat) == &"dangerous" and p.length() < 4.0: return Vector3(1.38, 2.13, -1.57)
	if _hall.tags.of(_cat) == &"cat" and _available() and _cool <= 0.0:
		_begin(&"offer", 12.0)
		_cool = 14.0
		return REST
	if is_instance_valid(parcels.pending) and _hall.tags.of(parcels.pending) == &"cat":
		return Parcels.START + Vector3.UP * (0.32 + 0.07 * sin(t * 4.0)) + Vector3.RIGHT * (0.12 * sin(t * 4.0))
	var rules: Dictionary = _hall.tags.orders(hand)
	var pace := float(rules.get("pace", 1.0)) * (1.5 if _order == &"express" else 1.0)
	_cycle = fmod(_cycle + dt * pace, 4.0)
	# Keep one carton poised in the jaws while the receiving bay clears.
	if _cycle >= 3.2 and _order == &"express" and is_instance_valid(parcels.held) and parcels.relay.winding_up():
		_cycle = 3.2
	return parcels.pack(_cycle, hand, _order == &"express", love >= 2 and p.length() < 4.0)


func _carry(p: Vector3) -> Vector3:
	var t := _clock
	if not _lifted:
		if t > 0.60:
			if not _available() or p.distance_to(_from) > 0.58:
				_begin(&"work", 0.0)
				return REST
			iron.socket.position = p
			iron.socket.rotation.y = _cat.yaw
			_lifted = _cat.ride(iron.socket, Kit.HERE, &"loaf")
			if _lifted and mood == &"ride": Bus.trick.emit(&"depot_hand", "Queen of the crane", 50, _cat.global_position)
		return _from + Vector3.UP * 0.35
	if not _aboard():
		# Jumping out of the wrapping ends the job too. Keeping FRAGILE
		# here would make the cups seize the cat again as soon as it lands.
		if mood == &"gentle" and _hall.tags.has(_cat, &"fragile"):
			_hall.tags.off(_cat, &"off", &"fragile")
			Sfx.play(&"depot_lid_burst", _cat.global_position)
		_begin(&"work", 0.0)
		return REST
	if mood == &"ride":
		var dir := _cat.view_dir()
		return Vector3(dir.x * 2.44, clampf(2.16 + dir.y * 1.62, 1.72, 3.33), dir.z * 2.44)
	var a := smoothstep(0.62, 1.77, t)
	if mood == &"gentle":
		if a > 0.96:
			parcels.bow.visible = true
			_hall.tags.off(_cat, &"done", &"fragile")
			_for = minf(_for, t + 0.42)
		return _from + Vector3.UP * (0.35 + sin(PI * a) * 0.35)
	return _from.lerp(_to, a) + Vector3.UP * (0.35 + 1.04 * sin(PI * a))


func _shock() -> void:
	var where := to_global(STRIKE)
	for thing: Variant in Props.all:
		if not is_instance_valid(thing) or thing.carried or thing.global_position.distance_squared_to(where) > 4.0: continue
		thing.shove(thing.center(), Vector3.UP * thing.mass * 3.1)
	if _available() and _cat.global_position.distance_to(where) < 2.0: _cat.launch(Vector3.UP * 3.6, &"depot_arm")
	_hall.pulse.add(6.0, &"arm")
	Sfx.play(&"depot_stamp", where)
	_wave = 0.0


## The clap travels down the row of printers, then into the carton wall.
## Each machine still decides whether it can answer. STOP holds the wave.
func _ripple(dt: float) -> void:
	var reached := _wave + dt * 22.0
	var where := to_global(STRIKE)
	for printer: Node3D in get_tree().get_nodes_in_group(&"depot_print"):
		var distance := where.distance_to(printer.global_position)
		if distance >= _wave and distance < reached: printer.fire()
	var city: Node = _hall.part(&"city")
	if city:
		var distance := where.distance_to(city.stacks[city.ROW].base)
		if distance >= _wave and distance < reached: city.knock(city.ROW, false)
	_wave = reached if reached < 48.0 else -1.0
