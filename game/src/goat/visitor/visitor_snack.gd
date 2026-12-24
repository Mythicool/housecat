class_name VisitorSnack
extends RefCounted
## A biscuit on a plate and a glass of milk on the coffee table, for him. They are real things: they can be eaten, spilled and thrown down.

const TABLE := Vector3(-1.24, 0.0, 1.20)
static var plate: Prop
static var glass: Prop
static var cookies: Array[Prop] = []


static func high() -> float: return LivingTables.COFFEE.y


static func serve() -> void:
	clear()
	var y := high() + 0.002
	plate = Props.make(&"plate", Transform3D(Basis(), TABLE + Vector3(-0.24, y, 0.16)), {"size": Vector3(0.17, 0.018, 0.17), "title": "his plate"})
	glass = Props.make(&"glass", Transform3D(Basis(), TABLE + Vector3(-0.42, y, 0.10)), {"holds": "milk", "title": "his milk"})
	cookies.clear()
	for i in 2: cookies.append(_cookie(plate.global_position + Vector3(0.022 * (i * 2 - 1), 0.012 + 0.010 * i, 0.012 * i)))


static func _cookie(at: Vector3) -> Prop:
	return Props.make(&"button", Transform3D(Basis(Vector3.UP, randf() * TAU), at), {"size": Vector3(0.068, 0.010, 0.068), "color": Color(0.66, 0.42, 0.20), "title": "biscuit"})


static func biscuit() -> bool: return _first() != null


static func _first() -> Prop:
	for c in cookies: if is_instance_valid(c) and not c.carried and not c.is_queued_for_deletion() and absf(c.global_position.y - high()) < 0.12: return c
	return null


static func biscuit_at() -> Vector3:
	var c := _first()
	return c.global_position if c else TABLE + Vector3.UP * high()


static func eat_one() -> void:
	var c := _first()
	if c == null: return
	Grains.burst(&"crumbs", c.global_position + Vector3.UP * 0.02, 8, 0.4)
	Secrets.away(c)


static func clear() -> void:
	for p: Variant in [plate, glass] + cookies: if is_instance_valid(p): Secrets.away(p)
	cookies.clear()
	plate = null
	glass = null
