class_name Spills
extends RefCounted
## Everything that runs out, pours out or crumbles. Spills.pour(kind, from, liters, velocity, by_cat, source).
## Liquids make a Puddle, everything else a heap of Grains. Both are in the group "mess" and have clean(share).

## colour, how thick (0 clear .. 1 milk), seconds until it is dry
const LIQUIDS := {
	&"water": [Color(0.5, 0.5, 0.5), 0.0, 170.0], &"tea": [Color(0.26, 0.10, 0.025), 0.62, 320.0], &"coffee": [Color(0.075, 0.032, 0.014), 0.86, 420.0], &"milk": [Color(0.94, 0.93, 0.89), 0.97, 420.0],
	&"suds": [Color(0.78, 0.86, 0.90), 0.30, 260.0],          # shampoo, washing-up liquid. Slick, see SoapSlide
	&"honey": [Color(0.66, 0.31, 0.03), 0.80, 900.0], &"wine": [Color(0.17, 0.010, 0.030), 0.85, 420.0], &"egg": [Color(0.93, 0.88, 0.66), 0.42, 600.0], &"soup": [Color(0.72, 0.30, 0.08), 0.92, 600.0],
}
const COUNT := {&"soil": 900, &"sugar": 900, &"flour": 700, &"rice": 1300, &"oats": 1000, &"cereal": 230, &"pasta": 170, &"beans": 260, &"lentils": 1300, &"corn": 420, &"nuts": 34, &"shells": 18, &"buttons": 44}
const WIDE := {&"soil": 0.20, &"flour": 0.24, &"sugar": 0.20, &"cereal": 0.24, &"pasta": 0.21, &"nuts": 0.26, &"shells": 0.26, &"buttons": 0.30}
## how high the heap below the grains is, compared with its radius. What is coarse has none
const BODY := {&"soil": 0.20, &"sugar": 0.13, &"flour": 0.12, &"rice": 0.12, &"oats": 0.13, &"lentils": 0.12}


static func pour(kind: StringName, from: Vector3, liters: float, v: Vector3, by_cat: bool, source: Node = null) -> void:
	if liters <= 0.0: return
	var ground := _ground(from)
	if LIQUIDS.has(kind): _wet(kind, from, ground, liters, v)
	else:
		Grains.heap(kind, from, int(COUNT.get(kind, 200)), float(WIDE.get(kind, 0.17)), 0.55, v, float(BODY.get(kind, 0.0)))
		Sfx.play(&"kibble" if kind != &"soil" else &"dig", ground.position)
	World.noise(ground.position, 0.22, &"spill", source)
	Bus.spilled.emit(kind, ground.position, liters, by_cat)
	if by_cat: Bus.mischief.emit(&"spilled", source, 6 if LIQUIDS.has(kind) else 9, ground.position)


static func _ground(from: Vector3) -> Dictionary:
	var h := World.ray(from + Vector3.UP * 0.03, from + Vector3.DOWN * 3.0)
	return h if not h.is_empty() else {"position": Vector3(from.x, 0.0, from.z), "collider": null}


static func _wet(kind: StringName, from: Vector3, ground: Dictionary, liters: float, v: Vector3) -> void:
	var at: Vector3 = ground.position
	var surf := World.surface(ground.collider)
	var soft := surf in [&"carpet", &"fabric"]
	var wide := sqrt(liters / 1000.0 / (0.0021 if not soft else 0.0060) / PI)          # a film of 2 mm, a carpet drinks more
	Sfx.play(&"spill" if liters > 0.08 else &"drop", at)
	Grains.burst(&"drops", at + Vector3.UP * 0.012, clampi(int(liters * 160.0), 6, 40), 1.1, (LIQUIDS[kind][0] as Color).lerp(Color.WHITE, 0.0 if LIQUIDS[kind][1] > 0.5 else 0.7))
	var p := _puddle(kind, at, surf)
	p.wet(liters)
	p.add(at, wide * 0.62, 0.0)
	if kind == &"egg": p.yolk(at)
	var way := Vector3(v.x, 0, v.z).limit_length(1.0)
	var lost := 0.0
	for i in 9:
		var a := randf() * TAU
		var q := at + (Vector3(cos(a), 0, sin(a)) + way * 0.8).normalized() * wide * randf_range(0.45, 1.05)
		var h := _ground(q + Vector3.UP * 0.02)
		if absf((h.position as Vector3).y - at.y) < 0.012: p.add(q, wide * randf_range(0.22, 0.46), randf_range(0.05, 0.6))
		elif (h.position as Vector3).y < at.y: lost += 1.0 / 9.0
	if lost > 0.2: _drip(kind, at, wide, liters * lost)


## What reaches the edge of a table runs down.
static func _drip(kind: StringName, at: Vector3, wide: float, liters: float) -> void:
	var edge := at
	for i in 24:
		var d := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 24.0)
		var q := at + d * wide * 0.8
		if (_ground(q + Vector3.UP * 0.02).position as Vector3).y < at.y - 0.05:
			edge = q
			break
	if edge == at: return
	for i in 5:
		await World.get_tree().create_timer(0.35 + i * 0.16).timeout
		if World.props == null: return
		var g := _ground(edge)
		if i == 0: _wet(kind, edge, g, liters * 0.7, Vector3.ZERO)
		else:
			Grains.burst(&"drops", (g.position as Vector3) + Vector3.UP * 0.01, 5, 0.7, (LIQUIDS[kind][0] as Color).lerp(Color.WHITE, 0.0 if LIQUIDS[kind][1] > 0.5 else 0.7))
			Sfx.play(&"drop", g.position)


## A puddle of the same kind close by gets bigger, else a new one begins.
static func _puddle(kind: StringName, at: Vector3, surf: StringName) -> Puddle:
	for n: Node in World.get_tree().get_nodes_in_group(&"mess"):
		if n is Puddle and (n as Puddle).kind == kind and (n as Puddle).global_position.distance_to(at) < 0.25: return n
	var p := Puddle.new()
	p.kind = kind
	World.props.add_child(p)
	p.begin(at, surf)
	if Uses.DRINKS.has(kind): Uses.Lick.new(p, &"drink")
	return p


## What a paw at this place gets on its sole: the kind, or nothing.
static func at_paw(p: Vector3) -> StringName:
	for n: Node in World.get_tree().get_nodes_in_group(&"mess"):
		if n is Puddle and (n as Puddle).covers(p): return (n as Puddle).kind
		if n is Grains and (n as Grains).kind in [&"soil", &"flour"] and (n as Node3D).global_position.distance_to(p) < 0.20 + absf((n as Node3D).global_position.y - p.y) * 0.0 and p.y < (n as Node3D).global_position.y + 0.02: return (n as Grains).kind
	return &""
