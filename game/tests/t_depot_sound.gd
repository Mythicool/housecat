extends "res://tests/depot_bench.gd"
## Run with a renderer, --audio-driver Dummy and --mods=core,gen,house,props,cat,audio.
## Add tape to --only with no fixed frame rate for a real-time Master recording.

const Sound := preload("res://src/depot/parts/sound.gd")
const Foley := preload("res://src/depot/sound/foley.gd")
var _sound: Sound


func go() -> void:
	if not expect(Sfx.ready_, "the sound worker started"): return
	var music := Music.on
	var tension := Music.tension
	var air := Ambience.on
	var music_bus := AudioServer.get_bus_index(&"Music")
	var effects := AudioServer.get_bus_effect_count(music_bus)
	var volume := AudioServer.get_bus_volume_db(music_bus)
	await there([&"sound", &"belts", &"tube", &"movers", &"arm", &"desk", &"sort", &"labels"])
	_sound = depot.part(&"sound") as Sound
	if not expect(_sound != null, "the Depot has its sound part"): return
	var until := Time.get_ticks_msec() + 15000
	while not _sound._ready_to_play and Time.get_ticks_msec() < until: await wait()
	if not expect(_sound._ready_to_play, "the Depot takes reached the shared bank"): return
	if wants(&"names"): _names()
	if wants(&"levels"): _levels()
	if wants(&"bed"): await _machines()
	if wants(&"voice"): await _voice()
	if wants(&"silence"): await _silence()
	if World.arg("only").split(",").has("tape"):
		await home()
		await there()
		await _tape()
		await get_tree().physics_frame
	depot.voice("All PARCELS", &"offended")
	var held := _sound._bed.duplicate()
	held.append(_sound._pa)
	await home()
	await secs(0.47)
	var released := true
	for h in held:
		if Sfx._loops.has(h): released = false
	expect(released and _sound._bed.is_empty(), "no machine or PA handles left after departure")
	expect(Music.on == music and Music.tension == tension and Ambience.on == air,
			"the house gets its original music and ambience state")
	expect(not _sound._trim and AudioServer.get_bus_effect_count(music_bus) == effects
			and AudioServer.get_bus_volume_db(music_bus) == volume, "the temporary music gain leaves no changes behind")
	await there()
	expect(_sound._bed.size() == 6 and _sound._pa == 0 and _sound._reply == 0,
			"revisiting starts one fresh set of machines with no old announcements")
	await home()


func _names() -> void:
	var missing := []
	var keys := Sound.TAKES.keys() + Foley.LEVEL.keys()
	for key: StringName in keys:
		if Sfx.find(key) != key or Sfx.bank.takes.get(key, []).is_empty(): missing.append(key)
	expect(missing.is_empty(), "%d sound names, missing %s" % [keys.size(), missing])
	expect(Sfx.bank.takes[&"depot_scan"][0][0] != Sfx.bank.takes[&"robot_beep"][0][0],
			"the scanner has a distinct two-pulse readback")
	var saved := Foley._read()
	var identical := saved.size() == Foley.LEVEL.size()
	for key: StringName in Foley.LEVEL:
		if not saved.has(key) or saved[key][0] != Sfx.bank.takes[key][0][0].data: identical = false
	expect(identical, "the separate Depot cache round-trips every take, used on boot %s" % _sound._from_cache)


func _levels() -> void:
	var bad := []
	var bytes := 0
	for id: StringName in Foley.LEVEL:
		var take: Array = Sfx.bank.takes[id][0]
		var wav: AudioStreamWAV = take[0]
		var pcm := wav.data
		var peak := 0
		var power := 0.0
		for i in range(0, pcm.size(), 2):
			var sample := pcm.decode_s16(i)
			peak = maxi(peak, absi(sample))
			power += sample * sample
		bytes += pcm.size()
		var rms := linear_to_db(sqrt(2.0 * power / pcm.size()) / 32768.0)
		var loop := wav.loop_mode == AudioStreamWAV.LOOP_FORWARD
		if not is_finite(take[1]) or rms < -50.0 or peak >= 32767 or loop != (id in Foley.LOOPS):
			bad.append(id)
		print("  %s %.2f s, %.1f dB RMS, %.1f dB peak, %.1f dB target" %
				[id, wav.get_length(), rms, linear_to_db(peak / 32768.0), Foley.LEVEL[id]])
	expect(bad.is_empty(), "finite, audible PCM with headroom and correct looping, errors %s" % [bad])
	expect(bytes > 0 and bytes < 3 * 1024 * 1024, "Depot recipes occupy %.2f MiB" % (bytes / 1048576.0))
	expect(Foley.LEVEL[&"depot_hum"] < Sfx.bank.rows[&"step_wood"][4],
			"at walking pace the background is below a paw step at one metre")


func _machines() -> void:
	var first := _sound._bed.duplicate()
	_sound.wake()
	var live := first.size() == 6 and first == _sound._bed
	for h in first:
		if not Sfx.is_on(h) or first.count(h) != 1: live = false
	expect(live, "a second wake cannot double the hall, rollers, wind, hand, cart or pipe")
	var hum: Variant = Sfx._loops[first[0]]
	await secs(0.21)
	var calm: float = hum.pitch
	var gain: float = hum.db
	depot.pulse.add(28.0, &"test")
	await secs(0.57)
	expect(hum.pitch > calm * 1.18 and hum.pitch < calm * 1.32 and hum.db > gain,
			"busy line rises about a third and grows louder (%.2f to %.2f)" % [calm, hum.pitch])
	expect(Music.on and Music.tension > 0.4, "the existing trio joins the busy hall")
	Space.levels()
	expect(_sound._trim and _sound._trim.volume_db == -5.0, "the hall mix remains independent of the settings faders")
	var arm: Node = depot.part(&"arm")
	var pipe: Node = depot.part(&"tube")
	expect(Sfx._loops[_sound._servo].on == arm.hand and Sfx._loops[_sound._air].on == pipe,
			"the two moving motors follow the actual hand and carriage")
	var high := Depot.at(4.5, 7.5, -8)
	look(high + Vector3.UP, Depot.MIDDLE)
	eye.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	await secs(0.17)
	expect(_sound._roller.global_position.distance_to(high) < 1.0, "the top conveyor sounds from the top")
	game_view()


func _voice() -> void:
	var streams := []
	for mood: StringName in [&"calm", &"annoyed", &"offended"]:
		depot._voice.sleep()
		depot.voice("Item CAT", mood)
		if not expect(Sfx.is_on(_sound._pa), "the %s announcement plays" % mood): return
		var pa: Variant = Sfx._loops[_sound._pa]
		expect(pa.group == &"Voice" and pa.at.y == 7.0 and Depot.is_in(pa.at),
				"the PA sounds overhead and follows the Voice slider")
		if not pa.player.stream in streams: streams.append(pa.player.stream)
	expect(streams.size() == 3, "each mood has a separate call and inflection")
	var last := _sound._pa
	var desk: Node = depot.part(&"desk")
	var cat := World.cat as Cat
	cat.teleport(desk.centre + Vector3(-1.55, 0.04, 0), 0.0)
	cat.meow(&"greet")
	var intercom := _sound._pa
	expect(not Sfx.is_on(last) and intercom != last and _sound._reply > 0.0,
			"the microphone interrupts the previous line and leaves the third tone open")
	var name_ := &"meow_greet"
	var take: Array = Sfx.bank.takes[name_][int(Sfx._last_take.get(name_, 0))]
	await secs(0.46)
	if expect(_sound._pa != intercom and Sfx.is_on(_sound._pa), "the hall answers the microphone"):
		expect(Sfx._loops[_sound._pa].player.stream == take[0], "the answer repeats this exact meow")
	await put_cat(Depot.HERE)


func _silence() -> void:
	depot.voice("MEOW", &"offended")
	var before := _sound._pa
	depot.part(&"belts").button.press()
	expect(depot.pulse.is_stopped() and not Music.on and not Sfx.is_on(before) and _sound._reply == 0.0,
			"the red button interrupts the trio and a pending PA reply immediately")
	await secs(0.55)
	var quiet := true
	for h in _sound._bed:
		if Sfx._loops[h].player.playing: quiet = false
	expect(quiet, "no machine streams run under STOP")
	depot.voice("Item CAT", &"offended")
	expect(_sound._pa == 0, "announcements during STOP do not queue for later")
	await secs(3.97)
	expect(not depot.pulse.is_stopped() and Sfx._loops[_sound._bed[0]].player.playing and _sound._pa == 0,
			"the line winds back up cleanly with no stale announcement")


func _tape() -> void:
	if not expect(AudioServer.get_driver_name() == "Dummy", "the listening test has no physical output"): return
	var muted := AudioServer.is_bus_mute(0)
	var tape := AudioEffectRecord.new()
	tape.format = AudioStreamWAV.FORMAT_16_BITS
	var slot := AudioServer.get_bus_effect_count(0)
	AudioServer.add_bus_effect(0, tape)
	AudioServer.set_bus_mute(0, false)
	tape.set_recording_active(true)
	await _walk()
	tape.set_recording_active(false)
	AudioServer.set_bus_mute(0, muted)
	var wav := tape.get_recording()
	AudioServer.remove_bus_effect(0, slot)
	if not expect(wav != null and wav.get_length() > 30.0, "recorded the live mix in real time"): return
	expect(wav.save_to_wav(dir.path_join("depot.wav")) == OK, "saved depot.wav")
	var peak := 0
	var pcm := wav.data
	for i in range(0, pcm.size(), 2): peak = maxi(peak, absi(pcm.decode_s16(i)))
	expect(peak > 130 and peak < 32767, "Master peak %.2f dBFS" % linear_to_db(peak / 32768.0))


func _walk() -> void:
	var gate := Depot.at(0, 2.3, 13)
	var button: Node3D = depot.part(&"belts").button
	look(gate + Vector3.BACK, Depot.MIDDLE)
	eye.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	await secs(2.5)
	Sfx.play(&"depot_scan", gate)
	await secs(0.8)
	depot.part(&"labels").printers[0].fire()
	await secs(0.8)
	depot.voice("One EXPRESS")
	await secs(3.1)
	depot.pulse.add(28, &"test")
	await _pan(Depot.at(3.8, 2.4, 10), 2.3)
	depot.voice("Wait HERE", &"annoyed")
	await secs(2.7)
	var desk: Node = depot.part(&"desk")
	var cat := World.cat as Cat
	cat.teleport(desk.centre + Vector3(-1.55, 0.04, 0), 0.0)
	game_view()
	await secs(0.3)
	cat.meow()
	await secs(2.1)
	await put_cat(Depot.HERE)
	look(button.global_position + Vector3(0, 0.6, 1.4), Depot.MIDDLE)
	await secs(0.5)
	button.press()
	await secs(5.4)
	await _pan(Depot.at(10.1, 1.1, -12.5), 2.7)
	Sfx.play(&"depot_stamp", depot.part(&"arm").hand.global_position)
	await secs(1.7)
	await _pan(Depot.at(8.5, 0.44, -2.5), 2.4)
	Sfx.play(&"depot_mover_purr", Sfx.space.ears - Vector3.RIGHT)
	await secs(1.5)
	depot.pulse.add(38.0, &"test")
	await _pan(Depot.at(2.4, 1.8, 11), 2.4)
	depot.part(&"tube").fire(null)
	await secs(1.6)
	await _pan(Depot.at(0, 0.44, 6), 1.3)
	depot.pulse.add(100, &"test")
	await secs(6.9)
	expect(_sound._trim and _sound._trim.volume_db == -2.0, "the trio comes forward for the sort")
	game_view()


func _pan(to: Vector3, seconds: float) -> void:
	var at := eye.global_position
	var start := Time.get_ticks_msec()
	var elapsed := 0.0
	while elapsed < seconds:
		await get_tree().physics_frame
		look(at.lerp(to, smoothstep(0.0, seconds, elapsed)), Depot.MIDDLE)
		elapsed = (Time.get_ticks_msec() - start) * 0.001
