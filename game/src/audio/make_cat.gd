class_name MakeCat
extends RefCounted
## What the body of the cat does: paws, claws, bell, tongue, teeth and the purr. The voice is in make_meow.gd.

## A soft pad on a floor. tones: what the floor answers [Hz, fade, strength], pad: the skin on it [Hz, damping, seconds, dB], grain: crackle of the floor itself [Hz, per second, dB] or nothing
const PAD := {
	"wood": {"tones": [[104, 46, 0.8], [168, 56, 1.0], [262, 72, 0.95], [405, 95, 0.8], [640, 130, 0.55], [980, 185, 0.35], [1450, 270, 0.2]], "pad": [1050, 1.3, 0.034, -6.0]},
	"tile": {"tones": [[135, 105, 1.0], [290, 150, 0.5], [820, 260, 0.25]], "pad": [2300, 1.1, 0.022, -5.0]},
	"stone": {"tones": [[125, 100, 1.0], [260, 150, 0.5], [700, 260, 0.2]], "pad": [2100, 1.1, 0.024, -5.0]},
	"glass": {"tones": [[210, 70, 1.0], [540, 90, 0.5], [1250, 90, 0.2]], "pad": [2600, 1.1, 0.020, -6.0]},
	"ceramic": {"tones": [[230, 90, 1.0], [640, 120, 0.5], [1500, 160, 0.2]], "pad": [2500, 1.1, 0.020, -6.0]},
	"metal": {"tones": [[182, 13, 0.6], [296, 16, 1.0], [470, 20, 0.7], [742, 26, 0.4], [1180, 36, 0.2]], "pad": [2200, 1.1, 0.022, -9.0]},
	"plastic": {"tones": [[150, 60, 1.0], [270, 75, 0.9], [480, 100, 0.5], [860, 150, 0.25]], "pad": [1900, 1.1, 0.024, -8.0]},
	"carpet": {"tones": [[78, 85, 1.0], [132, 115, 0.6]], "pad": [780, 1.4, 0.050, -3.0]},
	"fabric": {"tones": [[66, 80, 1.0], [112, 105, 0.6]], "pad": [1250, 1.4, 0.070, -2.0]},
	"paper": {"tones": [[120, 100, 0.8], [230, 140, 0.5]], "pad": [1900, 1.1, 0.030, -6.0], "grain": [3300, 260, 2.0]},
	"plant": {"tones": [[82, 95, 1.0], [150, 130, 0.5]], "pad": [1400, 1.3, 0.040, -5.0], "grain": [2500, 420, 3.0]},
	"skin": {"tones": [[74, 90, 1.0], [130, 120, 0.5]], "pad": [900, 1.4, 0.050, -3.0]},
	"snow": {"tones": [[90, 120, 0.6]], "pad": [1300, 1.3, 0.050, -4.0], "grain": [2300, 900, 6.0]},
	"water": {"tones": [[110, 90, 0.5]], "pad": [1500, 1.1, 0.050, 3.0]},
}


static func _pad(s: Score, on: String, at: float, long: float, heavy: float) -> void:
	var p: Dictionary = PAD[on]
	var set_ := MakeMatter.thick(s, p.tones, 1.0 - 0.12 * heavy, 3 if on != "metal" else 1, 0.14)
	var dull := lerpf(650.0, 1300.0, heavy)
	s.hit(at + 0.003, set_, 1.0, 1.0, dull, s.r(0.005, 0.009) * (1.0 - 0.5 * heavy))
	s.hit(at + s.r(0.016, 0.030), set_, s.r(0.25, 0.5), s.near(1.06, 0.05), dull, 0.006)                # heel, then toes
	s.ring(0.0)
	var a: Array = p.pad
	var t: float = a[2] * s.near(1.0, 0.25)
	s.air(at, t * 2.4, a[3], {"a": [Score.BAND, a[1]], "gust": 60.0}, {"fa": s.near(a[0], 0.2), "gust": 0.35, "gain": [0, 0, 0.004, 1, t, 0.35, t * 2.3, 0]})
	if p.has("grain"):
		var g: Array = p.grain
		s.air(at, long, g[2], {"kind": Score.GRAINS, "burst": 0.0022, "click": 0.3, "power": 2.2, "a": [Score.BAND, 1.0]}, {"fa": s.near(g[0], 0.15), "rate": g[1], "gain": [0, 0, 0.008, 1, long * 0.5, 0.5, long, 0]})


static func step(s: Score, on: String) -> void:
	s.take(0.30 if on == "metal" else 0.20, {"room": 0.25})
	_pad(s, on, 0.0, 0.12, 0.0)


## All paws come down: two beats, front and back.
static func land(s: Score, on: String) -> void:
	s.take(0.5 if on == "metal" else 0.34, {"room": 0.28})
	_pad(s, on, 0.0, 0.16, 0.7)
	_pad(s, on, s.r(0.045, 0.075), 0.2, 1.0)
	if on in ["wood", "tile", "stone", "metal", "glass", "ceramic", "plastic"]:
		s.hit(s.r(0.0, 0.01), _claw_tones(s, on), 1.0, 1.0, 0.0, 0.0001)
		s.hit(s.r(0.05, 0.08), _claw_tones(s, on), 0.7, 1.0, 0.0, 0.0001)
		s.ring(-15.0)


static func _claw_tones(s: Score, on: String) -> int:
	var f: float = {"wood": 1500.0, "tile": 2700.0, "stone": 2400.0, "metal": 1900.0, "glass": 3100.0, "ceramic": 2900.0, "plastic": 1700.0}.get(on, 1500.0)
	var fade := 90.0 if on in ["metal", "glass"] else 430.0
	return s.tones([[s.near(f, 0.12), fade, 0.9], [s.near(f * 1.7, 0.12), fade * 1.25, 1.0], [s.near(f * 2.5, 0.12), fade * 1.6, 0.7], [s.near(f * 3.7, 0.12), fade * 2.1, 0.4], [s.near(f * 0.32, 0.12), 190, 0.45]])


## Claws that touch a hard floor while the cat runs.
static func tick(s: Score, on: String) -> void:
	s.take(0.10, {"room": 0.3})
	for i in s.rng.randi_range(1, 4): s.hit(0.001 + pow(s.r(0.0, 1.0), 1.5) * 0.022, _claw_tones(s, on), s.r(0.3, 1.0), 1.0, 0.0, 0.00012)
	s.ring(0.0)
	s.air(0.0, 0.03, -10.0, {"kind": Score.GRAINS, "burst": 0.0008, "power": 1.5, "a": [Score.HIGH, 1.2]}, {"fa": 2600, "rate": 420, "gain": [0, 1, 0.028, 0]})


## The cat runs but does not get anywhere: claws scrabble, pads squeak.
static func skid(s: Score, on: String) -> void:
	var long := s.r(0.42, 0.6)
	s.take(long, {"room": 0.25})
	if on == "soft":
		s.air(0.0, long, 0.0, {"a": [Score.BAND, 1.3], "gust": 22.0}, {"fa": [0, 1500, long, 800], "gust": 0.5, "gain": [0, 0, 0.03, 1, long * 0.5, 0.6, long, 0]})
		s.air(0.0, long, -4.0, {"kind": Score.GRAINS, "burst": 0.003, "power": 1.6, "a": [Score.BAND, 1.1]}, {"fa": 2300, "rate": 240, "gain": [0, 0, 0.03, 1, long, 0]})
		return
	var t := 0.004
	while t < long - 0.08:
		s.hit(t, _claw_tones(s, "wood" if on == "hard" else "tile"), s.r(0.25, 1.0) * (1.0 - 0.6 * t / long), 1.0, 0.0, 0.0001)
		t += s.r(0.006, 0.040)
	s.ring(0.0)
	s.air(0.0, long, -5.0, {"kind": Score.GRAINS, "burst": 0.0012, "click": 0.4, "power": 1.5, "a": [Score.BAND, 1.0], "gust": 26.0, "body": [[420, 90, 0.5], [860, 130, 0.6], [1650, 260, 0.6], [2900, 420, 0.5]]},
		{"fa": [0, 3100, long, 2000], "rate": [0, 700, long, 320], "gust": 0.6, "dry": 0.7, "body": 0.6, "gain": [0, 0, 0.02, 1, long * 0.6, 0.6, long, 0]})
	s.air(0.02, long * 0.7, -13.0, {"kind": Score.PULSES, "jitter": 0.12, "power": 0.5, "a": [Score.BAND, 0.25]}, {"rate": [0, 640, long * 0.6, 420], "fa": [0, 1500, long * 0.6, 1100], "gain": [0, 0, 0.05, 1, long * 0.6, 0]})


# =====================================================================  claws in something

## One pull of the claws, about 0.3 s. Threads jump over the claws, one after the other.
static func claw(s: Score, on: String) -> void:
	var long := s.r(0.24, 0.40)
	s.take(long + 0.08, {"room": 0.18})
	# [thread pops per second, their Hz, seconds each lasts, body, dB of the rush below]
	var k: Array = {
		"fabric": [230, 1500, 0.0028, [[118, 70, 0.8], [215, 90, 0.6], [420, 140, 0.4]], -7.0], "carpet": [260, 1150, 0.0030, [[90, 90, 0.8], [180, 120, 0.4]], -5.0],
		"wood": [420, 2300, 0.0011, [[260, 80, 0.7], [520, 110, 0.9], [980, 160, 0.8], [1700, 230, 0.6], [2900, 340, 0.4]], -9.0], "paper": [340, 2100, 0.0020, [[170, 80, 0.9], [340, 110, 0.8], [700, 170, 0.5]], -5.0],
		"plant": [380, 2000, 0.0022, [[210, 100, 0.7], [450, 150, 0.6], [900, 220, 0.4]], -6.0], "metal": [520, 3600, 0.0008, [[640, 22, 0.5], [1380, 30, 0.7], [2450, 40, 0.8], [3900, 60, 0.6]], -12.0],
		"tile": [380, 4200, 0.0007, [[1900, 260, 0.7], [3300, 380, 0.8], [5200, 520, 0.5]], -8.0], "stone": [420, 3500, 0.0009, [[1500, 260, 0.7], [2700, 380, 0.8]], -7.0],
		"glass": [300, 5200, 0.0006, [[2300, 120, 0.7], [4100, 160, 0.8]], -10.0], "ceramic": [330, 4600, 0.0007, [[1900, 200, 0.7], [3600, 260, 0.8]], -9.0],
		"plastic": [360, 2500, 0.0012, [[310, 90, 0.8], [690, 130, 0.8], [1500, 210, 0.6]], -8.0], "skin": [200, 900, 0.0030, [[90, 90, 0.8]], -3.0]}[on]
	if on in ["fabric", "carpet"]:               # threads jump over the claws row by row, it nearly zips
		s.air(0.0, long, 1.0, {"kind": Score.PULSES, "jitter": 0.24, "power": 0.8, "burst": 0.0010, "click": 1.0, "a": [Score.HIGH, 1.2], "b": [Score.LOW, 1.2], "gust": 17.0}, {"rate": [0, k[0] * 0.35, long * 0.7, k[0] * 1.25, long, k[0] * 0.9], "fa": 700, "fb": [0, k[1] * 1.6, long, k[1] * 3.4], "gust": 0.5,
			"gain": [0, 0, 0.02, 0.6, long * 0.7, 1, long * 0.95, 0.8, long, 0]})
	s.air(0.0, long, 0.0 if not on in ["fabric", "carpet"] else -5.0, {"kind": Score.GRAINS, "burst": k[2], "click": 0.6, "power": 1.5, "a": [Score.BAND, 1.0], "body": k[3], "gust": 19.0},
		{"fa": [0, k[1] * s.r(0.7, 0.85), long, k[1] * s.r(1.15, 1.4)], "rate": [0, k[0] * 0.6, long * 0.7, k[0] * 1.5, long, k[0]], "gust": 0.45, "dry": 1.0, "body": 0.7,
		"gain": [0, 0, 0.025, 0.7, long * 0.75, 1, long, 0]})
	s.air(0.0, long, k[4], {"a": [Score.BAND, 1.3], "gust": 24.0}, {"fa": k[1] * 0.8, "gust": 0.4, "gain": [0, 0, 0.03, 1, long * 0.8, 0.8, long, 0]})


static func jump(s: Score, of: String) -> void:
	s.take(0.32, {"room": 0.2})
	if of == "off":                              # paws push off, fur moves the air
		_pad(s, "wood", 0.0, 0.1, 0.4)
		s.air(0.02, 0.26, -9.0, {"a": [Score.BAND, 1.3]}, {"fa": [0, 500, 0.12, 1100, 0.26, 600], "gain": [0, 0, 0.09, 1, 0.25, 0]})
	else:                                        # both hind paws against a wall
		s.hit(0.001, MakeMatter.under(s, "wood", 0.9), 1.0, 1.0, 700.0, 0.004)
		s.hit(s.r(0.02, 0.035), MakeMatter.under(s, "wood", 1.0), 0.6, 1.0, 600.0, 0.004)
		s.ring(0.0)
		s.air(0.0, 0.1, -8.0, {"a": [Score.BAND, 1.2]}, {"fa": 1500, "gain": [0, 0, 0.005, 1, 0.09, 0]})


## The brass bell on the collar: a small ball that knocks around in a slotted shell.
static func bell(s: Score, _of: String) -> void:
	s.take(0.62, {"room": 0.12})
	var f := s.near(3350.0, 0.008)
	var b := s.tones([[f, 15, 1.0], [f * 1.007, 16, 0.75], [f * 1.63, 21, 0.75], [f * 1.641, 22, 0.55], [f * 2.41, 30, 0.6], [f * 2.93, 38, 0.4], [f * 3.62, 52, 0.25], [f * 0.47, 34, 0.14]])
	var t := 0.001
	for i in s.rng.randi_range(4, 9):            # the ball knocks to and fro
		s.hit(t, b, s.r(0.25, 1.0) * pow(0.87, i), 1.0, s.r(5000.0, 14000.0), 0.0001, s.r(0.8, 1.6))
		t += s.r(0.009, 0.048)
	s.ring(0.0)
	s.air(0.0, t, -17.0, {"kind": Score.GRAINS, "burst": 0.0008, "power": 1.4, "a": [Score.HIGH, 1.2]}, {"fa": 5000, "rate": 90, "gain": [0, 1, t, 0]})


# =====================================================================  mouth and tongue

static func mouth(s: Score, of: String) -> void:
	match of:
		"lick":                                  # a rough tongue over fur
			var long := s.r(0.16, 0.23)
			s.take(long + 0.06, {"room": 0.08})
			var g := [0, 0, 0.04, 0.6, long * 0.7, 1, long - 0.02, 0.8, long, 0]
			s.air(0.0, long, 0.0, {"a": [Score.BAND, 1.1], "beat": s.r(58.0, 76.0), "gust": 34.0, "glide": 0.002}, {"fa": [0, 1000, long * 0.75, 2500, long, 2100], "beat": 0.6, "gust": 0.35, "gain": g})        # hooks go through the fur, row by row
			s.air(0.0, long, -5.0, {"a": [Score.BAND, 0.6], "gust": 20.0}, {"fa": [0, 520, long, 1200], "gust": 0.3, "gain": g})                                                          # the open mouth
			_smack(s, 0.0, -9.0)
			_smack(s, long - 0.012, -1.0)
		"crunch":                                # dry food between small sharp teeth: it cracks, nothing rings
			s.take(0.34, {"room": 0.06})
			var t := 0.002
			for i in s.rng.randi_range(2, 4):
				var g := s.r(0.55, 1.0) * pow(0.86, i)
				s.air(t, 0.08, linear_to_db(g), {"kind": Score.GRAINS, "burst": 0.0004, "click": 1.0, "power": 3.2, "a": [Score.HIGH, 1.3], "b": [Score.LOW, 1.2]}, {"fa": s.r(650.0, 1200.0), "fb": s.r(3800.0, 7000.0), "rate": [0, 1500, 0.012, 650, 0.075, 70], "gain": [0, 1, 0.015, 0.65, 0.075, 0]})
				s.hit(t, MakeMatter.thick(s, [[260, 120, 1.0], [450, 160, 0.9], [780, 230, 0.6]]), g, 1.0, 0.0, 0.0008)
				t += s.r(0.04, 0.095)
			s.ring(-8.0)
			if s.r(0.0, 1.0) < 0.6:              # a piece jumps in the bowl
				s.hit(s.r(0.12, 0.2), MakeMatter.tones(s, "ceramic", 0.85), 1.0, 1.0, 5000.0, 0.0003, 1.5)
				s.ring(-15.0)
		"chew":                                  # wet food
			s.take(0.24, {"room": 0.05})
			_smack(s, 0.0, 0.0)
			_smack(s, s.r(0.05, 0.09), -4.0)
			s.air(0.0, 0.2, -5.0, {"a": [Score.BAND, 0.9], "gust": 45.0, "wobble": 1.2}, {"fa": [0, 600, 0.1, 1500, 0.2, 700], "gust": 0.8, "gain": [0, 0, 0.04, 1, 0.19, 0]})
		"lap":                                   # the tongue pulls up a thread of water
			s.take(0.17, {"room": 0.08})
			_smack(s, 0.0, -5.0)
			s.air(0.014, 0.055, 0.0, {"a": [Score.BAND, 1.2], "gust": 95.0, "glide": 0.001}, {"fa": [0, 1500, 0.05, 3100], "gust": 0.75, "gain": [0, 0, 0.006, 1, 0.022, 0.4, 0.052, 0]})        # the thread of water tears
			s.air(0.03, 0.09, -8.0, {"kind": Score.GRAINS, "burst": 0.0016, "power": 2.0, "a": [Score.BAND, 1.1]}, {"fa": 2600, "rate": 240, "gain": [0, 1, 0.085, 0]})
			s.hit(s.r(0.018, 0.026), s.tones([[s.near(480, 0.2), 85, 1.0], [s.near(830, 0.2), 105, 0.7], [s.near(1350, 0.2), 140, 0.4]]), 1.0, 1.0, 0.0, 0.0018, 1.0, s.r(0.8, 2.0))
			s.ring(-7.0)
		"gulp":
			s.take(0.22, {"room": 0.05})
			s.hit(0.02, s.tones([[s.near(330), 34, 1.0], [s.near(690), 60, 0.4]]), 1.0, 1.0, 0.0, 0.008, 1.0, 5.0)
			s.ring(0.0)
			s.air(0.0, 0.1, -9.0, {"a": [Score.LOW, 1.0]}, {"fa": 900, "gain": [0, 0, 0.02, 1, 0.09, 0]})
		"sniff":
			s.take(0.42, {"room": 0.05})
			var t := 0.0
			for i in s.rng.randi_range(2, 4):
				s.air(t, 0.075, -2.0 * i, {"a": [Score.BAND, 0.8], "b": [Score.HIGH, 1.0]}, {"fa": [0, 2600, 0.07, 3600], "fb": 1100, "gain": [0, 0, 0.012, 1, 0.045, 0.7, 0.07, 0]})
				t += s.r(0.085, 0.12)
		"sneeze":
			s.take(0.4, {"room": 0.12})
			s.air(0.0, 0.1, -12.0, {"a": [Score.BAND, 0.8]}, {"fa": 2300, "gain": [0, 0, 0.08, 1, 0.095, 0]})
			s.air(0.12, 0.2, 0.0, {"a": [Score.BAND, 1.3], "b": [Score.HIGH, 1.0]}, {"fa": [0, 4200, 0.18, 2400], "fb": 900, "gain": [0, 0, 0.006, 1, 0.05, 0.6, 0.18, 0]})
			s.voice(0.12, 0.1, -4.0, MakeMeow.CAT, {"pitch": [0, 1150, 0.09, 700], "voice": [0, 0, 0.01, 1, 0.08, 0], "breath": 1.0, "tense": 0.8, "f1": 900, "f2": 3300, "f3": 5200, "f4": 7600})
		"hairball":                              # everybody in the house knows this one and runs for the rug
			s.take(4.0, {"room": 0.15})
			var t := 0.0
			for i in 6:                          # the belly pumps, air is pressed through a narrow wet throat
				var g := lerpf(-8.0, 0.0, i / 5.0)
				s.voice(t, 0.40, g, MakeMeow.CAT, {"pitch": [0, 92, 0.12, 124, 0.38, 78], "voice": [0, 0, 0.05, 0.30, 0.2, 0.42, 0.36, 0], "breath": [0, 0, 0.05, 2.0, 0.2, 3.0, 0.38, 0], "tense": 0.25, "rough": 1.0,
					"f1": [0, 460, 0.17, 780, 0.38, 480], "f2": [0, 1100, 0.17, 1450, 0.38, 1000], "f3": 3100, "f4": 5400, "wide": 2.0})
				s.air(t + 0.03, 0.34, g - 4.0, {"a": [Score.LOW, 0.9], "gust": 36.0, "wobble": 1.1}, {"fa": 850, "gust": 0.9, "gain": [0, 0, 0.1, 1, 0.32, 0]})
				s.hit(t + 0.17, MakeMatter.under(s, "skin", 0.9), db_to_linear(g), 1.0, 0.0, 0.02)
				_smack(s, t + 0.31, g - 9.0)
				t += lerpf(0.60, 0.44, i / 5.0)
			s.ring(-8.0)
			s.voice(t, 0.75, 3.0, MakeMeow.CAT, {"pitch": [0, 110, 0.2, 210, 0.45, 160, 0.7, 85], "voice": [0, 0, 0.05, 0.4, 0.3, 0.6, 0.7, 0], "breath": [0, 1.0, 0.2, 3.0, 0.5, 2.0, 0.72, 0], "tense": 0.35, "rough": 1.0, "f1": [0, 560, 0.25, 980, 0.7, 620], "f2": [0, 1250, 0.25, 1700, 0.7, 1200], "f3": 3300, "f4": 5600, "wide": 2.0})
			s.air(t + 0.55, 0.45, 0.0, {"a": [Score.LOW, 0.9], "gust": 30.0, "wobble": 1.2}, {"fa": [0, 1900, 0.12, 650], "gust": 0.8, "gain": [0, 0, 0.02, 1, 0.10, 0.4, 0.43, 0]})
			_smack(s, t + 0.56, 0.0)


## A small wet sound of lips and tongue.
static func _smack(s: Score, at: float, db: float) -> void:
	s.air(at, 0.03, db, {"kind": Score.GRAINS, "burst": 0.0012, "click": 0.7, "power": 1.4, "a": [Score.BAND, 0.7]}, {"fa": s.near(2100, 0.3), "rate": 500, "gain": [0, 1, 0.01, 0.6, 0.028, 0]})


# =====================================================================  the rest of the body

static func body(s: Score, of: String) -> void:
	match of:
		"dig":                                   # one stroke through the litter
			var long := s.r(0.30, 0.44)
			s.take(long + 0.42, {"room": 0.25})
			var g := [0, 0, 0.05, 0.7, long * 0.6, 1, long, 0]
			s.air(0.0, long, 0.0, {"kind": Score.GRAINS, "burst": 0.0014, "click": 1.0, "power": 3.0, "a": [Score.BAND, 1.5], "gust": 15.0}, {"fa": [0, 1500, long * 0.6, 2500, long, 1900], "rate": [0, 220, long * 0.5, 560, long, 160], "gust": 0.5, "gain": g})       # stone on stone
			s.air(0.0, long, -8.0, {"a": [Score.BAND, 1.6], "gust": 21.0}, {"fa": 1500, "gust": 0.6, "gain": g})
			s.air(0.0, long + 0.1, -5.0, {"kind": Score.GRAINS, "power": 2.6, "body": [[170, 70, 0.8], [290, 85, 1.0], [480, 110, 0.9], [790, 150, 0.6], [1300, 220, 0.35]]}, {"rate": 120, "dry": 0.0, "gain": [0, 0, 0.05, 1, long, 0.8, long + 0.08, 0]})       # the plastic box
			for i in 22:                         # and it rains back
				s.hit(long * 0.65 + pow(s.r(0.0, 1.0), 1.5) * 0.45, s.tones([[s.r(1200.0, 3000.0), 520, 1.0], [s.r(3000.0, 5200.0), 760, 0.6], [s.r(300.0, 700.0), 260, 0.5]]), pow(s.r(0.2, 1.0), 1.6), 1.0, 0.0, 0.0002)
			s.ring(-7.0)
		"shake":                                 # wet or itchy: the whole coat flaps
			s.take(0.85, {"room": 0.12})
			s.air(0.0, 0.8, 0.0, {"kind": Score.PULSES, "jitter": 0.12, "power": 0.4, "burst": 0.016, "a": [Score.BAND, 1.4]}, {"rate": [0, 13, 0.3, 19, 0.75, 12], "fa": [0, 700, 0.35, 1500, 0.78, 800], "gain": [0, 0, 0.1, 0.9, 0.4, 1, 0.78, 0]})
			s.air(0.0, 0.8, -8.0, {"kind": Score.PULSES, "jitter": 0.15, "power": 0.6, "burst": 0.004, "click": 0.6, "a": [Score.BAND, 1.0]}, {"rate": [0, 26, 0.3, 38, 0.75, 24], "fa": 2300, "gain": [0, 0, 0.1, 1, 0.5, 1, 0.78, 0]})
		"swat":                                  # a quick paw through the air
			s.take(0.16, {"room": 0.05})
			s.air(0.0, 0.15, 0.0, {"a": [Score.BAND, 1.0]}, {"fa": [0, 700, 0.06, 1900, 0.14, 800], "gain": [0, 0, 0.055, 1, 0.14, 0]})
		"tap":                                   # a pad on a thing
			s.take(0.14, {"room": 0.15})
			_pad(s, "plastic", 0.0, 0.08, 0.3)
		"knead":                                 # paws in a blanket, claws catch the threads
			s.take(0.5, {"room": 0.06})
			s.air(0.0, 0.4, 0.0, {"a": [Score.LOW, 1.3], "gust": 12.0}, {"fa": 900, "gust": 0.5, "gain": [0, 0, 0.15, 1, 0.38, 0]})
			s.air(0.2, 0.22, -5.0, {"kind": Score.GRAINS, "burst": 0.002, "power": 1.6, "a": [Score.BAND, 1.0]}, {"fa": 1800, "rate": 90, "gain": [0, 0, 0.05, 1, 0.2, 0]})
		"tail":                                  # a thump of the tail
			s.take(0.25, {"room": 0.15})
			s.hit(0.003, MakeMatter.under(s, "carpet", 1.1), 1.0, 1.0, 380.0, 0.007)
			s.ring(0.0)
			s.air(0.0, 0.12, -9.0, {"a": [Score.LOW, 1.3]}, {"fa": 1400, "gain": [0, 0, 0.008, 1, 0.11, 0]})
		"rustle":                                # fur along a leg or a sofa
			s.take(0.45, {"room": 0.05})
			s.air(0.0, 0.42, 0.0, {"a": [Score.BAND, 1.4], "gust": 16.0}, {"fa": [0, 1300, 0.2, 2100, 0.42, 1500], "gust": 0.5, "gain": [0, 0, 0.12, 1, 0.41, 0]})


## Breathing in and out, 25 beats of the voice box per second in both directions. In is thinner and shorter, out is deeper.
static func purr(s: Score, of: String) -> void:
	var deep := of == "deep"
	s.take(11.0, {"loop": 0.6, "room": 0.08, "rumble": 32.0})
	var g := []
	var rate := []
	var breath := []
	var hz := []
	var tone := []
	var t := 0.0
	while t < 11.6:
		var into := s.r(0.95, 1.2)
		var out := s.r(1.25, 1.6)
		var full := s.r(0.85, 1.1)
		var a := s.r(24.2, 25.4)
		g.append_array([t, 0.05, t + 0.14, 0.45 * full, t + into * 0.55, 0.62 * full, t + into - 0.12, 0.38, t + into, 0.03])
		rate.append_array([t, a, t + into * 0.5, a + 0.8, t + into, a - 0.4])
		breath.append_array([t, 0.05, t + 0.25, 0.8, t + into - 0.2, 1.0, t + into, 0.02])
		hz.append_array([t, 1500, t + into, 2100])
		tone.append_array([t, 1900, t + into, 2300])
		t += into + s.r(0.03, 0.07)
		var b := s.r(26.3, 27.8)
		g.append_array([t, 0.05, t + 0.10, 1.0 * full, t + out * 0.45, 0.9 * full, t + out - 0.25, 0.5, t + out, 0.03])
		rate.append_array([t, b, t + out, b - 2.6])
		breath.append_array([t, 0.03, t + 0.16, 0.7, t + out * 0.6, 0.4, t + out, 0.02])
		hz.append_array([t, 950, t + out, 700])
		tone.append_array([t, 1500, t + out, 1000])
		t += out + s.r(0.04, 0.09)
	var low := 0.86 if deep else 1.0
	s.air(0.0, 11.6, 0.0, {"kind": Score.PULSES, "jitter": 0.09, "power": 0.45, "burst": 0.008, "click": 1.1, "a": [Score.LOW, 1.2], "gust": 5.0,
		"body": [[64 * low, 48, 0.8], [121 * low, 62, 1.0], [208 * low, 88, 0.85], [345 * low, 130, 0.55], [570 * low, 190, 0.38], [920 * low, 290, 0.24], [1480 * low, 460, 0.15], [2350 * low, 700, 0.08]]},
		{"gain": g, "rate": rate, "fa": tone, "gust": 0.25, "dry": 0.06})
	s.air(0.0, 11.6, -12.0, {"kind": Score.PULSES, "jitter": 0.10, "power": 0.5, "burst": 0.012, "a": [Score.BAND, 1.2]}, {"gain": breath, "rate": rate, "fa": hz})
	s.air(0.0, 11.6, -17.0, {"a": [Score.BAND, 1.3], "gust": 6.0}, {"gain": breath, "fa": hz, "gust": 0.3})
