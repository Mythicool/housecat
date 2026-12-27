extends RefCounted
## Two inks on the paper already used by the stock tickets. The cat in a
## shoe faces the cat coming down from the cushion, on either staircase.

const Letters := preload("res://src/under/spire/letters.gd")
const OXBLOOD := Color(0.32, 0.085, 0.044)
const SPRUCE := Color(0.037, 0.18, 0.17)
const BUTTER := Color(0.98, 0.92, 0.72)
const OCHRE := Color(0.65, 0.34, 0.11)

var _k: Kit
var _paper: Material


func print_lid(k: Kit, paper: Material, at: Transform3D, size: Vector3, lid: float, index: int) -> void:
	_k = k
	_paper = paper
	var frame := k.frame
	var tint := k.tint
	var ink := SPRUCE if index == 0 or index == 3 else OXBLOOD
	var trim := BUTTER if index == 0 or index == 2 else OCHRE
	k.frame = frame * at * Kit.put(0, size.y, 0, 0 if index < 2 else 180, -90)
	# The second step slides under the first. Leave the print clear of the overlap.
	var small := index % 2 == 1
	if small: k.frame = k.frame * Kit.put(0, 0.10, 0)
	var corner := Vector2(size.x * 0.5 - 0.094, size.z * 0.5 - (0.20 if small else 0.09))
	k.tint = ink
	_border(corner, 0.018)
	k.tint = trim
	_border(corner - Vector2.ONE * 0.044, 0.009)
	for side: float in [-1.0, 1.0]:
		for row: float in [-1.0, 1.0]:
			_star(Vector2(side, row) * (corner - Vector2.ONE * 0.097), 0.037)
	k.tint = ink
	_sleeping_cat()
	k.tint = ink
	_word("CATNAP", 0.205 if small else 0.236, Vector2(0.484, 0.095), 0.134)
	_word("SHOES", 0.094, Vector2(0.484, -0.172), 0.13)
	k.tint = trim
	for side: float in [-1.0, 1.0]:
		_line(Vector2(0.484 + side * 0.295, -0.172), Vector2(0.484 + side * 0.52, -0.172), 0.014)
	# A stripe and a printer's ornament on the flaps seen from the floor.
	for side: float in [-1.0, 1.0]:
		k.frame = frame * at * Kit.put(0, size.y - lid * 0.5, side * size.z * 0.5, 0 if side > 0 else 180)
		_stripe(size.x, ink, trim)
		k.frame = frame * at * Kit.put(side * size.x * 0.5, size.y - lid * 0.5, 0, side * 90.0)
		_stripe(size.z, ink, BUTTER, 0.004)
	k.frame = frame
	k.tint = tint


func _border(p: Vector2, width: float) -> void:
	for s: float in [-1.0, 1.0]:
		_line(Vector2(-p.x + 0.09, s * p.y), Vector2(p.x - 0.09, s * p.y), width)
		_line(Vector2(s * p.x, -p.y + 0.09), Vector2(s * p.x, p.y - 0.09), width)
		for t: float in [-1.0, 1.0]:
			_line(Vector2(s * (p.x - 0.09), t * p.y), Vector2(s * p.x, t * (p.y - 0.09)), width)


func _stripe(width: float, ink: Color, trim: Color, z := 0.0) -> void:
	_k.frame.origin += _k.frame.basis.z * z
	_k.tint = ink
	for s: float in [-1.0, 1.0]:
		for t: float in [-1.0, 1.0]:
			_line(Vector2(0.15 * s, 0.024 * t), Vector2((width * 0.5 - 0.17) * s, 0.024 * t), 0.01)
		_star(Vector2(s * 0.104, 0), 0.024)
	_star(Vector2.ZERO, 0.075)
	_k.tint = trim
	_star(Vector2.ZERO, 0.032, 0.003)


## A woodcut in one colour. The sole, laces and face are left in cream.
func _sleeping_cat() -> void:
	_path([[-0.95, -0.095], [-1.06, 0.01], [-1.115, 0.13], [-1.10, 0.235],
		[-1.05, 0.29], [-0.984, 0.29], [-0.952, 0.256], [-0.954, 0.22]], 0.062)
	_fill([[-0.946, -0.012], [-0.969, 0.085], [-0.948, 0.156], [-0.96, 0.351],
		[-0.817, 0.275], [-0.696, 0.279], [-0.553, 0.366], [-0.563, 0.174],
		[-0.54, 0.087], [-0.566, -0.008], [-0.658, -0.077], [-0.844, -0.08]])
	_fill([[-1.035, 0.026], [-0.87, -0.02], [-0.687, -0.016], [-0.534, 0.036],
		[-0.41, -0.111], [-0.308, -0.157], [-0.176, -0.174], [-0.114, -0.213],
		[-0.098, -0.283], [-0.15, -0.327], [-0.316, -0.348], [-0.52, -0.34],
		[-0.716, -0.283], [-0.802, -0.287], [-0.802, -0.344], [-1.027, -0.344],
		[-1.027, -0.235], [-1.002, -0.167]])
	for s: float in [-1.0, 1.0]:
		for t: float in [-1.0, 1.0]:
			_line(Vector2(-0.756 + s * 0.146, 0.073), Vector2(-0.756 + s * 0.26, 0.073 + t * 0.032), 0.012)
	_star(Vector2(-0.351, 0.23), 0.058)
	_star(Vector2(-0.234, 0.126), 0.03)
	_k.tint = BUTTER
	for s: float in [-1.0, 1.0]:
		var x := -0.756 + s * 0.093
		_line(Vector2(x - 0.038, 0.145), Vector2(x, 0.123), 0.016, 0.003)
		_line(Vector2(x, 0.123), Vector2(x + 0.038, 0.145), 0.016, 0.003)
	_fill([[-0.786, 0.092], [-0.727, 0.092], [-0.756, 0.06]], 0.003)
	_path([[-1.002, -0.240], [-0.849, -0.231], [-0.716, -0.232], [-0.516, -0.29],
		[-0.32, -0.294], [-0.19, -0.275], [-0.129, -0.25]], 0.013, 0.003)
	_path([[-0.993, -0.014], [-0.861, -0.055], [-0.695, -0.05], [-0.577, -0.009]], 0.012, 0.003)
	for i in 4:
		var p := Vector2(-0.526 + i * 0.04, -0.031 - i * 0.039)
		_line(p, p + Vector2(-0.067, -0.048), 0.016, 0.003)


func _word(word: String, height: float, centre: Vector2, weight: float) -> void:
	for i in word.length():
		var offset := centre + Vector2((i - (word.length() - 1) * 0.5) * height * Letters.WIDE, 0)
		for stroke: Array in Letters._of(word[i]):
			var last := Vector2.ZERO
			for j in stroke.size():
				var p: Vector2 = offset + (stroke[j] - Vector2(1.5, 2.5)) * Vector2(1, -1) * height * 0.2
				if j > 0: _line(last, p, height * weight)
				last = p


func _star(p: Vector2, radius: float, z := 0.0015) -> void:
	_k.quad(Vector3(p.x, p.y + radius, z), Vector3(p.x + radius, p.y, z),
		Vector3(p.x, p.y - radius, z), Vector3(p.x - radius, p.y, z), _paper)


func _path(points: Array, width: float, z := 0.0015) -> void:
	for i in range(1, points.size()):
		_line(Vector2(points[i - 1][0], points[i - 1][1]), Vector2(points[i][0], points[i][1]), width, z)


func _line(a: Vector2, b: Vector2, width: float, z := 0.0015) -> void:
	var along := Vector3(b.x - a.x, b.y - a.y, 0).normalized() * width * 0.5
	var n := Vector3(-along.y, along.x, 0)
	var start := Vector3(a.x, a.y, z) - along * 0.72
	var end := Vector3(b.x, b.y, z) + along * 0.72
	_k.quad(start + n, end + n, end - n, start - n, _paper)


func _fill(points: Array, z := 0.0015) -> void:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var normals := PackedVector3Array()
	var tangents := PackedVector4Array()
	var x := _k.frame.basis.x
	for pt: Array in points:
		v.append(Vector3(pt[0], pt[1], z))
		uv.append(Vector2(pt[0], -pt[1]))
		normals.append(Vector3.BACK)
		tangents.append(Vector4(x.x, x.y, x.z, 1))
	var order := Geometry2D.triangulate_polygon(uv)
	var triangles := PackedVector3Array()
	for i in range(0, order.size(), 3):
		triangles.append(Vector3(order[i], order[i + 1], order[i + 2]))
	_k.raw(_paper, _k.frame, v, normals, tangents, uv, triangles)
