class_name CatArc
extends RefCounted
## One way through the air. Up and down it follows gravity. Sideways the speed is even, or it starts late when the cat first has to rise along a wall.

const G := 16.0                  ## stronger than on Earth, because a true 9.8 looks slow at this size. A jump of 1 m takes 0.46 s
const BALL := 0.07               ## radius of the ball that is moved along the way to see if it is free
const BALL_UP := 0.10            ## its centre above the paws
const STEP := 0.1                ## metres from ball to ball. Less than the ball is wide, so a thin board cannot slip between two of them

var from := Vector3.ZERO
var to := Vector3.ZERO
var time := 0.0                  ## seconds in the air
var height := 0.0                ## highest point above from
var late := 1.0                  ## 1 = even speed sideways, more = rise first and cross later
var rise := 0.0                  ## upward speed at the start


## clear: how much higher than the higher end the way goes.
static func make(a: Vector3, b: Vector3, clear: float, late_by := 1.0) -> CatArc:
	var c := CatArc.new()
	c.from = a
	c.to = b
	c.late = late_by
	c.height = maxf(b.y - a.y, 0.0) + clear
	c.rise = sqrt(2.0 * G * c.height)
	c.time = c.rise / G + sqrt(2.0 * (c.height - (b.y - a.y)) / G)
	return c


func share(t: float) -> float:
	return pow(clampf(t / time, 0.0, 1.0), late)


func at(t: float) -> Vector3:
	var s := share(t)
	return Vector3(lerpf(from.x, to.x, s), from.y + rise * t - 0.5 * G * t * t, lerpf(from.z, to.z, s))


func velocity(t: float) -> Vector3:
	var k := late * pow(clampf(t / time, 0.0, 1.0), late - 1.0) / time
	return Vector3((to.x - from.x) * k, rise - G * t, (to.z - from.z) * k)


## Is the way free? ball: a query with a ball of radius BALL. Its exclude list names the things that may be touched.
func is_free(space: PhysicsDirectSpaceState3D, ball: PhysicsShapeQueryParameters3D) -> bool:
	var t := 0.0
	while true:                      # even steps along the way, not in time: at the start of a high jump the cat is fast
		var v := velocity(t).length()
		t += (sqrt(v * v + 2.0 * G * STEP) - v) / G
		if t >= time: return true
		ball.transform.origin = at(t) + Vector3.UP * BALL_UP
		if not space.intersect_shape(ball, 1).is_empty(): return false
	return true
