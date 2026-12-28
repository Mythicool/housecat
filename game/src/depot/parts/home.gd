extends Node3D
## The bell and unboxing are part of the van ride. Once the keys are free,
## the label has one last job. Never interrupt a sleeping or busy human.
const ORDER := 80
const Depot := preload("res://src/depot/depot.gd")
const Steel := preload("res://src/depot/steel.gd")
const SOUNDS := [&"switch", &"doorbell", &"robot_chime", &"crinkle_paper", &""]
const GiftsHere := preload("res://src/depot/home/gifts.gd")
const Courier := preload("res://src/depot/home/courier.gd")
const Spill := preload("res://src/depot/home/spill.gd")
const Delivery := preload("res://src/depot/home/delivery.gd")
const GOODS := GiftsHere.GOODS
var parcels: Array[Prop] = []
var gifts := {}                     # shelf number -> physical gift, wrapped or open
var courier: Courier
var cooldown := 0.0
var rings := 0
var _depot: Node3D
var _last: StringName = &""
var _hint := 0.0
var _freeze := 0.0
var _paused := {}
var _still_shader: Shader
var _still_frame: ShaderMaterial
var _bow: Mesh
var _foam := false
var _souvenir: Node3D
var _wear_time := 0.0
var _delivery := Delivery.new()


func at_home(depot: Node3D) -> void:
	_depot = depot
	depot.arrived.connect(_arrived)
	depot.left.connect(_back)
	depot.packing.connect(_snapshot)
	depot.restored.connect(_restore)
	Bus.spells_end.connect(_end)
	var paw := World.cat.get_node_or_null(^"Paw") as CatPaw
	if paw: paw.swatted.connect(_swat)
	add_child(_delivery)
	_delivery.setup(self, depot.way_in.home_box)
	# Discovery is asynchronous. The player may have continued a life already.
	_restore()


func build(depot: Node3D) -> void:
	# The mouth searches within 21 cm of a nose 10 cm off the floor.
	var center := Depot.at(-11.63, 0.148, 18.85)
	_collection(center)
	Kit.solid(self, Vector3(1.68, 0.062, 0.38), center, &"metal")
	parcels.resize(GOODS.size())
	for i in GOODS.size():
		_fill(i)
		await depot.breath()


## Five pick faces, with identical green dispatch slips to keep the surprise.
func _collection(center: Vector3) -> void:
	var k := Kit.new()
	var enamel := Steel.paint(Color.WHITE, 0.46)
	var metal := Steel.bare()
	k.frame = Transform3D(Basis.IDENTITY, center)
	k.tint = Steel.BLUE
	k.box(Vector3(1.68, 0.062, 0.38), Vector3.ZERO, enamel, 0.008)
	k.tint = Color.WHITE
	k.box(Vector3(1.66, 0.039, 0.01), Vector3.BACK * 0.191, Steel.stripes())
	k.box(Vector3(1.65, 0.008, 0.015), Vector3(0, 0.022, -0.188), metal)
	for s: float in [-1.0, 1.0]:
		var x := 0.76 * s
		k.tint = Color("6d7376")
		k.box(Vector3(0.063, 0.124, 0.351), Vector3(x, -0.072, 0), metal)
		k.tint = Steel.DARK
		k.box(Vector3(0.12, 0.015, 0.368), Vector3(x, -0.14, 0), enamel)
		k.box(Vector3(0.142, 0.017, 0.36), Vector3(x, -0.038, 0), enamel)
		k.tint = Color.WHITE
		Steel.bolt(k, Kit.put(x, -0.078, -0.175, 0, -90), 0.024)
		k.box(Vector3(0.056, 0.037, 0.006), Vector3(x + s * 0.023, 0, -0.19), Steel.stripes())
	for i in GOODS.size():
		var x := (i - 2) * 0.305
		k.tint = Color("a3a8ac")
		k.box(Vector3(0.134, 0.038, 0.009), Vector3(x, -0.003, -0.19), metal)
		k.tint = Color("efe3c5")
		k.box(Vector3(0.12, 0.027, 0.002), Vector3(x, -0.003, -0.195), enamel, 0)
		k.tint = Color("17875c")
		k.box(Vector3(0.019, 0.027, 0.001), Vector3(x + 0.05, -0.003, -0.1965), enamel, 0)
		k.tint = Steel.DARK
		for j in 15:
			var w := 0.0016 if (i * 37 + j * j) % 7 < 4 else 0.0032
			k.box(Vector3(w, 0.016, 0.001), Vector3(x - 0.043 + j * 0.005, -0.003, -0.1965), enamel, 0)
	k.build(self, "Collection")


func _fill(i: int) -> void:
	var at := Depot.at(-11.63 + (i - 2) * 0.305, 0.182, 18.78)
	var p := GiftsHere.wrap(i, Transform3D(Basis(Vector3.UP, 0.11 * sin(i * 3.6)), at))
	Props.leave_room(p)
	p.visible = true
	RoomShadows.paint(p, 1)
	parcels[i] = p


func wake() -> void:
	for i in parcels.size():
		var p := parcels[i]
		if not is_instance_valid(p) or p.is_queued_for_deletion() or Props.INSIDE.has_point(p.home.origin):
			_fill(i)
		elif not p.carried:
			# A miss with the paw can send a surprise under a machine.
			# Restock that same box between shifts, without making a copy.
			p.global_transform = p.home
			p.linear_velocity = Vector3.ZERO
			p.angular_velocity = Vector3.ZERO
			p.sleeping = true
			p.start_again()
			p.reset_physics_interpolation()
	_hint = 0.0
	set_physics_process(true)


func sleep() -> void:
	var arm: Node = _depot.part(&"arm")
	var pool: Node = _depot.part(&"pool")
	if arm and arm.parcels.bow.visible: _bow = arm.parcels.bow.mesh
	_foam = pool != null and pool.clinging > 0
	# Register at the actual handover. A jump or quit can skip the bell scene.
	var p := (World.cat as Cat).holding as Prop
	if is_instance_valid(p) and p.has_meta(&"surprise"):
		var i: int = p.get_meta(&"surprise")
		if gifts.get(i) != p:
			_retire(i)
			gifts[i] = p
			_snapshot()
	set_physics_process(false)


func _back(how: StringName) -> void:
	if how != &"van":
		_bow = null
		_foam = false
	if is_instance_valid(courier): courier.activate()
	_ticks()


func label_home() -> StringName: return _last


func _arrived(label: StringName, thing: Prop) -> void:
	_last = label
	_depot.kept(&"home")["label"] = String(label)
	_depot.way_in.home_box.say(String(label).to_upper() if label else "AGAIN")
	if _bow or _foam: _wear()
	_delivery.arrive(label, thing)
	_changed()


# The usual life file owns both the first-open awards and the actual objects.
# A gift carried away from the house is restored at its own safe landing spot.
func _snapshot() -> void:
	if gifts.is_empty(): return
	var data: Dictionary = _depot.kept(&"home")
	var items := {}
	for i: int in gifts:
		var p := gifts[i] as Prop
		if not is_instance_valid(p): continue
		var at := _landing(i)
		if Props.INSIDE.has_point(p.home.origin): at = p.home
		if not p.carried and _safe(p.global_position): at = p.global_transform
		var pos := at.origin
		var yaw := at.basis.get_euler().y
		items[String(GOODS[i])] = {"depth": int(p.get_meta(&"depth", 0)), "at": [pos.x, pos.y, pos.z], "yaw": yaw if is_finite(yaw) else 0.0}
	data["items"] = items
	data["cooldown"] = cooldown
	data["rings"] = rings


func _changed() -> void:
	_snapshot()
	if World.sim and World.sim.alive and not World.is_test: World.sim.keep()


static func _landing(i: int) -> Transform3D:
	# Clear the bottom shelf of the console table. Start the mover farther
	# up the runner so it cannot bowl the other four gifts under the table.
	var spots := [Vector2(1.097, 3.43), Vector2(1.342, 3.43), Vector2(1.37, 2.16),
		Vector2(1.55, 3.02), Vector2(1.590, 3.43)]
	return Kit.put(spots[i].x, 0.026, spots[i].y, 8 - 4 * i)


static func _safe(pos: Vector3) -> bool:
	return pos.is_finite() and Props.INSIDE.has_point(pos) and pos.y >= -0.015 and pos.y < 3.2


static func _number(value: Variant, limit: float) -> float:
	if (value is float or value is int) and is_finite(float(value)): return clampf(float(value), 0.0, limit)
	return 0.0


static func _place(i: int, d: Dictionary) -> Transform3D:
	var v: Variant = d.get("at")
	if not v is Array or v.size() != 3: return _landing(i)
	for x: Variant in v:
		if not (x is float or x is int): return _landing(i)
	var p := Vector3(v[0], v[1], v[2])
	if not _safe(p): return _landing(i)
	var yaw: Variant = d.get("yaw")
	if not (yaw is float or yaw is int) or not is_finite(float(yaw)): yaw = 0.0
	return Transform3D(Basis(Vector3.UP, float(yaw)), p)


func _restore() -> void:
	_end(&"life")
	for i: int in gifts.keys(): _retire(i)
	var data: Dictionary = _depot.kept(&"home")
	_last = StringName(str(data.get("label", "")))
	if _depot.way_in.home_box:
		var words := String(_last).to_upper() if _last else "AGAIN"
		_depot.way_in.home_box.say(words if data.has("label") else _depot.way_in.WORDS)
	cooldown = _number(data.get("cooldown"), 60)
	rings = int(_number(data.get("rings"), 20))
	var items: Dictionary = data.items if data.get("items") is Dictionary else {}
	for i in GOODS.size():
		var key := String(GOODS[i])
		var d: Dictionary = items[key] if items.get(key) is Dictionary else {}
		# The first preview kept the unlock flag alone.
		if d.is_empty() and not data.get(key, false): continue
		var depth := int(_number(d.get("depth", 1), 5 if i == 4 else 1))
		_make(i, _place(i, d), depth, false)
	_ticks()


func _retire(i: int) -> void:
	var p: Prop = gifts.get(i)
	gifts.erase(i)
	if not is_instance_valid(p): return
	if i == 2 and is_instance_valid(courier):
		courier.stop()
		courier = null
	if World.cat.holding == p: World.cat.holding = null
	var h := World.human as Human
	if h and h.hands and h.hands.side_of(p) >= 0: h.hands.let_fall(h.hands.side_of(p))
	Props.all.erase(p)
	Props.leave_room(p)
	p.collision_layer = 0
	p.collision_mask = 0
	p.hide()
	p.queue_free()


func _make(i: int, at: Transform3D, depth: int, burst: bool) -> Prop:
	var p := GiftsHere.open(i, at, depth) if depth else GiftsHere.wrap(i, at)
	gifts[i] = p
	p.sleeping = false
	if depth:
		match i:
			0: p.get_node(^"Ready").visible = cooldown <= 0.0
			2:
				courier = Courier.new()
				p.add_child(courier)
				courier.setup(p)
			3: Spill.new().setup(p, burst)
	return p


func _swat(what: Node, _at: Vector3) -> void:
	if _depot.inside or _depot.is_travelling or World.state != &"playing": return
	var p := what as Prop
	if not is_instance_valid(p) or p.carried: return
	var i := int(p.get_meta(&"surprise", p.get_meta(&"depot_gift", -1)))
	if i < 0 or gifts.get(i) != p: return
	# The regular swat applies an impulse first. Work a button in place.
	p.linear_velocity = Vector3.ZERO
	p.angular_velocity = Vector3.ZERO
	var depth := int(p.get_meta(&"depth", 0))
	if depth == 0 or i == 4 and depth < 5:
		var key := String(GOODS[i])
		var data: Dictionary = _depot.kept(&"home")
		var at := Transform3D(Basis(Vector3.UP, p.rotation.y), p.global_position)
		_retire(i)
		p = _make(i, at, depth + 1, true)
		Sfx.play(&"tear_paper", at.origin, -2.0, 1.0 + depth * 0.105)
		if not data.get(key, false):
			data[key] = true
			Bus.trick.emit(&"depot_gift", "For me?", 30, at.origin)
	elif i == 4:
		p.shove(p.center(), (World.cat as Cat).ahead() * 0.008)
		return
	match i:
		0:
			GiftsHere.push(p)
			if cooldown > 0.0:
				Sfx.play(&"switch", p.global_position, -10.0, 0.68)
				if depth == 0: _changed()
				return
			cooldown = 60.0
			p.get_node(^"Ready").hide()
			Sfx.play(&"switch", p.global_position)
			_pause(p)
		1:
			GiftsHere.push(p)
			rings = mini(20, rings + 1)
			Sfx.play(&"doorbell", p.global_position, -3.0, 1.26)
			_delivery.ring(rings)
		2:
			if depth: courier.activate()
		3:
			if depth: p.get_node(^"Spill").scatter()
			Sfx.play(&"crinkle_bag", p.global_position)
	_changed()


func _pause(p: Prop) -> void:
	_freeze = 3.0
	for n: Node in [World.human, RobotVac.now, Television.now]:
		if not is_instance_valid(n) or n.process_mode == Node.PROCESS_MODE_DISABLED: continue
		_paused[n] = n.process_mode
		n.process_mode = Node.PROCESS_MODE_DISABLED
	if Television.now and _paused.has(Television.now): _freeze_screen(Television.now)
	Bus.trick.emit(&"depot_freeze", "Pause", 40, p.global_position)
	_ticks()


func _freeze_screen(tv: Television) -> void:
	# The birds use the shared shader clock, even while the TV node sleeps.
	# Give just this screen a local clock. Leave the rest of the house moving.
	if not _still_shader:
		_still_shader = Shader.new()
		_still_shader.code = tv._mat.shader.code.replace("global uniform float game_time;", "uniform float game_time;").replace("game_time", "stopped_clock")
	_still_frame = tv._mat.duplicate() as ShaderMaterial
	_still_frame.shader = _still_shader
	_still_frame.set_shader_parameter(&"stopped_clock", World._time)
	tv._screen.material_override = _still_frame


func _thaw() -> void:
	var tv := Television.now
	if is_instance_valid(tv) and _still_frame and tv._screen.material_override == _still_frame:
		tv._screen.material_override = tv._mat
	_still_frame = null
	for n: Node in _paused:
		if is_instance_valid(n) and n.process_mode == Node.PROCESS_MODE_DISABLED: n.process_mode = _paused[n]
	_paused.clear()
	_freeze = 0.0


func _end(why: StringName) -> void:
	if why in [&"paused", &"carried", &"sleep"]: return
	_delivery.cancel()
	_thaw()
	_take_off()


func _ticks() -> void:
	var on := cooldown > 0.0 or _wear_time > 0.0
	process_mode = Node.PROCESS_MODE_PAUSABLE if on else Node.PROCESS_MODE_INHERIT
	set_physics_process(on or _depot.inside)


func _physics_process(dt: float) -> void:
	if World.state != &"playing" or _depot.is_travelling: return
	if _depot.inside:
		var cat := World.cat as Cat
		_hint -= dt
		if is_instance_valid(cat.holding) and cat.holding.has_meta(&"surprise"):
			if _hint <= 0 and (absf(cat.speed) > 0.55 or cat.gesture == &"swat"):
				var noise: StringName = SOUNDS[cat.holding.get_meta(&"surprise")]
				if noise: Sfx.play(noise, cat.global_position, -9.0, 1.36)
				_hint = 1.3
		return
	if _freeze > 0.0:
		_freeze -= dt
		if _freeze <= 0.0: _thaw()
	if cooldown > 0.0:
		cooldown = maxf(0.0, cooldown - dt)
		if cooldown <= 0.0 and is_instance_valid(gifts.get(0)) and gifts[0].has_node(^"Ready"):
			gifts[0].get_node(^"Ready").show()
	if _wear_time > 0.0:
		_wear_time -= dt
		if _wear_time <= 0.0: _take_off()
	if cooldown <= 0.0 and _wear_time <= 0.0: _ticks()


func _wear() -> void:
	_souvenir = Node3D.new()
	World.cat.add_child(_souvenir)
	if _bow:
		var ribbon := MeshInstance3D.new()
		ribbon.mesh = _bow
		ribbon.position = Vector3(0, 0.26, -0.11)
		_souvenir.add_child(ribbon)
	if _foam:
		var peanut := MeshInstance3D.new()
		peanut.mesh = Spill.curls()
		peanut.position = Vector3(0.056, 0.235, 0.075)
		_souvenir.add_child(peanut)
	_wear_time = 45.0
	_ticks()


func _take_off() -> void:
	if is_instance_valid(_souvenir): _souvenir.queue_free()
	_wear_time = 0.0
	_bow = null
	_foam = false
