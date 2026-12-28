extends "res://tests/under_bench.gd"
## For ears. It needs a window for the graphics card and the Dummy driver, so on the HP:
##   JOBS=3 WIN=1 bash tools/hp.sh <<< "ears 200 --auto=t_under_ears --mods=core,gen,house,props,cat,audio --only=peaks,beat,late"
## Without the HP: FPS=60 TAG=ears bash tools/gd.sh 300 --audio-driver Dummy --resolution 960x540 -- --auto=t_under_ears .. (without FPS=60 it works too)
##   peaks                        no take touches full scale
##   beat                         a minute beside the metronome: is the trio on its beat? Also as ear_beat_music.wav and ear_beat_clock.wav
##   late                         the computer is busy and has no notes for the trio: how soon is it on the beat again? ear_late.wav
##   overlook records storm       what one hears there, ear_<name>.wav, for tools/ask_gemini.sh
## While it records nothing is drawn, and each picture waits until the driver has played as much sound. So the game and its sound go together, as they do on a real sound card,
## on a slow graphics card and with fixed steps too. The clock of the Dummy driver is 3 percent slow, and it takes 93 ms of sound at once: beside the clock of the computer a beat would seem to run away.
## Without fixed steps the game goes by the clock of the computer. So the test lets it go as much slower as the sound is, or the trio seems to be 160 to 260 ms late.

const CLOCK := Vector3(32.2, 4.6, 0.0)
const MOST := 32600                            ## of 32767
const LATE := 0.030                            ## seconds beside the beat that nobody hears

var _sound: Node3D
var _tapes: Array[AudioEffectRecord] = []
var _began := -1.0                             ## seconds of sound that were played when the tapes began
var _pictures := 0
var _seconds := 0.0                            ## of the game, since the tapes began


func go() -> void:
	if not expect(AudioServer.get_driver_name() == "Dummy" and Sfx.ready_, "sound is made, and nobody is woken up"): return
	var parts: Array[StringName] = [&"sound"]
	if wants(&"beat") or wants(&"late") or wants(&"overlook") or wants(&"records") or wants(&"storm"): parts.append(&"metronome")
	if wants(&"records") or wants(&"storm"): parts.append_array([&"vinyl", &"cliffs", &"dunes"])
	if wants(&"storm"): parts.append(&"storm")
	await there(parts)
	_sound = under.part(&"sound")
	while not _sound.playing: await wait(5)
	if wants(&"peaks"): _peaks()
	AudioServer.set_bus_mute(0, false)
	(World.cat as Cat).set_physics_process(false)
	_stand(Under.HERE)
	get_viewport().disable_3d = true
	if wants(&"beat"): await _beat()
	if wants(&"late"): await _late()
	if wants(&"overlook"): await _record([&"Master"], ["overlook"], _wait.bind(Under.HERE, 16.0))
	if wants(&"records"): await _record([&"Master"], ["records"], _records)
	if wants(&"storm"): await _record([&"Master"], ["storm"], _storm)
	get_viewport().disable_3d = false
	(World.cat as Cat).set_physics_process(true)
	await home()


## Each picture waits until it is its turn.
func _process(dt: float) -> void:
	if _began < 0.0: return
	_pictures += 1
	_seconds += dt
	var goal := _began + _pictures / 60.0
	var least := Time.get_ticks_msec() + 300
	while _played() < goal and Time.get_ticks_msec() < least: OS.delay_usec(1000)
	if not OS.get_cmdline_args().has("--fixed-fps"): Engine.time_scale = clampf(1.0 + (_played() - _began - _seconds) * 2.0, 0.8, 1.2)


## The player of the trio runs as long as the cat is here, also when it is silent.
func _played() -> float: return _sound.trio._player.get_playback_position() + AudioServer.get_time_since_last_mix()


func _stand(at: Vector3) -> void:
	World.cat.global_position = at
	look(at + Vector3(-0.6, 0.5, 0.0), at + Vector3.RIGHT * 3.0)


func _wait(at: Vector3, long: float) -> void:
	_stand(at)
	await wait(int(long * 60.0))


## All tapes begin in the same moment.
func _record(buses: Array[StringName], titles: Array[String], what: Callable) -> void:
	for b in buses:
		_tapes.append(AudioEffectRecord.new())
		_tapes.back().format = AudioStreamWAV.FORMAT_16_BITS
		AudioServer.add_bus_effect(AudioServer.get_bus_index(b), _tapes.back())
	_pictures = 0
	_seconds = 0.0
	_began = _played()
	AudioServer.lock()
	for t in _tapes: t.set_recording_active(true)
	AudioServer.unlock()
	await what.call()
	for t in _tapes: t.set_recording_active(false)
	var pace := _seconds / (_played() - _began)
	_began = -1.0
	Engine.time_scale = 1.0
	expect(absf(pace - 1.0) < 0.02, "%s was played with a pace of %.3f" % [titles[0], pace])
	for i in buses.size():
		expect(_tapes[i].get_recording().save_to_wav(dir.path_join("ear_%s.wav" % titles[i])) == OK, "recorded " + titles[i])
		var bus := AudioServer.get_bus_index(buses[i])
		AudioServer.remove_bus_effect(bus, AudioServer.get_bus_effect_count(bus) - 1)
	_tapes.clear()


func _peaks() -> void:
	var over := []
	for id: StringName in _sound.shop.takes:
		var list: Array = _sound.shop.takes[id]
		for i in list.size():
			var top := _top((list[i][0] as AudioStreamWAV).data)
			if top > MOST: over.append("%s_%d" % [id, i])
	expect(over.is_empty(), "no take touches full scale %s" % [over])


static func _top(pcm: PackedByteArray) -> int:
	var top := 0
	for i in range(0, pcm.size() - 1, 2): top = maxi(top, absi(pcm.decode_s16(i)))
	return top


## The first ten seconds are for finding each other.
func _beat() -> void:
	var heard: Array = await _beside([&"Music", &"Effects"], ["beat_music", "beat_clock"], _wait.bind(CLOCK + Vector3(-1.6, -1.4, 1.0), 72.0))
	var off: Array[float] = heard[0]
	var late: Array[int] = heard[1]
	var worst := 0.0
	for i in range(9, off.size()): if not late.any(func(t: int) -> bool: return i >= t and i < t + 5): worst = maxf(worst, absf(off[i]))
	expect(late.size() < 5, "the computer had time to make music")          # each of them takes five ticks out of the comparison
	expect(off.size() > 55 and worst < LATE, "over %d ticks the trio is at most %.0f ms beside the metronome" % [off.size(), worst * 1000.0])


## Nobody makes notes for 0.7 seconds. Then the trio stops and comes in again on the beat, instead of playing beside it for more than ten seconds.
func _late() -> void:
	var at := CLOCK + Vector3(-1.6, -1.4, 1.0)
	var heard: Array = await _beside([&"Music"], ["late"], func() -> void:
		await _wait(at, 18.0)
		Sfx.work(func(_y: Synth) -> void: OS.delay_msec(700), true)
		await _wait(at, 18.0))
	var off: Array[float] = heard[0]
	var late: Array = heard[1].filter(func(t: int) -> bool: return t > 9)
	if not expect(not late.is_empty(), "the notes came too late at the tick %s" % [late]): return
	var beside := 0
	for i in range(late[0], off.size()): if absf(off[i]) >= LATE: beside = i - late[0] + 1
	expect(beside < 6 and off.size() > late[0] + 9, "the trio has the beat again after %d ticks" % beside)


## Milliseconds between the trio and each tick, and the ticks at which its notes were not ready in time, because the computer was busy with something else.
func _beside(buses: Array[StringName], titles: Array[String], what: Callable) -> Array:
	var clock: Node = under.part(&"metronome")
	var trio: RefCounted = _sound.trio
	var off: Array[float] = []
	var late: Array[int] = []
	var gaps := [0]
	var note := func(_side: int) -> void:
		if trio.playing == Band.REST: return
		var n: int = trio._out.get_skips()
		if n > gaps[0] or absf(_played() - _began - _seconds) > 0.05: late.append(off.size())          # or a picture took so long that the game and its sound are not together, and nothing can be measured
		gaps[0] = n
		off.append(trio.off * 60.0 / trio._tempo)
	clock.connect(&"ticked", note)
	await _record(buses, titles, what)
	clock.disconnect(&"ticked", note)
	print("  trio  %.2f ticks a second, milliseconds beside each: %s, the notes came too late at %s" % [clock.call(&"beat"), off.map(func(x: float) -> int: return roundi(x * 1000.0)), late])
	if OS.get_cmdline_args().has("--fixed-fps"): return [off, late]
	# Without fixed steps a long picture makes one blow of the metronome late now and then, and it is not the trio that is beside it. So there the middle one of three ticks counts.
	var calm := off.duplicate()
	for i in range(1, off.size() - 1):
		var three := off.slice(i - 1, i + 2)
		three.sort()
		calm[i] = three[1]
	return [calm, late]


## The trio beside the metronome, then the same trio out of the groove, and a scratch.
func _records() -> void:
	var vinyl: Node = under.part(&"vinyl")
	await _wait(CLOCK + Vector3(-1.6, -1.4, 1.0), 7.0)
	var arm: Node = vinyl.get(&"arms")[0]
	vinyl.call(&"spin", 3.5)
	arm.call(&"shove", arm.call(&"needle"), Vector3.ZERO)
	await _wait(arm.call(&"needle") + Vector3(0.0, 1.0, 0.0), 8.0)
	arm.call(&"shove", arm.call(&"needle"), Vector3.ZERO)
	vinyl.call(&"spin", -5.0)
	await _wait(arm.call(&"needle") + Vector3(0.0, 1.0, 0.0), 4.0)


func _storm() -> void:
	var storm: Node = under.part(&"storm")
	_stand(Vector3(33.0, 3.4, -3.0))
	storm.call(&"begin", &"up")
	await wait(37 * 60)
	storm.call(&"over")
