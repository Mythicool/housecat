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
	k.quiet = true
	for side: float in [-1.0, 1.0]:
		k.box(Vector3(0.032, 1.185, 0.323), Vector3(side * 0.714, 0.5925, -0.1735), wood)
		# The outline is in z/y; extrusion runs across the arm.
		var arm := [[-0.335, 0.585], [-0.595, 0.585], [-0.595, 0.710], [-0.592, 0.727],
			[-0.581, 0.739], [-0.562, 0.744], [-0.546, 0.751], [-0.535, 0.763], [-0.516, 0.775], [-0.335, 0.775]]
		k.extrude(arm, 0.032, Kit.put(side * 0.714, 0, 0, -90), wood, 0.003)
		k.box(Vector3(0.085, 0.085, 0.163), Vector3(side * 0.6535, 0.6925, -0.5015), wood, 0.006)
		k.slab(Vector3(0.075, 0.065, 0.30), 0.018, Vector3(side * 0.655, 0.0475, -0.43), wood)
		_taper(k, Vector3(side * 0.655, 0.08, -0.545), 0.52, 0.040, 0.058, wood)
		_console(k, side, wood, brass, dark)
		Kit.solid(self, Vector3(0.058, 0.60, 0.058), Kit.put(side * 0.655, 0.30, -0.545), &"wood", gi)
	k.box(Vector3(1.396, 1.185, 0.018), Vector3(0, 0.5925, -0.015), dark)
	k.box(Vector3(1.396, 0.026, 0.277), Vector3(0, 0.013, -0.1625), wood)
	k.box(Vector3(1.396, 0.11, 0.028), Vector3(0, 0.055, -0.286), wood)
	k.slab(Vector3(1.52, 0.026, 0.375), 0.01, Vector3(0, 1.202, -0.185), wood)
	k.box(Vector3(1.46, 0.012, 0.020), Vector3(0, 1.183, -0.351), wood)
	k.box(Vector3(1.46, 0.009, 0.052), Vector3(0, 1.174, -0.328), wood, 0.002)
	k.box(Vector3(1.45, 0.002, 0.002), Vector3(0, 1.182, -0.361), brass, 0.0005)
	k.box(Vector3(1.396, 0.460, 0.018), Vector3(0, 0.345, -0.276), wood)
	# The top of the knee panel tucks behind a rail that also supports the back of the keybed.
	k.box(Vector3(1.396, 0.041, 0.070), Vector3(0, 0.590, -0.301), wood, 0.0025)
	for side: float in [-1.0, 1.0]:
		k.box(Vector3(0.046, 0.460, 0.013), Vector3(side * 0.673, 0.345, -0.290), wood)
	k.box(Vector3(1.396, 0.016, 0.018), Vector3(0, 0.111, -0.294), wood)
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
	# The key slip hides the balance bed from below. Even at full stroke the ivory
	# clears the felt stops by 2 mm. The upright's string dampers stay inside the case.
	k.box(Vector3(1.224, 0.030, 0.175), Vector3(0, 0.665, -0.488), dark, 0.001)
	k.box(Vector3(1.222, 0.004, 0.015), Vector3(0, 0.682, -0.562), felt, 0.0008)
	k.box(Vector3(1.218, 0.004, 0.004), Vector3(0, 0.693, -0.601), dark, 0.001)
	k.box(Vector3(1.35, 0.008, 0.008), Vector3(0, 0.646, -0.601), wood, 0.002)
	k.box(Vector3(1.35, 0.002, 0.002), Vector3(0, 0.653, -0.601), brass, 0.0005)
	for side: float in [-1.0, 1.0]:
		# Felt pads where the fallboard comes to rest, and brass pivots at the rear.
		k.box(Vector3(0.021, 0.003, 0.014), Vector3(side * 0.631, 0.736, -0.562), felt, 0.001)
		k.rod(Vector3(side * 0.648, 0.765, -0.375), Vector3(side * 0.700, 0.765, -0.375), 0.006, brass)
		k.box(Vector3(0.038, 0.024, 0.040), Vector3(side * 0.666, 0.747, -0.376), wood)
	# Dark action cavity and felt behind the visible ivory.
	k.box(Vector3(1.222, 0.040, 0.073), Vector3(0, 0.714, -0.3785), dark)
	k.box(Vector3(1.222, 0.006, 0.006), Vector3(0, 0.720, -0.417), felt, 0.0005)
	# Pedals emerge through felt-lined slots in a common escutcheon.
	k.extrude(Kit.round_rect(0.286, 0.065, 0.012, 4), 0.004, Vector3(0, 0.071, -0.301), brass, 0.0008)
	for sx: float in [-0.125, 0.125]:
		k.sphere(Vector3(0.004, 0.004, 0.002), Vector3(sx, 0.071, -0.303), brass, 8)
		k.box(Vector3(0.005, 0.0008, 0.0008), Kit.put(sx, 0.071, -0.3047, 0, 0, sx * 130.0), dark, 0.0001)
	# One continuous casting per pedal. The lathe axis slopes down from the slot,
	# with the vertical radius flattened to keep the original toe and stem heights.
	var pedal_axis := Basis(Vector3.RIGHT, Vector3(0, -0.17, -1), Vector3(0, 0.40, 0))
	var pedal := [[0.012, 0], [0.0115, 0.042], [0.012, 0.061], [0.015, 0.075],
		[0.018, 0.087], [0.019, 0.097], [0.018, 0.106], [0.015, 0.114],
		[0.010, 0.120], [0.005, 0.123], [0, 0.124]]
	for x: float in [-0.085, 0.0, 0.085]:
		k.box(Vector3(0.040, 0.043, 0.002), Vector3(x, 0.071, -0.303), felt, 0.0006)
		k.box(Vector3(0.033, 0.037, 0.002), Vector3(x, 0.071, -0.304), dark, 0.0006)
		k.lathe(pedal, Transform3D(pedal_axis, Vector3(x, 0.075, -0.294)), brass, 0, 16)
	k.quiet = false
	if not k.known: _case_shadow(k, wood, panel, pedal_axis)
	k.place(self)
	Kit.solid(self, Vector3(1.52, 0.026, 0.375), Kit.put(0, 1.202, -0.185), &"wood", gi)
	Kit.solid(self, Vector3(1.46, 1.19, 0.30), Kit.put(0, 0.595, -0.15), &"wood", gi)
	bed = Kit.solid(self, Vector3(1.40, 0.115, 0.27), Kit.put(0, 0.6595, -0.465), &"wood", gi)
	bed.set_meta("piano", self)
	_build_keys()
	_build_lid(wood, brass, gi)


## The main panels, keybed and two consoles block the light. The little
## mouldings and brass trim stay in the picture only. Keep the key slot open.
static func _case_shadow(k: LivingKit, wood: Material, panel: Transform3D, pedal_axis: Basis) -> void:
	k.ghost = true
	k.box(Vector3(1.396, 1.185, 0.279), Vector3(0, 0.5925, -0.1455), wood, 0.0)
	k.box(Vector3(1.396, 0.110, 0.028), Vector3(0, 0.055, -0.286), wood, 0.0)
	k.box(Vector3(1.396, 0.370, 0.024), panel, wood, 0.0)
	k.box(Vector3(1.52, 0.026, 0.375), Vector3(0, 1.202, -0.185), wood, 0.0)
	k.box(Vector3(1.46, 0.018, 0.057), Vector3(0, 1.180, -0.332), wood, 0.0)
	k.box(Vector3(0.80, 0.016, 0.045), Vector3(0, 0.990, -0.336), wood, 0.0)
	k.box(Vector3(1.396, 0.041, 0.070), Vector3(0, 0.590, -0.301), wood, 0.0)
	k.box(Vector3(1.396, 0.050, 0.270), Vector3(0, 0.625, -0.465), wood, 0.0)
	k.box(Vector3(1.36, 0.055, 0.018), Vector3(0, 0.6725, -0.592), wood, 0.0)
	k.box(Vector3(1.224, 0.030, 0.175), Vector3(0, 0.665, -0.488), wood, 0.0)
	k.box(Vector3(1.222, 0.040, 0.073), Vector3(0, 0.714, -0.3785), wood, 0.0)
	for side: float in [-1.0, 1.0]:
		k.box(Vector3(0.032, 1.185, 0.323), Vector3(side * 0.714, 0.5925, -0.1735), wood, 0.0)
		k.box(Vector3(0.032, 0.152, 0.260), Vector3(side * 0.714, 0.661, -0.465), wood, 0.0)
		k.box(Vector3(0.085, 0.085, 0.163), Vector3(side * 0.6535, 0.6925, -0.5015), wood, 0.0)
		k.box(Vector3(0.075, 0.065, 0.30), Vector3(side * 0.655, 0.0475, -0.43), wood, 0.0)
		_taper(k, Vector3(side * 0.655, 0.08, -0.545), 0.52, 0.040, 0.058, wood)
		k.box(Vector3(0.022, 0.016, 0.026), Vector3(side * 0.655, 0.008, -0.548), wood, 0.0)
	for x: float in [-0.085, 0.0, 0.085]:
		k.lathe([[0.011, 0], [0.011, 0.061], [0.019, 0.097], [0, 0.124]], Transform3D(pedal_axis, Vector3(x, 0.075, -0.294)), wood, 0, 8)
	k.ghost = false


## Console brackets curve back into the case. The small axle and brass collars are easiest
## to see from under the bench. Everything is batched with the existing static case.
static func _console(k: LivingKit, side: float, wood: Material, brass: Material, dark: Material) -> void:
	var x := side * 0.655
	var curve := [[-0.545, 0.600], [-0.545, 0.505], [-0.506, 0.505], [-0.494, 0.523],
		[-0.473, 0.545], [-0.445, 0.562], [-0.402, 0.577], [-0.344, 0.582], [-0.344, 0.600]]
	k.extrude(curve, 0.038, Kit.put(x, 0, 0, -90), wood, 0.0025)
	for y: float in [0.091, 0.578]:
		var w := 0.059 if y < 0.10 else 0.070
		k.box(Vector3(w, 0.022, w), Vector3(x, y, -0.545), wood, 0.003)
		k.box(Vector3(w - 0.004, 0.004, w - 0.004), Vector3(x, 0.103 if y < 0.10 else 0.566, -0.545), brass, 0.001)
	k.tint = Color(0.65, 0.56, 0.51)
	k.box(Vector3(0.013, 0.414, 0.003), Kit.put(x, 0.334, -0.570, 0, -1.0), wood, 0.001)
	k.tint = Color.WHITE
	var axle := Kit.put(x, 0.015, -0.548, 0, 0, 90)
	k.lathe([[0, -0.011], [0.013, -0.011], [0.015, -0.009], [0.015, 0.009], [0.013, 0.011], [0, 0.011]], axle, dark, 0.0007, 12)
	k.lathe([[0, -0.014], [0.009, -0.014], [0.010, -0.011], [0.010, 0.011], [0.009, 0.014], [0, 0.014]], axle, brass, 0.0006, 12)


static func _frame(k: Kit, size: Vector2, at: Transform3D, mat: Material) -> void:
	var path: Array = []
	# Clockwise around the front (-Z), so the raised bead catches light from the room.
	for p: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		path.append(at * Vector3(p.x * size.x * 0.5, p.y * size.y * 0.5, 0))
	k.trim([[0.014, -0.0015], [0.014, 0.004], [0.011, 0.007], [0.008, 0.007],
		[0.004, 0.003], [0, 0.003], [-0.002, 0.005], [-0.004, 0.005], [-0.008, 0.0005],
		[-0.008, -0.0015]], path, at.basis * Vector3.FORWARD, mat, true, 0.0008)
	k.tint = Color(0.58, 0.51, 0.47)
	k.trim([[-0.008, 0], [-0.011, 0]], path, at.basis * Vector3.FORWARD, mat, true, 0)
	k.tint = Color.WHITE


func _build_keys() -> void:
	var ivory := Mats.of("gloss", Color(0.93, 0.90, 0.82))
	var ebony := Mats.of("gloss", Color(0.05, 0.045, 0.045))
	var w := Kit.new()
	# The cap projects a millimetre over the warmer vertical facing. Extrude
	# the actual key profile so its cheaper shadow follows every key press.
	var keytop := [[-0.025, -0.022], [-0.1788, -0.022], [-0.1788, -0.0037],
		[-0.180, -0.0030], [-0.180, 0.0], [-0.025, 0.0]]
	w.extrude(keytop, 0.0226, Kit.put(0, 0, 0, -90), ivory, 0.00056, true)
	var face: Kit.Buf = w._bufs[ivory]
	for i in face.v.size():
		var p := face.v[i]
		var age := smoothstep(0.0025, 0.0042, -p.y)
		face.c[i] = Color.WHITE.lerp(Color(0.89, 0.84, 0.75), age)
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


func _build_lid(wood: Material, brass: Material, gi: Color) -> void:
	lid = Leaf.hinge(self, "Fallboard", Kit.put(0, 0.765, -0.375), Vector3.RIGHT, 94.5, 2.5)
	var k := Kit.new()
	k.slab(Vector3(1.30, 0.018, 0.205), 0.009, Vector3(0, -0.0225, -0.1025), wood, 0.002)
	for side: float in [-1.0, 1.0]:
		k.box(Vector3(0.024, 0.020, 0.014), Vector3(side * 0.637, -0.008, -0.006), wood, 0.002)
		k.rod(Vector3(side * 0.624, 0, 0), Vector3(side * 0.649, 0, 0), 0.006, brass)
	# A small inlaid lyre on the inner face moves with the lid. It sits less than
	# two millimetres proud, clear of even the highest ebony with the cover closed.
	k.frame = Kit.put(0, -0.0317, -0.103, 0, -90)
	for side: float in [-1.0, 1.0]:
		k.tube([Vector3(0, -0.020, 0), Vector3(side * 0.011, -0.017, 0), Vector3(side * 0.017, -0.013, 0),
			Vector3(side * 0.020, -0.006, 0), Vector3(side * 0.021, 0.002, 0), Vector3(side * 0.019, 0.010, 0),
			Vector3(side * 0.016, 0.018, 0), Vector3(side * 0.018, 0.022, 0), Vector3(side * 0.023, 0.025, 0)],
			[0.0012, 0.0015, 0.0016, 0.0018, 0.0015, 0.0012, 0.001, 0.0009, 0.0007], Kit.HERE, brass, false, 0, 6)
		k.tube([Vector3(side * 0.037, 0, 0), Vector3(side * 0.062, 0, 0), Vector3(side * 0.151, 0, 0)],
			[0.0002, 0.0013, 0.0002], Kit.HERE, brass, false, 0, 5)
		# Flat laurel leaves set into the wood on either side of the lyre.
		for j in 5:
			var x := side * (0.040 + 0.010 * j)
			var length := 0.014 - 0.0013 * j
			for sign_y: float in [-1.0, 1.0]:
				var tip := Vector3(side, sign_y * 0.58, 0) * length
				var across := Vector3(tip.y, -tip.x, 0) * 0.14
				var p := Vector3(x, 0, 0)
				k.quad(p, p + tip * 0.55 + across, p + tip, p + tip * 0.45 - across, brass)
	k.rod(Vector3(-0.018, 0.014, 0), Vector3(0.018, 0.014, 0), 0.0012, brass)
	k.rod(Vector3(-0.012, -0.021, 0), Vector3(0.012, -0.021, 0), 0.0013, brass)
	for i in range(-2, 3):
		k.rod(Vector3(i * 0.004, -0.020 + absi(i) * 0.001, 0), Vector3(i * 0.005, 0.014, 0), 0.0005, brass, 0)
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
	k.quiet = true
	k.slab(Vector3(0.60, 0.030, 0.35), 0.012, Vector3(0, 0.4225, 0), wood)
	k.tint = Color(0.65, 0.57, 0.55)
	k.slab(Vector3(0.582, 0.008, 0.335), 0.010, Vector3(0, 0.405, 0), wood, 0.002)
	k.tint = Color.WHITE
	# Record the cushion's quiet range once its buried triangles are removed.
	k.quiet = false
	k.pillow(Vector3(0.58, 0.070, 0.33), Vector3(0, 0.455, 0), leather, 0.0026, 0.035)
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
	if not k.known: k._quiet.append([leather, 0, exposed.size()])
	k.quiet = true
	var buttons: Array[Vector3] = []
	var closest := PackedFloat32Array()
	for x: float in [-0.17, 0.0, 0.17]:
		for z: float in [-0.075, 0.075]:
			buttons.append(Vector3(x, 0.480, z))
			closest.append(INF)
	for i in buf.v.size():
		var p := inverse * buf.v[i]
		# A dark welt, polished seat and gently compressed spot just off centre.
		var edge := maxf(absf(p.x) / 0.29, absf(p.z) / 0.165)
		if edge > 0.97 and absf(p.y - 0.4725) < 0.003:
			buf.c[i] = Color(0.68, 0.58, 0.53)
		else:
			buf.c[i] = Color.WHITE.lerp(Color(0.80, 0.74, 0.70), smoothstep(0.44, 1.0, edge))
		if p.y <= 0.4725: continue
		var offset := Vector2(p.x - 0.026, p.z + 0.012)
		var spread := Vector2(0.020, 0.007)
		var sag := 0.005 * exp(-offset.dot(offset / spread))
		p.y -= sag
		var gradient := offset * (2.0 * sag) / spread
		var nearest := -1
		for j in buttons.size():
			var button := buttons[j]
			var delta := Vector2(p.x - button.x, p.z - button.z)
			var d2 := delta.length_squared()
			var dent := 0.011 * exp(-d2 / 0.00055)
			p.y -= dent
			gradient += delta * (2.0 * dent / 0.00055)
			if d2 < 0.0004 and d2 < closest[j]:
				nearest = j
				closest[j] = d2
		if nearest >= 0: buttons[nearest].y = p.y + 0.0015
		buf.v[i] = at * p
		var normal := at.basis.inverse() * buf.n[i]
		normal.x -= gradient.x * normal.y
		normal.z -= gradient.y * normal.y
		buf.n[i] = (at.basis * normal).normalized()
	k.tint = Color(0.62, 0.54, 0.50)
	for button in buttons:
		k.sphere(Vector3(0.008, 0.0035, 0.008), button, leather, 10)
	k.tint = Color.WHITE
	for side: float in [-1.0, 1.0]:
		k.box(Vector3(0.53, 0.060, 0.018), Vector3(0, 0.3775, side * 0.142), wood)
		k.box(Vector3(0.018, 0.060, 0.266), Vector3(side * 0.257, 0.3775, 0), wood)
		k.box(Vector3(0.022, 0.024, 0.258), Vector3(side * 0.251, 0.165, 0), wood)
		k.box(Vector3(0.468, 0.006, 0.005), Vector3(0, 0.354, side * 0.151), wood, 0.001)
		for z: float in [-0.132, 0.132]:
			_taper(k, Vector3(side * 0.251, 0.018, z), 0.3895, 0.027, 0.042, wood)
			k.box(Vector3(0.033, 0.018, 0.033), Vector3(side * 0.251, 0.009, z), wood, 0.003)
			k.box(Vector3(0.046, 0.012, 0.046), Vector3(side * 0.251, 0.342, z), wood, 0.002)
			# End-grain plugs over the apron and stretcher pins.
			k.tint = Color(0.63, 0.56, 0.52)
			k.cylinder(0.0045, 0.004, Kit.put(side * 0.251, 0.374, signf(z) * 0.150, 0, signf(z) * 90), wood, 0.0004)
			k.cylinder(0.0045, 0.004, Kit.put(side * 0.265, 0.165, z, 0, 0, -side * 90), wood, 0.0004)
			k.tint = Color.WHITE
	k.quiet = false
	if not k.known:
		# The legs and stretchers stay open, the cushion has a low shoulder
		# and a gently raised crown. The buttons don't affect the silhouette.
		k.ghost = true
		k.box(Vector3(0.60, 0.036, 0.35), Vector3(0, 0.4195, 0), wood, 0.0)
		k.box(Vector3(0.58, 0.035, 0.33), Vector3(0, 0.455, 0), leather, 0.0)
		k.box(Vector3(0.523, 0.015, 0.296), Vector3(0, 0.480, 0), leather, 0.0)
		k.box(Vector3(0.532, 0.060, 0.302), Vector3(0, 0.3775, 0), wood, 0.0)
		for side: float in [-1.0, 1.0]:
			k.box(Vector3(0.022, 0.024, 0.258), Vector3(side * 0.251, 0.165, 0), wood, 0.0)
			for z: float in [-0.132, 0.132]:
				_taper(k, Vector3(side * 0.251, 0, z), 0.389, 0.029, 0.042, wood)
		k.ghost = false
	k.place(root)
	Kit.solid(root, Vector3(0.60, 0.10, 0.35), at * Kit.put(0, 0.44, 0), &"fabric", Mats.color("leather", Color(0.30, 0.16, 0.11))).set_meta("bounce", 0.7)
