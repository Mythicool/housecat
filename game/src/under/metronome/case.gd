extends RefCounted
## What the metronome looks like: the walnut case with its scale and key, the rod with its notches, the brass weight, and the reel of yarn that is the way up to it.
## Everything is drawn in the space of the machine (origin: middle of its underside on the plinth), rod and weight in the space of the front (FRONT): x south, y up along the leaning face, z out of it, to the west.

const Giant := preload("res://src/under/giant.gd")
const Letters := preload("res://src/under/spire/letters.gd")

const KEY_Y := 1.02
const LOW := 0.42                ## the pyramid begins here
const HIGH := 5.75               ## and ends here
const FOOT := Vector2(1.08, 1.25)          ## half its size below, x and z
const HEAD := Vector2(0.55, 0.60)          ## and above
const LONG := 5.2                ## the rod, from its pin up
const PIN := Vector3(0.0, 0.53, 0.38)      ## in the space of the front
const NOTCH := 0.2
const BOB := Vector3(0.92, 0.72, 0.34)     ## the weight: wide, high, deep
const WORDS := [["PRESTO", 2.15], ["VIVACE", 1.85], ["ALLEGRO", 1.60], ["MODERATO", 1.38], ["ANDANTE", 1.18], ["ADAGIO", 0.98], ["LARGO", 0.80]]
const REEL := Vector3(-0.60, -0.16, 3.62)  ## the middle of its underside
const REEL_R := 0.56
const REEL_HIGH := 3.10

static var m := {}


## x south, y up along the leaning face, z to the west.
static func front() -> Transform3D:
	var up := Vector3(FOOT.x - HEAD.x, HIGH - LOW, 0.0).normalized()
	return Transform3D(Basis(Vector3.BACK, up, Vector3.BACK.cross(up)), Vector3(-FOOT.x, LOW, 0.0))


static func ask(under: Node3D) -> void:
	var list := {"walnut": ["walnut", 2.4, {"dust": 0.55, "worn": 1.0, "grime": 0.8}], "brass": ["brass", 2.0, {"dust": 0.35, "worn": 0.8, "grime": 0.7}], "bright": ["brass", 1.6, {"dust": 0.05, "worn": 0.5, "grime": 0.35}],
		"steel": ["brushed_metal", 2.0, {"dust": 0.2, "worn": 0.6, "grime": 0.5}], "ink": ["gloss", 1.0, {"dust": 0.3, "worn": 0.2, "grime": 0.3}], "birch": ["birch", 1.8, {"dust": 0.6, "worn": 0.7, "grime": 0.8}], "yarn": ["cotton", 2.0, {"dust": 0.35, "worn": 0.0, "grime": 0.5}]}
	for n: String in list:
		m[n] = Giant.old(list[n][0], Color.WHITE, list[n][1], list[n][2])
		await under.call(&"breath")


# --- the case ---

static func case(k: Kit, height_of: Callable) -> void:
	k.box(Vector3(2.60, 0.30, 2.90), Vector3(0, 0.15, 0), m.walnut, 0.05)
	k.box(Vector3(2.38, 0.13, 2.70), Vector3(0, 0.355, 0), m.walnut, 0.05)
	_foot(k)
	_pyramid(k)
	k.box(Vector3(HEAD.x * 2 + 0.22, 0.13, HEAD.y * 2 + 0.22), Vector3(0, HIGH + 0.05, 0), m.walnut, 0.045)
	k.lathe([[0.86, HIGH + 0.11], [0.80, HIGH + 0.17], [0.30, HIGH + 0.40], [0.0, HIGH + 0.44]], Kit.put(0, 0, 0, 45), m.walnut, 0.02, 4)
	k.lathe([[0.0, 6.16], [0.13, 6.16], [0.10, 6.21], [0.06, 6.24], [0.12, 6.30], [0.10, 6.38], [0.0, 6.41]], Kit.HERE, m.brass, 0.012, 28)
	_scale(k, height_of)
	_splits(k)
	k.tint = Color(0.62, 0.56, 0.50)
	for s: float in [-1.0, 1.0]:          # small brass hinges of the front that somebody has lost
		for y: float in [0.9, 4.2]: k.box(Vector3(0.09, 0.34, 0.07), front() * Transform3D(Basis.IDENTITY, Vector3(s * (_half(y) - 0.05), y, 0.012)), m.brass, 0.012)
	k.tint = Color.WHITE


## Half the width of the front at this height along it.
static func _half(y: float) -> float: return lerpf(FOOT.y, HEAD.y, y / (HIGH - LOW))


static func _pyramid(k: Kit) -> void:
	var c := func(sx: float, sz: float, top: bool) -> Vector3:
		var h := HEAD if top else FOOT
		return Vector3(h.x * sx, HIGH if top else LOW, h.y * sz)
	for s: Array in [[1, -1, -1, -1], [-1, -1, -1, 1], [-1, 1, 1, 1], [1, 1, 1, -1]]:
		k.quad(c.call(s[0], s[1], true), c.call(s[2], s[3], true), c.call(s[2], s[3], false), c.call(s[0], s[1], false), m.walnut, Vector2(s[0] * 3.1, s[1] * 1.7))
		k.tint = Color(0.80, 0.70, 0.62)
		k.tube([c.call(s[0], s[1], false), c.call(s[0], s[1], true)], 0.035, Kit.HERE, m.walnut, false, 0, 10)
		k.tint = Color.WHITE
	# a panel in each side, or it would be a very large plank
	for a: float in [0.0, PI]:
		var f := Transform3D(Basis(Vector3.UP, a), Vector3.ZERO) * Transform3D(Basis(Vector3.RIGHT, -atan2(FOOT.y - HEAD.y, HIGH - LOW)), Vector3(0, LOW, FOOT.y))
		if a == 0.0: _socket(k, f)
		for s: float in [-1.0, 1.0]: k.rod(f * Vector3(s * 0.80, 0.32, 0.012), f * Vector3(s * 0.40, 4.75, 0.012), 0.035, m.walnut, 2)
		k.rod(f * Vector3(-0.80, 0.32, 0.012), f * Vector3(0.80, 0.32, 0.012), 0.035, m.walnut, 2)
		k.rod(f * Vector3(-0.40, 4.75, 0.012), f * Vector3(0.40, 4.75, 0.012), 0.035, m.walnut, 2)


## The brass scale, sunk into a frame. A word stands exactly where the weight has to be for it.
static func _scale(k: Kit, height_of: Callable) -> void:
	var save := k.frame
	k.frame = save * front()
	var low := 0.95
	var high := 5.12
	var mid := (low + high) * 0.5
	k.tint = Color(0.40, 0.29, 0.24)
	k.box(Vector3(1.02, high - low + 0.12, 0.03), Vector3(0, mid, 0.008), m.walnut, 0.004)
	k.tint = Color.WHITE
	k.box(Vector3(0.90, high - low, 0.03), Vector3(0, mid, 0.022), m.brass, 0.006)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.07, high - low + 0.22, 0.09), Vector3(s * 0.50, mid, 0.03), m.walnut, 0.022)
		k.box(Vector3(1.07, 0.07, 0.09), Vector3(0, mid + s * ((high - low) * 0.5 + 0.075), 0.03), m.walnut, 0.022)
		for t: float in [-1.0, 1.0]: k.sphere(Vector3(0.028, 0.028, 0.014), Vector3(s * 0.40, mid + t * ((high - low) * 0.5 - 0.06), 0.038), m.steel, 14)
	k.tint = Color(0.09, 0.06, 0.05)
	for w: Array in WORDS:
		var y: float = PIN.y + float(height_of.call(w[1]))
		var h := Letters.fit(w[0], 0.62, 0.115)
		Letters.write(k, w[0], h, m.ink, func(p: Vector2) -> Vector3: return Vector3(p.x, y + p.y, 0.038), 0.11)
		k.box(Vector3(0.62, 0.010, 0.004), Vector3(0, y - 0.11, 0.038), m.ink, 0.0)
	for i in 17:
		var y: float = PIN.y + float(height_of.call(0.75 + i * 0.1))
		for s: float in [-1.0, 1.0]: k.box(Vector3(0.075 if i % 5 == 0 else 0.045, 0.008, 0.004), Vector3(s * (0.40 if i % 5 == 0 else 0.415), y, 0.038), m.ink, 0.0)
	k.tint = Color.WHITE
	# The pin reaches into the moving hub, whose back is 5 cm behind its pivot.
	var axle := Kit.put(PIN.x, PIN.y, 0, 0, 90)
	k.lathe([[0.0, 0.0], [0.24, 0.0], [0.24, 0.035], [0.20, 0.06], [0.10, 0.07], [0.10, 0.24],
		[0.125, 0.25], [0.125, 0.28], [0.085, 0.29], [0.085, PIN.z - 0.03], [0.0, PIN.z - 0.03]], axle, m.brass, 0.005, 36)
	k.lathe([[0.095, 0.289], [0.114, 0.294], [0.114, 0.31], [0.092, 0.315], [0.081, 0.315]], axle, m.steel, 0.002, 32)
	for side: float in [-1.0, 1.0]:
		k.sphere(Vector3(0.022, 0.022, 0.008), Vector3(side * 0.17, PIN.y, 0.057), m.steel, 12)
	k.frame = save


## Forty dry winters: the varnish has split along the grain.
static func _splits(k: Kit) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var lean := front()
	k.tint = Color(0.07, 0.04, 0.03)
	for i in 26:
		var y := rng.randf_range(0.3, 4.2)
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		var x := side * rng.randf_range(0.60, maxf(_half(y) - 0.10, 0.61))
		var p := []
		var r := []
		var n := rng.randi_range(4, 8)
		for j in n:
			var yy := y + j * rng.randf_range(0.08, 0.14)
			p.append(lean * Vector3(minf(absf(x), _half(yy) - 0.05) * side + rng.randf_range(-0.012, 0.012), yy, 0.0))
			r.append(0.0045 * sin(PI * (j + 0.3) / (n - 0.4)) + 0.0008)
		k.tube(p, r, Kit.HERE, m.ink, false, 0, 5)
	k.tint = Color.WHITE


## The spindle turns inside the fixed collar. Only its boss and the two
## pierced bows move with the spring. Keep all three on one brass surface.
static func key(k: Kit) -> void:
	var axis := Kit.put(0, 0, 0, 0, 90)
	k.tint = Color(0.79, 0.68, 0.54)
	k.lathe([[0.064, 0.055], [0.064, 0.254], [0.085, 0.269], [0.085, 0.288],
		[0.066, 0.294], [0.062, 0.32], [0.103, 0.33], [0.103, 0.387],
		[0.094, 0.403], [0.070, 0.405], [0.066, 0.395], [0.0, 0.395]], axis, m.brass, 0.003, 32)
	k.tint = Color(0.27, 0.16, 0.085)
	k.lathe([[0.068, 0.398], [0.045, 0.398]], axis, m.brass, 0.0, 32)
	k.tint = Color(1.0, 0.94, 0.82)
	k.lathe([[0.056, 0.394], [0.056, 0.409], [0.047, 0.419], [0.0, 0.421]], axis, m.brass, 0.002, 24)
	k.tint = Color(0.16, 0.10, 0.065)
	k.box(Vector3(0.089, 0.011, 0.005), Kit.put(0, 0, 0.420, 0, 0, 32), m.brass, 0.0)
	# A broad shoulder toward the spindle, a thumb-polished edge outside.
	# The seam closes through the thickness, away from either highlight.
	var section := [[1.0, 0.0], [1.0, -0.022], [0.977, -0.030], [0.942, -0.033],
		[0.70, -0.033], [0.65, -0.029], [0.63, -0.019], [0.63, 0.019],
		[0.65, 0.029], [0.70, 0.033], [0.795, 0.033], [0.825, 0.031],
		[0.855, 0.034], [0.91, 0.037], [0.96, 0.034], [1.0, 0.023], [1.0, 0.0]]
	for side: float in [-1.0, 1.0]:
		var bow := func(u: float, v: float) -> Vector3:
			var a := u * TAU
			var point: Array = section[roundi(v * (section.size() - 1))]
			var r: float = point[0]
			var x := 0.298 - r * 0.036 + 0.258 * cos(a) * r
			var y := 0.199 * sin(a) * r * (1.0 + 0.30 * cos(a))
			return Vector3(side * x, side * y, 0.36 + point[1])
		k.tint = Color.WHITE
		k.sheet(40, section.size() - 1, bow, Kit.HERE, m.brass, Vector2(1.35, 0.315))
		var chase := []
		for i in 41:
			chase.append(bow.call(i / 40.0, 11.0 / (section.size() - 1)))
		k.tint = Color(0.42, 0.245, 0.13)
		k.tube(chase, 0.0034, Kit.HERE, m.brass, false, 0, 5)
	k.tint = Color.WHITE


## The case slopes back but the spindle is level. A stepped ferrule
## bridges the difference. The two fixed screws stay still as it winds.
static func _socket(k: Kit, panel: Transform3D) -> void:
	var slope := atan2(FOOT.y - HEAD.y, HIGH - LOW)
	var seat := panel * Kit.put(0, (KEY_Y - LOW) / cos(slope), 0, 0, 90)
	k.tint = Color(0.29, 0.19, 0.13)
	k.lathe([[0.222, -0.01], [0.222, 0.012], [0.085, 0.012]], seat, m.brass, 0.002, 40)
	k.tint = Color.WHITE
	k.lathe([[0.212, 0.008], [0.212, 0.027], [0.198, 0.034], [0.191, 0.024],
		[0.12, 0.024], [0.099, 0.039], [0.072, 0.039]], seat, m.brass, 0.002, 40)
	for side: float in [-1.0, 1.0]:
		_screw(k, seat * Kit.put(0.154 * side, 0.024, 0, 19 + side * 40))
	var axis := Kit.put(0, KEY_Y, FOOT.y - (KEY_Y - LOW) * tan(slope), 0, 90)
	k.tint = Color(0.52, 0.39, 0.26)
	k.lathe([[0.103, 0.019], [0.103, 0.065], [0.088, 0.08], [0.064, 0.08]], axis, m.brass, 0.002, 32)
	k.tint = Color.WHITE
	k.lathe([[0.104, 0.054], [0.109, 0.058], [0.106, 0.069], [0.098, 0.072]], axis, m.bright, 0.001, 32)


static func _screw(k: Kit, seat: Transform3D) -> void:
	k.tint = Color.WHITE
	k.lathe([[0.023, -0.002], [0.023, 0.005], [0.018, 0.010], [0.0, 0.011]], seat, m.steel, 0.0, 16)
	k.tint = Color(0.105, 0.07, 0.04)
	k.box(Vector3(0.035, 0.004, 0.006), seat * Kit.put(0, 0.011, 0), m.steel, 0.0)
	k.tint = Color.WHITE


## The maker's name is small enough that the cat has to cross to read it.
static func _foot(k: Kit) -> void:
	var save := k.frame
	k.frame = save * Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), Vector3(-1.30, 0.15, 0))
	for side: float in [-1.0, 1.0]:
		k.tint = Color(0.29, 0.20, 0.12)
		k.box(Vector3(2.79, 0.025, 0.005), Vector3(0, side * 0.088, 0.0), m.walnut, 0.0)
		k.tint = Color(0.92, 0.79, 0.60)
		k.box(Vector3(2.785, 0.008, 0.005), Vector3(0, side * 0.088, 0.003), m.brass, 0.0)
		for wall: float in [-1.0, 1.0]:
			k.box(Vector3(0.005, 0.008, 2.495), Vector3(wall * 1.45, side * 0.088, -1.30), m.brass, 0.0)
	k.tint = Color.WHITE
	var plaque := [Vector2(-0.48, -0.069), Vector2(-0.435, -0.108), Vector2(0.435, -0.108),
		Vector2(0.48, -0.069), Vector2(0.48, 0.069), Vector2(0.435, 0.108), Vector2(-0.435, 0.108), Vector2(-0.48, 0.069)]
	k.extrude(plaque, 0.028, Vector3(0, 0, 0.009), m.brass, 0.006)
	k.tint = Color(0.085, 0.055, 0.035)
	k.box(Vector3(0.73, 0.146, 0.007), Vector3(0, 0, 0.022), m.ink, 0.003)
	k.tint = Color(1.0, 0.95, 0.83)
	Letters.stamp(k, "MOUSER", 0.095, m.bright, Kit.put(0, 0, 0.027))
	for side: float in [-1.0, 1.0]:
		_screw(k, Kit.put(side * 0.417, 0, 0.023, 0, 90, 29 * side))
	k.frame = save


# --- what swings. Origin: the pin ---

static func rod(k: Kit) -> void:
	k.box(Vector3(0.105, LONG + 0.35, 0.040), Vector3(0, (LONG - 0.35) * 0.5, 0), m.steel, 0.010)
	k.lathe([[0.0, -0.05], [0.15, -0.05], [0.15, 0.03], [0.11, 0.06], [0.05, 0.065], [0.05, 0.10], [0.0, 0.10]], Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), m.brass, 0.008, 32)
	k.tint = Color(0.12, 0.10, 0.09)
	k.box(Vector3(0.061, 0.009, 0.005), Kit.put(0, 0, 0.10, 0, 0, 36), m.steel, 0.0)
	for i in range(6, int(LONG / NOTCH)): k.box(Vector3(0.108, 0.016, 0.020), Vector3(0, i * NOTCH, 0.013), m.steel, 0.0)
	k.tint = Color.WHITE
	k.box(Vector3(0.15, 0.06, 0.07), Vector3(0, LONG - 0.03, 0), m.brass, 0.015)


## Wider above than below, as they all are, with a groove around it where claws hold. The rod runs through it.
static func bob(k: Kit) -> void:
	var w := BOB.x * 0.5
	var h := BOB.y * 0.5
	var shape := func(a: float, b: float, grow: float) -> Array:
		var wide := func(y: float) -> float: return lerpf(w * 0.72, w, (y + h) / BOB.y) + grow
		return [Vector2(-wide.call(a), a), Vector2(wide.call(a), a), Vector2(wide.call(b), b), Vector2(-wide.call(b), b)]
	var flat := Transform3D(Basis.IDENTITY, Vector3.ZERO)
	k.extrude(shape.call(-h, -0.10, 0.0), BOB.z, flat, m.bright, 0.035)
	k.extrude(shape.call(0.10, h, 0.0), BOB.z, flat, m.bright, 0.035)
	k.extrude(shape.call(-0.13, 0.13, -0.035), BOB.z - 0.07, flat, m.brass, 0.004)
	for i in 9: k.box(Vector3(0.016, 0.19, 0.020), Vector3((i - 4) * 0.088, 0.0, BOB.z * 0.5 - 0.034), m.brass, 0.004)
	k.lathe([[0.0, 0.0], [0.075, 0.0], [0.075, 0.03], [0.055, 0.05], [0.0, 0.05]], Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, -0.24, BOB.z * 0.5 - 0.005)), m.steel, 0.006, 24)
	k.tint = Color(0.14, 0.11, 0.09)
	k.box(Vector3(0.113, 0.014, 0.008), Kit.put(0, -0.24, BOB.z * 0.5 + 0.044, 0, 0, -23), m.steel, 0.001)
	_engrave(k)


## A pair of chased laurel sprays rise from the silver pin. The dark line
## along each bright cut stays visible even with the lamp behind the weight.
static func _engrave(k: Kit) -> void:
	var face := BOB.z * 0.5
	for side: float in [-1.0, 1.0]:
		for edge: float in [-1.0, 1.0]:
			var y := 0.23 + edge * 0.079
			var width := 0.355 + edge * 0.014
			k.tint = Color(0.36, 0.23, 0.14)
			k.box(Vector3(width, 0.006, 0.003), Vector3(side * width * 0.5, y, face), m.brass, 0.0)
		for pass_i in 2:
			k.tint = Color(0.29, 0.18, 0.09) if pass_i == 0 else Color(1.0, 0.93, 0.74)
			var z := face + pass_i * 0.002
			var stem := []
			for i in 13:
				var u := i / 12.0
				stem.append(Vector3(side * (0.044 + u * 0.279), 0.238 - 0.022 * sin(PI * u), z))
			k.tube(stem, 0.006 if pass_i == 0 else 0.003, Kit.HERE, m.bright, false, 0, 5)
			for i in 5:
				var a: Vector3 = stem[1 + i * 2]
				for edge: float in [-1.0, 1.0]:
					var leaf := [a, a + Vector3(side * 0.025, edge * 0.023, 0), a + Vector3(side * 0.048, edge * 0.039, 0)]
					k.tube(leaf, [0.002, 0.012 if pass_i == 0 else 0.007, 0.001], Kit.HERE, m.bright, false, 0, 6)
	k.tint = Color.WHITE
	k.lathe([[0.051, -0.002], [0.051, 0.003], [0.043, 0.009], [0.031, 0.009], [0.027, 0.0]], Kit.put(0, 0.23, face, 0, 90), m.brass, 0.001, 20)
	k.sphere(Vector3(0.031, 0.031, 0.014), Vector3(0.0, 0.23, face + 0.005), m.steel, 16)


# --- the way up ---

## Somebody has wound far too much yarn on it. Claws like that.
static func reel(k: Kit) -> void:
	var save := k.frame
	k.frame = save * Transform3D(Basis.IDENTITY, REEL)
	k.tint = Color(1.0, 0.92, 0.80)
	for y: float in [0.0, REEL_HIGH - 0.16]: k.lathe([[0.0, y], [REEL_R - 0.03, y], [REEL_R, y + 0.03], [REEL_R, y + 0.13], [REEL_R - 0.03, y + 0.16], [0.10, y + 0.16], [0.10, y + 0.15], [0.0, y + 0.15]], Kit.HERE, m.birch, 0.012, 44)
	_reel_end(k)
	k.tint = Color(0.52, 0.155, 0.115)
	var p := []
	var rows := 110
	for i in rows * 2 + 1:
		var v := i / float(rows * 2)
		p.append([_radius(v) + (0.011 if i % 2 == 1 else 0.0), 0.16 + v * (REEL_HIGH - 0.32)])
	const SIDES := 44
	k.lathe(p, Kit.HERE, m.yarn, 0.0, SIDES)
	# The smoothed ridges used to disappear at paw height. Keep the valleys
	# in shade and wind the last few strands diagonally across the others.
	var thread: Kit.Buf = k._bufs[m.yarn]
	var first := thread.c.size() - p.size() * (SIDES + 1)
	for i in p.size():
		var shade := (0.59 if i % 2 == 0 else 1.05) + 0.06 * sin(i * 2.6)
		for j in SIDES + 1:
			thread.c[first + i * (SIDES + 1) + j] = Color(0.52 * shade, 0.155 * shade, 0.115 * shade)
	for i in 8:
		k.tint = Color(0.54 + 0.055 * sin(i * 3.8), 0.16, 0.115)
		var wrap := []
		var start := i * 2.71
		for j in 57:
			var t := j / 56.0
			var a := start + TAU * t
			var v := 0.085 + 0.114 * i + (0.047 if i % 2 == 0 else -0.047) * sin(a) + t * 0.024
			var r := _radius(v) + 0.016 - 0.036 * pow(absf(2.0 * t - 1.0), 12.0)
			wrap.append(Vector3(cos(a) * r, 0.16 + v * (REEL_HIGH - 0.32), sin(a) * r))
		k.tube(wrap, 0.012, Kit.HERE, m.yarn, false, 0, 6)
	var loose := []
	# The slanting turn eases out of the winding and over the lip. The
	# buried end is invisible even when the cat climbs up beside it.
	for j in 16:
		var t := j / 16.0
		var a := 2.4 - 1.38 * (1.0 - t)
		var y := REEL_HIGH * 0.62 + 0.20 * (1.0 - pow(t, 4.0))
		var r := _radius((y - 0.16) / (REEL_HIGH - 0.32)) + lerpf(-0.025, 0.017, smoothstep(0.0, 0.35, t))
		r = lerpf(r, REEL_R + 0.075, smoothstep(0.70, 1.0, t))
		loose.append(Vector3(cos(a) * r, y, sin(a) * r))
	for i in 26:          # the end hangs down and lies on the books
		var a := 2.4 + i * 0.11
		var y := maxf(REEL_HIGH * 0.62 - i * 0.16, 0.03)
		var radius := REEL_R + 0.075 + maxf(i - 12, 0) * 0.03
		loose.append(Vector3(cos(a) * radius, y, sin(a) * radius))
	k.tube(loose, 0.014, Kit.HERE, m.yarn, true, 2, 8)
	k.tint = Color.WHITE
	k.frame = save


static func _radius(v: float) -> float:
	return REEL_R - 0.015 + 0.045 * sin(v * PI) + 0.012 * sin(v * 41.0) + 0.006 * sin(v * 97.0)


## The paper seal is worn through in the centre where the spindle went.
static func _reel_end(k: Kit) -> void:
	var y := REEL_HIGH
	k.tint = Color(0.15, 0.078, 0.033)
	k.lathe([[0.099, y + 0.001], [0.090, y + 0.001], [0.082, y - 0.008], [0.0, y - 0.008]], Kit.HERE, m.birch, 0.0, 32)
	k.tint = Color(0.98, 0.90, 0.68)
	k.lathe([[0.45, y - 0.003], [0.45, y + 0.002], [0.105, y + 0.002], [0.105, y - 0.002]], Kit.HERE, m.birch, 0.0, 48)
	k.tint = Color(0.38, 0.075, 0.042)
	for r: float in [0.125, 0.405, 0.428]:
		k.lathe([[r + 0.005, y + 0.003], [r - 0.005, y + 0.003]], Kit.HERE, m.birch, 0.0, 48)
	# Read from beside the metronome, with the rod to the left.
	Letters.stamp(k, "COTTON", 0.073, m.birch, Kit.put(0, y + 0.004, -0.257, 0, -90))
	Letters.stamp(k, "40", 0.109, m.birch, Kit.put(0, y + 0.004, 0.246, 0, -90))
	for side: float in [-1.0, 1.0]:
		for i in 3:
			k.box(Vector3(0.065 + i * 0.023, 0.002, 0.011), Vector3(0.27 * side, y + 0.003, (i - 1) * 0.034), m.birch, 0.0)


# --- bodies ---

static func bodies(parent: Node3D) -> void:
	var b := _body(parent, "Case", &"wood")
	_shape(b, _box(Vector3(2.60, 0.42, 2.90)), Vector3(0, 0.21, 0))
	var hull := ConvexPolygonShape3D.new()
	var p := PackedVector3Array()
	for sx: float in [-1.0, 1.0]: for sz: float in [-1.0, 1.0]:
		p.append(Vector3(FOOT.x * sx, LOW - 0.02, FOOT.y * sz))
		p.append(Vector3(HEAD.x * sx, HIGH, HEAD.y * sz))
	hull.points = p
	_shape(b, hull, Vector3.ZERO)
	_shape(b, _box(Vector3(HEAD.x * 2 + 0.1, 0.42, HEAD.y * 2 + 0.1)), Vector3(0, HIGH + 0.16, 0))
	var y := _body(parent, "Yarn", &"fabric")
	var can := CylinderShape3D.new()
	can.radius = REEL_R + 0.02
	can.height = REEL_HIGH
	_shape(y, can, REEL + Vector3.UP * REEL_HIGH * 0.5)


static func _body(parent: Node3D, title: String, surf: StringName) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.name = title
	b.collision_layer = World.L_FURNITURE
	b.collision_mask = 0
	Kit.mark(b, surf)
	b.set_meta(&"dust", 0.4)
	b.add_to_group(&"climbable")
	parent.add_child(b)
	return b


static func _box(size: Vector3) -> BoxShape3D:
	var s := BoxShape3D.new()
	s.size = size
	return s


static func _shape(b: StaticBody3D, s: Shape3D, at: Vector3) -> void:
	var c := CollisionShape3D.new()
	c.shape = s
	c.position = at
	b.add_child(c)
