extends RefCounted
## Garden bench. Local -Z faces the deck. The back slats sit against
## the fronts of the raked uprights, with room for snow on the top rail.

const L := 1.24
const STUD := [[0.010, -0.001], [0.010, 0.001], [0.007, 0.003], [0.0, 0.004]]


static func make(root: Node3D, at: Transform3D) -> void:
	var k := Kit.new()
	k.frame = at
	var w := Garden.mat(&"oak", Color(0.56, 0.47, 0.39), 0.55)
	w.set_shader_parameter("fence_oak", true)
	for i in 4:
		k.box(Vector3(L, 0.022, 0.092), Vector3(0, 0.425, -0.085 - i * 0.104), w, 0.005)

	# Scalloped apron under the front edge, deeper at the mortises.
	k.tint = Color("dfd5cb")
	k.extrude([[-0.56, 0.415], [0.56, 0.415], [0.56, 0.334], [0.50, 0.334],
		[0.46, 0.350], [0.39, 0.360], [-0.39, 0.360], [-0.46, 0.350],
		[-0.50, 0.334], [-0.56, 0.334]], 0.034, Kit.put(0, 0, -0.415), w, 0.004)
	for side: float in [-1.0, 1.0]:
		var x := side * (L * 0.5 - 0.04)
		k.tint = Color("eee9e5")
		k.box(Vector3(0.055, 0.87, 0.055), Kit.put(x, 0.43, 0.025, 0, 9.0), w, 0.005)
		k.box(Vector3(0.055, 0.62, 0.055), Vector3(x, 0.31, -0.415), w, 0.005)
		k.box(Vector3(0.040, 0.060, 0.44), Vector3(x, 0.385, -0.20), w)
		# The arm sweeps down into the post, with a rounded hand-worn nose.
		k.tint = Color.WHITE
		k.extrude([[-0.465, 0.635], [-0.460, 0.642], [-0.447, 0.645],
			[0.055, 0.645], [0.055, 0.619], [-0.298, 0.619], [-0.344, 0.613],
			[-0.371, 0.601], [-0.390, 0.579], [-0.407, 0.579], [-0.407, 0.617],
			[-0.448, 0.617], [-0.461, 0.624]], 0.070, Kit.put(x, 0, 0, -90.0), w, 0.004)
		# Dark end grain of the side rail peeks through the front post.
		k.tint = Color("baa89c")
		k.box(Vector3(0.027, 0.037, 0.011), Vector3(x, 0.385, -0.442), w, 0.002)
		k.tint = Color("76736a66")
		k.lathe(STUD, Kit.put(x, 0.385, -0.447, 0, -90.0), w, 0.0, 8)
		k.lathe(STUD, Kit.put(x + side * 0.027, 0.385, -0.415, 0, 0, -90.0 * side), w, 0.0, 8)

	for i in 3:
		var board := Kit.put(0, 0.56 + i * 0.115, 0.015 + i * 0.019, 0, 9.0)
		k.tint = Color("f1eae5") if i == 1 else Color.WHITE
		if i < 2:
			k.box(Vector3(L - 0.03, 0.085, 0.022), board, w, 0.004)
		else:
			k.extrude([[-0.611, -0.022], [-0.602, -0.039], [-0.580, -0.044],
				[-0.38, -0.036], [0.0, -0.049], [0.38, -0.036], [0.580, -0.044],
				[0.602, -0.039], [0.611, -0.022], [0.611, 0.035], [0.597, 0.054],
				[-0.597, 0.054], [-0.611, 0.035]], 0.028, board, w, 0.004)
		# Vertex alpha selects weathered iron on the same opaque oak surface.
		k.tint = Color("76736a66")
		for side: float in [-1.0, 1.0]:
			k.lathe(STUD, board * Kit.put(side * 0.58, 0, -0.014 if i == 2 else -0.011, 0, -90.0), w, 0.0, 8)
	k.build(root, "Bench")

	var s := Kit.new()
	s.frame = at
	var snow := PorchMake.snow()
	PorchMake.cushion(s, Vector3(L - 0.02, 0.125, 0.43), Kit.put(0, 0.434, -0.235), snow, 4.0)
	PorchMake.cushion(s, Vector3(L - 0.04, 0.060, 0.075), Kit.put(0, 0.842, 0.066), snow, 9.0)
	# A wind-scoured handrest and small catches on the two slat lips.
	PorchMake.cushion(s, Vector3(0.089, 0.051, 0.493), Kit.put(-0.58, 0.643, -0.207), snow, -5.0)
	PorchMake.cushion(s, Vector3(0.087, 0.047, 0.385), Kit.put(0.58, 0.643, -0.154), snow, 5.0)
	PorchMake.cushion(s, Vector3(0.31, 0.014, 0.025), Kit.put(0.31, 0.601, 0.022), snow, 7.0)
	PorchMake.cushion(s, Vector3(0.22, 0.011, 0.024), Kit.put(-0.36, 0.716, 0.041), snow, 2.0)
	s.build(root, "BenchSnow").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Kit.solid(root, Vector3(L, 0.14, 0.44), at * Kit.put(0, 0.46, -0.235), &"snow", null, World.L_WORLD).name = "BenchSeat"
	Kit.solid(root, Vector3(L, 0.50, 0.05), at * Kit.put(0, 0.64, 0.035, 0, -9.0), &"wood", null, World.L_WORLD).name = "BenchBack"
	for x: float in [-1.0, 1.0]: Kit.solid(root, Vector3(0.07, 0.66, 0.48), at * Kit.put(x * (L * 0.5 - 0.04), 0.33, -0.215), &"wood", null, World.L_WORLD).name = "BenchSide"
