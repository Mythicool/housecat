class_name MakePeople
extends RefCounted
## What the human does: feet, clothes, kitchen work. The voice is in voice.gd.

const HEEL := {
	"sock": {"wood": [[49, 27, 1.0], [78, 36, 0.95], [121, 50, 0.7], [196, 75, 0.35], [330, 110, 0.15]], "tile": [[62, 60, 1.0], [118, 90, 0.6], [240, 140, 0.25]], "carpet": [[46, 45, 1.0], [80, 65, 0.6], [140, 100, 0.2]]},
	"shoe": {"wood": [[88, 34, 0.8], [148, 48, 1.0], [262, 70, 0.9], [468, 100, 0.7], [860, 150, 0.55], [1520, 230, 0.4], [2500, 330, 0.25]], "tile": [[120, 70, 0.6], [410, 120, 0.6], [1050, 190, 0.9], [1900, 260, 0.8], [3300, 360, 0.5]], "carpet": [[58, 50, 1.0], [102, 75, 0.7], [190, 110, 0.3]]}}


## One step of a grown person: the heel, then the ball of the foot. of: sock_wood, shoe_tile ...
static func step(s: Score, of: String) -> void:
	var w := of.split("_")
	var shoe := w[0] == "shoe"
	s.take(0.42, {"room": 0.3})
	var set_ := MakeMatter.thick(s, HEEL[w[0]][w[1]], 1.0, 3, 0.12)
	var soft := 0.010 if not shoe else (0.0009 if w[1] != "carpet" else 0.008)
	var roll := s.r(0.075, 0.115)
	s.hit(0.004, set_, 1.0, 1.0, 0.0, soft)
	s.hit(0.004 + roll, set_, s.r(0.3, 0.5), 1.12, 0.0, soft * 1.3)
	s.ring(0.0)
	if shoe and w[1] != "carpet":
		for t: float in [0.003, 0.004 + roll]: MakeHouse.click(s, t, -9.0 if t < 0.01 else -15.0, 2100.0 if w[1] == "wood" else 3000.0, 0.004)
		s.air(0.004 + roll, 0.09, -15.0, {"kind": Score.GRAINS, "burst": 0.001, "power": 1.6, "a": [Score.BAND, 1.2]}, {"fa": 2600, "rate": 500, "gain": [0, 0.3, 0.03, 1, 0.085, 0]})
	else:
		s.air(0.0, 0.2, -9.0 if w[1] != "carpet" else -4.0, {"a": [Score.LOW, 1.3], "gust": 28.0}, {"fa": 1200 if w[1] != "carpet" else 800, "gust": 0.5, "gain": [0, 0, 0.012, 1, 0.05, 0.3, roll, 0.7, 0.19, 0]})


static func clothes(s: Score, of: String) -> void:
	match of:
		"rustle":
			s.take(0.55, {"room": 0.12})
			s.air(0.0, 0.52, 0.0, {"a": [Score.BAND, 1.5], "gust": 14.0}, {"fa": [0, 1500, 0.2, 2400, 0.5, 1600], "gust": 0.7, "gain": [0, 0, 0.08, 1, 0.3, 0.6, 0.5, 0]})
			s.air(0.0, 0.52, -7.0, {"kind": Score.GRAINS, "burst": 0.002, "power": 2.0, "a": [Score.BAND, 1.2], "gust": 11.0}, {"fa": 3300, "rate": 210, "gust": 0.7, "gain": [0, 0, 0.1, 1, 0.5, 0]})
		"sit":                                   # somebody drops into the sofa
			s.take(1.0, {"room": 0.15})
			s.hit(0.02, s.tones([[44, 24, 1.0], [71, 32, 0.8], [118, 50, 0.4]]), 1.0, 1.0, 0.0, 0.02)
			s.hit(0.16, s.tones([[52, 26, 1.0], [84, 34, 0.7]]), 0.4, 1.0, 0.0, 0.02)
			s.ring(0.0)
			s.air(0.0, 0.7, 0.0, {"a": [Score.LOW, 1.3], "gust": 13.0}, {"fa": [0, 1500, 0.25, 900, 0.7, 600], "gust": 0.5, "gain": [0, 0, 0.04, 1, 0.2, 0.5, 0.68, 0]})
			s.hit(0.05, s.tones([[163, 9, 0.8], [247, 11, 1.0], [398, 16, 0.6], [611, 24, 0.4]]), 1.0, 1.0, 0.0, 0.004)
			s.ring(-17.0)
		"bed":
			s.take(1.3, {"room": 0.12})
			s.air(0.0, 1.25, 0.0, {"a": [Score.BAND, 1.5], "gust": 9.0}, {"fa": [0, 900, 0.4, 1700, 1.2, 1100], "gust": 0.8, "gain": [0, 0, 0.12, 1, 0.5, 0.5, 0.8, 0.8, 1.22, 0]})
			s.hit(0.1, s.tones([[47, 26, 1.0], [76, 36, 0.8]]), 1.0, 1.0, 0.0, 0.02)
			s.hit(0.62, s.tones([[51, 26, 1.0], [82, 36, 0.8]]), 0.5, 1.0, 0.0, 0.02)
			s.ring(-4.0)
			s.hit(0.13, s.tones([[214, 10, 0.8], [327, 13, 1.0], [540, 19, 0.6]]), 1.0, 1.0, 0.0, 0.004)
			s.hit(0.66, s.tones([[231, 11, 1.0], [349, 14, 0.8]]), 0.6, 1.0, 0.0, 0.004)
			s.ring(-18.0)
		"clap":
			s.take(0.75, {"room": 0.5})
			for i in 3:
				var t := 0.002 + i * s.near(0.21, 0.05)
				s.air(t, 0.06, -1.0 * i, {"a": [Score.BAND, 1.0], "glide": 0.0003, "body": [[620, 170, 0.8], [1180, 230, 1.0], [2050, 340, 0.7], [3300, 500, 0.5]]}, {"fa": s.near(1700), "gain": [0, 1, 0.004, 0.6, 0.012, 0.12, 0.055, 0], "dry": 0.8, "body": 0.5})
		"zip":
			s.take(0.55, {"room": 0.12})
			s.air(0.0, 0.5, 0.0, {"kind": Score.PULSES, "jitter": 0.1, "power": 0.5, "burst": 0.0012, "click": 1.0, "a": [Score.BAND, 1.0], "body": [[1700, 300, 0.7], [3400, 420, 1.0], [5600, 600, 0.6]]}, {"rate": [0, 60, 0.12, 150, 0.4, 230, 0.5, 130], "fa": 3600, "body": 0.6, "gain": [0, 0, 0.03, 0.8, 0.4, 1, 0.49, 0]})


static func work(s: Score, of: String) -> void:
	match of:
		"chop":
			s.take(1.5, {"room": 0.25})
			var board := MakeMatter.thick(s, [[172, 48, 0.9], [318, 62, 1.0], [560, 85, 0.8], [930, 125, 0.6], [1600, 190, 0.4], [2700, 300, 0.25]])
			var knife := MakeMatter.tones(s, "metal", 2.4)
			var t := 0.004
			for i in 7:
				s.hit(t, board, s.r(0.6, 1.0), s.near(1.0, 0.03), 0.0, 0.0005)
				s.hit(t, knife, 0.28, 1.0, 0.0, 0.0001, 6.0)
				MakeHouse.click(s, t, s.r(-14.0, -10.0), 2600.0, 0.004)
				t += s.near(0.19, 0.08)
			s.ring(0.0)
		"stir":
			s.take(1.9, {"room": 0.2})
			var cup := MakeMatter.tones(s, "ceramic", 1.15)
			var spoon := MakeMatter.tones(s, "metal", 3.0)
			var t := 0.01
			for i in 11:
				s.hit(t, cup, s.r(0.3, 1.0), s.near(1.0, 0.02), 0.0, 0.0002, 1.2)
				s.hit(t, spoon, s.r(0.1, 0.3), s.near(1.0, 0.02), 0.0, 0.0001, 5.0)
				t += s.near(0.155, 0.12)
			s.ring(0.0)
			s.air(0.0, 1.8, -13.0, {"a": [Score.BAND, 1.0], "beat": 3.2, "gust": 9.0}, {"fa": 2600, "beat": 0.6, "gust": 0.5, "gain": [0, 0, 0.1, 1, 1.7, 1, 1.8, 0]})
		"can":                                   # the sound that calls every cat: a lid is torn from a tin
			s.take(1.35, {"room": 0.25})
			var tin := s.tones([[870, 38, 0.8], [1420, 46, 1.0], [2260, 60, 0.9], [3480, 85, 0.7], [5300, 120, 0.4], [430, 60, 0.4]])
			s.hit(0.004, tin, 0.45, 1.1, 0.0, 0.0002, 2.0)
			s.hit(0.30, tin, 1.0, 1.0, 0.0, 0.0002, 1.4)
			s.hit(1.16, tin, 0.7, 0.93, 0.0, 0.0002)
			s.ring(0.0)
			MakeHouse.click(s, 0.30, -4.0, 2800.0, 0.006)
			s.air(0.31, 0.1, -7.0, {"a": [Score.HIGH, 1.1]}, {"fa": 3000, "gain": [0, 1, 0.03, 0.5, 0.09, 0]})
			s.air(0.42, 0.76, -3.0, {"kind": Score.PULSES, "jitter": 0.18, "power": 0.6, "burst": 0.0018, "click": 1.0, "a": [Score.HIGH, 1.2], "body": [[870, 60, 0.7], [1500, 80, 1.0], [2600, 120, 0.8], [4300, 190, 0.6]]}, {"rate": [0, 70, 0.4, 150, 0.74, 240], "fa": 1200, "dry": 0.5, "body": 0.7, "gain": [0, 0, 0.05, 0.7, 0.6, 1, 0.74, 0]})
		"treats":                                # a bag of treats is shaken
			s.take(1.15, {"room": 0.2})
			for i in 4:
				var t := 0.01 + i * s.near(0.25, 0.06)
				s.air(t, 0.2, -5.0 - i, {"kind": Score.GRAINS, "burst": 0.0004, "click": 1.0, "power": 3.0, "a": [Score.HIGH, 1.3]}, {"fa": 3300, "rate": [0, 500, 0.1, 260, 0.19, 60], "gain": [0, 0, 0.03, 1, 0.12, 0.5, 0.19, 0]})        # the bag
				for k in s.rng.randi_range(18, 26):      # hard little pillows knock against each other, to and fro
					var u := s.r(0.0, 0.085) + (0.11 if k % 2 == 0 else 0.0)
					s.hit(t + u, s.tones([[s.r(900.0, 1900.0), 420, 1.0], [s.r(2100.0, 3800.0), 560, 0.8], [s.r(4000.0, 6000.0), 800, 0.4]]), pow(s.r(0.25, 1.0), 1.8), 1.0, 0.0, 0.0002)
			s.ring(0.0)
		"kibble":                                # dry food falls into the bowl
			s.take(1.7, {"room": 0.25})
			var bowl := MakeMatter.tones(s, "ceramic", 0.8)
			var bits := MakeMatter.bits(s, 10, 900.0, 3400.0, 220.0, 40.0)
			for i in 80:
				var u := s.r(0.0, 1.0)
				var t := 0.02 + u * 1.15 + s.r(0.0, 0.1)
				var deep := 1.0 - 0.75 * u       # the first ones hit the bowl, the last ones hit food
				s.hit(t, bits[i % 10], pow(s.r(0.3, 1.0), 2.0), s.near(1.0, 0.15), 0.0, 0.0002)
				if s.r(0.0, 1.0) < deep: s.hit(t, bowl, s.r(0.2, 0.8) * deep, s.near(1.0, 0.02), 0.0, 0.0002, 1.5)
			s.ring(0.0)
			s.air(0.0, 1.35, -14.0, {"kind": Score.GRAINS, "burst": 0.0008, "power": 1.8, "a": [Score.BAND, 1.3]}, {"fa": 3300, "rate": [0, 500, 0.3, 900, 1.3, 200], "gain": [0, 0, 0.1, 1, 1.0, 0.8, 1.33, 0]})
		"sweep":
			var long := s.r(0.45, 0.6)
			s.take(long + 0.05, {"room": 0.2})
			s.air(0.0, long, 0.0, {"a": [Score.BAND, 1.4], "gust": 21.0}, {"fa": [0, 2200, long * 0.6, 3800, long, 2700], "gust": 0.35, "gain": [0, 0, 0.06, 0.8, long * 0.6, 1, long, 0]})
			s.air(0.0, long, -4.0, {"kind": Score.GRAINS, "burst": 0.001, "power": 1.8, "a": [Score.HIGH, 1.2]}, {"fa": 3000, "rate": 900, "gain": [0, 0, 0.08, 1, long, 0]})
		"page":
			s.take(0.42, {"room": 0.12})
			s.air(0.0, 0.36, 0.0, {"a": [Score.BAND, 1.1], "gust": 30.0}, {"fa": [0, 1400, 0.15, 3600, 0.34, 2000], "gust": 0.5, "gain": [0, 0, 0.06, 0.7, 0.2, 1, 0.35, 0]})
			s.air(0.18, 0.18, -4.0, {"kind": Score.GRAINS, "burst": 0.0009, "click": 1.0, "power": 2.2, "a": [Score.BAND, 1.2]}, {"fa": 2300, "rate": 230, "gain": [0, 0, 0.03, 1, 0.17, 0]})
		"camera":
			s.take(0.3, {"room": 0.12})
			var l := s.tones([[1650, 260, 0.7], [2900, 330, 1.0], [4700, 460, 0.8], [7200, 700, 0.4], [620, 160, 0.5]])
			s.hit(0.001, l, 0.8, 1.0, 0.0, 0.0001)
			s.hit(0.012, l, 0.6, 1.15, 0.0, 0.0001)
			s.hit(0.088, l, 1.0, 0.9, 0.0, 0.0001)
			s.hit(0.103, l, 0.5, 1.05, 0.0, 0.0001)
			s.ring(0.0)
			MakeHouse.click(s, 0.0, -5.0, 3500.0, 0.003)
			MakeHouse.click(s, 0.088, -4.0, 2800.0, 0.004)
		"brush":                                 # teeth
			s.take(4.0, {"loop": 0.4, "room": 0.25})
			s.air(0.0, 4.4, 0.0, {"a": [Score.BAND, 1.2], "beat": 9.0, "gust": 3.0}, {"fa": 4300, "beat": 0.75, "gust": 0.25})
			s.air(0.0, 4.4, -5.0, {"a": [Score.BAND, 1.2], "beat": 4.5, "gust": 3.0}, {"fa": 2600, "beat": 0.8, "gust": 0.3})
		"tape":                                  # a parcel is opened
			s.take(1.3, {"room": 0.2})
			s.air(0.0, 0.75, 0.0, {"kind": Score.PULSES, "jitter": 0.25, "power": 0.7, "burst": 0.0011, "click": 1.0, "a": [Score.HIGH, 1.2]}, {"rate": [0, 220, 0.3, 480, 0.73, 720], "fa": 1700, "gain": [0, 0, 0.02, 0.8, 0.6, 1, 0.74, 0]})
			s.air(0.8, 0.4, -2.0, {"kind": Score.GRAINS, "burst": 0.0011, "click": 1.0, "power": 2.2, "a": [Score.BAND, 1.3]}, {"fa": 1300, "rate": 170, "gain": [0, 0, 0.03, 1, 0.38, 0]})
			s.hit(0.84, s.tones([[112, 55, 1.0], [205, 70, 0.9], [370, 100, 0.6], [660, 150, 0.3]]), 1.0, 1.0, 900.0, 0.003)
			s.hit(1.0, s.tones([[125, 55, 1.0], [230, 70, 0.9], [400, 100, 0.6]]), 0.6, 1.0, 900.0, 0.003)
			s.ring(-1.0)
