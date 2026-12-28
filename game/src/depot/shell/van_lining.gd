extends RefCounted
## Inside the van. On each wall local +z points into the hold. The raised
## pressings meet the roof bows, the cargo rails sit on the ends of the ply.

const Steel := preload("res://src/depot/steel.gd")
const IVORY := Color("e3e4de")
const EDGE := Color("aeb6b6")
const INK := Color("29383c")
const BACK := 24.645                          ## face of the cab partition
const MIDDLE := 23.01
const STEP := 0.096                          ## pitch of the cargo rail slots
const LAMP_Z := [22.07, 23.73]
const LAMP_TINT := [Color("e2edff"), Color("ffe9cc")]

var _paint := Steel.paint(Color.WHITE, 0.25)
var _bare := Steel.bare()
var _rubber := Steel.rubber()
var _wood := Steel.own("van_ply")
var _glass := Steel.screen(Color.WHITE, 3.8)


func draw(k: Kit) -> void:
	var saved := k.frame
	var tint := k.tint
	var centre := saved * Kit.put(-14.0, 0.0, MIDDLE)
	for side: float in [-1.0, 1.0]:
		k.frame = centre * Kit.put(side * 0.995, 0.0, 0.0, -90.0 * side)
		_wall(k)
		if side < 0.0: _strap(k)
	k.frame = centre
	_roof(k)
	k.frame = centre * Kit.put(0.0, 0.0, BACK - MIDDLE, 180.0)
	_bulkhead(k)
	k.frame = saved
	k.tint = tint


## A draw bead around the edge of a sheet, rolled back down to the field.
func _bead(k: Kit, x: float, y: float, w: float, h: float, r: float) -> void:
	var path := []
	for p: Vector2 in Kit.round_rect(w, h, r, 8):
		path.append(Vector3(x + p.x, y + p.y, 0.0))
	k.tint = IVORY
	k.trim([[0.031, -0.002], [0.018, 0.012], [0.012, 0.015], [-0.01, 0.015],
			[-0.017, 0.012], [-0.029, -0.002]], path, Vector3.BACK, _paint, true, 0.0)


func _rivet(k: Kit, x: float, y: float, z: float) -> void:
	k.tint = Color("cdd1cb")
	k.lathe([[0.010, -0.001], [0.009, 0.002], [0.0, 0.004]],
			Kit.put(x, y, z, 0.0, 90.0), _bare, 0.0, 8)


func _wall(k: Kit) -> void:
	for i in 4:
		var x := (i - 1.5) * 0.776
		_bead(k, x, 1.30, 0.601, 1.014, 0.105)
		# Two long shallow swages keep each bay from drumming on the road.
		for offset: float in [-0.113, 0.113]:
			k.tint = Color("d9dbd5")
			k.extrude(Kit.round_rect(0.085, 0.78, 0.042, 6), 0.018,
					Vector3(x + offset, 1.30, 0.003), _paint, 0.008)
	for i in 5:
		var x := (i - 2) * 0.776
		k.tint = EDGE
		k.box(Vector3(0.116, 1.288, 0.017), Vector3(x, 1.342, 0.006), _paint)
		k.tint = IVORY
		k.box(Vector3(0.081, 1.288, 0.046), Vector3(x, 1.342, 0.021), _paint, 0.017)
		for y: float in [0.787, 1.827]: _rivet(k, x, y, 0.044)
	k.tint = EDGE
	k.box(Vector3(3.196, 0.106, 0.054), Vector3(0, 1.935, 0.026), _paint, 0.011)
	# The narrow black line at a joint is the backing, visible between the boards.
	k.tint = Color.WHITE
	k.box(Vector3(3.193, 0.60, 0.026), Vector3(0, 0.333, 0.012), _rubber)
	for sign_x: float in [-1.0, 1.0]:
		k.tint = Color("e8dfd4") if sign_x < 0.0 else Color.WHITE
		k.box(Vector3(1.587, 0.541, 0.017), Vector3(0.797 * sign_x, 0.337, 0.033), _wood, 0.002)
		for x: float in [0.042, 0.776, 1.547]:
			for y: float in [0.12, 0.535]: _rivet(k, x * sign_x, y, 0.0415)
		_anchor(k, 1.222 * sign_x)
	k.tint = Color("626a69")
	k.box(Vector3(3.195, 0.061, 0.050), Vector3(0, 0.061, 0.024), _paint, 0.005)
	_rail(k)


## A folded D-ring on the bottom of the wall. Its hinge and both bolts
## are at the height of the cat's eyes on the way into the hold.
func _anchor(k: Kit, x: float) -> void:
	k.tint = INK
	k.box(Vector3(0.147, 0.058, 0.010), Vector3(x, 0.261, 0.046), _paint, 0.004)
	for dx: float in [-0.058, 0.058]: _rivet(k, x + dx, 0.261, 0.051)
	k.tint = EDGE
	k.box(Vector3(0.046, 0.034, 0.024), Vector3(x, 0.261, 0.061), _paint, 0.009)
	k.tint = Color.WHITE
	var ring := [Vector3(-0.018, 0, 0), Vector3(-0.034, 0, 0), Vector3(-0.041, -0.005, 0)]
	for i in 11:
		var p := Vector2.from_angle(PI + i * PI / 10.0) * 0.043
		ring.append(Vector3(p.x, p.y - 0.026, 0.0))
	ring.append_array([Vector3(0.041, -0.005, 0), Vector3(0.034, 0, 0), Vector3(0.018, 0, 0)])
	k.tube(ring, 0.007, Kit.put(x, 0.261, 0.061, 0.0, 7.0), _bare, false, 0, 8)


func _rail(k: Kit) -> void:
	k.tint = EDGE
	k.box(Vector3(3.192, 0.134, 0.046), Vector3(0, 0.638, 0.022), _paint, 0.006)
	k.tint = Color.WHITE
	k.box(Vector3(3.188, 0.090, 0.014), Vector3(0, 0.638, 0.051), _bare, 0.006)
	# The return of each stamped slot catches light along the lower edge.
	for i in 33:
		var x := (i - 16) * STEP
		k.quad(Vector3(x - 0.011, 0.671, 0.059), Vector3(x + 0.011, 0.671, 0.059),
				Vector3(x + 0.011, 0.605, 0.059), Vector3(x - 0.011, 0.605, 0.059), _rubber)
		k.quad(Vector3(x - 0.011, 0.608, 0.0595), Vector3(x + 0.011, 0.608, 0.0595),
				Vector3(x + 0.011, 0.605, 0.060), Vector3(x - 0.011, 0.605, 0.060), _paint)
	for i in 5:
		var x := (i - 2) * 0.776
		for y: float in [0.582, 0.694]: _rivet(k, x, y, 0.045)


## A single ratchet belt hung by its spring clip. The doubled tail turns
## behind the buckle, well inside the 75 mm between skin and collision.
func _strap(k: Kit) -> void:
	var wall := k.frame
	k.frame = wall * Kit.put(5.0 * STEP, 0.638, 0.0, 0.0, 0.0, -6.0)
	k.tint = INK
	k.box(Vector3(0.038, 0.075, 0.011), Vector3(0, 0, 0.063), _paint)
	k.tint = Color("a54f1d")
	k.box(Vector3(0.049, 0.315, 0.006), Kit.put(0.026, -0.208, 0.052, 0, 0, 9), _paint)
	k.tint = Color("e88222")
	k.box(Vector3(0.050, 0.395, 0.006), Vector3(0, -0.238, 0.063), _paint)
	for x: float in [-0.016, 0.016]:
		k.tint = Color("813615")
		k.box(Vector3(0.003, 0.390, 0.001), Vector3(x, -0.238, 0.0665), _paint, 0.0)
	for y: float in [-0.054, -0.077, -0.42]:
		k.tint = Color("ffb656")
		k.box(Vector3(0.048, 0.006, 0.002), Vector3(0, y, 0.067), _paint, 0.0)
	k.tint = Color.WHITE
	for x: float in [-0.030, 0.030]:
		k.box(Vector3(0.008, 0.079, 0.016), Vector3(x, -0.144, 0.066), _bare)
	for y: float in [-0.042, -0.11, -0.176]:
		k.box(Vector3(0.071, 0.011, 0.009), Vector3(0, y, 0.069), _bare)
	k.tint = INK
	k.box(Vector3(0.054, 0.041, 0.007), Vector3(0, -0.138, 0.071), _paint)
	k.frame = wall


func _roof(k: Kit) -> void:
	for i in 5:
		var z := (i - 2) * 0.776
		k.tint = EDGE
		k.box(Vector3(1.91, 0.008, 0.134), Vector3(0, 1.987, z), _paint)
		k.tint = IVORY
		k.box(Vector3(1.91, 0.034, 0.079), Vector3(0, 1.968, z), _paint, 0.012)
	for x: float in [-0.55, -0.38, 0.38, 0.55]:
		k.tint = IVORY
		k.box(Vector3(0.058, 0.016, 3.19), Vector3(x, 1.984, 0), _paint, 0.007)
	# The actual lights live in Yard, just below these two diffusers.
	for i in LAMP_Z.size():
		var saved := k.frame
		k.frame = saved * Kit.put(0, 0, LAMP_Z[i] - MIDDLE)
		k.tint = INK
		k.slab(Vector3(0.57, 0.034, 0.145), 0.035, Vector3(0, 1.975, 0), _paint, 0.006)
		k.tint = EDGE
		k.slab(Vector3(0.55, 0.018, 0.13), 0.03, Vector3(0, 1.953, 0), _paint, 0.005)
		k.tint = LAMP_TINT[i].srgb_to_linear()
		k.slab(Vector3(0.47, 0.012, 0.091), 0.024, Vector3(0, 1.944, 0), _glass)
		k.tint = Color.WHITE
		for x: float in [-0.255, 0.255]:
			k.lathe([[0.008, 0], [0.007, 0.002], [0, 0.003]], Kit.put(x, 1.944, 0, 0, 180), _bare, 0, 8)
		k.frame = saved


func _bulkhead(k: Kit) -> void:
	# Folded corner caps close the 45 mm reveals at either side of the cab.
	k.tint = EDGE
	k.box(Vector3(2.0, 0.102, 0.066), Vector3(0, 1.946, 0.004), _paint, 0.009)
	for side: float in [-1.0, 1.0]:
		k.tint = EDGE
		k.box(Vector3(0.107, 1.934, 0.075), Vector3(0.953 * side, 1.0, 0.006), _paint, 0.009)
		_bead(k, side * 0.736, 1.245, 0.167, 1.118, 0.078)
	k.tint = Color("eee8df")
	k.box(Vector3(1.818, 0.515, 0.017), Vector3(0, 0.324, 0.008), _wood)
	k.tint = INK
	k.box(Vector3(1.81, 0.063, 0.030), Vector3(0, 0.062, 0.013), _paint)
	k.tint = Color.WHITE
	k.box(Vector3(1.81, 0.047, 0.022), Vector3(0, 0.579, 0.01), _bare)
	for x: float in [-0.85, -0.40, 0.40, 0.85]:
		for y: float in [0.127, 0.514]: _rivet(k, x, y, 0.0165)
	_window(k)
	_display(k)


func _window(k: Kit) -> void:
	_bead(k, 0.0, 1.484, 1.088, 0.50, 0.098)
	k.tint = Color.WHITE
	k.extrude(Kit.round_rect(1.0, 0.413, 0.073), 0.025, Vector3(0, 1.484, 0.011), _rubber, 0.006)
	k.tint = Color("294553")
	k.extrude(Kit.round_rect(0.948, 0.361, 0.052), 0.006, Vector3(0, 1.484, 0.025), _bare)
	k.tint = Color("444e52")
	for i in 11:
		k.box(Vector3(0.014, 0.407, 0.018), Vector3((i - 5) * 0.084, 1.484, 0.037), _paint, 0.005)
	for y: float in [1.281, 1.687]:
		k.box(Vector3(0.913, 0.024, 0.027), Vector3(0, y, 0.035), _paint)


func _display(k: Kit) -> void:
	# WayOut's 1.04 x .33 m text quad sits 4 mm clear of the backing.
	k.tint = INK
	k.extrude(Kit.round_rect(1.21, 0.458, 0.047), 0.038, Vector3(0, 0.87, 0.024), _paint, 0.009)
	var rim := []
	for p: Vector2 in Kit.round_rect(1.064, 0.354, 0.015, 3):
		rim.append(Vector3(p.x, p.y + 0.87, 0.042))
	k.tint = Color("889795")
	k.trim([[0.011, 0.0], [0.008, 0.011], [-0.006, 0.011], [-0.011, 0.0]],
			rim, Vector3.BACK, _bare, true, 0.0)
	for x: float in [-0.567, 0.567]:
		for y: float in [0.69, 1.05]: _rivet(k, x, y, 0.043)
