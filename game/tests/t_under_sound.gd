extends "res://tests/t_under_ears.gd"
## Needs a renderer and audio. --audio-driver Dummy -- --auto=t_under_sound --mods=core,gen,house,props,cat,audio
## --tape saves the overlook, needles and key ring to the test output directory with the Dummy driver.

const Hall := preload("res://src/under/parts/sound.gd")
var sound: Hall
var _music := true
var _air := true
var _tape: AudioEffectRecord


func go() -> void:
	if not expect(Sfx.ready_, "GPU sound worker and audio module available"): return
	_music = Music.on
	_air = Ambience.on
	var parts := [&"sound"]
	var revisit_machines := wants(&"machines") or wants(&"quiet")
	if revisit_machines or wants(&"cost") or wants(&"storm"):
		parts.append_array([&"metronome", &"cliffs", &"vinyl", &"storm", &"dunes"])
	await there(parts)
	sound = under.part(&"sound")
	if not expect(sound != null, "sound part loaded"): return
	var until := Time.get_ticks_msec() + 40000
	while not sound.playing and Time.get_ticks_msec() < until: await wait()
	if not expect(sound.playing, "workshop finished and the hall woke up"): return
	var loop_count := sound._loops.size()
	var wires := sound._wires.duplicate()
	var fallback := sound._fallback.duplicate()
	if wants(&"make"): _make()
	if wants(&"loops"): _loops()
	if wants(&"quiet"): await _quiet()
	if wants(&"machines"): await _machines()
	if wants(&"cost"): await _cost()
	if wants(&"storm"): await _vacuum()
	game_view()
	await _leave(fallback)
	if wants(&"loops") or revisit_machines:
		await _restart(loop_count, wires, "on the second visit")
		if revisit_machines:
			_callbacks_once("on return")
			await _rapid_return()
		await _leave(fallback, revisit_machines)
	if revisit_machines:
		await _restart(loop_count, wires, "after the immediate departure")
		_callbacks_once("after the immediate departure")
		await _leave(fallback)


func _make() -> void:
	var bank := sound.shop
	var count := 0
	var bad := []
	for n: StringName in Hall.Shop.List.ROWS:
		var takes: Array = bank.takes.get(n, [])
		if takes.size() != int(Hall.Shop.List.ROWS[n][3]): bad.append(n)
		for t: Array in takes:
			count += 1
			var w: AudioStreamWAV = t[0]
			var data := w.data
			var peak := 0
			for k in range(0, data.size(), 2 * maxi(1, data.size() / 4800)): peak = maxi(peak, absi(data.decode_s16(k)))
			if peak < 120 or not is_finite(t[1]) or t[1] > 0.1 or t[1] < -70.0: bad.append(n)
		if not takes.is_empty() and n in [&"air", &"tick", &"tock", &"groove", &"key_0", &"howl", &"far_radio", &"scratch"]:
			_measure(String(n), takes[0][0])
	print("  Under sounds: %d names, %d takes, %.2f MiB, %.1f ms worker, cache=%s" % [bank.takes.size(), count, bank.bytes / 1048576.0, bank.card_ms, bank.from_cache])
	expect(bad.is_empty(), "finite, audible samples for each recipe: %s" % [bad])
	expect(bank.bytes > 0 and bank.bytes < 40 * 1024 * 1024 and bank.card_ms < 20000.0, "below 40 MiB and 20 seconds of synthesis")
	if World.args.has("cached"): expect(bank.from_cache and bank.card_ms == 0.0, "reused the stored takes")
	var a: AudioStreamWAV = bank.pick(&"groove")[0]
	var b: AudioStreamWAV = bank.pick(&"groove_back")[0]
	var seconds: float = Hall.Trio.BARS * 4 * 60.0 / Band.TEMPO[Band.WALK]
	expect(absf(a.get_length() - seconds) < 0.01 and is_equal_approx(a.get_length(), b.get_length()), "both directions are exactly twelve bars")
	var x := a.data
	var y := b.data
	var reversed := true
	for i in range(0, x.size(), 2038):
		if x.decode_s16(i) != y.decode_s16(y.size() - i - 2): reversed = false
	expect(reversed, "the reverse groove mirrors the forward one")
	expect(bank.pick(&"tick")[0] != bank.pick(&"tick")[0], "consecutive ticks choose different takes")


## Inspect the PCM directly. First differences weight the high frequencies,
## yielding the equivalent sine frequency of a short sample of the spectrum.
func _measure(label: String, w: AudioStreamWAV) -> void:
	var d := w.data
	var step := 4 if w.stereo else 2
	var sum := 0.0
	var diff := 0.0
	var peak := 0.0
	var samples := 0
	for i in range(step, d.size(), step * 13):
		var y := d.decode_s16(i) / 32768.0
		var delta := y - d.decode_s16(i - step) / 32768.0
		diff += delta * delta
		sum += y * y
		peak = maxf(peak, absf(y))
		samples += 1
	var hz := w.mix_rate / PI * asin(clampf(0.5 * sqrt(diff / maxf(1e-12, sum)), 0.0, 1.0))
	print("  %s: %.3f s, %.1f dB RMS, %.1f dB sampled peak, %.0f Hz equivalent" % [label, w.get_length(), linear_to_db(sqrt(sum / maxi(samples, 1))), linear_to_db(peak), hz])


func _loops() -> void:
	var n := sound.heard
	sound.play(&"unknown_name", Vector3.ZERO)
	expect(sound.loop(&"unknown_name") == 0 and sound.heard == n, "unknown names are silent")
	var live := sound._loops.size()
	for h in sound._loops:
		if not Sfx.is_on(h) or sound._loops.count(h) != 1: live -= 1
	expect(live >= 4 and live == sound._loops.size(), "each hall loop has a distinct live handle")


func _quiet() -> void:
	look(Under.HERE + Vector3.UP * 0.25, Hall.CLOCK)
	await wait(4)
	var peak := -100.0
	for source: Array in [[&"tick", Hall.CLOCK], [&"tock", Hall.CLOCK], [&"far_radio", Vector3(24, 24, 0)], [&"far_door", Vector3(24, 24, 0)]]:
		Sfx.space.hear(source[1])
		peak = maxf(peak, Hall.Shop.List.ROWS[source[0]][4] + Sfx.space.db)
	expect(peak < -18.0, "overlook nominal level %.1f dB at the loudest" % peak)
	expect(not Music.on and not Ambience.on, "house music and ambience are suspended")
	_begin_tape()
	await secs(2.3)
	_end_tape("overlook")
	expect(sound.trio.playing == Band.REST, "the trio rests at the overlook")


func _machines() -> void:
	var clock: Node = under.part(&"metronome")
	var vinyl: Node = under.part(&"vinyl")
	var storm: Node = under.part(&"storm")
	var scale_: Node = under.part(&"cliffs").scale_
	var organ: Node = under.part(&"dunes").organ
	var cat := World.cat
	var old := cat.global_transform
	var moving := cat.is_physics_processing()
	cat.set_physics_process(false)
	cat.global_position = Hall.CLOCK + Vector3.LEFT
	look(cat.global_position, Hall.CLOCK)
	await wait(4)
	var n := sound.heard
	clock.ticked.emit(1)
	clock.ticked.emit(-1)
	expect(not clock.own_sound and sound.heard == n + 2, "clock uses the two hall takes")
	await secs(1.4)
	expect(sound.trio.playing != Band.REST and absf(sound.trio._tempo - clock.beat() * 120.0) < 9.0, "the live trio follows the metronome")
	var handles := sound._loops.duplicate()
	var wires := sound._wires.size()
	var fallback := sound._fallback.duplicate()
	var gain := sound.trio._player.volume_db
	sound.wake()
	expect(sound._loops == handles and sound._wires.size() == wires, "a second wake keeps the same loops and callbacks")
	expect(sound._fallback == fallback, "a second wake preserves the machine settings saved for departure")
	expect(sound.trio._player.volume_db == gain, "a second wake preserves the live trio's gain")
	n = sound.heard
	scale_.landed.emit(0, 10.0, null)
	scale_.threw.emit(1, 7.0, [])
	organ.turn(1)
	expect(sound.heard >= n + 4, "pan, chain, gong and organ lip respond")
	var arm: Node = vinyl.arms[0]
	cat.global_position = arm.needle() + Vector3.UP
	look(cat.global_position, arm.needle() + Vector3.RIGHT)
	vinyl.spin(3.5)
	arm.shove(arm.needle(), Vector3.ZERO)
	await secs(1.2)
	var deck := sound.records.decks[0]
	expect(deck.playing and deck.bus == &"Music" and absf(deck.pitch_scale - vinyl.turns(0) / Hall.Trio.TURNS) < 0.06, "needle follows RPM and uses the music slider")
	_begin_tape()
	vinyl.spin(-7.0)
	await secs(1.1)
	_end_tape("needle")
	expect(deck.stream == sound.shop.pick(&"groove_back")[0], "a reversal plays the other side of the cut")
	cat.global_position = under.part(&"dunes").sun_place()
	look(cat.global_position, cat.global_position + Vector3.RIGHT)
	await secs(1.2)
	expect(not deck.playing and sound.trio._player.volume_db < -75.0, "music falls away at the sun cushion")
	expect(not storm.keys.own_sound and not storm.nozzle.own_sound, "storm fallback sounds give way")
	_begin_tape()
	for i in 40:
		storm.keys.struck.emit(i, 1.0)
		if _tape: await secs(storm.keys.STROKE)
	_end_tape("keys")
	expect(sound._peal.size() == 12 and Sfx.is_on(sound._peal.back()), "forty strikes leave a bounded tail")
	cat.global_transform = old
	cat.reset_physics_interpolation()
	cat.set_physics_process(moving)


## The loudest thing down here, although it is 20 m away. The tape is ear_storm.wav.
func _vacuum() -> void:
	_sound = sound
	var cat := World.cat
	cat.set_physics_process(false)
	var mute := AudioServer.is_bus_mute(0)
	AudioServer.set_bus_mute(0, false)
	get_viewport().disable_3d = true
	await _record([&"Master"], ["storm"], _storm)
	get_viewport().disable_3d = false
	AudioServer.set_bus_mute(0, mute)
	cat.set_physics_process(true)
	var w := AudioStreamWAV.load_from_file(dir.path_join("ear_storm.wav"))
	var data := w.data
	var step := 4 if w.stereo else 2
	var sum := 0.0
	var n := 0
	for i in range(10 * w.mix_rate * step, 20 * w.mix_rate * step, step * 7):
		var y := data.decode_s16(i) / 32768.0
		sum += y * y
		n += 1
	var loud := linear_to_db(sqrt(sum / maxi(n, 1)))
	expect(loud > -26.0 and loud < -12.0, "the vacuum howls with %.1f dB" % loud)


func _cost() -> void:
	var total := 0
	for i in 120:
		await wait()
		total += sound.cost_usec
	expect(total / 120.0 < 500.0, "sound part averages %.3f ms per frame" % (total / 120000.0))
	await perf("hall sound", 1.0)


func _restart(loop_count: int, wires: Array[Array], stage: String) -> void:
	await there()
	expect(sound.playing and sound.is_processing() and sound._peal.is_empty(), "the hall starts cleanly %s" % stage)
	_loops()
	expect(sound._loops.size() == loop_count, "one set of loops starts %s" % stage)
	var connected := sound._wires.size() == wires.size()
	for link in wires:
		if link[0].is_null() or not link[0].is_connected(link[1]): connected = false
	expect(connected, "one set of callbacks is connected %s" % stage)
	for machine: Node in sound._fallback:
		expect(not machine.own_sound, "the hall takes over sound for %s %s" % [machine.name, stage])


func _callbacks_once(stage: String) -> void:
	var clock: Node = under.part(&"metronome")
	var storm: Node = under.part(&"storm")
	var heard := sound.heard
	clock.ticked.emit(1)
	expect(sound.heard == heard + 1, "one clock tick plays once %s" % stage)
	var tails := sound._peal.size()
	storm.keys.struck.emit(1, 1.0)
	expect(sound._peal.size() == tails + 1 and Sfx.is_on(sound._peal.back()), "one key strike rings once %s" % stage)


func _rapid_visits(wires: Array[Array] = []) -> Array[int]:
	var count := sound._loops.size()
	var fallback := sound._fallback.duplicate()
	var old: Array[int] = []
	# Keep all three returns in one frame so even the first 0.16 s fade is still pending.
	for visit in range(1, 4):
		old.append_array(sound._loops)
		# A strike from the previous test can already have finished.
		for h in sound._peal:
			if Sfx._loops.has(h): old.append(h)
		wires.append_array(sound._wires)
		sound.sleep()
		sound.wake()
		var overlap := sound.playing and count > 0 and sound._loops.size() == count and sound._peal.is_empty()
		for h in old:
			if not Sfx._loops.has(h) or h in sound._loops: overlap = false
		for h in sound._loops:
			if not Sfx.is_on(h) or sound._loops.count(h) != 1: overlap = false
		expect(overlap, "rapid return %d starts distinct loops while all earlier sounds fade" % visit)
		expect(sound._fallback == fallback, "rapid return %d keeps the original machine settings" % visit)
		_callbacks_once("on rapid return %d" % visit)
	return old


func _rapid_return() -> void:
	var old := _rapid_visits()
	var fresh := sound._loops.duplicate()
	await secs(0.45)
	expect(_handles_stopped(old), "loops and key tails from every earlier visit finish fading")
	var live := sound.playing and sound._loops == fresh
	for h in fresh:
		if not Sfx.is_on(h): live = false
	expect(live, "only the final visit's loops survive the overlapping fades")
	_callbacks_once("after all fades")


func _handles_stopped(handles: Array) -> bool:
	for h: int in handles:
		if Sfx._loops.has(h): return false
	return true


func _check_departure(wires: Array[Array], fallback: Dictionary) -> void:
	expect(not sound.playing and not sound.is_processing() and sound._loops.is_empty() and sound._peal.is_empty(),
		"the hall releases its loops and stops processing on departure")
	var disconnected := sound._wires.is_empty()
	for link in wires:
		if not link[0].is_null() and link[0].is_connected(link[1]): disconnected = false
	expect(disconnected, "the hall disconnects every visit's callbacks on departure")
	for machine: Node in fallback:
		expect(machine.own_sound == fallback[machine], "leaving restores the sound setting for %s" % machine.name)


func _leave(fallback: Dictionary, rapid := false) -> void:
	expect(sound._fallback == fallback, "each visit saves the original machine sound settings")
	var wires: Array[Array] = []
	var held: Array[int] = []
	if rapid: held = _rapid_visits(wires)
	held.append_array(sound._loops)
	held.append_array(sound._peal)
	wires.append_array(sound._wires)
	if wants(&"machines") or wants(&"quiet"):
		var storm: Node = under.part(&"storm")
		expect(fallback.has(under.part(&"metronome")) and fallback.has(storm.keys) and fallback.has(storm.nozzle),
			"the clock, keys and nozzle all have saved sound settings")
	sound.play(&"far_radio", Hall.CLOCK)
	var voices := sound._voices.duplicate()
	if rapid:
		# Stop the final visit in this frame, before the scene transition can advance any fade.
		var pending := not held.is_empty()
		for h in held:
			if not Sfx._loops.has(h): pending = false
		expect(pending, "the final departure starts before any visit's fade finishes")
		sound.sleep()
		_check_departure(wires, fallback)
	await under.leave(&"test")
	await secs(0.45)
	expect(_handles_stopped(held), "all visits' loops and key tails stop within half a second")
	_check_departure(wires, fallback)
	var audible := false
	for p: AudioStreamPlayer3D in voices:
		if p.stream == voices[p] and p.playing: audible = true
	expect(not audible and not sound.playing, "no sound from the hall remains within half a second")
	expect(Music.on == _music and Ambience.on == _air, "house audio settings restored")


func _begin_tape() -> void:
	if not World.args.has("tape"): return
	if not expect(AudioServer.get_driver_name() == "Dummy", "record only to the Dummy driver"): return
	_tape = AudioEffectRecord.new()
	AudioServer.add_bus_effect(0, _tape)
	_tape.set_recording_active(true)


func _end_tape(label: String) -> void:
	if not _tape: return
	_tape.set_recording_active(false)
	var w := _tape.get_recording()
	AudioServer.remove_bus_effect(0, AudioServer.get_bus_effect_count(0) - 1)
	_tape = null
	if expect(w != null and w.get_length() > 0.4, "recorded " + label):
		_measure(label, w)
		expect(w.save_to_wav(dir.path_join(label + ".wav")) == OK, "saved " + label)
