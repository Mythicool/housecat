extends RefCounted
## The climbing tree beside the mouse ground. Pale fibres catch the light
## on one lip of each old furrow where a claw has pulled down the bark.


static func make(root: Node3D, garden: Garden) -> void:
	var trees := (garden.get_node(^"BareTree1") as MultiMeshInstance3D).multimesh
	var tree := trees.get_instance_transform(0)
	var v: PackedVector3Array = trees.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	# Garden._branch builds the leader last. Walk back by whole ten-sided
	# rings (the seam is doubled) to the one below the base of the trunk.
	const STRIDE := 11
	var base := v.size() - STRIDE
	while base >= 0 and v[base].y > 0.0: base -= STRIDE
	if base < 0 or base + 4 * STRIDE > v.size(): return
	var ring: PackedVector3Array = tree * v.slice(base + 2 * STRIDE, base + 4 * STRIDE)
	var near := -INF
	var face := 0
	for i in STRIDE - 1:
		var towards := (ring[i + 1] - ring[i]).cross(ring[i + STRIDE] - ring[i]).normalized()
		var score := towards.dot(Vector3(-0.13, 0.0, -1.0))
		if score > near:
			near = score
			face = i
	var k := Kit.new()
	var cuts := Kit.Buf.new()
	k._bufs[Garden.mat(&"", Color.WHITE, 0.0)] = cuts
	# The second paw landed lower, a little way around the bend.
	for paw in 2:
		var i := (face + paw) % (STRIDE - 1)
		_score(cuts, ring[i], ring[i + STRIDE], ring[i + STRIDE + 1], ring[i + 1], paw)
	k.build(root, "BarkScars", Kit.HERE, false)


static func _score(buf: Kit.Buf, a: Vector3, b: Vector3, c: Vector3, d: Vector3, paw: int) -> void:
	var along := (b - a).normalized()
	var normal := (d - a).cross(along).normalized()
	var tangent := Vector4(along.x, along.y, along.z, 1.0)
	var heart := Color("c18c57") if paw == 0 else Color("93704f")
	var shadow := Color("39291f")
	var offsets := Vector4(-1.0, -0.55, 0.44, 1.0)
	var shades := PackedColorArray([shadow, shadow, heart, heart.darkened(0.25)])
	for claw in 4 - paw:
		var phase := 5.2 * paw + 2.04 * claw
		var root := 0.10 + 0.055 * cos(phase) - 0.036 * paw
		var top := 0.71 + 0.12 * sin(phase - 1.2) - 0.23 * paw
		var centre := 0.33 + claw * 0.132 - paw * 0.10
		for j in 17:
			var t := j / 16.0
			var y := lerpf(root, top, t)
			var bow := (0.070 - 0.035 * paw) * sin(PI * t)
			var x := centre + bow + 0.014 * cos(t * 9.0 + phase) + 0.004 * sin(j * 2.5)
			var taper := 0.035 + sin(t * PI)
			var w := taper * (0.022 + 0.005 * cos(phase + 1.9 * j))
			var peel := pow(maxf(0.0, cos(phase + 1.32 * j)), 4.0) * taper
			shades[2] = heart.lerp(Color("edd0a0"), peel * 0.85)
			offsets.w = 1.0 + peel
			var row := buf.v.size()
			for col in 4:
				var u: float = x + w * offsets[col]
				# Same diagonal as Kit.tube. Keep the incisions just above
				# the bark, lifting an occasional torn sliver on the right.
				var side := b if y > u else d
				var p := a * (1.0 - maxf(u, y)) + c * minf(u, y) + side * absf(y - u)
				var lift := 0.00075 + (peel * 0.003 if col == 3 else 0.0)
				buf.v.append(p + normal * lift)
				buf.n.append(normal)
				buf.t.append(tangent)
				buf.uv.append(Vector2(u, y))
				buf.c.append(shades[col])
				if j > 0 and col > 0:
					var s := row + col - 1
					buf.tri.append(Vector3(s - 4, s, s + 1))
					buf.tri.append(Vector3(s - 4, s + 1, s - 3))
