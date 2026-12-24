class_name PropShapesSecrets
extends RefCounted
## Looks of the loose things that the secrets bring into the house (src/goat/secrets). Origin: middle of the underside.

const CRATE := Vector3(0.36, 0.20, 0.30)          ## an opened parcel without its flaps
const BALLS: Array[Color] = [Color(0.90, 0.16, 0.13), Color(0.98, 0.72, 0.08), Color(0.12, 0.55, 0.85), Color(0.25, 0.72, 0.26), Color(0.95, 0.35, 0.62), Color(0.52, 0.28, 0.78)]


static func build(k: Kit, kind: StringName, o: Dictionary) -> bool:
	match kind:
		&"open_parcel": _open_parcel(k)
		&"bouncy_ball":
			var r: float = o.get("size", 0.021)
			var c: Color = BALLS[int(o.get("nr", 0)) % BALLS.size()]
			k.sphere(r, Vector3(0, r, 0), Mats.of("gloss", c), 16)
			k.tube([Vector3(-r * 0.98, r, 0), Vector3(-r * 0.70, r * 1.15, -r * 0.70), Vector3(0, r * 0.90, -r * 0.985), Vector3(r * 0.70, r * 1.15, -r * 0.70), Vector3(r * 0.98, r, 0)], r * 0.07, Kit.HERE, Mats.of("gloss", Color(0.97, 0.95, 0.90)), true, 1, 6)
		&"party_cannon": _cannon(k, int(o.get("nr", 0)))
		&"roast_chicken": _chicken(k)
		&"chicken_bones": _bones(k)
		&"talking_can":
			var c: Color = o.get("color", Color(0.30, 0.31, 0.32))
			k.lathe([[0.0, 0.0], [0.040, 0.0], [0.042, 0.003], [0.042, 0.010]], Kit.HERE, Mats.of("rubber", Color(0.10, 0.10, 0.11)))
			k.lathe([[0.042, 0.010], [0.0455, 0.012], [0.0455, 0.104], [0.043, 0.107]], Kit.HERE, Mats.of("knit", c, 0.35), 0.001, 36)
			k.lathe([[0.043, 0.107], [0.0440, 0.112], [0.0405, 0.1165], [0.0350, 0.1150], [0.0, 0.1150]], Kit.HERE, Mats.of("plastic", Color(0.13, 0.13, 0.14)), 0.001, 36)
			for i in 4: k.sphere(Vector3(0.0032, 0.0012, 0.0032), Vector3(0.016, 0.1152, 0).rotated(Vector3.UP, i * PI * 0.5), Mats.of("plastic", Color(0.70, 0.70, 0.70)), 8)
		&"catnip_tin":
			k.lathe([[0.0, 0.0], [0.036, 0.0], [0.037, 0.002], [0.037, 0.058], [0.035, 0.060], [0.0, 0.060]], Kit.HERE, Mats.of("gloss", Color(0.20, 0.42, 0.25)))
			k.lathe([[0.0, 0.056], [0.039, 0.056], [0.039, 0.072], [0.037, 0.074], [0.0, 0.074]], Kit.HERE, Mats.of("brushed_metal", Color(0.95, 0.93, 0.86)))
			k.cylinder(0.0376, 0.030, Vector3(0, 0.014, 0), Mats.of("paper", Color(0.93, 0.90, 0.78)), 0.0004)
			_mint(k, Transform3D(Basis.IDENTITY, Vector3(0, 0.029, -0.0382)), 0.011)
		&"catnip_bag":
			var linen := Mats.of("linen", Color(0.86, 0.80, 0.64))
			k.pillow(Vector3(0.062, 0.030, 0.074), Kit.HERE, linen)
			k.tube([Vector3(-0.024, 0.017, 0.032), Vector3(0, 0.023, 0.035), Vector3(0.024, 0.017, 0.032)], 0.0024, Kit.HERE, Mats.of("cotton", Color(0.20, 0.45, 0.24)))
			_mint(k, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0.0305, -0.004)), 0.014)
		_: return false
	return true


static func _open_parcel(k: Kit) -> void:
	var paper := KitchenParts.m(k, &"cardboard")
	var s := CRATE
	k.box(Vector3(s.x, 0.005, s.z), Vector3(0, 0.0025, 0), paper, 0.001)
	for side: float in [-1.0, 1.0]:
		k.box(Vector3(0.005, s.y, s.z), Vector3(side * (s.x * 0.5 - 0.0025), s.y * 0.5, 0), paper, 0.001)
		k.box(Vector3(s.x - 0.010, s.y, 0.005), Vector3(0, s.y * 0.5, side * (s.z * 0.5 - 0.0025)), paper, 0.001)
		# the lid was torn: flaps that hang out, none like the other
		k.box(Vector3(0.115, 0.0035, s.z - 0.016), Kit.put(side * (s.x * 0.5 + 0.040), s.y - 0.036 - side * 0.006, 0, 0, 0, -side * (38.0 + side * 9.0)), paper, 0.0005)
		k.box(Vector3(s.x - 0.016, 0.0035, 0.115), Kit.put(0, s.y - 0.034 + side * 0.008, side * (s.z * 0.5 + 0.040), 0, side * (40.0 - side * 12.0)), paper, 0.0005)
	k.box(Vector3(0.09, 0.055, 0.0006), Vector3(-0.07, s.y * 0.55, -s.z * 0.5 - 0.0004), Mats.of("paper", Color(0.96, 0.95, 0.92)), 0.0)
	for i in 3: k.box(Vector3(0.05 - i * 0.008, 0.003, 0.0004), Vector3(-0.08, s.y * 0.55 + 0.013 - i * 0.011, -s.z * 0.5 - 0.0009), Mats.of("plastic", Color(0.12, 0.12, 0.13)), 0.0)


static func _cannon(k: Kit, nr: int) -> void:
	var c: Color = [Color(0.80, 0.12, 0.16), Color(0.12, 0.34, 0.72), Color(0.92, 0.62, 0.08)][nr % 3]
	var tube := Mats.of("gloss", c)
	var gold := Mats.of("brass", Color(1.0, 0.88, 0.58))
	k.lathe([[0.0, 0.0], [0.058, 0.0], [0.060, 0.004], [0.060, 0.020], [0.036, 0.030], [0.034, 0.150], [0.040, 0.168], [0.037, 0.169], [0.030, 0.150], [0.0, 0.146]], Kit.HERE, tube)
	for y: float in [0.034, 0.140]: k.lathe([[0.0350, y], [0.0375, y + 0.002], [0.0375, y + 0.010], [0.0350, y + 0.012]], Kit.HERE, gold)
	for i in 5:
		var a := i * TAU / 5.0
		k.sphere(Vector3(0.0065, 0.0065, 0.0022), Transform3D(Basis(Vector3.UP, a), Vector3.ZERO) * Kit.put(0, 0.082 + 0.018 * (i % 2), -0.0352), Mats.of("plastic", Color(0.98, 0.96, 0.90)), 10)


## Nearly as big as the cat. It lies on its back, the legs show to -z.
static func _chicken(k: Kit) -> void:
	var skin := Mats.of("leather", Color(0.80, 0.42, 0.13))
	var dark := Mats.of("leather", Color(0.56, 0.24, 0.06))
	var bone := Mats.of("plastic", Color(0.93, 0.88, 0.76))
	# the trunk: rounder at the breast, narrow at the tail
	k.sheet(34, 26, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var t := v * PI
		var z := -cos(t)                                         # -1 the tail .. 1 the neck
		var wide := 0.078 * sin(t) * (1.0 + 0.20 * z)
		var up := cos(a)
		var keel := 0.014 * exp(-pow(sin(a) * 2.6, 2.0)) * maxf(up, 0.0) * sin(t)          # the breast bone
		return Vector3(sin(a) * wide * 1.02, 0.066 + up * wide * (0.88 if up > 0.0 else 0.80) + keel + 0.0012 * sin(u * 61.0 + v * 23.0) * sin(v * 47.0), z * 0.112), Kit.HERE, skin, Vector2(0.4, 0.3))
	k.sphere(Vector3(0.020, 0.012, 0.016), Vector3(0, 0.066, -0.112), dark, 12)
	for s: float in [-1.0, 1.0]:
		# thigh, drumstick with its bone, and a wing tucked in
		k.sphere(Vector3(0.034, 0.047, 0.055), Transform3D(Basis(Vector3.UP, s * 0.35) * Basis(Vector3.RIGHT, 0.5), Vector3(s * 0.066, 0.060, -0.050)), skin, 20)
		k.tube([Vector3(s * 0.066, 0.052, -0.072), Vector3(s * 0.056, 0.082, -0.112), Vector3(s * 0.042, 0.101, -0.146)], [0.030, 0.024, 0.0095], Kit.HERE, skin, true, 2, 16)
		k.tube([Vector3(s * 0.043, 0.100, -0.143), Vector3(s * 0.036, 0.108, -0.166)], [0.0052, 0.0048], Kit.HERE, bone, false, 2, 10)
		for d: float in [-1.0, 1.0]: k.sphere(0.0068, Vector3(s * 0.036 + d * 0.0045, 0.110, -0.168), bone, 10)
		k.tube([Vector3(s * 0.066, 0.082, 0.062), Vector3(s * 0.094, 0.056, 0.034), Vector3(s * 0.086, 0.050, -0.010), Vector3(s * 0.076, 0.060, 0.030)], [0.017, 0.016, 0.012, 0.007], Kit.HERE, dark, true, 2, 12)


static func _bones(k: Kit) -> void:
	var bone := Mats.of("plastic", Color(0.90, 0.84, 0.70))
	for i in 5:
		var a := i * 1.9
		var from := Vector3(cos(a) * 0.050, 0.008 + 0.008 * (i % 3), sin(a) * 0.040)
		var to := Vector3(-cos(a + 0.5) * 0.036, 0.007 + 0.006 * (i % 2), -sin(a + 0.5) * 0.046)
		k.tube([from, (from + to) * 0.5 + Vector3(0, 0.003, 0), to], [0.0042, 0.0030, 0.0042], Kit.HERE, bone, true, 2, 8)
		for e: Vector3 in [from, to]: k.sphere(0.0062, e, bone, 8)
	for i in 6:                                               # the ribs
		var z := -0.030 + i * 0.012
		k.tube([Vector3(-0.026, 0.010, z), Vector3(-0.016, 0.034, z), Vector3(0.006, 0.040, z + 0.003), Vector3(0.024, 0.024, z + 0.004)], 0.0019, Kit.HERE, bone, true, 2, 6)
	k.tube([Vector3(0.004, 0.041, -0.036), Vector3(0.006, 0.043, 0.0), Vector3(0.005, 0.040, 0.040)], 0.0040, Kit.HERE, bone, true, 2, 8)


## Three leaves on a label.
static func _mint(k: Kit, at: Transform3D, r: float) -> void:
	var green := Mats.of("plastic", Color(0.16, 0.46, 0.20))
	for i in 3: k.sphere(Vector3(r * 0.42, r * 0.85, 0.0006), at * Transform3D(Basis(Vector3(0, 0, 1), (i - 1) * 0.95), Vector3.ZERO).translated_local(Vector3(0, r * 0.55, 0)), green, 10)
