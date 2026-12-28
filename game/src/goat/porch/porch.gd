class_name Porch
extends Node3D
## What lies behind the glass door of the living room: a wooden porch under deep snow, with a rail, a bench, and a heap that somebody has shovelled together and never taken away.
## The heap stands in one line with the door, the living room and the kitchen. That is no accident.
##   Porch.now            field (SnowField), door (PorchDoor), cat_in (SnowCat), ball (SnowBall), mole (SnowMole), snowman (Snowman), ice (Icicles), robin (PorchRobin), sleds (SnowSled)
##   Porch.is_out(p)      is this place outside, on the porch or behind its rail?
##   Porch.now.rail()     a place on the rail where somebody can sit and look into the house (the rival of G12)
## While the porch sleeps we look every quarter of a second. Loose snow and broken ice keep their own time.

const X0 := -6.75
const X1 := -2.35
const Z0 := 5.30                 ## the wall
const Z1 := 8.85                 ## the rail
const DECK := -0.10              ## top of the boards
const TREAD := -0.08             ## what the paws stand on: trodden snow
const RAIL := 0.94               ## height above the boards
const BELOW := -0.80             ## the garden, under its snow
const HEAP := Vector3(-3.80, 0.95, 8.25)
const AREA := Rect2(-7.40, 5.25, 5.70, 4.25)            ## of the snow field
const HERE := AABB(Vector3(X0 - 0.02, -0.4, Z0 - 0.3), Vector3(X1 - X0 + 0.04, 3.4, Z1 - Z0 + 0.4))      ## things may lie here, see Props.also
const LAMP := Vector3(-5.95, 1.80, 5.30)
const GATE := 6.36               ## centre of the opening in the east rail
const GAP := 0.96

static var now: Porch

var field: SnowField
var door: PorchDoor
var cat_in: SnowCat
var mole: SnowMole
var ball: SnowBall
var shovel: Shovel
var roof: RoofFall
var snowman: Snowman
var ice: Icicles
var robin: PorchRobin
var sleds := SnowSled.new()
var ground: StaticBody3D
var sill: StaticBody3D
var lights: Node3D
var cost_usec := 0               ## of the last tick, for the tests
var _awake := false


static func steps() -> Array:
	return [
		{"at": 588, "name": "Letting it snow on the porch", "run": func() -> void:
			if World.house == null or World.stage == null or not Openings.leaves.has(&"porch"): return
			World.stage.add_child(Porch.new())},
		{"at": 734, "name": "Not shovelling it", "run": func() -> void:
			if is_instance_valid(now): now.begin()},
	]


func _init() -> void:
	name = "Porch"
	now = self


func _exit_tree() -> void:
	if now == self:
		now = null
		Props.also = AABB()
		CatCamera.above = Callable()


# =====================================================================  the shape of it

static func heap(x: float, z: float) -> float:
	var dx := (x - HEAP.x) / (1.18 if x < HEAP.x else 1.05)
	var dz := (z - HEAP.z) / (1.95 if z < HEAP.z else 0.95)
	var d := sqrt(dx * dx + dz * dz)
	return HEAP.y * (1.0 - smoothstep(0.0, 1.0, d)) if d < 1.0 else 0.0


## How far this place lies outside of the rail, metres. Negative = on the porch.
static func beyond(x: float, z: float) -> float: return maxf(maxf(X0 - x, x - X1), z - Z1)


## What the paws stand on.
static func floor_at(x: float, z: float) -> float:
	var y := TREAD + heap(x, z)
	var out := beyond(x, z)
	return y if out <= 0.0 else lerpf(y, BELOW, smoothstep(0.0, 0.34, out))


## Untouched snow. The wind has left little at the wall, and has filled the corners.
static func snow_at(x: float, z: float) -> float:
	var h := heap(x, z)
	var deep := lerpf(0.045, 0.175, smoothstep(0.0, 1.1, z - Z0))
	deep += 0.10 * smoothstep(0.9, 0.0, x - X0) * smoothstep(0.5, 2.5, z - Z0) + 0.05 * smoothstep(0.6, 0.0, X1 - x) * smoothstep(0.5, 2.0, z - Z0)
	deep *= lerpf(0.30, 1.0, smoothstep(0.0, 0.32, maxf(x + 5.98, absf(z - 7.02) - 0.62)))          # below the bench and right before it: the wind has swept there
	deep += 0.022 * sin(x * 2.1 + 0.6) * cos(z * 1.7) + 0.014 * sin(x * 4.7 - z * 3.1)
	var y := TREAD + h + deep * lerpf(1.0, 0.72, h / HEAP.y)
	var out := beyond(x, z)
	if out > -0.12: y = lerpf(y, Garden.height(x, z) - 0.03, smoothstep(-0.12, 0.60, out))
	# The way to the ramp has already been shovelled clear.
	if x > X1 - 1.25:
		var path := smoothstep(X1 - 1.25, X1 - 0.42, x) * smoothstep(0.62, 0.30, absf(z - GATE))
		y = lerpf(y, minf(y, TREAD + 0.008 - maxf(x - X1, 0.0) * 0.42), path)
	return y


static func is_out(p: Vector3) -> bool: return p.z > Z0 - 0.12 and p.z < Z0 + 14.0 and absf(p.x) < 14.0


func rail() -> Transform3D: return Transform3D(Basis(Vector3.UP, 0.25), Vector3(-5.35, DECK + RAIL, Z1))


# =====================================================================  how it is made

func _ready() -> void:
	field = SnowField.make(AREA, floor_at, snow_at)
	add_child(field)
	PorchMake.deck(self)
	PorchMake.rail(self)
	PorchMake.rail_solids(self)
	PorchMake.bench(self, Kit.put(X0 + 0.14, DECK, 7.02, -90))
	shovel = Shovel.new()
	add_child(shovel)
	shovel.transform = Kit.put(-2.74, DECK + 0.02, Z0 + 0.26, 8, 10)
	shovel.home = shovel.transform
	shovel._good = shovel.transform
	PorchMake.pot(self, Vector3(-6.18, DECK, 5.62))
	field.deck_shade(self)
	lights = PorchMake.lights(self, LAMP)
	_ground()
	add_child(preload("res://src/goat/porch/back_garden.gd").new())
	_lamp()


## The ground under the snow, soft hills in one piece, and thick boxes below it: whatever is pressed through it does not fall far.
func _ground() -> void:
	ground = StaticBody3D.new()
	ground.name = "PorchGround"
	ground.collision_layer = World.L_WORLD
	ground.collision_mask = 0
	ground.set_meta("surf", &"snow")
	const STEP := 0.1
	var nx := roundi(AREA.size.x / STEP)
	var nz := roundi(AREA.size.y / STEP)
	var at := func(i: int, j: int) -> Vector3:
		var x := AREA.position.x + i * STEP
		var z := maxf(AREA.position.y + j * STEP, Z0 - 0.02)
		return Vector3(x, floor_at(x, z), z)
	var f := PackedVector3Array()
	for j in nz: for i in nx:
		var a: Vector3 = at.call(i, j)
		var b: Vector3 = at.call(i + 1, j)
		var c: Vector3 = at.call(i, j + 1)
		var d: Vector3 = at.call(i + 1, j + 1)
		f.append_array([a, b, c, b, d, c])
	var s := ConcavePolygonShape3D.new()
	s.set_faces(f)
	var c := CollisionShape3D.new()
	c.shape = s
	ground.add_child(c)
	add_child(ground)
	Kit.solid(self, Vector3(X1 - X0, 0.6, Z1 - Z0 + 0.02), Vector3((X0 + X1) * 0.5, TREAD - 0.012 - 0.3, (Z0 + Z1) * 0.5), &"snow", null, World.L_WORLD).name = "DeckSolid"
	Kit.solid(self, Vector3(30.0, 1.0, 18.0), Vector3(0.0, BELOW - 0.5, Z0 + 9.0), &"snow", null, World.L_WORLD).name = "GardenSolid"
	# the sill of the door is 2 cm high, with a slope on both sides, so that round things roll over it
	var o: Dictionary = Plan.OPENINGS[&"porch"]
	var wide := (float(o.to) - float(o.from)) * 0.5
	var hull := ConvexPolygonShape3D.new()
	var pts := PackedVector3Array()
	for x: float in [-wide, wide]: for q: Vector2 in [Vector2(-0.05, -0.03), Vector2(-0.05, 0.0), Vector2(0.06, 0.020), Vector2(0.24, 0.020), Vector2(0.38, -0.07), Vector2(0.38, -0.12)]: pts.append(Vector3(x, q.y, q.x))
	hull.points = pts
	sill = StaticBody3D.new()
	sill.name = "PorchSill"
	sill.collision_layer = World.L_WORLD
	sill.collision_mask = 0
	sill.set_meta("surf", &"wood")
	var sc := CollisionShape3D.new()
	sc.shape = hull
	sill.add_child(sc)
	sill.position = Vector3((float(o.from) + float(o.to)) * 0.5, 0.0, 5.0)
	add_child(sill)


## One lamp with a cone that points away from the house, so it needs no shadow and does not shine through the wall.
func _lamp() -> void:
	if World.light == null: return
	var l := SpotLight3D.new()
	l.light_color = Color(1.0, 0.74, 0.46)
	# Let the cone fade more slowly across the boards. This keeps the ramp
	# lit without washing out Gerald or the snow on the planter.
	l.light_energy = 0.5
	l.spot_range = 6.5
	l.spot_angle = 66.0
	l.spot_angle_attenuation = 1.0
	l.spot_attenuation = 0.7
	l.shadow_enabled = false
	l.light_specular = 0.3
	lights.add_child(l)
	l.look_at_from_position(LAMP + Vector3(0.0, 0.0, 0.14), LAMP + Vector3(1.65, -1.80, 2.10), Vector3.UP)
	l.visible = false
	World.light.lamps[&"porch"] = {"node": lights, "light": l, "on": false, "near": true, "full": l.light_energy, "bright": 1.0, "reach": 6.5, "street": true}
	_evening()


func _evening() -> void:
	var h := World.clock.hour if World.clock else 12.0
	var dark := h > 15.9 or h < 7.9
	if World.light: World.light.switch(&"porch", dark and (h > 15.9 and h < 23.4 or h > 6.4 or _awake))


# =====================================================================  the life of it

func begin() -> void:
	Props.also = HERE
	CatCamera.above = func(p: Vector3) -> float: return field.top_at(p) + 0.07 if p.z > Z0 + 0.05 and field.has(p) and p.y > BELOW and p.y < 1.4 else -99.0
	door = PorchDoor.new()
	add_child(door)
	cat_in = SnowCat.new()
	add_child(cat_in)
	mole = SnowMole.new()
	add_child(mole)
	ball = SnowBall.new()
	add_child(ball)
	roof = RoofFall.new()
	add_child(roof)
	snowman = Snowman.new()
	add_child(snowman)
	ice = Icicles.new()
	add_child(ice)
	robin = PorchRobin.new()
	add_child(robin)
	Bus.hour_passed.connect(func(_h: int, _d: int) -> void: _evening())
	Bus.day_started.connect(func(_d: int) -> void: if not _awake:
		field.fill(1.0)
		roof.back()
		snowman.back()
		ice.back())
	Bus.state_changed.connect(func(s: StringName) -> void: if s == &"title": reset())
	var t := Timer.new()
	t.wait_time = 0.25
	t.autostart = true
	t.timeout.connect(_look)
	add_child(t)
	set_physics_process(false)


## Everything as on the first morning.
func reset() -> void:
	ball.end(&"gone")
	mole.stop()
	cat_in.dry()
	robin.back()
	door.shut_now()
	field.fill(1.0)
	shovel._put(shovel.home)
	roof.back()
	snowman.back()
	ice.back()


func _look() -> void:
	var cat := World.cat as Cat
	if cat == null: return
	snowman.watch()
	var p := cat.global_position
	var near := p.z > 3.0 and p.z < Z0 + 14.0 and p.x > -9.5 and p.x < 0.5
	var busy: bool = near or not door.is_shut() or ball.on or mole.on or cat_in.busy()
	if busy != _awake:
		_awake = busy
		set_physics_process(busy)
		if busy: ice.refresh()
		_evening()
	if World.house.garden.snowfall > 0.3 and World.house.garden.snowfall * 0.25 * 0.012 > 0.0: field.fill(World.house.garden.snowfall * 0.25 * 0.012)


func _physics_process(dt: float) -> void:
	if World.state == &"title": return
	var t0 := Time.get_ticks_usec()
	var cat := World.cat as Cat
	if cat == null: return
	door.tick(cat, dt)
	cat_in.tick(cat, dt)
	mole.tick(cat, dt)
	ball.watch(cat, dt)
	shovel.watch(cat)
	snowman.tick(cat, dt)
	ice.tick(cat, dt)
	sleds.tick(dt)
	cost_usec = Time.get_ticks_usec() - t0
