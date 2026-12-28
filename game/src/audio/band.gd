class_name Band
extends RefCounted
## A small jazz trio that makes up its music while it plays: plucked bass, brushes and sticks, piano, now and then a vibraphone. It works in the sound thread, half a beat at a time.
## Two pieces: a blues in F and "Snow on the Sill", a December tune of our own (32 bars, A A B A). At night the piano plays the tune alone and slowly.

enum { REST, SNEAK, WALK, SWING, FRANTIC, NIGHT }

const RATE := 44100.0
const TEMPO := {REST: 112.0, SNEAK: 104.0, WALK: 126.0, SWING: 150.0, FRANTIC: 236.0, NIGHT: 63.0}
const BLUES := ["F7", "Bb7", "F7", "Cm7 F7", "Bb7", "Bo", "F7", "Aø D7+", "Gm7", "C7", "F7 D7+", "Gm7 C7"]
const SNOW_A := ["FM", "Dm7", "Gm7", "C7", "Aø D7+", "Gm7", "Bbm7 Eb7", "F6 C7"]
const SNOW_B := ["Cm7", "F7", "BbM", "BbM", "Dm7", "G7", "Gm7", "C7"]
## The melody: for each bar [eighth, note, length in eighths]
const TUNE_A := [[[0, 76, 3], [3, 72, 1], [4, 69, 3]], [[0, 77, 3], [3, 74, 1], [4, 72, 3]], [[1, 70, 1], [2, 74, 1], [3, 77, 1], [4, 81, 3]], [[0, 79, 3], [3, 76, 1], [4, 70, 3]],
	[[0, 75, 2], [2, 72, 2], [4, 74, 1], [5, 72, 1], [6, 66, 2]], [[0, 67, 3], [3, 70, 1], [4, 74, 3]], [[0, 73, 3], [3, 70, 1], [4, 67, 2], [6, 65, 2]], [[0, 69, 5]]]
const TUNE_B := [[[0, 75, 2], [2, 72, 2], [4, 70, 2], [6, 67, 2]], [[0, 69, 6]], [[0, 74, 2], [2, 72, 2], [4, 70, 2], [6, 69, 2]], [[0, 65, 6]], [[0, 77, 2], [2, 76, 2], [4, 74, 2], [6, 72, 2]], [[0, 71, 6]],
	[[0, 70, 2], [2, 74, 2], [4, 77, 2], [6, 81, 2]], [[0, 79, 3], [3, 76, 1], [4, 72, 2]]]
const PITCH := {"C": 0, "D": 2, "Eb": 3, "E": 4, "F": 5, "G": 7, "A": 9, "Bb": 10, "B": 11}
## left hand without the root (half tones above it), two positions; and the scale for lines
const CHORD := {
	"M": [[4, 7, 11, 14], [11, 14, 16, 19], [0, 2, 4, 6, 7, 9, 11]], "6": [[4, 7, 9, 14], [9, 14, 16, 19], [0, 2, 4, 5, 7, 9, 11]], "m7": [[3, 7, 10, 14], [10, 14, 15, 19], [0, 2, 3, 5, 7, 9, 10]],
	"7": [[4, 9, 10, 14], [10, 14, 16, 21], [0, 2, 3, 4, 5, 7, 9, 10]], "7+": [[4, 8, 10, 15], [10, 15, 16, 20], [0, 1, 3, 4, 6, 8, 10]], "ø": [[3, 6, 10, 12], [10, 12, 15, 18], [0, 1, 3, 5, 6, 8, 10]], "o": [[0, 3, 6, 9], [3, 6, 9, 12], [0, 2, 3, 5, 6, 8, 9, 11]]}
const COMP := [[[0, 3], [3, 1]], [[3, 2]], [[1, 1], [4, 2]], [[0, 1], [5, 2]], [[2, 1], [7, 1]], [[0, 2], [3, 1], [6, 1]], [[1, 2], [7, 1]], []]

var mode := REST
var now := 0                     ## samples since the band began
var bar := 0
var half := 0                    ## eighth of the bar, 0..7
var tempo := 112.0
var push := 1.0                  ## how much faster than written, for a run of tricks
var fresh := true                ## the next bar begins a new piece
var chorus := 0
var blues := false
var ending := false
var notes := []                  ## [start, first sample pair, samples, speed, left, right, let go, dying away]
var rng := RandomNumberGenerator.new()
var _bank := {}                  ## name -> list of [first sample pair, samples, gain that makes it 0 dB]
var _bass := 38
var _hands := 60.0
var _line := 74
var _up := 1
var _run := 0                    ## eighths until the line rests (positive) or starts again (negative)
var _pattern := []


## Puts the notes of the instruments into the memory of the card.
func load_from(b: Bank, y: Synth) -> bool:
	if y.failed: return false
	var all := PackedByteArray()
	var bank := {}
	for n: StringName in b.rows:
		if b.rows[n][5].get("kind", "") != "music": continue
		if not b.takes.has(n) or b.takes[n].is_empty(): return false
		var list := []
		for t: Array in b.takes[n]:
			var pcm: PackedByteArray = t[0].data
			if pcm.is_empty(): return false
			list.append([all.size() / 4, pcm.size() / 2, db_to_linear(-t[1])])
			all.append_array(pcm)
			if all.size() % 4 != 0: all.resize(all.size() + 2)
		bank[n] = list
	if not y.load_instruments(all): return false
	_bank = bank
	return true


func is_silent() -> bool:
	return mode == REST and notes.is_empty()


## Makes the next half beat. want: one of the modes above.
func next(y: Synth, want: int) -> PackedVector2Array:
	if want != mode: _change(want)
	var goal: float = TEMPO[mode] * (push if mode != FRANTIC else 1.0)
	tempo = goal if absf(goal - tempo) > 60.0 else move_toward(tempo, goal, 2.5 if push <= 1.0 else 5.0)
	var beat := 60.0 / tempo * RATE
	var swing := clampf(remap(tempo, 120.0, 236.0, 0.655, 0.555), 0.54, 0.655) if mode != NIGHT else 0.5
	var long := int(beat * (swing if half % 2 == 0 else 1.0 - swing))
	if mode != REST: _play(long, beat)
	var part := PackedFloat32Array()
	var keep := []
	for n: Array in notes:
		if n[0] < now + long: part.append_array([n[0] - now, n[1], n[2], n[3], n[4], n[5], n[6], n[7]])
		if n[0] + minf(n[2] / n[3], n[6] + n[7] * 1.4) > now + long: keep.append(n)
	notes = keep
	now += long
	half += 1
	if half == 8:
		half = 0
		bar += 1
	return y.mix(part, long)


func _change(want: int) -> void:
	ending = false
	if want == REST:                             # a last soft chord, then nothing
		ending = true
		var c := _chord(0)
		_strike("bass", 29 if c[0] == 5 else _near(c[0], 33), 0, 0.5, 2.4)
		for p: int in [57, 60, 64, 67]: _strike("piano", p, rng.randi_range(200, 1400), 0.32, 3.0)
		_hit("stir", 0, 0.5)
	elif mode == REST or want == NIGHT or mode == NIGHT:
		fresh = true
		half = 0
		blues = rng.randf() < 0.5 and want != NIGHT
	if want == FRANTIC and mode != FRANTIC: _hit("crash", 0, 0.55)
	mode = want


func _play(long: int, beat: float) -> void:
	if fresh:
		fresh = false
		bar = 0
		chorus = 0
		_run = -4
	var form := 12 if blues else 32
	if bar >= form:
		bar = 0
		chorus += 1
		if chorus % 3 == 2 and mode != NIGHT:
			blues = not blues
			chorus = 0
	if half == 0: _pattern = COMP[rng.randi_range(0, COMP.size() - 1)]
	match mode:
		NIGHT: _night(beat)
		SNEAK: _sneak(beat)
		_:
			_walk(beat)
			_drums(long, beat)
			_comp(beat)
			_melody(beat)


# =====================================================================  the pieces

## The chord at an eighth of this bar (8 and more: the next bar): [root, kind]
func _chord(at: int) -> Array:
	var b := bar + at / 8
	var list: Array = BLUES
	if not blues: list = SNOW_B if (b % 32) / 8 == 2 else SNOW_A
	var words: PackedStringArray = (list[b % list.size()] as String).split(" ")
	var w := words[0] if at % 8 < 4 or words.size() == 1 else words[1]
	var root := w.left(2) if PITCH.has(w.left(2)) else w.left(1)
	return [PITCH[root], w.substr(root.length())]


func _tune() -> Array:
	return (TUNE_B if (bar % 32) / 8 == 2 else TUNE_A)[bar % 8] if not blues else []


## The note with this name that lies closest to another one.
func _near(name_: int, to: int) -> int:
	var d := posmod(name_ - to, 12)
	return to + (d if d <= 6 else d - 12)


# =====================================================================  the players

func _walk(beat: float) -> void:
	if half % 2 == 1:
		if mode != FRANTIC and rng.randf() < 0.07: _strike("bass", _bass, 0, 0.3, 0.12)        # a dead note before the beat
		return
	var c := _chord(half)
	var after := _chord(half + 2)
	var goes: bool = after[0] != c[0]
	var before := _chord(half - 1) if half > 0 else [-1, ""]
	var n := _bass
	if before[0] != c[0] or half == 0: n = _near(c[0], _bass) if rng.randf() < 0.86 or before[0] != c[0] else _near(c[0] + 7, _bass)
	elif goes: n = _near(after[0], _bass) + [-1, 1, -1, 2, -2][rng.randi_range(0, 4)]
	else:
		var scale: Array = CHORD[c[1]][2]
		var way := _up if rng.randf() < 0.75 else -_up
		n = _bass + way
		for i in 4:
			if posmod(n - c[0], 12) in scale and (half != 4 or posmod(n - c[0], 12) in [0, 3, 4, 7, 10, 9]): break
			n += way
	if n < 29 or n > 50:
		_up = 1 if n < 29 else -1
		n += 12 * _up
	_bass = clampi(n, 28, 52)
	_strike("bass", _bass, rng.randi_range(-120, 260), rng.randf_range(0.72, 0.95) + (0.08 if half in [2, 6] else 0.0), beat / RATE * rng.randf_range(0.86, 1.02))


func _comp(beat: float) -> void:
	if ending: return
	for p: Array in _pattern:
		if p[0] != half: continue
		if mode == FRANTIC and rng.randf() < 0.45: continue
		var c := _chord(half + (1 if half == 7 else 0))
		_voicing(c, rng.randf_range(0.34, 0.5) + (0.18 if mode >= SWING else 0.0), beat / RATE * 0.5 * p[1] * 0.8, 330)


func _voicing(c: Array, strong: float, seconds: float, late: int) -> void:
	var best := []
	var dist := 1e9
	for v: Array in [CHORD[c[1]][0], CHORD[c[1]][1]]:
		for oct: int in [36, 48, 60]:
			var middle: float = oct + c[0] + (v[0] + v[v.size() - 1]) * 0.5
			var d := absf(middle - _hands) + absf(middle - 60.0) * 0.6
			if d < dist:
				dist = d
				best = v.map(func(x: int) -> int: return oct + c[0] + x)
	_hands = (best[0] + best[best.size() - 1]) * 0.5
	for i in best.size(): _strike("piano", best[i], late + rng.randi_range(0, 420), strong * (1.0 if i == best.size() - 1 else 0.8), seconds)


## The tune in the first round, free lines later. The vibraphone takes over now and then.
func _melody(beat: float) -> void:
	if ending: return
	var who := "vibes" if chorus % 2 == 1 and mode == WALK or not blues and chorus == 0 and (bar % 32) / 8 == 2 and mode != FRANTIC else "piano"
	if not blues and chorus == 0 and mode != FRANTIC:
		for n: Array in _tune():
			if n[0] == half: _strike(who, n[1], rng.randi_range(0, 500), rng.randf_range(0.6, 0.78), beat / RATE * 0.5 * n[2] * 0.95)
		return
	if _run < 0:
		_run += 1
		if _run == 0: _run = rng.randi_range(7, 15) if mode != FRANTIC else rng.randi_range(14, 26)
		return
	_run -= 1
	if _run == 0:
		_run = -rng.randi_range(4, 11) if mode != FRANTIC else -rng.randi_range(2, 4)
		if mode == WALK: _run -= 6               # leaves room
		return
	if mode == WALK and rng.randf() < 0.30: return
	var c := _chord(half)
	var tones: Array = [0, 4, 7, 10] if c[1] in ["7", "7+"] else ([0, 4, 7, 11] if c[1] == "M" else ([0, 4, 7, 9] if c[1] == "6" else ([0, 3, 6, 9] if c[1] == "o" else ([0, 3, 6, 10] if c[1] == "ø" else [0, 3, 7, 10]))))
	if rng.randf() < 0.16: _up = -_up
	var scale: Array = tones if half % 2 == 0 else CHORD[c[1]][2]
	var n := _line + _up
	for i in 5:
		if posmod(n - c[0], 12) in scale: break
		n += _up
	if n > 88 or n < 64:
		_up = -_up
		n = _line + _up * 2
	if rng.randf() < 0.08: n += 5 * _up if n + 5 * _up < 88 and n + 5 * _up > 64 else 0
	_line = n
	_strike(who, _line, rng.randi_range(-60, 380), rng.randf_range(0.5, 0.72) + (0.12 if half % 2 == 1 else 0.0) + (0.10 if mode >= SWING else 0.0), beat / RATE * 0.5 * rng.randf_range(0.7, 1.05))


func _drums(long: int, _beat: float) -> void:
	var back := half in [2, 6]
	match mode:
		WALK:
			if half % 2 == 0:
				_hit("stir", rng.randi_range(-200, 200), 0.55 if not back else 0.72, -0.25 if half % 4 == 0 else 0.25)
				if back:
					_hit("tap", rng.randi_range(-100, 150), rng.randf_range(0.5, 0.65))
					_hit("hat", 0, 0.45, -0.4)
			elif rng.randf() < 0.22: _hit("tap", rng.randi_range(-100, 150), rng.randf_range(0.18, 0.34))
		SWING:
			if half % 2 == 0 or half in [3, 7]: _hit("ride", rng.randi_range(-90, 120), rng.randf_range(0.6, 0.72) if half % 2 == 0 else rng.randf_range(0.4, 0.5), 0.35)
			if back: _hit("hat", 0, 0.6, -0.4)
			if half % 2 == 0: _hit("kick", 0, 0.22)
			if rng.randf() < 0.13: _hit("snare", rng.randi_range(-100, 200), rng.randf_range(0.2, 0.5))
			if bar % 8 == 7 and half >= 4 and rng.randf() < 0.6: _hit("snare", 0, rng.randf_range(0.3, 0.55))
		FRANTIC:
			if half % 2 == 0 or half in [3, 7]: _hit("ride", rng.randi_range(-60, 80), rng.randf_range(0.6, 0.75), 0.35)
			if back: _hit("hat", 0, 0.6, -0.4)
			if rng.randf() < 0.30: _hit("snare", rng.randi_range(-60, 100), rng.randf_range(0.25, 0.65))
			if rng.randf() < 0.16: _hit("kick", 0, rng.randf_range(0.4, 0.7))
			if half == 0 and bar % 4 == 0: _hit("crash", 0, 0.42)
			if bar % 4 == 3 and half >= 4:       # a little roll into the next line
				for i in 2: _hit("snare", i * long / 2, 0.3 + 0.06 * half)


## Hardly anything: the bass thinks, a stick clicks, the piano drops a drop.
func _sneak(beat: float) -> void:
	var c := _chord(half)
	if half == 0 and rng.randf() < 0.85:
		_bass = _near(c[0], clampi(_bass, 31, 43))
		_strike("bass", _bass, 0, 0.62, beat / RATE * 1.5)
	if half == 5 and rng.randf() < 0.4: _strike("bass", _near(_chord(8)[0], _bass) - 1, 0, 0.42, beat / RATE * 0.5)
	if half in [2, 6] and rng.randf() < 0.7: _hit("hat", 0, 0.30, -0.3)
	if half == 5 and rng.randf() < 0.25: _hit("stick", 0, 0.30, 0.3)
	if bar % 2 == 1 and half == 3 and rng.randf() < 0.6:
		var v: Array = CHORD[c[1]][0]
		_strike("piano", 60 + c[0] + v[0], 0, 0.30, beat / RATE * 0.4)
		_strike("piano", 60 + c[0] + v[2], 90, 0.34, beat / RATE * 0.4)
	if bar % 4 == 3 and half == 6 and rng.randf() < 0.5: _strike("vibes", _near(c[0] + 14, 79), 0, 0.4, 2.0)


## The tune alone, slowly, with long notes.
func _night(beat: float) -> void:
	var c := _chord(half)
	var s := beat / RATE
	var late := rng.randi_range(0, 1600)
	if half == 0 or half == 4 and _chord(3)[0] != c[0]:
		_strike("piano", _near(c[0], 41), late, 0.34, s * (3.6 if half == 0 else 1.8))
		_strike("piano", _near(c[0], 41) + (7 if not c[1] in ["ø", "o"] else 6), late + 700, 0.24, s * 3.0)
	if half in [2, 5] and rng.randf() < 0.75:
		var v: Array = CHORD[c[1]][0]
		for i in 2: _strike("piano", _near(c[0] + v[i * 2], 57 + i * 4), late + i * 900, rng.randf_range(0.20, 0.27), s * 2.0)
	for n: Array in _tune():
		if n[0] == half: _strike("piano", n[1], late + 600, rng.randf_range(0.40, 0.52), s * 0.5 * n[2] * 1.25)


# =====================================================================  single notes

const LOUD := {"piano": -22.0, "bass": -19.0, "vibes": -25.0}
const DRUM_LOUD := {"ride": -31.0, "crash": -28.0, "hat": -34.0, "stir": -34.0, "tap": -29.0, "snare": -26.0, "kick": -26.0, "stick": -31.0}


func _strike(who: String, midi: int, late: int, strong: float, seconds: float) -> void:
	var list: Array = []
	var off := 0
	for o: int in [0, 1, -1, 2, -2, 3]:
		if _bank.has(StringName("%s_%d" % [who, midi + o])):
			list = _bank[StringName("%s_%d" % [who, midi + o])]
			off = -o
			break
	if list.is_empty(): return
	var take: Array = list[clampi(int(strong * 1.85), 0, list.size() - 1)] if who == "piano" else list[rng.randi_range(0, list.size() - 1)]
	var g: float = db_to_linear(LOUD[who] + 30.0 * log(maxf(strong, 0.05)) / 2.302585) * take[2]
	var pan := clampf((midi - 60) * 0.012, -0.3, 0.4) if who == "piano" else (0.3 if who == "vibes" else 0.0)
	notes.append([now + maxi(late, 0), take[0], take[1], pow(2.0, off / 12.0) * rng.randf_range(0.9993, 1.0007), g * sqrt(0.5 - pan * 0.5) * 1.414, g * sqrt(0.5 + pan * 0.5) * 1.414, seconds * RATE, (0.16 if who == "piano" else (0.10 if who == "bass" else 0.6)) * RATE])


func _hit(what: String, late: int, strong: float, pan := 0.1) -> void:
	var list: Array = _bank.get(StringName("drum_" + what), [])
	if list.is_empty(): return
	var take: Array = list[rng.randi_range(0, list.size() - 1)]
	var g: float = db_to_linear(DRUM_LOUD[what] + 26.0 * log(maxf(strong, 0.05)) / 2.302585) * take[2]
	notes.append([now + maxi(late, 0), take[0], take[1], rng.randf_range(0.985, 1.015), g * sqrt(0.5 - pan * 0.5) * 1.414, g * sqrt(0.5 + pan * 0.5) * 1.414, 9e6, RATE])
