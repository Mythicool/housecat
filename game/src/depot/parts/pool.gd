extends Node3D
## A shallow solid bed under a deep loose surface. A submerged cat swims
## on a short ride, with free steering and a jump out at any time.

const Depot := preload("res://src/depot/depot.gd")
const Steel := preload("res://src/depot/steel.gd")
const Foam := preload("res://src/depot/pool/foam.gd")
const ORDER := 31
const CENTRE := Vector3(-12.5, 0, -9)
const AT := Depot.MIDDLE + CENTRE
const LEVEL := 1.2
const RADIUS := 2.83

var depot: Node3D
var foam: Foam
var clinging := 0
var swimming := false
var _exit := 0.0
var _time := 0.0
var _high := 0.0
var _rain := 0.0
var _shook := 0.0
var _patch := Vector3.INF


func build(of: Node3D) -> void:
	depot = of
	var blue := Steel.paint(Steel.BLUE)
	var metal := Steel.bare()
	var yellow := Steel.paint(Steel.YELLOW)
	var stripes := Steel.stripes()
	var glow := Steel.screen(Color("ffb343"), 2.0)
	var pale := Steel.paint(Color("eae8d0"))
	var boxes := []
	for i in 36:
		var a := TAU * i / 36.0
		var p := CENTRE + Vector3(sin(a), 0, cos(a)) * 2.94
		boxes.append([Vector3(0.54, 1.4, 0.22), Transform3D(Basis(Vector3.UP, a), p + Vector3.UP * 0.7)])
	for i in 5:
		var p := Vector3(-16.25, minf(8.2, 2.8 + i * 1.4) - 0.068, -9.0 + (2 - i) * 0.87)
		boxes.append([Vector3(1.15, 0.136, 0.85), p])
	depot.shell.solid(&"pool", boxes, &"metal")
	await depot.shell.draw("FoamHopper", &"pool", func(k: Kit) -> void:
		k.lathe([[2.82, 0], [3.05, 0], [3.05, 1.37], [2.82, 1.37], [2.82, 0]], CENTRE, blue, 0.025, 64)
		k.lathe([[2.8, 1.32], [3.075, 1.32], [3.075, 1.4], [2.8, 1.4], [2.8, 1.32]], CENTRE, yellow, 0.015, 64)
		k.cylinder(2.84, 1.105, CENTRE, pale, 0.003)
		for i in 18:
			var a := TAU * i / 18.0
			var p := CENTRE + Vector3(sin(a), 0, cos(a)) * 3.05
			k.cylinder(0.042, 1.34, p, metal)
		for i in range(36, boxes.size()):
			var p: Vector3 = boxes[i][1]
			k.box(boxes[i][0], p, stripes)
			k.rod(Vector3(-16.77, 0, p.z), p - Vector3.RIGHT * 0.52, 0.053, blue)
		var spout := Vector3(-16.25, 8.2, -10.74)
		k.lathe([[0.1, -1.6], [0.52, -0.43], [0.52, -0.1]], spout, yellow, 0.026, 24)
		k.rod(spout - Vector3.UP * 1.5, spout + Vector3(1.25, -2.0, 0.5), 0.12, metal)
		k.cylinder(0.077, 0.21, spout + Vector3(-0.5, 0, -0.35), glow)
		k.rod(spout + Vector3(-0.5, 0, 0), spout + Vector3(-0.25, 0.36, 0), 0.023, metal)
		k.sphere(0.084, spout + Vector3(-0.25, 0.36, 0), yellow)
	)
	var body := StaticBody3D.new()
	body.collision_layer = World.L_FURNITURE
	body.collision_mask = 0
	Kit.mark(body, &"fabric")
	var c := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.height = 1.0
	cylinder.radius = 2.86
	c.shape = cylinder
	body.position = AT + Vector3.UP * 0.5
	body.add_child(c)
	depot.zone(&"pool").add_child(body)
	foam = Foam.new()
	depot.zone(&"pool").add_child(foam)
	await foam.build(depot, AT)
	depot.light.fill(&"peanuts", AT + Vector3.UP * 6, depot.light.kelvin(3500), 14, 9)


func wake() -> void:
	Bus.cat_meowed.connect(_meow)


func level_at(p: Vector3) -> float:
	return LEVEL if Vector2(p.x - AT.x, p.z - AT.z).length() < RADIUS else -INF


func is_in(p: Vector3) -> bool:
	return level_at(p) != -INF and p.y <= 1.42 or _shook > 0.0 and p.distance_to(_patch) < 1.45


func _physics_process(dt: float) -> void:
	var cat := World.cat as Cat
	_time += dt
	_exit -= dt
	_shook -= dt
	_rain -= dt
	foam.tick(dt, cat, clinging)
	if swimming:
		if cat.mode == Cat.Mode.RIDE and cat.stunt.on == self: return
		swimming = false
		_exit = 0.45
	if depot.is_travelling: return
	var p := cat.global_position
	if p.y > 8.1 and p.distance_to(Depot.at(-16.25, 8.2, -10.74)) < 0.86 and _rain <= 0.0:
		_rain = 1.6
		foam.burst(Depot.at(-15, 6.2, -10.24), 0.5, 2.0)
	if cat.mode == Cat.Mode.GROUND and p.y > 1.4: _high = p.y
	elif cat.mode == Cat.Mode.FALL: _high = maxf(_high, p.y)
	elif cat.mode == Cat.Mode.GROUND and not is_in(p): _high = 0.0
	if _exit > 0.0 or level_at(p) == -INF or p.y > 1.25 or p.y < 0.86: return
	if cat.mode not in [Cat.Mode.GROUND, Cat.Mode.FALL, Cat.Mode.LEAP] or cat.velocity.y > 0.2: return
	global_transform = Transform3D(Basis(Vector3.UP, cat.yaw), p)
	reset_physics_interpolation()
	swimming = cat.ride(self, Transform3D.IDENTITY, &"stand")
	if not swimming: return
	var deep := _high > 7.5
	splash(p, 1.6 if deep else 0.95)
	cling(16 if deep else 6)
	Bus.trick.emit(&"depot_dive" if deep else &"depot_splash", "Ten out of ten" if deep else "Fragile", 60 if deep else 20, p)
	_high = 0.0


func steer(cat: Cat, _stick: Vector2, dt: float) -> void:
	var travel := global_position + cat.wish * 0.6 * dt - AT
	travel.y = 0
	if travel.length() > 2.72 and cat.wish.dot(travel) > 0.0:
		cat.get_off(travel.normalized() * 2.1 + Vector3.UP * 4.2)
		return
	var depth := 0.79 if cat.sneaking else 1.10 + 0.022 * sin(_time * 5.0)
	global_position = AT + travel.limit_length(2.72) + Vector3.UP * move_toward(global_position.y, depth, dt * 1.2)
	if cat.wish.length() > 0.05: rotation.y = rotate_toward(rotation.y, atan2(-cat.wish.x, -cat.wish.z), dt * 4.0)


func get_off(cat: Cat) -> Vector3:
	_exit = 0.55
	return cat.wish * 3.8 + Vector3.UP * 1.6


func splash(at: Vector3, power: float) -> void:
	foam.burst(Vector3(at.x, LEVEL, at.z), power)
	Sfx.play(&"depot_foam", at)
	Sfx.play(&"thud_paper", at, -1.0, 0.56)


func cling(count: int) -> void:
	clinging = clampi(clinging + count, 0, 30)
	depot.tags.slippery(World.cat, clinging > 0)


func _meow(_kind: StringName, p: Vector3) -> void:
	if clinging == 0: return
	foam.burst(p + Vector3.UP * 0.22, 0.82)
	_shook = 5.0
	_patch = p
	cling(-30)


func sleep() -> void:
	if Bus.cat_meowed.is_connected(_meow): Bus.cat_meowed.disconnect(_meow)
	if swimming and World.cat.mode == Cat.Mode.RIDE and World.cat.stunt.on == self: World.cat.get_off()
	swimming = false
	cling(-30)
	foam.clear()
	_shook = 0.0
	_high = 0.0
	_exit = 0.0
