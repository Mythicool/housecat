extends RefCounted
## What the metronome looks like: the walnut case with its scale and key, the rod with its notches, the brass weight, and the reel of yarn that is the way up to it.
## Everything is drawn in the space of the machine (origin: middle of its underside on the plinth), rod and weight in the space of the front (FRONT): x south, y up along the leaning face, z out of it, to the west.

const Giant := preload("res://src/under/giant.gd")
const Letters := preload("res://src/under/spire/letters.gd")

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
		for s: float in [-1.0, 1.0]: k.rod(f * Vector3(s * 0.80, 0.45, 0.012), f * Vector3(s * 0.40, 4.75, 0.012), 0.035, m.walnut, 2)
		k.rod(f * Vector3(-0.80, 0.45, 0.012), f * Vector3(0.80, 0.45, 0.012), 0.035, m.walnut, 2)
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
	# where the pin of the rod comes out
	k.lathe([[0.0, 0.0], [0.24, 0.0], [0.24, 0.035], [0.20, 0.06], [0.10, 0.07], [0.10, 0.24], [0.0, 0.24]], Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(PIN.x, PIN.y, 0.0)), m.brass, 0.010, 36)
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


## Butterfly key, in its own space: it turns around z.
static func key(k: Kit) -> void:
	k.lathe([[0.0, 0.0], [0.15, 0.0], [0.15, 0.03], [0.065, 0.05], [0.065, 0.42], [0.0, 0.42]], Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, 0)), m.brass, 0.008, 28)
	for s: float in [-1.0, 1.0]:
		var wing := []
		for i in 25:
			var a := TAU * i / 24.0
			wing.append(Vector3(s * (0.27 + 0.20 * cos(a)), 0.17 * sin(a) * (1.0 + 0.25 * cos(a)), 0.36))
		k.tube(wing, 0.045, Kit.HERE, m.brass, false, 0, 12)


# --- what swings. Origin: the pin ---

static func rod(k: Kit) -> void:
	k.box(Vector3(0.105, LONG + 0.35, 0.040), Vector3(0, (LONG - 0.35) * 0.5, 0), m.steel, 0.010)
	k.lathe([[0.0, -0.05], [0.15, -0.05], [0.15, 0.03], [0.11, 0.06], [0.05, 0.065], [0.05, 0.10], [0.0, 0.10]], Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), m.brass, 0.008, 32)
	k.tint = Color(0.12, 0.10, 0.09)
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
	k.box(Vector3(0.115, 0.020, 0.012), Vector3(0, -0.24, BOB.z * 0.5 + 0.044), m.ink, 0.0)
	k.sphere(Vector3(0.02, 0.02, 0.008), Vector3(0.0, 0.25, BOB.z * 0.5), m.steel, 12)


# --- the way up ---

## Somebody has wound far too much yarn on it. Claws like that.
static func reel(k: Kit) -> void:
	var save := k.frame
	k.frame = save * Transform3D(Basis.IDENTITY, REEL)
	k.tint = Color(1.0, 0.92, 0.80)
	for y: float in [0.0, REEL_HIGH - 0.16]: k.lathe([[0.0, y], [REEL_R - 0.03, y], [REEL_R, y + 0.03], [REEL_R, y + 0.13], [REEL_R - 0.03, y + 0.16], [0.10, y + 0.16], [0.10, y + 0.15], [0.0, y + 0.15]], Kit.HERE, m.birch, 0.012, 44)
	k.tint = Color(0.42, 0.17, 0.15)
	var p := []
	var rows := 110
	for i in rows * 2 + 1:
		var v := i / float(rows * 2)
		p.append([REEL_R - 0.015 + 0.045 * sin(v * PI) + (0.011 if i % 2 == 1 else 0.0) + 0.012 * sin(v * 41.0) + 0.006 * sin(v * 97.0), 0.16 + v * (REEL_HIGH - 0.32)])
	k.lathe(p, Kit.HERE, m.yarn, 0.0, 44)
	var loose := []
	for i in 26:          # the end hangs down and lies on the books
		var a := 2.4 + i * 0.11
		var y := maxf(REEL_HIGH * 0.62 - i * 0.16, 0.03)
		loose.append(Vector3(cos(a) * (REEL_R + 0.06 + maxf(i - 12, 0) * 0.03), y, sin(a) * (REEL_R + 0.06 + maxf(i - 12, 0) * 0.03)))
	k.tube(loose, 0.022, Kit.HERE, m.yarn, true, 2, 8)
	k.tint = Color.WHITE
	k.frame = save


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
