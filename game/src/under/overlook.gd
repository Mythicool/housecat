extends RefCounted
## Where the cat arrives: the sleeve of a giant tweed coat, a bolster of moss-green velvet as a slide, and a velvet cushion on an old suitcase, 2.4 m above the floor.
## Room is left for the bellows at (24.2, 2.4, -2.35), and the east edge is free: the bridge begins at (25.5, 2.4, 0). Shoe boxes are the steps down to the floor, north and south.

const Giant := preload("res://src/under/giant.gd")
const Work := preload("res://src/under/shell_work.gd")
const Close := preload("res://src/under/close.gd")

const TOP := 2.4
const DECK := Rect2(18.05, -3.5, 7.45, 7.0)    ## x, z of the cushion
const MOSS := Color(0.28, 0.36, 0.23)
const MOUTH := Vector3(20.45, 4.55, 0.0)       ## the middle of the opening of the sleeve


const FOOT := Vector3(19.5, 2.38, 2.55)        ## the lamp: its foot, its head, and where it shines
const HEAD := Vector3(21.15, 6.35, 1.75)
const AIM := Vector3(22.9, 2.4, 0.0)
const HORN := {"color": Color(0.32, 0.20, 0.12), "dust": 0.4, "worn": 0.9}
const CARD := {"dust": 0.85, "worn": 0.8, "grime": 0.8}
const BOXES := [          ## place, size, turn in degrees, colour
	[Vector3(21.9, 0.5, -4.52), Vector3(3.6, 1.25, 1.75), 3.0, Color(0.52, 0.58, 0.60)], [Vector3(22.3, 0.5, -6.05), Vector3(2.9, 0.62, 1.55), -5.0, Color(0.74, 0.69, 0.60)],
	[Vector3(21.8, 0.5, 4.55), Vector3(3.4, 1.25, 1.75), -4.0, Color(0.62, 0.38, 0.31)], [Vector3(22.4, 0.5, 6.10), Vector3(2.8, 0.62, 1.55), 6.0, Color(0.80, 0.77, 0.66)]]

static var _mats := {}                         ## asked for before the drawing begins, because that happens on another core
static var _solids: Array[Array] = []          ## [size, place, surface, dust, climb]


static func build(zone: Node3D, under: Node3D) -> void:
	await _ask(under)
	_solids.clear()
	Work.show(zone, "Overlook", await Work.mesh(under, func(k: Kit) -> void:
		_suitcase(k)
		_cushion(k)
		_bolster(k)
		_boxes(k)
		_lamp(k)))
	Work.show(zone, "Sleeve", await Work.mesh(under, func(k: Kit) -> void: _sleeve(k)))
	for b in _solids: Giant.block(zone, b[0], b[1], b[2], b[4]).set_meta(&"dust", b[3])
	_solids.clear()
	_mats.clear()
	_shine(zone, under)
	await under.call(&"breath")
	await _things(zone, under)


static func _ask(under: Node3D) -> void:
	var list := {
		"hide": ["leather", Color(0.42, 0.25, 0.14), 2.2, {"dust": 0.8, "worn": 0.9, "grime": 0.8}], "dark": ["leather", Color(0.20, 0.12, 0.08), 1.8, {"dust": 0.7, "worn": 0.9, "grime": 0.6}],
		"knob": ["leather", Color(0.26, 0.17, 0.10), 1.2, {"dust": 0.7, "worn": 0.8, "grime": 0.6}], "brass": ["brass", Color.WHITE, 2.0, {"dust": 0.7, "worn": 0.8, "grime": 0.8}],
		"cord": ["sisal", Color(0.72, 0.62, 0.36), 0.8, {"dust": 0.4, "worn": 0.0, "grime": 0.6}], "lining": ["cotton", Color(0.60, 0.47, 0.34), 1.5, {"dust": 0.2, "worn": 0.0, "grime": 0.8}],
		"label": ["paper", Color(0.88, 0.82, 0.68), 2.0, CARD], "foot": ["brass", Color(0.95, 0.90, 0.82), 2.0, {"dust": 0.55, "worn": 0.8, "grime": 0.8}],
		"shade": ["gloss", Color(0.10, 0.27, 0.16), 2.0, {"dust": 0.7, "worn": 0.5, "grime": 0.5}]}
	for i in BOXES.size(): list["box%d" % i] = ["paper", BOXES[i][3], 2.0, CARD]
	for n: String in list:
		_mats[n] = Giant.old(list[n][0], list[n][1], list[n][2], list[n][3])
		await under.call(&"breath")
	_mats["velvet"] = _velvet(MOSS)
	_mats["roll"] = _velvet(MOSS * Color(1.06, 1.04, 0.98))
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
	for z: float in [-2.1, 2.1]:
		k.box(Vector3(0.07, 1.0, 0.42), c + Vector3(3.57, 0.02, z), dark, 0.03)
		k.box(Vector3(0.05, 0.34, 0.58), c + Vector3(3.62, 0.10, z), brass, 0.02)
		k.rod(c + Vector3(3.66, 0.10, z - 0.20), c + Vector3(3.66, 0.10, z + 0.20), 0.035, brass)
	for y: float in [-0.52, 0.55]:
		for s: float in [-1.0, 1.0]:
			for i in 15: k.sphere(Vector3(0.022, 0.05, 0.05), c + Vector3(3.55, y * 0.82, s * 3.2 - s * i * 0.12 if i < 5 else (i - 9.5) * 0.52), brass, 12)
	for s: float in [-1.0, 1.0]: k.box(Vector3(0.62, 0.62, 0.62), c + Vector3(3.29, -0.24, s * 3.09), dark, 0.16)
	_solids.append([Vector3(7.1, 1.1, 6.7), c, &"fabric", 0.4, false])


static func _cushion(k: Kit) -> void:
	var velvet: Material = _mats.velvet
	var cord: Material = _mats.cord
	var mid := Vector3(DECK.get_center().x, 0, DECK.get_center().y)
	# its top is nearly flat, because one walks on it: a shallow hollow at every button, and it rounds off at the rim
	var half := DECK.size * 0.5
	var f := func(u: float, v: float) -> Vector3:
		var p := Vector2(lerpf(-1.0, 1.0, u), lerpf(-1.0, 1.0, v))
		var x := p.x * half.x
		var z := p.y * half.y
		var rim := minf(half.x - absf(x), half.y - absf(z))
		var y := TOP - 0.42 * pow(1.0 - clampf(rim / 0.42, 0.0, 1.0), 2.4)
		var cell := Vector2(fposmod(x + 0.62, 1.24) - 0.62, fposmod(z + 0.58, 1.16) - 0.58)
		y -= 0.085 * exp(-cell.length_squared() * 26.0) + 0.028 * exp(-minf(absf(cell.x), absf(cell.y)) * 16.0) * smoothstep(0.2, 0.8, rim)
		return Vector3(mid.x + x, y, mid.z + z)
	k.sheet(96, 90, f, Kit.HERE, velvet, DECK.size)
	k.extrude(Kit.round_rect(DECK.size.x, DECK.size.y, 0.30, 5), 0.50, Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), Vector3(mid.x, 1.76, mid.z)), velvet, 0.16)
	var ring := Kit.round_rect(DECK.size.x + 0.02, DECK.size.y + 0.02, 0.30, 6)
	for y: float in [1.99, 1.56]:
		var p := []
		for q: Vector2 in ring: p.append(Vector3(mid.x + q.x, y, mid.z + q.y))
		p.append(p[0])
		k.tube(p, 0.055, Kit.HERE, cord, false, 0, 10)
	for i in range(-2, 3):
		for j in range(-2, 3):
			var at := Vector3(mid.x + i * 1.24, TOP - 0.075, mid.z + j * 1.16)
			k.sphere(Vector3(0.075, 0.034, 0.075), at, _mats.knob, 20)
	_solids.append([Vector3(DECK.size.x - 0.2, 0.9, DECK.size.y - 0.2), Vector3(mid.x, TOP - 0.45, mid.z), &"fabric", 0.2, false])


## The slide. A long roll that leans against the mouth of the sleeve and runs out flat on the cushion. Behind it is an empty corner.
static func _bolster(k: Kit) -> void:
	var velvet: Material = _mats.roll
	var cord: Material = _mats.cord
	var line: Array[Vector2] = []          # x, y of the top, from the sleeve to the cushion
	for i in 17:
		var u := i / 16.0
		line.append(Vector2(lerpf(20.55, 23.35, u), lerpf(4.02, TOP + 0.01, _slope(u))))
	var width := 1.32
	var f := func(u: float, v: float) -> Vector3:
		var i := u * 16.0
		var a := line[int(minf(floorf(i), 15.0))].lerp(line[int(minf(floorf(i), 15.0)) + 1], i - minf(floorf(i), 15.0))
		var s := lerpf(-1.0, 1.0, v)
		var ease_ := pow(absf(s), 3.5)
		return Vector3(a.x, a.y - 0.03 * sin(u * PI * 6.0) * sin(u * PI * 6.0) - ease_ * minf(a.y - TOP + 0.10, 0.55), s * width)
	k.sheet(64, 28, f, Kit.HERE, velvet, Vector2(3.4, 2.7))
	# cheeks and back
	var side := [Vector2(20.55, TOP - 0.1)]
	for q in line: side.append(Vector2(q.x, maxf(q.y - minf(q.y - TOP + 0.10, 0.40), TOP - 0.10)))          # its upper edge hides below the cloth
	side.append(Vector2(23.35, TOP - 0.1))
	k.extrude(side, width * 2.0 - 0.10, Kit.HERE, velvet, 0.05)
	for s: float in [-1.0, 1.0]:
		var p := []
		for q in line: p.append(Vector3(q.x, maxf(q.y - minf(q.y - TOP + 0.06, 0.5), TOP) + 0.01, s * (width - 0.005)))
		p.append((p[-1] as Vector3) + Vector3(0.10, -0.12, 0.0))          # it ends in the seam of the cushion
		k.tube(p, 0.045, Kit.HERE, cord, true, 2, 10)
	for i in 8:
		var a := line[i * 2]
		var b := line[i * 2 + 2]
		var d := b - a
		_solids.append([Vector3(d.length() + 0.03, 0.30, width * 1.75), Transform3D(Basis(Vector3.BACK, d.angle()), Vector3((a.x + b.x) * 0.5, (a.y + b.y) * 0.5, 0.0) + Basis(Vector3.BACK, d.angle()) * Vector3(0, -0.17, 0)), &"fabric", 0.2, false])


static func _slope(u: float) -> float:
	return smoothstep(-0.18, 1.0, u) * 1.09 - 0.09 if u < 1.0 else 1.0


## The velvet of the sofa, but few hands have brushed it: large pale patches would look like a uniform.
static func _velvet(tint: Color) -> Material:
	var m := Giant.old("velvet", tint, 1.6, {"dust": 0.30, "worn": 0.0, "grime": 0.35}) as ShaderMaterial
	m.set_shader_parameter("brushed", 0.38)
	m.set_shader_parameter("sheen", 0.65)
	return m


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
			return at + (x * cos(turn) * 1.08 + y * sin(turn) * 0.90) * r
		k.sheet(56, 90, f, Kit.HERE, tweed if layer == 0 else lining, Vector2(5.4, 9.5))
	# the cuff: a second, wider ring of cloth, thick at its edge
	var out := (way[0] - way[1]).normalized()
	var right := out.cross(Vector3.UP).normalized()
	var up := right.cross(out)
	var cuff := func(u: float, v: float) -> Vector3:
		var turn := u * TAU
		var r := 0.87 + 0.075 * sin(v * PI) + 0.03 * sin(turn * 3.0) + 0.02 * sin(turn * 5.0 + 1.0)
		return way[0] + out * lerpf(0.05, -0.62, v) + (right * cos(turn) * -1.08 + up * sin(turn) * 0.90) * r
	k.sheet(56, 10, cuff, Kit.HERE, tweed, Vector2(5.4, 0.8), 0.05)
	for i in 3:
		var turn := 0.35 + i * 0.36
		var n := (right * cos(turn) * 1.08 + up * sin(turn) * 0.90).normalized()
		Giant.into(k, &"button", 20.0, Transform3D(Basis(out, n, out.cross(n)), way[0] - out * 0.30 + n * 1.0), HORN)


# --- steps, lamp and what lies about ---

static func _boxes(k: Kit) -> void:
	for i in BOXES.size():
		var a: Array = BOXES[i]
		var at := Transform3D(Basis(Vector3.UP, deg_to_rad(a[2])), a[0])
		var s: Vector3 = a[1]
		var card: Material = _mats["box%d" % i]
		var lid := minf(0.36, s.y * 0.45)
		k.box(Vector3(s.x - 0.10, s.y - 0.06, s.z - 0.10), at * Kit.put(0, s.y * 0.5 - 0.03, 0), card, 0.025)
		k.box(Vector3(s.x, lid, s.z), at * Kit.put(0, s.y - lid * 0.5, 0), card, 0.03)
		var out := signf((a[0] as Vector3).z)
		k.box(Vector3(0.95, s.y * 0.30, 0.012), at * Kit.put(s.x * 0.16, s.y * 0.30, out * (s.z * 0.5 - 0.045)), _mats.label, 0.002)
		_solids.append([s, at * Kit.put(0, s.y * 0.5, 0), &"paper", 0.5, false])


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


## Something near for the first look. The way east stays free, and 0.8 m around the bellows at (24.2, 2.4, -2.35).
static func _things(zone: Node3D, under: Node3D) -> void:
	for a: Array in [[&"dice", 26.0, Kit.put(22.75, TOP - 0.03, -2.85, 24), {"dust": 0.65}], [&"yarn_ball", 13.0, Kit.put(24.2, TOP - 0.05, 2.5, 200), {"dust": 0.5, "color": Color(0.34, 0.45, 0.48)}],
			[&"coin", 17.0, Transform3D(Basis.from_euler(Vector3(0.07, 0.6, 0.05)), Vector3(22.3, TOP - 0.01, -1.95)), {"dust": 0.6}], [&"button", 22.0, Kit.put(25.0, TOP - 0.02, 1.35, 40), {"color": Color(0.58, 0.22, 0.17), "dust": 0.6}]]:
		await Giant.prepare(under, a[0], a[1], a[3])
		Giant.stand(zone, a[0], a[1], a[2], a[3])
		await under.call(&"breath")
	for a: Array in [[&"button", 1.0, Vector3(22.4, TOP, 1.9)], [&"coin", 1.5, Vector3(24.7, TOP, -1.2)], [&"hair_tie", 1.0, Vector3(21.6, TOP, -2.2)]]:
		Giant.thing(a[0], Transform3D(Basis(Vector3.UP, 1.0), a[2]), {"times": a[1]})
		await under.call(&"breath")
