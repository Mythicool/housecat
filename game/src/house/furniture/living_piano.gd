class_name LivingPiano
extends Node3D
## Walnut upright; the origin is the floor at the middle of its back, facing -z.
## var piano := LivingPiano.make(room, Kit.put(2, 0, 1, 90))
## piano.press(39, 1.0); piano.lid.close()
## LivingPiano.stool(room, Kit.put(2.9, 0, 1, 90))

const PITCH := 0.0235
const HALF_KEYS := 52.0 * PITCH * 0.5
const TINT := Color(0.80, 0.66, 0.60)

var lid: Leaf
var bed: StaticBody3D
var _white: MultiMeshInstance3D
var _black: MultiMeshInstance3D
var _rests: Array[Transform3D] = []
var _slots: Array[int] = []


static func make(root: Node3D, at: Transform3D) -> LivingPiano:
	var piano := LivingPiano.new()
	piano.name = "LivingPiano"
	piano.transform = at
	root.add_child(piano)
	piano._build()
	return piano


func is_black(key: int) -> bool:
	return key >= 0 and key < 88 and (key + 9) % 12 in [1, 3, 6, 8, 10]


func press(key: int, down: float) -> void:
	if key < 0 or key >= _rests.size(): return
	var black := is_black(key)
	var reach := 0.114 if black else 0.180
	var angle := -asin(0.009 / reach) * clampf(down, 0.0, 1.0)
	var pose := _rests[key] * Transform3D(Basis(Vector3.RIGHT, angle), Vector3.ZERO)
	var keys := _black if black else _white
	keys.multimesh.set_instance_transform(_slots[key], pose)


func key_at(world_point: Vector3) -> int:
	var p := to_local(world_point)
	var dx := maxf(absf(p.x) - HALF_KEYS, 0.0)
	var dz := maxf(maxf(-0.575 - p.z, p.z + 0.420), 0.0)
	if Vector2(dx, dz).length() > 0.03: return -1
	# Ebony wins only over its actual footprint in the rear 95 mm.
	if p.z >= -0.515 and p.z <= -0.420:
		for key in 88:
			if is_black(key) and absf(p.x - _rests[key].origin.x) <= 0.00675: return key
	var slot := clampi(int(floor((p.x + HALF_KEYS) / PITCH)), 0, 51)
	for key in 88:
		if not is_black(key) and _slots[key] == slot: return key
	return -1


func _build() -> void:
	var k := LivingKit.start("WalnutCase")
	k.frame = Transform3D.IDENTITY
	var wood := Mats.of("walnut", TINT)
	var brass := Mats.plain(Color(0.63, 0.46, 0.22), 0.38, 0.85)
	var dark := Mats.plain(Color(0.027, 0.018, 0.014), 0.85)
	var felt := Mats.plain(Color(0.20, 0.024, 0.031), 0.95)
	var gi := Mats.color("walnut", TINT)
	for side: float in [-1.0, 1.0]:
		k.box(Vector3(0.032, 1.185, 0.323), Vector3(side * 0.714, 0.5925, -0.1735), wood)
		# The outline is in z/y; extrusion runs across the arm.
		var arm := [[-0.335, 0.585], [-0.595, 0.585], [-0.595, 0.710], [-0.592, 0.727],
			[-0.581, 0.739], [-0.562, 0.744], [-0.546, 0.751], [-0.535, 0.763], [-0.516, 0.775], [-0.335, 0.775]]
		k.extrude(arm, 0.032, Kit.put(side * 0.714, 0, 0, -90), wood, 0.003)
		k.box(Vector3(0.085, 0.085, 0.163), Vector3(side * 0.6535, 0.6925, -0.5015), wood, 0.006)
		k.slab(Vector3(0.075, 0.065, 0.30), 0.018, Vector3(side * 0.655, 0.0475, -0.43), wood)
		_taper(k, Vector3(side * 0.655, 0.08, -0.545), 0.52, 0.040, 0.058, wood)
		k.cylinder(0.015, 0.030, Kit.put(side * 0.655, 0.015, -0.548, 0, 0, 90), brass, 0.001)
		Kit.solid(self, Vector3(0.058, 0.60, 0.058), Kit.put(side * 0.655, 0.30, -0.545), &"wood", gi)
	k.box(Vector3(1.396, 1.185, 0.018), Vector3(0, 0.5925, -0.015), dark)
	k.box(Vector3(1.396, 0.026, 0.277), Vector3(0, 0.013, -0.1625), wood)
	k.box(Vector3(1.396, 0.11, 0.028), Vector3(0, 0.055, -0.286), wood)
	k.slab(Vector3(1.52, 0.026, 0.375), 0.01, Vector3(0, 1.202, -0.185), wood)
	k.box(Vector3(1.46, 0.012, 0.020), Vector3(0, 1.183, -0.351), wood)
	k.box(Vector3(1.396, 0.460, 0.018), Vector3(0, 0.345, -0.276), wood)
	_frame(k, Vector2(1.256, 0.320), Kit.put(0, 0.345, -0.286), wood)
	var panel := Kit.put(0, 0.985, -0.303, 0, 5)
	k.box(Vector3(1.396, 0.370, 0.024), panel, wood)
	for side: float in [-1.0, 1.0]:
		_frame(k, Vector2(0.578, 0.260), panel * Kit.put(side * 0.344, 0, -0.013), wood)
	k.box(Vector3(0.014, 0.330, 0.008), panel * Kit.put(0, 0, -0.016), wood, 0.001)
	# Above the open fallboard; the specified 0.865 m height cuts through its sweep.
	k.box(Vector3(0.80, 0.016, 0.045), Vector3(0, 0.990, -0.336), wood)
	k.box(Vector3(0.80, 0.006, 0.006), Vector3(0, 1.001, -0.3555), wood, 0.001)
	k.box(Vector3(0.022, 0.013, 0.003), panel * Kit.put(0, -0.08, -0.022), brass, 0.002)
	k.box(Vector3(0.002, 0.006, 0.001), panel * Kit.put(0, -0.08, -0.024), dark, 0.0003)
	k.box(Vector3(1.396, 0.050, 0.270), Vector3(0, 0.625, -0.465), wood)
	k.box(Vector3(1.36, 0.055, 0.018), Vector3(0, 0.6725, -0.592), wood)
	# Dark action cavity and felt behind the visible ivory.
	k.box(Vector3(1.222, 0.040, 0.073), Vector3(0, 0.714, -0.3785), dark)
	k.box(Vector3(1.222, 0.006, 0.006), Vector3(0, 0.720, -0.417), felt, 0.0005)
	for x: float in [-0.085, 0.0, 0.085]:
		var pedal := [[-0.294, 0.0805], [-0.345, 0.076], [-0.401, 0.061], [-0.411, 0.059],
			[-0.415, 0.054], [-0.410, 0.0495], [-0.399, 0.050], [-0.343, 0.065], [-0.294, 0.0695]]
		k.extrude(pedal, 0.024, Kit.put(x, 0, 0, -90), brass, 0.002)
	k.place(self)
	Kit.solid(self, Vector3(1.52, 0.026, 0.375), Kit.put(0, 1.202, -0.185), &"wood", gi)
	Kit.solid(self, Vector3(1.46, 1.19, 0.30), Kit.put(0, 0.595, -0.15), &"wood", gi)
	bed = Kit.solid(self, Vector3(1.40, 0.115, 0.27), Kit.put(0, 0.6595, -0.465), &"wood", gi)
	bed.set_meta("piano", self)
	_build_keys()
	_build_lid(wood, gi)


static func _frame(k: Kit, size: Vector2, at: Transform3D, mat: Material) -> void:
	var path: Array = []
	for p: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		path.append(at * Vector3(p.x * size.x * 0.5, p.y * size.y * 0.5, 0))
	k.trim([[-0.005, 0], [-0.005, 0.003], [0.005, 0.003], [0.005, 0]], path, at.basis * Vector3.FORWARD, mat, true)


func _build_keys() -> void:
	var ivory := Mats.of("gloss", Color(0.93, 0.90, 0.82))
	var ebony := Mats.of("gloss", Color(0.05, 0.045, 0.045))
	var w := Kit.new()
	w.box(Vector3(0.0226, 0.022, 0.155), Vector3(0, -0.011, -0.1025), ivory, 0.001)
	var b := Kit.new()
	# Three rings give a tapered body, sloping front and a tiny bevel on the ebony top.
	var rings: Array = []
	for spec: Vector3 in [Vector3(0.00675, -0.0115, -0.120), Vector3(0.00575, -0.0006, -0.1146),
		Vector3(0.00515, 0, -0.114)]:
		rings.append([Vector3(-spec.x, spec.y, spec.z), Vector3(spec.x, spec.y, spec.z),
			Vector3(spec.x, spec.y, -0.025), Vector3(-spec.x, spec.y, -0.025)])
	for i in 2:
		for j in 4:
			b.quad(rings[i][j], rings[i][(j + 1) % 4], rings[i + 1][(j + 1) % 4], rings[i + 1][j], ebony)
	b.quad(rings[2][0], rings[2][1], rings[2][2], rings[2][3], ebony)
	b.quad(rings[0][3], rings[0][2], rings[0][1], rings[0][0], ebony)
	var whites: Array = []
	var blacks: Array = []
	var count := 0
	for key in 88:
		var black := is_black(key)
		var x := (count + 0.5) * PITCH - HALF_KEYS
		if black:
			x = count * PITCH - HALF_KEYS
			var note := (key + 9) % 12
			if note in [1, 6]: x -= 0.0015
			if note in [3, 10]: x += 0.0015
		var rest := Kit.put(x, 0.7285 if black else 0.717, -0.395)
		_rests.append(rest)
		_slots.append(blacks.size() if black else whites.size())
		if black:
			blacks.append(rest)
		else:
			whites.append(rest)
			count += 1
	_white = Kit.spread(self, "IvoryKeys", w.mesh(), whites)
	_black = Kit.spread(self, "EbonyKeys", b.mesh(), blacks)
	# The caller supplies the full pose; idle keys must not keep an old interpolated stroke.
	_white.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_black.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _build_lid(wood: Material, gi: Color) -> void:
	lid = Leaf.hinge(self, "Fallboard", Kit.put(0, 0.765, -0.375), Vector3.RIGHT, 94.5, 2.5)
	var k := Kit.new()
	k.slab(Vector3(1.30, 0.018, 0.205), 0.009, Vector3(0, -0.0225, -0.1025), wood, 0.002)
	k.build(lid, "Looks")
	lid.solid(Vector3(1.30, 0.018, 0.205), Vector3(0, -0.0225, -0.1025), &"wood", gi)
	lid.handle = Vector3(0, -0.0225, -0.198)
	lid.sound = &"piano_lid"
	lid.place(1.0)


static func _taper(k: Kit, foot: Vector3, height: float, bottom: float, top: float, mat: Material) -> void:
	var a: Array[Vector3] = []
	var b: Array[Vector3] = []
	for p: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		a.append(foot + Vector3(p.x * bottom * 0.5, 0, p.y * bottom * 0.5))
		b.append(foot + Vector3(p.x * top * 0.5, height, p.y * top * 0.5))
	for i in 4: k.quad(a[i], a[(i + 1) % 4], b[(i + 1) % 4], b[i], mat)
	k.quad(b[0], b[1], b[2], b[3], mat)
	k.quad(a[3], a[2], a[1], a[0], mat)


static func stool(root: Node3D, at: Transform3D) -> void:
	var k := LivingKit.start("PianoStool")
	k.frame = at
	var wood := Mats.of("walnut", TINT)
	var leather := Mats.of("leather", Color(0.30, 0.16, 0.11))
	k.slab(Vector3(0.60, 0.030, 0.35), 0.012, Vector3(0, 0.4225, 0), wood)
	k.pillow(Vector3(0.58, 0.070, 0.33), Vector3(0, 0.455, 0), leather, 0.0, 0.035)
	# Press the cushion mesh down around six buttons, keeping its sewn border intact.
	var buf: Kit.Buf = Kit.Buf.new() if k.known else k._bufs[leather]      # an empty one when the finished mesh comes from the file
	var inverse := at.affine_inverse()
	# The lower cushion cap is buried in the board, including its shadow.
	var exposed := PackedVector3Array()
	for triangle in buf.tri:
		var a := inverse * buf.v[int(triangle.x)]
		var b := inverse * buf.v[int(triangle.y)]
		var c := inverse * buf.v[int(triangle.z)]
		if maxf(a.y, maxf(b.y, c.y)) > 0.4376: exposed.append(triangle)
	buf.tri = exposed
	var buttons: Array[Vector3] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 8817
	for x: float in [-0.17, 0.0, 0.17]:
		for z: float in [-0.075, 0.075]:
			buttons.append(Vector3(x, 0.480 + rng.randf_range(-0.0007, 0.0007), z))
	for i in buf.v.size():
		var p := inverse * buf.v[i]
		if p.y <= 0.4725: continue
		var gradient := Vector2.ZERO
		for button in buttons:
			var delta := Vector2(p.x - button.x, p.z - button.z)
			var dent := 0.010 * exp(-delta.length_squared() / 0.00020)
			p.y -= dent
			gradient += delta * (2.0 * dent / 0.00020)
		buf.v[i] = at * p
		var normal := at.basis.inverse() * buf.n[i]
		normal.x -= gradient.x * normal.y
		normal.z -= gradient.y * normal.y
		buf.n[i] = (at.basis * normal).normalized()
	for button in buttons:
		k.sphere(Vector3(0.0045, 0.0015, 0.0045), button, leather, 8)
	for side: float in [-1.0, 1.0]:
		k.box(Vector3(0.53, 0.060, 0.018), Vector3(0, 0.3775, side * 0.142), wood)
		k.box(Vector3(0.018, 0.060, 0.266), Vector3(side * 0.257, 0.3775, 0), wood)
		k.box(Vector3(0.022, 0.024, 0.258), Vector3(side * 0.251, 0.165, 0), wood)
		for z: float in [-0.132, 0.132]:
			_taper(k, Vector3(side * 0.251, 0.018, z), 0.3895, 0.027, 0.042, wood)
			k.box(Vector3(0.033, 0.018, 0.033), Vector3(side * 0.251, 0.009, z), wood, 0.003)
	k.place(root)
	Kit.solid(root, Vector3(0.60, 0.10, 0.35), at * Kit.put(0, 0.44, 0), &"fabric", Mats.color("leather", Color(0.30, 0.16, 0.11))).set_meta("bounce", 0.7)
