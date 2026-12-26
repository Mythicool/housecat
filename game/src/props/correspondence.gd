extends RefCounted
## Personal items shared by the hall, kitchen, study and bedroom.
## Printed faces use a whole UV square with the upper edge at -Z.

const P := preload("res://src/house/furniture/kitchen_parts.gd")
const POST := preload("res://shaders/house/post.gdshader")
const INK := Color(0.036, 0.040, 0.055)
const STEEL := Color(0.86, 0.89, 0.92)


static func _print_material(k: Kit, product: int) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = POST
	m.set_shader_parameter(&"product", product)
	k.tint = Color.WHITE
	return m


static func _pad(k: Kit, w: float, h: float, radius: float, depth: float, at: Transform3D, mat: Material, bevel := 0.0, steps := 2) -> void:
	k.extrude(Kit.round_rect(w, h, radius, steps), depth, at, mat, bevel)


static func _spot(k: Kit, at: Transform3D, r: float, colour: Color, sides := 12) -> void:
	k.lathe([[r, 0], [0, 0]], at, P.m(k, &"gloss", colour), 0.0, sides)


# Single-sided inlays keep the tiny ports round without hidden extrusions.
static func _inlay(k: Kit, w: float, h: float, r: float, at: Transform3D, mat: Material, steps := 5) -> void:
	var axis := (k.frame.basis * at.basis.x).normalized()
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var t := PackedVector4Array()
	var uv := PackedVector2Array()
	var tri := PackedVector3Array()
	for p: Vector2 in Kit.round_rect(w, h, r, steps):
		v.append(Vector3(p.x, 0, p.y))
		n.append(Vector3.UP)
		t.append(Vector4(axis.x, axis.y, axis.z, 1))
		uv.append(Vector2(0.5 + p.x / w, 0.5 + p.y / h))
		if v.size() > 2: tri.append(Vector3(0, v.size() - 2, v.size() - 1))
	k.raw(mat, k.frame * at, v, n, t, uv, tri)


static func phone(k: Kit, o: Dictionary) -> void:
	var id := int(o.get("post_id", 0))
	var rim: Color = [Color(0.49, 0.55, 0.61), Color(0.48, 0.63, 0.57), Color(0.87, 0.68, 0.55)][id]
	# The back glass and camera sit inside the raised metal lip, so the handset lies flat.
	_pad(k, 0.0732, 0.1518, 0.0098, 0.00658, Kit.put(0, 0.00339, 0, 0, -90), P.m(k, &"brushed_metal", rim), 0.00056, 6)
	_pad(k, 0.0717, 0.1503, 0.00905, 0.00014, Kit.put(0, 0.00014, 0, 0, -90), P.m(k, &"gloss", rim.darkened(0.58)), 0.0, 5)
	var lens := Kit.put(-0.0245, 0, -0.063, 0, 180)
	k.lathe([[0.00645, -0.0001], [0.00626, 0], [0.00557, 0], [0.00542, -0.0001]], lens, P.m(k, &"brushed_metal", STEEL), 0.0, 32)
	_spot(k, lens * Kit.put(0, -0.00005, 0), 0.00554, INK, 32)
	_spot(k, lens * Kit.put(0, -0.00003, 0), 0.0034, Color(0.12, 0.21, 0.27), 24)
	_spot(k, lens * Kit.put(0, -0.00001, 0), 0.0021, INK, 20)
	_spot(k, Kit.put(-0.0128, 0.00005, -0.063, 0, 180), 0.0025, INK, 24)
	_spot(k, Kit.put(-0.0128, 0.00003, -0.063, 0, 180), 0.0022, Color(0.95, 0.90, 0.76), 24)
	_spot(k, Kit.put(-0.0128, 0.00001, -0.063, 0, 180), 0.00134, Color(0.99, 0.84, 0.55), 20)
	# Antenna breaks, two volume keys and a longer lock button.
	for s: float in [-1.0, 1.0]:
		for end: float in [-1.0, 1.0]:
			k.box(Vector3(0.00014, 0.00549, 0.00092), Vector3(s * 0.03657, 0.00339, end * 0.054), P.m(k, &"gloss", rim.darkened(0.56)), 0.0)
		for z: float in ([-0.035, -0.019] if s < 0 else [-0.022]):
			var length := 0.012 if s < 0 else 0.017
			_inlay(k, length + 0.00065, 0.00315, 0.0015, Kit.put(0.03665 * s, 0.00365, z, 90 * s, 90), P.m(k, &"gloss", INK))
			_pad(k, length, 0.0026, 0.00126, 0.00045, Kit.put(0.036775 * s, 0.00365, z, 90), P.m(k, &"brushed_metal", rim.lightened(0.24)), 0.00013, 4)
		for i in 5:
			_spot(k, Kit.put(s * (0.0105 + i * 0.00305), 0.00335, 0.07594, 0, 90), 0.00089, INK, 14)
	_inlay(k, 0.0108, 0.0036, 0.00176, Kit.put(0, 0.00335, 0.07593, 0, 90), P.m(k, &"brushed_metal", STEEL))
	_inlay(k, 0.0101, 0.00295, 0.00144, Kit.put(0, 0.00335, 0.07596, 0, 90), P.m(k, &"gloss", INK))
	k.box(Vector3(0.007, 0.00053, 0.00006), Vector3(0, 0.00335, 0.07597), P.m(k, &"brushed_metal", rim), 0.0)
	# Flush glass and a rounded display with normalized UVs, independent of Kit grain.
	_pad(k, 0.0724, 0.151, 0.0094, 0.00116, Kit.put(0, 0.0071, 0, 0, -90), P.m(k, &"gloss", INK), 0.00036, 6)
	_inlay(k, 0.068, 0.143, 0.0075, Kit.put(0, 0.00772, 0), _print_material(k, id), 6)
	_pad(k, 0.019, 0.00345, 0.0017, 0.00026, Kit.put(0, 0.00775, -0.06895, 0, -90), P.m(k, &"gloss", INK), 0.0, 3)
	_inlay(k, 0.0101, 0.0011, 0.00055, Kit.put(-0.00167, 0.00795, -0.06895), P.m(k, &"brushed_metal", rim))
	_spot(k, Kit.put(0.00642, 0.00798, -0.06895), 0.00109, Color(0.18, 0.23, 0.29), 16)
	_spot(k, Kit.put(0.00642, 0.008, -0.06895), 0.00071, INK, 16)
	k.tint = Color.WHITE


static func letter(k: Kit, o: Dictionary) -> void:
	var id := int(o.get("post_id", 11))
	var stock: Color = [
		Color(0.90, 0.91, 0.90), Color(0.94, 0.88, 0.76), Color(0.69, 0.29, 0.24),
		Color(0.86, 0.89, 0.91), Color(0.77, 0.82, 0.70), Color(0.95, 0.91, 0.81),
		Color(0.91, 0.83, 0.68), Color(0.96, 0.91, 0.82), Color(0.87, 0.89, 0.85),
		Color(0.93, 0.87, 0.75)
	][id - 3]
	# All pieces are fitted from the same 220 x 110 x 1.45 mm reference envelope.
	# Roll only the outer edges down. The full height is retained under the next letter.
	var hand := 1.0 if id % 2 == 0 else -1.0
	var leaf := func(u: float, v: float) -> Vector3:
		var x := 2.0 * u - 1.0
		var z := 2.0 * v - 1.0
		var curl := pow(absf(x), 8) * (0.000062 + hand * z * 0.000028) + pow(absf(z), 8) * 0.000055
		return Vector3(0.110 * x, 0.00145 - curl, 0.055 * z)
	var face: PackedVector3Array = k._grid(10, 6, leaf, k.frame, _print_material(k, id), Vector2.ZERO, Vector2.ONE, false)[0]
	var edge := P.m(k, &"paper", stock)
	var border := []
	for i in 10: border.append(i)
	for i in 6: border.append(10 + i * 11)
	for i in 10: border.append(76 - i)
	for i in 6: border.append(66 - 11 * i)
	for i in border.size():
		var a := face[border[i - 1]]
		var b := face[border[i]]
		k.quad(b, a, Vector3(a.x, 0.00114, a.z), Vector3(b.x, 0.00114, b.z), edge)
	k.quad(Vector3(-0.110, 0.00114, 0.055), Vector3(0.110, 0.00114, 0.055), Vector3(0.110, 0.00114, -0.055), Vector3(-0.110, 0.00114, -0.055), edge)
	if id == 9:
		# The illustrated card has two leaves and a scored spine along its left edge.
		k.box(Vector3(0.21965, 0.00044, 0.10984), Vector3(0.00015, 0.00022, 0.0), edge, 0.0)
		k.box(Vector3(0.2187, 0.00081, 0.1091), Vector3(-0.00028, 0.00078, 0), P.m(k, &"paper", stock.darkened(0.39)), 0.0)
		k.box(Vector3(0.0014, 0.00104, 0.10994), Vector3(-0.1093, 0.00063, 0), P.m(k, &"paper", stock), 0.00012)
	else:
		k.box(Vector3(0.21972, 0.00099, 0.10964), Vector3(0, 0.000702, 0), P.m(k, &"paper", stock.darkened(0.18)), 0.0)
		# Folded side gussets, lower pocket and overlapping gum flap. The last fold
		# lands on one edge only, leaving room for the ink on the letter underneath.
		for s: float in [-1.0, 1.0]:
			k.extrude([[0.10977, -0.0547], [0.10977, 0.0547], [0.008, 0.006], [0.008, -0.012]], 0.00017, Kit.put(0, 0.000226, 0, 90.0 - s * 90.0, 90), P.m(k, &"paper", stock.darkened(0.085)), 0.0)
		k.extrude([[-0.1096, 0.05483], [-0.1096, 0.0528], [-0.017, -0.009], [0.017, -0.009], [0.1096, 0.0528], [0.1096, 0.05483]], 0.00019, Kit.put(0, 0.000189, 0, 0, 90), P.m(k, &"paper", stock), 0.0)
		var tip := 0.004 * hand
		k.extrude([[-0.10973, -0.05487], [-0.10973, -0.0526], [tip - 0.007, 0.010], [tip - 0.004, 0.0111], [tip + 0.004, 0.0111], [tip + 0.007, 0.010], [0.10973, -0.0526], [0.10973, -0.05487]], 0.00026, Kit.put(0, 0.000177884, 0, 0, 89.95), P.m(k, &"paper", stock.lightened(0.18)), 0.0)
	k.tint = Color.WHITE


static func pen(k: Kit, o: Dictionary) -> void:
	var wanted: Vector3 = o.get("size", Vector3.ZERO)
	var pocket := wanted.x > wanted.z
	var saved := k.frame
	# The desk pen keeps the measured limits and centre of the original rolled shaft.
	# The shorter travel pen runs across the hall card, with its own circular section.
	var radius := 0.003897114
	var across := (0.004 if pocket else 0.0045) / radius
	var lift := (0.004 if pocket else radius) / radius
	var length := 0.100 / 0.14201 if pocket else 1.0
	var at := Kit.put(-0.000345 * length, 0.004, 0, 90, 90) if pocket else Kit.put(0, 0.005, 0, 0, 90)
	k.frame = saved * at.scaled_local(Vector3(across, length, lift))
	var lacquer := Color(0.36, 0.065, 0.083) if pocket else Color(0.070, 0.156, 0.338)
	var nickel := Color(0.99, 0.80, 0.52) if pocket else STEEL
	# Ball, stepped nose and turned finger rest.
	k.lathe([[0, -0.07066], [0.00026, -0.07055], [0.00038, -0.07027], [0.00042, -0.06898], [0.00088, -0.06864], [0.0012, -0.06704], [0.00324, -0.06083], [0.00338, -0.06065], [0.00338, -0.0591], [0.00315, -0.05892]], Kit.HERE, P.m(k, &"brushed_metal", nickel), 0.0, 16)
	k.lathe([[0.00315, -0.05892], [0.00315, -0.0575], [0.00305, -0.052], [0.00322, -0.045], [0.00368, -0.0382]], Kit.HERE, P.m(k, &"gloss", lacquer.darkened(0.37)), 0.0, 16)
	for i in 4:
		var y := -0.056 + i * 0.0024
		k.lathe([[0.00298, y], [0.0032, y + 0.00009], [0.0032, y + 0.00054], [0.00298, y + 0.00063]], Kit.HERE, P.m(k, &"gloss", INK), 0.0, 16)
	k.lathe([[0.00368, -0.0382], [radius, -0.038], [radius, -0.0364], [0.00378, -0.0363]], Kit.HERE, P.m(k, &"brushed_metal", nickel), 0.0, 16)
	k.lathe([[0.00378, -0.0363], [0.00386, -0.031], [0.00386, 0.0237], [0.00358, 0.0241], [0.00358, 0.0246]], Kit.HERE, P.m(k, &"gloss", lacquer), 0.0, 16)
	# Posted cap, double bands and the folded spring clip. Its heel actually meets the cap.
	k.lathe([[0.00358, 0.0246], [radius, 0.0248], [radius, 0.0275], [0.00372, 0.02772]], Kit.HERE, P.m(k, &"brushed_metal", nickel), 0.0, 16)
	k.lathe([[0.00372, 0.02772], [0.00372, 0.0292], [0.00327, 0.0313], [0.00318, 0.064], [0.00321, 0.0668]], Kit.HERE, P.m(k, &"gloss", lacquer), 0.0, 16)
	k.lathe([[0.00363, 0.0285], [0.00377, 0.02858], [0.00377, 0.0292], [0.00362, 0.02933]], Kit.HERE, P.m(k, &"brushed_metal", nickel), 0.0, 16)
	k.extrude([[0.00316, 0.034], [0.00338, 0.034], [0.00378, 0.03525], [0.00388, 0.037], [0.00379, 0.043], [0.00373, 0.064], [0.00365, 0.0664], [0.00336, 0.06715], [0.00296, 0.06715], [0.00296, 0.0644], [0.00338, 0.06385], [0.00345, 0.043], [0.00346, 0.0375], [0.00312, 0.036]], 0.00184, Kit.put(0, 0, 0, 128 if pocket else 34), P.m(k, &"brushed_metal", nickel), 0.000085)
	k.lathe([[0.00321, 0.0668], [0.00348, 0.06704], [0.00348, 0.06868], [0.00317, 0.06889]], Kit.HERE, P.m(k, &"brushed_metal", nickel), 0.0, 16)
	k.lathe([[0.00317, 0.06889], [0.0032, 0.06942], [0.00284, 0.07053], [0.00186, 0.07115], [0, 0.07135]], Kit.HERE, P.m(k, &"gloss", lacquer), 0.0, 16)
	k.frame = saved
	k.tint = Color.WHITE
