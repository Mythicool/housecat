extends Node3D
## Four oversized keys at the control room window. Their travel is visible
## from both the chair and the cat's eye.

const ORDER := 69
const Depot := preload("res://src/depot/depot.gd")
const Steel := preload("res://src/depot/steel.gd")
const Fittings := preload("res://src/depot/desk/fittings.gd")
const COLORS := [Color("df6721"), Color("278994"), Color("ba3430"), Color("b39125")]
const RATES := [1.2, 2.4, -1.2]
const LABELS := ["BELT", "DANCE", "PRINT", "TUBE"]
const LISTEN := 6.0
const DELAY := 1.5
var keys: Array[MeshInstance3D] = []
var centre: Vector3
var pressed := 0
var dance := 0.0
var _depot: Node3D
var _speed := 0
var _beat := -1
var _key_time := 0.0
var _mic := 0.0
var _chair: MeshInstance3D
var _display: ShaderMaterial
var _talk_light: ShaderMaterial
var _recording := false
var _clock := 0.0
var _notes: Array[int] = []
var _times: Array[float] = []
var _next := 0
var _echo := -1
var _lit := 0.0


func build(depot: Node3D) -> void:
	_depot = depot
	var room: Node3D = depot.zone(&"control")
	centre = Depot.at(0, 5.3, -17.22)
	var k := Kit.new()
	var fittings := Fittings.new()
	var panel := Vector3(3.65, 0.11, 1.0)
	fittings.desk(k, panel)
	Kit.solid(room, panel, centre - Vector3.UP * 0.055, &"metal")
	for side: float in [-1, 1]:
		Kit.solid(room, Vector3(0.135, 0.69, 0.82), centre + Vector3(side * 1.64,-0.455,0), &"metal")
	for i in 4:
		var at := Vector3((i - 1.5) * 0.65, 0.0, 0.0)
		var cap := Kit.new()
		fittings.key(k, cap, at, COLORS[i], i)
		keys.append(cap.build(room, "Field%d" % i, Transform3D(Basis.IDENTITY, centre + at + Vector3.UP * 0.028)))
		Steel.sign(keys[i], LABELS[i], Kit.put(0, 0.021, -0.11, 180, -90),
				Vector2(0.398, 0.096), Color("fff3ce"), Color.TRANSPARENT, 0.56)
		await depot.breath()
	# Face the chair. A glowing strip shows what the desk heard, even when
	# the intercom is busy or the player is playing without sound.
	var panel_at := Kit.put(0, 0.127, 0.416, 180, -18)
	fittings.display(k, panel_at)
	var screen := Steel.sign(room, "", Transform3D(Basis.IDENTITY, centre) * panel_at.translated_local(Vector3.BACK * 0.033),
			Vector2(1.55, 0.174), Color("ffeab1"), Color("0f282a"), 1.1)
	_display = screen.get_active_material(0).duplicate() as ShaderMaterial
	screen.material_override = _display
	_talk_light = Steel.screen(Color("ff4734"), 0.55).duplicate() as ShaderMaterial
	_reset()
	fittings.microphone(k, _talk_light)
	await depot.breath()
	fittings.coffee(k)
	k.build(room, "Console", Transform3D(Basis.IDENTITY, centre))
	await depot.breath()
	var seat := centre + Vector3(0.13,-0.32,-1.0)
	var chair := Kit.new()
	fittings.swivel(chair)
	_chair = chair.build(room, "Swivel", Transform3D(Basis.IDENTITY, seat))
	Kit.solid(room, Vector3(0.61,0.095,0.56), seat, &"plastic")
	Bus.cat_meowed.connect(_meow)


func sleep() -> void:
	_reset()
	pressed = 0
	dance = 0
	_mic = 0
	_speed = 0
	_key_time = 0
	_depot.pulse.release(&"desk")


func _meow(_kind: StringName, p: Vector3) -> void:
	if not _depot.inside or _depot.is_travelling or _depot.pulse.is_stopped(): return
	if _mic > 0 or p.distance_to(centre + Vector3(-1.55,0.26,0)) > 0.83: return
	_reset()
	_recording = true
	_talk_light.set_shader_parameter("power", 4.0)
	Steel.write(_display, "REC 0/4 - STEP ON KEYS")
	_mic = 2.5
	_depot.kept(&"desk")["meow"] = true
	_depot.voice("MEOW", &"offended")
	for x: float in [-10, 10]:
		for z: float in [-12, 12]: Sfx.play(&"depot_meow", Depot.at(x, 7, z))
	var movers: Node = _depot.part(&"movers")
	if movers and movers.has_method(&"call_to"): movers.call_to(Depot.at(0, 0, -14), 8)
	Bus.trick.emit(&"depot_speech", "Attention please", 35, p)
	_depot.pulse.add(10.0, &"mic")


func _physics_process(dt: float) -> void:
	if not _depot or not _depot.inside or _depot.is_travelling or _depot.pulse.is_stopped(): return
	_copycat(dt)
	var cat := World.cat as Cat
	var d := cat.global_position - centre
	var mask := 0
	if absf(d.y) < 0.09 and absf(d.x) < 1.30 and absf(d.z) < 0.36:
		mask = 15 if cat.pose == &"loaf" else (1 << clampi(floori(d.x / 0.65 + 2),0,3))
	if cat.global_position.distance_to(_chair.position) < 0.39: _chair.rotate_y(dt * 0.67)
	_mic -= dt
	if _key_time > 0:
		_key_time -= dt
		if _key_time <= 0: _depot.pulse.release(&"desk")
	if mask == 15 and pressed != 15: Bus.trick.emit(&"depot_desk","Management",40,cat.global_position)
	for i in 4:
		var bit := 1 << i
		var depth := 0.002 if mask & bit or _echo == i else 0.028
		keys[i].position.y = move_toward(keys[i].position.y, centre.y + depth, dt * 0.32)
		if (mask & bit) and not (pressed & bit): _activate(i)
	pressed = mask
	if dance > 0:
		dance -= dt
		var beat := 7 - floori(dance)
		if beat != _beat and beat < 8:
			_beat = beat
			var movers: Node = _depot.part(&"movers")
			var point := Depot.at(11.2,0,-1) + Vector3.FORWARD.rotated(Vector3.UP, beat * PI / 4.0) * 3.7
			if movers and movers.has_method(&"call_to"): movers.call_to(point,1)


func _reset() -> void:
	_recording = false
	_talk_light.set_shader_parameter("power", 0.55)
	_notes.clear()
	_times.clear()
	_clock = 0.0
	_next = 0
	_echo = -1
	_lit = 0.0
	Steel.write(_display, "MEOW TO COPY")


## One pass, in the rhythm of the actual footsteps. Silence freezes the
## tape. A second meow starts a clean take. No second fuss award.
func _copycat(dt: float) -> void:
	if _lit > 0.0:
		_lit -= dt
		if _lit <= 0.0:
			_echo = -1
			if not _recording and _next == _notes.size(): _reset()
	if not _recording and _notes.is_empty(): return
	_clock += dt
	if _recording:
		if _clock >= LISTEN: _play_back()
		return
	while _next < _notes.size() and _clock >= _times[_next]:
		_echo = _notes[_next]
		_next += 1
		_lit = 0.32
		Steel.write(_display, "COPY %d/%d - %s" % [_next, _notes.size(), LABELS[_echo]])
		_activate(_echo, true)


func _play_back() -> void:
	if _notes.is_empty():
		_reset()
		return
	_recording = false
	_talk_light.set_shader_parameter("power", 0.55)
	_clock = _times[0] - DELAY
	Steel.write(_display, "COPYCAT - READY")


func _activate(i: int, echo := false) -> void:
	Sfx.play(&"robot_chime", keys[i].position, -6 if echo else -4, (0.82 + i * 0.12) * (1.12 if echo else 1.0))
	if not echo:
		_depot.pulse.add(5, &"desk")
		if _recording:
			_notes.append(i)
			_times.append(_clock)
			Steel.write(_display, "REC %d/4 - %s" % [_notes.size(), LABELS[i]])
			if _notes.size() == 4: _play_back()
	match i:
		0:
			_depot.pulse.hold(&"desk", RATES[_speed])
			_speed = (_speed + 1) % 3
			_key_time = 9.0
		1:
			dance = 8.0
			_beat = -1
		2: get_tree().call_group(&"depot_print", &"fire")
		3:
			var tube: Node = _depot.part(&"tube")
			var belts: Node = _depot.part(&"belts")
			if tube and tube.has_method(&"fire"): tube.fire(null)
			elif belts and belts.has_method(&"drop"): belts.drop(&"small",0.0)
