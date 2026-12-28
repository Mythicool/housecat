extends RefCounted
## The grey cat on the fourth shelf. All dimensions below are millimetres
## in the original statuette, before it grows to the size of the cliffs.

const SLIP := Color("ece3ce")
const PEWTER := Color("85878c")
const STRIPE := Color("434957")
const INK := Color("192539")
const GOLD := Color("da9e44")


static func draw(k: Kit, glaze: Material) -> void:
	var mm := Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3.ZERO)
	k.frame = mm
	var oval := Transform3D(Basis.from_scale(Vector3(1, 1, 1.25)), Vector3.ZERO)
	k.tint = SLIP
	k.lathe([[0, 0], [22, 0], [23, 1], [23, 3], [20, 5], [0, 5]], oval, glaze, 0, 28)
	k.tint = GOLD
	k.lathe([[23.1, 1.3], [23.1, 2.5]], oval, glaze, 0, 28)
	# Haunches, bib and paired white socks.
	k.tint = PEWTER
	k.sphere(Vector3(17, 22, 17), Vector3(0, 25, 4), glaze, 18)
	k.tint = SLIP
	k.sphere(Vector3(11, 15, 8), Vector3(0, 29, -7), glaze, 14)
	for s: float in [-1.0, 1.0]:
		k.tint = PEWTER
		k.sphere(Vector3(8, 11, 11), Vector3(s * 11, 14, 4), glaze, 12)
		k.tube([Vector3(s * 8, 31, -7), Vector3(s * 7, 21, -11), Vector3(s * 6, 9, -14)], [5.3, 4.4, 4], Kit.HERE, glaze, false, 0, 10)
		k.tint = SLIP
		k.sphere(Vector3(5.4, 5, 7), Vector3(s * 6, 8, -16), glaze, 12)
	# Curled around the foot, tipped in white.
	var tail := [Vector3(-3, 14, 15), Vector3(-14, 11, 15), Vector3(-20, 9, 3),
		Vector3(-20, 9, -8), Vector3(-15, 12, -17), Vector3(-11, 16, -18)]
	k.tint = PEWTER
	k.tube(tail, [5, 5, 4.6, 4.3, 4, 3], Kit.HERE, glaze, true, 0, 8)
	k.tint = SLIP
	k.sphere(3.5, tail.back(), glaze, 10)
	k.tint = Color("1e5067")
	k.lathe([[0, 0], [13, 0], [13.6, 0.6], [13.6, 3.6], [13, 4.2], [0, 4.2]], Vector3(0, 36, -2), glaze, 0, 24)
	k.tint = GOLD
	k.sphere(3.6, Vector3(0, 35, -16), glaze, 12)
	k.tint = INK
	k.sphere(0.95, Vector3(0, 34, -19.2), glaze, 8)
	# One ear cocked toward the approaching paw.
	k.frame = mm * Kit.put(0, 54, -7, 0, 0, -7)
	k.tint = PEWTER
	k.sphere(Vector3(20, 17.5, 16.8), Vector3.ZERO, glaze, 24)
	for s: float in [-1.0, 1.0]:
		k.tint = PEWTER
		k.extrude([Vector2(s * 3, 12), Vector2(s * 17, 25), Vector2(s * 18, 5)], 10, Kit.HERE, glaze, 1.2)
		k.tint = Color("d09080")
		k.extrude([Vector2(s * 8, 13), Vector2(s * 15.6, 21), Vector2(s * 16, 9)], 1, Vector3(0, 0, -5), glaze, 0.25)
		k.tint = SLIP
		k.sphere(Vector3(6.8, 5.4, 4), Vector3(s * 4.4, -5.6, -13.2), glaze, 14)
		k.tint = STRIPE
		k.tube([Vector3(s * 17.6, -1.6, -7.6), Vector3(s * 13.4, -3.2, -11.9)], [2.0, 0.6], Kit.HERE, glaze, false, 1, 6)
		k.tint = GOLD
		k.sphere(Vector3(4, 4.5, 2.3), Vector3(s * 8.1, 2.2, -14.4), glaze, 14)
		k.tint = INK
		k.sphere(Vector3(1.8, 3.5, 1), Vector3(s * 7.7, 2.2, -16.1), glaze, 12)
		k.tint = Color.WHITE
		k.sphere(0.82, Vector3(s * 7.7 + 0.65, 3.4, -16.95), glaze, 8)
	k.tint = STRIPE
	for j in range(-1, 2):
		var x := j * 5.2
		k.tube([Vector3(x, 17 - absf(x) * 0.13, -3), Vector3(x, 13, -10.7 + absf(x) * 0.13),
			Vector3(x * 0.72, 7.7 + absf(x) * 0.28, -15 + absf(x) * 0.2)], [1.4, 1.8, 0.6], Kit.HERE, glaze, true, 0, 6)
	k.tint = Color("723a40")
	k.extrude([Vector2(-3.1, -2), Vector2(3.1, -2), Vector2(0, -5.1)], 2.1, Vector3(0, 0, -16.5), glaze, 0.45)
	k.frame = Kit.HERE
	k.tint = Color.WHITE
