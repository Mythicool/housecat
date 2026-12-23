class_name MakeMatter
extends RefCounted
## Things that hit, fall, break, roll, slide and tear.

## The natural tones of a hand-sized thing. Real things have many: low .. high (Hz) holds this many tones, shell = 1 spreads them like a cup (wide steps upwards), 0 like a board (even steps).
## fade: how fast tones die (per second, plus khz for every 1000 Hz), dull: Hz above which a hard blow gets weaker, touch: the scratch of the first contact [Hz, damping, seconds, dB],
## twin: tones are pairs that lie this close together and beat, first: strength of the lowest tones, the body of the sound
const STUFF := {
	"glass": {"low": 1650.0, "high": 15500.0, "count": 13, "shell": 0.8, "fade": 9.0, "khz": 5.5, "dull": 9000.0, "touch": [6500, 1.1, 0.004, -7.0], "twin": 0.005, "first": 1.0},
	"ceramic": {"low": 980.0, "high": 10500.0, "count": 15, "shell": 0.6, "fade": 20.0, "khz": 9.0, "dull": 5200.0, "touch": [4200, 1.2, 0.005, -6.0], "twin": 0.012, "first": 1.0},
	"wood": {"low": 205.0, "high": 5600.0, "count": 26, "shell": 0.25, "fade": 52.0, "khz": 58.0, "dull": 1900.0, "touch": [2100, 1.3, 0.006, -5.0], "first": 1.2},
	"metal": {"low": 540.0, "high": 14500.0, "count": 30, "shell": 0.25, "fade": 6.0, "khz": 2.6, "dull": 7500.0, "touch": [5600, 1.1, 0.004, -5.0], "twin": 0.003, "first": 0.8},
	"plastic": {"low": 330.0, "high": 7200.0, "count": 20, "shell": 0.3, "fade": 95.0, "khz": 48.0, "dull": 2600.0, "touch": [3100, 1.3, 0.005, -3.0], "first": 1.1},
	"stone": {"low": 760.0, "high": 9000.0, "count": 15, "shell": 0.4, "fade": 190.0, "khz": 36.0, "dull": 4200.0, "touch": [3300, 1.3, 0.008, 0.0], "first": 1.0},
}
const SIZE := {"s": 2.05, "m": 1.0, "l": 0.5}                    ## pitch by size

## What floors and furniture answer when something lands on them. tones: [Hz, fade, strength], touch as above, up: how soft the contact is (seconds)
const UNDER := {
	"wood": {"tones": [[74, 34, 0.7], [118, 42, 1.0], [187, 58, 0.9], [292, 82, 0.6], [455, 110, 0.42], [760, 150, 0.25], [1240, 210, 0.12]], "touch": [1500, 1.2, 0.012, -11.0], "up": 0.0016},
	"tile": {"tones": [[128, 85, 0.6], [420, 130, 0.5], [1180, 210, 0.7], [2150, 260, 0.6], [3600, 340, 0.4]], "touch": [2900, 1.1, 0.008, -5.0], "up": 0.0004},
	"stone": {"tones": [[105, 80, 0.8], [350, 130, 0.5], [900, 210, 0.7], [1700, 280, 0.6], [2900, 380, 0.35]], "touch": [2400, 1.1, 0.010, -4.0], "up": 0.0006},
	"carpet": {"tones": [[66, 60, 1.0], [104, 78, 0.8], [172, 110, 0.4]], "touch": [700, 1.3, 0.035, -7.0], "up": 0.006},
	"fabric": {"tones": [[58, 62, 1.0], [96, 80, 0.7], [150, 120, 0.3]], "touch": [1100, 1.4, 0.060, -4.0], "up": 0.009},
	"metal": {"tones": [[196, 11, 0.5], [318, 13, 0.8], [497, 15, 0.8], [772, 19, 0.6], [1216, 24, 0.45], [1890, 32, 0.3], [3020, 44, 0.2]], "touch": [2600, 1.0, 0.008, -9.0], "up": 0.0008},
	"glass": {"tones": [[210, 70, 0.6], [640, 60, 0.7], [1370, 45, 0.7], [2450, 48, 0.5], [3900, 60, 0.4]], "touch": [4200, 1.0, 0.006, -9.0], "up": 0.0003},
	"ceramic": {"tones": [[240, 90, 0.6], [780, 90, 0.7], [1560, 95, 0.8], [2700, 120, 0.5], [4300, 160, 0.3]], "touch": [3500, 1.0, 0.008, -7.0], "up": 0.0004},
	"paper": {"tones": [[110, 95, 0.9], [205, 130, 0.6], [390, 190, 0.3]], "touch": [2100, 1.0, 0.030, 0.0], "up": 0.003},
	"plant": {"tones": [[84, 85, 1.0], [150, 120, 0.5]], "touch": [2600, 1.1, 0.090, 1.0], "up": 0.006},
	"plastic": {"tones": [[165, 60, 0.9], [290, 72, 1.0], [540, 95, 0.6], [980, 140, 0.4], [1750, 210, 0.2]], "touch": [2200, 1.1, 0.010, -7.0], "up": 0.0012},
	"skin": {"tones": [[72, 70, 1.0], [126, 90, 0.7], [230, 150, 0.2]], "touch": [900, 1.3, 0.030, -5.0], "up": 0.006},
}


## The tones of one thing of this material. wild: how far they stray from the even row, 0..1.
static func tones(s: Score, stuff: String, pitch := 1.0, wild := 0.5) -> int:
	var m: Dictionary = STUFF[stuff]
	var out := []
	var count: int = m.count
	for i in count:
		var k := (i + (s.r(-wild, wild) if i > 0 else 0.0)) / float(count - 1)
		var f: float = (m.low + (m.high - m.low) * pow(maxf(k, 0.0), 1.0 + m.shell)) * pitch
		if f > 17500.0 or f < 40.0: continue
		var fade: float = (m.fade + m.khz * f / 1000.0) * s.near(1.0, 0.25) * pow(pitch, 0.3)
		var strong: float = sqrt(-log(s.r(0.05, 1.0))) * exp(-f / (m.dull * sqrt(pitch))) * (m.first if i < 3 else 1.0)          # some tones are hit well, some not
		out.append([f, fade, strong])
		if m.has("twin"): out.append([f * (1.0 + s.r(0.3, 1.5) * float(m.twin)), fade * 1.1, strong * s.r(0.2, 0.8)])
	return s.tones(out)


static func under(s: Score, on: String, pitch := 1.0) -> int:
	if on in ["metal", "glass", "ceramic"]: return s.tones((UNDER[on].tones as Array).map(func(t: Array) -> Array: return [s.near(t[0] * pitch, 0.07), s.near(t[1], 0.12), t[2] * s.r(0.7, 1.1)]))
	return thick(s, UNDER[on].tones, pitch)


## Boards, floors and boxes have far more tones than a list can name, so every tone of the list becomes a small crowd. With only a few clean tones a plank sounds like a drop of water.
static func thick(s: Score, list: Array, pitch := 1.0, crowd := 4, spread := 0.16) -> int:
	var out := []
	for t: Array in list:
		for i in crowd: out.append([t[0] * pitch * (1.0 + s.r(-spread, spread)), t[1] * s.r(0.9, 2.0), t[2] * s.r(0.2, 1.0)])
	return s.tones(out)


## The rough side of a blow: a very short rush that goes through the tones of a board.
static func rough(s: Score, at: float, list: Array, db: float, hz: float, long := 0.03, pitch := 1.0) -> void:
	var body := []
	for t: Array in list: body.append([s.near(t[0] * pitch, 0.1), t[1] * 1.4, t[2]])
	s.air(at, long * 2.0, db, {"a": [Score.LOW, 1.3], "glide": 0.0004, "body": body.slice(0, 8)}, {"fa": hz, "dry": 0.35, "gain": [0, 1, long * 0.12, 0.7, long * 0.6, 0.16, long * 1.9, 0]})


## The scratch of a contact: a very short rush of noise.
static func touch(s: Score, at: float, t: Array, db := 0.0) -> void:
	var long: float = s.near(t[2], 0.25)
	s.air(at, long * 3.0, t[3] + db, {"a": [Score.BAND, t[1]], "glide": 0.0004}, {"fa": s.near(t[0], 0.15), "gain": [0, 0.7, 0.0006, 1, long, 0.25, long * 2.6, 0]})


## A thing drops on something hard: one main contact and a few small ones, because nothing lands on a single point.
static func hit(s: Score, of: String) -> void:
	var w := of.split("_")
	var stuff := w[0]
	if stuff in ["paper", "fabric", "plant", "skin"]:
		soft_hit(s, stuff, w[1])
		return
	var big: float = SIZE[w[1]]
	var is_soft := w.size() > 2                  # lands on carpet or a cushion: no scratch, less high tones, shorter
	var m: Dictionary = STUFF[stuff]
	var fade: float = m.fade * pow(big, 0.3) * (2.2 if is_soft else 1.0)
	s.take(clampf(6.0 / fade + 0.14, 0.22, 1.5), {"room": 0.3, "drive": 0.0 if is_soft else 0.12})
	var set_ := tones(s, stuff, s.near(big, 0.09))
	var up := 0.0025 if is_soft else lerpf(0.0001, 0.0006, clampf(1.0 / big - 0.5, 0.0, 1.0))
	var hold := 2.4 if is_soft else 1.0
	var t := 0.001
	var g := 1.0
	for i in (1 if is_soft else s.rng.randi_range(3, 6)):
		s.hit(t, set_, g, s.near(1.0, 0.012), m.low * 3.0 if is_soft else 0.0, up, hold * s.r(1.0, 1.3))
		t += s.r(0.004, 0.040) / sqrt(big)
		g = s.r(0.12, 0.55) * pow(0.8, i)
	s.ring(0.0)
	if is_soft: return
	touch(s, 0.0, m.touch)
	s.air(0.0, 0.05, m.touch[3] - 4.0, {"a": [Score.BAND, 1.3], "glide": 0.0003, "body": _loudest(s, stuff, big)}, {"fa": m.touch[0] * 0.6, "gain": [0, 1, 0.003, 0.5, 0.012, 0.1, 0.02, 0], "dry": 0.0})


## A short rush of noise through eight of its tones: the rough part of a blow.
static func _loudest(s: Score, stuff: String, pitch: float) -> Array:
	var m: Dictionary = STUFF[stuff]
	var out := []
	for i in 8:
		var f: float = m.low * pitch * pow(m.dull * 1.5 / m.low, (i + s.r(0.0, 0.9)) / 8.0)
		out.append([f, (m.fade + m.khz * f / 1000.0) * 2.0, s.r(0.4, 1.0)])
	return out


static func soft_hit(s: Score, stuff: String, size: String) -> void:
	var big: float = SIZE[size]
	match stuff:
		"paper":                                 # a book or a letter: a slap, a thud and pages that settle
			s.take(0.5 if size != "l" else 0.65, {"room": 0.3})
			var pages := [[88, 34, 1.0], [140, 44, 1.0], [230, 62, 0.8], [370, 90, 0.5], [600, 130, 0.3]]
			var high := {"s": 2.3, "m": 1.15, "l": 0.9}[size] as float
			s.hit(0.004, thick(s, pages, high), 1.0, 1.0, 0.0, 0.003)
			s.hit(s.r(0.035, 0.055), thick(s, pages, high), 0.4, 1.0, 0.0, 0.004)
			s.ring(0.0 if size != "s" else -8.0)
			s.air(0.0, 0.09, -6.0 if size != "s" else 0.0, {"a": [Score.LOW, 1.2]}, {"fa": 1000 if size != "s" else 2600, "gain": [0, 0, 0.005, 1, 0.022, 0.4, 0.085, 0]})
			s.air(0.03, 0.35, -19.0, {"kind": Score.GRAINS, "burst": 0.003, "power": 1.6, "a": [Score.BAND, 1.2]}, {"fa": s.near(2600), "rate": 120, "gain": [0, 1, 0.1, 0.5, 0.33, 0]})
		"fabric":                                # a cushion or clothes
			s.take(0.35, {"room": 0.15})
			s.hit(0.004, under(s, "fabric", big), 1.0, 1.0, 300.0, 0.009)
			s.ring(-2.0)
			s.air(0.0, 0.22, 0.0, {"a": [Score.LOW, 1.3], "gust": 30.0}, {"fa": 1100, "gust": 0.5, "gain": [0, 0, 0.008, 1, 0.05, 0.35, 0.2, 0]})
		"plant":
			s.take(0.5, {"room": 0.15})
			s.hit(0.003, under(s, "plant", big), 1.0, 1.0, 400.0, 0.006)
			s.ring(-4.0)
			s.air(0.0, 0.45, 0.0, {"kind": Score.GRAINS, "burst": 0.004, "power": 2.2, "a": [Score.HIGH, 1.2], "b": [Score.LOW, 1.3]},
				{"fa": 1500, "fb": 6500, "rate": [0, 700, 0.1, 350, 0.45, 60], "gain": [0, 0.3, 0.02, 1, 0.12, 0.5, 0.43, 0]})
		"skin":                                  # a body against furniture
			s.take(0.3, {"room": 0.15})
			s.hit(0.003, under(s, "skin", big), 1.0, 1.0, 350.0, 0.005)
			s.ring(0.0)
			s.air(0.0, 0.12, -7.0, {"a": [Score.LOW, 1.3]}, {"fa": 1300, "gain": [0, 0, 0.004, 1, 0.03, 0.3, 0.11, 0]})


## The answer of the floor or the table.
static func thud(s: Score, on: String) -> void:
	s.take(0.7 if on == "metal" else 0.42, {"room": 0.3})
	var u: Dictionary = UNDER[on]
	var set_ := under(s, on)
	s.hit(0.001, set_, 1.0, 1.0, 2600.0, u.up)
	s.hit(s.r(0.02, 0.06), set_, s.r(0.15, 0.35), 1.03, 1500.0, u.up * 1.4)
	s.ring(0.0)
	if not on in ["metal", "glass", "ceramic"]: rough(s, 0.0, u.tones, -3.0, 2300.0 if on in ["wood", "plastic", "stone", "tile"] else 900.0, 0.03 if on != "wood" else 0.04)
	touch(s, 0.0, u.touch)
	if on in ["paper", "plant"]:
		s.air(0.01, 0.3, -4.0, {"kind": Score.GRAINS, "burst": 0.003, "power": 2.0, "a": [Score.BAND, 1.0]}, {"fa": 3000, "rate": 260, "gain": [0, 1, 0.08, 0.5, 0.28, 0]})


# =====================================================================  breaking

## Small pieces, each with its own tones. Most of them lie on something and only click, a few ring.
static func bits(s: Score, count: int, low: float, high: float, fade: float, khz: float) -> PackedInt32Array:
	var out := PackedInt32Array()
	for i in count:
		var f := low * pow(high / low, s.r(0.0, 1.0))
		var damp := pow(s.r(0.0, 1.0), 1.5) * 7.0 + 0.8
		var l := []
		for k in 7:
			var q := 1.0 + k * s.r(0.45, 0.8)
			if f * q < 17500.0: l.append([f * q, (fade + khz * f * q / 1000.0) * damp * s.r(0.7, 1.4), s.r(0.3, 1.0) / pow(q, 0.4)])
		out.append(s.tones(l))
	return out


## Many pieces come apart and land. crash: seconds of the dense part. bounce: how many of them jump on. grit: loudness of the fine dust.
static func shatter(s: Score, pieces: PackedInt32Array, count: int, crash: float, bounce: int, last: float, dull: float) -> void:
	for i in count:
		var t := -log(1.0 - s.r(0.0, 0.99)) * crash
		s.hit(0.001 + t, pieces[i % pieces.size()], pow(s.r(0.15, 1.0), 2.2) * exp(-t * 1.6), s.near(1.0, 0.25), dull, 0.0001, s.r(1.0, 4.0))
	s.ring(0.0)
	for i in bounce:
		var t := s.r(0.06, last * 0.55)
		var gap := s.r(0.035, 0.14)
		var g := pow(s.r(0.3, 1.0), 1.5)
		var b := pieces[s.rng.randi_range(0, pieces.size() - 1)]
		var p := s.near(1.0, 0.2)
		for k in s.rng.randi_range(2, 6):
			s.hit(t, b, g, p * s.near(1.0, 0.02), dull, 0.0001, s.r(1.0, 1.8))
			t += gap
			gap *= s.r(0.5, 0.8)
			g *= s.r(0.45, 0.75)
			if t > last: break
	s.ring(-6.0)


static func break_(s: Score, of: String) -> void:
	match of:
		"glass":                                 # a vase or a big glass
			s.take(1.8, {"room": 0.3, "drive": 0.2})
			s.air(0.0, 0.16, 0.0, {"a": [Score.HIGH, 1.0], "b": [Score.LOW, 1.2], "glide": 0.0004}, {"fa": 1500, "fb": [0, 11000, 0.15, 5000], "gain": [0, 1, 0.003, 0.8, 0.012, 0.25, 0.05, 0.1, 0.15, 0]})
			s.air(0.004, 0.5, -7.0, {"kind": Score.GRAINS, "burst": 0.0012, "power": 2.5, "a": [Score.HIGH, 1.0]}, {"fa": 3500, "rate": [0, 1800, 0.1, 700, 0.5, 60], "gain": [0, 1, 0.1, 0.5, 0.5, 0]})
			s.hit(0.0, tones(s, "glass", 0.72), 1.0, 1.0, 0.0, 0.0001, 5.0)
			s.ring(-3.0)
			shatter(s, bits(s, 40, 1700.0, 9000.0, 16.0, 6.0), 95, 0.085, 17, 1.5, 9000.0)
			s.hit(0.0, under(s, "wood"), 1.0, 1.0, 500.0, 0.002)
			s.ring(-11.0)
		"drink":                                 # a thin drinking glass
			s.take(1.4, {"room": 0.3, "drive": 0.15})
			s.air(0.0, 0.09, -1.0, {"a": [Score.HIGH, 1.0], "b": [Score.LOW, 1.2], "glide": 0.0004}, {"fa": 2400, "fb": 12000, "gain": [0, 1, 0.002, 0.7, 0.01, 0.2, 0.08, 0]})
			s.air(0.004, 0.35, -8.0, {"kind": Score.GRAINS, "burst": 0.001, "power": 2.5, "a": [Score.HIGH, 1.0]}, {"fa": 4500, "rate": [0, 1500, 0.1, 500, 0.35, 40], "gain": [0, 1, 0.1, 0.4, 0.33, 0]})
			s.hit(0.0, tones(s, "glass", 1.1), 1.0, 1.0, 0.0, 0.0001, 4.0)
			s.ring(-2.0)
			shatter(s, bits(s, 30, 2600.0, 10500.0, 18.0, 6.0), 50, 0.06, 12, 1.1, 10000.0)
		"ceramic":                               # a mug or a plate
			s.take(1.25, {"room": 0.3, "drive": 0.25})
			s.air(0.0, 0.12, 0.0, {"a": [Score.BAND, 1.3], "glide": 0.0004}, {"fa": 2300, "gain": [0, 1, 0.003, 0.8, 0.015, 0.2, 0.1, 0]})
			s.air(0.004, 0.4, -9.0, {"kind": Score.GRAINS, "burst": 0.002, "power": 2.5, "a": [Score.BAND, 1.2]}, {"fa": 3000, "rate": [0, 900, 0.1, 350, 0.4, 40], "gain": [0, 1, 0.1, 0.5, 0.38, 0]})
			s.hit(0.0, tones(s, "ceramic", 0.75), 1.0, 1.0, 0.0, 0.0002, 1.8)
			s.ring(-1.0)
			shatter(s, bits(s, 26, 900.0, 4600.0, 55.0, 20.0), 34, 0.055, 13, 1.0, 6500.0)
			s.hit(0.0, under(s, "wood"), 1.0, 1.0, 600.0, 0.0015)
			s.ring(-7.0)
		"pot":                                   # a clay pot full of soil
			s.take(1.3, {"room": 0.3, "drive": 0.3})
			s.hit(0.0, under(s, "wood", 0.85), 1.0, 1.0, 700.0, 0.0025)
			s.ring(0.0)
			s.air(0.0, 0.25, -2.0, {"a": [Score.LOW, 1.3], "glide": 0.0006}, {"fa": 1900, "gain": [0, 1, 0.006, 0.8, 0.04, 0.3, 0.24, 0]})
			s.air(0.03, 1.0, -8.0, {"kind": Score.GRAINS, "burst": 0.004, "power": 1.6, "a": [Score.BAND, 1.3]}, {"fa": 2100, "rate": [0, 1800, 0.2, 800, 1.0, 30], "gain": [0, 0.4, 0.05, 1, 0.3, 0.5, 0.98, 0]})
			shatter(s, bits(s, 18, 520.0, 2500.0, 85.0, 35.0), 22, 0.05, 9, 0.9, 3500.0)
		"ball":                                  # a glass ball from the tree, thin as paper
			s.take(0.9, {"room": 0.3})
			s.air(0.0, 0.05, 0.0, {"a": [Score.HIGH, 0.9], "glide": 0.0003}, {"fa": 2800, "gain": [0, 1, 0.0015, 0.6, 0.008, 0.12, 0.045, 0]})
			s.hit(0.0, s.tones([[s.near(1150), 160, 1.0], [s.near(2050), 210, 0.6]]), 1.0, 1.0, 0.0, 0.0002)
			s.ring(-6.0)
			shatter(s, bits(s, 26, 4200.0, 12500.0, 28.0, 7.0), 46, 0.05, 9, 0.7, 14000.0)
		"egg":
			s.take(0.5, {"room": 0.2})
			s.air(0.0, 0.05, 0.0, {"kind": Score.GRAINS, "burst": 0.0015, "power": 1.5, "a": [Score.BAND, 1.1]}, {"fa": 2800, "rate": [0, 1600, 0.04, 200], "gain": [0, 1, 0.01, 0.7, 0.045, 0]})
			s.air(0.008, 0.3, -2.0, {"a": [Score.LOW, 1.0], "gust": 40.0, "wobble": 1.0}, {"fa": [0, 2200, 0.1, 700], "gust": 0.8, "gain": [0, 0, 0.01, 1, 0.06, 0.4, 0.28, 0]})
			s.hit(0.002, under(s, "tile"), 1.0, 1.0, 500.0, 0.003)
			s.ring(-8.0)


## One piece of glass or ceramic that jumps on the floor, for shards that move later.
static func shard(s: Score, of: String) -> void:
	s.take(0.45, {"room": 0.3})
	var b := bits(s, 1, 2600.0, 7000.0, 16.0, 6.0) if of == "glass" else bits(s, 1, 1300.0, 3800.0, 60.0, 22.0)
	var t := 0.001
	var gap := s.r(0.04, 0.1)
	var g := 1.0
	for k in s.rng.randi_range(1, 5):
		s.hit(t, b[0], g, s.near(1.0, 0.02), 9000.0, 0.0001)
		t += gap
		gap *= s.r(0.5, 0.75)
		g *= s.r(0.4, 0.7)
	s.ring(0.0)
	touch(s, 0.0, [5200, 1.0, 0.004, -12.0])


# =====================================================================  moving over a floor

## Loops. The speed of the thing sets loudness and pitch (Sfx.tune).
static func roll(s: Score, of: String) -> void:
	s.take(4.0, {"loop": 0.5, "room": 0.2, "rumble": 45.0})
	var hollow := of == "metal"
	var low := {"ball": 150.0, "glass": 330.0, "metal": 310.0, "wood": 240.0}[of] as float
	var fades := {"ball": 130.0, "glass": 110.0, "metal": 38.0, "wood": 120.0}[of] as float
	var body := []
	for q: float in [1.0, 1.7, 2.6, 3.7, 5.1, 7.3, 10.4]: body.append([low * s.near(q), fades * (0.7 + 0.25 * q), 1.0 / sqrt(q)])
	s.air(0.0, 4.5, 0.0, {"a": [Score.BAND, 1.5], "body": body, "gust": 6.0, "beat": 2.7}, {"fa": 1300 if hollow else 700, "gust": 0.35, "beat": 0.25, "dry": 0.7, "body": 0.35})
	s.air(0.0, 4.5, -3.0 if hollow else -7.0, {"kind": Score.GRAINS, "power": 2.0, "burst": 0.0008, "click": 1.0, "body": body, "gust": 5.0}, {"rate": 26, "gust": 0.5, "dry": 0.2})
	s.air(0.0, 4.5, -9.0, {"a": [Score.LOW, 1.3], "gust": 5.0}, {"fa": 230, "gust": 0.35})


static func slide(s: Score, of: String) -> void:
	s.take(4.0, {"loop": 0.5, "room": 0.15, "rumble": 45.0})
	if of == "soft":
		s.air(0.0, 4.5, 0.0, {"a": [Score.BAND, 1.3], "gust": 13.0}, {"fa": 1300, "gust": 0.5})
		s.air(0.0, 4.5, -9.0, {"a": [Score.LOW, 1.3], "gust": 5.0}, {"fa": 260, "gust": 0.5})
		return
	var body: Array = {"ceramic": [[1250, 160, 0.3], [2900, 260, 0.3], [160, 90, 0.7], [330, 120, 0.7], [610, 150, 0.6]], "glass": [[1900, 90, 0.3], [4400, 160, 0.3], [170, 90, 0.6], [350, 120, 0.5]],
		"wood": [[150, 90, 1.0], [310, 110, 0.9], [560, 140, 0.7], [940, 180, 0.5], [1500, 230, 0.3]], "metal": [[640, 40, 0.3], [1430, 60, 0.3], [3900, 120, 0.3], [180, 90, 0.6]]}[of]
	var hz: float = {"ceramic": 2700.0, "glass": 3600.0, "wood": 1500.0, "metal": 3300.0}[of]
	# two surfaces rub: small ridges catch and slip sixty times in a second, and the board below hums along
	s.air(0.0, 4.5, 0.0, {"a": [Score.BAND, 1.7], "gust": 57.0, "wobble": 0.3}, {"fa": hz * 0.45, "gust": 0.55})
	s.air(0.0, 4.5, -2.0, {"a": [Score.LOW, 1.3], "gust": 44.0, "body": body}, {"fa": 900, "gust": 0.9, "dry": 0.4, "body": 0.5})
	s.air(0.0, 4.5, -15.0, {"kind": Score.GRAINS, "power": 2.6, "burst": 0.0010, "click": 0.8, "a": [Score.BAND, 1.5], "gust": 7.0}, {"fa": hz, "rate": 60, "gust": 0.8})        # grit


# =====================================================================  paper, cloth, small things

static func tear(s: Score, of: String) -> void:
	var cloth := of == "cloth"
	var long := s.r(0.34, 0.55) if not cloth else s.r(0.28, 0.45)
	s.take(long + 0.08, {"room": 0.25, "drive": 0.1})
	var f := 1500.0 if cloth else 2900.0
	s.air(0.0, long, 0.0, {"kind": Score.GRAINS, "burst": 0.0016 if cloth else 0.0005, "click": 1.0, "power": 2.4, "a": [Score.HIGH, 1.3], "b": [Score.LOW, 1.2], "gust": 41.0},
		{"fa": [0, f * 0.25, long, f * 0.45], "fb": [0, f * 1.8, long * 0.8, f * 3.6], "rate": [0, 500, long * 0.3, 1500 if not cloth else 520, long, 2800 if not cloth else 800], "gust": 0.6,
		"gain": [0, 0, 0.008, 0.9, long * 0.2, 0.55, long * 0.75, 1, long - 0.015, 0.8, long, 0]})
	s.air(0.0, long, -5.0, {"kind": Score.GRAINS, "burst": 0.003, "click": 1.0, "power": 2.0, "a": [Score.BAND, 1.2], "gust": 23.0}, {"fa": f * 0.45, "rate": 150, "gust": 0.5, "gain": [0, 0, 0.01, 1, long * 0.8, 1, long, 0]})
	s.air(long - 0.02, 0.09, -9.0, {"a": [Score.BAND, 1.2]}, {"fa": f * 0.6, "gain": [0, 1, 0.02, 0.5, 0.085, 0]})


static func crinkle(s: Score, of: String) -> void:
	var long: float = {"paper": 0.75, "bag": 0.8, "box": 0.45}[of]
	s.take(long + 0.05, {"room": 0.25})
	var g := [0, 0, 0.02, 0.8, long * 0.3, 1, long * 0.45, 0.35, long * 0.65, 0.9, long, 0]
	var fine: Array = {"paper": [2300, 520, 0.0005, 3.0], "bag": [4200, 1100, 0.0003, 3.6], "box": [1300, 160, 0.0010, 2.2]}[of]       # Hz, grains per second, seconds, how rare strong ones are
	s.air(0.0, long, 0.0, {"kind": Score.GRAINS, "burst": fine[2], "click": 1.0, "power": fine[3], "a": [Score.HIGH, 1.3], "gust": 12.0}, {"fa": fine[0], "rate": fine[1], "gust": 0.8, "gain": g})
	s.air(0.0, long, -1.0, {"kind": Score.GRAINS, "burst": fine[2] * 2.5, "click": 1.0, "power": 2.4, "a": [Score.BAND, 1.0], "gust": 9.0, "wobble": 0.7}, {"fa": fine[0] * 0.75, "rate": fine[1] * 0.12, "gust": 0.6, "gain": g})
	if of != "bag": s.air(0.0, long, -11.0, {"a": [Score.BAND, 1.2], "gust": 14.0, "wobble": 0.8}, {"fa": 560, "gust": 0.8, "gain": g})
	if of == "box":                              # cardboard is a drum
		for i in 3: s.hit(0.01 + i * s.r(0.08, 0.14), s.tones([[s.near(118), 55, 1.0], [s.near(215), 70, 0.9], [s.near(390), 100, 0.6], [s.near(690), 150, 0.3]]), pow(0.6, i), 1.0, 800.0, 0.003)
		s.ring(1.0)


static func jingle(s: Score, of: String) -> void:
	match of:
		"keys":
			s.take(0.6, {"room": 0.2})
			var b := [tones(s, "metal", 3.4), tones(s, "metal", 4.1), tones(s, "metal", 5.0), tones(s, "metal", 6.2), tones(s, "metal", 2.8)]
			for i in s.rng.randi_range(12, 19): s.hit(pow(s.r(0.0, 1.0), 1.3) * 0.33, b[i % 5], pow(s.r(0.2, 1.0), 1.5), s.near(1.0, 0.02), 0.0, 0.0001, s.r(2.0, 7.0))
			s.ring(0.0)
			s.air(0.0, 0.3, -10.0, {"kind": Score.GRAINS, "burst": 0.001, "power": 2.0, "a": [Score.HIGH, 1.0]}, {"fa": 3500, "rate": 120, "gain": [0, 1, 0.28, 0]})
		"coin":                                  # spins until it lies flat
			s.take(1.3, {"room": 0.25})
			var f := s.near(3900.0)
			var c := s.tones([[f, 15, 1.0], [f * 1.004, 16, 0.6], [f * 1.61, 24, 0.8], [f * 1.63, 25, 0.5], [f * 2.32, 38, 0.6], [f * 2.9, 50, 0.4], [f * 3.6, 70, 0.3], [f * 0.46, 90, 0.4], [f * 0.7, 80, 0.3]])
			var t := 0.001
			var gap := 0.17
			var g := 1.0
			while t < 1.2 and gap > 0.012:
				s.hit(t, c, g, 1.0, 11000.0, 0.0001, 1.0 + 2.0 * (1.0 - gap / 0.17))
				t += gap
				gap *= 0.80
				g *= 0.86
			s.ring(0.0)
			s.hit(0.0, under(s, "wood"), 1.0, 1.6, 0.0, 0.001)
			s.ring(-12.0)
		"cutlery":
			s.take(0.9, {"room": 0.3})
			for i in s.rng.randi_range(6, 10): s.hit(pow(s.r(0.0, 1.0), 2.0) * 0.45, tones(s, "metal", s.r(1.9, 3.2)), s.r(0.2, 1.0), 1.0, 9000.0, 0.0001, s.r(1.5, 5.0))
			s.ring(0.0)
		"baubles":                               # glass balls of the tree touch each other
			s.take(0.7, {"room": 0.2})
			for i in s.rng.randi_range(3, 6): s.hit(s.r(0.0, 0.3), s.tones([[s.near(2700, 0.2), 60, 1.0], [s.near(4600, 0.2), 80, 0.6], [s.near(7100, 0.2), 110, 0.4]]), s.r(0.3, 1.0), 1.0, 0.0, 0.0002)
			s.ring(0.0)
			s.air(0.0, 0.5, -9.0, {"kind": Score.GRAINS, "burst": 0.003, "power": 2.0, "a": [Score.HIGH, 1.2]}, {"fa": 3000, "rate": 180, "gain": [0, 0, 0.06, 1, 0.45, 0]})


static func toy(s: Score, of: String) -> void:
	match of:
		"spring":                                # the door stopper that every cat loves
			s.take(1.7, {"room": 0.3})
			var one := tones(s, "metal", 0.62)
			var two := tones(s, "metal", 0.70)
			var t := 0.001
			var gap := s.near(0.036, 0.08)
			var i := 0
			while t < 1.6:
				s.hit(t, one if i % 2 == 0 else two, exp(-2.6 * t) * s.r(0.75, 1.0), 1.0 + 0.05 * exp(-3.0 * t), 2600.0 * exp(-0.9 * t), 0.0006, 7.0)
				t += gap * s.near(1.0, 0.03)
				gap *= 1.004
				i += 1
			s.ring(0.0)
			s.hit(0.0, under(s, "wood", 1.5), 1.0, 1.0, 0.0, 0.0006)
			s.ring(-7.0)
		"squeak":
			s.take(0.36, {"room": 0.2})
			var p := s.near(2350.0, 0.1)
			s.voice(0.0, 0.34, 0.0, {"glide": 0.005, "w1": 420.0, "w2": 520.0, "w3": 700.0, "w4": 900.0, "f5": 9000.0, "f6": 12000.0, "dark": 3000.0, "bright": 14000.0, "breath_hz": 2500.0, "jitter": 0.02, "shimmer": 0.2, "whistle": 0.35},
				{"pitch": [0, p * 0.62, 0.035, p, 0.13, p * 1.09, 0.17, p * 0.8, 0.22, p * 0.7, 0.31, p * 0.5], "voice": [0, 0, 0.01, 1, 0.13, 0.8, 0.16, 0.05, 0.2, 0.45, 0.31, 0], "breath": [0, 0, 0.01, 1.5, 0.16, 2.0, 0.33, 0], "tense": 0.6, "rough": 0.2,
				"f1": 2500, "f2": 4600, "f3": 6500, "f4": 7900})
		"yarn", "feather":
			s.take(0.3, {"room": 0.1})
			s.air(0.0, 0.28, 0.0, {"a": [Score.BAND, 1.2], "gust": 25.0}, {"fa": 2400 if of == "feather" else 700, "gust": 0.6, "gain": [0, 0, 0.05, 1, 0.27, 0]})
		"pen":
			s.take(0.5, {"room": 0.25})
			var b := tones(s, "plastic", 3.2)
			var t := 0.001
			for i in 7:
				s.hit(t, b, pow(0.72, i) * s.r(0.7, 1.0), s.near(1.0, 0.03), 0.0, 0.0002)
				t += s.r(0.035, 0.075)
			s.ring(0.0)
			touch(s, 0.0, [4200, 1.1, 0.004, -7.0])
