extends RefCounted
## The way of the nozzle over the sky, in seconds since things fall up. The shaders get the same knots (tell), so what they draw and what pushes the cat are the same wind.
##   Way.at(t)      where it is        Way.speed(t)      Way.crack(t)      the crack below it, -1 = it is above boards
##   Way.lean(t, y) the middle of the column at this height: down there the wind comes later

const LONG := 25.0
const SKY := 24.0
## x, z, second. Along the first crack from west to east, over to the crack of the records, back along it, across the hall, and along the crack of the dunes.
const KNOTS: Array[Vector3] = [Vector3(27.0, -3.2, -3.0), Vector3(33.4, -3.2, 0.0), Vector3(46.2, -3.2, 6.5), Vector3(47.8, 6.4, 9.0), Vector3(42.4, 6.4, 11.4), Vector3(42.4, 6.4, 13.8), Vector3(35.4, 6.4, 16.2), Vector3(30.6, -22.4, 20.4), Vector3(42.6, -22.4, 25.0)]
const SNAG := Vector2(11.4, 13.8)          ## here a sock is stuck
const LAG := 0.9                 ## seconds that the foot of the column is behind
const CRACKS := {0: -3.2, 2: 6.4, 1: -22.4}


static func at(t: float) -> Vector3:
	t = clampf(t, KNOTS[0].z, LONG)
	for i in KNOTS.size() - 1:
		var b := KNOTS[i + 1]
		if t > b.z: continue
		var a := KNOTS[i]
		var p := a.lerp(b, (t - a.z) / (b.z - a.z))
		return Vector3(p.x, SKY, p.y)
	return Vector3(KNOTS[-1].x, SKY, KNOTS[-1].y)


static func speed(t: float) -> Vector3: return (at(t + 0.1) - at(t - 0.1)) / 0.2


static func lean(t: float, y: float) -> Vector3:
	var p := at(t - LAG * (1.0 - clampf(y / SKY, 0.0, 1.0)))
	return Vector3(p.x, y, p.z)


static func crack(t: float) -> int:
	var p := at(t)
	for i: int in CRACKS: if absf(p.z - float(CRACKS[i])) < 0.35: return i
	return -1


## 0 .. 1 how hard it pulls. Below zero while the sock is stuck: then everything sinks.
static func pulls(t: float) -> float:
	if t < 0.0 or t > LONG: return 0.0
	if t > SNAG.x and t < SNAG.y: return lerpf(1.0, -0.45, smoothstep(0.0, 0.35, t - SNAG.x))
	var after := 1.0 + 0.35 * exp(-(t - SNAG.y) * 1.2) if t >= SNAG.y else 1.0          # what was held back comes at once
	return smoothstep(0.0, 1.6, t) * after


## The height at which things rattle along: under the boards, and lower where a beam crosses.
static func top(x: float) -> float:
	var off := absf(fposmod(x - 18.0, 6.0) - 3.0)
	return lerpf(20.9, 23.3, smoothstep(0.7, 1.5, off))


static func tell(m: ShaderMaterial) -> void:
	var k := PackedVector3Array(KNOTS)
	m.set_shader_parameter("knots", k)
