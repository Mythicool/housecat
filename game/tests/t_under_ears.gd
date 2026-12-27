extends "res://tests/under_bench.gd"
## For ears: writes what one hears in the hall as wav files into the folder of the pictures, for tools/ask_gemini.sh, and measures how well the trio keeps the time of the metronome.
##   QUIET=1 TAG=ears bash tools/gd.sh 100 --audio-driver Dummy --resolution 640x360 -- --auto=t_under_ears --mods=core,gen,house,props,cat,audio --only=hall,trio,things
##   --only=takes writes every single take instead: ear_<name>_<number>.wav. This one also works on the HP with WIN=1, the others need the speed of real time
## Refuses to make noise in the room: only with the Dummy driver.

const CLOCK := Vector3(32.2, 4.6, 0.0)

var _sound: Node3D
var _tape := AudioEffectRecord.new()


func go() -> void:
	if not expect(AudioServer.get_driver_name() == "Dummy" and Sfx.ready_, "sound is made, and nobody is woken up"): return
	await there([&"sound"] if World.arg("only") == "takes" else [&"sound", &"metronome", &"cliffs", &"vinyl"])
	_sound = under.part(&"sound")
	while not _sound.shop.is_full: await wait(5)
	await wait(5)
	if World.arg("only") == "takes":
		_takes()
		return
	AudioServer.set_bus_mute(0, false)
	_tape.format = AudioStreamWAV.FORMAT_16_BITS
	AudioServer.add_bus_effect(0, _tape)
	(World.cat as Cat).set_physics_process(false)
	if wants(&"hall"): await _record("hall", 20.0, func() -> void: _stand(Under.HERE))
	if wants(&"trio"): await _trio()
	if wants(&"things"): await _things()
	AudioServer.remove_bus_effect(0, AudioServer.get_bus_effect_count(0) - 1)
	(World.cat as Cat).set_physics_process(true)
	await home()


func _stand(at: Vector3) -> void:
	World.cat.global_position = at
	look(at + Vector3(-0.6, 0.5, 0.0), at + Vector3.RIGHT * 3.0)


func _record(title: String, long: float, what: Callable) -> void:
	what.call()
	await secs(0.5)
	_tape.set_recording_active(true)
	await secs(long)
	_tape.set_recording_active(false)
	expect(_tape.get_recording().save_to_wav(dir.path_join("ear_%s.wav" % title)) == OK, "recorded " + title)


## Off is told in beats of the trio, two for each tick.
func _trio() -> void:
	var clock: Node = under.part(&"metronome")
	var trio: RefCounted = _sound.trio
	var off: Array[float] = []
	var note := func(_side: int) -> void: if trio.playing != Band.REST: off.append(trio.off)
	clock.connect(&"ticked", note)
	await _record("trio", 16.0, func() -> void: _stand(CLOCK + Vector3(-1.6, -1.4, 1.0)))
	clock.disconnect(&"ticked", note)
	var late := off.slice(off.size() / 2)
	var worst := 0.0
	for x in late: worst = maxf(worst, absf(x))
	print("  trio  %.2f ticks a second, beats beside the tick: %s" % [clock.call(&"beat"), off.map(func(x: float) -> float: return snappedf(x, 0.01))])
	expect(late.size() >= 4 and worst < 0.12, "the trio is on the beat of the metronome, at most %.2f beats beside it" % worst)


## One after the other, as the player sets them off.
func _things() -> void:
	_stand(Vector3(38.5, 2.2, 0.0))
	var row := [[&"pan", 42.5, 2.0], [&"pan_gong", 42.5, 2.6], [&"peg", 37.0, 0.7], [&"peg", 37.0, 0.9], [&"fall_wood", 41.0, 2.0], [&"fall_metal", 41.0, 2.4], [&"fall_china", 41.0, 2.0], [&"fall_soft", 41.0, 1.6], [&"scratch", 41.0, 1.0], [&"bellows", 40.0, 2.2], [&"key_0", 40.0, 0.4], [&"key_4", 40.0, 0.4], [&"key_7", 40.0, 2.5]]
	var long := 0.0
	for r: Array in row: long += r[2]
	var play := func() -> void:
		await secs(0.6)
		for r: Array in row:
			_sound.play(r[0], Vector3(r[1], 2.0, 1.0))
			await secs(r[2])
	await _record("things", long + 0.3, play)


func _takes() -> void:
	var n := 0
	for id: StringName in _sound.shop.takes:
		var list: Array = _sound.shop.takes[id]
		for i in list.size():
			if (list[i][0] as AudioStreamWAV).save_to_wav(dir.path_join("ear_%s_%d.wav" % [id, i])) == OK: n += 1
	expect(n > 100, "%d takes are written" % n)
