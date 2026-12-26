extends Node3D
## The way down: below the sofa one board of the floor stands up by two fingers, and light comes out where no light should be. This node stays in the house and is awake there, so it is cheap.
## Under.enter calls go_down() before the dark and come_out() after it. stop() breaks off whatever goes on.

const Travel := preload("res://src/under/travel.gd")
const Away := preload("res://src/under/away.gd")

const LIP := Vector3(-0.83, 0.0, 2.84)         ## the middle of the open edge of the board, beside the middle leg of the sofa
const WIDE := 0.50                             ## how long the board is
const DEEP := 0.125
const OPEN := 0.040                            ## so high it stands
const NEAR := 0.27                             ## the cat is so far beside the middle at most
const PUSH := 0.25                             ## seconds of walking on until it flows
const FAT := 0.12                              ## a longer thing in the mouth stays in the house
const DIVE := 0.46
const SLEEVE := Vector3(20.2, 4.2, 0.0)        ## it comes out of the giant sleeve here
const STOP_AT := 22.72                         ## and from here on it is on its own paws
const SLIDE := 0.92

var travel: Travel
var cost_usec := 0
var _pushed := 0.0
var _look: Node3D
var _lamp: SpotLight3D
var _glass: ShaderMaterial
var _tock := 0.0
var _purr := 0
var _wait := 0.0
var _began := false


func _ready() -> void:
	travel = Travel.new(self)
	process_mode = Node.PROCESS_MODE_PAUSABLE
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
func _shine() -> void:
	var e: float = clampf(World.light.exposure, 0.2, 8.0) if World.light else 1.0
	_glass.set_shader_parameter(&"glow", 0.62 / e)
	_lamp.light_energy = 0.22 / pow(e, 0.8)


# --- does the cat come? ---

func _physics_process(dt: float) -> void:
	var under := get_parent()
	if under.inside or under.is_travelling or World.state != &"playing" or World.cat == null: return
	var t0 := Time.get_ticks_usec()
	var cat := World.cat as Cat
	var off := cat.global_position - LIP
	if not _began and World.is_booted and Plan.room_at(cat.global_position) == &"living":
		_began = true
		under.build()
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

## The cat pours itself into the crack, nose first. Afterwards the eyes are shut.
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
		if not shut and k > 0.72:
			shut = true
			travel.eyes.shut(DIVE * 0.28)
	Sfx.play(&"cork_plop", LIP, 0.0, 0.8)
	travel.eyes.half(1.0)
	travel.unfilm()


## Out of the sleeve, down the velvet on the belly, and the player has it again.
func come_out() -> void:
	var cat := World.cat as Cat
	travel.take(Cat.Mode.GROUND, &"slide")
	travel.unflat()
	cat.yaw = -PI * 0.5
	var y := travel.floor_at(SLEEVE, 0.25, 3.0, SLEEVE.y)
	var fall := 0.0
	travel.put(Transform3D(Basis(Vector3.UP, cat.yaw), Vector3(SLEEVE.x, y, SLEEVE.z)), Vector3.ZERO, 0.0)
	cat.reset_physics_interpolation()
	if cat.camera: cat.camera.snap()
	for i in 3:          # the first pictures of the hall take long, nobody has to see that
		await get_tree().process_frame
		if not travel.on: return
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
		var ground := travel.floor_at(Vector3(x, y, SLEEVE.z), 0.25, 6.0, y)
		var next := maxf(y - fall * dt, ground)
		if next <= ground + 0.001: fall = maxf((y - next) / dt, 0.0) * 0.9
		lean = lerpf(lean, atan2(next - y, maxf(x - was, 0.004)), 1.0 - exp(-dt * 16.0))
		travel.put(Transform3D(Basis(Vector3.UP, cat.yaw) * Basis(Vector3.RIGHT, clampf(lean, -1.0, 0.5)), Vector3(x, next, SLEEVE.z)), Vector3((x - was) / dt, (next - y) / dt, 0.0), dt)
		y = next
	Sfx.play(&"thud_fabric", cat.global_position, -5.0, 0.9)
	cat._safe.assign([Transform3D(Basis(Vector3.UP, cat.yaw), cat.global_position)])
	travel.give(Vector3(1.5, 0.0, 0.0))


func stop() -> void:
	_pushed = 0.0
	travel.stop()


func _leave_big_thing(cat: Cat) -> void:
	var p := cat.holding as Prop if is_instance_valid(cat.holding) else null
	if p == null or p.look.box.get_longest_axis_size() <= FAT: return
	var mouth := cat.get_node_or_null(^"Mouth") as CatMouth
	if mouth: mouth.drop()
	Bus.thought.emit("Too fat for the crack.", 2.5)
