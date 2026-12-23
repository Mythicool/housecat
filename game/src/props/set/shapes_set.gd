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
			k.sphere(r, Vector3(0, r, 0), Mats.of("glass", Color(0.95, 0.98, 1.0)) if clear else Mats.of("gloss" if o.get("shiny", true) else "plastic", c), 22)
			if clear: k.sphere(Vector3(r, r * 0.30, r) * 0.86, Vector3(0, r * 0.42, 0), Mats.of("plaster", Color(0.97, 0.98, 1.0)), 16)        # a little snow inside
			k.cylinder(r * 0.24, r * 0.20, Vector3(0, r * 1.93, 0), gold, 0.0008)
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
					if side > 0.0: k.quad(hub, q, p, p, gold)
					else: k.quad(hub, p, q, q, gold)
			k.lathe([[0.012, 0.0], [0.010, 0.05], [0.004, 0.072]], Kit.HERE, gold)
		_: return false
	return true
