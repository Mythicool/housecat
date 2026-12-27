extends RefCounted
## Two needles. The pulleys make the second disc run backwards. Both grooves
## go to the music slider, the crackle and bearings to the effects slider.

const Trio := preload("res://src/under/sound/trio.gd")

var decks: Array[AudioStreamPlayer3D] = []
var _vinyl: Node
var _rumble := 0
var _crackle: Array[int] = []
var _level: Array[float] = []
var _forward: Array
var _back: Array


func setup(part: Node, vinyl: Node) -> void:
	_vinyl = vinyl
	for i in vinyl.arms.size():
		var p := AudioStreamPlayer3D.new()
		p.name = "Groove%d" % i
		p.bus = &"Music"
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
		p.volume_db = -80.0
		part.add_child(p)
		decks.append(p)
		_level.append(0.0)


func wake(part: Node) -> void:
	_forward = part.shop.pick(&"groove")
	_back = part.shop.pick(&"groove_back")
	_rumble = part.loop(&"rumble", _vinyl.records[0])
	for i in decks.size():
		_crackle.append(part.loop(&"crackle", _vinyl.records[i]))
		_level[i] = 0.0
	tick(0.0, true)


func stop() -> void:
	for p in decks: p.stop()
	_crackle.clear()


func tick(dt: float, quiet: bool) -> void:
	var speed: float = _vinyl.turns(0) / Trio.TURNS
	Sfx.tune(_rumble, -24.0 + 20.0 * minf(speed, 1.0), clampf(speed, 0.4, 1.9))
	for i in decks.size():
		var rpm: float = _vinyl.turns(i)
		var down: bool = _vinyl.needle(i) and not quiet
		var pitch := clampf(rpm / Trio.TURNS, 0.08, 3.25)
		var p := decks[i]
		var at: Vector3 = _vinyl.arms[i].needle()
		p.global_position = at
		var distance := at.distance_to(Sfx.space.ears)
		var want := smoothstep(1.0, 6.0, rpm) * (1.0 - smoothstep(6.0, 13.0, distance)) if down else 0.0
		_level[i] = move_toward(_level[i], want, dt * (3.5 if down else 7.0))
		var db := linear_to_db(maxf(_level[i], 0.0001))
		Sfx.tune(_crackle[i], db, clampf(pitch, 0.35, 2.2))
		if _level[i] <= 0.0:
			if p.playing: p.stop()
			continue
		var take := _forward if _vinyl.records[i].speed > 0.0 else _back
		if p.stream != take[0]:
			# Keep the needle on the same part of the groove when it reverses.
			var where := p.get_playback_position() if p.playing else 0.0
			p.stream = take[0]
			p.play(fposmod(-where, p.stream.get_length()))
		elif not p.playing: p.play()
		p.pitch_scale = pitch
		p.volume_db = minf(3.0, -20.0 - float(take[1]) + db - 9.0 * log(maxf(1.0, distance)) / log(10.0))
