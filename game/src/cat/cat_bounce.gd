class_name CatBounce
extends RefCounted
## Everything soft is a trampoline. A body with the metadata "bounce" throws the cat up again when the jump key is held at the moment of the landing, or when it falls onto it without bones.
## The number says how good it is: 1.0 a real bed, 0.8 to 0.95 a sofa or an armchair, less a cushion or the bed of the cat.

const LEAST := 3.8               ## metres per second upwards
const MOST := 7.2                ## that is 1.6 m
const GAIN := 1.05
const EXTRA := 0.8
const ROW := 0.3                 ## and this much more for every bounce in a row
const POINTS := [15, 25, 35]
const FUN := 0.65                ## from here on it is a trampoline: the jump key bounces, unless the player looks straight at another place


static func of(what: Variant) -> float:                 # also for a floor that is gone meanwhile
	if not is_instance_valid(what): return 0.0
	if what is Prop: return 0.8 if (what as Prop).kind == &"cushion" else 0.0
	return float(what.get_meta("bounce")) if what.has_meta("bounce") else 0.0


## bed, sofa or cushion: the name for others.
static func name_of(much: float) -> StringName: return &"bed" if much > 0.97 else (&"sofa" if much > 0.82 else &"cushion")


static func up(fall: float, much: float, row: int) -> float:
	return clampf(fall * GAIN + EXTRA + ROW * row, LEAST, MOST) * lerpf(0.5, 1.0, minf(much, 1.0))


## What lies beside it jumps too.
static func shake(at: Vector3, speed: float) -> void:
	for p in Props.near(at, 0.8):
		if p.carried or p.is_broken or absf(p.global_position.y - at.y) > 0.3: continue
		var near := 1.0 - 0.6 * p.center().distance_to(at) / 0.8
		p.shove(p.center() + Vector3(0.01, 0.0, 0.01), Vector3.UP * p.mass * clampf(speed * 0.28, 0.8, 1.9) * near)
