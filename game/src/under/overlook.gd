extends RefCounted
## Where the cat arrives: the sleeve of a giant tweed coat, a bolster of moss-green velvet as a slide, and a velvet cushion on an old suitcase, 2.4 m above the floor.
## Room is left for the bellows at (24.2, 2.4, -2.35), and the east edge is free: the bridge begins at (25.5, 2.4, 0). Shoe boxes are the steps down to the floor, north and south.

const Giant := preload("res://src/under/giant.gd")
const Work := preload("res://src/under/shell_work.gd")
const Close := preload("res://src/under/close.gd")
const Velvet := preload("res://src/under/welcome/velvet.gd")
const Welcome := preload("res://src/under/welcome/welcome.gd")
const Shoebox := preload("res://src/under/welcome/shoebox.gd")
const Letters := preload("res://src/under/spire/letters.gd")

const TOP := 2.4
const DECK := Rect2(18.05, -3.5, 7.45, 7.0)    ## x, z of the cushion
const MOSS := Color(0.175, 0.268, 0.178)
const MOUTH := Vector3(20.45, 4.55, 0.0)       ## the middle of the opening of the sleeve


const FOOT := Vector3(19.5, 2.38, 2.55)        ## the lamp: its foot, its head, and where it shines
const HEAD := Vector3(21.15, 6.35, 1.75)
const AIM := Vector3(22.9, 2.4, 0.0)
const HORN := {"color": Color(0.32, 0.20, 0.12), "dust": 0.4, "worn": 0.9}
const CARD := {"dust": 0.85, "worn": 0.8, "grime": 0.8}
const BOXES := [          ## place, size, turn in degrees, colour
	[Vector3(21.9, 0.5, -4.52), Vector3(3.6, 1.25, 1.75), 3.0, Color(0.52, 0.58, 0.60)], [Vector3(22.3, 0.5, -6.05), Vector3(2.9, 0.62, 1.55), -5.0, Color(0.74, 0.69, 0.60)],
	[Vector3(21.8, 0.5, 4.55), Vector3(3.4, 1.25, 1.75), -4.0, Color(0.62, 0.38, 0.31)], [Vector3(22.4, 0.5, 6.10), Vector3(2.8, 0.62, 1.55), 6.0, Color(0.80, 0.77, 0.66)]]

## What has stood on the cushion for years and has sunk into it: x and z, radius, how deep
const HEAVY := [[Vector2(19.5, 2.55), 0.88, 0.040], [Vector2(24.2, -2.35), 0.38, 0.030], [Vector2(22.75, -2.85), 0.22, 0.045], [Vector2(24.74, 1.46), 0.13, 0.026]]

static var _mats := {}                         ## asked for before the drawing begins, because that happens on another core
static var _solids: Array[Array] = []          ## [size, place, surface, dust, climb]


static func build(zone: Node3D, under: Node3D) -> void:
	var velvet := Velvet.new()
	zone.add_child(velvet)
	await velvet.prepare(MOSS, under)
	_mats["velvet"] = velvet.plain
	await _ask(under)
	_solids.clear()
	var sewing: Array[ArrayMesh] = []
	Work.show(zone, "Overlook", await Work.mesh(under, func(k: Kit) -> void:
		_suitcase(k)
		_cushion(k, sewing)
		_bolster(k)
		_boxes(k)
		_lamp(k)))
	velvet.stitches = Work.show(zone, "Stitches", sewing[0], false)
	Work.show(zone, "Sleeve", await Work.mesh(under, func(k: Kit) -> void: _sleeve(k)))
	for b in _solids: Giant.block(zone, b[0], b[1], b[2], b[4]).set_meta(&"dust", b[3])
	_solids.clear()
	_mats.clear()
	for w: Array in HEAVY: velvet.weigh(w[0], w[1], w[2])
	await velvet.build(under)
	_shine(zone, under)
	await under.call(&"breath")
	await _things(zone, under)
	var welcome := Welcome.new()
	zone.add_child(welcome)
	await welcome.build(under, velvet)


static func _ask(under: Node3D) -> void:
	var list := {
		"hide": ["leather", Color(0.42, 0.25, 0.14), 2.2, {"dust": 0.8, "worn": 0.9, "grime": 0.8}], "dark": ["leather", Color(0.20, 0.12, 0.08), 1.8, {"dust": 0.7, "worn": 0.9, "grime": 0.6}],
		"brass": ["brass", Color.WHITE, 2.0, {"dust": 0.7, "worn": 0.8, "grime": 0.8}],
		"cord": ["sisal", Color(0.72, 0.62, 0.36), 0.8, {"dust": 0.4, "worn": 0.0, "grime": 0.6}], "lining": ["cotton", Color(0.60, 0.47, 0.34), 1.5, {"dust": 0.2, "worn": 0.0, "grime": 0.8}],
		"label": ["paper", Color(0.88, 0.82, 0.68), 2.0, CARD], "foot": ["brass", Color(0.95, 0.90, 0.82), 2.0, {"dust": 0.55, "worn": 0.8, "grime": 0.8}],
		"shade": ["gloss", Color(0.10, 0.27, 0.16), 2.0, {"dust": 0.7, "worn": 0.5, "grime": 0.5}]}
	for i in BOXES.size(): list["box%d" % i] = ["paper", BOXES[i][3], 2.0, CARD]
	for n: String in list:
		_mats[n] = Giant.old(list[n][0], list[n][1], list[n][2], list[n][3])
		await under.call(&"breath")
	_mats["tweed"] = _tweed()
	_mats["enamel"] = Mats.plain(Color(0.95, 0.92, 0.84), 0.5)
	await under.call(&"breath")
	await Giant.prepare(under, &"button", 20.0, HORN)


# --- what one stands on ---

static func _suitcase(k: Kit) -> void:
	var hide: Material = _mats.hide
	var dark: Material = _mats.dark
	var brass: Material = _mats.brass
	var c := Vector3(21.72, 1.0, 0.0)
	k.box(Vector3(7.1, 1.06, 6.7), c + Vector3(0, 0.02, 0), hide, 0.14)
	k.box(Vector3(7.16, 0.05, 6.76), c + Vector3(0, 0.14, 0), brass, 0.015)          # the seam where it opens
	var face := c + Vector3(3.55, 0, 0)
	# Piping follows the rounded corners. Skip the studs under the straps.
	for y: float in [-0.37, 0.40]:
		var welt := []
		for p: Vector2 in Kit.round_rect(7.112, 6.712, 0.15, 6):
			welt.append(c + Vector3(p.x, y, p.y))
		welt.append(welt[0])
		k.tube(welt, 0.021, Kit.HERE, dark, false, 0, 8)
		for i in range(-8, 9):
			if absi(i) == 6: continue
			k.sphere(Vector3(0.019, 0.029, 0.029), face + Vector3(0.019, y, i * 0.35), brass, 10)
	for s: float in [-1.0, 1.0]:
		var corner := c + Vector3(3.29, -0.24, s * 3.09)
		k.box(Vector3(0.62, 0.62, 0.62), corner, dark, 0.16)
		for y: float in [-0.10, 0.10]:
			for d: float in [-0.105, 0.105]:
				k.sphere(Vector3(0.016, 0.026, 0.026), corner + Vector3(0.31, y, d), brass, 10)
				k.sphere(Vector3(0.026, 0.026, 0.016), corner + Vector3(d, y, s * 0.31), brass, 10)
		_clasp(k, face + Vector3(0, 0, s * 2.10))
	_handle(k, face)
	_solids.append([Vector3(7.1, 1.1, 6.7), c, &"fabric", 0.4, false])


static func _clasp(k: Kit, at: Vector3) -> void:
	var brass: Material = _mats.brass
	var dark: Material = _mats.dark
	k.box(Vector3(0.07, 1.0, 0.42), at + Vector3(0.02, 0.02, 0), dark, 0.03)
	for s: float in [-1.0, 1.0]:
		for i in 17:
			var y := -0.405 + i * 0.052
			if y > -0.10 and y < 0.36: continue
			var loop := at + Vector3(0.055, y, s * 0.155)
			k.tube([loop + Vector3(-0.005, -0.021, -0.002), loop + Vector3(0.003, -0.015, 0),
				loop + Vector3(0.003, 0.014, 0.002), loop + Vector3(-0.005, 0.021, 0.003)],
				0.004, Kit.HERE, _mats.cord, false, 0, 5)
		k.box(Vector3(0.052, 0.201, 0.545), at + Vector3(0.070, 0.14 + s * 0.109, 0), brass, 0.019)
		for d: float in [-1.0, 1.0]:
			_case_screw(k, at + Vector3(0.096, 0.14 + s * 0.146, d * 0.218), at.z + 0.72 * s + 1.32 * d)
	# A pin passes through three barrels. Leave a sliver of it visible
	# on either side of the moving middle knuckle.
	var pin := at + Vector3(0.108, 0.264, 0)
	k.rod(pin + Vector3.FORWARD * 0.169, pin + Vector3.BACK * 0.169, 0.019, brass)
	for i in range(-1, 2):
		var h := 0.091 if i == 0 else 0.034
		var axis := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), pin + Vector3.BACK * i * 0.129)
		k.lathe([[0.018, -h], [0.032, -h], [0.036, -h + 0.005], [0.036, h - 0.005],
			[0.032, h], [0.018, h]], axis, brass, 0.001, 24)
	_keyway(k, at)


static func _case_screw(k: Kit, at: Vector3, angle: float) -> void:
	var face := Transform3D(Basis(Vector3.BACK, -PI * 0.5), at)
	k.lathe([[0.020, -0.002], [0.021, 0.003], [0.017, 0.009], [0.013, 0.010], [0, 0.010]],
		face, _mats.brass, 0.001, 16)
	k.box(Vector3(0.002, 0.0045, 0.032), Transform3D(Basis(Vector3.RIGHT, angle),
		at + Vector3.RIGHT * 0.0098), _mats.dark, 0.0007)


## The hasp is cut through, with a dark recess and a lip across the foot.
## Facing out of the case, local right runs towards the north shoebox.
static func _keyway(k: Kit, at: Vector3) -> void:
	var brass: Material = _mats.brass
	var face := Transform3D(Basis(Vector3.FORWARD, Vector3.UP, Vector3.RIGHT), at + Vector3.RIGHT * 0.116)
	var outline := [Vector2(-0.091, 0.011), Vector2(-0.017, 0.011)]
	for i in 29:
		var a := lerpf(-2.77, 2.77, i / 28.0)
		outline.append(Vector2(0.032 * sin(a), 0.094 + 0.032 * cos(a)))
	outline.append_array([Vector2(0.017, 0.011), Vector2(0.091, 0.011), Vector2(0.091, 0.235),
		Vector2(0.085, 0.264), Vector2(-0.085, 0.264), Vector2(-0.091, 0.235)])
	k.box(Vector3(0.013, 0.16, 0.105), at + Vector3(0.101, 0.073, 0), _mats.dark, 0.004)
	k.extrude(outline, 0.034, face, brass, 0.0035)
	k.extrude([[-0.091, 0.015], [-0.091, -0.012], [-0.073, -0.032],
		[0.073, -0.032], [0.091, -0.012], [0.091, 0.015]], 0.040, face, brass, 0.004)
	for s: float in [-1.0, 1.0]:
		k.sphere(Vector3(0.005, 0.009, 0.009), at + Vector3(0.136, -0.006, s * 0.063), brass, 10)
	# Stamped ribs and the small four-point star aligned with the key.
	for y: float in [0.16, 0.178, 0.196]:
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(0.005, 0.006, 0.038), at + Vector3(0.133, y, 0.055 * s), brass, 0.002)
	var tint := k.tint
	k.tint = Color("966c3e")
	k.extrude([[0, 0.144], [0.008, 0.169], [0.03, 0.178], [0.008, 0.187],
		[0, 0.212], [-0.008, 0.187], [-0.03, 0.178], [-0.008, 0.169]],
		0.005, face * Kit.put(0, 0, 0.017), brass, 0.001)
	k.tint = tint


## A handle hanging from its pivots. The leather clears the floor and sits
## inside the cushion's lip so it stays out of the way of the bridge.
static func _handle(k: Kit, at: Vector3) -> void:
	var brass: Material = _mats.brass
	for s: float in [-1.0, 1.0]:
		var pivot := at + Vector3(0, -0.025, s * 0.745)
		k.box(Vector3(0.055, 0.232, 0.285), pivot, _mats.dark, 0.026)
		k.box(Vector3(0.041, 0.18, 0.24), pivot + Vector3.RIGHT * 0.045, brass, 0.019)
		for d: float in [-1.0, 1.0]:
			k.sphere(Vector3(0.037, 0.058, 0.035), pivot + Vector3(0.081, 0, d * 0.078), brass, 12)
		k.rod(pivot + Vector3(0.098, 0, -0.085), pivot + Vector3(0.098, 0, 0.085), 0.026, brass)
		var hinge := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), pivot + Vector3.RIGHT * 0.098)
		k.lathe([[0.024, -0.044], [0.041, -0.044], [0.048, -0.039], [0.048, 0.039],
			[0.041, 0.044], [0.024, 0.044]], hinge, _mats.dark, 0.002, 22)
		k.tube([pivot + Vector3(0.098, -0.009, 0), at + Vector3(0.123, -0.172, s * 0.68),
			at + Vector3(0.145, -0.252, s * 0.53), at + Vector3(0.145, -0.26, s * 0.425)],
			[0.039, 0.049, 0.055, 0.055], Kit.HERE, _mats.dark, true, 0, 18)
		var ferrule := Transform3D(Basis(Vector3.RIGHT, s * PI * 0.5), at + Vector3(0.145, -0.26, 0))
		k.lathe([[0.061, 0.435], [0.071, 0.435], [0.074, 0.440], [0.074, 0.451],
			[0.067, 0.457], [0.065, 0.478], [0.070, 0.482], [0.070, 0.491],
			[0.067, 0.496], [0.049, 0.496]], ferrule, brass, 0.001, 24)
	var grip := at + Vector3(0.145, -0.26, 0)
	k.tube([grip + Vector3.FORWARD * 0.449, grip, grip + Vector3.BACK * 0.449],
		[0.066, 0.077, 0.066], Kit.HERE, _mats.hide, false, 1, 20)
	# Waxed lacing crosses over the join in the wrapped leather. The
	# stitches follow the grip's taper and turn under at each end.
	k.tube([grip + Vector3(0.066, 0, -0.439), grip + Vector3(0.077, 0, 0),
		grip + Vector3(0.066, 0, 0.439)], 0.003, Kit.HERE, _mats.dark, false, 0, 6)
	for i in range(-8, 9):
		for slant: float in [-1.0, 1.0]:
			var lace := []
			for step: Vector3 in [Vector3(-0.008, -0.018, -0.022), Vector3(0.001, -0.015, -0.017),
					Vector3(0.0065 + 0.0036 * slant, 0, 0), Vector3(0.001, 0.015, 0.017), Vector3(-0.008, 0.018, 0.022)]:
				var z := i * 0.050 + step.z
				var radius := 0.077 - absf(z) * 0.011 / 0.449
				lace.append(grip + Vector3(radius + step.x, slant * step.y, z))
			k.tube(lace, 0.0033, Kit.HERE, _mats.cord, false, 0, 6)


## Its sides and the two cords around it. The tufted upper side is welcome/velvet.gd.
static func _cushion(k: Kit, sewing: Array[ArrayMesh]) -> void:
	var mid := Vector3(DECK.get_center().x, 0, DECK.get_center().y)
	# The top is an open sheet. Meet its hem (velvet_cut at rim zero)
	# with the straight part of the boxing, before it rounds off into the seat.
	var hem := TOP + 0.016 - 0.42
	var bottom := 1.51
	var cap := hem + 0.13
	var ring := Kit.round_rect(DECK.size.x, DECK.size.y, 0.115, 6)
	# The velvet is brushed from above. The upright band is dyed cotton
	# so that its grain runs down the sides as well as around the seat.
	var tint := k.tint
	k.tint = Color(0.30, 0.60, 0.46)
	k.extrude(ring, cap - bottom, Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), Vector3(mid.x, (bottom + cap) * 0.5, mid.z)), _mats.lining, 0.105)
	k.tint = tint
	for y: float in [hem, 1.64]:
		# Both ends need the same tangent. Join halfway along the
		# straight side by the wall, away from the four turns.
		var p := [Vector3(DECK.position.x, y, mid.z)]
		for i in ring.size():
			var q: Vector2 = ring[(i + ring.size() / 2) % ring.size()]
			p.append(Vector3(mid.x + q.x, y, mid.z + q.y))
		p.append(p[0])
		const SIDES := 14
		k.tube(p, 0.055, Kit.HERE, _mats.cord, false, 0, SIDES)
		# Wind the fibres across the welt. Changing the UVs keeps both
		# long runs straight without adding a coil of geometry.
		var cord: Kit.Buf = k._bufs[_mats.cord]
		for i in range(cord.uv.size() - p.size() * (SIDES + 1), cord.uv.size()):
			var uv := cord.uv[i]
			cord.uv[i] = Vector2(uv.x, uv.y * 0.50 + uv.x * 0.29)
	var thread := Kit.new()
	_running_stitch(thread, mid, ring, hem, 1.64)
	Velvet.sew_buttons(thread, _mats.lining)
	sewing.append(thread.mesh())
	_solids.append([Vector3(DECK.size.x - 0.2, 0.9, DECK.size.y - 0.2), Vector3(mid.x, TOP - 0.45, mid.z), &"fabric", 0.2, false])


## Walk the same rounded outline as the piping, from one end at the
## brick wall round the front and back to the other end at the wall.
static func _running_stitch(k: Kit, mid: Vector3, ring: Array, high: float, low: float) -> void:
	var tint := k.tint
	var path := PackedVector3Array()
	var along := PackedFloat32Array([0.0])
	for i in ring.size():
		var p: Vector2 = ring[(i + ring.size() / 2) % ring.size()]
		path.append(mid + Vector3(p.x, 0, p.y))
		if i > 0: along.append(along[-1] + path[i].distance_to(path[i - 1]))
	var count := roundi(along[-1] / 0.063)
	var pitch := along[-1] / count
	for edge: float in [low + 0.086, high - 0.086]:
		var thread := []
		var segment := 0
		k.tint = Color("374b3d")
		for i in count:
			var y := edge + 0.0018 * sin(i * 0.72 + edge)
			for j in 4:
				var end := j == 0 or j == 3
				var dist: float = pitch * (i + 0.5) + [-0.024, -0.016, 0.016, 0.024][j]
				while dist > along[segment + 1]: segment += 1
				var dir := (path[segment + 1] - path[segment]).normalized()
				var out := Vector3.UP.cross(dir)
				var p := path[segment] + dir * (dist - along[segment]) + Vector3.UP * (y + (j - 1.5) * 0.0008)
				thread.append(p + out * (-0.006 if end else 0.004))
				if end:
					var hole := p + out * 0.0013 + dir * (0.004 if j == 0 else -0.004)
					k.quad(hole + Vector3.UP * 0.005, hole - dir * 0.0055, hole - Vector3.UP * 0.005, hole + dir * 0.0055, _mats.lining)
		k.tint = Color("ffdc9b")
		k.tube(thread, 0.0045, Kit.HERE, _mats.lining, false, 0, 5)
	k.tint = tint


## The slide. A long roll that leans against the mouth of the sleeve and runs out flat on the cushion. Behind it is an empty corner.
static func _bolster(k: Kit) -> void:
	var velvet: Material = _mats.velvet
	var cord: Material = _mats.cord
	var line: Array[Vector2] = []          # x, y of the top, from the sleeve to the cushion
	for i in 17:
		var u := i / 16.0
		line.append(Vector2(lerpf(20.55, 23.35, u), lerpf(4.02, TOP + 0.01, _slope(u))))
	var width := 1.32
	var nose := func(u: float) -> float: return 0.16 * pow(smoothstep(0.86, 1.0, u), 2.0)          # its end rolls down into the cushion. Flat, it lay level with the tufts, and they came through in half moons
	var f := func(u: float, v: float) -> Vector3:
		var i := u * 16.0
		var a := line[int(minf(floorf(i), 15.0))].lerp(line[int(minf(floorf(i), 15.0)) + 1], i - minf(floorf(i), 15.0))
		var s := lerpf(-1.0, 1.0, v)
		var ease_ := pow(absf(s), 3.5)
		return Vector3(a.x, a.y - 0.03 * sin(u * PI * 6.0) * sin(u * PI * 6.0) - ease_ * minf(a.y - TOP + 0.10, 0.55) - nose.call(u), s * width)
	k.sheet(64, 28, f, Kit.HERE, velvet, Vector2(3.4, 2.7))
	_back(k, 20.55, 4.02, width - 0.035)
	# The cheeks. Their upper edge hides below the velvet, and they run out inside of the cushion. There they are still thicker than their rounded edge: running out flat, the outline crossed itself, and then the kit leaves both sides out.
	var side := [Vector2(20.555, TOP - 0.3)]
	for q in line: if q.y > TOP + 0.27: side.append(Vector2(maxf(q.x, 20.555), q.y - 0.45))
	side.append(Vector2(side[-1].x + 0.05, TOP - 0.3))
	k.extrude(side, width * 2.0 - 0.10, Kit.HERE, _mats.lining, 0.05)
	for s: float in [-1.0, 1.0]:
		var p := []
		for i in line.size(): p.append(Vector3(line[i].x, maxf(line[i].y - minf(line[i].y - TOP + 0.06, 0.5), TOP) + 0.01 - nose.call(i / 16.0), s * (width - 0.005)))
		p.append((p[-1] as Vector3) + Vector3(0.10, -0.12, 0.0))          # it ends in the seam of the cushion
		k.tube(p, 0.045, Kit.HERE, cord, true, 2, 10)
	for i in 8:
		var a := line[i * 2]
		var b := line[i * 2 + 2]
		var d := b - a
		_solids.append([Vector3(d.length() + 0.03, 0.50, width * 1.75), Transform3D(Basis(Vector3.BACK, d.angle()), Vector3((a.x + b.x) * 0.5, (a.y + b.y) * 0.5, 0.0) + Basis(Vector3.BACK, d.angle()) * Vector3(0, -0.27, 0)), &"fabric", 0.2, false])
		# The roll is stuffed. With nothing below the plate a cat came in through the velvet, from the side or from behind, and saw only black.
		var stuffed := minf(a.y, b.y) - 0.42 - TOP
		if stuffed > 0.03: _solids.append([Vector3(b.x - a.x, stuffed, width * 2.0 - 0.10), Vector3((a.x + b.x) * 0.5, TOP + stuffed * 0.5, 0.0), &"fabric", 0.2, false])


## The back of the slide, for whoever walks around it: plain cloth like its sides, with a cord around it, and a slit where it was stuffed and sewn up by hand. In velvet it was a black square, because velvet that one looks at from the front takes all light.
static func _back(k: Kit, x: float, high: float, width: float) -> void:
	var top := func(s: float) -> float: return high - 0.55 * pow(absf(s), 3.5)
	k.sheet(28, 20, func(u: float, v: float) -> Vector3:
		var s := lerpf(1.0, -1.0, u)
		var y := lerpf(TOP - 0.05, top.call(s), v)
		var full := (1.0 - pow(absf(s), 4.0)) * pow(sin(PI * clampf(v, 0.0, 1.0)), 0.7)
		var folds := 0.010 * sin(s * 31.0 + sin(v * 5.0) * 2.0) * pow(absf(v - 0.5) * 2.0, 2.0)          # the cloth is gathered into the seam
		return Vector3(x - 0.004 - 0.075 * full - folds * (1.0 - pow(absf(s), 8.0)), y, s * (width - 0.012)), Kit.HERE, _mats.lining, Vector2(2.6, 1.6))
	var seam := [Vector3(x, TOP - 0.02, width)]
	for i in 25: seam.append(Vector3(x, top.call(lerpf(1.0, -1.0, i / 24.0)), lerpf(width, -width, i / 24.0)))
	seam.append(Vector3(x, TOP - 0.02, -width))
	k.tube(seam, 0.042, Kit.HERE, _mats.cord, false, 1, 10)
	for i in 11:
		var z := lerpf(-0.42, 0.42, i / 10.0)
		var y := TOP + 0.80 + 0.03 * sin(i * 1.7)
		var out := x - 0.004 - 0.075 * 0.98
		k.tube([Vector3(out + 0.012, y - 0.055, z - 0.012), Vector3(out - 0.010, y - 0.02, z - 0.004), Vector3(out - 0.010, y + 0.02, z + 0.006), Vector3(out + 0.012, y + 0.055, z + 0.014)], 0.0075, Kit.HERE, _mats.dark, true, 1, 6)


static func _slope(u: float) -> float:
	return smoothstep(-0.18, 1.0, u) * 1.09 - 0.09 if u < 1.0 else 1.0


# --- the coat ---

static func _tweed() -> Material:
	Close.need_cracks()
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/under/tweed.gdshader")
	Close.give_maps(m)
	return m


## It hangs down from the dark above the wall and ends over the bolster. Tweed outside, striped lining inside, a turned cuff with three buttons.
static func _sleeve(k: Kit) -> void:
	var tweed: Material = _mats.tweed
	var lining: Material = _mats.lining
	var way: Array[Vector3] = [MOUTH, MOUTH + Vector3(-0.75, 0.62, -0.75), Vector3(18.75, 6.5, -2.0), Vector3(18.35, 8.6, -3.0), Vector3(18.2, 11.4, -3.6)]
	var wide: Array[float] = [0.78, 0.80, 0.92, 1.05, 1.25]
	for layer in 2:
		var f := func(u: float, v: float) -> Vector3:
			var t := v * (way.size() - 1)
			var i := int(minf(floorf(t), way.size() - 2.0))
			var w := t - i
			var a := way[maxi(i - 1, 0)]
			var d := way[mini(i + 2, way.size() - 1)]
			var at := way[i].cubic_interpolate(way[i + 1], a, d, w)
			var ahead := way[i].cubic_interpolate(way[i + 1], a, d, minf(w + 0.02, 1.02))
			var behind := way[i].cubic_interpolate(way[i + 1], a, d, w - 0.02)
			var along := (ahead - behind).normalized()
			var x := along.cross(Vector3.UP).normalized()
			var y := x.cross(along)
			var turn := (u if layer == 0 else -u) * TAU
			var r := lerpf(wide[i], wide[i + 1], w)
			var fold := 0.085 * sin(v * 26.0 + 1.6 * sin(turn)) * smoothstep(0.10, 0.35, v) * (0.5 + 0.5 * cos(turn + 0.8)) + 0.035 * sin(turn * 3.0 + v * 9.0) + 0.02 * sin(turn * 7.0 - v * 14.0)
			r += fold - layer * 0.05
			# The lining folds shut round the bend before the masonry cuts
			# through the coat. Keep the open end clear of the sliding cat.
			if layer == 1:
				r *= 1.0 - smoothstep(0.18, 0.38, v) * 0.998
			return at + (x * cos(turn) * 1.08 + y * sin(turn) * 0.90) * r
		if layer == 0:
			k.sheet(56, 90, f, Kit.HERE, tweed, Vector2(5.4, 9.5))
		else:
			k.sheet(56, 36, func(u: float, v: float) -> Vector3: return f.call(u, v * 0.4), Kit.HERE, lining, Vector2(5.4, 3.8))
			var cloth: Kit.Buf = k._bufs[lining]
			for j in cloth.v.size():
				var shade := 1.0 - 0.99 * smoothstep(0.68, 2.05, cloth.v[j].distance_to(MOUTH))
				cloth.c[j] = Color(shade, shade, shade)
	# the cuff: a second, wider ring of cloth, thick at its edge
	var out := (way[0] - way[1]).normalized()
	var right := out.cross(Vector3.UP).normalized()
	var up := right.cross(out)
	var cuff := func(u: float, v: float) -> Vector3:
		var turn := u * TAU
		var r := 0.87 + 0.075 * sin(v * PI) + 0.03 * sin(turn * 3.0) + 0.02 * sin(turn * 5.0 + 1.0)
		return way[0] + out * lerpf(0.05, -0.62, v) + (right * cos(turn) * -1.08 + up * sin(turn) * 0.90) * r
	k.sheet(56, 10, cuff, Kit.HERE, tweed, Vector2(5.4, 0.8), 0.05)
	# Follow the rolled hem, including the changes of radius in the cuff.
	var piping := []
	for i in 113: piping.append(cuff.call(i / 112.0, 0.0))
	k.tube(piping, 0.018, Kit.HERE, _mats.dark, false, 0, 7)
	for i in 60:
		var stitch := []
		for j in 4:
			var u := (i + 0.12 + j * 0.24) / 60.0
			var p: Vector3 = cuff.call(u, 0.105)
			stitch.append(p + (p - MOUTH).normalized() * (-0.007 if j == 0 or j == 3 else 0.005))
		k.tube(stitch, 0.005, Kit.HERE, _mats.cord, false, 0, 5)
	for i in 3:
		var turn := 0.35 + i * 0.36
		var n := (right * cos(turn) * 1.08 + up * sin(turn) * 0.90).normalized()
		Giant.into(k, &"button", 20.0, Transform3D(Basis(out, n, out.cross(n)), way[0] - out * 0.30 + n * 1.0), HORN)


# --- steps, lamp and what lies about ---

static func _boxes(k: Kit) -> void:
	var printer := Shoebox.new()
	for i in BOXES.size():
		var a: Array = BOXES[i]
		var at := Transform3D(Basis(Vector3.UP, deg_to_rad(a[2])), a[0])
		var s: Vector3 = a[1]
		var card: Material = _mats["box%d" % i]
		var lid := minf(0.36, s.y * 0.45)
		k.box(Vector3(s.x - 0.10, s.y - 0.06, s.z - 0.10), at * Kit.put(0, s.y * 0.5 - 0.03, 0), card, 0.025)
		k.box(Vector3(s.x, lid, s.z), at * Kit.put(0, s.y - lid * 0.5, 0), card, 0.03)
		var out := signf((a[0] as Vector3).z)
		_box_finish(k, i, at, s, lid, out)
		printer.print_lid(k, _mats.label, at, s, lid, i)
		_solids.append([s, at * Kit.put(0, s.y * 0.5, 0), &"paper", 0.5, false])


## A folded paper edge, a brass finger pull and the stock ticket on the end
## facing the stairs. The same old paper takes the ink, so no new draw calls.
static func _box_finish(k: Kit, i: int, at: Transform3D, s: Vector3, lid: float, out: float) -> void:
	var paper: Material = _mats.label
	var front := at * Transform3D(Basis(Vector3.UP, PI if out < 0.0 else 0.0), Vector3(0, 0, out * (s.z * 0.5 - 0.05)))
	var y := (s.y - lid) * 0.49
	var h := minf(s.y * 0.36, 0.32)
	var label := front * Kit.put(s.x * -0.185, y, 0.005, 0.0, 0.0, -1.8 + i)
	var tint := k.tint
	k.box(Vector3(0.97, h, 0.013), label, paper, 0.003)
	k.tint = Color(0.16, 0.085, 0.045)
	for sign_: float in [-1.0, 1.0]:
		k.box(Vector3(0.927, 0.007, 0.003), label * Kit.put(0, h * 0.42 * sign_, 0.007), paper, 0.0)
		k.box(Vector3(0.007, h * 0.84, 0.003), label * Kit.put(0.46 * sign_, 0, 0.007), paper, 0.0)
	k.box(Vector3(0.008, h * 0.84, 0.003), label * Kit.put(0.138, 0, 0.007), paper, 0.0)
	Letters.stamp(k, ["WINTER", "OXFORD", "SUEDE", "LOAFER"][i], 0.075, paper, label * Kit.put(-0.16, 0, 0.0085))
	Letters.stamp(k, ["38", "42", "39", "41"][i], minf(h * 0.55, 0.15), paper, label * Kit.put(0.297, 0, 0.0085))
	# Raw card just under the printed wrap. Two folded corners at the short end.
	k.tint = Color(0.65, 0.52, 0.37)
	k.box(Vector3(s.x - 0.025, 0.016, s.z - 0.025), at * Kit.put(0, s.y - lid - 0.004, 0), paper, 0.006)
	for side: float in [-1.0, 1.0]:
		var x := side * (s.x * 0.5 - 0.082)
		k.box(Vector3(0.105, lid - 0.044, 0.008), front * Kit.put(x, s.y - lid * 0.5, 0.05), paper, 0.004)
		k.box(Vector3(0.017, lid - 0.044, s.z - 0.07), at * Kit.put(side * (s.x * 0.5 - 0.006), s.y - lid * 0.5, 0), paper, 0.004)
	k.tint = Color(0.013, 0.010, 0.008)
	var eye := front * Kit.put(0.42, y, 0.004, 0, 90)
	k.lathe([[0.088, 0.0], [0, 0.0]], eye, paper, 0.0, 32)
	k.tint = tint
	k.lathe([[0.102, -0.006], [0.098, 0.008], [0.082, 0.010], [0.077, 0.003], [0.077, -0.004]], eye, _mats.brass, 0.002, 32)


## An old desk lamp stands on the cushion as a beacon. Its light falls on the place where the cat lands.
static func _lamp(k: Kit) -> void:
	var brass: Material = _mats.foot
	var foot := FOOT
	k.lathe([[0, 0], [0.86, 0], [0.88, 0.05], [0.80, 0.15], [0.30, 0.24], [0.16, 0.36], [0.12, 0.52], [0, 0.52]], foot, brass, 0.03, 56)
	var head := HEAD
	k.tube([foot + Vector3(0, 0.45, 0), foot + Vector3(-0.15, 1.9, 0.10), foot + Vector3(-0.05, 3.3, 0.05), foot + Vector3(0.55, 4.25, -0.30), head + Vector3(-0.35, 0.36, 0.17), head + Vector3(0, 0.22, 0)], 0.075, Kit.HERE, brass, true, 1, 18)
	for p: Vector3 in [foot + Vector3(-0.15, 1.9, 0.10), foot + Vector3(-0.05, 3.3, 0.05)]: k.lathe([[0, 0], [0.12, 0], [0.14, 0.05], [0.12, 0.10], [0, 0.10]], p, brass, 0.02, 28)
	var shade := _shade()
	k.lathe([[0.62, -0.44], [0.60, -0.40], [0.47, -0.08], [0.24, 0.14], [0.11, 0.20], [0.10, 0.26], [0, 0.26]], shade, _mats.shade, 0.02, 56)
	k.lathe([[0, 0.12], [0.20, 0.10], [0.44, -0.10], [0.585, -0.40], [0.62, -0.44]], shade, _mats.enamel, 0.02, 56)
	k.lathe([[0.60, -0.455], [0.635, -0.455], [0.635, -0.42], [0.60, -0.42]], shade, brass, 0.005, 56)
	# The socket, a beaded switch chain hanging vertically from the tilted
	# shade, and the heavy turned end that can be seen from the steps.
	k.lathe([[0.105, -0.046], [0.14, -0.032], [0.14, 0.09], [0.115, 0.118]], shade, brass, 0.006, 32)
	var hook := shade * Vector3(0, -0.44, 0.61)
	k.rod(hook, hook + Vector3.DOWN * 0.91, 0.006, _mats.dark)
	for i in 23:
		k.sphere(0.016, hook + Vector3.DOWN * (0.016 + i * 0.039), brass, 8)
	k.lathe([[0, -0.15], [0.047, -0.13], [0.058, -0.10], [0.036, -0.045], [0.023, -0.014], [0.026, 0.0], [0, 0.0]], hook + Vector3.DOWN * 0.9, brass, 0.006, 18)
	_solids.append([Vector3(1.3, 0.24, 1.3), foot + Vector3(0, 0.12, 0), &"metal", 0.5, false])
	_solids.append([Vector3(0.22, 3.6, 0.22), foot + Vector3(-0.08, 1.9, 0.06), &"metal", 0.0, true])


static func _shade() -> Transform3D:
	var down := (AIM - HEAD).normalized()
	var x := down.cross(Vector3.BACK).normalized()
	return Transform3D(Basis(x, -down, x.cross(-down)), HEAD)


## The bulb and its light.
static func _shine(zone: Node3D, under: Node3D) -> void:
	var bulb := MeshInstance3D.new()
	bulb.name = "Bulb"
	var b := SphereMesh.new()
	b.radius = 0.17
	b.height = 0.36
	var glow := ShaderMaterial.new()
	glow.shader = load("res://shaders/under/bulb.gdshader")
	b.material = glow
	bulb.mesh = b
	bulb.transform = _shade() * Kit.put(0, -0.14, 0)
	bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	zone.add_child(bulb)
	var air: Node = under.get("air")
	if air: air.call(&"spot", &"overlook", HEAD + (AIM - HEAD).normalized() * 0.30, AIM, Color(1.0, 0.82, 0.58), 10.0, 12.0, 52.0, true)
	if air: air.call(&"fill", &"sleeve", Vector3(20.6, 5.7, 2.4), Color(1.0, 0.78, 0.54), 2.2, 7.0)          # what the shade throws back onto the coat


## What stands there for good. The way east stays free, and 0.8 m around the bellows at (24.2, 2.4, -2.35). Everything loose, and the ball of yarn: welcome/welcome.gd.
static func _things(zone: Node3D, under: Node3D) -> void:
	for a: Array in [[&"dice", 26.0, Kit.put(22.75, TOP - 0.05, -2.85, 24), {"dust": 0.65}],
			[&"coin", 17.0, Transform3D(Basis.from_euler(Vector3(0.07, 0.6, 0.05)), Vector3(22.3, TOP + 0.005, -1.95)), {"dust": 0.6}], [&"button", 22.0, Transform3D(Basis.from_euler(Vector3(0.05, 0.7, -0.09)), Vector3(25.02, TOP - 0.005, -1.22)), {"color": Color(0.80, 0.72, 0.56), "dust": 0.5}]]:
		await Giant.prepare(under, a[0], a[1], a[3])
		Giant.stand(zone, a[0], a[1], a[2], a[3])
		await under.call(&"breath")
