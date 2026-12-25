class_name KitchenPrints
extends Node2D
## Everything that is printed or written in the kitchen, drawn into one picture with lines and polygons: calendar, notes, labels, boxes, backs of books. The letters are strokes, there is no font.
## KitchenParts.make_prints draws it once at the start, KitchenParts.card, label and carton put a part of it on a thing.

const SIZE := 2048
## name -> [place in the picture in pixels, true size in metres]
const CELLS := {
	&"calendar": [Rect2(8, 8, 648, 972), Vector2(0.240, 0.360)], &"child": [Rect2(560, 988, 567, 400), Vector2(0.210, 0.148)], &"cereal": [Rect2(736, 1396, 380, 560), Vector2(0.190, 0.280)],
	&"cereal_side": [Rect2(1124, 1396, 110, 560), Vector2(0.055, 0.280)], &"chalk": [Rect2(8, 988, 544, 768), Vector2(0.340, 0.480)], &"tin": [Rect2(8, 1844, 600, 91), Vector2(0.250, 0.038)],
	&"bowl": [Rect2(8, 1764, 720, 72), Vector2(0.400, 0.040)], &"milk": [Rect2(1004, 8, 168, 456), Vector2(0.070, 0.190)], &"treats": [Rect2(1135, 930, 312, 432), Vector2(0.130, 0.180)],
	&"treats_box": [Rect2(1282, 597, 352, 242), Vector2(0.160, 0.110)], &"shopping": [Rect2(1004, 472, 270, 450), Vector2(0.090, 0.150)],
	&"sticky_yellow": [Rect2(1718, 926, 228, 228), Vector2(0.076, 0.076)], &"sticky_pink": [Rect2(1455, 1099, 228, 228), Vector2(0.076, 0.076)],
	&"vet": [Rect2(1455, 926, 255, 165), Vector2(0.085, 0.055)], &"pizza": [Rect2(1180, 8, 300, 450), Vector2(0.100, 0.150)], &"polaroid": [Rect2(1642, 597, 264, 321), Vector2(0.088, 0.107)],
	&"postcard": [Rect2(1488, 316, 385, 273), Vector2(0.148, 0.105)], &"recipe": [Rect2(1488, 8, 450, 300), Vector2(0.150, 0.100)], &"dial": [Rect2(1642, 1513, 180, 180), Vector2(0.060, 0.060)],
	&"oil": [Rect2(560, 1396, 165, 240), Vector2(0.055, 0.080)], &"spine_0": [Rect2(664, 8, 60, 480), Vector2(0.030, 0.240)], &"spine_1": [Rect2(664, 496, 60, 480), Vector2(0.030, 0.240)],
	&"spine_2": [Rect2(732, 8, 60, 480), Vector2(0.030, 0.240)], &"spine_3": [Rect2(732, 496, 60, 480), Vector2(0.030, 0.240)], &"spine_4": [Rect2(800, 8, 60, 480), Vector2(0.030, 0.240)],
	&"spine_5": [Rect2(800, 496, 60, 480), Vector2(0.030, 0.240)], &"spine_6": [Rect2(868, 8, 60, 480), Vector2(0.030, 0.240)], &"spine_7": [Rect2(868, 496, 60, 480), Vector2(0.030, 0.240)],
	&"spine_8": [Rect2(936, 8, 60, 480), Vector2(0.030, 0.240)], &"spine_9": [Rect2(936, 496, 60, 480), Vector2(0.030, 0.240)], &"label_flour": [Rect2(1282, 466, 192, 109), Vector2(0.060, 0.034)],
	&"label_sugar": [Rect2(1691, 1162, 192, 109), Vector2(0.060, 0.034)], &"label_rice": [Rect2(1691, 1279, 192, 109), Vector2(0.060, 0.034)],
	&"label_oats": [Rect2(1455, 1335, 192, 109), Vector2(0.060, 0.034)], &"label_pasta": [Rect2(1242, 1370, 192, 109), Vector2(0.060, 0.034)],
	&"label_coffee": [Rect2(1655, 1396, 192, 109), Vector2(0.060, 0.034)], &"label_tea": [Rect2(1442, 1452, 192, 109), Vector2(0.060, 0.034)],
	&"label_salt": [Rect2(1242, 1487, 192, 109), Vector2(0.060, 0.034)],
}
const INK := Color("303a3d")
const BLUE := Color("315f9d")
const RED := Color("aa3c48")
const CREAM := Color("f5edda")
const WHITE := Color("fffdf5")
const TEAL := Color("237f80")
const GOLD := Color("efbc54")

const GLYPHS := {
	"A": "0,1 .35,0 .7,1|.13,.65 .57,.65",
	"B": "0,1 0,0 .4,0 .59,.05 .68,.17 .65,.32 .53,.43 .08,.46 .46,.46 .63,.54 .7,.7 .67,.88 .51,1 0,1",
	"C": ".69,.13 .56,.03 .36,0 .17,.07 .04,.25 0,.5 .04,.75 .17,.93 .36,1 .56,.97 .69,.87",
	"D": "0,1 0,0 .3,0 .5,.07 .64,.24 .7,.5 .64,.76 .5,.93 .3,1 0,1",
	"E": ".7,0 0,0 0,1 .7,1|0,.48 .54,.48",
	"F": "0,1 0,0 .7,0|0,.48 .55,.48",
	"G": ".68,.16 .55,.04 .34,0 .15,.1 .03,.29 0,.53 .06,.78 .21,.95 .43,1 .68,.89 .68,.55 .38,.55",
	"H": "0,0 0,1|.7,0 .7,1|0,.5 .7,.5",
	"I": ".1,0 .6,0|.35,0 .35,1|.1,1 .6,1",
	"J": ".16,0 .7,0|.53,0 .53,.77 .48,.93 .34,1 .17,.98 .04,.87 0,.73",
	"K": "0,0 0,1|.68,0 0,.59|.23,.4 .7,1",
	"L": "0,0 0,1 .7,1",
	"M": "0,1 0,0 .35,.56 .7,0 .7,1",
	"N": "0,1 0,0 .7,1 .7,0",
	"O": ".35,0 .14,.08 .03,.27 0,.5 .03,.73 .14,.92 .35,1 .56,.92 .67,.73 .7,.5 .67,.27 .56,.08 .35,0",
	"P": "0,1 0,0 .4,0 .59,.06 .68,.19 .68,.36 .58,.49 .4,.54 0,.54",
	"Q": ".35,0 .14,.08 .03,.27 0,.5 .03,.73 .14,.92 .35,1 .56,.92 .67,.73 .7,.5 .67,.27 .56,.08 .35,0|.42,.73 .7,1",
	"R": "0,1 0,0 .4,0 .59,.06 .68,.19 .68,.35 .58,.48 .4,.53 0,.53|.36,.53 .7,1",
	"S": ".67,.12 .52,.02 .31,0 .12,.07 .02,.21 .05,.37 .22,.46 .49,.55 .65,.66 .69,.8 .59,.94 .39,1 .17,.97 0,.86",
	"T": "0,0 .7,0|.35,0 .35,1",
	"U": "0,0 0,.71 .05,.87 .17,.97 .35,1 .53,.97 .65,.87 .7,.71 .7,0",
	"V": "0,0 .35,1 .7,0",
	"W": "0,0 .13,1 .35,.44 .57,1 .7,0",
	"X": "0,0 .7,1|.7,0 0,1",
	"Y": "0,0 .35,.5 .7,0|.35,.5 .35,1",
	"Z": "0,0 .7,0 0,1 .7,1",
	"0": ".35,0 .14,.08 .03,.27 0,.5 .03,.73 .14,.92 .35,1 .56,.92 .67,.73 .7,.5 .67,.27 .56,.08 .35,0|.13,.83 .57,.17",
	"1": ".12,.2 .35,0 .35,1|.08,1 .64,1",
	"2": ".02,.21 .12,.07 .32,0 .52,.04 .66,.16 .69,.31 .6,.45 .43,.61 0,1 .7,1",
	"3": "0,.1 .2,0 .46,.01 .63,.12 .67,.29 .56,.43 .32,.49 .54,.52 .68,.66 .68,.83 .53,.97 .28,1 .04,.9",
	"4": ".5,1 .5,0 0,.66 .7,.66",
	"5": ".66,0 .08,0 .03,.46 .3,.42 .51,.46 .65,.6 .69,.77 .59,.93 .39,1 .17,.97 .02,.87",
	"6": ".6,.05 .4,0 .2,.1 .06,.32 0,.62 .04,.83 .19,.97 .4,1 .59,.91 .68,.74 .63,.57 .47,.47 .25,.47 .07,.59",
	"7": "0,0 .7,0 .22,1",
	"8": ".35,.48 .13,.39 .05,.25 .09,.1 .23,.01 .45,.01 .61,.1 .65,.25 .57,.39 .35,.48 .12,.58 .01,.73 .06,.9 .23,1 .47,1 .65,.9 .69,.73 .58,.58 .35,.48",
	"9": ".63,.43 .45,.53 .23,.53 .07,.43 .02,.26 .11,.09 .3,0 .51,.03 .66,.17 .7,.38 .64,.68 .5,.9 .3,1 .1,.95",
	"!": ".35,0 .35,.67|.35,.95 .35,1",
	"?": ".03,.17 .17,.03 .38,0 .57,.07 .66,.23 .6,.38 .42,.5 .35,.64|.35,.95 .35,1",
	".": ".35,.97 .35,1", ",": ".37,.88 .29,1",
	"-": ".08,.5 .62,.5", "'": ".36,0 .29,.2",
	"&": ".65,1 .16,.43 .07,.26 .1,.1 .25,0 .41,.02 .5,.15 .47,.29 .3,.43 .09,.59 0,.75 .05,.92 .24,1 .46,.94 .68,.61",
	"/": "0,1 .7,0", ":": ".35,.25 .35,.29|.35,.79 .35,.83",
	"+": ".05,.5 .65,.5|.35,.17 .35,.83",
	"(": ".52,0 .33,.11 .2,.3 .16,.5 .2,.7 .33,.89 .52,1",
	")": ".18,0 .37,.11 .5,.3 .54,.5 .5,.7 .37,.89 .18,1",
	"%": "0,1 .7,0|.16,0 .05,.03 0,.13 .05,.23 .16,.26 .27,.23 .32,.13 .27,.03 .16,0|.54,.74 .43,.77 .38,.87 .43,.97 .54,1 .65,.97 .7,.87 .65,.77 .54,.74",
	"#": ".24,0 .1,1|.6,0 .46,1|.02,.32 .7,.32|0,.68 .68,.68",
	"=": ".08,.36 .62,.36|.08,.65 .62,.65",
}

static var _glyph_cache: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _cell := Rect2()
var _rotation := 0.0

func _draw() -> void:
	_rng.seed = 0x4B49544348454E
	_rotation = 0.0
	_calendar()
	_shopping()
	_sticky_yellow()
	_sticky_pink()
	_child()
	_vet()
	_pizza()
	_polaroid()
	_postcard()
	_recipe()
	_jar(&"label_flour", "FLOUR")
	_jar(&"label_sugar", "SUGAR")
	_jar(&"label_rice", "RICE")
	_jar(&"label_oats", "OATS")
	_jar(&"label_pasta", "PASTA")
	_jar(&"label_coffee", "COFFEE")
	_jar(&"label_tea", "TEA")
	_jar(&"label_salt", "SALT")
	_cereal()
	_cereal_side()
	_milk()
	_treats()
	_treats_box()
	_tin()
	_spine(&"spine_0", "BREAD", Color("a24e43"))
	_spine(&"spine_1", "SOUPS", Color("357b83"))
	_spine(&"spine_2", "PASTA", Color("ba8e3f"))
	_spine(&"spine_3", "CAKES", Color("835773"))
	_spine(&"spine_4", "JAM", Color("983f59"))
	_spine(&"spine_5", "ONE POT", Color("4d7651"))
	_spine(&"spine_6", "SPICE", Color("b26638"))
	_spine(&"spine_7", "SALADS", Color("668b47"))
	_spine(&"spine_8", "COFFEE", Color("624838"))
	_spine(&"spine_9", "GRANDMA'S BOOK", Color("3d557b"))
	_chalk()
	_dial()
	_bowl()
	_oil()

static func _parse_glyphs() -> void:
	if not _glyph_cache.is_empty():
		return
	for key: String in GLYPHS:
		var strokes: Array[PackedVector2Array] = []
		var encoded: String = GLYPHS[key]
		for stroke: String in encoded.split("|"):
			var points := PackedVector2Array()
			for pair: String in stroke.split(" ", false):
				var xy := pair.split(",")
				points.append(Vector2(float(xy[0]), float(xy[1])))
			strokes.append(points)
		_glyph_cache[key] = strokes

func width_of(s: String, size: float, weight: float = 0.13, hand: float = 0.0) -> float:
	if s.is_empty():
		return 0.0
	var units := 0.0
	for letter: String in s.to_upper():
		units += 0.48 if letter == " " else 0.91
	return (units - 0.21 + weight + hand * 0.20) * size

func text(s: String, at: Vector2, size: float, color: Color, weight: float = 0.13, hand: float = 0.0, align: int = 0) -> float:
	_parse_glyphs()
	var width := width_of(s, size, weight, hand)
	var cursor := -width * (0.5 if align == 1 else (1.0 if align == 2 else 0.0))
	# A padded metric encloses the slant, rounded caps and all random variation.
	cursor += size * (weight * 0.5 + hand * 0.10)
	for i: int in range(s.length()):
		var letter := s.substr(i, 1).to_upper()
		if letter == " ":
			cursor += size * 0.48
			continue
		var scale_letter := 1.0 + _rng.randf_range(-0.035, 0.035) * hand
		var angle := _rng.randf_range(-0.035, 0.035) * hand
		var lift := (sin(float(i) * 1.7) * 0.025 + _rng.randf_range(-0.018, 0.018)) * hand
		var strokes: Array = _glyph_cache.get(letter, _glyph_cache["?"])
		for stroke: PackedVector2Array in strokes:
			var points := PackedVector2Array()
			for source: Vector2 in stroke:
				var p := source
				p.x += tan(deg_to_rad(8.0)) * (1.0 - p.y) * hand
				p += Vector2(_rng.randf_range(-0.007, 0.007), _rng.randf_range(-0.007, 0.007)) * hand
				p = ((p - Vector2(0.35, 0.5)) * scale_letter).rotated(angle) + Vector2(0.35, 0.5 + lift)
				p = Vector2(cursor, 0.0) + p * size
				points.append(at + p.rotated(_rotation))
			_rounded(points, color, maxf(1.5, size * weight * (1.65 if hand > 0.0 else 1.3)))
		cursor += size * 0.91
	return width

func _rounded(points: PackedVector2Array, color: Color, width: float) -> void:
	if points.size() < 2:
		return
	draw_polyline(points, color, width, true)
	draw_circle(points[0], width * 0.5, color, true, -1.0, true)
	draw_circle(points[points.size() - 1], width * 0.5, color, true, -1.0, true)

func paper(rect: Rect2, color: Color) -> void:
	draw_rect(rect, color)
	# Short flecks of pulp in the paper. Batch the two shades across each sheet.
	var pulp := PackedVector2Array()
	var grain := PackedVector2Array()
	for i: int in range(330):
		var a := rect.position + Vector2(_rng.randf_range(3.0, rect.size.x - 5.0), _rng.randf_range(3.0, rect.size.y - 4.0))
		var delta := Vector2(_rng.randf_range(0.8, 2.0), _rng.randf_range(-0.4, 0.4))
		if i % 3 == 0:
			grain.append(a)
			grain.append(a + delta * 1.8)
		else:
			pulp.append(a)
			pulp.append(a + delta)
	draw_multiline(grain, Color(WHITE, .12), .9)
	draw_multiline(pulp, Color(.22, .18, .12, .085), .8)
	draw_rect(rect.grow(-0.75), color.darkened(0.14), false, 1.0)

func scribble(from: Vector2, to: Vector2, color: Color = INK, height: float = 5.0, weight: float = 1.0) -> void:
	var points := PackedVector2Array()
	var count := maxi(8, int(from.distance_to(to) / maxf(2.0, height * 0.25)))
	for i: int in range(count + 1):
		var t := float(i) / float(count)
		points.append(from.lerp(to, t) + Vector2(0.0, sin(t * float(count) * 1.8) * height * _rng.randf_range(0.2, 0.65)))
	_rounded(points, color, weight)

func _p(x: float, y: float) -> Vector2:
	return _cell.position + _cell.size * Vector2(x, y)

func _box(x: float, y: float, w: float, h: float, color: Color) -> void:
	draw_rect(Rect2(_p(x, y), _cell.size * Vector2(w, h)), color)

func _line(points: Array[Vector2], color: Color, width: float = 1.0) -> void:
	var mapped := PackedVector2Array()
	for point: Vector2 in points:
		mapped.append(_p(point.x, point.y))
	_rounded(mapped, color, width)

func _poly(points: Array[Vector2], color: Color) -> void:
	var mapped := PackedVector2Array()
	for point: Vector2 in points:
		mapped.append(_p(point.x, point.y))
	draw_colored_polygon(mapped, color)

func _dot(x: float, y: float, radius: float, color: Color) -> void:
	draw_circle(_p(x, y), radius * minf(_cell.size.x, _cell.size.y), color, true, -1.0, true)

func _label(s: String, x: float, y: float, height: float, max_width: float, color: Color = INK, hand: float = 0.0, weight: float = 0.085, align: int = 0) -> void:
	var size := minf(height * _cell.size.y, max_width * _cell.size.x / maxf(width_of(s, 1.0, weight, hand), 0.001))
	text(s, _p(x, y), size, color, weight, hand, align)

func _begin(key: StringName, color: Color) -> void:
	_cell = CELLS[key][0]
	paper(_cell, color)

func _ellipse(at: Vector2, radius: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i: int in range(48):
		var angle := TAU * float(i) / 48.0
		points.append(at + Vector2(cos(angle), sin(angle)) * radius)
	draw_colored_polygon(points, color)

func heart(at: Vector2, size: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i: int in range(49):
		var t := TAU * float(i) / 48.0
		points.append(at + Vector2(16.0 * pow(sin(t), 3.0), -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))) * size / 34.0)
	draw_colored_polygon(points, color)

func paw(at: Vector2, size: float, color: Color) -> void:
	_ellipse(at + Vector2(0.0, size * 0.15), Vector2(0.24, 0.20) * size, color)
	for i: int in range(4):
		var angle := PI * (1.15 + float(i) * 0.23)
		_ellipse(at + Vector2(cos(angle), sin(angle)) * size * 0.36, Vector2(0.10, 0.13) * size, color)

func fir(at: Vector2, size: float, color: Color, snowy := false) -> void:
	draw_rect(Rect2(at + Vector2(-.024, -.19) * size, Vector2(.048, .19) * size), color.darkened(.2))
	for i: int in range(4):
		var y := -.99 + float(i) * .182
		var w := .118 + float(i) * .062
		var lean := sin(at.x + float(i) * 3.0) * .028
		var tip := at + Vector2(lean, y) * size
		var left := at + Vector2(-w, y + .35 + lean) * size
		var right := at + Vector2(w, y + .32) * size
		var crotch := at + Vector2(.02, y + .288) * size
		draw_colored_polygon(PackedVector2Array([tip, right, crotch, left]), color)
		if snowy:
			draw_colored_polygon(PackedVector2Array([tip, tip.lerp(right, .53), tip.lerp(crotch, .48), left]), Color("b7d4e4"))

func face(at: Vector2, size: float, color: Color = INK, happy: bool = true, fill: Color = Color("a4a7a5")) -> void:
	_ellipse(at, Vector2(0.43, 0.33) * size, fill)
	for sign_x: float in [-1.0, 1.0]:
		draw_colored_polygon(PackedVector2Array([at + Vector2(sign_x * 0.39, -0.10) * size, at + Vector2(sign_x * 0.38, -0.49) * size, at + Vector2(sign_x * 0.10, -0.27) * size]), fill)
		var eye := at + Vector2(sign_x * 0.18, -0.035) * size
		if happy:
			draw_arc(eye, size * 0.085, PI + 0.2, TAU - 0.2, 12, color, size * 0.022, true)
		else:
			draw_circle(eye, size * 0.035, color, true, -1.0, true)
		for j: int in range(3):
			draw_line(at + Vector2(sign_x * 0.25, 0.10) * size, at + Vector2(sign_x * 0.54, float(j - 1) * 0.10 + 0.12) * size, color, size * 0.018, true)
	draw_colored_polygon(PackedVector2Array([at + Vector2(-0.055, 0.06) * size, at + Vector2(0.055, 0.06) * size, at + Vector2(0.0, 0.13) * size]), color)
	draw_arc(at + Vector2(-0.07, 0.13) * size, size * 0.07, 0.0, PI, 10, color, size * 0.018, true)
	draw_arc(at + Vector2(0.07, 0.13) * size, size * 0.07, 0.0, PI, 10, color, size * 0.018, true)

func cat(at: Vector2, size: float, color: Color) -> void:
	_ellipse(at + Vector2(0.0, 0.10) * size, Vector2(0.27, 0.36) * size, color)
	draw_arc(at + Vector2(0.25, 0.18) * size, size * 0.22, -0.6, PI * 0.85, 24, color, size * 0.10, true)
	face(at + Vector2(0.0, -0.24) * size, size * 0.64, INK, true, color)
	for sx: float in [-1.0, 1.0]:
		_ellipse(at + Vector2(sx * 0.16, 0.42) * size, Vector2(0.13, 0.06) * size, color.lightened(0.10))

func _fish(at: Vector2, size: float, color: Color, skeleton: bool = false) -> void:
	if skeleton:
		draw_line(at + Vector2(-0.32, 0.0) * size, at + Vector2(0.30, 0.0) * size, color, size * 0.035, true)
		for i: int in range(4):
			var x := -0.20 + float(i) * 0.12
			_rounded(PackedVector2Array([at + Vector2(x - 0.04, -0.15) * size, at + Vector2(x, 0.0) * size, at + Vector2(x - 0.04, 0.15) * size]), color, size * 0.025)
		draw_circle(at + Vector2(0.33, 0.0) * size, size * 0.13, color, true, -1.0, true)
	else:
		_ellipse(at, Vector2(0.38, 0.19) * size, color)
	draw_colored_polygon(PackedVector2Array([at + Vector2(-0.29, 0.0) * size, at + Vector2(-0.52, -0.20) * size, at + Vector2(-0.52, 0.20) * size]), color)
	draw_circle(at + Vector2(0.33, -0.025) * size, size * 0.025, WHITE, true, -1.0, true)

func _star(at: Vector2, radius: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i: int in range(10):
		var angle := float(i) * PI / 5.0 - PI * 0.5
		points.append(at + Vector2(cos(angle), sin(angle)) * radius * (1.0 if i % 2 == 0 else 0.40))
	draw_colored_polygon(points, color)

func _calendar_cabin() -> void:
	# Ochre light from the two windows falls across the blue snow.
	_poly([Vector2(.52, .395), Vector2(.73, .396), Vector2(.81, .412), Vector2(.645, .417), Vector2(.465, .407)], Color("85a7c3"))
	_poly([Vector2(.69, .396), Vector2(.72, .396), Vector2(.79, .43), Vector2(.7, .426)], Color("f8e1ae"))
	_poly([Vector2(.513, .396), Vector2(.553, .396), Vector2(.535, .433), Vector2(.461, .43)], Color("ffeabe"))
	var timber := Color("653841")
	_box(.625, .326, .16, .075, timber)
	_poly([Vector2(.482, .401), Vector2(.482, .334), Vector2(.56, .28), Vector2(.64, .334), Vector2(.64, .401)], Color("ae5341"))
	for i: int in range(7):
		_box(.484, .342 + float(i) * .009, .298, .0016, Color("582d395c"))
	_box(.578, .349, .039, .052, timber)
	_dot(.608, .377, .0028, GOLD)
	for x: float in [.507, .684]:
		_box(x - .006, .344, .055, .041, Color("f29852"))
		_box(x, .348, .043, .033, Color("fff0a6"))
		_box(x + .019, .347, .004, .035, timber)
		_box(x, .36, .043, .003, timber)
		_box(x - .009, .384, .061, .003, WHITE)
	# Fascia below the thick snow cap, then the chimney and a curl of woodsmoke.
	_poly([Vector2(.457, .331), Vector2(.558, .271), Vector2(.705, .271), Vector2(.809, .331), Vector2(.809, .342), Vector2(.646, .342), Vector2(.558, .291), Vector2(.457, .343)], Color("283849"))
	_poly([Vector2(.45, .331), Vector2(.554, .266), Vector2(.7, .266), Vector2(.815, .331), Vector2(.644, .332), Vector2(.555, .281), Vector2(.456, .336)], WHITE)
	_line([Vector2(.592, .284), Vector2(.654, .324), Vector2(.727, .324)], Color("bfd8e0"), 3.0)
	_box(.676, .241, .034, .052, timber)
	_box(.668, .24, .05, .009, Color("8f4940"))
	_box(.668, .236, .05, .005, WHITE)
	_poly([Vector2(.689, .237), Vector2(.676, .217), Vector2(.624, .202), Vector2(.602, .177), Vector2(.521, .145), Vector2(.619, .164), Vector2(.643, .194), Vector2(.695, .214), Vector2(.697, .237)], Color(WHITE, .42))

func _winter_print() -> void:
	var dusk := Color("152d51")
	var horizon := Color("779cb4")
	draw_polygon(PackedVector2Array([_p(.012, .008), _p(.988, .008), _p(.988, .36), _p(.012, .36)]), PackedColorArray([dusk, dusk, horizon, horizon]))
	for i: int in range(60):
		var x := _rng.randf_range(.04, .96)
		var y := _rng.randf_range(.025, .28)
		var r := _rng.randf_range(.001, .0026)
		if i % 8 == 0:
			_star(_p(x, y), r * _cell.size.x * 4.0, CREAM)
		else:
			_dot(x, y, r, WHITE)
	# Leave the sky visible through the crescent, including its soft halo.
	_dot(.76, .105, .109, Color(CREAM, .046))
	_dot(.76, .105, .079, Color(CREAM, .08))
	var moon := PackedVector2Array()
	for i: int in range(48):
		var arc := Vector2.from_angle(PI * (.5 + float(i if i <= 24 else 48 - i) / 24.0))
		if i > 24:
			arc.x *= .48
		moon.append(_p(.76, .105) + arc.rotated(-.65) * _cell.size.x * .061)
	draw_colored_polygon(moon, Color("fff1c2"))
	_poly([Vector2(.012, .285), Vector2(.23, .178), Vector2(.39, .253), Vector2(.47, .215), Vector2(.68, .293), Vector2(.86, .2), Vector2(.988, .268), Vector2(.988, .4), Vector2(.012, .4)], Color("507798"))
	_poly([Vector2(.092, .246), Vector2(.23, .178), Vector2(.368, .243), Vector2(.264, .214), Vector2(.236, .222), Vector2(.221, .207)], Color("b6d3e3"))
	_poly([Vector2(.71, .278), Vector2(.86, .2), Vector2(.964, .257), Vector2(.862, .224), Vector2(.846, .238), Vector2(.823, .234)], Color("99bdd2"))
	_poly([Vector2(.012, .273), Vector2(.24, .289), Vector2(.51, .34), Vector2(.80, .292), Vector2(.988, .283), Vector2(.988, .48), Vector2(.012, .48)], Color("89adc5"))
	for i: int in range(12):
		var x := .065 + float(i) * .079
		fir(_p(x, .36 + sin(float(i) * .63) * .015), _cell.size.y * _rng.randf_range(.05, .102), Color("396178"))
	_poly([Vector2(.012, .376), Vector2(.29, .34), Vector2(.76, .38), Vector2(.988, .325), Vector2(.988, .493), Vector2(.012, .493)], Color("c9dfe9"))
	_calendar_cabin()
	_poly([Vector2(.012, .42), Vector2(.26, .397), Vector2(.598, .436), Vector2(.89, .411), Vector2(.988, .427), Vector2(.988, .493), Vector2(.012, .493)], Color("edf3ec"))
	# A curved track and alternating boot prints on the path home.
	_poly([Vector2(.572, .401), Vector2(.62, .401), Vector2(.67, .425), Vector2(.656, .446), Vector2(.498, .493), Vector2(.311, .493), Vector2(.582, .444), Vector2(.615, .428)], Color("abc8da"))
	for i: int in range(12):
		var t := float(i) / 11.0
		var x := .595 + t * (.354 - .559 * t)
		var y := .408 + t * .075 + (.002 if i % 2 == 0 else -.002)
		_ellipse(_p(x, y), Vector2(1.3 + 4.0 * t, 1.7 + t), Color("688da5"))
	fir(_p(.266, .416), _cell.size.y * .118, Color("275169"), true)
	fir(_p(.118, .462), _cell.size.y * .19, Color("183f54"), true)
	fir(_p(.882, .448), _cell.size.y * .164, Color("20495e"), true)
	draw_rect(Rect2(_p(.012, .008), _cell.size * Vector2(.976, .485)), Color(dusk, .55), false, 1.8)

func _calendar() -> void:
	_begin(&"calendar", WHITE)
	_winter_print()
	_label("DECEMBER", .5, .522, .037, .84, RED, 0.0, .085, 1)
	_label("SMALL DAYS / BIG NAPS", .5, .575, .009, .65, INK, 0.0, .07, 1)
	var days: Array[String] = ["MO", "TU", "WE", "TH", "FR", "SA", "SU"]
	for col: int in range(7):
		_label(days[col], .1 + float(col) * .1333, .609, .013, .09, RED if col >= 5 else INK, 0.0, .07, 1)
	for row: int in range(6):
		_line([Vector2(.035, .64 + float(row) * .066), Vector2(.965, .64 + float(row) * .066)], Color("c5c7c1"), .7)
	for col: int in range(8):
		_line([Vector2(.035 + float(col) * .133, .64), Vector2(.035 + float(col) * .133, .97)], Color("d3d2ca"), .65)
	for day: int in range(1, 32):
		var slot := day # December starts on Tuesday: Monday is the empty slot 0.
		var col := slot % 7
		var row := int(slot / 7)
		var x := .10 + float(col) * .133
		var y := .65 + float(row) * .066
		_label(str(day), x, y, .021, .09, RED if col >= 5 else INK, 0.0, .065, 1)
		if day <= 20:
			var slip := sin(float(day) * 2.63) * .007
			var slant := cos(float(day) * 1.91) * .004
			_line([Vector2(x-.037+slip,y+.001), Vector2(x+.032,y+.028+slant)], BLUE, 1.8)
			_line([Vector2(x-.03,y+.03-slant), Vector2(x+.039+slip,y-.001)], Color("416b9b"), 1.3)
		if day == 24:
			var loop := PackedVector2Array()
			for j: int in range(45):
				var angle := TAU * float(j) / 44.0
				loop.append(_p(x + cos(angle) * .046, y + .013 + sin(angle) * .022 + sin(angle*3.0)*.0015))
			_rounded(loop, RED, 2.2)
		if day == 22:
			_label("VET !!", x, y+.035, .010, .11, BLUE, .9, .065, 1)
		if day == 26:
			_label("MUM", x, y+.035, .012, .105, BLUE, .9, .065, 1)
		if day == 25:
			heart(_p(x, y+.043), _cell.size.x*.035, RED)
		if day == 28:
			_label("WINDOW", x, y+.032, .008, .116, BLUE, .9, .07, 1)
			_label("GUY", x, y+.045, .008, .105, BLUE, .9, .07, 1)

func _shopping() -> void:
	_begin(&"shopping", WHITE)
	for i: int in range(1, 18):
		_line([Vector2(.015,float(i)*.055), Vector2(.985,float(i)*.055)], Color("cadce4"), .6)
	for i: int in range(1, 12):
		_line([Vector2(float(i)*.083,.015), Vector2(float(i)*.083,.985)], Color("cadce4"), .6)
	_line([Vector2(.115,.02), Vector2(.115,.98)], Color("e0adb0"), .8)
	# Opaque white ragged top: the notebook ruling stops at the torn edge.
	var torn: Array[Vector2] = [Vector2(.004,.004), Vector2(.996,.004), Vector2(.996,.037)]
	for i: int in range(24, -1, -1):
		torn.append(Vector2(.004 + float(i)*.0413, _rng.randf_range(.027,.057)))
	_poly(torn, WHITE)
	var items: Array[String] = ["CAT FOOD", "MILK", "EGGS", "CANDLES", "NEW VASE", "GLUE", "NEW MUG", "TUNA", "(NOT FOR CAT)"]
	for i: int in range(items.size()):
		# Door magnets sit 12 mm below the top, so keep the writing below them.
		var y := .176 + float(i) * .089
		_label(items[i], .16, y, .032, .77, BLUE, 1.0, .073)
		if i < 2:
			_line([Vector2(.14,y+.019), Vector2(.89 if i == 0 else .55,y+.009)], BLUE, 1.5)
	_label("ASK CAT? NO.", .18, .95, .015, .7, BLUE, 1.0, .07)

func _sticky_yellow() -> void:
	_begin(&"sticky_yellow", Color("f7de70"))
	_box(.012,.012,.976,.11,Color("eed269"))
	_label("NOT ON THE", .5, .345, .085, .83, INK, 1.0, .07, 1)
	_label("COUNTER!", .5, .475, .083, .82, INK, 1.0, .07, 1)
	face(_p(.5, .767), _cell.size.x * .34, INK, false, Color("f7de70"))
	_line([Vector2(.29, .592), Vector2(.72, .937)], RED, 3.0)
	_line([Vector2(.28, .924), Vector2(.71, .603)], RED, 3.0)

func _sticky_pink() -> void:
	_begin(&"sticky_pink", Color("efa7b8"))
	_box(.012,.012,.976,.11,Color("e99bad"))
	var lines: Array[String] = ["CAT WAS FED", "AT 7.", "DON'T", "BELIEVE IT."]
	for i: int in range(4):
		_label(lines[i], .5, .345 + float(i) * .147, .082, .83, INK, 1.0, .073, 1)
	_line([Vector2(.19, .911), Vector2(.79, .891)], INK, 1.7)
	paw(_p(.83,.15), _cell.size.x*.12, Color("b35571"))

func _wax(points: Array[Vector2], color: Color, width: float) -> void:
	_line(points, Color(color, .64), width)
	for pass_index: int in range(3):
		var shifted: Array[Vector2] = []
		for point: Vector2 in points:
			shifted.append(point + Vector2(_rng.randf_range(-.002,.002), _rng.randf_range(-.003,.003)))
		_line(shifted, Color(color, .25), width*.24)

func _child() -> void:
	_begin(&"child", Color("faf5df"))
	_dot(.115,.17,.075,Color("f6c64c"))
	for i: int in range(12):
		var angle := float(i)*TAU/12.0
		var center := _p(.115,.17)
		var direction := Vector2(cos(angle),sin(angle))
		draw_line(center+direction*_cell.size.y*.09,center+direction*_cell.size.y*.125,Color("edbd43"),3.0,true)
	_wax([Vector2(.15,.76),Vector2(.16,.39),Vector2(.34,.4),Vector2(.35,.78)],Color("ca6054"),5.0)
	_wax([Vector2(.12,.41),Vector2(.24,.21),Vector2(.38,.43)],Color("8f5260"),6.0)
	_wax([Vector2(.22,.76),Vector2(.22,.59),Vector2(.28,.6),Vector2(.29,.77)],Color("8774a0"),4.0)
	_wax([Vector2(.18,.46),Vector2(.29,.47),Vector2(.29,.55),Vector2(.18,.55),Vector2(.18,.46)],BLUE,3.2)
	# The cat is larger than the house. Of course it is.
	cat(_p(.59,.50),_cell.size.y*.60,Color("979b9c"))
	for i: int in range(55):
		var x := .025+float(i)*.0175
		_wax([Vector2(x,.86),Vector2(x+.008,.76-_rng.randf_range(0.0,.05)),Vector2(x+.016,.85)],Color("75a55d"),2.2)
	_dot(.86,.53,.038,Color("e9ad87"))
	_wax([Vector2(.86,.57),Vector2(.85,.72),Vector2(.8,.81)],BLUE,4.0)
	_wax([Vector2(.85,.72),Vector2(.9,.8)],BLUE,4.0)
	_wax([Vector2(.8,.63),Vector2(.85,.6),Vector2(.91,.64)],RED,4.0)
	heart(_p(.85,.28),_cell.size.y*.10,RED)
	heart(_p(.4,.14),_cell.size.y*.065,Color("d77796"))
	_label("SMOKEY", .52, .90, .064, .72, Color("7950a0"), 1.5, .16, 1)

func _vet() -> void:
	_begin(&"vet", WHITE)
	_box(.01,.012,.22,.976,TEAL)
	paw(_p(.12,.34),_cell.size.y*.28,WHITE)
	_label("VET", .727, .132, .15, .235, TEAL, 0.0, .10)
	_label("DR. BARK", .29, .485, .095, .63, INK)
	_label("TUE 22 DEC 9:30",.29,.68,.10,.63,BLUE,.7,.075)
	_label("CATS WELCOME. HUMANS TOO.",.29,.87,.037,.63,TEAL,0.0,.06)

func _pizza() -> void:
	_begin(&"pizza", Color("bd3d3b"))
	_label("PIZZA",.5,.05,.085,.85,WHITE,0.0,.12,1)
	_label("LUNA",.5,.15,.08,.8,GOLD,0.0,.11,1)
	var center := _p(.5,.48)
	var radius := _cell.size.x*.38
	# Filled sector with an actual empty wedge, rather than a triangle painted over toppings.
	var sector := PackedVector2Array([center])
	for i: int in range(65):
		var a := .42+float(i)*(TAU-1.0)/64.0
		sector.append(center+Vector2(cos(a),sin(a))*radius)
	draw_colored_polygon(sector, Color("ce8b3e"))
	sector = PackedVector2Array([center])
	for i: int in range(65):
		var a := .42+float(i)*(TAU-1.0)/64.0
		sector.append(center+Vector2(cos(a),sin(a))*radius*.87)
	draw_colored_polygon(sector, Color("f3d36f"))
	for i: int in range(22):
		var a := _rng.randf_range(.65,TAU-.8)
		var p := center+Vector2(cos(a),sin(a))*radius*_rng.randf_range(.2,.75)
		draw_circle(p,radius*.067,Color("a73c35"),true,-1.0,true)
		draw_arc(p+Vector2(3,-3),radius*.04,.2,2.5,8,Color("f9e3b0"),1.0,true)
	_label("2 FOR 1",.5,.76,.06,.86,WHITE,0.0,.12,1)
	_label("555 0143",.5,.86,.038,.80,GOLD,0.0,.09,1)
	_label("HOT / ROUND / SLIGHTLY MOONISH",.5,.933,.016,.85,WHITE,0.0,.06,1)
	_label("COLLECTION ONLY + FREE NAPKINS",.5,.96,.012,.85,WHITE,0.0,.06,1)

func _polaroid() -> void:
	_begin(&"polaroid", WHITE)
	# Frosted panes behind the tabby. The two thin edges suggest a recessed print.
	_box(.06, .047, .88, .748, Color("ddd9cb"))
	_box(.068, .053, .864, .732, Color("465767"))
	_box(.077, .064, .848, .714, Color("8eb0bd"))
	_poly([Vector2(.077, .25), Vector2(.53, .167), Vector2(.925, .276), Vector2(.925, .45), Vector2(.077, .45)], Color("dce5df"))
	_box(.343, .064, .036, .337, CREAM)
	_box(.077, .184, .848, .025, CREAM)
	_box(.077, .346, .848, .034, WHITE)
	_box(.077, .38, .848, .398, Color("855446"))
	_ellipse(_p(.493, .69), _cell.size * Vector2(.408, .075), Color("563b38"))
	_poly([Vector2(.103, .476), Vector2(.245, .39), Vector2(.765, .393), Vector2(.899, .482), Vector2(.795, .589), Vector2(.22, .587)], Color("563d32"))
	var stripe := Color("57676f")
	var coat := Color("9fa8aa")
	_ellipse(_p(.411, .438), _cell.size * Vector2(.245, .153), coat)
	for i: int in range(3):
		var x := .251 + float(i) * .068
		var y := .292 + float((2-i) * (2-i)) * .009
		_poly([Vector2(x, y), Vector2(x + .041, y - .01), Vector2(x + .025, y + .08)], stripe)
	_ellipse(_p(.603, .489), _cell.size * Vector2(.143, .057), RED)
	_dot(.61, .534, .029, GOLD)
	_dot(.601, .527, .008, WHITE)
	face(_p(.61, .385), _cell.size.x * .455, INK, true, Color("c3c8c5"))
	for side: float in [-1.0, 1.0]:
		_poly([Vector2(.61 + side * .151, .236), Vector2(.61 + side * .147, .302), Vector2(.61 + side * .094, .283)], Color("ce8f81"))
	for x: float in [.557, .61, .663]:
		_poly([Vector2(x - .019, .274), Vector2(x, .335), Vector2(x + .019, .274)], stripe)
	# Corrugated carton with a strip of packing tape and a curled tail over the lip.
	_poly([Vector2(.103, .476), Vector2(.232, .561), Vector2(.241, .739), Vector2(.111, .664)], Color("ac7449"))
	_poly([Vector2(.776, .566), Vector2(.899, .482), Vector2(.889, .679), Vector2(.772, .748)], Color("bd8656"))
	_poly([Vector2(.232, .561), Vector2(.776, .566), Vector2(.772, .748), Vector2(.241, .739)], Color("dfb379"))
	_box(.449, .567, .077, .175, Color("edd19c"))
	_line([Vector2(.103, .476), Vector2(.232, .561), Vector2(.776, .566), Vector2(.899, .482)], Color("ffe5b7"), 3.0)
	draw_arc(_p(.326, .581), _cell.size.x * .094, PI * .34, PI * 1.75, 22, stripe, 18.0, true)
	for i: int in range(3):
		var a := PI * (.53 + float(i) * .427)
		draw_arc(_p(.326, .581), _cell.size.x * .094, a, a + .51, 6, coat, 18.0, true)
	for x: float in [.56, .703]:
		_ellipse(_p(x, .566), _cell.size * Vector2(.06, .049), Color("f5eee3"))
		for dx: float in [-.017, .017]:
			_line([Vector2(x + dx, .594), Vector2(x + dx, .611)], Color("998c82"), 1.7)
	_label("BOX = CAT",.5,.86,.046,.83,BLUE,1.0,.075,1)
	_label("RENT: ONE TUNA",.5,.947,.018,.72,BLUE,.7,.07,1)

func _postcard() -> void:
	_begin(&"postcard", Color("8fd0d5"))
	_box(.012,.42,.976,.568,Color("409ca9"))
	_dot(.78,.23,.098,Color("ffe2a0"))
	_poly([Vector2(.012,.8),Vector2(.3,.72),Vector2(.65,.83),Vector2(.988,.76),Vector2(.988,.988),Vector2(.012,.988)],Color("edcf96"))
	for i: int in range(18):
		var x := _rng.randf_range(.06,.88)
		var y := _rng.randf_range(.46,.73)
		_line([Vector2(x,y),Vector2(x+.055,y-.002)],Color("a2d5ce"),.9)
	_poly([Vector2(.48,.62),Vector2(.7,.62),Vector2(.65,.68),Vector2(.53,.68)],Color("724c3d"))
	_line([Vector2(.59,.33),Vector2(.59,.63)],WHITE,1.5)
	_poly([Vector2(.58,.35),Vector2(.58,.59),Vector2(.42,.59)],WHITE)
	_poly([Vector2(.61,.39),Vector2(.61,.59),Vector2(.73,.59)],Color("edd77f"))
	_line([Vector2(.18,.87),Vector2(.2,.61),Vector2(.26,.32)],Color("86694b"),6.0)
	for i: int in range(6):
		var end := Vector2(.26+cos(float(i)*.65+ .15)*.20,.32+sin(float(i)*.65+.15)*.13)
		_line([Vector2(.26,.32),end.lerp(Vector2(.26,.25),.25),end],Color("3f795b"),5.0)
	_label("WISH YOU WERE HERE",.5,.075,.075,.85,WHITE,.25,.09,1)
	_label("THE CAT WOULD HATE THE WATER",.57,.91,.026,.77,Color("6d6350"),.6,.065,1)

func _recipe() -> void:
	_begin(&"recipe", CREAM)
	_line([Vector2(.045,.06),Vector2(.955,.06)],RED,2.2)
	# Leave a gap for the square magnet, slightly to the right of centre.
	_label("GINGER", .073, .12, .085, .325, RED, .75, .075)
	_label("COOKIES", .625, .12, .085, .326, RED, .75, .075)
	var lines: Array[String] = ["200 G FLOUR", "100 G BUTTER", "75 G SUGAR", "1 EGG + 2 TSP GINGER", "180 C / 12 MIN", "MAKES 18. OR 12 BIG ONES."]
	for i: int in range(6):
		var y := .29 + float(i) * .105
		_box(.045, y + .058, .91, .004, Color(TEAL, .19))
		_label(lines[i], .08, y, .04, .82, INK, .85, .065)
	# Doodle of icing on a toasted biscuit and a star cut from the same dough.
	var biscuit := _p(.736, .342)
	var size := _cell.size.y * .104
	draw_circle(biscuit + Vector2(1, 3), size, Color("99532c"), true, -1.0, true)
	draw_circle(biscuit, size, Color("c37d45"), true, -1.0, true)
	draw_arc(biscuit, size * .84, 0.0, TAU, 25, WHITE, 2.0, true)
	for i: int in range(6):
		var arm := Vector2.from_angle(float(i) * PI / 3.0 - .24) * size
		draw_line(biscuit, biscuit + arm * .69, WHITE, 2.4, true)
		draw_circle(biscuit + arm * .58, 3.1, WHITE, true, -1.0, true)
	var star := _p(.842, .412)
	_star(star + Vector2(1, 3), size * 1.37, Color("894931"))
	_star(star, size * 1.37, Color("d89150"))
	_star(star, size * .93, WHITE)
	_dot(.842, .412, .023, RED)
	# A broken ring left by a mug.
	for i: int in range(7):
		var shift := Vector2(_rng.randf_range(-1.5, 1.5), _rng.randf_range(-1.5, 1.5))
		draw_arc(_p(.79, .63) + shift, _cell.size.y * .22 + float(i) * .4, .2 + shift.x * .24, TAU - .35 + shift.y * .39, 64, Color(.43, .27, .12, .075), 1.6, true)
	_dot(.91, .83, .013, Color(.43, .27, .12, .21))
	_dot(.931, .807, .007, Color(.43, .27, .12, .17))
	_label("MUM'S / KEEP THIS ONE",.08,.94,.018,.77,RED,.8,.065)

func _jar(key: StringName, title: String) -> void:
	_begin(key,Color("c7a379"))
	draw_rect(_cell.grow(-_cell.size.y*.065),Color("69503d"),false,1.0)
	draw_rect(_cell.grow(-_cell.size.y*.095),Color("967554"),false,.6)
	_label(title,.5,.32,.22,.80,Color("493f35"),0.0,.075,1)
	_line([Vector2(.31,.72),Vector2(.69,.72)],Color("86684b"),.8)
	_dot(.5,.80,.013,Color("86684b"))

func _cereal() -> void:
	_begin(&"cereal",Color("233c71"))
	for i: int in range(45):
		_star(_p(_rng.randf_range(.04,.96),_rng.randf_range(.03,.96)),_cell.size.x*_rng.randf_range(.004,.013),Color("f4d47f"))
	_label("MOON",.5,.08,.095,.86,WHITE,0.0,.15,1)
	_label("CRUNCH",.5,.205,.09,.87,GOLD,0.0,.15,1)
	_label("A SMALL STEP FOR BREAKFAST",.5,.335,.018,.83,WHITE,0.0,.07,1)
	# Milk splash, drawn behind the bowl and cereal.
	_poly([Vector2(.18,.65),Vector2(.11,.51),Vector2(.23,.56),Vector2(.25,.42),Vector2(.36,.55),Vector2(.5,.46),Vector2(.56,.55),Vector2(.75,.43),Vector2(.72,.58),Vector2(.88,.54),Vector2(.79,.69)],Color("e1eef0"))
	_poly([Vector2(.12,.64),Vector2(.88,.64),Vector2(.79,.77),Vector2(.65,.83),Vector2(.35,.83),Vector2(.21,.77)],Color("e9ece6"))
	_ellipse(_p(.5,.64),_cell.size*Vector2(.38,.075),WHITE)
	_ellipse(_p(.5,.635),_cell.size*Vector2(.32,.049),Color("d8e5df"))
	for i: int in range(22):
		var cx := _rng.randf_range(.23,.77)
		var cy := _rng.randf_range(.59,.66)
		var radius := _cell.size.x*.028
		draw_arc(_p(cx,cy),radius,.65,TAU-.65,18,Color("d59635"),radius*.66,true)
		draw_arc(_p(cx,cy),radius*.9,.7,TAU-.7,18,GOLD,radius*.43,true)
	_box(.07,.87,.86,.075,GOLD)
	_label("WITH HONEY",.5,.888,.035,.75,Color("253a65"),0.0,.11,1)
	_label("NET 375 G",.08,.965,.012,.6,WHITE,0.0,.07)

func _cereal_side() -> void:
	_begin(&"cereal_side",Color("233c71"))
	_label("MOON",.5,.035,.031,.82,GOLD,0.0,.10,1)
	_label("CRUNCH",.5,.085,.025,.85,WHITE,0.0,.10,1)
	_label("NUTRITION",.5,.17,.019,.86,WHITE,0.0,.08,1)
	_label("PER 100 G",.5,.22,.012,.82,WHITE,0.0,.065,1)
	var names: Array[String] = ["ENERGY", "FAT", "SUGARS", "FIBRE", "PROTEIN", "SALT"]
	var values: Array[String] = ["382", "4.2", "18.0", "6.1", "8.0", "0.3"]
	for i: int in range(6):
		var y := .29+float(i)*.071
		_label(names[i],.10,y,.012,.49,WHITE,0.0,.06)
		_label(values[i],.9,y,.013,.28,GOLD,0.0,.07,2)
		_line([Vector2(.1,y+.028),Vector2(.9,y+.028)],Color("8190ac"),.55)
	_label("INGREDIENTS",.1,.76,.013,.8,GOLD,0.0,.07)
	for i: int in range(7):
		scribble(_p(.1,.80+float(i)*.018),_p(.9 if i<6 else .55,.80+float(i)*.018),Color("c9d0dc"),.8,.45)
	for i: int in range(30):
		var x := .16+float(i)*.022
		_line([Vector2(x,.943),Vector2(x,.982)],WHITE,1.3 if i%3==0 else .65)

func _milk() -> void:
	_begin(&"milk",WHITE)
	_box(.012,.012,.976,.16,Color("478a69"))
	_label("DAILY DAISY",.5,.045,.035,.82,WHITE,0.0,.08,1)
	_label("MILK",.5,.22,.095,.84,Color("3d7c60"),0.0,.14,1)
	# Round cow muzzle, ears, spots and little horns.
	var center := _p(.5,.49)
	var s := _cell.size.x*.66
	draw_circle(center,s*.40,Color("e9ece2"),true,-1.0,true)
	for sx: float in [-1.0,1.0]:
		_ellipse(center+Vector2(sx*.4,-.1)*s,Vector2(.17,.09)*s,INK)
		draw_line(center+Vector2(sx*.23,-.28)*s,center+Vector2(sx*.27,-.46)*s,Color("c1a777"),s*.07,true)
		draw_circle(center+Vector2(sx*.18,-.08)*s,s*.04,INK,true,-1.0,true)
	_ellipse(center+Vector2(-.16,-.22)*s,Vector2(.15,.10)*s,INK)
	_ellipse(center+Vector2(0.0,.22)*s,Vector2(.31,.20)*s,Color("e5b1a9"))
	for sx: float in [-1.0,1.0]:
		draw_circle(center+Vector2(sx*.13,.20)*s,s*.035,INK,true,-1.0,true)
	_poly([Vector2(.012,.75),Vector2(.24,.67),Vector2(.55,.76),Vector2(.79,.69),Vector2(.988,.73),Vector2(.988,.988),Vector2(.012,.988)],Color("7ca678"))
	_poly([Vector2(.012,.85),Vector2(.3,.77),Vector2(.6,.84),Vector2(.988,.79),Vector2(.988,.988),Vector2(.012,.988)],Color("4d8b67"))
	_label("1 L",.5,.87,.06,.65,WHITE,0.0,.12,1)

func _treats() -> void:
	_begin(&"treats",Color("e98d3e"))
	_box(.015,.02,.97,.035,Color("c87537"))
	_line([Vector2(.05,.074),Vector2(.95,.074)],Color("f2b36a"),1.5)
	_label("PURR",.5,.12,.08,.86,Color("703d43"),0.0,.14,1)
	_label("BITS",.5,.225,.08,.78,WHITE,0.0,.14,1)
	face(_p(.5,.49),_cell.size.x*.51,Color("713b41"),true,Color("f7d599"))
	for i: int in range(3):
		_fish(_p(.24+float(i)*.26,.73),_cell.size.x*.19,Color("ad593b"))
	_box(.09,.82,.82,.095,Color("753f49"))
	_label("SALMON",.5,.846,.039,.70,WHITE,0.0,.11,1)
	_label("GOOD CAT. QUESTIONABLE ALIBI.",.5,.96,.014,.85,Color("713b41"),0.0,.07,1)

func _treats_box() -> void:
	_begin(&"treats_box",Color("e4d7df"))
	for i: int in range(7):
		paw(_p(.09+float(i)*.136,.18 if i%2==0 else .82),_cell.size.y*.17,Color("c4abc7"))
	_label("MEOW",.5,.31,.15,.84,Color("704b85"),0.0,.13,1)
	_label("MIX-UP",.5,.54,.13,.84,Color("704b85"),0.0,.13,1)
	_label("EVERY FLAVOUR IS THE FAVOURITE",.5,.93,.027,.85,Color("704b85"),0.0,.065,1)

func _tin() -> void:
	_begin(&"tin",Color("ded9c7"))
	_box(.005,.06,.99,.055,TEAL)
	_box(.005,.89,.99,.05,TEAL)
	for i: int in range(2):
		var x := .03+float(i)*.5
		_fish(_p(x+.06,.5),_cell.size.y*.72,TEAL)
		_label("TUNA DELUXE",x+.125,.31,.27,.35,TEAL,0.0,.10)
		_label("FOR CATS WITH STANDARDS",x+.125,.72,.075,.34,INK,0.0,.065)

func _spine(key: StringName, title: String, color: Color) -> void:
	color = color.lerp(Color(0.42, 0.38, 0.34), 0.38)              # cloth that stood in the sun for years
	_begin(key,color)
	_box(.07,.01,.045,.98,color.lightened(.14))
	_box(.88,.01,.04,.98,color.darkened(.22))
	for y: float in [.045,.065,.935,.955]:
		_line([Vector2(.22,y),Vector2(.78,y)],GOLD,.8)
	_star(_p(.5,.12),_cell.size.x*.12,GOLD)
	var size := minf(_cell.size.x*.40,_cell.size.y*.65/width_of(title,1.0,.075))
	_rotation = PI*.5
	text(title,_p(.71,.52),size,CREAM,.075,0.0,1)
	_rotation = 0.0
	_label(str(1+int(String(key).get_slice("_",1))),.5,.85,.024,.60,GOLD,0.0,.07,1)

func _chalk() -> void:
	_begin(&"chalk",Color("293d38"))
	# Broad low-opacity wipe marks plus fine chalk pores; no texture resources.
	for i: int in range(130):
		var a := _p(_rng.randf_range(.05,.90),_rng.randf_range(.03,.97))
		var b := a+Vector2(_rng.randf_range(10.0,_cell.size.x*.06),_rng.randf_range(-3.0,3.0))
		draw_line(a,b,Color(.78,.83,.74,.016),_rng.randf_range(2.0,12.0),true)
	_label("THIS WEEK",.5,.065,.06,.84,Color("e2e1c9"),1.0,.072,1)
	_line([Vector2(.09,.15),Vector2(.91,.146)],Color("d4cda8"),2.0)
	var lines: Array[String] = ["MO SOUP", "TU PASTA", "WE SOUP AGAIN", "TH PIZZA", "FR FISH (GUARD IT!)"]
	for i: int in range(5):
		_label(lines[i],.09,.21+float(i)*.105,.035,.82,Color("dbded0"),1.0,.065)
	cat(_p(.29,.82),_cell.size.x*.25,Color("b1c0ac"))
	_fish(_p(.68,.81),_cell.size.x*.25,Color("ddc898"),true)
	_line([Vector2(.39,.77),Vector2(.48,.75),Vector2(.51,.78)],Color("b1c0ac"),1.4)
	_label("NO HELP REQUIRED, SMOKEY",.5,.94,.018,.82,Color("d4cda8"),.9,.065,1)
	for i: int in range(500):
		_dot(_rng.randf_range(.03,.97),_rng.randf_range(.03,.97),.0007,Color(.85,.88,.79,.09))

func _dial() -> void:
	_begin(&"dial",Color("232728"))
	var radius := _cell.size.x*.37
	for i: int in range(33):
		var a := deg_to_rad(135.0+float(i)*270.0/32.0)
		var direction := Vector2(cos(a),sin(a))
		draw_line(_p(.5,.51)+direction*radius*.87,_p(.5,.51)+direction*radius,WHITE,1.5 if i%8==0 else .7,true)
	for i: int in range(5):
		var a := deg_to_rad(145.0+float(i)*62.5)
		var pos := _p(.5,.51)+Vector2(cos(a),sin(a))*radius*.66
		text(str(50+i*50),pos-Vector2(0.0,_cell.size.y*.025),_cell.size.y*.05,WHITE,.075,0.0,1)
	_label("OFF",.5,.045,.07,.43,WHITE,0.0,.09,1)
	_dot(.5,.51,.075,Color("424747"))
	_line([Vector2(.5,.49),Vector2(.5,.435)],WHITE,1.5)

func _bowl() -> void:
	_begin(&"bowl",WHITE)
	for y: float in [.10,.90]:
		_line([Vector2(.006,y),Vector2(.994,y)],Color("263f66"),1.1)
	for i: int in range(3):
		var x := .022+float(i)/3.0
		_fish(_p(x+.075,.5),_cell.size.y*.85,Color("263f66"),true)
		_label("CAT",x+.17,.30,.36,.135,Color("263f66"),0.0,.12)

func _oil() -> void:
	_begin(&"oil",CREAM)
	draw_rect(_cell.grow(-_cell.size.x*.045),Color("8c915b"),false,.8)
	_label("OLIO",.5,.14,.13,.78,Color("526348"),0.0,.075,1)
	_line([Vector2(.30,.76),Vector2(.47,.58),Vector2(.67,.42)],Color("65754b"),1.5)
	for i: int in range(5):
		var x := .34+float(i)*.066
		var y := .73-float(i)*.062
		_ellipse(_p(x-.06,y-.06),_cell.size*Vector2(.08,.027),Color("7e8b59"))
		_ellipse(_p(x+.07,y+.006),_cell.size*Vector2(.08,.027),Color("65774d"))
	_dot(.43,.68,.034,Color("4c5940"))
	_dot(.58,.56,.032,Color("4c5940"))
	_label("EXTRA VIRGIN",.5,.87,.04,.78,Color("526348"),0.0,.065,1)
