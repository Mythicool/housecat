class_name MakeMusic
extends RefCounted
## The instruments of the trio, one note at a time. Band puts them together.


## Take 0 is played softly, take 1 firmly.
static func piano(s: Score, of: String) -> void:
	var m := of.to_int()
	var f := 440.0 * pow(2.0, (m - 69) / 12.0)
	var firm := s.turn == 1
	s.take(clampf(4.4 - (m - 29) * 0.045, 1.5, 4.0), {"room": 0.18, "fade_out": 0.25, "fade_in": 0.0002})
	var stiff := 0.00011 * exp(0.058 * (m - 40))                   # strings are stiff, so high partials lie a little too high
	var hammer := (2100.0 if firm else 950.0) + f * (2.2 if firm else 1.3)
	var l := []
	for n in range(1, 34):
		var p := n * f * sqrt(1.0 + stiff * n * n)
		if p > 13500.0: break
		var a := absf(sin(PI * n / 7.7)) / pow(n, 0.75) * exp(-p / hammer) * s.r(0.8, 1.2)
		if n == 1: a *= clampf(f / 130.0, 0.25, 1.0)               # a small sound board gives little of the lowest tones
		var fade := 0.22 + 0.030 * (m - 25) * 0.4 + p * 0.00085
		l.append([p, fade * 4.6, a * 0.75])                        # the first bright moment ...
		l.append([p * (1.0 + s.r(0.0002, 0.0005)), fade, a * 0.40])      # ... and what stays. Three strings are never quite the same
		l.append([p * (1.0 - s.r(0.0002, 0.0006)), fade * 1.15, a * 0.28])
	s.hit(0.0015, s.tones(l), 1.0, 1.0, 0.0, 0.0022 if not firm else 0.0011)
	s.ring(0.0)
	s.hit(0.0, s.tones([[s.near(96), 38, 1.0], [s.near(178), 48, 0.8], [s.near(310), 65, 0.5], [s.near(690), 110, 0.25]]), 1.0, 1.0, 0.0, 0.002)      # the wood
	s.ring(-25.0 if not firm else -20.0)


## A plucked double bass.
static func bass(s: Score, of: String) -> void:
	var m := of.to_int()
	var f := 440.0 * pow(2.0, (m - 69) / 12.0)
	s.take(2.2, {"room": 0.12, "fade_out": 0.2, "drive": 0.10})
	var l := []
	for n in range(1, 20):
		var p := n * f * (1.0 + 0.00004 * n * n)
		if p > 3600.0: break
		var a := absf(sin(PI * n * s.near(0.19, 0.1))) / pow(n, 0.85) * exp(-p / 900.0) * (1.0 + 1.1 * exp(-pow((p - 105.0) / 45.0, 2.0)) + 0.5 * exp(-pow((p - 230.0) / 70.0, 2.0)))
		l.append([p, 1.0 + 0.55 * n + p * 0.0022, a])
		if n < 7: l.append([p * 1.0011, 1.6 + 0.8 * n, a * 0.35])
	s.hit(0.004, s.tones(l), 1.0, 1.0, 0.0, 0.0045, 1.0, -0.012)
	s.ring(0.0)
	s.air(0.0, 0.06, -17.0, {"a": [Score.BAND, 1.2]}, {"fa": s.near(780, 0.15), "gain": [0, 0, 0.004, 1, 0.014, 0.35, 0.05, 0]})                 # the finger leaves the string
	s.hit(0.003, s.tones([[s.near(88), 30, 1.0], [s.near(170), 45, 0.6]]), 1.0, 1.0, 0.0, 0.003)
	s.ring(-14.0)


## The vibraphone with its slow motor.
static func vibes(s: Score, of: String) -> void:
	var f := 440.0 * pow(2.0, (of.to_int() - 69) / 12.0)
	s.take(3.2, {"room": 0.18, "fade_out": 0.5})
	var l := []
	for p: Array in [[1.0, 1.15, 1.0], [3.98, 4.2, 0.20], [9.9, 22.0, 0.05]]:
		l.append([f * p[0], p[1], p[2], 0.0])
		for k: float in [-4.9, 4.9]: l.append([f * p[0] + k, p[1], p[2] * 0.20, 0.0])
	s.hit(0.001, s.tones(l), 1.0, 1.0, 0.0, 0.0016)
	s.ring(0.0)
	s.air(0.0, 0.03, -24.0, {"a": [Score.BAND, 1.2]}, {"fa": 1300, "gain": [0, 1, 0.006, 0.4, 0.028, 0]})


static func drum(s: Score, of: String) -> void:
	match of:
		"ride", "crash":
			var big := of == "crash"
			s.take(3.0 if big else 2.0, {"room": 0.15, "fade_out": 0.5})
			var l := []
			for i in 70:
				var f := 330.0 * pow(38.0, pow((i + s.r(0.0, 1.0)) / 70.0, 0.62))
				l.append([f, (1.1 if big else 1.7) + f * (0.00022 if big else 0.00042), s.r(0.2, 1.0) * (1.0 if f > 1500.0 else 0.45)])
			s.hit(0.0008, s.tones(l), 1.0, 1.0, 0.0, 0.004 if big else 0.0004)
			s.ring(0.0)
			if not big:                          # the tip of the stick
				s.hit(0.0004, s.tones([[s.near(3150), 9, 1.0], [s.near(4480), 11, 0.9], [s.near(5900), 15, 0.7], [s.near(2210), 12, 0.6]]), 1.0, 1.0, 0.0, 0.0001)
				s.ring(-1.0)
			s.air(0.0, 1.6 if big else 0.35, -4.0 if big else -11.0, {"a": [Score.HIGH, 1.2]}, {"fa": 4200, "gain": [0, 0.3, 0.012, 1, 0.09, 0.4, 0.3, 0.12, 1.5 if big else 0.34, 0]})
		"hat":                                   # the foot closes it: chick
			s.take(0.16, {"room": 0.12})
			s.air(0.0, 0.12, 0.0, {"a": [Score.HIGH, 1.0], "glide": 0.0006, "body": [[3900, 90, 0.6], [5600, 110, 0.8], [7900, 130, 1.0], [10400, 170, 0.8]]}, {"fa": 3400, "gain": [0, 0.5, 0.003, 1, 0.02, 0.35, 0.11, 0], "body": 0.4})
		"stir":                                  # the brush goes round on the snare drum
			s.take(0.72, {"room": 0.12, "fade_out": 0.1})
			s.air(0.0, 0.7, 0.0, {"a": [Score.BAND, 1.8], "gust": 27.0, "wobble": 0.2}, {"fa": [0, 1700, 0.3, 2900, 0.7, 1900], "gust": 0.35, "gain": [0, 0, 0.2, 0.7, 0.34, 1, 0.5, 0.55, 0.69, 0]})
			s.air(0.0, 0.7, -8.0, {"kind": Score.GRAINS, "burst": 0.0006, "power": 1.8, "a": [Score.HIGH, 1.3]}, {"fa": 3600, "rate": 700, "gain": [0, 0, 0.25, 1, 0.69, 0]})
			s.hit(0.02, s.tones([[s.near(196), 14, 1.0], [s.near(336), 18, 0.5]]), 1.0, 1.0, 0.0, 0.12)
			s.ring(-16.0)
		"tap":                                   # the brush falls
			s.take(0.26, {"room": 0.12})
			s.air(0.0, 0.2, 0.0, {"a": [Score.BAND, 1.6], "glide": 0.0008}, {"fa": 3300, "gain": [0, 0.3, 0.005, 1, 0.03, 0.4, 0.09, 0.12, 0.19, 0]})
			s.hit(0.002, s.tones([[s.near(192), 26, 1.0], [s.near(331), 36, 0.6], [s.near(510), 55, 0.3]]), 1.0, 1.0, 0.0, 0.0025)
			s.ring(-7.0)
		"snare":
			s.take(0.34, {"room": 0.18, "drive": 0.1})
			s.hit(0.001, s.tones([[s.near(198), 20, 1.0], [s.near(342), 27, 0.7], [s.near(548), 40, 0.4], [s.near(905), 60, 0.25]]), 1.0, 1.0, 0.0, 0.0008)
			s.ring(-3.0)
			s.air(0.0, 0.3, 0.0, {"a": [Score.HIGH, 1.2], "glide": 0.0004}, {"fa": 1900, "gain": [0, 1, 0.008, 0.7, 0.06, 0.3, 0.16, 0.08, 0.29, 0]})
		"kick":
			s.take(0.4, {"room": 0.1})
			s.hit(0.001, s.tones([[56, 11, 1.0], [84, 18, 0.4], [150, 40, 0.2]]), 1.0, 1.0, 0.0, 0.004)
			s.ring(0.0)
			s.air(0.0, 0.03, -16.0, {"a": [Score.LOW, 1.2]}, {"fa": 1500, "gain": [0, 1, 0.01, 0.3, 0.028, 0]})
		"stick":                                 # the stick lies across the rim
			s.take(0.16, {"room": 0.2})
			s.hit(0.0005, s.tones([[s.near(1080), 75, 1.0], [s.near(1730), 95, 0.9], [s.near(2650), 130, 0.6], [s.near(430), 70, 0.4]]), 1.0, 1.0, 0.0, 0.0002)
			s.ring(0.0)
