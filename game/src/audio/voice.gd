class_name Voice
extends RefCounted
## The human speaks: Voice.say("blah blah SMOKEY blah blah OFF!", "scold"). Words in capitals (the ones the cat knows) are clear, the rest is babble, see make_voice.gd.
## Moods: calm happy sigh angry (a hissed whisper) scold sleepy baby_talk surprised sad whisper worried laugh busy phone. Signs count: "?" goes up, "!" is stronger, "," and "..." wait.
## Noises without words are normal sounds: Sfx.play("sigh" | "gasp" | "laugh" | "giggle" | "yawn" | "snore" | "hum" | "cough" | "sneeze_human" | "pspsps" | "kiss" | "tut", pos).
## The line is worked out in the sound thread and starts about 0.05 s later.
## Somebody else speaks (a loudspeaker, a telephone): Voice.say("Playing: METAL.", &"calm", can, 0.0, Voice.CAN) with the Node3D that speaks as third argument. Everybody has a line of their own, so two can speak at
## the same time, and only the lines of the human move the lips of the human. Voice.mouth(can) is 0..1 for a ring of light, Voice.hush(can) makes only the can quiet, Voice.speaks(can).

static var cost_ms := 0.0                      ## processor time of the last line, for the tests
static var made := 0
static var _open := {}                         ## speaker -> [start, PackedFloat32Array of time and how far the mouth is open]. All that belongs to the human is under ROBIN
static var _said := 0                          ## number of the last line that was asked for
static var _hushed := {}                       ## speaker -> no line up to this number is heard any more
const ROBIN := 0
const CAN := {"size": 1.22, "base": 208.0, "room": 0.0, "throat": {"vib": 0.0}}         ## options of a small, polite and even voice out of a loudspeaker

static var _lines := {}                        ## speaker -> handle of the line. Nobody says two things at once


## on: a Node3D that speaks (the voice follows it), a Vector3, or nothing = the human. options: size and base (Hz) for other people, see MakeVoice.speak. Returns about how many seconds it lasts.
static func say(words: String, mood: StringName = &"calm", on: Variant = null, db := 0.0, options := {}) -> float:
	var at: Variant = on
	if at == null and is_instance_valid(World.human): at = World.human
	if not Sfx.ready_: return _guess(words, mood)
	var chance := randi()
	_said += 1
	var number := _said
	if World.web:
		var l := WebSounds.line(words, mood, options)
		if l.is_empty(): return _guess(words, mood)
		_heard.call_deferred(l.stream, l.loud, at, db + float(MakeVoice.MOODS.get(String(mood), MakeVoice.MOODS.calm)[7]), l.mouth, number, l.pitch)
		return l.stream.get_length() / l.pitch
	Sfx.work(func(y: Synth) -> void:
		var t0 := Time.get_ticks_usec()
		var s := Score.new()
		s.rng.seed = chance
		MakeVoice.speak(s, words, String(mood), options)
		var mouth := _mouth(s)
		var t1 := Time.get_ticks_usec()
		y.begin(s)
		var t2 := Time.get_ticks_usec()
		var made_: Array[Dictionary] = y.finish()
		var t3 := Time.get_ticks_usec()
		if made_.is_empty(): return
		var w := Bank.wav(made_[0].pcm)
		cost_ms = (t2 - t0 + mini(Time.get_ticks_usec() - t3, 5000)) / 1000.0        # waiting for the card costs no processor time
		_heard.call_deferred(w, made_[0].loud, at, db + float(MakeVoice.MOODS.get(String(mood), MakeVoice.MOODS.calm)[7]), mouth, number))
	return _guess(words, mood)


## How far the mouth of a speaker is open right now, 0..1. Nothing = the human.
static func mouth(on: Variant = null) -> float:
	var line: Array = _open.get(_face(on), [])
	if line.is_empty(): return 0.0
	var t: float = (Time.get_ticks_msec() / 1000.0 - line[0]) * line[2]
	var o: PackedFloat32Array = line[1]
	for i in range(2, o.size(), 2):
		if t < o[i]: return lerpf(o[i - 1], o[i + 1], clampf((t - o[i - 2]) / maxf(o[i] - o[i - 2], 0.001), 0.0, 1.0)) if t >= 0.0 else 0.0
	return 0.0


## Is a line of this speaker heard now?
static func speaks(on: Variant = null) -> bool:
	var line: Array = _open.get(_face(on), [])
	if line.is_empty(): return false
	var o: PackedFloat32Array = line[1]
	return o.size() > 1 and (Time.get_ticks_msec() / 1000.0 - line[0]) * line[2] < o[o.size() - 2]


## Whose lips: the human speaks from a node of its own (its mouth), so everything below World.human is the human.
static func _face(on: Variant) -> int:
	if on == null: return ROBIN
	if typeof(on) != TYPE_OBJECT or not is_instance_valid(on): return -1
	var h: Node = World.human
	return ROBIN if is_instance_valid(h) and on is Node and (on == h or h.is_ancestor_of(on)) else (on as Object).get_instance_id()


## Runs once in the sound thread when the game starts, so that the first line is not late.
static func warm(y: Synth) -> void:
	var s := Score.new()
	MakeVoice.speak(s, "Hey, blah KITTY?")
	_mouth(s)
	y.render(s)


## Quiet, also with the lines that are still being made. on: as in say, nothing = the human.
static func hush(on: Variant = null) -> void:
	_hushed[_face(on)] = _said
	_stop(on)


static func _stop(on: Variant) -> void:
	_open.erase(_face(on))
	Sfx.stop(_lines.get(_face(on), 0), 0.12)


static func _heard(w: AudioStreamWAV, own: float, at: Variant, db: float, open: PackedFloat32Array, number := 0, pitch := 1.0) -> void:
	made += 1
	if typeof(at) == TYPE_OBJECT and not is_instance_valid(at) or number <= _hushed.get(_face(at), -1): return
	_stop(at)
	_open[_face(at)] = [Time.get_ticks_msec() / 1000.0, open, pitch]
	_lines[_face(at)] = Sfx.speak(w, own, -20.0 + db, at)
	if pitch != 1.0: Sfx.tune(_lines[_face(at)], 0.0, pitch)


static func _mouth(s: Score) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	if s.throats.is_empty(): return out
	var h := int(s.throats[0])
	var at := int(s.d[h + 4])
	for i in int(s.d[h + 3]):
		var k := at + i * 17
		out.append(s.d[k])
		out.append(clampf(s.d[k + 2] + 0.3 * minf(s.d[k + 3], 1.0), 0.0, 1.0) * clampf((s.d[k + 5] - 240.0) / 480.0, 0.05, 1.0) * (1.0 - 0.85 * s.d[k + 13]))
	return out


static func _guess(words: String, mood: StringName) -> float:
	var n := 0
	var was := false
	for c in words.to_lower():
		var v := c in "aeiouy"
		if v and not was: n += 1
		was = v
	return 0.4 + n * 1.35 / float(MakeVoice.MOODS.get(String(mood), MakeVoice.MOODS.calm)[2])
