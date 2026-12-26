class_name PropShapesSet
extends RefCounted
## Looks of the loose things that belong to the set pieces. Origin: middle of the underside.


static func build(k: Kit, kind: StringName, o: Dictionary) -> bool:
	match kind:
		&"bauble":
			var r: float = o.get("size", 0.032)
			var c: Color = o.get("color", Color(0.62, 0.035, 0.03))
			var clear: bool = o.get("clear", false)
			var gold := Mats.of("brass", Color(0.95, 0.86, 0.62))
			if clear:
				k.sphere(r, Vector3(0, r, 0), Mats.of("glass", Color(0.95, 0.98, 1.0)), 22)
				_snow_globe(k, r, gold)
			else:
				_gilded_ball(k, r, Mats.of("gloss" if o.get("shiny", true) else "plastic", c), gold)
			# Rolled edge and pressed shoulder under the original wire loop.
			k.lathe([[r * 0.26, r * 1.940], [r * 0.26, r * 1.992], [r * 0.219, r * 2.003],
				[r * 0.219, r * 2.108], [r * 0.177, r * 2.14], [0, r * 2.14]], Kit.HERE, gold, 0, 12)
			k.tube([Vector3(-0.0030, r * 2.12, 0), Vector3(-0.0036, r * 2.12 + 0.006, 0), Vector3(0, r * 2.12 + 0.009, 0), Vector3(0.0036, r * 2.12 + 0.006, 0), Vector3(0.0030, r * 2.12, 0)], 0.0006, Kit.HERE, gold, true, 0, 5)
		&"tree_star":
			var gold := Mats.of("brass", Color(1.0, 0.90, 0.62))
			var mid := Vector3(0, 0.125, 0)
			for side: float in [-1.0, 1.0]:                       # five points, folded along the middle like a paper star
				var hub := mid + Vector3(0, 0, side * 0.018)
				for i in 10:
					var a := PI * 0.5 + TAU * i / 10.0
					var b := a + TAU / 10.0
					var p := mid + Vector3(cos(a), sin(a), 0) * (0.088 if i % 2 == 0 else 0.036)
					var q := mid + Vector3(cos(b), sin(b), 0) * (0.036 if i % 2 == 0 else 0.088)
					if side > 0.0: _fold(k, hub, q, p, gold)
					else: _fold(k, hub, p, q, gold)
			# The star's lower notch starts at 89 mm. Run the ferrule inside it.
			k.lathe([[0.012, 0.0], [0.012, 0.007], [0.011, 0.008], [0.010, 0.05],
				[0.007, 0.066], [0.007, 0.069], [0.005, 0.071], [0.004, 0.081],
				[0.0047, 0.082], [0.0047, 0.085], [0.003, 0.087], [0.003, 0.099]], Kit.HERE, gold, 0, 12)
		_: return false
	return true


## A lightly pressed triangular panel. Keep the points and crease lines of
## the original folded sheet, including the centre used for the collision hull.
static func _fold(k: Kit, hub: Vector3, left: Vector3, right: Vector3, gold: Material) -> void:
	var centre := (hub + left + right) / 3.0
	var inset := Vector3(0, 0, -signf(hub.z) * 0.0011)
	var p := hub.lerp(centre, 0.16) + inset
	var q := left.lerp(centre, 0.16) + inset
	var r := right.lerp(centre, 0.16) + inset
	k.quad(hub, left, q, p, gold)
	k.quad(left, right, r, q, gold)
	k.quad(right, hub, p, r, gold)
	k.tint = Color("f5cd99")
	k.quad(p, q, r, r, gold)
	k.tint = Color.WHITE


## The bands subdivide the existing 22-sided meridian. All the pole and
## equator vertices stay where they were so a loose bauble rolls as before.
static func _gilded_ball(k: Kit, r: float, body: Material, gold: Material) -> void:
	var profile := []
	for i in 12:
		var angle := PI * i / 11.0
		profile.append(Vector2(sin(angle), -cos(angle)) * r)
	var mid := Vector3.UP * r
	# Two fine gilt lines around a band of small four-pointed stars.
	for i in [6, 4]:
		var a: Vector2 = profile[i]
		var b: Vector2 = profile[i + 1]
		var t := 0.70 if i == 4 else 0.20
		profile.insert(i + 1, a.lerp(b, t))
		profile.insert(i + 2, a.lerp(b, t + 0.10))
	k.lathe(profile.slice(0, 6), mid, body, 0, 22)
	k.lathe(profile.slice(5, 7), mid, gold, 0, 22)
	k.lathe(profile.slice(6, 10), mid, body, 0, 22)
	k.lathe(profile.slice(9, 11), mid, gold, 0, 22)
	k.lathe(profile.slice(10), mid, body, 0, 22)
	for i in 11:
		var theta := (4 * i + 1) * PI / 22.0
		var axis := Vector3(cos(theta), 0, -sin(theta))
		var at := mid + axis * (r * cos(PI / 22.0) * cos(PI / 22.0) + 0.00006)
		var u := Vector3(-axis.z, 0, axis.x) * r
		var v := Vector3.UP * r
		var l := at - u * 0.031
		var h := at + u * 0.031
		k.quad(at + v * 0.130, l + v * 0.031, at, h + v * 0.031, gold)
		k.quad(at - v * 0.130, h - v * 0.031, at, l - v * 0.031, gold)
		k.quad(at - u * 0.103, l - v * 0.031, at, l + v * 0.031, gold)
		k.quad(at + u * 0.103, h + v * 0.031, at, h - v * 0.031, gold)


## A painted village in the clear ornaments. Keep the snow below the
## widest part of the glass and follow its inner curve down to the pole.
static func _snow_globe(k: Kit, r: float, gold: Material) -> void:
	var old := k.frame
	k.frame = old * Transform3D(Basis.from_scale(Vector3.ONE * r), Vector3.ZERO)
	var paint := Mats.of("plaster", Color(0.97, 0.98, 1.0))
	k.lathe([[0, 0.045], [0.36, 0.12], [0.64, 0.30], [0.77, 0.48], [0.73, 0.53],
		[0.46, 0.57], [0, 0.55]], Kit.HERE, paint, 0, 18)
	for side: float in [-1, 1]:
		var foot := Vector3(0.468 * side, 0.511, 0.13 * side)
		var h := 0.89 if side < 0.0 else 0.69
		k.tint = Color("245449")
		k.lathe([[0.076, 0], [0.076, 0.13], [0.203, 0.13], [0.121, h * 0.5],
			[0.163, h * 0.5], [0.066, h * 0.8]], foot, paint, 0, 7)
		k.tint = Color.WHITE
		k.lathe([[0.095, h * 0.70], [0.125, h * 0.70], [0, h]], foot, paint, 0, 7)
		k.lathe([[0.124, h * 0.5], [0.164, h * 0.5], [0.139, h * 0.59]], foot, paint, 0, 7)
	k.tint = Color("a2352d")
	k.extrude([[-0.227, 0.535], [0.227, 0.535], [0.227, 0.907], [0, 1.071], [-0.227, 0.907]], 0.41, Kit.HERE, paint, 0)
	k.box(Vector3(0.074, 0.27, 0.071), Vector3(0.137, 1.027, -0.082), paint, 0)
	k.tint = Color.WHITE
	k.box(Vector3(0.092, 0.029, 0.092), Vector3(0.137, 1.157, -0.082), paint, 0)
	for side: float in [-1.0, 1.0]:
		k.box(Vector3(0.368, 0.055, 0.508), Kit.put(0.135 * side, 0.976, 0, 0, 0, -side * 38.0), paint, 0)
		# White window frames and four gilded panes on each face.
		for face: Vector3 in [Vector3.BACK * side, Vector3.RIGHT * side]:
			var at := Vector3(0.086, 0.744, 0.211 * side) if face.z != 0.0 else Vector3(0.234 * side, 0.744, 0)
			var s := Vector3.UP.cross(face)
			var u := s * 0.074
			var v := Vector3.UP * 0.078
			k.quad(at - u + v, at + u + v, at + u - v, at - u - v, paint)
			for i in 4:
				var x := at + face * 0.003 + s * (0.032 if i % 2 else -0.032)
				x.y += 0.034 if i >= 2 else -0.034
				k.quad(x - u * 0.36 + v * 0.36, x + u * 0.36 + v * 0.36,
						x + u * 0.36 - v * 0.36, x - u * 0.36 - v * 0.36, gold)
		k.tint = Color("46302b")
		k.box(Vector3(0.101, 0.211, 0.014), Vector3(-0.103, 0.654, 0.207 * side), paint, 0)
		k.tint = Color.WHITE
	k.frame = old
