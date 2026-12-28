extends Node
## Autoload "Sfx". Every sound of the game is asked for here by name. All names are in names.gd. Nothing is recorded: recipes (make_*.gd) write numbers, the graphics card turns them into samples.
##
##   Sfx.play("glass_break", pos)                        a sound at a place. db is added to its natural loudness, so 0 is right for most things
##   var h := Sfx.loop("tap", node)                      follows the node until Sfx.stop(h). Sfx.tune(h, dB, pitch) changes it
##   Sfx.impact("ceramic", "wood", speed, pos, size)     two things hit each other: picks the sounds by material, size and speed, and protects the ears when many fall at once
##   Sfx.ui("ui_note")                                   without a place
##   Voice.say(words, mood)   Music.tension = 0.4   CatSounds.content = 0.8     see voice.gd, music.gd, cat_sounds.gd
##
## Sounds from other rooms come through the doors, duller and quieter (space.gd). In tests everything is silent, "--sound" turns it on. Unknown names are collected in user://missing_sounds.txt.

signal filled                                  ## all sounds are ready

const VOICES := 24                             ## single sounds at the same time
const LOOPS := 18
const GAP := 0.04                              ## the same sound does not start twice within this time (seconds)

var bank: Bank
var space: Space
var share := 0.0                               ## how much of the bank is ready, 0..1
var ready_ := false
var played := 0                                ## for the tests
var cost_usec := 0                             ## time spent here since the test set it to 0
var listener: AudioListener3D
var run_lift: Callable = func() -> float: return 1.0   ## RunSounds brings in the cat and tricks. Let the audio step supply it, not the autoload.

var _thread: Thread
var _wake := Semaphore.new()
var _lock := Mutex.new()
var _jobs: Array[Callable] = []                ## work for the sound thread, each gets the Synth
var _end := false
var _missing := {}
var _last_take := {}
var _last_time := {}
var _known := {}                               ## name that was asked for -> name in the bank
var _voices: Array[AudioStreamPlayer3D] = []
var _until := PackedFloat64Array()             ## when each voice is free again
var _weight := PackedFloat32Array()            ## how loud it is, the quietest one gives way
var _flat: Array[AudioStreamPlayer] = []
var _loops := {}                               ## handle -> _Loop
var _early: Array[Array] = []                  ## [handle, sound] of loops that were asked for while the sounds were still being made
var _next := 1
var _heat := 0.0                               ## loudness of the last falling things
var _now := 0.0
var _turn := 0


class _Loop:
	var player: AudioStreamPlayer3D
	var on: Node3D
	var follows := false
	var at := Vector3.ZERO
	var high := 0.0
	var base := 0.0                            ## natural loudness, turned into a gain for this stream
	var db := 0.0
	var pitch := 1.0
	var group: StringName
	var level := -80.0                         ## what the ears get
	var fade := 0.0                            ## 0..1
	var up := 4.0                              ## fade per second, negative = goes away
	var fresh := true
	var once := false                          ## a spoken line: ends by itself
	var moves := false                         ## the sound of something on its way: silent while the game is paused


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var mods := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--mods="): mods = a.trim_prefix("--mods=")
	if mods != "" and not mods.split(",").has("audio"): return
	if DisplayServer.get_name() == "headless": return
	bank = Bank.new()
	space = Space.new()
	Space.make_buses()
	Cfg.changed.connect(func(key: String) -> void:
		if key.begins_with("audio/"): Space.levels())
	_thread = Thread.new()                     # starts at once, so the sounds are made while the house is built
	if _thread.start(_work) != OK:
		_thread = null
		bank = null


func _exit_tree() -> void:
	if _thread == null: return
	_stop_work()
	_wake.post()
	_thread.wait_to_finish()
	_thread = null


# =====================================================================  the sound thread

func _work() -> void:
	var y := Synth.new()
	var available := false
	if y.open():
		# Voice brings in the speech recipes, even on a cache hit. Load them here only when sound is enabled.
		var voice: GDScript = load("res://src/audio/voice.gd")
		bank.fill(y, func(part: float) -> void: share = part)
		available = not y.failed
		if available: voice.warm(y)
	_done.call_deferred(available)
	if available:
		bank.save()
		# Each queued job posts once. Shutdown drops pending jobs, wakes the worker
		# and lets the current job finish before releasing the device on this thread.
		while not y.failed:
			_wake.wait()
			_lock.lock()
			if _end:
				_lock.unlock()
				break
			var job: Callable = _jobs.pop_front()
			_lock.unlock()
			job.call(y)
	_stop_work()
	y.close()


func _stop_work() -> void:
	_lock.lock()
	_end = true
	_jobs.clear()
	_lock.unlock()


## Gives work to the sound thread. job(y: Synth) runs there, it must not touch nodes.
## first: before everything that waits, for the music, which must not run dry.
func work(job: Callable, first := false) -> void:
	if _thread == null: return
	_lock.lock()
	if _end:
		_lock.unlock()
		return
	if first: _jobs.push_front(job)
	else: _jobs.append(job)
	_lock.unlock()
	_wake.post()


func _done(available := true) -> void:
	if not available:
		bank = null
		return
	if not is_inside_tree(): return
	for i in VOICES:
		_voices.append(_player())
		_until.append(0.0)
		_weight.append(0.0)
	for i in 4:
		var p := AudioStreamPlayer.new()
		p.bus = &"Effects"
		add_child(p)
		_flat.append(p)
	listener = AudioListener3D.new()
	listener.top_level = true
	add_child(listener)
	AudioServer.set_bus_mute(0, World.is_test and not World.args.has("sound"))
	ready_ = true
	_begin_early()
	filled.emit()


## Not one connection to "filled" for each loop: Godot takes the same function only once, whatever is bound to it, and only the first loop was ever heard.
func _begin_early() -> void:
	for e: Array in _early: _begin(e[0], e[1])
	_early.clear()


func _player() -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.top_level = true
	p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED       # space.gd works out the distance
	p.max_db = 6.0
	p.panning_strength = 1.4
	add_child(p)
	return p


# =====================================================================  single sounds

## A sound at a place. Without a place it is heard at the ears. db is added to the natural loudness of the sound.
func play(sound: StringName, pos := Vector3.ZERO, db := 0.0, pitch := 1.0) -> void:
	var t0 := Time.get_ticks_usec()
	var n := find(sound)
	if n != &"" and ready_:
		if bank.rows[n][5].get("flat", false): ui(sound, db, pitch)
		else: _start(n, pos, db, pitch)
	cost_usec += Time.get_ticks_usec() - t0


## Plays a finished stream. loud: dB at one metre, own: loudness of the stream itself. Returns the player.
func play_stream(stream: AudioStream, own: float, loud: float, pos: Vector3, pitch := 1.0, group := &"Effects", seconds := 0.0) -> AudioStreamPlayer3D:
	if not ready_: return null
	if pos == Vector3.ZERO:
		space.from = space.ears + _ahead() * 0.4
		space.db = 0.0
		space.dull = 20000.0
		space.bus = Space.KIND.get(space.room, &"mid")
	else: space.hear(pos)
	var heard := loud + space.db
	if heard < -76.0: return null
	var i := _free(heard)
	if i < 0: return null
	var p := _voices[i]
	_until[i] = _now + (seconds if seconds > 0.0 else stream.get_length()) / pitch + 0.05
	_weight[i] = heard
	p.stop()
	p.stream = stream
	p.pitch_scale = pitch
	p.bus = StringName("%s_%s" % [group, space.bus])
	_shape(p, heard - own, space.dull)
	p.global_position = space.from
	p.play()
	played += 1
	return p


## A sound without a place, for menus.
func ui(sound: StringName, db := 0.0, pitch := 1.0) -> void:
	var n := find(sound)
	if n == &"" or not ready_: return
	var take: Array = _take(n)
	_turn = (_turn + 1) % _flat.size()
	_flat[_turn].stream = take[0]
	_flat[_turn].volume_db = bank.rows[n][4] - take[1] + db
	_flat[_turn].pitch_scale = pitch * (run_lift.call() if pitch == 1.0 and bank.rows[n][5].has("climbs") else 1.0)
	_flat[_turn].play()


## Two things hit each other. a: what falls, b: what it hits (surface names, see World.surface). size: 0 tiny .. 0.3 a mug .. 1 big furniture.
func impact(a: StringName, b: StringName, speed: float, pos: Vector3, size := 0.3) -> void:
	if not ready_: return
	var t0 := Time.get_ticks_usec()
	var loud := 20.0 * log(clampf(speed, 0.02, 9.0) / 4.0) / 2.302585 + 13.0 * log(maxf(size, 0.03) / 0.3) / 2.302585
	if loud > -30.0:
		_heat += db_to_linear(loud)
		loud -= 9.0 * log(1.0 + maxf(_heat - 1.0, 0.0)) / 2.302585        # ten shards at once must not hurt
		var of := surface(a)
		var on := surface(b)
		var letter := "s" if size < 0.15 else ("m" if size < 0.55 else "l")
		var n := StringName("hit_%s_%s" % [of, letter])
		if on in ["carpet", "fabric", "skin", "plant", "paper"]:
			var soft := StringName(n + "_soft")
			if bank.rows.has(soft): n = soft
			loud -= 3.0
		var middle: float = {"s": 0.08, "m": 0.3, "l": 0.85}[letter]
		var pitch := clampf(pow(middle / maxf(size, 0.02), 0.22), 0.78, 1.28)
		var bright := lerpf(2200.0, 20000.0, clampf(speed / 2.5, 0.0, 1.0))       # a slow touch is dull
		_start(n, pos, loud, pitch, bright)
		_start(StringName("thud_" + on), pos, loud - 5.0 + 7.0 * log(maxf(size, 0.03) / 0.3) / 2.302585, 1.0, bright)
	cost_usec += Time.get_ticks_usec() - t0


## A note of an instrument of the trio: piano, vibes or bass. midi: 60 is the middle C.
func note(instrument: StringName, midi: int, pos := Vector3.ZERO, db := 0.0) -> void:
	if not ready_: return
	for off: int in [0, 1, -1, 2, -2, 3, -3]:
		var n := StringName("%s_%d" % [instrument, midi + off])
		if bank.rows.has(n):
			_start(n, pos, db, pow(2.0, -off / 12.0))
			return


func _start(n: StringName, pos: Vector3, db: float, pitch: float, bright := 20000.0) -> void:
	if not bank.takes.has(n): return
	if _now - float(_last_time.get(n, -1.0)) < GAP: return
	_last_time[n] = _now
	var row: Array = bank.rows[n]
	var take := _take(n)
	var vary: float = row[5].get("vary", 0.03)
	if pitch == 1.0 and row[5].has("climbs"): pitch *= run_lift.call()
	var p := play_stream(take[0], take[1], row[4] + db + randf_range(-0.8, 0.8) * (1.0 if vary > 0.0 else 0.0), pos, pitch * randf_range(1.0 - vary, 1.0 + vary), _group(row))
	if p and pos == Vector3.ZERO and String(n).begins_with("drum_"): p.bus = &"Music"          # the drums of a run belong to the band
	if p and bright < space.dull: _shape(p, p.volume_db, bright)


## One of the versions, never the same twice in a row.
func _take(n: StringName) -> Array:
	var list: Array = bank.takes[n]
	var i := randi() % list.size()
	if list.size() > 1 and i == int(_last_take.get(n, -1)): i = (i + 1) % list.size()
	_last_take[n] = i
	return list[i]


func _group(row: Array) -> StringName:
	match row[5].get("kind", ""):
		"voice": return &"Voice"
		"ambience": return &"Ambience"
	return &"Effects"


## The highs are taken away by the filter of the player. Its strength depends on the volume, see AudioStreamPlayer3D, so it is worked out backwards.
func _shape(p: AudioStreamPlayer3D, db: float, dull: float) -> void:
	p.volume_db = minf(db, 6.0)
	if dull > 17000.0:
		p.attenuation_filter_cutoff_hz = 20500.0
		return
	p.attenuation_filter_cutoff_hz = dull
	p.attenuation_filter_db = -26.0 / maxf(1.0 - minf(db_to_linear(p.volume_db), 1.0), 0.05)


## A voice that is free, or the quietest one if this one is louder.
func _free(heard: float) -> int:
	var weak := -1
	for i in VOICES:
		if _until[i] <= _now: return i
		if weak < 0 or _weight[i] < _weight[weak]: weak = i
	return weak if _weight[weak] < heard - 3.0 else -1


# =====================================================================  loops

## A sound that follows a node until stop(). Returns a handle.
func loop(sound: StringName, on: Node3D = null, db := 0.0, pitch := 1.0) -> int:
	return _loop(sound, on, Vector3.ZERO, db, pitch)


## The same at a fixed place.
func loop_at(sound: StringName, pos: Vector3, db := 0.0, pitch := 1.0) -> int:
	return _loop(sound, null, pos, db, pitch)


func _loop(sound: StringName, on: Node3D, pos: Vector3, db: float, pitch: float) -> int:
	var h := _next
	_next += 1
	var l := _Loop.new()
	l.on = on
	l.follows = on != null
	l.at = pos
	l.db = db
	l.pitch = pitch
	_loops[h] = l
	if ready_: _begin(h, sound)
	elif bank: _early.append([h, sound])
	return h


func _begin(h: int, sound: StringName) -> void:
	if not _loops.has(h): return
	var n := find(SoundNames.LOOP_OF.get(sound, sound))
	if n == &"" or not bank.takes.has(n):
		_loops.erase(h)
		return
	var l: _Loop = _loops[h]
	var row: Array = bank.rows[n]
	var take := _take(n)
	l.player = _player()
	l.player.stream = take[0]
	l.base = row[4] - take[1]
	l.group = _group(row)
	l.moves = sound in [&"rug_slide", &"slide_soft", &"robot", &"robot_rage", &"chair_whirr", &"unroll", &"toast_hover"]


## A finished stream that moves with a node (or stays at a Vector3) and ends by itself: a spoken line. own: loudness of the stream, loud: dB at one metre
func speak(stream: AudioStream, own: float, loud: float, on: Variant, group := &"Voice") -> int:
	if not ready_: return 0
	var l := _Loop.new()
	l.on = on if on is Node3D else null
	l.follows = l.on != null
	l.at = on if on is Vector3 else Vector3.ZERO
	l.high = 1.5 if on is CharacterBody3D else 0.0          # people speak with their head, not with their feet
	l.player = _player()
	l.player.stream = stream
	l.base = loud - own
	l.group = group
	l.up = 100.0
	l.once = true
	_loops[_next] = l
	_next += 1
	return _next - 1


## db and pitch of a running loop.
func tune(handle: int, db: float, pitch := 1.0) -> void:
	if not _loops.has(handle): return
	var l: _Loop = _loops[handle]
	l.db = db
	l.pitch = pitch


func stop(handle: int, fade := 0.2) -> void:
	if _loops.has(handle): _loops[handle].up = -1.0 / maxf(fade, 0.02)


func is_on(handle: int) -> bool:
	return _loops.has(handle) and _loops[handle].up > 0.0


# =====================================================================  every frame

func _process(dt: float) -> void:
	if not ready_: return
	var t0 := Time.get_ticks_usec()
	_now += dt
	_heat = maxf(_heat - _heat * dt * 7.0, 0.0)
	_place_ears()
	_run_loops(dt)
	cost_usec += Time.get_ticks_usec() - t0


## The ears are near the cat and look where the camera looks.
func _place_ears() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null: return
	var at := cam.global_position
	if is_instance_valid(World.cat) and cam == World.cam: at = (World.cat.global_position + Vector3.UP * 0.2).lerp(at, Space.EARS)
	listener.global_transform = Transform3D(cam.global_basis.orthonormalized(), at)
	if not listener.is_current(): listener.make_current()
	space.listen(at)


func _ahead() -> Vector3:
	return -listener.global_basis.z


func _run_loops(dt: float) -> void:
	var k := 0
	for h: int in _loops.keys():
		var l: _Loop = _loops[h]
		if l.player == null: continue
		k += 1
		if l.follows and not is_instance_valid(l.on): l.up = -4.0
		l.fade = clampf(l.fade + l.up * dt, 0.0, 1.0)
		if l.up < 0.0 and l.fade <= 0.0 or l.once and not l.fresh and not l.player.playing:
			l.player.queue_free()
			_loops.erase(h)
			continue
		if l.fresh or (k + Engine.get_process_frames()) % 5 == 0:               # the way through the house is looked up twelve times a second
			if l.follows and is_instance_valid(l.on) and l.on.is_inside_tree(): l.at = l.on.global_position + Vector3.UP * l.high
			if l.at == Vector3.ZERO:
				space.from = space.ears + _ahead() * 0.3
				space.db = 0.0
				space.dull = 20000.0
				space.bus = Space.KIND.get(space.room, &"mid")
			else: space.hear(l.at)
			l.level = space.db
			l.player.global_position = space.from
			var bus := StringName("%s_%s" % [l.group, space.bus])
			if l.player.bus != bus: l.player.bus = bus
			_shape(l.player, l.player.volume_db, space.dull)
		var want := l.base + l.db + l.level + linear_to_db(maxf(l.fade * l.fade, 0.0001))
		if l.moves and World.state == &"paused": want = -90.0
		l.player.volume_db = minf(want if l.fresh else lerpf(l.player.volume_db, want, minf(dt * 14.0, 1.0)), 6.0)
		l.player.pitch_scale = clampf(l.pitch, 0.05, 4.0)
		var first := l.fresh
		l.fresh = false
		if l.once:
			if first: l.player.play()
			continue
		var silent := want < -84.0
		if silent and l.player.playing: l.player.stop()
		elif not silent and not l.player.playing: l.player.play(randf() * l.player.stream.get_length())


# =====================================================================  names

## The name in the bank for a name that somebody asks for, or nothing.
func find(sound: StringName) -> StringName:
	if _known.has(sound): return _known[sound]
	if bank == null: return &""
	var n := _search(sound)
	_known[sound] = n
	if n == &"": _miss(sound)
	return n


func _search(sound: StringName) -> StringName:
	if bank.rows.has(sound): return sound
	if SoundNames.ALSO.has(sound): return SoundNames.ALSO[sound]
	var w := String(sound).split("_")
	if w.size() < 2: return &""
	var last := w[w.size() - 1]
	var head := "_".join(w.slice(0, -1))
	var turned := StringName(last + "_" + head)
	if bank.rows.has(turned): return turned
	if SoundNames.ALSO.has(turned): return SoundNames.ALSO[turned]
	if SoundNames.LIKE.has(last) and bank.rows.has(StringName(head + "_" + SoundNames.LIKE[last])): return StringName(head + "_" + SoundNames.LIKE[last])
	for other: String in ["wood", "soft", "open", "shut"]:               # step_marmalade is better than silence
		if bank.rows.has(StringName(head + "_" + other)) and (other in ["wood", "soft"]): return StringName(head + "_" + other)
	if last in ["open", "shut", "stop"]: return StringName("cupboard_" + last)
	return &""


## The surface in the bank that sounds most like this one.
func surface(s: StringName) -> String:
	var t := String(s)
	if t in SoundNames.SURFACES: return t
	return SoundNames.LIKE.get(t, "wood")


func _miss(n: StringName) -> void:
	if _missing.has(n): return
	_missing[n] = true
	var f := FileAccess.open("user://missing_sounds.txt", FileAccess.WRITE)
	if f: f.store_string("\n".join(_missing.keys()))
