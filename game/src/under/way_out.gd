extends Node3D
## The way home: a bellows of canvas, brass and leather beside the place of arrival. It breathes slowly and blows lint. A cat that jumps on it presses it flat, and it shoots her up into a crack of the sky.
## Under.leave calls fly() before the dark and slide_out() after it. stop() breaks off whatever goes on.

const Travel := preload("res://src/under/travel.gd")
const Away := preload("res://src/under/away.gd")
const Giant := preload("res://src/under/giant.gd")
const Work := preload("res://src/under/shell_work.gd")

const AT := Vector3(24.2, 2.4, -2.35)         ## on the cushion, left of the first look to the east: whoever arrives sees how to get home
const R := 0.38
const LOW := 0.055                             ## the board that lies on the ground
const HIGH := 0.42                             ## the top of the lid, when it has breathed out half way
const LID := 0.050
const FOLDS := 5
const BREATH := 3.4                            ## seconds
const PRESS := 0.15
const SHOT := 0.5
const TOP := 23.4
const UNDER_SOFA := 2.60                       ## z where the cat appears below the sofa
const OUT := 2.8                               ## metres per second

var travel: Travel
var body: StaticBody3D
var _look: Node3D
var _folds: Node3D
var _lid: Node3D
var _lint: CPUParticles3D
var _high := HIGH
var _time := 0.0
var _pressed := false


func build(under: Node3D) -> void:
	travel = under.way_in.travel
	position = AT
	_look = Node3D.new()
	_look.name = "Bellows"
	add_child(_look)
	var m := _materials()
	await under.breath()
	Work.show(_look, "Foot", await Work.mesh(under, _draw_foot.bind(m)))
	_lid = Node3D.new()
	_look.add_child(_lid)
	Work.show(_lid, "Lid", await Work.mesh(under, _draw_lid.bind(m)))
	_folds = Node3D.new()
	_folds.position.y = LOW
	_look.add_child(_folds)
	Work.show(_folds, "Canvas", await Work.mesh(under, _draw_folds.bind(m)))
	_make_lint()
	await under.breath()
	body = StaticBody3D.new()
	body.name = "Lid"
	body.collision_layer = World.L_FURNITURE
	body.set_meta(&"surf", &"fabric")
	var c := CollisionShape3D.new()
	var form := CylinderShape3D.new()
	form.radius = R
	form.height = HIGH
	c.shape = form
	c.position.y = HIGH * 0.5
	body.add_child(c)
	add_child(body)
	(World.cat as Cat).landed.connect(_landed)
	_stand(HIGH)
	if under.air and under.air.has_method(&"fill"): under.air.fill(&"bellows", AT + Vector3(0.0, HIGH + 0.45, 0.0), Color(1.0, 0.72, 0.42), 0.35, 2.2)          # the air that comes out is warm


func stop() -> void:
	_pressed = false
	_high = HIGH
	if body: _stand(HIGH)
	if travel:
		travel.stop()
		(World.cat as Cat).look(&"bellows", {})


# --- how it looks ---

## All of them, asked for before the drawing goes on beside the game.
func _materials() -> Dictionary:
	return {"wood": Giant.old("walnut", Color(1.1, 0.95, 0.85), 1.0, {"dust": 0.22, "worn": 0.72}),
		"brass": Giant.old("brass", Color(1.0, 0.94, 0.83), 1.0, {"dust": 0.10, "worn": 0.8, "grime": 0.55}), "black": Mats.of("black_metal"),
		"pad": Giant.old("leather", Color(0.17, 0.105, 0.065), 1.0, {"worn": 0.68}),
		"hide": Giant.old("leather", Color(0.42, 0.22, 0.125), 1.0, {"worn": 0.85, "dust": 0.15}),
		"seat": Giant.old("leather", Color(0.59, 0.30, 0.17), 1.0, {"worn": 0.8, "grime": 0.38, "dust": 0.2}),
		"strip": Giant.old("leather", Color(0.50, 0.27, 0.15), 0.58, {"worn": 0.85, "dust": 0.2}),
		"thread": Mats.of("linen", Color(0.85, 0.68, 0.43)),
		"canvas": Giant.old("linen", Color(0.84, 0.74, 0.59), 0.85, {"grime": 0.38, "dust": 0.18})}


## Turned moulding in the edge of each walnut plate. Inset brass catches the light
## even looking across the cushion, when the top of the bellows is out of sight.
func _edge(k: Kit, y: float, m: Dictionary) -> void:
	var r := R + 0.012
	k.lathe([[r - 0.003, -0.007], [r + 0.001, -0.005], [r + 0.001, 0.005], [r - 0.003, 0.007]], Vector3.UP * y, m.black, 0.0005, 72)
	k.lathe([[r, -0.003], [r + 0.002, -0.002], [r + 0.002, 0.002], [r, 0.003]], Vector3.UP * y, m.brass, 0.0005, 72)


func _draw_foot(k: Kit, m: Dictionary) -> void:
	var brass: Material = m.brass
	k.lathe([[0, 0], [R - 0.006, 0], [R + 0.012, 0.010], [R + 0.012, LOW - 0.012], [R - 0.004, LOW], [0, LOW]], Kit.HERE, m.wood, 0.002, 72)
	# A dark padded sole bears on the velvet even in the hollows between tufts.
	k.lathe([[0.29, -0.106], [0.34, -0.074], [0.36, -0.023], [0.36, -0.006], [0.355, 0.002]], Kit.HERE, m.pad, 0.004, 48)
	_edge(k, LOW * 0.5, m)
	# the mouth of the bellows looks at the wall, with a brass pipe
	var pipe := Kit.put(-R + 0.01, LOW * 0.5 + 0.004, 0.0, 0.0, 0.0, 90.0)
	k.lathe([[0.045, 0.015], [0.050, 0.025], [0.047, 0.033], [0.034, 0.050], [0.026, 0.150],
		[0.034, 0.166], [0.033, 0.170], [0.030, 0.172], [0.025, 0.171], [0.022, 0.166],
		[0.020, 0.10]], pipe, brass, 0.0015, 48)
	k.lathe([[0.021, 0.101], [0, 0.101]], pipe, m.black, 0.0, 48)
	for d in [0.056, 0.066, 0.134]:
		var r: float = 0.034 - (d - 0.05) * 0.08
		k.lathe([[r - 0.001, d - 0.004], [r + 0.003, d - 0.002], [r + 0.003, d + 0.002], [r - 0.001, d + 0.004]], pipe, brass, 0.001, 48)
	for i in 10:
		var a := i * TAU / 10.0 + 0.3
		k.sphere(Vector3(0.0075, 0.0035, 0.0075), Vector3(cos(a) * (R - 0.022), LOW + 0.001, sin(a) * (R - 0.022)), brass)


func _draw_lid(l: Kit, m: Dictionary) -> void:
	var brass: Material = m.brass
	var hide: Material = m.hide
	l.lathe([[0, -LID], [R - 0.004, -LID], [R + 0.012, -LID + 0.012], [R + 0.012, -0.012], [R - 0.004, 0.0], [R - 0.05, 0.001]], Kit.HERE, m.wood, 0.002, 72)
	_edge(l, -LID * 0.5, m)
	# worn leather with a rolled edge, and in its middle the brass grille where the air comes out
	l.lathe([[R - 0.03, 0.0], [R - 0.036, 0.008], [R - 0.06, 0.011], [0.135, 0.007], [0.128, 0.001]], Kit.HERE, m.seat, 0.0015, 72)
	l.lathe([[0.142, 0.004], [0.138, 0.012], [0.120, 0.013], [0.114, 0.004]], Kit.HERE, brass)
	l.lathe([[0.118, 0.005], [0.118, -0.014], [0.0, -0.014]], Kit.HERE, m.black)
	for i in 9:
		var x := (i - 4) * 0.026
		var half := sqrt(maxf(0.118 * 0.118 - x * x, 0.0))
		l.rod(Vector3(x, 0.004, -half), Vector3(x, 0.004, half), 0.0042, brass)
		l.rod(Vector3(-half, -0.002, x), Vector3(half, -0.002, x), 0.0028, brass)
	_stamp(l, brass, hide, m.thread)
	for i in 14:
		var a := i * TAU / 14.0
		l.sphere(Vector3(0.0085, 0.0045, 0.0085), Vector3(cos(a) * (R - 0.043), 0.010, sin(a) * (R - 0.043)), brass)
	for s: float in [-1.0, 1.0]:                # two loops of leather to lift it with
		var loop := []
		for i in 9:
			var u := i / 8.0 * PI
			loop.append(Vector3(cos(u) * 0.055, -0.020 - sin(u) * 0.045, s * (R + 0.013 + sin(u) * 0.012)))
		l.tube(loop, 0.008, Kit.HERE, hide)
		for x: float in [-0.055, 0.055]:
			var mount := Vector3(x, -0.020, s * (R + 0.013))
			l.box(Vector3(0.028, 0.036, 0.016), mount, hide, 0.005)
			l.sphere(Vector3(0.009, 0.009, 0.005), mount + Vector3(0, 0, s * 0.008), brass, 12)


## A saddler's sunburst around the air intake. The waxed thread dives through the
## leather at both ends of a stitch. All the trim travels with the existing lid.
func _stamp(k: Kit, brass: Material, hide: Material, thread: Material) -> void:
	for r: float in [0.158, 0.298]:
		var y := lerpf(0.007, 0.011, (r - 0.135) / 0.185)
		k.lathe([[r + 0.004, y - 0.001], [r + 0.002, y + 0.0015], [r - 0.002, y + 0.0015], [r - 0.004, y - 0.001]], Kit.HERE, hide, 0.0, 72)
	for i in 14:
		var turn := Transform3D(Basis(Vector3.UP, i * TAU / 14.0), Vector3.ZERO)
		var leaf := [Vector3(0.166, 0.0076, 0), Vector3(0.214, 0.0086, -0.022), Vector3(0.247, 0.0094, -0.018), Vector3(0.288, 0.0103, 0),
			Vector3(0.247, 0.0094, 0.018), Vector3(0.214, 0.0086, 0.022), Vector3(0.166, 0.0076, 0)]
		k.tube(leaf, 0.0026, turn, hide, false, 0, 5)
		k.sphere(Vector3(0.019, 0.003, 0.006), turn * Kit.put(0.229, 0.0087, 0), brass, 10)
	for i in 84:
		var turn := Transform3D(Basis(Vector3.UP, (i + 0.5) * TAU / 84.0), Vector3.ZERO)
		k.tube([Vector3(0.313, 0.009, -0.009), Vector3(0.313, 0.012, -0.005), Vector3(0.313, 0.012, 0.005), Vector3(0.313, 0.009, 0.009)], 0.0015, turn, thread, false, 0, 5)


## The canvas between the two boards, one metre high. It is squeezed by its scale, so the folds become sharper the flatter it is.
func _draw_folds(k: Kit, m: Dictionary) -> void:
	var canvas: Material = m.canvas
	var line := []
	for i in FOLDS:
		# Fabric rounds over as it leaves the pinch. The edge lies under a
		# moving leather strip at exactly the middle of each pleat.
		for step: Vector2 in [Vector2(0.075, 0.0), Vector2(0.071, 0.10), Vector2(0.012, 0.50), Vector2(0.071, 0.90)]:
			line.append([R - step.x, (i + step.y) / FOLDS])
	line.append([R - 0.075, 1.0])
	k.lathe(line, Kit.HERE, canvas, 0.005, 56)
	# Occlusion inside a pleat follows its radius even at full compression.
	var cloth: Kit.Buf = k._bufs[canvas]
	for j in cloth.v.size():
		var p := cloth.v[j]
		var amount := smoothstep(R - 0.076, R - 0.022, Vector2(p.x, p.z).length())
		cloth.c[j] = Color(0.39, 0.31, 0.25).lerp(Color.WHITE, amount)
	# Bind the canvas in the same coordinates as the pleats. The rolled
	# edges turn under the linen even when the lid has only 20 mm left.
	for i in FOLDS:
		var mid := Vector3.UP * ((i + 0.5) / FOLDS)
		k.lathe([[R - 0.027, -0.016], [R - 0.013, -0.013], [R - 0.008, -0.0055],
			[R - 0.008, 0.0055], [R - 0.013, 0.013], [R - 0.027, 0.016]], mid, m.strip, 0.0, 56)
		# Waxed stitches bite into each strip. They use the linen surface.
		k.tint = Color(0.92, 0.80, 0.62)
		for j in 56:
			var turn := Basis(Vector3.UP, TAU * j / 56.0)
			var seam := Transform3D(turn.scaled(Vector3(1.0, 1.0 / (HIGH - LOW - LID), 1.0)), mid)
			k.tube([Vector3(0.369, -0.00035, -0.015), Vector3(0.3725, -0.0003, -0.010),
				Vector3(0.3725, 0.0003, 0.010), Vector3(0.369, 0.00035, 0.015)],
				0.00125, seam, canvas, false, 0, 5)
		k.tint = Color.WHITE


func _make_lint() -> void:
	_lint = CPUParticles3D.new()
	_lint.name = "Lint"
	_lint.amount = 26
	_lint.lifetime = 5.0
	_lint.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_lint.emission_sphere_radius = 0.09
	_lint.direction = Vector3.UP
	_lint.spread = 16.0
	_lint.gravity = Vector3(0.0, 0.10, 0.0)
	_lint.initial_velocity_min = 0.25
	_lint.initial_velocity_max = 0.7
	_lint.damping_min = 0.10
	_lint.damping_max = 0.22
	_lint.angular_velocity_min = -40.0
	_lint.angular_velocity_max = 40.0
	_lint.scale_amount_min = 0.5
	_lint.scale_amount_max = 1.3
	var k := Kit.new()          # three crossed hairs, so small that nobody counts them
	for a: Array in [[Vector3(-0.007, 0, 0), Vector3(0, 0.003, 0.001), Vector3(0.007, 0.001, 0)], [Vector3(0, -0.002, -0.006), Vector3(0.001, 0.002, 0), Vector3(0, 0, 0.006)], [Vector3(-0.003, -0.004, 0.002), Vector3(0, 0, 0), Vector3(0.004, 0.005, -0.002)]]:
		k.tube(a, 0.00045, Kit.HERE, Mats.plain(Color(0.72, 0.69, 0.62), 0.95), true, 0, 3)
	_lint.mesh = k.mesh()
	_lint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_lint)


func _stand(high: float) -> void:
	_lid.position.y = high
	_folds.scale.y = maxf(high - LID - LOW, 0.004)
	_lint.position.y = high


func _process(dt: float) -> void:
	if body == null or _pressed: return
	_time += dt
	_high = lerpf(_high, HIGH + 0.012 * sin(_time * TAU / BREATH), 1.0 - exp(-dt * 6.0))
	_stand(_high)


# --- up ---

func _landed(_fall: float, _height: float) -> void:
	var under := get_parent().get_parent()
	if not under.inside or under.is_travelling: return
	var off := (World.cat as Cat).global_position - global_position
	if Vector2(off.x, off.z).length() < R and off.y > HIGH - 0.08 and off.y < HIGH + 0.15: under.leave(&"bellows")


## Flat, and up into the crack. Afterwards the eyes are shut.
func fly() -> void:
	var cat := World.cat as Cat
	travel.take(Cat.Mode.GROUND, &"land")
	_pressed = true
	Sfx.play(&"ball_hiss", global_position, 2.0, 0.8)
	Sfx.play(&"land_fabric", global_position, 2.0, 0.7)
	var from := cat.global_position
	var t := 0.0
	while t < PRESS:
		var dt: float = await travel.tick()
		if not travel.on: return
		t += dt
		var k := smoothstep(0.0, 1.0, t / PRESS)
		_stand(lerpf(_high, LOW + LID + 0.02, k))
		travel.put(Transform3D(Basis(Vector3.UP, cat.yaw), Vector3(lerpf(from.x, global_position.x, k), global_position.y + _lid.position.y + 0.008, lerpf(from.z, global_position.z, k))), Vector3.ZERO, dt)
	Sfx.play(&"boing_big", global_position, 3.0, 0.9)
	Sfx.play(&"whoosh_flip", global_position, 3.0, 0.7)
	Grains.burst(&"fluff", global_position + Vector3.UP * 0.4, 14, 1.4, Color(0.72, 0.69, 0.62))
	Bus.cat_launched.emit(&"bellows", Vector3.UP * (TOP - AT.y) / SHOT)
	travel.show_as(&"slide")          # all four paws away from the body, and the nose to the sky
	cat.look(&"bellows", {"puff": 0.7, "pupil": 1.0})
	from = cat.global_position
	t = 0.0
	var shut := false
	while t < SHOT:
		var dt: float = await travel.tick()
		if not travel.on: return
		t += dt
		var k := minf(t / SHOT, 1.0)
		var y := lerpf(from.y, TOP, 1.0 - pow(1.0 - k, 1.35))
		_stand(lerpf(LOW + LID + 0.02, HIGH + 0.06, 1.0 - exp(-t * 14.0) * cos(t * 40.0)))
		travel.put(Transform3D(Basis(Vector3.UP, cat.yaw + k * 1.2) * Basis(Vector3.RIGHT, 1.35 * smoothstep(0.0, 0.16, k)), Vector3(from.x, y, from.z)), Vector3.UP * (TOP - from.y) / SHOT, dt)
		if not shut and k > 0.68:
			shut = true
			travel.eyes.shut(SHOT * 0.28)
	travel.eyes.half(1.0)
	_pressed = false


# --- and out from under the sofa ---

func slide_out() -> void:
	var cat := World.cat as Cat
	travel.take(Cat.Mode.GROUND, &"slide")
	cat.yaw = 0.0
	var y := travel.floor_at(Vector3(Away.DOOR.x, 0.0, UNDER_SOFA), 0.1, 0.5, 0.0)
	travel.put(Transform3D(Basis.IDENTITY, Vector3(Away.DOOR.x, y, UNDER_SOFA)), Vector3.ZERO, 0.0)
	cat.reset_physics_interpolation()
	for i in 3:          # the first pictures of the house take long, as those of the hall do
		await get_tree().process_frame
		if not travel.on: return
	travel.eyes.open(0.22)
	Sfx.play(&"cork_plop", cat.global_position, 0.0, 1.1)
	Sfx.play(&"cloth", cat.global_position, 0.0, 1.2)
	var z := UNDER_SOFA
	while z > Away.DOOR.z:
		var dt: float = await travel.tick()
		if not travel.on: return
		z = maxf(z - OUT * dt, Away.DOOR.z)
		y = travel.floor_at(Vector3(Away.DOOR.x, y, z), 0.1, 0.5, y)
		travel.put(Transform3D(Basis.IDENTITY, Vector3(Away.DOOR.x, y, z)), Vector3(0.0, 0.0, -OUT), dt)
	travel.give(Vector3(0.0, 0.0, -OUT))
	cat.look(&"bellows", {})
	Sfx.play(&"bell", cat.global_position, 0.0, 1.05)
	Grains.burst(&"fluff", cat.global_position + Vector3(0.0, 0.10, 0.25), 6, 0.9, Color(0.72, 0.69, 0.62))
	Bus.trick.emit(&"under_home", "Back from nowhere", 15, cat.global_position)
	if randf() < 0.4: get_tree().create_timer(0.7).timeout.connect(func() -> void: Sfx.play(&"sneeze", World.cat.global_position + Vector3.UP * 0.15))
