extends Node3D
## The way down: below the sofa one board of the floor stands up by two fingers, and light comes out where no light should be. This node stays in the house and is awake there, so it is cheap.
## Under.enter calls go_down() before the dark and come_out() after it. stop() breaks off whatever goes on.

const Travel := preload("res://src/under/travel.gd")
const Away := preload("res://src/under/away.gd")
const Air := preload("res://src/under/air.gd")

const LIP := Vector3(-0.83, 0.0, 2.84)         ## the middle of the open edge of the board, beside the middle leg of the sofa
const WIDE := 0.50                             ## how long the board is
const DEEP := 0.125
const OPEN := 0.040                            ## so high it stands
const NEAR := 0.27                             ## the cat is so far beside the middle at most
const PUSH := 0.25                             ## seconds of walking on until it flows
const FAT := 0.12                              ## a longer thing in the mouth stays in the house
const DIVE := 0.46
const SOON := 2.0                              ## seconds after the start, in the title or in any room: then the place begins to be built, a little in each picture
const SLEEVE := Vector3(20.42, 4.08, 0.0)      ## it comes out of the giant sleeve here
const ROLL := 20.55                            ## x where the velvet begins below the opening. It has a body from there on
const STOP_AT := 23.62                         ## from here on it is on its own paws, and the rest of the speed runs out on the cushion
const SLIDE := 1.0
const LEFT := 2.56                             ## metres per second at that place
const RESTS := 24.03                           ## and so far it rolls when nobody touches a key
const AMAZED := Vector3(36.0, 17.0, 0.0)       ## the crown of the spire: the cat looks up there first
## The lens when the cat has stopped: metres behind it, above the velvet and to its right, radians up and to the left, and how wide it sees (degrees).
## Chosen from three beside each other: so near and so wide the whole spire with its crown and the sky are in the picture, and the cat stands in it as large as a cat
const LENS := {"behind": 0.80, "above": 0.20, "side": 0.30, "up": 0.33, "turn": 0.07, "wide": 82.0}
const FIRST := [1.35, 1.25]                    ## seconds that the lens holds the hall after the slide, and seconds of its way back, at the first visit of a game
const LATER := [0.30, 0.70]                    ## and at all others
const CREEPS := 0.05                           ## metres per second: a lens that stands quite still makes a photograph of a film
const LAMP_LOW := 0.10                         ## the desk lamp behind the lens is so weak while the hall is shown
const COAT_LOW := 0.45                         ## and so much of the light from all sides reaches the coat. So the cat is dark and the hall is golden
const LIGHTER := 1.4                           ## seconds until both are as they always are

var travel: Travel
var cost_usec := 0
var lens := LENS.duplicate()                   ## a test may try another one
var _film := 0.0                               ## seconds since the eyes have opened down there
var _lens_at := Vector3.ZERO
var _desk: Light3D
var _desk_bright := -1.0
var _shade := 0.0                              ## 1 = the cat stands in the shade for the picture .. 0
var _pushed := 0.0
var _look: Node3D
var _lamp: SpotLight3D
var _glass: ShaderMaterial
var _tock := 0.0
var _purr := 0
var _wait := 0.0
var _began := false
var _runs := 0.0                               ## seconds that the game has been running


func _ready() -> void:
	travel = Travel.new(self)
	process_mode = Node.PROCESS_MODE_PAUSABLE
	process_priority = 1                       # after air.gd, which writes the light of the coat in every picture
	set_process(false)
	if World.house == null: return
	_build()


func _exit_tree() -> void: Sfx.stop(_purr)


# --- the board ---

func _build() -> void:
	_look = Node3D.new()
	_look.name = "LooseBoard"
	add_child(_look)
	_look.position = LIP
	var k := Kit.new()
	var tilt := asin(OPEN / DEEP)
	# the board hangs on its far edge, a little askew, and shows that it is thick
	var board := Transform3D(Basis(Vector3.RIGHT, tilt) * Basis(Vector3.BACK, 0.016), Vector3(0.0, OPEN * 0.5 + 0.007, DEEP * 0.5 - 0.002))
	k.box(Vector3(WIDE, 0.013, DEEP), board, Mats.of("oak", Color(0.74, 0.62, 0.52)), 0.002)
	for x: float in [-0.215, 0.20]:          # the nails have come along
		k.rod(board * Vector3(x, -0.004, -0.035), board * Vector3(x + 0.004, -0.034, -0.031), 0.0016, "black_metal")
		k.sphere(Vector3(0.0036, 0.0013, 0.0036), board * Kit.put(x, 0.0068, -0.035), "black_metal")
	k.build(_look, "Board")
	_glass = ShaderMaterial.new()
	_glass.shader = load("res://shaders/under/way_gap.gdshader")
	var g := Kit.new()
	var w := WIDE * 0.5 - 0.004
	g.quad(Vector3(-w, 0.001, 0.012), Vector3(w, 0.001, 0.012), Vector3(w, OPEN - 0.004, 0.012), Vector3(-w, OPEN - 0.004, 0.012), _glass)
	var pane := g.build(_look, "Light", Kit.HERE, false)
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# it stands behind the crack and shines out over the floor, so the board itself stays dark
	_lamp = SpotLight3D.new()
	_lamp.light_color = Color(1.0, 0.60, 0.24)
	_lamp.spot_range = 0.95
	_lamp.spot_attenuation = 0.9
	_lamp.spot_angle = 72.0
	_lamp.spot_angle_attenuation = 0.8
	_lamp.light_specular = 0.25
	_lamp.position = Vector3(0.0, 0.034, 0.11)
	_lamp.rotation.x = -0.10
	_look.add_child(_lamp)
	_shine()
	if World.house.view: World.house.view.attach(&"living", _look)
	if World.props: Props.make(&"button", Kit.put(LIP.x + 0.12, 0.001, LIP.z - 0.055, 30.0), {"color": Color(0.86, 0.66, 0.30)})


## The eye of the house gets used to the dark, the crack must not blind it at night.
func _shine(share := 1.0) -> void:
	var e: float = clampf(World.light.exposure, 0.2, 8.0) if World.light else 1.0
	_glass.set_shader_parameter(&"glow", 0.62 / e * share)
	_lamp.light_energy = 0.22 / pow(e, 0.8) * share


# --- does the cat come? ---

func _physics_process(dt: float) -> void:
	var under := get_parent()
	if not _began and World.is_booted and World.state in [&"title", &"playing"]:
		_runs += dt
		if _runs > SOON:
			_began = true
			under.build()
	if under.inside or under.is_travelling or World.state != &"playing" or World.cat == null: return
	var t0 := Time.get_ticks_usec()
	var cat := World.cat as Cat
	var off := cat.global_position - LIP
	if absf(off.x) > 1.6 or absf(off.z) > 1.9 or off.y > 0.4:
		if _purr: _hush()
	else:
		_listen(cat, dt, Vector2(off.x, off.z).length())
		_push(cat, dt, off)
	cost_usec = Time.get_ticks_usec() - t0


## Close to the crack: the clock and the purr from far below. Loudest when the cat lies there and does nothing.
func _listen(cat: Cat, dt: float, far: float) -> void:
	var calm := cat.acts.is_still() or cat.crouch > 0.5
	if far > 0.95 or not calm:
		if _purr: _hush()
		return
	if _purr == 0: _purr = Sfx.loop_at(&"purr_deep", LIP + Vector3.DOWN * 0.25, -17.0, 0.55)
	_wait -= dt
	if _wait <= 0.0:
		_wait = 0.5
		_shine()
	_tock -= dt
	if _tock > 0.0: return
	_tock = 1.25
	Sfx.play(&"clock_tick", LIP + Vector3.DOWN * 0.3, -9.0, 0.42)


func _hush() -> void:
	Sfx.stop(_purr, 0.6)
	_purr = 0


func _push(cat: Cat, dt: float, off: Vector3) -> void:
	var on := cat.mode == Cat.Mode.GROUND and cat.crouch > 0.5 and absf(off.x) < NEAR and off.z > -0.36 and off.z < 0.0 and cat.wish.z > 0.5 and not cat.locked and not cat.bite.on and not cat.acts.is_busy()
	_pushed = _pushed + dt if on else 0.0
	if _pushed < PUSH: return
	_pushed = 0.0
	get_parent().enter(&"sofa")


# --- the way ---

## The cat pours itself into the crack, nose first. Afterwards the eyes are shut. Who comes before the place is built looks at the light in the crack until it is.
func go_down() -> void:
	var cat := World.cat as Cat
	_leave_big_thing(cat)
	travel.take(Cat.Mode.SQUEEZE, &"flow")
	travel.film()
	_hush()
	Sfx.play(&"cloth", cat.global_position, 2.0, 0.8)
	Sfx.play(&"ball_skin", cat.global_position, -5.0, 1.15)
	var from := cat.global_position
	var yaw := cat.yaw
	var start := from.z - LIP.z
	var t := 0.0
	var shut := false
	while t < DIVE:
		var dt: float = await travel.tick()
		if not travel.on: return
		t += dt
		var k := minf(t / DIVE, 1.0)
		cat.yaw = lerp_angle(yaw, PI, minf(k * 3.0, 1.0))
		# A flat cat turns about the edge of the crack: what is beyond it is below the floor, and the tail goes up a little before it follows.
		var pitch := -0.40 * smoothstep(0.05, 0.45, k)
		var along := lerpf(start, 0.46, k * k * (2.0 - k))          # metres from the edge to the middle of the cat
		var at := Vector3(lerpf(from.x, clampf(from.x, LIP.x - 0.12, LIP.x + 0.12), k), from.y * (1.0 - k), LIP.z) + Vector3(0.0, sin(pitch), cos(pitch)) * along
		travel.put(Transform3D(Basis(Vector3.UP, cat.yaw) * Basis(Vector3.RIGHT, pitch), at), Vector3(0.0, 0.0, 1.2), dt)
		travel.flat(smoothstep(0.0, 0.30, k), along)
		travel.film_to(Vector3(LIP.x + 0.27, 0.135, 2.13).lerp(Vector3(LIP.x + 0.12, 0.075, 2.52), k), Vector3(LIP.x, 0.025, LIP.z), k * 3.0)
		if not shut and k > 0.72 and get_parent().is_built:
			shut = true
			travel.eyes.shut(DIVE * 0.28)
	Sfx.play(&"cork_plop", LIP, 0.0, 0.8)
	if not shut:
		await _wait_for_it()
		if not travel.on: return
	travel.eyes.half(1.0)
	travel.unfilm()


## The cat is in the crack, and what is below it is not ready yet. Nobody has to look at a black picture: the light breathes, now and then something goes by down there, it ticks, somebody purrs, and the lens comes nearer.
func _wait_for_it() -> void:
	var under := get_parent()
	under.build(true)
	(World.cam as CatCamera)._show_cat(false)
	_purr = Sfx.loop_at(&"purr_deep", LIP + Vector3.DOWN * 0.25, -12.0, 0.55)
	_tock = 0.4
	var t := 0.0
	while not under.is_built:
		await get_tree().process_frame
		if not travel.on: return
		var dt := minf(get_process_delta_time(), 0.1)
		t += dt
		_tock -= dt
		if _tock <= 0.0:
			_tock = 1.25
			Sfx.play(&"clock_tick", LIP + Vector3.DOWN * 0.3, -7.0, 0.42)
		var near := smoothstep(0.0, 1.0, 1.0 - exp(-t * 1.1))          # until the light fills the picture
		travel.film_to(Vector3(LIP.x + 0.12, 0.075, 2.52).lerp(Vector3(LIP.x + 0.015, 0.027, 2.772), near), Vector3(LIP.x, lerpf(0.025, 0.021, near), LIP.z + 0.03), 1.0)
		var goes_by := smoothstep(0.35, 0.0, absf(fposmod(t, 2.9) - 1.5))
		_shine((1.0 + 0.16 * sin(t * TAU / 2.6)) * (1.0 - 0.65 * goes_by))
	_hush()
	travel.eyes.shut(0.13)
	t = 0.0
	while t < 0.15 and travel.on: t += await travel.tick()
	_shine()


## Out of the sleeve, down the velvet on the belly, and the player has it again. A low lens comes down behind it, and while the keys are free already it holds the hall for a moment.
func come_out() -> void:
	var cat := World.cat as Cat
	travel.take(Cat.Mode.GROUND, &"slide")
	travel.unflat()
	cat.yaw = -PI * 0.5
	var y := _velvet(SLEEVE.x, SLEEVE.z)
	var fall := 0.0
	travel.put(Transform3D(Basis(Vector3.UP, cat.yaw), Vector3(SLEEVE.x, y, SLEEVE.z)), Vector3.ZERO, 0.0)
	cat.reset_physics_interpolation()
	if cat.camera: cat.camera.snap()
	_film = 0.0
	_lens_at = Vector3.ZERO
	travel.lead(_look_after)
	if travel.is_leading(): _dim()
	for i in 3:          # the first pictures of the hall take long, nobody has to see that
		await get_tree().process_frame
		if not travel.on: return
	_film = 0.0
	travel.eyes.open(0.28)
	Sfx.play(&"cloth_whip", cat.global_position, -4.0, 0.9)
	Grains.burst(&"fluff", cat.global_position + Vector3(0.1, 0.12, 0.0), 8, 0.5, Color(0.62, 0.60, 0.55))
	var t := 0.0
	var x := SLEEVE.x
	var lean := 0.0
	while t < SLIDE:
		var dt: float = await travel.tick()
		if not travel.on: return
		t += dt
		var k := minf(t / SLIDE, 1.0)
		var was := x
		x = lerpf(SLEEVE.x, STOP_AT, k * k * (2.2 - 1.2 * k))          # it gathers speed, and the velvet takes a little of it back at the end
		fall += 9.8 * dt
		var ground := _velvet(x, SLEEVE.z)
		var next := maxf(y - fall * dt, ground)
		if next <= ground + 0.001: fall = maxf((y - next) / dt, 0.0) * 0.9
		lean = lerpf(lean, atan2(next - y, maxf(x - was, 0.004)), 1.0 - exp(-dt * 16.0))
		travel.put(Transform3D(Basis(Vector3.UP, cat.yaw) * Basis(Vector3.RIGHT, clampf(lean, -1.0, 0.5)), Vector3(x, next, SLEEVE.z)), Vector3((x - was) / dt, (next - y) / dt, 0.0), dt)
		y = next
	Sfx.play(&"thud_fabric", cat.global_position, -5.0, 0.9)
	cat._safe.assign([Transform3D(Basis(Vector3.UP, cat.yaw), cat.global_position)])
	travel.give(Vector3(LEFT, 0.0, 0.0), true)
	var times: Array = FIRST if get_parent().visits <= 1 else LATER
	if travel.is_leading(): travel.let_go(times[0], times[1])
	else: travel.look_flat()
	cat.attention = AMAZED
	get_tree().create_timer(times[0] + 0.5, false).timeout.connect(func() -> void: if is_instance_valid(cat) and cat.attention is Vector3 and cat.attention == AMAZED: cat.attention = null)


## The height of what one slides on. In the sleeve it is the lining, which has no body.
func _velvet(x: float, z: float) -> float:
	if x < ROLL + 0.02: return 4.0 + (ROLL + 0.02 - x) * 0.5
	return travel.floor_at(Vector3(x, 4.9, z), 0.0, 3.0, 2.4)


## Where the lens is, in every picture: in the sleeve right behind the cat, down the velvet low above it, and then it stays and lifts its look to the sky.
func _look_after(dt: float) -> Array:
	_film += dt
	var cat := (World.cat as Cat).get_global_transform_interpolated().origin
	var way := clampf((cat.x - SLEEVE.x) / (STOP_AT - SLEEVE.x), 0.0, 1.0)
	var x := minf(cat.x - lerpf(0.45, lens.behind, smoothstep(0.0, 0.6, way)), RESTS - lens.behind)
	var z: float = lens.side * smoothstep(0.05, 0.9, way)
	var want := Vector3(x, _velvet(x, z) + lerpf(0.46, lens.above, smoothstep(0.5, 1.0, way)), z)
	_lens_at = want if _lens_at == Vector3.ZERO else _lens_at.lerp(want, 1.0 - exp(-dt * 13.0))
	var up := lerpf(-0.45, lens.up, smoothstep(0.50, 1.50, _film))
	var turn := -PI * 0.5 + float(lens.turn) * smoothstep(0.2, 1.2, _film)
	var creeps := Vector3.RIGHT * CREEPS * maxf(_film - 1.5, 0.0)
	return [Transform3D(Basis.from_euler(Vector3(up, turn, 0.0)), _lens_at + creeps), lerpf(80.0, lens.wide, smoothstep(0.5, 1.5, _film))]


## The cat stands in the shade for the picture, and what is behind the lens does not shine into it. When the lens lets go, the light comes back as slowly as an eye gets used to it.
func _dim() -> void:
	var air: Node = get_parent().get(&"air")
	if air == null: return
	_desk = air.get_node_or_null(^"Overlook") as Light3D
	if _desk and _desk_bright < 0.0: _desk_bright = _desk.light_energy
	_shade = 1.0
	set_process(true)


func _process(dt: float) -> void:
	if not travel.is_leading() or travel.is_going_back(): _shade = maxf(_shade - dt / LIGHTER, 0.0)
	if not get_parent().inside: _shade = 0.0
	if _desk: _desk.light_energy = _desk_bright * lerpf(1.0, LAMP_LOW, smoothstep(0.0, 1.0, _shade))
	if _shade <= 0.0:
		set_process(false)
		return
	var at := World.cat.global_position + Vector3(0.0, 0.15, 0.0)
	var share: Vector3 = Air.COAT * lerpf(1.0, COAT_LOW, smoothstep(0.0, 1.0, _shade))
	RenderingServer.global_shader_parameter_set(&"sky_up", Air.light_at(at, Vector3.UP) * share / 0.8)
	RenderingServer.global_shader_parameter_set(&"sky_side", (Air.light_at(at, Vector3.RIGHT) + Air.light_at(at, Vector3.LEFT) + Air.light_at(at, Vector3.BACK) + Air.light_at(at, Vector3.FORWARD)) * share / 3.2)
	RenderingServer.global_shader_parameter_set(&"sky_down", Air.light_at(at, Vector3.DOWN) * share / 0.8)


func stop() -> void:
	_pushed = 0.0
	if _purr: _hush()
	travel.stop()


func _leave_big_thing(cat: Cat) -> void:
	var p := cat.holding as Prop if is_instance_valid(cat.holding) else null
	if p == null or p.look.box.get_longest_axis_size() <= FAT: return
	var mouth := cat.get_node_or_null(^"Mouth") as CatMouth
	if mouth: mouth.drop()
	Bus.thought.emit("Too fat for the crack.", 2.5)
