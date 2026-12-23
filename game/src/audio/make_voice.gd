class_name MakeVoice
extends RefCounted
## The human's voice: speech that is nearly language. Words the cat knows (in capitals) are spoken clearly, everything else is friendly babble with the right length, melody and mood.
## The same word always becomes the same babble, so it feels like a language. Voice.say() is the way in.

## Vowels: four formants at the start, four at the end (they glide), usual length in seconds
const VOWELS := {
	"iy": [310, 2350, 3020, 3800, 300, 2420, 3080, 3800, 0.115], "ih": [430, 2080, 2750, 3700, 440, 1990, 2700, 3700, 0.085], "eh": [580, 1900, 2680, 3700, 600, 1840, 2650, 3700, 0.095],
	"ae": [740, 1830, 2620, 3700, 760, 1720, 2600, 3700, 0.130], "aa": [790, 1230, 2660, 3600, 770, 1220, 2660, 3600, 0.135], "ao": [620, 960, 2620, 3500, 640, 1000, 2620, 3500, 0.140],
	"uh": [470, 1180, 2500, 3500, 480, 1220, 2500, 3500, 0.085], "uw": [350, 1100, 2400, 3400, 330, 950, 2380, 3400, 0.120], "ah": [670, 1300, 2640, 3600, 650, 1330, 2640, 3600, 0.085],
	"er": [500, 1430, 1830, 3400, 490, 1420, 1800, 3400, 0.125], "ow": [560, 1080, 2560, 3500, 400, 880, 2500, 3400, 0.140], "ey": [530, 1990, 2700, 3700, 370, 2300, 2900, 3750, 0.140],
	"ay": [780, 1280, 2640, 3600, 440, 2080, 2760, 3700, 0.165], "aw": [790, 1320, 2620, 3600, 440, 980, 2520, 3400, 0.165], "oy": [580, 960, 2600, 3500, 420, 2020, 2740, 3700, 0.175]}

## Consonants: [kind, f1, f2, f3, voice, seconds, hiss, hiss Hz, hiss width]. kinds: n nose, g glide, s stop, f hiss, h breath
const OTHERS := {
	"m": ["n", 280, 1050, 2250, 0.62, 0.070], "n": ["n", 280, 1650, 2600, 0.62, 0.062], "ng": ["n", 290, 2150, 2750, 0.60, 0.075],
	"l": ["g", 370, 1150, 2750, 0.75, 0.060], "r": ["g", 420, 1250, 1720, 0.80, 0.062], "w": ["g", 330, 760, 2350, 0.72, 0.062], "y": ["g", 300, 2280, 2980, 0.75, 0.055],
	"b": ["s", 220, 900, 2250, 1.0, 0.058, 0.30, 900, 1200], "d": ["s", 230, 1720, 2650, 1.0, 0.052, 0.35, 3700, 2600], "g": ["s", 230, 2050, 2450, 1.0, 0.058, 0.40, 2100, 1300],
	"p": ["s", 250, 900, 2250, 0.0, 0.075, 0.45, 1000, 1600], "t": ["s", 250, 1750, 2650, 0.0, 0.070, 0.70, 4300, 3000], "k": ["s", 250, 2050, 2450, 0.0, 0.078, 0.65, 2200, 1400],
	"f": ["f", 340, 1050, 2300, 0.0, 0.085, 0.20, 6800, 7000], "th": ["f", 330, 1350, 2550, 0.0, 0.080, 0.16, 6200, 6000], "s": ["f", 330, 1700, 2600, 0.0, 0.095, 0.62, 6500, 2800], "sh": ["f", 330, 1800, 2500, 0.0, 0.095, 0.75, 3400, 1900],
	"v": ["f", 300, 1050, 2300, 0.55, 0.055, 0.10, 6500, 7000], "dh": ["f", 300, 1350, 2550, 0.60, 0.045, 0.07, 6000, 6000], "z": ["f", 300, 1700, 2600, 0.50, 0.070, 0.34, 6500, 2800], "zh": ["f", 300, 1800, 2500, 0.50, 0.070, 0.36, 3400, 1900],
	"h": ["h", 0, 0, 0, 0.0, 0.055]}

## pitch (1 = 172 Hz), range in half tones, syllables per second, voice, breath, tense, rough, loud (dB)
const MOODS := {
	"calm": [1.00, 4.0, 4.7, 1.0, 0.16, 0.46, 0.0, 0.0], "happy": [1.22, 7.5, 5.2, 1.0, 0.18, 0.56, 0.0, 1.0], "sigh": [0.90, 3.0, 3.7, 0.8, 0.55, 0.26, 0.05, -3.0],
	"angry": [1.10, 6.5, 5.4, 0.30, 1.30, 0.80, 0.10, 0.0], "scold": [1.18, 7.0, 4.9, 1.0, 0.12, 0.85, 0.10, 3.0], "sleepy": [0.80, 2.4, 3.2, 0.85, 0.45, 0.18, 0.28, -4.0], "baby_talk": [1.62, 10.0, 3.9, 0.9, 0.34, 0.36, 0.0, 0.0],
	"surprised": [1.42, 9.0, 5.0, 1.0, 0.25, 0.66, 0.0, 2.0], "sad": [0.92, 3.0, 3.6, 0.9, 0.34, 0.30, 0.05, -3.0], "whisper": [1.0, 4.0, 4.6, 0.0, 1.60, 0.40, 0.0, -8.0], "worried": [1.16, 6.0, 5.5, 0.95, 0.30, 0.50, 0.05, 0.0],
	"laugh": [1.28, 8.0, 5.2, 0.95, 0.42, 0.52, 0.0, 1.0], "busy": [0.96, 3.5, 5.6, 0.9, 0.18, 0.42, 0.05, -2.0], "phone": [1.04, 5.0, 5.3, 1.0, 0.16, 0.50, 0.0, 0.0]}

## Robin: a warm voice between low and high. size makes other people (a guest, somebody on television).
## A slow mouth and little trembling sound more like a person. With a mouth_glide of 0.05 it is even softer, but then OFF and NO are no longer understood.
const ROBIN := {"glide": 0.040, "mouth_glide": 0.030, "jitter": 0.006, "shimmer": 0.05, "drift": 0.007, "vib_hz": 5.1, "vib": 0.004, "w1": 98.0, "w2": 135.0, "w3": 215.0, "w4": 330.0, "f5": 4450.0, "w5": 420.0, "f6": 5700.0, "w6": 600.0,
	"dark": 210.0, "bright": 2900.0, "breath_hz": 1900.0, "oq_tense": 0.50, "oq_soft": 0.84, "leak": 0.10}
const BASE := 172.0

const KNOWN := {"no": "n ow", "off": "ao f", "down": "d aw n", "cat": "k ae t", "kitty": "k ih t iy", "food": "f uw d", "dinner": "d ih n er", "good": "g uh d", "boy": "b oy", "girl": "g er l", "bath": "b ae th", "come": "k ah m", "here": "h iy r", "the": "dh ah",
	"you": "y uw", "love": "l ah v", "what": "w ah t", "why": "w ay", "who": "h uw", "oh": "ow", "aww": "ao", "aw": "ao", "ooh": "uw", "hey": "h ey", "ha": "h aa", "hm": "h m", "hmm": "h m m", "mmm": "m m m", "mhm": "m h m", "shh": "sh sh", "psst": "p s s t", "wow": "w aw",
	"uh": "ah", "ah": "aa", "huh": "h ah", "yes": "y eh s", "okay": "ow k ey", "ow": "aw", "ouch": "aw ch", "sofa": "s ow f ah", "vet": "v eh t", "mouse": "m aw s", "chicken": "ch ih k ah n", "vase": "v ey z", "tuna": "t uw n ah", "please": "p l iy z", "sweetie": "s w iy t iy",
	"naughty": "n ao t iy", "stop": "s t aa p", "baby": "b ey b iy", "door": "d ao r", "water": "w ao t er", "milk": "m ih l k", "done": "d ah n", "enough": "ah n ah f", "walk": "w ao k", "outside": "aw t s ay d", "are": "aa r", "is": "ih z", "my": "m ay", "one": "w ah n", "again": "ah g eh n"}
const SPELL := [["tion", "sh ah n"], ["ight", "ay t"], ["tch", "ch"], ["ck", "k"], ["sh", "sh"], ["ch", "ch"], ["th", "th"], ["ph", "f"], ["wh", "w"], ["qu", "k w"], ["ng", "ng"], ["ee", "iy"], ["ea", "iy"], ["oo", "uw"], ["ou", "aw"], ["ow", "ow"], ["oa", "ow"],
	["oy", "oy"], ["oi", "oy"], ["ai", "ey"], ["ay", "ey"], ["au", "ao"], ["aw", "ao"], ["er", "er"], ["ir", "er"], ["ur", "er"], ["ar", "aa r"], ["or", "ao r"], ["all", "ao l"]]
const SHORT := {"a": "ae", "e": "eh", "i": "ih", "o": "aa", "u": "ah", "y": "iy"}
const LONG := {"a": "ey", "e": "iy", "i": "ay", "o": "ow", "u": "uw", "y": "ay"}
const LETTERS := {"b": "b", "d": "d", "f": "f", "g": "g", "h": "h", "j": "d zh", "k": "k", "l": "l", "m": "m", "n": "n", "p": "p", "r": "r", "s": "s", "t": "t", "v": "v", "w": "w", "x": "k s", "z": "z"}

## What babble is made of: soft sounds, as if heard through a wall. Only the words the cat knows have sharp edges.
const ONSETS := ["b", "m", "n", "l", "w", "y", "d", "g", "h", "m", "b l", "", "v", "dh", "n", "w", "b", "l", "f"]
const NUCLEI := ["ah", "ae", "eh", "ih", "iy", "ow", "uh", "ao", "aa", "ey", "ay", "er", "uw", "ah", "ih", "ah", "uh"]
const CODAS := ["", "", "", "n", "m", "l", "", "ng", "", "v", "r", "n"]


# =====================================================================  from words to sounds

## Turns a word into a list of sounds. known: said clearly, else it becomes babble of the same length.
static func sounds(word: String, known: bool, r: RandomNumberGenerator) -> PackedStringArray:
	var w := word.to_lower()
	if KNOWN.has(w) and (known or w.length() <= 3 or w in ["okay", "please", "sweetie", "enough"]): return _split(KNOWN[w])
	if known: return _split(_spell(w))
	var syllables := 0
	var was := false
	for c in w:
		var vowel := c in "aeiouy"
		if vowel and not was: syllables += 1
		was = vowel
	if w == "blah": syllables = [1, 1, 1, 2, 2, 3][r.randi_range(0, 5)]
	else:                                        # the same word gives the same babble every time
		r = RandomNumberGenerator.new()
		r.seed = hash(w)
	var out := ""
	for i in clampi(syllables, 1, 4):
		out += " " + ONSETS[r.randi_range(0, ONSETS.size() - 1)] + " " + NUCLEI[r.randi_range(0, NUCLEI.size() - 1)]
		if i == clampi(syllables, 1, 4) - 1 or r.randf() < 0.25: out += " " + CODAS[r.randi_range(0, CODAS.size() - 1)]
	return _split(out)


static func _split(t: String) -> PackedStringArray:
	return t.replace("ch", "t sh").split(" ", false)


## Simple reading rules. Good enough for names.
static func _spell(w: String) -> String:
	var out := ""
	var i := 0
	var vowels := 0
	for c in w: vowels += 1 if c in "aeiouy" else 0
	while i < w.length():
		var found := false
		if i >= w.length() - 2 and i > 0 and w.substr(i) in ["ey", "ie", "ee"]:
			out += " iy"
			break
		for s: Array in SPELL:
			if w.substr(i, s[0].length()) == s[0]:
				out += " " + s[1]
				i += s[0].length()
				found = true
				break
		if found: continue
		var c := w[i]
		var after := w.substr(i + 1)
		if c in "aeiouy":
			if c == "e" and after == "" and vowels > 1: pass
			elif c == "y" and i == 0: out += " y"
			elif c == "y" and after == "": out += " iy" if vowels > 1 else " ay"
			elif after == "" and c in "ou": out += " " + LONG[c]
			elif after == "" and c == "a": out += " ah"
			elif after == "" and c == "i": out += " iy"
			elif after.length() >= 2 and not after[0] in "aeiouyx" and after[1] in "eiy": out += " " + LONG[c]         # o-k-e, a-k-e
			else: out += " " + SHORT[c]
		elif c == "c": out += " s" if after != "" and after[0] in "eiy" else " k"
		elif i > 0 and w[i - 1] == c: pass
		else: out += " " + LETTERS.get(c, "")
		i += 1
	return out


# =====================================================================  from sounds to a voice

## Writes a spoken line into the open score as one take. Returns the seconds it lasts. options: size (formants, 1 = Robin, 1.12 a small person), base (Hz), at, db, keep (do not start a take), dull (0..1 heard from far)
static func speak(s: Score, words: String, mood := "calm", options := {}) -> float:
	var line := _Line.new()
	line.s = s
	line.m = MOODS.get(mood, MOODS.calm)
	line.size = options.get("size", 1.0)
	line.base = options.get("base", BASE)
	line.mood = mood
	line.write(words)
	var at: float = options.get("at", 0.0)
	if not options.get("keep", false): s.take(line.t + 0.12, {"room": options.get("room", 0.05)})
	var o := ROBIN.duplicate()
	for k: String in ["f5", "f6"]: o[k] *= line.size
	if options.has("dull"):
		o.dark = 300.0
		o.bright = 1500.0
	if mood == "baby_talk": o.vib = 0.010
	o.merge(options.get("throat", {}), true)
	s.throat(at, line.t + 0.1, options.get("db", 0.0) + line.m[7], o, s.frames(line.keys))
	return line.t


class _Line:
	var s: Score
	var m: Array
	var mood := ""
	var size := 1.0
	var base := 172.0
	var t := 0.03
	var keys := PackedFloat32Array()
	var tone := 0.0                              ## half tones above the base at this moment
	var from := 0.0
	var ends := 1.0

	## time, pitch, voice, breath, tense, f1..f4, rough, hiss, hiss Hz, hiss width, nose, trill, wide, gain
	func key(at: float, voice: float, breath: float, f1: float, f2: float, f3: float, f4: float, hiss := 0.0, hz := 5000.0, width := 3000.0, nose := 0.0, wide := 1.0) -> void:
		var last := keys[keys.size() - 17] if not keys.is_empty() else -1.0
		keys.append(maxf(at, last + 0.0004))
		keys.append(base * m[0] * pow(2.0, tone / 12.0))
		keys.append(voice * m[3])
		keys.append(breath + voice * m[4])
		keys.append(clampf(m[5] + tone * 0.012, 0.05, 1.0))
		keys.append(f1 * size)
		keys.append(f2 * size)
		keys.append(f3 * size)
		keys.append(f4 * size)
		keys.append(m[6])
		keys.append(hiss)
		keys.append(hz)
		keys.append(width)
		keys.append(nose)
		keys.append(0.0)
		keys.append(wide)
		keys.append(1.0)

	func write(text: String) -> void:
		var r := s.rng
		key(0.0, 0, 0, 500, 1500, 2600, 3600)
		if text.length() > 24 or r.randf() < 0.4:           # takes a breath first
			key(0.05, 0, 0.30, 520, 1550, 2650, 3650)
			key(0.20, 0, 0.42, 560, 1600, 2700, 3650)
			key(0.27, 0, 0.0, 500, 1500, 2600, 3600)
			t = 0.29
		var parts := []                          # phrases, each ends with a sign
		var phrase := []
		for raw in text.replace("...", " ... ").split(" ", false):
			var word := raw.strip_edges()
			var end := ""
			while word != "" and word.right(1) in ".,!?;:-~\"')": 
				if end == "" or word.right(1) in "!?": end = word.right(1)
				word = word.left(-1)
			word = word.lstrip("\"'(-*").replace("*", "").replace("'", "")
			if word != "": phrase.append(word)
			if end != "" and end not in "\"')" and not phrase.is_empty():
				parts.append([phrase, end])
				phrase = []
		if not phrase.is_empty(): parts.append([phrase, "."])
		for i in parts.size():
			_phrase(parts[i][0], parts[i][1], i == parts.size() - 1)
		key(t + 0.05, 0, 0, 450, 1400, 2600, 3600)

	func _phrase(words: Array, sign_: String, is_last: bool) -> void:
		var r := s.rng
		var list := []                           # syllable by syllable: [sounds, stressed, clear]
		for w: String in words:
			var known := w.to_upper() == w and w.to_lower() != w or KNOWN.has(w.to_lower()) and w.length() <= 3
			var p: PackedStringArray = MakeVoice.sounds(w, known, r)
			var one := PackedStringArray()
			var first := true
			for i in p.size():
				one.append(p[i])
				var vowel := VOWELS.has(p[i])
				var more := false
				for j in range(i + 1, p.size()): more = more or VOWELS.has(p[j])
				if vowel and more and not (i + 2 < p.size() and not VOWELS.has(p[i + 1]) and not VOWELS.has(p[i + 2])) or i == p.size() - 1:
					list.append([one, first and (known or r.randf() < 0.62), known])
					one = PackedStringArray()
					first = false
		var n := list.size()
		var range_: float = m[1] * (1.3 if sign_ == "!" else 1.0)
		var tones := PackedFloat32Array()        # the melody has one point for each syllable and runs smoothly through all of them
		for i in n:
			var u := i / maxf(n - 1.0, 1.0)
			var line := lerpf(range_ * (0.35 if sign_ != "!" else 0.55), -range_ * 0.42, u)
			tones.append(line + (range_ * r.randf_range(0.3, 0.75) if list[i][1] else r.randf_range(-0.6, 0.3)) + (range_ * 0.3 if list[i][2] and list[i][1] else 0.0))
		for i in range(1, n - 1):
			if not list[i][1]: tones[i] = lerpf(tones[i], (tones[i - 1] + tones[i + 1]) * 0.5, 0.6)
		for i in n:
			var before := lerpf(tones[i], tones[i - 1], 0.5) if i > 0 else tones[i] - range_ * 0.15
			var after := lerpf(tones[i], tones[i + 1], 0.5) if i < n - 1 else 0.0
			var long := 1.0
			if i == n - 1:                       # the last syllable carries the sign
				long = 1.6
				match sign_:
					"?": after = tones[i] + range_ * 1.0
					"!": after = tones[i] - range_ * 1.1
					",", "-", ";", ":": after = tones[i] + range_ * 0.2
					"~": after = tones[i] + range_ * 0.45
					_: after = minf(tones[i] - range_ * 0.6, -range_ * 0.6)
			elif i == n - 2: long = 1.12
			if list[i][1]: long *= 1.25
			_syllable(list[i][0], before, tones[i], after, long, list[i][1], list[i][2])
		var rest: float = {",": 0.13, "?": 0.26, "!": 0.22, "-": 0.18, ";": 0.2, ":": 0.2}.get(sign_, 0.30)
		if not is_last:
			key(t + 0.03, 0, 0.25, 500, 1500, 2600, 3600)
			key(t + rest * 0.5, 0, 0.0, 500, 1500, 2600, 3600)
			key(t + rest * 0.8, 0, 0.5 if rest > 0.2 else 0.1, 550, 1500, 2600, 3600)          # breathes in
			t += rest

	func _syllable(list: PackedStringArray, before: float, peak: float, after: float, long: float, stressed: bool, clear: bool) -> void:
		var speed: float = 4.7 / m[2]
		var strong := (1.0 if stressed else 0.74) * (1.0 if clear else 0.86) * s.near(1.0, 0.06)
		var reached := false
		tone = before
		for i in list.size():
			var p := list[i]
			if VOWELS.has(p):
				var v: Array = VOWELS[p]
				var d: float = v[8] * long * speed * s.near(1.0, 0.13)
				if mood == "baby_talk" and stressed: d *= 1.35
				var bend := (0.0 if stressed else 0.25) + (0.0 if clear else 0.12)            # vowels without stress are lazy
				var nose := 0.0 if clear else 0.12
				key(t + minf(0.03, d * 0.25), strong * 0.93, 0.04, lerpf(v[0], 520, bend), lerpf(v[1], 1400, bend), v[2], v[3], 0, 5000, 3000, nose)
				tone = peak
				key(t + d * 0.45, strong, 0.03, lerpf(v[0] * 0.6 + v[4] * 0.4, 520, bend), lerpf(v[1] * 0.6 + v[5] * 0.4, 1400, bend), v[2], v[3], 0, 5000, 3000, nose)
				tone = lerpf(peak, after, 0.7)
				key(t + d - minf(0.03, d * 0.25), strong * 0.8, 0.07, lerpf(v[4], 520, bend), lerpf(v[5], 1400, bend), v[6], v[7], 0, 5000, 3000, nose)
				tone = after
				t += d
				reached = true
			else: _other(p, speed, strong, list[i + 1] if i + 1 < list.size() else "", reached, clear)

	func _other(p: String, speed: float, strong: float, next: String, closing: bool, clear: bool) -> void:
		if not OTHERS.has(p): return
		var c: Array = OTHERS[p]
		var sharp := 1.0 if clear else 0.5
		var d: float = c[5] * lerpf(1.0, speed, 0.6) * s.near(1.0, 0.1)
		var v: Array = VOWELS.get(next, [])
		match c[0]:
			"n":
				key(t + 0.012, c[4] * strong, 0.0, c[1], c[2], c[3], 3500, 0, 5000, 3000, 1.0, 1.6)
				key(t + d - 0.008, c[4] * strong, 0.0, c[1], c[2], c[3], 3500, 0, 5000, 3000, 0.9, 1.6)
				t += d
			"g":
				key(t + d * 0.35, c[4] * strong, 0.0, c[1], c[2], c[3], 3450)
				key(t + d * 0.6, c[4] * strong, 0.0, c[1], c[2], c[3], 3450)
				t += d
			"s":
				var voiced: bool = c[4] > 0.0
				key(t + 0.007, 0.13 if voiced else 0.0, 0.0, c[1], c[2], c[3], 3500)
				key(t + d - 0.006, 0.10 if voiced else 0.0, 0.0, c[1], c[2], c[3], 3500, 0.0, c[7], c[8])
				t += d
				if closing and next == "":       # a last t or k is often swallowed
					key(t + 0.004, 0, 0.1, c[1], c[2], c[3], 3500, c[6] * 0.35, c[7], c[8])
					t += 0.02
					return
				key(t + 0.001, 0.0, 0.0, c[1] * 1.3, c[2], c[3], 3500, c[6] * sharp, c[7], c[8])
				key(t + (0.008 if voiced else 0.012), 0.35 if voiced else 0.0, 0.5, c[1] * 1.5, c[2], c[3], 3500, c[6] * 0.35, c[7], c[8])
				t += 0.010
				if not voiced:                   # breath before the voice starts
					var h: float = 0.036 * speed
					key(t + h, 0.1, 1.1, (v[0] if not v.is_empty() else 500), (v[1] if not v.is_empty() else 1500), 2600, 3600, 0.0, c[7], c[8])
					t += h
			"f":
				key(t + 0.018, c[4] * strong, 0.05, c[1], c[2], c[3], 3500, c[6] * strong * sharp, c[7], c[8])
				key(t + d - 0.014, c[4] * strong, 0.05, c[1], c[2], c[3], 3500, c[6] * strong * sharp, c[7], c[8])
				t += d
				key(t + 0.004, c[4] * 0.5, 0.05, c[1], c[2], c[3], 3500, 0.0, c[7], c[8])
			"h":
				var f: Array = v if not v.is_empty() else [500, 1500, 2600, 3600]
				key(t + 0.014, 0.05, 1.5, f[0], f[1], f[2], f[3], 0, 5000, 3000, 0, 1.4)
				key(t + d, 0.25, 1.0, f[0], f[1], f[2], f[3], 0, 5000, 3000, 0, 1.2)
				t += d


# =====================================================================  sounds without words

## The same throat as in speech, but calmer, because long tones show every tremble
const YOU := {"glide": 0.03, "mouth_glide": 0.03, "jitter": 0.006, "shimmer": 0.05, "drift": 0.012, "vib_hz": 5.1, "vib": 0.004, "w1": 98.0, "w2": 135.0, "w3": 215.0, "w4": 330.0, "f5": 4450.0, "w5": 420.0, "f6": 5700.0, "w6": 600.0,
	"dark": 210.0, "bright": 2900.0, "breath_hz": 1900.0, "oq_tense": 0.50, "oq_soft": 0.84, "leak": 0.10}


static func noise(s: Score, of: String) -> void:
	match of:
		"sigh":
			s.take(1.7, {"room": 0.12})
			s.voice(0.0, 1.65, 0.0, YOU, {"pitch": [0, 240, 0.5, 250, 0.7, 235, 1.6, 170], "voice": [0, 0, 0.55, 0, 0.66, 0.07, 0.95, 0.03, 1.1, 0], "breath": [0, 0, 0.12, 0.7, 0.36, 0.9, 0.46, 0.05, 0.56, 0.05, 0.68, 2.4, 1.0, 1.7, 1.62, 0], "tense": 0.12,
				"f1": [0, 420, 0.4, 520, 0.6, 760, 1.6, 560], "f2": [0, 1700, 0.4, 1600, 0.6, 1300, 1.6, 1200], "f3": 2600, "f4": 3600, "wide": 1.5})
		"gasp":
			s.take(0.6, {"room": 0.12})
			s.voice(0.0, 0.55, 0.0, YOU, {"pitch": [0, 330, 0.3, 520], "voice": [0, 0, 0.03, 0.10, 0.2, 0.05, 0.3, 0], "breath": [0, 0, 0.03, 2.2, 0.2, 2.4, 0.36, 0.3, 0.5, 0], "tense": 0.2, "f1": [0, 560, 0.3, 780], "f2": [0, 1500, 0.3, 1750], "f3": 2700, "f4": 3700, "wide": 1.4})
		"laugh", "giggle":
			var small := of == "giggle"
			var n := s.rng.randi_range(4, 6)
			var gap := 0.17 if small else 0.205
			s.take(n * gap + 0.45, {"room": 0.12})
			var base := (300.0 if small else 215.0) * s.near(1.0, 0.06)
			var c := {"pitch": [], "voice": [0, 0], "breath": [0, 0], "f1": 620 if small else 740, "f2": 1650 if small else 1380, "f3": 2650, "f4": 3600, "tense": 0.42}
			for i in n:
				var t := 0.03 + i * gap * s.near(1.0, 0.05)
				var p := base * lerpf(1.25, 0.82, i / float(n - 1)) * s.near(1.0, 0.04)
				var g := (1.0 - 0.11 * i) * s.r(0.8, 1.0)
				c.pitch.append_array([t, p * 1.05, t + 0.07, p * 1.12, t + gap * 0.8, p * 0.9])
				c.voice.append_array([t, 0.0, t + 0.028, g, t + 0.075, g * 0.7, t + 0.11, 0.03])
				c.breath.append_array([t, 1.5 * g, t + 0.03, 0.4, t + 0.09, 0.6, t + gap - 0.015, 1.2 * g])
			var e: float = n * gap + 0.05
			c.breath.append_array([e, 0.4, e + 0.1, 1.2, e + 0.32, 0])
			s.voice(0.0, e + 0.36, 0.0, YOU, c)
		"yawn":
			s.take(3.4, {"room": 0.12})
			s.voice(0.0, 1.0, -12.0, YOU, {"pitch": 220, "voice": 0.0, "breath": [0, 0, 0.3, 0.8, 0.8, 1.3, 0.98, 0], "f1": [0, 380, 0.8, 700], "f2": [0, 1700, 0.8, 1300], "f3": 2600, "f4": 3600, "wide": 1.3})            # a long breath in, the mouth opens
			var y := s.near(1.0, 0.08)           # from ah to oh to mm
			s.voice(1.0, 2.2, 0.0, YOU, {"pitch": [0, 196 * y, 0.3, 232 * y, 0.8, 222 * y, 1.5, 160 * y, 2.1, 128 * y], "voice": [0, 0, 0.35, 0.6, 0.9, 0.7, 1.6, 0.35, 2.05, 0], "breath": [0, 0.6, 0.4, 0.5, 1.2, 0.7, 1.8, 0.8, 2.15, 0], "tense": [0, 0.05, 0.6, 0.18, 1.4, 0.05, 2.1, 0.0],
				"f1": [0, 600, 0.5, 760, 1.2, 600, 1.7, 420, 2.1, 300], "f2": [0, 1250, 0.5, 1220, 1.2, 1000, 1.7, 850, 2.1, 900], "f3": 2600, "f4": 3500, "nose": [0, 0, 1.7, 0, 2.05, 1.0]})
		"snore":                                 # in with a rattle, out with a puff
			s.take(4.2, {"room": 0.12, "fade_out": 0.1})
			var g := [0, 0, 0.35, 0.6, 1.0, 1, 1.35, 0.8, 1.5, 0]
			s.air(0.0, 1.55, 0.0, {"kind": Score.PULSES, "jitter": 0.15, "power": 0.6, "burst": 0.003, "click": 0.7, "a": [Score.LOW, 1.2], "gust": 5.0, "body": [[330, 330, 0.8], [620, 420, 0.8], [1250, 620, 0.7], [2400, 900, 0.4]]}, {"rate": [0, 44, 0.8, 62, 1.5, 42], "fa": 3000, "gust": 0.35, "dry": 0.3, "gain": g})
			s.air(0.0, 1.55, -9.0, {"a": [Score.BAND, 1.2], "gust": 9.0}, {"fa": [0, 900, 0.8, 1700, 1.5, 900], "gust": 0.3, "gain": g})
			s.air(2.05, 1.5, -15.0, {"a": [Score.BAND, 1.1], "gust": 5.0}, {"fa": [0, 700, 0.3, 520, 1.5, 420], "gust": 0.2, "gain": [0, 0, 0.12, 1, 0.6, 0.6, 1.45, 0]})      # pfff
		"hum":                                   # a little tune while cooking
			var tune: Array = [[0, 0.38], [4, 0.38], [7, 0.55], [5, 0.2], [4, 0.36], [2, 0.36], [0, 0.75]] if s.turn % 2 == 0 else [[7, 0.4], [9, 0.2], [7, 0.4], [4, 0.6], [5, 0.2], [2, 0.4], [0, 0.8]]
			var long := 0.1
			for n: Array in tune: long += n[1]
			s.take(long + 0.1, {"room": 0.12})
			var c := {"pitch": [], "voice": [], "breath": 0.1, "tense": 0.25, "f1": 290, "f2": 1050, "f3": 2300, "f4": 3400, "nose": 1.0, "wide": 1.5}
			var t := 0.02
			for n: Array in tune:
				var p := 196.0 * pow(2.0, (n[0] + s.r(-0.15, 0.15)) / 12.0)
				c.pitch.append_array([t, p * 0.985, t + 0.05, p, t + n[1] - 0.05, p])
				c.voice.append_array([t, 0.35, t + 0.06, 1.0, t + n[1] - 0.07, 0.8])
				t += n[1]
			c.voice.append_array([t, 0.0])
			var o := YOU.duplicate()
			o.vib = 0.006
			s.voice(0.0, long + 0.05, 0.0, o, c)
		"cough":
			s.take(0.95, {"room": 0.15})
			for i in 2:
				var t := 0.01 + i * 0.42
				s.voice(t, 0.34, -2.0 * i, YOU, {"pitch": [0, 190, 0.08, 150, 0.3, 110], "voice": [0, 0, 0.006, 0.8, 0.06, 0.5, 0.2, 0], "breath": [0, 0, 0.005, 3.5, 0.06, 2.0, 0.16, 1.0, 0.32, 0], "tense": 0.7, "rough": 0.8, "f1": 720, "f2": 1350, "f3": 2500, "f4": 3500, "wide": 1.4})
		"sneeze":
			s.take(1.25, {"room": 0.2})
			s.voice(0.0, 0.5, -6.0, YOU, {"pitch": [0, 230, 0.4, 330], "voice": [0, 0, 0.1, 0.3, 0.3, 0.4, 0.42, 0], "breath": [0, 0, 0.1, 1.8, 0.35, 2.0, 0.45, 0], "tense": 0.3, "f1": 700, "f2": 1400, "f3": 2600, "f4": 3600})
			s.voice(0.55, 0.6, 0.0, YOU, {"pitch": [0, 340, 0.12, 280, 0.45, 150], "voice": [0, 0, 0.02, 0, 0.05, 0.8, 0.2, 0.7, 0.42, 0], "breath": [0, 1, 0.05, 2.0, 0.3, 1.0, 0.55, 0], "hiss": [0, 0, 0.004, 2.2, 0.05, 1.2, 0.1, 0], "hiss_hz": 3600, "hiss_width": 3000, "tense": 0.8, "f1": [0, 350, 0.06, 420, 0.4, 380], "f2": [0, 1800, 0.06, 1100, 0.4, 950], "f3": 2500, "f4": 3500})
		"pss":                                   # pspspsps, the oldest word that cats and people share
			s.take(1.45, {"room": 0.12})
			for i in 6:                          # pspsps, pspsps
				var t := 0.01 + i * 0.165 * s.near(1.0, 0.04) + (0.28 if i > 2 else 0.0)
				var l := 0.135 if i % 3 < 2 else 0.20
				var g := [0, 0, 0.014, 0.6, 0.05, 1, l - 0.04, 0.8, l, 0]
				var db := -1.0 * (i % 3)
				s.air(t, 0.03, -13.0, {"a": [Score.LOW, 1.2], "glide": 0.0006}, {"fa": 1200, "gain": [0, 1, 0.006, 0.4, 0.028, 0]})        # the lips open
				s.air(t, l, db, {"a": [Score.BAND, 0.30], "glide": 0.003, "gust": 9.0}, {"fa": [0, 5000, 0.04, s.near(6000, 0.03), l, 5700], "gust": 0.15, "gain": g})
				s.air(t, l, -4.0 + db, {"a": [Score.BAND, 0.4], "glide": 0.003}, {"fa": s.near(8000, 0.03), "gain": g})
				s.air(t, l, -15.0 + db, {"a": [Score.BAND, 0.7], "glide": 0.003}, {"fa": 3300, "gain": g})
		"kiss":
			s.take(0.75, {"room": 0.1})
			for i in 3:
				var t := 0.01 + i * 0.2
				s.air(t, 0.07, 0.0, {"kind": Score.GRAINS, "burst": 0.002, "power": 1.3, "a": [Score.BAND, 0.6]}, {"fa": [0, 1500, 0.05, 3100], "rate": 900, "gain": [0, 0, 0.02, 0.7, 0.045, 1, 0.06, 0]})
				MakeHouse.click(s, t + 0.05, -3.0, 2300.0, 0.003)
		"tut":
			s.take(0.7, {"room": 0.12})
			for i in 3:
				var t := 0.004 + i * 0.2 * s.near(1.0, 0.04)
				s.hit(t, s.tones([[1450, 260, 1.0], [2600, 380, 0.8], [4300, 560, 0.5], [780, 200, 0.4]]), 1.0 - 0.15 * i, s.near(1.0, 0.03), 0.0, 0.0002)
				MakeHouse.click(s, t, -3.0, 2800.0, 0.004)
			s.ring(0.0)


## Voices in a box: two people who talk on television, heard as a murmur.
static func tv(s: Score, _of: String) -> void:
	s.take(16.0, {"loop": 1.0, "room": 0.25, "rumble": 120.0})
	var t := 0.1
	var turn := 0
	while t < 15.5:
		var words := ""
		for i in s.rng.randi_range(5, 11): words += "blah" + ("," if s.r(0.0, 1.0) < 0.12 else "") + " "
		var who: Dictionary = [{"size": 0.90, "base": 112.0}, {"size": 1.13, "base": 208.0}][turn % 2]
		t += speak(s, words.strip_edges() + ["." , "?", "!"][s.rng.randi_range(0, 2)], ["calm", "happy", "phone"][s.rng.randi_range(0, 2)], {"size": who.size, "base": who.base, "at": t, "keep": true, "dull": 1.0, "db": s.r(-3.0, 0.0)}) + s.r(0.1, 0.5)
		turn += 1 if s.r(0.0, 1.0) < 0.7 else 0
	s.air(0.0, 17.0, -24.0, {"a": [Score.LOW, 1.3], "gust": 0.8}, {"fa": 1200, "gust": 0.4})


## A line for the tests. of: mood|words|throat values
static func line(s: Score, of: String) -> void:
	var p := of.split("|")
	var o := {}
	for one in (p[2].split(";", false) if p.size() > 2 else PackedStringArray()): o[one.get_slice("=", 0)] = one.get_slice("=", 1).to_float()
	speak(s, p[1].replace("_", " ").replace("+", ","), p[0], {"throat": o, "room": o.get("room", 0.05)})
