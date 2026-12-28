extends RefCounted
## The winding of the giant red ball: nine bands of three strands, each pressed into the one below it, and short loops of wool that stand off the outer ones.
## It is drawn at the size of a ball in the house, ball.gd makes it big. The bands run as on the small ball there (PropShapesLiving._yarn), with many more points, because down here a paw stands right beside it.

const MID := Vector3(0, 0.038, 0)
const ACROSS := 18                   ## points over one band ..
const AROUND := 72                   ## .. and along it
const LOOPS := 40                    ## short ones on each of the outer bands
const OUTER := 5                     ## the first band that has them
const LOW := Vector3(-0.038555, -0.00058, -0.038024)          ## the box that the small ball fills, so the body of a big one fits both
const HIGH := Vector3(0.038555, 0.076621, 0.038502)
const POLES: Array[Vector3] = [Vector3(-0.28, 0.87, 0.42), Vector3(0.15, 0.25, 0.96), Vector3(0.59, -0.74, 0.33),
	Vector3(0.24, 0.96, -0.16), Vector3(-0.52, 0.31, 0.81), Vector3(0.57, 0.48, 0.76),
	Vector3(0.18, -0.89, 0.41), Vector3(0.83, 0.3, -0.47), Vector3(0.94, -0.36, 0.02)]          ## a band runs around each of these


static func draw(k: Kit, dye: Color, wool: Material, lint: Material) -> void:
	k.tint = dye.darkened(0.16)
	# the two ends of the core lie at its sides, below the last band
	k.sphere(0.03668, Kit.put(0, MID.y, 0, 0, 90), wool, 48)
	var core: Kit.Buf = k._bufs[wool]
	for i in core.uv.size():
		core.uv[i] = Vector2(-core.uv[i].y * 273.0, core.uv[i].x)
		var along := core.t[i]
		var side := core.n[i].cross(Vector3(along.x, along.y, along.z)).normalized()
		core.t[i] = Vector4(side.x, side.y, side.z, 1)
	for layer in POLES.size(): _band(k, layer, dye, wool, lint)
	_fit(k)


static func _band(k: Kit, layer: int, dye: Color, wool: Material, lint: Material) -> void:
	var axis := POLES[layer].normalized()
	var a := axis.cross(Vector3.UP).normalized()
	var b := axis.cross(a)
	var phase := layer * 2.17
	var wind := func(u: float, v: float) -> Vector3:
		var t := TAU * v + phase
		var side := (u - 0.5) * (0.355 + 0.013 * cos(t * 2.0 + phase)) + 0.017 * sin(2.0 * t + phase)
		var radial := (a * cos(t) + b * sin(t)) * cos(side) + axis * sin(side)
		var cover := 0.0          # a later band lies on it here
		for j in range(layer + 1, POLES.size()):
			cover = maxf(cover, 1.0 - smoothstep(0.105, 0.237, absf(radial.dot(POLES[j].normalized()))))
		var ridge := 0.5 - 0.5 * cos(u * TAU * 3)
		var radius := 0.03750 + 0.00083 * ridge - 0.00132 * cover + layer * 0.000047 + 0.00013 * sin(3.0 * t + u * 4.0)
		if u == 0 or u == 1: radius = 0.03512          # the sides end below the core
		return MID + radial * radius
	k.tint = dye.lightened(0.023 * (1.0 + sin(phase))) if layer % 2 else dye.darkened(0.035 * (1.0 + cos(phase)))
	k._grid(ACROSS, AROUND, wind, k.frame, wool, Vector2.ZERO, Vector2(3, 0.2375), false)
	# the band closes: no seam in the light where its end meets its beginning
	var buf: Kit.Buf = k._bufs[wool]
	var start := buf.n.size() - (AROUND + 1) * (ACROSS + 1)
	for i in ACROSS + 1:
		var finish := start + AROUND * (ACROSS + 1) + i
		var n := (buf.n[start + i] + buf.n[finish]).normalized()
		buf.n[start + i] = n
		buf.n[finish] = n
	if layer >= OUTER: _flyaways(k, layer, dye, lint, wind)


## Short loops lift out of the outer strands and go back into the same band.
static func _flyaways(k: Kit, layer: int, dye: Color, lint: Material, wind: Callable) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1381 + layer
	for i in LOOPS:
		var u := ((i % 3) + rng.randf_range(0.32, 0.68)) / 3.0
		var v := (i + rng.randf()) / LOOPS
		var length := rng.randf_range(0.006, 0.018)
		var drift := rng.randf_range(-0.071, 0.071)
		var loft := rng.randf_range(0.00024, 0.00087)
		var loop := []
		for j in 6:
			var f := j / 5.0
			var p: Vector3 = wind.call(u + f * drift, v + length * f)
			var high := loft * sin(f * PI) if j > 0 and j < 5 else -0.00065
			loop.append(p + (p - MID).normalized() * high)
		k.tint = dye.lightened(rng.randf_range(0.045, 0.14))
		k.tube(loop, rng.randf_range(0.000039, 0.000084), Kit.HERE, lint, false, 0, 3)


static func _fit(k: Kit) -> void:
	var low := Vector3.INF
	var high := -Vector3.INF
	for buf: Kit.Buf in k._bufs.values():
		for p in buf.v:
			low = low.min(p)
			high = high.max(p)
	var grow := (HIGH - LOW) / (high - low)
	var fit := Transform3D(Basis.from_scale(grow), LOW - low * grow)
	for buf: Kit.Buf in k._bufs.values():
		buf.v = fit * buf.v
		for i in buf.n.size():
			buf.n[i] = (buf.n[i] / grow).normalized()
			var t := buf.t[i]
			var along := (Vector3(t.x, t.y, t.z) * grow).normalized()
			buf.t[i] = Vector4(along.x, along.y, along.z, t.w)
