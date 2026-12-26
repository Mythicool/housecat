extends RefCounted
## Tawny grasses and the last coneflowers left for the finches. The two
## largest clumps meet the shrubs at (-4.8, 14.4) and (9.4, 14.2).

# x along the fence, inset from the pickets, size, standing seed heads.
const CLUMPS := [
	Vector4(-9.25, 0.48, 0.65, 0), Vector4(-8.93, 0.55, 1.00, 3),
	Vector4(-8.61, 0.72, 0.78, 2), Vector4(-8.46, 0.42, 0.88, 1),
	Vector4(-5.55, 0.63, 0.83, 2), Vector4(-5.26, 0.51, 1.09, 4),
	Vector4(-4.12, 0.87, 0.92, 3), Vector4(-3.84, 0.54, 1.19, 4),
	Vector4(-3.55, 0.71, 0.79, 1), Vector4(-2.94, 0.47, 0.56, 0),
	Vector4(0.40, 0.49, 0.65, 1), Vector4(0.77, 0.52, 0.93, 3),
	Vector4(0.99, 0.73, 0.67, 0), Vector4(4.85, 0.46, 0.77, 2),
	Vector4(5.11, 0.60, 0.62, 0), Vector4(8.66, 0.59, 0.97, 3),
	Vector4(8.94, 0.82, 1.15, 3), Vector4(9.98, 0.72, 0.89, 2),
	Vector4(10.32, 0.53, 1.06, 4), Vector4(10.68, 0.48, 0.64, 0),
]


static func make(root: Node3D, garden: Garden) -> void:
	var k := Kit.new()
	var dry := Garden.mat(&"", Color.WHITE, 0.12, 1.0, true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1947
	for clump: Vector4 in CLUMPS:
		var z := Garden.FENCE.end.y - clump.y
		var p := Vector3(clump.x, garden.snow_level(clump.x, z) - 0.035, z)
		var phase := rng.randf() * TAU
		for i in roundi(22.0 * clump.z):
			var out := Vector3.RIGHT.rotated(Vector3.UP, phase + i * 2.40)
			_blade(k, dry, rng, p, out, clump.z)
		for i in int(clump.w):
			var out := Vector3.RIGHT.rotated(Vector3.UP, phase + i * 2.40)
			_cone(k, dry, rng, p, out, clump.z)
	k.build(root, "WinterBorder")


static func _blade(k: Kit, dry: Material, rng: RandomNumberGenerator, p: Vector3, out: Vector3, size: float) -> void:
	# Blades at the outside of the crown are bowed down by old snow.
	var reach := rng.randf_range(0.035, 0.24)
	var rise := (0.34 - reach * 0.76) * rng.randf_range(0.68, 1.10)
	var straw := Color("9e6535").lerp(Color("dec089"), rng.randf())
	var w := Vector3.UP.cross(out) * rng.randf_range(0.004, 0.008)
	var a := p + out * (0.30 * reach * size)
	var b := p + (out * (0.46 * reach) + Vector3.UP * rise * 0.68) * size
	var c := p + (out * (0.77 * reach) + Vector3.UP * rise) * size
	var d := p + (out * reach + Vector3.UP * (rise + 0.11 - reach)) * size
	k.tint = straw.darkened(0.24)
	k.quad(a - w, a + w, b + w, b - w, dry)
	k.tint = straw
	k.quad(b - w, b + w, c + w * 0.62, c - w * 0.62, dry)
	k.tint = straw.lerp(Color("eef1ec"), rng.randf_range(0.05, 0.40))
	k.quad(c - w * 0.62, c + w * 0.62, d + w * 0.05, d - w * 0.05, dry)


static func _cone(k: Kit, dry: Material, rng: RandomNumberGenerator, p: Vector3, out: Vector3, size: float) -> void:
	var h := size * rng.randf_range(0.37, 0.55)
	var bend := out * rng.randf_range(0.07, 0.20) * size
	var joint := p + bend * 0.69 + Vector3.UP * h * 0.57
	var tip := p + bend + Vector3.UP * h + Vector3.RIGHT * 0.042
	k.tint = Color("68472e").lerp(Color("ac864d"), rng.randf())
	k.tube([p + bend * 0.26, joint, tip], [0.004, 0.003, 0.002], Kit.HERE, dry, false, 0, 5)
	# The dark cone nods with the stem. A few curled bracts still cling
	# to its base and only some heads have kept their little cap of ice.
	var axis := (tip - joint).normalized()
	var basis := Basis(Quaternion(Vector3.UP, axis))
	var r := rng.randf_range(0.018, 0.027)
	k.tint = Color("482c20").lerp(Color("875033"), rng.randf())
	k.lathe([[0, -0.006], [r, 0.002], [r * 0.83, r * 0.88], [r * 0.48, r * 1.35], [0, r * 1.46]],
			Transform3D(basis, tip), dry, 0.0, 8)
	for i in 7:
		var dir := basis * out.rotated(Vector3.UP, TAU * i / 7.0)
		var w := axis.cross(dir) * 0.005
		var base := tip + dir * r * 0.53
		var end := tip + dir * r * rng.randf_range(1.14, 1.62) - axis * rng.randf_range(0.008, 0.032)
		k.tint = Color("835430").lerp(Color("c39764"), rng.randf())
		k.quad(base - w, base + w, end + w * 0.10, end - w * 0.10, dry)
	if rng.randf() < 0.64:
		k.tint = Color("e0e7ef")
		k.sphere(Vector3(r * 0.82, r * 0.40, r * 0.75), tip + axis * r * 1.28, dry, 8)
