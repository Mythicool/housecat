extends RefCounted
## The heap: what lies where, from the plinth to the candlestick. Every line draws a thing and gives it its body, so what one sees is what the cat stands on.
## The way up turns two and a half times: south, east, a leaning book, north, a low passage behind the metronome, south, a ruler in the east, sisal, a tin on two pencils in the north, west, the last step in the south-west.
## Free for others: x 30.8 to 34.5, y 3.2 to 11, z -5 to 5 (metronome, T2) · the room x 34 to 38, z -2 to 2, y 0.5 to 2.4 (heap, T9) · above the crown (keys, T11).

const Giant := preload("res://src/under/giant.gd")
const Close := preload("res://src/under/close.gd")
const Shapes := preload("res://src/under/spire/shapes.gd")

const MID := Vector3(36.0, 0.0, 0.0)
const FLOOR := 0.5
const TOP := 3.2                 ## of the plinth
const LAST := 14.4               ## the last step
const CROWN := 18.2

const OX := Color(0.56, 0.20, 0.16)
const INK := Color(0.20, 0.29, 0.44)
const MOSS := Color(0.29, 0.36, 0.23)
const MUSTARD := Color(0.70, 0.50, 0.23)
const PLUM := Color(0.42, 0.22, 0.34)
const TEAL := Color(0.18, 0.40, 0.41)
const TAN := Color(0.68, 0.48, 0.31)
const CREAM := Color(0.86, 0.79, 0.64)
const COLORS: Array[Color] = [OX, INK, MOSS, MUSTARD, TEAL, PLUM, TAN]

## What stands on the backs of the forty volumes, five on each side, from the bridge on against the clock.
const VOLUMES: Array[String] = ["CAT A", "CAT B", "CAT C", "CAT D", "OTHERS", "NAPS I", "NAPS II", "NAPS III", "NAPS IV", "SLEEP", "BOXES", "LIDS", "EDGES", "GRAVITY", "SORRY", "STRING", "FLIES", "DOTS", "MICE", "SOCKS",
	"BIRDS A", "BIRDS B", "GLASS", "DOORS", "LAPS", "3 AM", "4 AM", "5 AM", "DINNER", "DINNER", "CUPS", "MUGS", "VASES", "SHARDS", "GLUE", "SOFAS", "CURTAIN", "THE VET", "WATER", "WET"]

## The stack. Each: title, centre x z, underside, size (spine, thick, deep), turn in degrees (0: the back looks south, -90: west, to the bridge), colour, all leather
const BOOKS: Array[Array] = [
	["THINGS I PUSHED", 36.90, 0.05, 3.20, Vector3(3.3, 0.80, 2.7), -84.0, OX, true],
	["GRAVITY", 36.98, -0.10, 4.00, Vector3(3.0, 0.50, 2.6), 11.0, MUSTARD, false],
	["HUMANS A GUIDE", 36.66, 0.08, 4.50, Vector3(2.8, 0.50, 2.5), -74.0, INK, false],
	["THE BIG BOOK OF EDGES", 37.55, -0.10, 5.00, Vector3(4.9, 0.90, 2.7), 0.0, MOSS, false],
	["A SHORT NAP", 36.52, 0.02, 5.90, Vector3(2.9, 0.60, 2.3), -79.0, CREAM, false],
	["HOW TO SIT", 36.78, -0.10, 6.50, Vector3(2.8, 0.55, 2.4), -15.0, PLUM, true],
	["NOT MY BOWL", 36.38, -0.28, 7.05, Vector3(3.0, 0.60, 2.4), -101.0, TEAL, false],
	["ATLAS OF WARM PLACES", 36.30, -0.18, 7.65, Vector3(5.9, 0.45, 3.3), -90.0, TAN, true],
	["", 36.95, -0.20, 8.10, Vector3(3.0, 0.28, 1.9), 90.0, OX, false],
	["A LONG NAP", 36.20, -0.15, 8.38, Vector3(3.5, 0.95, 3.0), -90.0, INK, true],
	["WHO WAS THAT", 36.20, -0.20, 9.33, Vector3(3.2, 0.90, 2.9), -87.0, MUSTARD, false],
	["MY LIVES 1 TO 5", 36.05, -0.10, 10.32, Vector3(2.9, 1.08, 2.5), -101.0, OX, true],
	["THE RED DOT", 36.55, -0.35, 11.66, Vector3(3.4, 1.00, 2.5), 2.0, MOSS, true],
	["TABLE MANNERS", 35.92, -0.06, 12.66, Vector3(2.4, 0.80, 2.0), -70.0, TEAL, false],
	["DOORS AND WHY", 35.30, -0.45, 13.46, Vector3(3.3, 0.42, 1.9), 8.0, PLUM, false],
	["THE END", 35.60, 0.90, 13.88, Vector3(2.9, 0.52, 2.2), -94.0, CREAM, true]]

## Tins: words, place of the underside, radius, height, colour, second colour
const TINS: Array[Array] = [
	["BUTTONS", Vector3(38.90, 3.20, 2.55), 1.00, 0.85, TEAL, CREAM], ["BISCUITS", Vector3(38.88, 4.05, 2.52), 0.92, 0.95, OX, MUSTARD],
	["TEA", Vector3(38.05, 3.20, -3.40), 1.08, 1.50, MOSS, CREAM], ["NOT TEA", Vector3(38.00, 4.70, -3.42), 1.00, 1.35, INK, MUSTARD], ["FISH", Vector3(38.04, 6.05, -3.38), 0.95, 1.15, MUSTARD, OX],
	["", Vector3(36.0, 17.0, 0.0), 1.35, 0.83, OX, CREAM]]

## The edges of the pages are not all the same: some were sprinkled red, some gilded, some have only become old.
const PAGES: Array[Color] = [Color(1, 1, 1), Color(1.0, 0.86, 0.66), Color(0.72, 0.56, 0.49), Color(1.0, 0.93, 0.80), Color(0.70, 0.72, 0.68), Color(0.96, 0.80, 0.52)]

const RAMP_FROM := Vector3(39.35, 5.90, -0.62)          ## the leaning book: its foot on the ledge in the east, its head on the tin of fish
const RAMP_TO := Vector3(38.40, 7.24, -2.80)

var m := {}                      ## name -> Material
var solids: Array[Dictionary] = []


## Everything that the drawing needs, asked for in the main thread. Few materials, many tints: each is one draw call for the whole heap.
func ask(under: Node3D) -> void:
	var list := {
		"leather": ["leather", 1.9, {"dust": 0.75, "worn": 0.9, "grime": 0.75}], "cloth": ["linen", 1.6, {"dust": 0.8, "worn": 0.7, "grime": 0.8}], "gilt": ["brass", 2.0, {"dust": 0.55, "worn": 0.8, "grime": 0.7}],
		"paint": ["gloss", 2.0, {"dust": 0.7, "worn": 0.9, "grime": 0.7}], "wood": ["birch", 1.8, {"dust": 0.7, "worn": 0.7, "grime": 0.9}], "paper": ["paper", 2.0, {"dust": 0.7, "worn": 0.6, "grime": 0.9}],
		"cotton": ["cotton", 1.6, {"dust": 0.6, "worn": 0.0, "grime": 0.7}], "sisal": ["sisal", 1.0, {"dust": 0.35, "worn": 0.0, "grime": 0.6}]}
	for n: String in list:
		m[n] = Giant.old(list[n][0], Color.WHITE, list[n][1], list[n][2])
		await under.call(&"breath")
	var velvet := Giant.old("velvet", Color(0.62, 0.10, 0.12), 1.6, {"dust": 0.3, "worn": 0.0, "grime": 0.3}) as ShaderMaterial
	velvet.set_shader_parameter("brushed", 0.38)
	velvet.set_shader_parameter("sheen", 0.65)
	m["velvet"] = velvet
	await under.call(&"breath")
	Close.need_cracks()
	var pages := ShaderMaterial.new()
	pages.shader = load("res://src/under/spire/leaves.gdshader")
	await under.call(&"breath")
	Close.give_maps(pages)
	m["leaves"] = pages
	await under.call(&"breath")
	var glow := ShaderMaterial.new()
	glow.shader = load("res://shaders/under/bulb.gdshader")
	m["bulb"] = glow


# --- bodies ---

func _solid(form: StringName, size: Vector3, at: Transform3D, surf: StringName, o := {}) -> void:
	solids.append({"form": form, "size": size, "at": at, "surf": surf, "dust": o.get("dust", 0.6), "climb": o.get("climb", false)})


## In the main thread, after the drawing.
func bodies(parent: Node3D, under: Node3D) -> void:
	for s in solids:
		var b := StaticBody3D.new()
		b.name = "Solid"
		b.collision_layer = World.L_FURNITURE
		b.collision_mask = 0
		b.transform = s.at
		var c := CollisionShape3D.new()
		var size: Vector3 = s.size
		if s.form == &"can":
			var can := CylinderShape3D.new()
			can.radius = size.x
			can.height = size.y
			c.shape = can
		else:
			var box := BoxShape3D.new()
			box.size = size
			c.shape = box
		b.add_child(c)
		Kit.mark(b, s.surf)
		b.set_meta(&"dust", s.dust)
		if s.climb: b.add_to_group(&"climbable")
		parent.add_child(b)
		await under.call(&"breath")
	solids.clear()


# --- things with a body ---

## at: the middle of the underside.
func book(k: Kit, at: Transform3D, size: Vector3, c: Color, o := {}) -> void:
	Shapes.book(k, m, at, size, c, o)
	_solid(&"box", size - Vector3(0, 0, 0.02), at * Transform3D(Basis.IDENTITY, Vector3(0, size.y * 0.5, 0)), &"paper", o)


func tin(k: Kit, at: Transform3D, r: float, h: float, c: Color, o := {}) -> void:
	Shapes.tin(k, m, at, r, h, c, o)
	_solid(&"can", Vector3(r, h - 0.006, r), at * Transform3D(Basis.IDENTITY, Vector3(0, h * 0.5 - 0.003, 0)), &"metal", o)


func reel(k: Kit, at: Transform3D, r: float, h: float, c: Color) -> void:
	Shapes.reel(k, m, at, r, h, c)
	_solid(&"can", Vector3(r * 0.95, h, r), at * Transform3D(Basis.IDENTITY, Vector3(0, h * 0.5, 0)), &"wood")


## at: the rod. The claws hold on its front, and it ends a finger below the edge that it hangs from.
func banner(k: Kit, at: Transform3D, wide: float, high: float, c: Color) -> void:
	Shapes.banner(k, m, at, wide, high, c)
	_solid(&"box", Vector3(wide, high, 0.05), at * Transform3D(Basis.IDENTITY, Vector3(0, -high * 0.5, -0.012)), &"carpet", {"climb": true, "dust": 0.3})


# --- the plinth ---

## Eight rows of volumes with their backs outside, a pillar of reels at each corner, and eight atlases as a lid. Inside it is hollow.
func plinth(k: Kit) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 40
	for side in 8:
		var turn := Transform3D(Basis(Vector3.UP, deg_to_rad(-90.0 + side * 45.0)), MID)          # the first one looks west, to the bridge
		var door := side == 1          # south-west: the way in
		var x := -1.49
		for i in 5:
			var wide := 0.585 + rng.randf_range(-0.03, 0.02)
			var high := 2.20 + rng.randf_range(-0.16, 0.02)
			var deep := 1.20 + rng.randf_range(-0.08, 0.04)
			var n := side * 5 + i
			var c := COLORS[(n * 3 + side) % COLORS.size()] if side % 2 == 0 else COLORS[side % COLORS.size()].lerp(COLORS[(side + 3) % COLORS.size()], 0.12 * i)
			var lean := rng.randf_range(-0.6, 0.6)
			var from := x + wide * 0.5
			x += wide + 0.012
			if door and i == 2: continue
			# two of them have sunk against each other over the door
			if door and i in [1, 3]: lean = -9.0 if i == 1 else 9.0
			if door: from += -0.13 if i < 2 else 0.13
			var stand := turn * Transform3D(Basis(Vector3.BACK, deg_to_rad(lean)), Vector3(from, FLOOR, 4.82 - deep * 0.5 + rng.randf_range(-0.05, 0.05)))
			# lying to standing: the spine goes up, its back looks outside
			var up := stand * Transform3D(Basis(Vector3.UP, Vector3.LEFT, Vector3.BACK), Vector3(wide * 0.5, high * 0.5, 0))
			Shapes.book(k, m, up, Vector3(high, wide, deep), c, {"lines": [VOLUMES[n], "VOL " + str(n + 1)], "leather": n % 3 == 0} if n % 3 == 0 else {"lines": [VOLUMES[n], "VOL " + str(n + 1)]})
			if door: _solid(&"box", Vector3(high, wide, deep), up * Transform3D(Basis.IDENTITY, Vector3(0, wide * 0.5, 0)), &"paper")
		if not door: _solid(&"box", Vector3(3.0, 2.24, 1.2), turn * Transform3D(Basis.IDENTITY, Vector3(0, FLOOR + 1.12, 4.22)), &"paper")
		var corner := Transform3D(Basis(Vector3.UP, deg_to_rad(-67.5 + side * 45.0)), MID) * Transform3D(Basis.IDENTITY, Vector3(0, FLOOR, 4.66))
		for i in 3: reel(k, corner * Transform3D(Basis(Vector3.UP, i * 1.3), Vector3(rng.randf_range(-0.03, 0.03), i * 0.746, rng.randf_range(-0.03, 0.03))), 0.40 - i * 0.012, 0.746, COLORS[(side * 2 + i * 3) % COLORS.size()].lightened(0.12))
	_lid(k)
	for i in 3:          # pencils carry the lid
		var z := (i - 1) * 2.0
		var c: Color = [MUSTARD, OX, TEAL][i]
		Shapes.pencil(k, m, Vector3(32.4, 2.60, z + 0.10), Vector3(39.7, 2.60, z - 0.12), 0.135, c)
		_solid(&"box", Vector3(7.2, 0.24, 0.24), Transform3D(Basis.IDENTITY, Vector3(36.0, 2.61, z)), &"wood")
	_lights(k)
	banner(k, Kit.put(36.7, TOP - 0.03, 5.30, 2.0), 1.15, 2.45, Color(0.98, 0.82, 0.55))          # the ways up from the floor
	banner(k, Kit.put(35.2, TOP - 0.03, -5.30, 178.0), 1.05, 2.40, Color(0.80, 0.52, 0.40))


## Four atlases lie on the corners, four on top of them. The edge between them is lower than a paw lifts.
func _lid(k: Kit) -> void:
	for i in 4:
		var turn := Transform3D(Basis(Vector3.UP, deg_to_rad(45.0 + 90.0 * i)), MID)
		book(k, turn * Transform3D(Basis(Vector3.UP, 0.02 * (i - 1.5)), Vector3(0, TOP - 0.16 - 0.30, 3.42)), Vector3(4.2, 0.30, 3.7), [PLUM, INK, OX, MOSS][i], {"title": ["ATLAS N", "ATLAS E", "ATLAS S", "ATLAS W"][i], "dust": 0.8})
	for a: Array in [[-90.0, 2.62, Vector3(4.2, 0.16, 5.16), MUSTARD], [90.0, 2.62, Vector3(4.2, 0.16, 5.16), TEAL], [0.0, 3.66, Vector3(4.2, 0.16, 3.08), TAN], [180.0, 3.66, Vector3(4.2, 0.16, 3.08), OX]]:
		book(k, Transform3D(Basis(Vector3.UP, deg_to_rad(a[0])), MID) * Transform3D(Basis.IDENTITY, Vector3(0, TOP - 0.16, a[1])), a[2], a[3], {"dust": 0.7})


## A string of old fairy lights along the wall of the round room.
func _lights(k: Kit) -> void:
	var wire := []
	for i in 33:
		var a := deg_to_rad(150.0) + TAU * 0.86 * i / 32.0
		wire.append(MID + Vector3(cos(a) * 3.16, 2.16 + 0.13 * cos(i * PI * 0.5), sin(a) * 3.16))
	k.tint = Color(0.16, 0.22, 0.14)
	k.tube(wire, 0.018, Kit.HERE, m.paint, true, 1, 8)
	for i in range(2, 32, 4):
		var p: Vector3 = wire[i]
		k.tint = Color(0.16, 0.22, 0.14)
		k.lathe([[0, 0], [0.045, 0.0], [0.050, 0.05], [0.040, 0.13], [0.0, 0.13]], p + Vector3(0, -0.12, 0), m.paint, 0.006, 20)
		k.tint = Color.WHITE
		k.lathe([[0, -0.24], [0.028, -0.20], [0.056, -0.11], [0.060, -0.05], [0.042, 0.0], [0, 0.0]], p + Vector3(0, -0.12, 0), m.bulb, 0.01, 20)
	k.tint = Color.WHITE


# --- the tower ---

func tower(k: Kit) -> void:
	for i in BOOKS.size():
		var b := BOOKS[i]
		var o := {"title": b[0], "page": PAGES[(i * 5 + 1) % PAGES.size()]}
		if b[7]: o["leather"] = true
		if b[0] in ["GRAVITY", "NOT MY BOWL", "A LONG NAP", "DOORS AND WHY"]: o["ribbon"] = OX if b[6] != OX else MUSTARD
		book(k, Kit.put(b[1], b[3], b[2], b[5]), b[4], b[6], o)
	for i in TINS.size():
		var t := TINS[i]
		tin(k, Transform3D(Basis(Vector3.UP, [0.9, 0.5, 2.6, 2.4, 2.7, -PI * 0.5][i]), t[1]), t[2], t[3], t[4], {"second": t[5], "words": t[0]} if t[0] != "" else {"second": t[5], "words": "NOT YET"})
	Shapes.cigar_box(k, m, Kit.put(35.88, TOP, 2.45, 7.0), Vector3(2.0, 0.78, 1.25), "FINE STICKS")
	_solid(&"box", Vector3(2.0, 0.78, 1.25), Kit.put(35.88, TOP + 0.39, 2.45, 7.0), &"wood")
	for i in 2: reel(k, Kit.put(39.50, TOP + i * 0.90, -0.55, 40.0 * i), 0.50 - 0.03 * i, 0.90, [CREAM, PLUM][i])
	_ramp(k)
	# a smaller heap beside the great one, in the north-west
	var y := TOP
	for a: Array in [["MOTHS", 0.42, 1.25, 0.95, 20.0, TEAL], ["RAIN", 0.30, 1.15, 0.90, -8.0, CREAM], ["AFTER LUNCH", 0.36, 1.20, 0.85, 34.0, OX], ["HM", 0.24, 1.00, 0.80, 5.0, MOSS], ["LOST", 0.34, 0.95, 0.75, -31.0, MUSTARD]]:
		book(k, Kit.put(35.10 + 0.07 * sin(y * 5.0), y, -3.65 + 0.06 * cos(y * 4.0), 180.0 + a[4]), Vector3(a[2], a[1], a[3]), a[5], {"title": a[0], "page": PAGES[int(y * 10.0) % PAGES.size()]})
		y += a[1]
	# the low passage: the atlas is its floor, a long nap its roof
	for z: float in [-1.62, 1.33]:
		for i in 2: Shapes.draught(k, m, Vector3(34.96 + 0.03 * i, 8.10 + i * 0.14, z), 0.21, 0.14, Color(0.30, 0.18, 0.12) if i == 0 else Color(0.95, 0.80, 0.58))
		_solid(&"can", Vector3(0.21, 0.28, 0.21), Kit.put(34.97, 8.24, z), &"wood")
	# two pencils stick out to the north, the loose tin stands on them (give.gd)
	for a: Array in [[Vector3(35.98, 11.53, 0.9), Vector3(35.90, 11.53, -3.75), TEAL], [Vector3(36.74, 11.53, 0.8), Vector3(36.86, 11.53, -3.45), MUSTARD]]:
		Shapes.pencil(k, m, a[0], a[1], 0.13, a[2])
		var mid: Vector3 = (a[0] + a[1]) * 0.5
		_solid(&"box", Vector3(0.22, 0.24, 3.4), Transform3D(Basis.looking_at(a[1] - a[0]), mid + Vector3(0, 0, 0.3)), &"wood")
	banner(k, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(38.31, 12.62, -0.36)), 1.35, 2.10, Color(0.92, 0.70, 0.36))
	Shapes.candlestick(k, m, Vector3(36.0, LAST, 0.0), 2.62, 0.56)
	_solid(&"can", Vector3(0.20, 2.6, 0.20), Kit.put(36.0, LAST + 1.3, 0.0), &"metal")
	_solid(&"can", Vector3(0.50, 0.12, 0.50), Kit.put(36.0, LAST + 0.06, 0.0), &"metal")
	_crown(k)
	_odds(k)


func _ramp(k: Kit) -> void:
	var way := RAMP_TO - RAMP_FROM
	var ahead := way.normalized()
	var side := ahead.cross(Vector3.UP).normalized()          # to the right of whoever climbs
	var thick := 0.20
	var at := Transform3D(Basis(ahead, side.cross(ahead), side), (RAMP_FROM + RAMP_TO) * 0.5)
	at.origin -= at.basis.y * thick
	book(k, at, Vector3(way.length() + 0.16, thick, 1.15), TAN, {"title": "UPHILL", "dust": 0.5})


func _crown(k: Kit) -> void:
	var at := Vector3(36.0, CROWN - 0.20, 0.0)
	k.tint = Color.WHITE
	k.pillow(Vector3(1.95, 0.42, 1.95), Transform3D(Basis(Vector3.UP, 0.3), at), m.velvet, 0.030, 0.0, 1.0, m.gilt)
	for i in 4:          # tassels
		var p := at + Basis(Vector3.UP, 0.3) * Vector3([-0.97, 0.97, 0.97, -0.97][i], 0.0, [-0.97, -0.97, 0.97, 0.97][i])
		k.sphere(0.055, p, m.gilt, 14)
		k.tint = Color(0.95, 0.74, 0.36)
		k.lathe([[0.0, -0.34], [0.075, -0.33], [0.055, -0.10], [0.030, -0.05], [0.045, -0.02], [0, 0.0]], p, m.cotton, 0.01, 18)
		k.tint = Color.WHITE
	_solid(&"box", Vector3(1.70, 0.36, 1.70), Transform3D(Basis(Vector3.UP, 0.3), Vector3(36.0, CROWN - 0.18, 0.0)), &"fabric", {"dust": 0.1})


## What sticks out, hangs down and was forgotten between the books. Nothing of it carries anybody.
func _odds(k: Kit) -> void:
	for a: Array in [[Kit.put(35.75, 6.505, 1.18, 70.0, 0.0, 0.0), true], [Kit.put(37.75, 7.655, -0.9, 20.0), false], [Kit.put(35.0, 10.235, 1.35, 200.0), true], [Kit.put(34.95, 12.665, -0.3, 80.0), false], [Kit.put(35.4, 5.905, -1.3, 150.0), true]]:
		Shapes.card(k, m, a[0], a[1])
	# threads with a button at their end, and a measuring tape that nobody has ever rolled up again
	for a: Array in [[Vector3(34.70, 9.30, 0.9), 1.5, OX], [Vector3(37.9, 7.62, 1.9), 1.9, TEAL], [Vector3(33.75, 13.60, -0.2), 2.4, MUSTARD], [Vector3(35.4, 8.05, -3.12), 1.7, PLUM]]:
		var from: Vector3 = a[0]
		var line := []
		for i in 8: line.append(from + Vector3(0.05 * sin(i * 1.1), -float(a[1]) * i / 7.0, 0.05 * cos(i * 0.9)))
		k.tint = CREAM
		k.tube(line, 0.010, Kit.HERE, m.cotton, true, 1, 5)
		k.tint = a[2]
		k.lathe([[0, 0], [0.15, 0], [0.17, 0.02], [0.17, 0.05], [0.15, 0.065], [0.12, 0.045], [0, 0.045]], Transform3D(Basis(Vector3.RIGHT, 1.45), line[7] + Vector3(0, -0.15, 0)), m.paint, 0.008, 32)
	Shapes.spectacles(k, m, Transform3D(Basis(Vector3.UP, 1.45), Vector3(33.62, 13.90, 0.02)), 0.34)
	Shapes.pen(k, m, Vector3(36.4, 5.02, 2.35), Vector3(36.9, 5.00, -0.9), 0.125, Color(0.10, 0.16, 0.14))
	Shapes.pen(k, m, Vector3(35.9, 7.72, -3.75), Vector3(36.2, 7.70, -1.0), 0.105, Color(0.46, 0.10, 0.10))
	for i in 5: Shapes.domino(k, m, Kit.put(39.05 + 0.03 * sin(i * 2.0), 5.90 + i * 0.115, 0.92, 12.0 + 17.0 * sin(i * 1.7)), Vector3(0.62, 0.115, 0.31), [6, 3, 5, 1, 4][i], [2, 3, 0, 6, 5][i])
	_solid(&"box", Vector3(0.60, 0.575, 0.34), Kit.put(39.05, 6.187, 0.92, 14.0), &"plastic")
	k.tint = Color(0.92, 0.78, 0.36)
	var tape := func(u: float, v: float) -> Vector3:
		var y := -v * 3.3
		return Vector3(38.02 + 0.10 * sin(v * 5.0) + maxf(0.0, v - 0.86) * 2.2, 11.42 + y, 0.95 + (u - 0.5) * 0.22 + 0.14 * sin(v * 7.0))
	k.sheet(2, 40, tape, Kit.HERE, m.paper, Vector2(0.22, 3.3), 0.008)
	k.tint = Color.WHITE
