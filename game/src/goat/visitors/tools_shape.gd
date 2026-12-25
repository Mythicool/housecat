extends RefCounted
## Looks of the plumber's things (kinds of PropKinds): a red pipe wrench, and a red tin box in which it lives.

static func build(k: Kit, kind: StringName, _o: Dictionary) -> bool:
	match kind:
		&"pipe_wrench": _wrench(k)
		&"toolbox": _box(k)
		_: return false
	return true


## 32 cm long, it lies flat, the jaws at -z.
static func _wrench(k: Kit) -> void:
	var red := Mats.plain(Color(0.50, 0.030, 0.022), 0.38)
	var steel := Mats.of("brushed_metal", Color(0.62, 0.62, 0.64))
	var dark := Mats.of("black_metal")
	# the handle: an I in section, wider at the end, with a hole to hang it up
	k.extrude([Vector2(-0.0125, 0.165), Vector2(0.0125, 0.165), Vector2(0.0150, 0.150), Vector2(0.0105, 0.060), Vector2(0.0115, -0.040), Vector2(0.0190, -0.078), Vector2(-0.0150, -0.078), Vector2(-0.0115, -0.040), Vector2(-0.0105, 0.060), Vector2(-0.0150, 0.150)],
		0.013, Transform3D(Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN), Vector3(0, 0.0095, 0)), red, 0.002)
	for s: float in [-1.0, 1.0]: k.slab(Vector3(0.0045, 0.019, 0.200), 0.002, Vector3(s * 0.0100, 0.0095, 0.045), red, 0.0015)
	k.cylinder(0.0062, 0.0142, Vector3(0.0, 0.0095, 0.149), dark, 0.0004)
	# the fixed jaw with its teeth
	k.box(Vector3(0.026, 0.016, 0.022), Vector3(-0.001, 0.0095, -0.086), steel, 0.002)
	for i in 7: k.box(Vector3(0.0016, 0.0165, 0.0032), Vector3(-0.0105 + i * 0.0034, 0.0095, -0.0980), dark, 0.0)
	# the hook jaw that slides in the head, and its nut
	k.box(Vector3(0.0125, 0.0125, 0.105), Vector3(0.0150, 0.0095, -0.093), steel, 0.0015)
	k.box(Vector3(0.034, 0.0150, 0.0165), Vector3(0.0030, 0.0095, -0.1385), steel, 0.003)
	for i in 7: k.box(Vector3(0.0016, 0.0155, 0.0032), Vector3(-0.0100 + i * 0.0034, 0.0095, -0.1295), dark, 0.0)
	k.box(Vector3(0.040, 0.0185, 0.030), Vector3(0.0050, 0.0095, -0.052), red, 0.004)
	k.lathe([[0.0, -0.0075], [0.0128, -0.0075], [0.0136, -0.0055], [0.0136, 0.0055], [0.0128, 0.0075], [0.0, 0.0075]], Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0155, 0.0110, -0.0715)), steel, 0.0005, 20)


## 42 x 20 x 20 cm, the lid stands open: he knows where everything is. He knew.
static func _box(k: Kit) -> void:
	var red := Mats.plain(Color(0.46, 0.028, 0.020), 0.34)
	var worn := Mats.plain(Color(0.30, 0.025, 0.018), 0.55)
	var steel := Mats.of("brushed_metal", Color(0.66, 0.66, 0.68))
	var dark := Mats.of("black_metal")
	var w := 0.42
	var h := 0.150
	var d := 0.205
	k.box(Vector3(w, 0.004, d), Vector3(0, 0.002, 0), worn, 0.0)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(w, h, 0.004), Vector3(0, h * 0.5, s * (d * 0.5 - 0.002)), red, 0.0015)
		k.box(Vector3(0.004, h, d - 0.006), Vector3(s * (w * 0.5 - 0.002), h * 0.5, 0), red, 0.0015)
		k.box(Vector3(w - 0.02, 0.010, 0.0025), Vector3(0, h * 0.55, s * (d * 0.5 + 0.0008)), worn, 0.001)
		k.box(Vector3(0.030, 0.034, 0.006), Vector3(s * 0.12, h - 0.012, -d * 0.5 - 0.003), steel, 0.001)
		# feet and the two arms that carry the handle
		k.rod(Vector3(s * (w * 0.5 - 0.030), h - 0.02, 0.0), Vector3(s * (w * 0.5 - 0.060), h + 0.052, 0.0), 0.0045, steel, 0)
	k.rod(Vector3(-(w * 0.5 - 0.060), h + 0.052, 0.0), Vector3(w * 0.5 - 0.060, h + 0.052, 0.0), 0.0085, dark, 2)
	# the lid in two halves, folded out to both sides
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(w - 0.004, 0.0035, d * 0.5), Transform3D(Basis(Vector3.RIGHT, s * 1.95), Vector3(0, h + 0.030, s * (d * 0.5 + 0.030))), red, 0.001)
	# a tray with what a plumber needs: sockets, tape, two screwdrivers, a pencil
	k.box(Vector3(w - 0.016, 0.003, d - 0.016), Vector3(0, h - 0.045, 0), dark, 0.0)
	for i in 6: k.cylinder(0.0085 + 0.0014 * (i % 3), 0.026, Vector3(-0.165 + i * 0.029, h - 0.030, 0.062), steel, 0.001)
	k.lathe([[0.012, 0.0], [0.028, 0.0], [0.029, 0.002], [0.029, 0.017], [0.028, 0.019], [0.012, 0.019], [0.0115, 0.017], [0.0115, 0.002]], Vector3(0.130, h - 0.043, 0.045), Mats.plain(Color(0.86, 0.86, 0.84), 0.6), 0.001, 24)
	for i in 2:
		var z := -0.028 - 0.034 * i
		var c := [Color(0.85, 0.55, 0.03), Color(0.02, 0.10, 0.35)][i] as Color
		k.rod(Vector3(-0.150, h - 0.030, z), Vector3(-0.050, h - 0.030, z), [0.0125, 0.0105], Mats.plain(c, 0.35), 2)
		k.rod(Vector3(-0.050, h - 0.030, z), Vector3(0.085, h - 0.032, z), 0.0032, steel, 0)
	k.rod(Vector3(0.02, h - 0.034, 0.020), Vector3(0.175, h - 0.034, -0.030), 0.0036, Mats.plain(Color(0.75, 0.12, 0.05), 0.5), 0)
