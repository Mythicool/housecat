extends Bench
## Sounds. Needs a window, because the graphics card makes the samples:
##   TAG=sound bash tools/gd.sh 300 --audio-driver Dummy --resolution 320x200 -- --auto=t_sound --mods=core,audio
##   --tape[=purr,glass]                       also records scenes as the player hears them (with echo and distance) as wav files into shots/sound, for tools/ask_gemini.sh
##   --faults  (--mods=core,gen,audio)         only: broken cache files, a voice that is told to be quiet, music while somebody speaks
##   --life  (without --mods)                  the whole game: the cat walks and runs through the house, recorded as life.wav, with the cost per picture
##   --bank=purr,alarm                         writes the first takes of these names from the bank into --dir
##   --make=cat.step:wood:3,meow.call_:ask     only renders these takes into --dir (maker : word : how many), to work on recipes
## With the Dummy driver nothing is heard in the room. Without it this test refuses to make noise.

var _tape := AudioEffectRecord.new()


func go() -> void:
	if World.arg("make") != "":
		_make(World.arg("make"))
		return
	if World.arg("bank") != "":
		for n in World.arg("bank").split(","):
			for i in mini(Sfx.bank.takes[n].size(), 2): (Sfx.bank.takes[n][i][0] as AudioStreamWAV).save_to_wav(dir.path_join("%s_%d.wav" % [n, i]))
		return
	if World.args.has("life"):
		await _life()
		return
	Ambience.on = false
	Music.on = false
	if World.args.has("faults"):
		await _faults()
		return
	look(Vector3(-3.0, 0.4, 2.4), Vector3(-3.0, 0.2, 0.0))
	_bank()
	_names()
	_asked()
	if World.arg("only") == "names": return
	await _voices()
	await _music()
	await _runs()
	await _busy_house()
	if World.args.has("tape"): await _scenes(World.arg("tape"))


# =====================================================================  numbers

func _bank() -> void:
	var b := Sfx.bank
	var n := 0
	var silent := []
	var clicks := []
	var dirty := []
	for k: StringName in b.takes:
		for t: Array in b.takes[k]:
			n += 1
			var w: AudioStreamWAV = t[0]
			var d := w.data
			var top := 0
			for i in range(0, d.size() - 1, 2 * maxi(d.size() / 1600, 1)): top = maxi(top, absi(d.decode_s16(i)))
			if top < 300 and t[1] < -60.0: silent.append(k)
			if w.loop_mode == AudioStreamWAV.LOOP_DISABLED:
				if absi(d.decode_s16(d.size() - 2)) > 200: clicks.append("%s end" % k)
			elif absi(d.decode_s16(d.size() - 2) - d.decode_s16(0)) > 9000: clicks.append("%s seam" % k)
			if is_nan(t[1]) or t[1] > 0.0 or t[1] < -45.0: dirty.append("%s %.0f" % [k, t[1]])
	print("  bank  %.2f s, %s, %d names, %d takes, %.1f MB" % [b.seconds, "from the cache" if b.from_cache else "made new", b.takes.size(), n, b.bytes / 1048576.0])
	expect(b.takes.size() == b.rows.size(), "every name has its sounds")
	expect(b.seconds < 3.0, "all sounds are made in less than 3 s")
	expect(silent.is_empty(), "no sound is silent %s" % [silent])
	expect(clicks.is_empty(), "no clicks at the ends %s" % [clicks])
	expect(dirty.is_empty(), "loudness is sane %s" % [dirty])


## Names that other modules use or may guess.
func _names() -> void:
	var bad := []
	for n: StringName in [&"glass_break", &"meow_ask", &"claw_leather", &"land_rug", &"step_marble", &"door_creak", &"cupboard_open", &"drawer_stop", &"oven_shut", &"fridge_stop", &"trash_open", &"piano_lid_shut", &"plastic_lid_open", &"drip", &"water_drop", &"box_shut", &"toilet_flush"]:
		if Sfx.find(n) == &"" or not Sfx.bank.rows.has(Sfx.find(n)): bad.append(n)
	expect(bad.is_empty(), "other words are understood %s" % [bad])


## Every name that is written in the code: Sfx.play(&"..."), Toys.sound(&"...") and so on. A name that is missing is silent, and nobody notices.
func _asked() -> void:
	var ask := RegEx.create_from_string("(?:Sfx\\.(?:play|ui|loop|loop_at)|Toys\\.(?:sound|hum))\\(\\s*&?\"([a-z_0-9]+)\"")
	var bad := {}
	var n := 0
	var dirs := ["res://src"]
	while not dirs.is_empty():
		var d: String = dirs.pop_back()
		for sub in DirAccess.get_directories_at(d): dirs.append(d.path_join(sub))
		for f in DirAccess.get_files_at(d):
			if not f.ends_with(".gd"): continue
			for m in ask.search_all(FileAccess.get_file_as_string(d.path_join(f))):
				var name_ := m.get_string(1)
				n += 1
				if name_.ends_with("_"): continue               # the first half of a name
				var got := Sfx.find(StringName(name_))
				if got == &"" or not Sfx.bank.takes.has(got): bad[name_] = f
	expect(n > 150 and bad.is_empty(), "%d places in the code ask for sounds, all of them exist %s" % [n, bad])
	for k: String in "boing_soft boing_big toaster_tick toaster_pop ding whoosh_flip slip_whistle bonk chair_whirr sled_scrape cucumber_boing zap crackle sonic_meow toast_hover heavy_step dot_blip bell_found run_tick run_bank record gong can_chime can_voice robot_rage lamp_creak rug_slide soap_zing crowd_purr".split(" "):
		if not Sfx.bank.takes.has(StringName(k)): expect(false, "the plan has a sound %s" % k)


## A run of tricks: the trio gets faster, holds its breath at a great moment, and what counts climbs in half tones.
func _runs() -> void:
	var m: Music = World.main.get_node("Music")
	Music.on = true
	Music.run = 1.0
	await secs(1.5)
	expect(Music.playing != Band.REST, "a run wakes the band")
	Music.run = 2.5
	await secs(4.0)
	expect(Music.playing == Band.SWING and m.band.tempo > 160.0, "with a factor of 2.5 it plays with %.0f beats instead of 150" % m.band.tempo)
	var t0 := Time.get_ticks_msec()
	Bus.moment.emit(0.8, Vector3.ZERO)
	expect(m._player.volume_db < -60.0, "at a great moment it is silent at once")
	while m._player.volume_db < -1.0 and Time.get_ticks_msec() - t0 < 2000: await wait(1)
	expect(absi(Time.get_ticks_msec() - t0 - 350) < 60, "and is back after %d ms" % (Time.get_ticks_msec() - t0))
	Bus.moment.emit(0.8, Vector3.ZERO)
	expect(m._player.volume_db > -1.0, "but not twice in a row")
	Music.run = 0.0
	Music.on = false
	RunSounds.row = 12
	expect(absf(RunSounds.lift() - 2.0) < 0.001, "twelve tricks are one octave")
	RunSounds.row = 40
	expect(RunSounds.lift() < 2.3, "and it stops after fourteen")
	RunSounds.row = 0
	Sfx.play(&"drum_crash", Vector3.ZERO)
	expect(Sfx._voices.any(func(p: AudioStreamPlayer3D) -> bool: return p.playing and p.bus == &"Music"), "the drums of a run are music")
	await secs(4.5)
	if Tricks.me == null: return
	var here := get_tree().root.find_children("*", "RunSounds", true, false)
	Tricks.me.records.rooms["test"] = {"points": 50, "day": 1}
	Tricks.me.run.ended.emit({"paper": true, "points": 90, "room": "test", "words": [], "items": []})
	await wait(1)
	expect(not here.is_empty() and here[0]._late.any(func(l: Array) -> bool: return l[1] == &"record"), "a broken record of a room is heard: %s" % [here[0]._late if not here.is_empty() else []])


func _voices() -> void:
	var worst := 0.0
	for one: Array in [["Hey SMOKEY, blah blah blah blah blah blah? Blah blah blah, blah FOOD!", &"happy"], ["blah blah blah blah", &"calm"], ["SMOKEY! No! Blah blah blah OFF!", &"scold"], ["aww, blah blah blah KITTY?", &"baby_talk"]]:
		var before := Voice.made
		var long := Voice.say(one[0], one[1], Vector3(-3.0, 1.5, 0.5))
		var t0 := Time.get_ticks_msec()
		while Voice.made == before and Time.get_ticks_msec() - t0 < 2000: await wait(1)
		worst = maxf(worst, Voice.cost_ms)
		print("  line  %.1f ms of processor, heard after %d ms, about %.1f s long" % [Voice.cost_ms, Time.get_ticks_msec() - t0, long])
	expect(Voice.made == 4 and worst < 15.0, "a spoken line costs less than 15 ms (%.1f)" % worst)


## The band answers within one beat, and one half beat is cheap.
func _music() -> void:
	var m: Music = World.main.get_node("Music")
	Music.on = true
	Music.tension = 0.5
	m.visit(60.0)
	await secs(3.0)
	expect(Music.playing == Band.WALK, "the bass walks while the cat trots")
	var t0 := Time.get_ticks_msec()
	Music.wild = 1.0
	while Music.playing != Band.FRANTIC and Time.get_ticks_msec() - t0 < 3000: await wait(1)
	var late := Time.get_ticks_msec() - t0 + Music.AHEAD * 1000.0
	expect(late < 60000.0 / 126.0 + 120.0, "zoomies are heard after %d ms, one beat is 476 ms" % late)
	var cost := 0.0
	for i in 60:
		await wait(1)
		cost = maxf(cost, m.cost_ms)
	print("  band  %.1f ms in the sound thread for half a beat" % cost)
	Music.on = false
	Music.wild = -1.0
	Music.tension = -1.0
	await secs(4.5)
	expect(m.band.is_silent(), "the band stops when it is asked to")


## Many things at once: loops in several rooms, steps, falling things.
func _busy_house() -> void:
	var hs := []
	for l: Array in [["fridge", Vector3(-2.2, 0.8, -4.4)], ["fire", Vector3(-6.4, 0.3, 3.0)], ["clock", Vector3(-3, 1.8, -0.9)], ["washer", Vector3(-0.8, 0.5, -4.6)], ["tv", Vector3(-4, 0.7, -0.8)], ["tap", Vector3(1.5, 1, -4.8)], ["robot", Vector3(1, 0.1, 2)], ["purr", Vector3(-3, 0.2, 1.8)], ["wind", Vector3(-6.4, 1.4, 1)], ["sizzle", Vector3(-6, 1, -4)]]: hs.append(Sfx.loop_at(l[0], l[1]))
	await secs(0.5)
	Sfx.cost_usec = 0
	Sfx.played = 0
	var f0 := Engine.get_process_frames()
	var worst := 0
	for i in 180:
		var c := Sfx.cost_usec
		if i % 6 == 0: Sfx.play(&"step_wood", Vector3(-3, 0, 1.5))
		if i % 45 < 10: Sfx.impact(&"glass", &"wood", randf_range(1.0, 4.0), Vector3(-3 + randf(), 0, 1), 0.06)
		await wait(1)
		worst = maxi(worst, Sfx.cost_usec - c)
	var ms := Sfx.cost_usec / 1000.0 / (Engine.get_process_frames() - f0)
	print("  busy  %.3f ms per frame, longest %.2f ms, %d sounds started, 10 loops" % [ms, worst / 1000.0, Sfx.played])
	expect(ms < 0.7, "playing costs less than 0.7 ms per frame (%.2f)" % ms)
	for h: int in hs: Sfx.stop(h, 0.1)
	await secs(0.6)


# =====================================================================  scenes, as the player hears them

const HERE := Vector3(-3.0, 0.0, 1.5)

func _scenes(which: String) -> void:
	if not expect(AudioServer.get_driver_name() == "Dummy", "nobody is woken up (use --audio-driver Dummy)"): return
	AudioServer.set_bus_mute(0, false)
	_tape.format = AudioStreamWAV.FORMAT_16_BITS
	AudioServer.add_bus_effect(0, _tape)
	var all := {
		"steps": [3.8, _trot], "meow": [2.4, func() -> void: Sfx.play(&"meow_ask", HERE)], "meow_demand": [2.2, func() -> void: Sfx.play(&"meow_demand", HERE)], "meow_yowl": [3.4, func() -> void: Sfx.play(&"meow_yowl", Vector3(-1, 0.2, -1.6))],
		"meow_greet": [1.4, func() -> void: Sfx.play(&"meow_greet", HERE)], "meow_chatter": [2.9, func() -> void: Sfx.play(&"meow_chatter", HERE)], "meow_hiss": [1.8, func() -> void: Sfx.play(&"meow_hiss", HERE)], "meow_growl": [3.8, func() -> void: Sfx.play(&"meow_growl", HERE)],
		"meow_protest": [1.8, func() -> void: Sfx.play(&"meow_protest", HERE)],
		"purr": [6.0, _loop.bind(&"purr", 5.4)], "bell": [1.6, _row.bind(&"bell", 6, 0.21)], "crunch": [3.4, _row.bind(&"crunch", 7, 0.42)], "lap": [3.0, _row.bind(&"lap", 10, 0.27)], "dig": [2.8, _row.bind(&"dig", 5, 0.5)], "scratch": [2.4, _row.bind(&"claw_fabric", 5, 0.4)],
		"lick": [3.4, _row.bind(&"lick", 7, 0.42)], "hairball": [4.8, func() -> void: Sfx.play(&"hairball", HERE)],
		"glass": [2.4, _fall.bind(&"break_glass")], "drink": [2.0, _fall.bind(&"break_drink")], "mug": [2.0, _fall.bind(&"break_ceramic")], "spoon": [1.8, _bounce.bind(&"metal", &"tile", 0.07)], "book": [1.4, _bounce.bind(&"paper", &"wood", 0.4)], "cup": [1.6, _bounce.bind(&"ceramic", &"wood", 0.25)],
		"paper": [1.6, _row.bind(&"tear_paper", 2, 0.75)], "crinkle": [2.0, _row.bind(&"crinkle_paper", 2, 0.8)], "keys": [1.6, _row.bind(&"keys", 2, 0.5)], "slide": [3.0, _loop.bind(&"slide_ceramic", 2.4)], "spring": [2.2, func() -> void: Sfx.play(&"spring", HERE)],
		"clock": [5.2, _loop.bind(&"clock", 5.0)], "door": [2.6, _door], "knock": [1.8, func() -> void: Sfx.play(&"knock", HERE + Vector3(1.5, 1, 0))], "drawer": [2.8, _drawer], "typing": [2.6, _typing], "switch": [1.0, func() -> void: Sfx.play(&"switch", HERE)],
		"fridge": [5.0, _loop.bind(&"fridge", 4.6)], "washer": [6.0, _loop.bind(&"washer", 5.6)], "robot": [4.0, _loop.bind(&"robot", 3.6)], "kettle": [11.4, func() -> void: Sfx.play(&"kettle", HERE)], "phone": [2.8, func() -> void: Sfx.play(&"phone", HERE)],
		"doorbell": [3.0, func() -> void: Sfx.play(&"doorbell", HERE + Vector3(2, 1.5, 0))], "alarm": [2.4, _loop.bind(&"alarm", 2.0)], "tv": [6.0, _loop.bind(&"tv", 5.6)],
		"tap": [3.4, _loop.bind(&"tap", 3.0)], "drops": [3.6, _row.bind(&"drop", 5, 0.62)], "shower": [4.0, _loop.bind(&"shower", 3.6)], "flush": [7.6, func() -> void: Sfx.play(&"flush", HERE)], "splash": [1.8, func() -> void: Sfx.play(&"splash", HERE)],
		"fire": [6.0, _loop.bind(&"fire", 5.6)], "wind": [7.0, _loop.bind(&"wind", 6.6)], "bird": [2.8, func() -> void: Sfx.play(&"bird_robin", HERE)], "crow": [2.4, func() -> void: Sfx.play(&"bird_crow", HERE)], "church": [5.0, func() -> void: Sfx.play(&"church_bell", HERE)],
		"shoes": [3.4, _walk.bind(&"foot_shoe_wood", 6, 0.52)], "treats": [1.8, func() -> void: Sfx.play(&"treats", HERE)], "kibble": [2.0, func() -> void: Sfx.play(&"kibble", HERE)], "can": [1.8, func() -> void: Sfx.play(&"can_open", HERE)], "chop": [2.0, func() -> void: Sfx.play(&"chop", HERE)],
		"talk": [5.0, _talk.bind("Hey SMOKEY, blah blah blah blah blah. Blah blah FOOD?", &"happy")], "scold": [4.0, _talk.bind("SMOKEY! No! Blah blah blah, OFF!", &"scold")], "baby": [5.0, _talk.bind("Aww, blah blah KITTY, blah blah blah?", &"baby_talk")],
		"laugh": [2.0, func() -> void: Sfx.play(&"laugh", HERE + Vector3.UP)], "snore": [5.2, func() -> void: Sfx.play(&"snore", HERE)], "yawn": [4.2, func() -> void: Sfx.play(&"yawn", HERE)], "sigh": [1.8, func() -> void: Sfx.play(&"sigh", HERE)], "sneeze": [1.6, func() -> void: Sfx.play(&"sneeze_human", HERE)], "pspsps": [2.0, func() -> void: Sfx.play(&"pspsps", HERE)],
		"music_walk": [16.0, _band.bind(0.5, 0.0, 15.0)], "music_wild": [11.0, _band.bind(0.5, 1.0, 10.0)], "music_night": [16.0, _band.bind(0.1, 0.0, 15.0)], "music_sneak": [14.0, _band.bind(0.2, 0.0, 13.0)]}
	Sfx.loop(&"hush")                            # a quiet room is never quite silent
	await secs(0.5)
	var names := all.keys() if which == "1" else Array(which.split(","))
	var table := PackedStringArray()
	for n: String in names:
		if not all.has(n): continue
		_tape.set_recording_active(true)
		all[n][1].call()
		await secs(all[n][0])
		_tape.set_recording_active(false)
		var w := _tape.get_recording()
		if w == null: continue
		w.save_to_wav(dir.path_join(n + ".wav"))
		table.append("%s %.0f/%.0f" % ([n] + _loudness(w)))
		await secs(0.35)
	print("  loudness and peak in dB, as heard at 1 m: ", ", ".join(table))


func _loop(n: StringName, long: float) -> void:
	var h := Sfx.loop_at(n, HERE + Vector3.UP * 0.2)
	await secs(long)
	Sfx.stop(h, 0.3)

func _row(n: StringName, count: int, gap: float) -> void:
	for i in count:
		Sfx.play(n, HERE + Vector3(0, 0.1, 0))
		await secs(gap * randf_range(0.88, 1.12))

func _walk(n: StringName, count: int, gap: float) -> void:
	for i in count:
		Sfx.play(n, HERE + Vector3(-1.5 + i * 0.5, 0, 0))
		await secs(gap * randf_range(0.96, 1.04))

## The cat trots over the boards, then it breaks into a gallop. The bench plays what CatSounds plays.
func _trot() -> void:
	var x := -1.6
	for i in 20:
		var run := i >= 12
		Sfx.play(&"step_wood", HERE + Vector3(x, 0, 0), (9.0 if not run else 12.0) + randf_range(-2.0, 1.0))
		if randf() < 0.5: Sfx.play(&"tick_wood", HERE + Vector3(x, 0, 0), -9.0 if not run else -5.0)
		x += 0.14
		await secs((0.165 if not run else [0.07, 0.09, 0.07, 0.22][i % 4]) * randf_range(0.93, 1.07))

func _fall(n: StringName) -> void:
	Sfx.play(n, HERE)
	for i in 7:
		await secs(randf_range(0.03, 0.12))
		Sfx.play(&"shard_ceramic" if n == &"break_ceramic" else &"shard_glass", HERE + Vector3(randf_range(-0.6, 0.6), 0, randf_range(-0.5, 0.5)), -i * 1.6)

func _bounce(a: StringName, b: StringName, size: float) -> void:
	var v := 3.6
	var t := 0.22
	for i in 6:
		Sfx.impact(a, b, v, HERE, size)
		await secs(t)
		v *= 0.45 if a != &"paper" else 0.25
		t *= 0.6

func _door() -> void:
	Sfx.play(&"door_creak", HERE + Vector3(1, 1, 0))
	await secs(1.3)
	Sfx.play(&"door_shut", HERE + Vector3(1, 1, 0))

func _drawer() -> void:
	Sfx.play(&"drawer_open", HERE + Vector3(0, 0.6, 0))
	await secs(1.2)
	Sfx.play(&"drawer_shut", HERE + Vector3(0, 0.6, 0))

func _typing() -> void:
	for i in 17:
		Sfx.play(&"key", HERE + Vector3(0, 0.7, 0))
		await secs(randf_range(0.07, 0.2))

func _talk(words: String, mood: StringName) -> void:
	Voice.say(words, mood, HERE + Vector3.UP * 1.4)

func _band(tense: float, wild: float, long: float) -> void:
	Music.on = true
	Music.tension = tense
	Music.wild = wild
	World.clock.hour = 23.0 if tense < 0.15 else 12.0
	(World.main.get_node("Music") as Music).visit(60.0)
	await secs(long)
	Music.on = false


## [loudest twentieth of a second, peak] in dB
func _loudness(w: AudioStreamWAV) -> Array:
	var d := w.data
	var step := 4 if w.stereo else 2
	var e := 0.0
	var top := 0.0
	var peak := 0
	for i in range(0, d.size() - 3, step):
		var x := d.decode_s16(i)
		peak = maxi(peak, absi(x))
		e += (float(x) * x - e) * 0.00045
		top = maxf(top, e)
	return [linear_to_db(maxf(sqrt(top) / 32768.0, 1e-5)), linear_to_db(maxf(peak / 32768.0, 1e-5))]


# =====================================================================  the whole game

func _life() -> void:
	if not expect(AudioServer.get_driver_name() == "Dummy", "nobody is woken up (use --audio-driver Dummy)"): return
	AudioServer.set_bus_mute(0, false)
	AudioServer.add_bus_effect(0, _tape)
	Music.on = false
	var bot := CatBot.new(self)
	await bot.ticks(60)
	for part: Array in [["life", [[-2.2, 1.6, false], [-3.6, 0.0, false], [-3.6, -2.6, false], [-3.6, 0.0, true], [-2.0, 1.7, true]]], ["life_music", [[-3.6, 0.0, false], [-3.6, -2.4, true], [-3.6, 0.0, true], [-2.0, 1.7, false]]]]:
		Music.on = part[0] == "life_music"
		if Music.on: (World.main.get_node("Music") as Music).visit(60.0)
		_tape.set_recording_active(true)
		Sfx.cost_usec = 0
		Sfx.played = 0
		var f0 := Engine.get_process_frames()
		for w: Array in part[1]: await bot.go(Vector3(w[0], 0, w[1]), 0.25, w[2], 9.0)
		if part[0] == "life": Sfx.play(&"break_glass", World.cat.global_position + Vector3(0.6, 0, 0.3))
		else: await press("jump", 0.1)
		await secs(3.0)
		var ms := Sfx.cost_usec / 1000.0 / (Engine.get_process_frames() - f0)
		_tape.set_recording_active(false)
		var w := _tape.get_recording()
		w.save_to_wav(dir.path_join(part[0] + ".wav"))
		var l := _loudness(w)
		print("  %s  %.0f s, loudest moment %.0f dB, peak %.0f dB, %d sounds, %.3f ms per frame" % [part[0], w.get_length(), l[0], l[1], Sfx.played, ms])
		expect(Sfx.played > 20 and l[1] < -0.3, "steps are heard and nothing is clipped")
		expect(ms < 0.5, "sound costs less than 0.5 ms per frame in the whole game (%.2f)" % ms)


# =====================================================================  for work on recipes

func _make(what: String) -> void:
	var y := Synth.new()
	if not expect(y.open(), "a device for sounds"): return
	var s := Score.new()
	var names := []
	for one in what.split(","):
		var p := one.split(":")
		var f := p[0].split(".")
		var maker: Variant = load("res://src/audio/make_%s.gd" % f[0])
		var n := int(p[2]) if p.size() > 2 else 1
		for i in n:
			s.turn = i
			s.rng.seed = hash(one) + i * 77
			maker.call(f[1], s, p[1] if p.size() > 1 else "")
			names.append("%02d_" % names.size() + ("%s_%s%s" % [f[1], p[1] if p.size() > 1 else "", "" if n == 1 else str(i)]).validate_filename().replace(" ", "_").left(28))
	var r := y.render(s)
	for i in r.size():
		Bank.wav(r[i].pcm).save_to_wav(dir.path_join(names[i] + ".wav"))
		print("  %s  n %d  loud %.1f  average %.1f" % [names[i], r[i].n, r[i].loud, r[i].average])
	y.close()


# =====================================================================  what goes wrong (T17)

func _half(file: String) -> int:
	var all := FileAccess.get_file_as_bytes(file)
	var f := FileAccess.open(file, FileAccess.WRITE)
	f.store_buffer(all.slice(0, all.size() / 8 * 4))
	f.close()
	return all.size()


func _faults() -> void:
	# the clock and the fire start while the sounds are still being made
	Sfx.ready_ = false
	var early := [Sfx.loop_at(&"clock_tick", HERE), Sfx.loop_at(&"fire", HERE), Sfx.loop_at(&"fridge", HERE)]
	Sfx.ready_ = true
	Sfx._begin_early()
	await secs(0.4)
	expect(early.all(func(h: int) -> bool: return Sfx.is_on(h) and Sfx._loops[h].player != null and Sfx._loops[h].player.playing), "every loop that was asked for too early is heard afterwards, not only the first")
	for h: int in early: Sfx.stop(h)
	await secs(0.4)
	# somebody is told to be quiet
	var robin := Node3D.new()
	World.stage.add_child(robin)
	World.human = robin
	var made := Voice.made
	Voice.say("Hey SMOKEY, blah blah blah blah blah blah, blah blah blah blah")
	while Voice.made == made: await wait(1)
	var line: int = Voice._lines.get(Voice.ROBIN, 0)
	Voice.hush()
	await secs(0.5)
	expect(line != 0 and not Sfx._loops.has(line), "hush() stops the human who speaks")
	made = Voice.made
	Voice.say("Hey SMOKEY, blah blah blah blah blah blah, blah blah blah blah")
	Voice.hush()
	await secs(0.8)
	line = Voice._lines.get(Voice.ROBIN, 0)
	expect(not Sfx._loops.has(line), "also a line that is still being made")
	# music goes on while many lines are made
	var m: Music = World.main.get_node("Music")
	Music.on = true
	Music.tension = 0.5
	m.visit(60.0)
	await secs(2.5)
	var gaps := m._out.get_skips()
	made = Voice.made
	var t0 := Time.get_ticks_msec()
	for i in 14: Voice.say("Hey SMOKEY, blah blah blah blah blah blah? Blah blah blah, blah FOOD! blah blah blah blah blah blah blah blah", &"calm", Vector3(i, 1, 0))
	while Voice.made < made + 14 and Time.get_ticks_msec() - t0 < 8000: await wait(1)
	print("  one line keeps the sound thread for %d ms" % ((Time.get_ticks_msec() - t0) / 14))
	expect(m._out.get_skips() == gaps, "14 lines at once, the music has %d gaps" % (m._out.get_skips() - gaps))
	Music.on = false
	Music.tension = -1.0
	# half a file, as after a crash or on a full disk
	var y := Synth.new()
	y.dir = "user://cache/t17/"                 # a place of its own: other programs read the real ones at the same time
	y.open()
	y._pipe("band")
	var shader: Array = y._pipes.get("band", [])
	y._pipes.erase("band")
	for f in DirAccess.get_files_at(y.dir):
		var size := _half(y.dir + f)
		y._pipe("band")
		expect(y._pipes.has("band") and (y._pipes.band[1] as RID).is_valid() and FileAccess.get_file_as_bytes(y.dir + f).size() == size, "half a sound program is made again")
		DirAccess.remove_absolute(y.dir + f)
	if shader.size() == 2: y.rd.free_rid(shader[0])          # the pipeline goes with it
	y.close()
	DirAccess.remove_absolute("user://cache/t17")
	# four writers and four readers of one file at the same time
	var torn := [0]
	var big := PackedByteArray()
	big.resize(400000)
	var jobs := []
	for w in 4:
		jobs.append(WorkerThreadPool.add_task(func() -> void:
			for i in 40: TexBaker.keep("user://cache/t17_all.program", big)))
		jobs.append(WorkerThreadPool.add_task(func() -> void:
			for i in 40:
				var got := FileAccess.get_file_as_bytes("user://cache/t17_all.program")
				if not got.is_empty() and got.size() != big.size() + 32: torn[0] += 1))
	for j: int in jobs: WorkerThreadPool.wait_for_task_completion(j)
	expect(torn[0] == 0 and TexBaker.kept("user://cache/t17_all.program") != null, "nobody reads half a file while others write it (%d times)" % torn[0])
	DirAccess.remove_absolute("user://cache/t17_all.program")
	var src := TexBaker._source(&"finish")
	TexBaker.translate_text("t17", src)
	for f in DirAccess.get_files_at(TexBaker.CACHE):
		if not f.begins_with("t17_"): continue
		var size := _half(TexBaker.CACHE + f)
		var got: Array = TexBaker.translate_text("t17", src)
		expect(got.size() == 2 and (got[1] as RID).is_valid() and FileAccess.get_file_as_bytes(TexBaker.CACHE + f).size() == size, "half a texture program is made again")
		DirAccess.remove_absolute(TexBaker.CACHE + f)
	for f in DirAccess.get_files_at(Bank.CACHE):
		if not f.begins_with("bank_") or not f.ends_with(".bin"): continue
		var all := FileAccess.get_file_as_bytes(Bank.CACHE + f)
		var cut := FileAccess.open(Bank.CACHE + "cut_test.bin", FileAccess.WRITE)
		cut.store_buffer(all.slice(0, all.size() - 200000))
		cut.close()
		var b := Bank.new()
		expect(not b._load(Bank.CACHE + "cut_test.bin") and b.takes.is_empty() and b.bytes == 0, "a bank that is too short is not used")
		DirAccess.remove_absolute(Bank.CACHE + "cut_test.bin")
	# the names of the caches change with everything that made them
	expect("synth.gd" in str(Bank.new().call("sources") if Bank.new().has_method("sources") else ""), "the key of the bank knows synth.gd and bank.gd")
	expect(not SdfMesher._place("x", "k").contains("k".md5_text().left(12)), "the key of every mesh knows the programs of the mesher")
	# workers hand their result over, they do not write into shared lists
	while not TexBaker._ready(&"brick"): await wait(1)          # the start has asked for it, too
	TexBaker._pipes.erase(&"brick")
	TexBaker.warm([&"brick"])
	while not WorkerThreadPool.is_task_completed(TexBaker._tasks[&"brick"]): await wait(1)
	expect((TexBaker._pipes[&"brick"] as Array).is_empty(), "a worker does not write into the list of the main thread")
	expect(TexBaker._ready(&"brick") and TexBaker._pipes[&"brick"].size() == 2, "the program is there when the main thread asks")
