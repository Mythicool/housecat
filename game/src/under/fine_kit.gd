extends Kit
## A Kit that draws round things with more corners. The shapes of the house are drawn for things of a hand's size: a cup with 22 corners is round at 9 cm, and a bucket with 22 corners at one metre.

var times := 10.0


func _corners(radius: float, sides: int) -> int:
	if sides > 0 and sides <= 8: return sides          # a nut has six corners on purpose
	return clampi(maxi(sides, int(sqrt(radius * times) * 92.0)), 12, 120)


func lathe(profile: Array, at: Variant, mat: Variant, round := 0.0015, sides := 0) -> void:
	var far := 0.0
	for p: Variant in profile: far = maxf(far, float(p[0]))
	super.lathe(profile, at, mat, round, _corners(far, sides))


func sphere(radius: Variant, at: Variant, mat: Variant, sides := 0) -> void:
	var r: Vector3 = radius if radius is Vector3 else Vector3.ONE * float(radius)
	super.sphere(radius, at, mat, mini(_corners(r[r.max_axis_index()], sides), 72) & ~1)


func tube(points: Array, radius: Variant, at: Variant, mat: Variant, smooth := true, cap := 1, sides := 0) -> void:
	var thick := float(radius) if radius is float or radius is int else float((Array(radius)).max())
	super.tube(points, radius, at, mat, smooth, cap, clampi(_corners(thick, sides), 8, 40))
