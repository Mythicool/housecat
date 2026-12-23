class_name MakeCat
extends RefCounted
## What the body of the cat does: paws, claws, bell, tongue, teeth and the purr. The voice is in make_meow.gd.

## A soft pad on a floor. tones: what the floor answers [Hz, fade, strength], pad: the skin on it [Hz, damping, seconds, dB], grain: crackle of the floor itself [Hz, per second, dB] or nothing
const PAD := {
	"wood": {"tones": [[78, 30, 1.0], [125, 38, 1.0], [205, 52, 0.7], [330, 80, 0.4], [540, 130, 0.2]], "pad": [1400, 1.2, 0.009, -6.0]},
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
	var toes := s.near(0.030, 0.2)               # the heel comes first, then the toes
	var g := s.r(0.4, 0.65)
	for k in 2:
		s.hit(at + 0.003 + k * toes, MakeMatter.thick(s, p.tones, 1.0 - 0.12 * heavy, 4 if on != "metal" else 1, 0.15), 1.0 if k == 0 else g, 1.0, lerpf(1400.0, 2200.0, heavy), 0.003 * (1.0 - 0.4 * heavy))
	s.ring(0.0)
	for k in 2: s.air(at + k * toes, 0.05, -4.0 - 6.0 * k, {"a": [Score.LOW, 1.2]}, {"fa": s.r(500.0, 900.0), "gain": [0, 0, 0.003, 1, 0.012, 0.4, 0.045, 0]})        # skin is soft
	var a: Array = p.pad
	var t: float = a[2] * s.near(1.0, 0.25)
	s.air(at, t * 3.2, a[3], {"a": [Score.BAND, a[1]], "gust": 60.0}, {"fa": s.near(a[0], 0.2), "gust": 0.3, "gain": [0, 0, 0.002, 1, t, 0.3, t * 3.1, 0]})
	if p.has("grain"):
		var c: Array = p.grain
		s.air(at, long, c[2], {"kind": Score.GRAINS, "burst": 0.0022, "click": 0.3, "power": 2.2, "a": [Score.BAND, 1.0]}, {"fa": s.near(c[0], 0.15), "rate": c[1], "gain": [0, 0, 0.008, 1, long * 0.5, 0.5, long, 0]})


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
		s.air(0.0, long, 1.0, {"kind": Score.PULSES, "jitter": 0.16, "power": 0.7, "burst": 0.0008, "click": 1.0, "a": [Score.HIGH, 1.2], "b": [Score.LOW, 1.2], "gust": 13.0}, {"rate": [0, k[0] * 0.30, long * 0.75, k[0] * 0.85, long, k[0] * 0.7], "fa": 600, "fb": [0, k[1] * 1.8, long, k[1] * 3.6], "gust": 0.35,
			"gain": [0, 0, 0.02, 0.6, long * 0.7, 1, long * 0.95, 0.8, long, 0]})
	s.air(0.0, long, 0.0 if not on in ["fabric", "carpet"] else -12.0, {"kind": Score.GRAINS, "burst": k[2], "click": 0.6, "power": 1.5, "a": [Score.BAND, 1.0], "body": k[3], "gust": 19.0},
		{"fa": [0, k[1] * s.r(0.7, 0.85), long, k[1] * s.r(1.15, 1.4)], "rate": [0, k[0] * 0.6, long * 0.7, k[0] * 1.5, long, k[0]], "gust": 0.45, "dry": 1.0, "body": 0.7,
		"gain": [0, 0, 0.025, 0.7, long * 0.75, 1, long, 0]})
	s.air(0.0, long, k[4] - (6.0 if on in ["fabric", "carpet"] else 0.0), {"a": [Score.BAND, 1.3], "gust": 24.0}, {"fa": k[1] * 0.8, "gust": 0.4, "gain": [0, 0, 0.03, 1, long * 0.8, 0.8, long, 0]})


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
	for i in s.rng.randi_range(2, 6):            # the ball knocks to and fro
		s.hit(t, b, s.r(0.2, 1.0) * pow(0.85, i), 1.0, s.r(5000.0, 14000.0), 0.0001, s.r(0.8, 1.8))
		t += s.r(0.010, 0.085)
	s.ring(0.0)
	s.air(0.0, t, -17.0, {"kind": Score.GRAINS, "burst": 0.0008, "power": 1.4, "a": [Score.HIGH, 1.2]}, {"fa": 5000, "rate": 90, "gain": [0, 1, t, 0]})


# =====================================================================  mouth and tongue

static func mouth(s: Score, of: String) -> void:
	match of:
		"lick":                                  # a rough tongue over fur
			var long := s.r(0.17, 0.24)
			s.take(long + 0.07, {"room": 0.08})
			var g := [0, 0, 0.05, 0.5, long * 0.72, 1, long - 0.02, 0.7, long, 0]
			s.air(0.0, long, 0.0, {"a": [Score.BAND, 0.28], "gust": 14.0, "wobble": 0.3, "glide": 0.003}, {"fa": [0, 560, long * 0.8, 1750, long, 1500], "gust": 0.3, "gain": g})       # a wet slurp that rises
			s.air(0.0, long, -8.0, {"a": [Score.BAND, 0.9], "gust": 55.0, "glide": 0.002}, {"fa": [0, 1500, long * 0.75, 3300, long, 2600], "gust": 0.25, "gain": g})        # rough hooks go through the fur
			_smack(s, 0.0, -10.0)
			_smack(s, long - 0.014, 2.0)
			s.hit(long - 0.008, s.tones([[s.near(900, 0.2), 90, 1.0], [s.near(1700, 0.2), 130, 0.6]]), 1.0, 1.0, 0.0, 0.0012, 1.0, 4.0)
			s.ring(-6.0)
		"crunch":                                # dry food between small sharp teeth: it cracks, nothing rings
			s.take(0.42, {"room": 0.06})
			var t := 0.002
			for i in s.rng.randi_range(1, 2):    # one bite is a whole row of small cracks: krrunch
				var g := 0.0 if i == 0 else s.r(-7.0, -3.0)
				var l := s.r(0.11, 0.16) * (1.0 - 0.3 * i)
				s.air(t, l, g, {"kind": Score.GRAINS, "burst": 0.0022, "click": 0.3, "power": 1.5, "a": [Score.BAND, 1.5], "b": [Score.LOW, 1.1], "gust": 48.0}, {"fa": s.r(1200.0, 1700.0), "fb": 3400, "rate": [0, 420, l * 0.4, 800, l, 240], "gust": 0.9, "gain": [0, 0.5, l * 0.2, 1, l * 0.6, 0.7, l, 0]})
				s.air(t, l, g - 5.0, {"a": [Score.LOW, 1.2], "gust": 50.0}, {"fa": 750, "gust": 0.8, "gain": [0, 0, l * 0.2, 1, l, 0]})          # through the bones of the head
				t += l + s.r(0.01, 0.04)
			_smack(s, t + 0.02, -9.0)
			s.air(t + 0.02, 0.07, -11.0, {"a": [Score.BAND, 0.5], "wobble": 0.8}, {"fa": [0, 700, 0.06, 1500], "gain": [0, 0, 0.02, 1, 0.065, 0]})
		"chew":                                  # wet food
			s.take(0.24, {"room": 0.05})
			_smack(s, 0.0, 0.0)
			_smack(s, s.r(0.05, 0.09), -4.0)
			s.air(0.0, 0.2, -5.0, {"a": [Score.BAND, 0.9], "gust": 45.0, "wobble": 1.2}, {"fa": [0, 600, 0.1, 1500, 0.2, 700], "gust": 0.8, "gain": [0, 0, 0.04, 1, 0.19, 0]})
		"lap":                                   # the tongue pulls up a thread of water
			s.take(0.24, {"room": 0.10})
			_smack(s, 0.0, -9.0)
			s.air(0.012, 0.06, -3.0, {"a": [Score.BAND, 1.2], "gust": 95.0, "glide": 0.001}, {"fa": [0, 1300, 0.05, 2700], "gust": 0.75, "gain": [0, 0, 0.008, 1, 0.025, 0.4, 0.055, 0]})        # the thread of water tears
			var f := s.near(560.0, 0.18)
			s.hit(s.r(0.020, 0.028), s.tones([[f, 48, 1.0], [f * 2.1, 90, 0.25]]), 1.0, 1.0, 0.0, 0.003, 1.0, s.r(3.5, 7.0))
			for i in s.rng.randi_range(1, 3): s.hit(s.r(0.07, 0.15), s.tones([[s.r(1100.0, 2400.0), 75, 1.0]]), s.r(0.12, 0.4), 1.0, 0.0, 0.0012, 1.0, s.r(5.0, 10.0))      # small drops fall back
			s.ring(0.0)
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
			s.take(4.1, {"room": 0.15})
			var t := 0.0
			for i in 6:                          # hhh-ck: the belly pumps, air is pressed through a narrow wet throat and stopped
				var g := lerpf(-8.0, 0.0, i / 5.0)
				s.voice(t, 0.36, g, MakeMeow.CAT, {"pitch": [0, 300, 0.2, 350, 0.33, 240], "voice": [0, 0, 0.16, 0.0, 0.20, 0.55, 0.27, 0.35, 0.33, 0], "breath": [0, 0, 0.03, 1.0, 0.18, 2.4, 0.24, 0.8, 0.34, 0], "tense": 0.45, "rough": 0.5,
					"f1": [0, 700, 0.2, 1150, 0.34, 720], "f2": [0, 1700, 0.2, 2300, 0.34, 1600], "f3": 4200, "f4": 6600, "wide": 1.5})
				s.air(t + 0.02, 0.24, g - 9.0, {"a": [Score.LOW, 0.9], "gust": 33.0, "wobble": 1.1}, {"fa": 1200, "gust": 1.0, "gain": [0, 0, 0.12, 1, 0.23, 0]})
				_smack(s, t + 0.31, g - 14.0)
				s.hit(t + 0.19, MakeMatter.under(s, "skin", 1.2), db_to_linear(g), 1.0, 0.0, 0.006)
				t += lerpf(0.62, 0.42, i / 5.0)
			s.ring(-7.0)
			s.voice(t, 0.85, 3.0, MakeMeow.CAT, {"pitch": [0, 280, 0.2, 420, 0.45, 340, 0.8, 200], "voice": [0, 0, 0.08, 0.2, 0.3, 0.6, 0.6, 0.3, 0.8, 0], "breath": [0, 0.5, 0.2, 2.6, 0.5, 2.2, 0.82, 0], "tense": 0.4, "rough": 0.8, "f1": [0, 620, 0.28, 1250, 0.8, 640], "f2": [0, 1400, 0.28, 2100, 0.8, 1250], "f3": 3800, "f4": 6000, "wide": 1.8})
			s.air(t + 0.62, 0.45, 0.0, {"a": [Score.LOW, 0.9], "gust": 30.0, "wobble": 1.2}, {"fa": [0, 1900, 0.12, 650], "gust": 0.8, "gain": [0, 0, 0.02, 1, 0.10, 0.4, 0.43, 0]})
			_smack(s, t + 0.63, 0.0)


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
			s.air(0.0, long + 0.05, -6.0, {"a": [Score.LOW, 1.3], "gust": 28.0, "body": [[210, 160, 0.7], [390, 200, 0.8]]}, {"fa": 520, "gust": 0.7, "body": 0.3, "gain": [0, 0, 0.05, 1, long, 0.7, long + 0.04, 0]})       # the plastic box below
			for i in 26:                         # and it rains back
				s.hit(long * 0.65 + pow(s.r(0.0, 1.0), 1.5) * 0.45, s.tones([[s.r(1900.0, 3600.0), 900, 1.0], [s.r(3600.0, 6500.0), 1200, 0.8]]), pow(s.r(0.2, 1.0), 1.6), 1.0, 0.0, 0.0001)
			s.ring(-5.0)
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
		var deep_breath := s.r(0.0, 1.0)         # no two breaths are the same
		var into: float = 0.70 * lerpf(0.75, 1.25, deep_breath) * s.near(1.0, 0.06)
		var out: float = 0.85 * lerpf(0.75, 1.30, deep_breath) * s.near(1.0, 0.08)
		var full := lerpf(0.62, 1.1, deep_breath)
		var a := s.r(25.0, 25.5)
		g.append_array([t, 0.03, t + 0.10, 0.48 * full, t + into * 0.6, 0.6 * full, t + into - 0.10, 0.42, t + into, 0.02])
		rate.append_array([t, a, t + into, a + 0.2])
		breath.append_array([t, 0.03, t + into * 0.4, 0.8, t + into * 0.8, 1.0, t + into, 0.0])
		hz.append_array([t, 1900, t + into * 0.7, 2500, t + into, 2300])
		tone.append_array([t, 1250.0, t + into, 1375.0])
		t += into + 0.06 * s.r(0.7, 1.4)
		var b := s.r(26.0, 26.6)
		g.append_array([t, 0.03, t + 0.08, 1.0 * full, t + out * 0.45, 0.92 * full, t + out - 0.2, 0.5, t + out, 0.02])
		rate.append_array([t, b, t + out, b - 0.4])
		breath.append_array([t, 0.0, t + 0.10, 0.65, t + out * 0.5, 0.45, t + out, 0.0])
		hz.append_array([t, 1000, t + out, 750])
		tone.append_array([t, 1000.0, t + out, 800.0])
		t += out + 0.06 * s.r(0.7, 1.4)
	var low := 0.86 if deep else 1.0
	s.air(0.0, 11.6, 0.0, {"kind": Score.PULSES, "jitter": 0.06, "power": 0.35, "burst": 0.004, "click": 1.2, "a": [Score.LOW, 1.2], "b": [Score.LOW, 1.2], "gust": 5.0,
		"body": [[62 * low, 60, 0.9], [118 * low, 78, 1.0], [205 * low, 110, 0.8], [340 * low, 160, 0.72], [560 * low, 240, 0.40], [900 * low, 340, 0.19]]},
		{"gain": g, "rate": rate, "fa": tone, "fb": tone, "gust": 0.25, "dry": 0.10})
	s.air(0.0, 11.6, -12.0, {"kind": Score.PULSES, "jitter": 0.06, "power": 0.5, "burst": 0.016, "a": [Score.BAND, 1.2]}, {"gain": breath, "rate": rate, "fa": hz})        # the breath flutters
	s.air(0.0, 11.6, -16.0, {"a": [Score.BAND, 1.0], "gust": 7.0}, {"gain": breath, "fa": hz, "gust": 0.25})                                                                     # and flows
