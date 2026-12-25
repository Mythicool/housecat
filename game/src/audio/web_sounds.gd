class_name WebSounds
extends Node
## Sounds without compute shaders (World.web, the browser): the finished bank, all lines that somebody can say, and the trio as loops, in one file of about 20 MB (QOA, 3.2 bits for each sample).
## The Windows game writes it:   --mods=core,audio --auto=bake --bake_sound   -> build/web_pack/sound.bin, tools/export_web.sh does that when something in src/audio is newer.
##   WebSounds.open(bank)                     fills the bank and gives true when there is a pack
##   WebSounds.line(words, mood, options)     {stream, loud, mouth, pitch}, the nearest line when nobody ever wrote exactly this one
##   the node itself is the trio: want(mode, push) in each picture, see Music

const FILE := "sound.bin"
const RATE := 32000                            ## of the bank and the music
const LOW := 22050                             ## of everything longer than three seconds: wind, water, machines
const SPEECH := 14000
const MOST := 3                                ## versions of a sound, instead of up to 14
const STEPS := 4                               ## of what is heard all the time
const BARS := {Band.SNEAK: 16, Band.WALK: 24, Band.SWING: 32, Band.FRANTIC: 24, Band.NIGHT: 16}

static var _lines := []                        ## [words, mood, base in Hz, seconds of the mouth .., stream, loudness, words as a set]
static var _exact := {}                        ## words -> list of numbers in _lines
static var _tunes := {}                        ## mode -> [stream, seconds of one beat], REST = the last chord


# =====================================================================  in the browser

static func open(bank: Bank) -> bool:
	var file := "res://web_pack/" + FILE       # see WebPack. On a PC with --rendering-method gl_compatibility it lies beside the project
	if not FileAccess.file_exists(file): file = ProjectSettings.globalize_path("res://").path_join("../build/web_pack/").simplify_path().path_join(FILE)
	if not FileAccess.file_exists(file): return false
	var f := FileAccess.open(file, FileAccess.READ)
	var head: Dictionary = f.get_var()
	for n: StringName in head.bank:
		var list := []
		for t: Array in head.bank[n]:
			list.append([_wav(f.get_buffer(t[0]), t[1], t[3], false), t[2]])
			bank.bytes += t[0]
		bank.takes[n] = list
	for l: Array in head.lines:
		var words := {}
		for w in _plain(l[0]).split(" ", false): words[w] = true
		if not _exact.has(_plain(l[0])): _exact[_plain(l[0])] = []
		_exact[_plain(l[0])].append(_lines.size())
		_lines.append([l[0], l[1], l[2], l[3], _wav(f.get_buffer(l[4]), 0, SPEECH, false), l[5], words])
	for m: int in head.tunes: _tunes[m] = [_wav(f.get_buffer(head.tunes[m][0]), head.tunes[m][1], RATE, true), head.tunes[m][2]]
	for n: StringName in bank.rows.keys():
		if not bank.takes.has(n): bank.rows.erase(n)          # a pack that is older than the names: these are silent, the rest plays
	bank.from_cache = true
	return true


static func _wav(data: PackedByteArray, loop: int, rate: int, stereo: bool) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_QOA
	w.mix_rate = rate
	w.stereo = stereo
	w.data = data
	if loop > 0:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = loop
	return w


static func line(words: String, mood: StringName, options := {}) -> Dictionary:
	if _lines.is_empty(): return {}
	var want: float = options.get("base", MakeVoice.BASE)
	var best := -1
	var most := -1e9
	var same: Array = _exact.get(_plain(words), [])
	if not same.is_empty():
		for i: int in same:
			var p := (1.0 if _lines[i][1] == String(mood) else 0.0) - absf(log(_lines[i][2] / want))
			if p > most:
				most = p
				best = i
	else:                                      # a name in the middle, or a line that is put together: the one with the most words of it, and about as long
		var set_ := _plain(words).split(" ", false)
		for i in _lines.size():
			var l: Array = _lines[i]
			var p := -0.6 * absi(l[6].size() - set_.size()) + (0.8 if l[1] == String(mood) else 0.0) - absf(log(l[2] / want))
			for w in set_: if l[6].has(w): p += 1.0 + (1.0 if words.contains(w.to_upper()) else 0.0)
			if p > most:
				most = p
				best = i
	var l: Array = _lines[best]
	return {"stream": l[4], "loud": l[5], "mouth": l[3], "pitch": pow(want / l[2], 0.6)}


## Small letters without signs. The name of the cat may be any other one.
static func _plain(words: String) -> String:
	var out := ""
	for c in words.to_lower().replace(str(Cfg.v("game/cat_name")).to_lower(), "smokey"): out += c if c >= "a" and c <= "z" or c >= "0" and c <= "9" or c == " " else ("" if c == "'" else " ")
	return " ".join(out.split(" ", false))


# ---------------------------------------------------------------------  the trio
var mode := Band.REST
var _players: Array[AudioStreamPlayer] = []
var _now := 0                                  ## the player that is heard
var _loud := 0.0


func _ready() -> void:
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.bus = &"Music"
		add_child(p)
		_players.append(p)


## Every picture. A change comes with the next beat, a run of tricks makes it a little faster (and higher).
func want(which: int, push: float, dt: float) -> int:
	var p := _players[_now]
	p.pitch_scale = lerpf(p.pitch_scale, 1.0 + (push - 1.0) * 0.45 if mode != Band.FRANTIC else 1.0, minf(dt * 3.0, 1.0))
	var o := _players[1 - _now]
	if o.playing:
		o.volume_db -= dt * 160.0
		if o.volume_db < _loud - 40.0: o.stop()
	if which == mode or not _tunes.has(which): return mode
	var beat: float = _tunes[mode][1] if mode != Band.REST else 0.0
	if beat > 0.0 and p.playing and fmod(p.get_playback_position(), beat) > dt * 1.5 and _waited < beat:
		_waited += dt
		return mode
	_waited = 0.0
	mode = which
	_now = 1 - _now
	p = _players[_now]
	p.stream = _tunes[which][0]
	p.volume_db = _loud
	p.pitch_scale = 1.0
	p.play()
	return mode
var _waited := 0.0


func loud(db: float) -> void:
	_loud = db
	for p in _players: p.volume_db = db


# =====================================================================  in the Windows game

## Writes the file. Everything runs in the sound thread, which has the graphics card.
static func bake() -> void:
	if Sfx.bank == null:
		print("bake  sound: no graphics card, nothing made")
		return
	while not Sfx.ready_: await World.get_tree().process_frame
	var done := [false]
	Sfx.work(func(y: Synth) -> void:
		_bake(y)
		done[0] = true)
	while not done[0]: await World.get_tree().process_frame
	print("bake  done")
	World.get_tree().quit()


static func _bake(y: Synth) -> void:
	var data: Array[PackedByteArray] = []
	var sizes := {"bank": 0, "lines": 0, "tunes": 0}
	var head := {"bank": {}, "lines": [], "tunes": {}}
	for n: StringName in Sfx.bank.takes:
		var list := []
		var all: Array = Sfx.bank.takes[n]
		var long: float = all[0][0].get_length()
		var rate := LOW if long > 3.0 else RATE
		for i in mini(all.size(), STEPS if String(n).begins_with("step_") or String(n) in ["lick", "lap", "key", "bell"] else (MOST if long < 1.4 else 2)):
			var w: AudioStreamWAV = all[i][0]
			var q := _press(w.data, 44100, rate, false)
			list.append([q.data.size(), roundi(q.get_length() * rate) if w.loop_mode != AudioStreamWAV.LOOP_DISABLED else 0, all[i][1], rate])
			data.append(q.data)
			sizes.bank += q.data.size()
		head.bank[n] = list
	for l: Array in _all_lines():
		var s := Score.new()
		s.rng.seed = hash(l[0])
		MakeVoice.speak(s, l[0], l[1], l[2])
		var mouth := Voice._mouth(s)
		var made := y.render(s)
		if made.is_empty(): continue
		var q := _press(made[0].pcm, 44100, SPEECH, false)
		head.lines.append([l[0], l[1], l[2].get("base", MakeVoice.BASE), mouth, q.data.size(), made[0].loud])
		data.append(q.data)
		sizes.lines += q.data.size()
	for m: int in BARS:
		var t := _tune(y, m)
		head.tunes[m] = [t[0].data.size(), t[1], t[2]]
		data.append(t[0].data)
		sizes.tunes += t[0].data.size()
	var last := _tune(y, Band.REST)
	head.tunes[Band.REST] = [last[0].data.size(), 0, 0.0]
	data.append(last[0].data)
	var dir := World.arg("pack", ProjectSettings.globalize_path("res://").path_join("../build/web_pack")).simplify_path() + "/"
	DirAccess.make_dir_recursive_absolute(dir)
	var f := FileAccess.open(dir + FILE, FileAccess.WRITE)
	f.store_var(head)
	for d in data: f.store_buffer(d)
	print("bake  sound: %d names %.1f MB, %d lines %.1f MB, music %.1f MB" % [head.bank.size(), sizes.bank / 1048576.0, head.lines.size(), sizes.lines / 1048576.0, sizes.tunes / 1048576.0])


## 16 bits in, QOA out, at a lower rate.
static func _press(pcm: PackedByteArray, rate: int, to: int, stereo: bool) -> AudioStreamWAV:
	var w := PackedByteArray()
	var ch := 2 if stereo else 1
	w.resize(44)
	for part: Array in [[0, "RIFF"], [8, "WAVE"], [12, "fmt "], [36, "data"]]:
		for i in 4: w[part[0] + i] = (part[1] as String).unicode_at(i)
	w.encode_u32(4, 36 + pcm.size())
	w.encode_u32(16, 16)
	w.encode_u16(20, 1)
	w.encode_u16(22, ch)
	w.encode_u32(24, rate)
	w.encode_u32(28, rate * ch * 2)
	w.encode_u16(32, ch * 2)
	w.encode_u16(34, 16)
	w.encode_u32(40, pcm.size())
	w.append_array(pcm)
	return AudioStreamWAV.load_from_buffer(w, {"compress/mode": 2, "force/max_rate": true, "force/max_rate_hz": to})


## Some bars of the trio as a ring: what still sounds at the end goes on over the beginning. [stream, samples of the loop, seconds of a beat]
static func _tune(y: Synth, m: int) -> Array:
	var b := Band.new()
	b.rng.seed = 7 + m
	b.load_from(Sfx.bank, y)
	var out := PackedVector2Array()
	var ring := 0
	if m == Band.REST:                         # one bar that nobody hears, then the last chord
		b.tempo = Band.TEMPO[Band.WALK]
		b.next(y, Band.WALK)
		b.notes.clear()
		for i in 10: out.append_array(b.next(y, Band.REST))
	else:
		b.tempo = Band.TEMPO[m]
		for i in BARS[m] * 8: out.append_array(b.next(y, m))
		ring = out.size()
		b.mode = Band.REST
		var tail := PackedVector2Array()
		for i in 8: tail.append_array(b.next(y, Band.REST))
		for i in mini(tail.size(), ring): out[i] += tail[i]
	y.rd.free_rid(b._buffer)
	var most := 0.0
	for v in out: most = maxf(most, maxf(absf(v.x), absf(v.y)))
	var gain := minf(1.0, 0.98 / maxf(most, 0.001))
	var pcm := PackedByteArray()
	pcm.resize(out.size() * 4)
	for i in out.size():
		pcm.encode_s16(i * 4, roundi(out[i].x * gain * 32767.0))
		pcm.encode_s16(i * 4 + 2, roundi(out[i].y * gain * 32767.0))
	print("bake  tune %d: %.1f s, loudest %.2f" % [m, out.size() / 44100.0, most])
	return [_press(pcm, 44100, RATE, true), roundi(ring * float(RATE) / 44100.0), 60.0 / b.tempo]


## Everything that is written between quotation marks and looks like speech: [words, mood, options]. The lines of Robin are a table (MindWords), the others stand in the scenes.
static func _all_lines() -> Array:
	var out := []
	var seen := {}
	var add := func(words: String, mood: String, how: Dictionary) -> void:
		words = words.replace("Smokey", "SMOKEY").replace("%s", "blah").replace("%d", "nine")
		var k := "%s|%s|%s" % [_plain(words), mood, how.get("base", 0)]
		if seen.has(k) or _plain(words) == "": return
		seen[k] = true
		out.append([words, mood, how])
	MindWords.start()
	for id: StringName in MindWords.LINES:
		for l: Array in MindWords.LINES[id]: add.call(MindWords.line(l[2]), l[0], {})
	var quote := RegEx.create_from_string("\"((?:[^\"\\\\]|\\\\.)*)\"")
	for file in _files("res://src/"):
		if file.contains("/ui/") or file.contains("/audio/"): continue
		var text := FileAccess.get_file_as_string(file)
		if not text.contains("say("): continue
		var how := {}
		if file.contains("/visitor/visitor") and not file.ends_with("robin.gd"): how = {"size": 0.80, "base": 84.0, "room": 0.10, "throat": {"vib": 0.0}}
		elif file.ends_with("talking_can.gd"): how = Voice.CAN
		elif file.ends_with("mum.gd"): how = {"size": 0.98, "base": 236.0, "room": 0.0, "throat": {"vib": 0.02}}
		for row in text.split("\n"):
			if row.strip_edges().begins_with("#"): continue
			var found := quote.search_all(row)
			var moods := []
			for m in found:
				if MakeVoice.MOODS.has(m.get_string(1)) and not moods.has(m.get_string(1)): moods.append(m.get_string(1))
			for m in found:
				var w := m.get_string(1).c_unescape()
				if w.length() < 3 or w.length() > 140 or w.contains("_") or w.contains("/") or not w.right(1) in [".", "!", "?"] or w.to_lower() == w.to_upper(): continue
				add.call(w, moods[0] if not moods.is_empty() else "calm", how)
	return out


static func _files(dir: String) -> PackedStringArray:
	var out := PackedStringArray()
	for f in DirAccess.get_files_at(dir): if f.ends_with(".gd"): out.append(dir + f)
	for d in DirAccess.get_directories_at(dir): out.append_array(_files(dir + d + "/"))
	return out
