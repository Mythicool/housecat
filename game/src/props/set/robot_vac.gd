class_name RobotVac
extends AnimatableBody3D
## The robot vacuum. It drives out at eleven o'clock, or when the cat steps on its big button, visits the rooms and goes home.
## It has no map. It steers to where it wants to go, bumps, backs up, turns by chance and tries again, like the cheap ones.
## The cat can ride on it: it is a moving floor. What it can do wrong:
##   it eats heaps, shards, buttons and coins, that is its job      it drives through puddles and draws the milk through the house (Smear)
##   it swallows a sock, a glove or a feather and gets stuck, and complains until somebody helps: a paw on it, a step on the button, or Robin with help()
##   three strokes on it within two seconds make it angry (rage): it drives at 2.4 m/s for 18 s with red eyes, hunts what moves, and nobody can stop it. A meow calls it: it comes in a straight line.
##     The cat that sits on it holds on and steers a little. The jump key in the moment of a bump shoots it away. A sock it spits out. Afterwards it is ashamed and goes home.
## RobotVac.now   start(by)   go_home()   help()   is_stuck()   rage()   calm()   lure(point)   state: DOCK LEAVE DRIVE BACK TURN STUCK RAGE
## Bus: cat_did(ride), cute(ride), mischief: robot_on 4, robot_sock 25, robot_smear 15. Bus.event_started(&"robot") and event_ended.

enum { DOCK, LEAVE, DRIVE, BACK, TURN, STUCK, RAGE }
const RADIUS := 0.165
const HIGH := 0.088              ## of the lid. The turret stands above it
const SPEED := 0.27
const SPIN := 2.1                ## radians per second
const SEE := 1 << 12             ## a picture layer of its own, see MoverLamps
const STAY := 24.0               ## seconds of cleaning in one room
const FURY := 2.4                ## metres per second when it is angry
const CHARGE := 3.1              ## towards a meow
const FURY_LONG := 18.0
const RODEO := 0.45              ## seconds after a bump in which the jump key shoots the rider away
const PATIENCE := 3.0            ## seconds in which the next stroke counts. So long it stands still and looks
const RED := Color(1.0, 0.05, 0.02)
const JAMS: Array[StringName] = [&"sock", &"glove", &"feather", &"hair_tie", &"toy_mouse", &"scarf", &"hand_towel", &"hat"]
const SNACKS: Array[StringName] = [&"button", &"coin", &"dice", &"lip_balm", &"twig"]
## Its round. The door from the utility room to the hall opens towards the robot, so it can only be pushed open on the way back.
const ROUND: Array[Dictionary] = [{"room": &"kitchen", "to": Vector3(-3.9, 0, -2.6)}, {"room": &"living", "to": Vector3(-3.3, 0, 1.6)}, {"room": &"hall", "to": Vector3(0.7, 0, -1.7)}]

static var _own_map: HumanMap    ## only when there is no Robin

static var now: RobotVac

var state := DOCK
var eaten := 0.0                 ## how much dirt is in it
var jam: Prop                    ## what it choked on
var ridden := 0.0                ## seconds that the cat has been on it
var trip := 0                    ## how many times it has driven out today

var _home := Transform3D.IDENTITY
var _yaw := 0.0
var _leg := 0
var _goals: Array[Vector3] = []
var _clean := 0.0                ## seconds left in this room
var _back := 0.0
var _turn := 0.0
var _free_way := 0.0             ## seconds that it drives straight on before it steers again
var _tries := 0
var _lost := 0                   ## times that it looked for a new way
var _since := 0.0                ## seconds without coming nearer to the goal
var _best := INF
var _hum := -1
var _sad := 0.0
var _brush: Node3D
var _eyes: Array[Node3D] = []
var _look := Node3D.new()
var _led: ShaderMaterial
var _wobble := 0.0
var _shape := CylinderShape3D.new()
var _q := PhysicsShapeQueryParameters3D.new()
var _slow := 0
var _was_on := false
var _smear: Smear
var _wet: StringName = &""
var _wet_left := 0.0
var _pupil := Vector2.ZERO
var _pupil_speed := Vector2.ZERO
var _y := 0.0
var _said := {}
var _going_home := false
var _rider := false              ## the cat sits on it with the key "use"
var stay := STAY
var _feeler := 0
var _floor := PackedFloat32Array([0.0, 0.0, 0.0])
var _dirt_at := Vector3.INF
var raging := 0.0                ## seconds left
var strokes := 0                 ## on its button, in the last two seconds
var bumped := -9.0               ## when it ran into something, seconds of its own clock
var clock := 0.0
var _stroke_at := -9.0
var _blink := 0.0
var _call := Vector3.INF         ## from there somebody has meowed
var _call_left := 0.0
var _hunt := 0.0                 ## seconds until it looks for something else
var _fear := 0.0                 ## seconds until Robin is asked again to get the feet off the floor
var _prey := Vector3.INF
var _swing := 0.0                ## radians that it still turns after a bump
var _spit := -1.0                ## seconds until the sock flies
var _held_on := 0.0
var _ashamed := 0.0
var _hits_at := {}               ## body -> time
var _dot := Vector3.INF          ## something that it follows for a moment, see lure()
var _dot_left := 0.0
var _iris: Array[MeshInstance3D] = []


static func place(dock: Node3D) -> RobotVac:
	var r := RobotVac.new()
	r.name = "RobotVac"
	World.stage.add_child(r)
	# the front of the dock looks west
	r._home = dock.global_transform * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-0.165, 0.016, 0))
	r.global_transform = r._home
	r._yaw = r._home.basis.get_euler().y
	r._y = r._home.origin.y
	return r


func _ready() -> void:
	now = self
	sync_to_physics = false
	collision_layer = World.L_FURNITURE
	collision_mask = 0
	set_meta("surf", &"plastic")
	var c := CollisionShape3D.new()
	var s := CylinderShape3D.new()
	s.radius = RADIUS
	s.height = HIGH - 0.012
	c.shape = s
	c.position.y = 0.012 + s.height * 0.5
	add_child(c)
	_shape.radius = RADIUS + 0.004
	_shape.height = 0.045
	_q.shape = _shape
	_q.exclude = [get_rid()]
	add_child(_look)
	_draw_it()
	MoverLamps.add(_look, SEE, 0.06)
	var seat := Ride.new()
	seat.robot = self
	seat.put_on(self, Vector3(0, HIGH, 0), 0.14)
	Bus.hour_passed.connect(func(hour: int, _day: int) -> void:
		if hour == 11 and state == DOCK: start(&"clock"))
	Bus.cat_meowed.connect(func(_kind: StringName, pos: Vector3) -> void:
		if state != RAGE or pos.distance_to(global_position) > 7.0 or cat_on(): return
		_call = Vector3(pos.x, 0.0, pos.z)
		_call_left = 2.6
		_swing = 0.0
		Sfx.play(&"robot_beep", global_position, 0.0, 1.9))
	Bus.spells_end.connect(func(why: StringName) -> void: if why in [&"title", &"quit", &"vet", &"bath_day"]: calm())
	HumanMind.add_scene(&"robot_rage", _scene)


func _exit_tree() -> void:
	if now == self: now = null


func _draw_it() -> void:
	var k := Kit.new()
	var gloss := Mats.of("gloss")
	var shell := Mats.of("plastic")
	var tyre := Mats.of("rubber")
	var steel := Mats.of("brushed_metal")
	_housing(k, gloss, shell, tyre)
	_scanner(k, gloss, shell)
	_undercarriage(k, shell, tyre, gloss)
	# One instance for all exposed metal and the original live indicator.
	var b := Kit.new()
	_contacts(b, steel)
	_button(k, b, shell, steel)
	k.build(_look, "Robot", Kit.HERE, false)
	b.build(_look, "Button", Kit.HERE, false)
	_glow(0.6, Color(0.25, 1.0, 0.45))
	_eyes_and_brush(gloss, shell)
	# One moving shadow for the complete chassis, including the two tyres.
	var shade := Kit.new()
	shade.lathe([[0, 0.007], [0.15, 0.007], [0.165, 0.021], [0.165, 0.070],
		[0.15, HIGH], [0, HIGH]], Kit.HERE, shell, 0, 28)
	shade.lathe([[0.041, 0.087], [0.041, 0.107], [0, 0.107]], Vector3(0, 0, 0.055), shell, 0, 12)
	for s: float in [-1.0, 1.0]:
		shade.box(Vector3(0.020, 0.011, 0.031), Vector3(0.115 * s, 0.0055, 0.033), shell, 0)
	var shadow := shade.build(_look, "RobotShadow")
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY


static func _housing(k: Kit, gloss: Material, shell: Material, tyre: Material) -> void:
	k.tint = Color("3a4143")
	k.lathe([[0, 0.007], [0.149, 0.007], [0.155, 0.009], [0.161, 0.014],
		[0.1645, 0.027], [0.1645, 0.066], [0.1625, 0.070], [0.157, 0.074],
		[0.157, 0.076], [0.106, 0.085], [0, 0.085]], Kit.HERE, shell, 0, 64)
	# A thin dark return under the lid catches light along its open seam.
	k.tint = Color("161c1e")
	k.lathe([[0.162, 0.070], [0.162, 0.072], [0.1585, 0.073], [0.155, 0.075]],
		Kit.HERE, tyre, 0, 64)
	k.tint = Color("e6e3db")
	k.lathe([[0.156, 0.073], [0.160, 0.0735], [0.160, 0.0755], [0.156, 0.083],
		[0.152, 0.0856], [0.149, 0.0865], [0.104, 0.0873], [0.102, 0.0866],
		[0.102, 0.0846]], Kit.HERE, gloss, 0, 64)
	k.lathe([[0.1007, 0.0846], [0.1007, 0.0869], [0.0996, HIGH], [0, HIGH]],
		Kit.HERE, gloss, 0, 64)
	# Outer edge of the bumper faces away from the chassis. The adhesive
	# backs of the two eyes sit against the flat part between the two beads.
	var arc := []
	for i in 33:
		var a := lerpf(1.62, -1.62, i / 32.0)
		arc.append(Vector3(sin(a) * 0.164, 0.046, -cos(a) * 0.164))
	k.tint = Color("323838")
	k.trim([[-0.002, -0.024], [0.0025, -0.024], [0.005, -0.021], [0.005, -0.018],
		[0.0042, -0.017], [0.0042, 0.014], [0.005, 0.015], [0.005, 0.019],
		[0.0035, 0.021], [-0.001, 0.021]], arc, Vector3.UP, tyre, false, 0)
	for s: float in [-1.0, 1.0]:
		# Recessed proximity windows, with a lip and an offset receiver.
		var a := s * 0.87
		var dir := Vector3(sin(a), 0, -cos(a))
		var window := Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.RIGHT, -PI * 0.5),
			dir * 0.167 + Vector3.UP * 0.045)
		k.tint = Color("525e60")
		k.lathe([[0.009, 0], [0.009, 0.002], [0.008, 0.0028], [0.0065, 0.0028],
			[0.0065, 0.0018]], window, shell, 0, 18)
		k.tint = Color("121f23")
		k.lathe([[0.0066, 0.0018], [0.005, 0.0026], [0, 0.0032]], window, gloss, 0, 18)
		# Louvres run around either side of the removable dirt bin.
		for i in 18:
			var v := s * (0.47 + i * 0.049)
			var normal := Vector3(sin(v), 0, cos(v))
			var at := normal * 0.16465 + Vector3.UP * 0.045
			var h := Vector3.UP.cross(normal) * 0.0021
			var y := Vector3.UP * (0.012 if i > 0 and i < 17 else 0.009)
			k.tint = Color("0b1010")
			k.quad(at + h + y, at + h - y, at - h - y, at - h + y, tyre)
			k.tint = Color("485150")
			k.quad(at - h + y, at - h - y, at - h * 1.27 - y, at - h * 1.27 + y, shell)
	k.tint = Color("141a1b")
	k.extrude(Kit.round_rect(0.062, 0.029, 0.007, 3), 0.005, Vector3(0, 0.05, 0.163), tyre, 0.001)
	k.tint = Color("676f70")
	k.extrude(Kit.round_rect(0.056, 0.022, 0.006, 2), 0.004, Vector3(0, 0.05, 0.165), shell, 0.001)
	k.tint = Color("505757")
	for i in 3: k.box(Vector3(0.034, 0.0012, 0.0015), Vector3(0, 0.046 + i * 0.004, 0.167), tyre, 0)


static func _scanner(k: Kit, gloss: Material, shell: Material) -> void:
	k.frame = Kit.put(0, 0, 0.055)
	k.tint = Color("303639")
	k.lathe([[0.043, 0.0875], [0.043, 0.089], [0.042, 0.090], [0.041, 0.090],
		[0.041, 0.092], [0.037, 0.092], [0.037, 0.1005], [0.041, 0.1005],
		[0.041, 0.1035], [0.040, 0.105], [0.0385, 0.1065], [0, 0.107]],
		Kit.HERE, shell, 0, 40)
	# Recess the optical drum beneath a clear, continuous protective skirt.
	k.tint = Color("111a1d")
	k.lathe([[0.0373, 0.092], [0.0373, 0.1005]], Kit.HERE, gloss, 0, 40)
	for i in 6:
		var a := TAU * i / 6.0
		var port := Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, PI * 0.5),
			Vector3(sin(a) * 0.037, 0.0963, cos(a) * 0.037))
		k.tint = Color("586164")
		k.lathe([[0.0038, 0], [0.0038, 0.0013], [0.0028, 0.0013]], port, shell, 0, 10)
		k.tint = Color("213942")
		k.lathe([[0.0029, 0.0012], [0, 0.0023]], port, gloss, 0, 10)
	k.tint = Color.WHITE
	k.lathe([[0.0405, 0.092], [0.0405, 0.1005]], Kit.HERE, "glass", 0, 40)
	k.tint = Color("171d1f")
	k.lathe([[0.034, 0.1067], [0.0333, 0.1067]], Kit.HERE, gloss, 0, 40)
	k.tint = Color("424a4c")
	k.lathe([[0.0334, 0.1066], [0.0326, 0.107], [0, 0.1072]], Kit.HERE, shell, 0, 40)
	k.frame = Kit.HERE


func _button(k: Kit, b: Kit, shell: Material, metal: Material) -> void:
	var base := Vector3(0, 0, -0.060)
	k.tint = Color("272e31")
	k.lathe([[0.0223, 0.0878], [0.0217, 0.089], [0.016, 0.089], [0.016, 0.0878]], base, shell, 0, 36)
	b.lathe([[0.0165, 0.0872], [0.0165, 0.0894], [0.0157, 0.0904], [0, 0.0904]], base, metal, 0, 36)
	_led = Fixtures.glow_mat(Color(0.25, 1.0, 0.45)) as ShaderMaterial
	b.lathe([[0.0182, 0.0872], [0.0186, 0.0894], [0.0206, 0.0894], [0.0210, 0.0872]], base, _led, 0, 36)
	# Printed power symbol on the surface of the brushed button.
	var centre := base + Vector3.UP * 0.09052
	k.tint = Color("182426")
	for i in 23:
		var a := 0.54 + (TAU - 1.08) * i / 23.0
		var d := Vector3(sin(a), 0, cos(a))
		var e := Vector3(sin(a + (TAU - 1.08) / 23.0), 0, cos(a + (TAU - 1.08) / 23.0))
		k.quad(centre + d * 0.0083, centre + d * 0.0065, centre + e * 0.0065, centre + e * 0.0083, shell)
	k.quad(centre + Vector3(-0.0009, 0, -0.001), centre + Vector3(0.0009, 0, -0.001),
		centre + Vector3(0.0009, 0, 0.0094), centre + Vector3(-0.0009, 0, 0.0094), shell)


## Charging shoes land at y=19.5 mm on the dock. The screws share the
## button's metal surface, so no moving material is needed for each part.
static func _contacts(k: Kit, steel: Material) -> void:
	k.tint = Color("d6bf8b")
	for s: float in [-1.0, 1.0]:
		k.extrude(Kit.round_rect(0.015, 0.019, 0.003, 2), 0.003,
			Kit.put(s * 0.067, 0.005, 0.135, 0, 90), steel, 0.0006)
	k.tint = Color("b9bebc")
	for i in 6:
		var a := TAU * i / 6.0 + 0.37
		k.lathe([[0.0035, 0.0001], [0.003, 0.0011], [0.0016, 0.0011],
			[0.0013, 0.0006]], Kit.put(sin(a) * 0.140, 0.0067, cos(a) * 0.140, 0, 180), steel, 0, 10)
	k.tint = Color.WHITE


static func _undercarriage(k: Kit, shell: Material, tyre: Material, gloss: Material) -> void:
	# The drive wheels sit over the two tracks of the charging mat. Only
	# the tread below the suspension opening needs modelling.
	for s: float in [-1.0, 1.0]:
		k.frame = Kit.put(0.115 * s, 0, 0.033)
		k.tint = Color("191f20")
		k.extrude(Kit.round_rect(0.031, 0.055, 0.006, 2), 0.002,
			Kit.put(0, 0.0065, 0, 0, 90), tyre, 0.0005)
		k.tint = Color("282d30")
		var band := []
		for i in 11:
			var a := -0.78 + 0.156 * i
			band.append(Vector3(0, 0.029 - 0.0278 * cos(a), 0.0278 * sin(a)))
		k.trim([[0.009, 0.010], [0.001, 0.010], [0, 0.009], [0, -0.009],
			[0.001, -0.010], [0.009, -0.010]], band, Vector3.RIGHT, tyre, false, 0)
		k.tint = Color("50595b")
		for i in 9:
			var a := -0.62 + i * 0.155
			var step := Transform3D(Basis(Vector3.RIGHT, -a), Vector3(0, 0.029, 0))
			k.box(Vector3(0.020, 0.0016, 0.0027), step * Kit.put(0, -0.0282, 0, 11.0 * s), tyre, 0)
		k.frame = Kit.HERE
		k.tint = Color("181b1e")
		k.extrude(Kit.round_rect(0.019, 0.022, 0.004, 2), 0.016, Kit.put(s * 0.067, 0.0135, 0.135, 0, 90), tyre, 0.0006)
		k.tint = Color("627071")
		k.lathe([[0.010, 0], [0.010, 0.001], [0.008, 0.0015]], Kit.put(s * 0.066, 0.0069, -0.116, 0, 180), shell, 0, 12)
		k.tint = Color("121f25")
		k.lathe([[0.008, 0.0015], [0, 0.002]], Kit.put(s * 0.066, 0.0069, -0.116, 0, 180), gloss, 0, 12)
	# A gasketed battery hatch with central release and two slide arrows.
	k.tint = Color("171e20")
	k.extrude(Kit.round_rect(0.128, 0.074, 0.008, 2), 0.002, Kit.put(0, 0.0065, 0.058, 0, 90), tyre, 0.0005)
	k.tint = Color("40484b")
	k.extrude(Kit.round_rect(0.124, 0.070, 0.007, 2), 0.002, Kit.put(0, 0.006, 0.058, 0, 90), shell, 0.0005)
	k.tint = Color("222a2e")
	k.box(Vector3(0.032, 0.0016, 0.015), Vector3(0, 0.0048, 0.086), tyre, 0)
	k.tint = Color("636e71")
	for i in 3: k.box(Vector3(0.022, 0.0013, 0.0015), Vector3(0, 0.0037, 0.083 + i * 0.003), shell, 0)
	for s: float in [-1.0, 1.0]:
		var p := Vector3(0.047 * s, 0.00485, 0.08)
		k.quad(p + Vector3(-0.005, 0, 0), p + Vector3(-0.0004, 0, 0.005),
			p + Vector3(0.0004, 0, 0.005), p + Vector3(0.005, 0, 0), shell)
	# Ball caster and the return flange of its socket.
	k.tint = Color("181d20")
	k.lathe([[0.023, 0], [0.022, 0.0016], [0.019, 0.002], [0, 0.002]],
		Kit.put(0, 0.007, -0.115, 0, 180), tyre, 0, 24)
	k.tint = Color("9ba49f")
	k.lathe([[0.013, -0.001], [0.011, 0.002], [0.009, 0.004],
		[0.006, 0.006], [0, 0.007]], Kit.put(0, 0.007, -0.115, 0, 180), shell, 0, 18)
	# Lift-out roller cassette and two comb guards. The rubber vanes meet
	# in a chevron to feed the middle of the suction channel.
	k.tint = Color("566165")
	k.extrude(Kit.round_rect(0.182, 0.056, 0.006, 2), 0.0018, Kit.put(0, 0.007, -0.028, 0, 90), shell, 0.0005)
	k.tint = Color("141c1e")
	k.box(Vector3(0.164, 0.0015, 0.041), Vector3(0, 0.0066, -0.028), tyre, 0)
	k.tint = Color("4c5c5c")
	var drum := func(u: float, v: float) -> Vector3:
		var a := 0.57 - 1.14 * v
		return Vector3(0.158 * (u - 0.5), 0.0249 - 0.022 * cos(a), -0.028 + 0.022 * sin(a))
	k.sheet(1, 10, drum, Kit.HERE, tyre, Vector2(0.158, 0.025))
	for s: float in [-1.0, 1.0]:
		k.tint = Color("97b3ae")
		k.box(Vector3(0.0065, 0.0022, 0.023), Vector3(s * 0.086, 0.0054, -0.028), shell, 0)
		# A row of short, splayed tufts between the flexible blades. The gap
		# after the third bundle leaves room for the guard wire.
		for start: float in [0.003, 0.016, 0.029, 0.048, 0.063]:
			for j in 6:
				var x := start + j * 0.00143
				var z := -0.028 - x * 0.086
				var foot := Vector3(s * x, 0.004, z)
				var tip := Vector3(s * (x + 0.00025 * (j - 2.5)), 0.0021, z - 0.005 - 0.00042 * sin(530.0 * x))
				k.tint = Color("c7b087") if j % 2 else Color("ad966f")
				k.tube([foot, tip], [0.00082, 0.00048], Kit.HERE, shell, false, 0, 3)
		k.tint = Color("86a6a2")
		k.tube([Vector3(s * 0.078, 0.0031, -0.028), Vector3(s * 0.043, 0.0032, -0.023),
			Vector3(0, 0.0048, -0.018)], 0.00085, Kit.HERE, shell, false, 0, 6)
		k.tint = Color("6d7779")
		k.tube([Vector3(s * 0.041, 0.0066, -0.052), Vector3(s * 0.041, 0.0012, -0.041),
			Vector3(s * 0.041, 0.0012, -0.015), Vector3(s * 0.041, 0.0066, -0.004)],
			0.0011, Kit.HERE, shell, false, 0, 6)


func _eyes_and_brush(gloss: Material, shell: Material) -> void:
	var red_eye := Fixtures.glow_mat(RED) as ShaderMaterial
	red_eye.set_shader_parameter("body", Color("8c1710"))
	red_eye.set_shader_parameter("power", 1.6)
	# Robin gave it two stick-on eyes. Each pupil can travel 9.2 mm across
	# a white saucer. The clear edge stays behind the pupil even at full tilt.
	for s: float in [-1.0, 1.0]:
		var a := s * 0.27
		var eye := Node3D.new()
		eye.transform = Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.RIGHT, 0.16), Vector3(sin(a) * 0.1715, 0.056, -cos(a) * 0.1715))
		_look.add_child(eye)
		var e := Kit.new()
		var face := Kit.put(0, 0, 0, 0, -90)
		e.tint = Color("acb2b2")
		e.lathe([[0, -0.0075], [0.016, -0.0075], [0.0195, -0.003], [0.0205, 0.0], [0.0205, 0.0034]], face, gloss, 0, 36)
		e.tint = Color("fbfbf7")
		e.lathe([[0.0205, 0.0034], [0.0201, 0.0048], [0.019, 0.0051], [0.018, 0.0042],
			[0, 0.0042]], face, gloss, 0, 36)
		e.build(eye, "Eye", Kit.HERE, false)
		var pupil := Node3D.new()
		eye.add_child(pupil)
		var p := Kit.new()
		p.tint = Color("06090a")
		p.lathe([[0.010, 0.0037], [0.0105, 0.0049], [0.0097, 0.0064],
			[0.006, 0.0071], [0, 0.0073]], face, gloss, 0, 32)
		p.build(pupil, "Pupil", Kit.HERE, false)
		var hot := Kit.new()                       # when it is angry
		hot.lathe([[0.0121, 0.0038], [0.0125, 0.0049], [0.0114, 0.0063],
			[0.0096, 0.0069], [0.006, 0.0074], [0, 0.0076]], face, red_eye, 0, 32)
		var iris := hot.build(pupil, "Iris", Kit.HERE, false)
		iris.set_instance_shader_parameter(&"on", 1.0)
		iris.visible = false
		_iris.append(iris)
		_eyes.append(pupil)
	_brush = Node3D.new()
	_brush.position = Vector3(0.108, 0.010, -0.100)
	_look.add_child(_brush)
	var h := Kit.new()
	h.tint = Color("455254")
	h.lathe([[0, -0.007], [0.0085, -0.007], [0.011, -0.0055], [0.011, -0.003],
		[0.008, -0.001], [0.008, 0.002]], Kit.HERE, shell, 0, 16)
	h.tint = Color("b3bfbd")
	h.lathe([[0, -0.0077], [0.004, -0.0077], [0.0045, -0.007]], Kit.HERE, shell, 0, 12)
	h.tint = Color("2b3333")
	h.box(Vector3(0.006, 0.0003, 0.001), Vector3(0, -0.0078, 0), shell, 0)
	# Three swept ferrules. The tips trail the turning hub and just graze
	# the floor. All bristles stay in the single rotating brush mesh.
	for i in 3:
		h.frame = Kit.put(0, 0, 0, -120.0 * i)
		h.tint = Color("5f7976")
		h.tube([Vector3(0.007, -0.005, 0), Vector3(0.016, -0.0058, 0.001),
			Vector3(0.026, -0.0066, 0.001)], [0.0026, 0.0023, 0.002], Kit.HERE, shell, false, 0, 7)
		for j in 11:
			var fan := (j - 5) * 0.2
			var tip := 0.078 - 0.002 * absf(fan) + 0.001 * sin(3.7 * j + i)
			h.tint = Color("ded4b8") if j % 3 else Color("b3a68a")
			h.tube([Vector3(0.024, -0.0066, 0.001 + fan * 0.0015),
				Vector3(0.047, -0.0083, 0.001 + fan * 0.0045),
				Vector3(tip, -0.00955, -0.005 + fan * 0.0105)],
				[0.0008, 0.00065, 0.00037], Kit.HERE, shell, false, 0, 4)
	h.build(_brush, "Brush", Kit.HERE, false)


func _glow(on: float, color: Color) -> void:
	_led.set_shader_parameter("light", color)
	for g: Node in _look.get_node("Button").find_children("*", "GeometryInstance3D", true, false): (g as GeometryInstance3D).set_instance_shader_parameter(&"on", on)
	(_look.get_node("Button") as GeometryInstance3D).set_instance_shader_parameter(&"on", on)


# =====================================================================  orders

func is_stuck() -> bool:
	return state == STUCK


func start(by: StringName = &"cat") -> void:
	if state != DOCK: return
	trip += 1
	state = LEAVE
	_back = 0.75
	_leg = 0
	_going_home = false
	_said.clear()
	Sfx.play(&"robot_chime", global_position)
	_hum = Sfx.loop(&"robot", self)
	_glow(1.0, Color(0.25, 1.0, 0.45))
	World.noise(global_position, 0.4, &"robot", self)
	Bus.event_started.emit(&"robot")
	if by == &"cat": _once(&"robot_on", 4)


func go_home() -> void:
	if state == DOCK: return
	_going_home = true
	var door := Vector3(-2.15, 0, -3.87)            # through the kitchen: that door stands open
	var room := Plan.room_at(global_position)
	_goals = [] as Array[Vector3]
	if room == &"kitchen": _goals = _way_to(door)
	elif room != &"utility":
		_goals = _way_to(Vector3(-2.25, 0, -1.70))   # the map believes that the other door is open, so the kitchen comes first
		_goals.append_array(_way_to(door, _goals[-1]))
	if not _goals.is_empty(): _goals.append(Vector3(-1.10, 0, -3.80))
	_goals.append(_home.origin + Vector3(-0.42, 0, 0))
	_clean = 0.0
	_fresh_goal()


## Pulls out what it choked on. The thing lies beside it afterwards.
func help() -> void:
	if state != STUCK: return
	if is_instance_valid(jam):
		jam.visible = true
		jam.collision_layer = World.L_PROPS
		jam.global_position = global_transform * Vector3(0.0, 0.06, 0.26)
		jam.carried = false
		jam.freeze = false
		jam.linear_velocity = global_basis.z * 0.8 + Vector3.UP
	jam = null
	state = BACK
	_back = 0.10
	_turn = 1.6
	_glow(1.0, Color(0.25, 1.0, 0.45))
	_hum = Sfx.loop(&"robot", self)
	Sfx.play(&"robot_chime", global_position)


## A paw hits it.
func shove(_at: Vector3, impulse: Vector3) -> void:
	_wobble = 1.0
	var c := World.cat as Cat
	if c and c.gesture == &"swat" and c.global_position.distance_to(global_position) < 0.8 and _stroke(): return
	Sfx.impact(&"skin", &"plastic", 1.6, global_position, 0.3)
	if state == STUCK: help()
	elif strokes > 0: return                       # it stops and waits for what comes next, see _waits()
	elif state == DRIVE:
		_turn = signf(global_basis.x.dot(impulse) + 0.001) * randf_range(0.6, 1.5)
		state = TURN


# =====================================================================  the rage

## One stroke on the button. After the first one it blinks amber, after the second one faster and beeps higher, and the third one it does not forgive. True: that was the third.
func _stroke() -> bool:
	if state == RAGE or clock - _stroke_at < 0.12: return state == RAGE
	strokes = strokes + 1 if clock - _stroke_at < PATIENCE else 1
	_stroke_at = clock
	Sfx.play(&"robot_beep", global_position, 0.0, [1.0, 1.26, 1.5][mini(strokes, 3) - 1])
	if strokes < 3: return false
	rage()
	return true


## Is the cat on it, however it got there?
func cat_on() -> bool:
	var c := World.cat as Cat
	return c != null and (_rider or c.mode == Cat.Mode.RIDE and c.stunt.on == self or c.floor_body == self and c.mode == Cat.Mode.GROUND)


## Angry, for 18 seconds. Also for others: static, a loudspeaker that has misunderstood.
func rage(_by: StringName = &"cat") -> void:
	if state == DOCK:
		trip += 1
		_going_home = false
		_said.clear()
		Bus.event_started.emit(&"robot")
		_once(&"robot_on", 4)
	if state == RAGE:
		raging = FURY_LONG
		return
	state = RAGE
	raging = FURY_LONG
	strokes = 0
	_ashamed = 0.0
	_held_on = 0.0
	_call_left = 0.0
	_hunt = 0.0
	_swing = 0.0
	_goals.clear()
	if is_instance_valid(jam): _spit = 0.5
	Sfx.stop(_hum, 0.1)
	_hum = Sfx.loop(&"robot_rage", self)
	for i in 3: get_tree().create_timer(i * 0.11, false).timeout.connect(func() -> void: Sfx.play(&"robot_beep", global_position, 3.0, [1.5, 1.9, 2.4][i]))
	_glow(1.0, RED)
	for i in _iris: i.visible = true
	_wobble = 1.0
	World.noise(global_position, 0.7, &"robot", self)
	_frighten(14.0)                               # also when they have to get up from the floor first


## Robin is asked again as long as it is angry: a thing that hits them in between ends the flight, and then they walked past it as if nothing were wrong.
func _frighten(seconds: float) -> void:
	_fear = 3.0
	var mind: Variant = World.human.get("mind") if World.human else null
	if mind and World.human.global_position.distance_to(global_position) < 6.0: mind.want(&"robot_rage", HumanMind.REACT, self, seconds)


const FEARS := [["Not the eyes. NOT the EYES.", &"surprised"], ["It is looking at me.", &"worried"], ["Who made it ANGRY?", &"surprised"], ["Good robot. GOOD robot.", &"worried"]]
const ABOVE := [["I live up here now.", &"worried"], ["Is it gone? Tell me when it is gone.", &"worried"], ["It has a five-star rating.", &"sigh"], ["I should have bought a broom.", &"sigh"]]

## Robin gets the feet off the floor: the nearest seat, until it is over.
static func _scene(s: MindScene) -> void:
	var r := s.thing() as RobotVac
	if r == null or r.state != RAGE: return
	s.most = 32.0
	s.look(r.global_position)
	var line: Array = FEARS[randi() % FEARS.size()]
	s.human.say(line[0], line[1])
	await s.play(&"flinch", 0.9)
	var best: StringName = &""
	var least := 6.0
	for n: StringName in [&"sofa", &"armchair", &"table", &"desk", &"bed"]:
		if not Plan.stations.has(n): continue
		var far := ((Plan.stations[n].at as Transform3D).origin).distance_to(s.human.global_position)
		if far < least:
			least = far
			best = n
	if best == &"" or s.over or not is_instance_valid(r) or r.state != RAGE: return
	if not await s.use(best, &"hurry") or s.over: return
	line = ABOVE[randi() % ABOVE.size()]
	s.human.say(line[0], line[1])
	await s.until(func() -> bool: return not is_instance_valid(r) or r.state != RAGE, 20.0)


## The end of it, at once.
func calm() -> void:
	if state != RAGE: return
	_let_out()
	raging = 0.0
	for i in _iris: i.visible = false
	_glow(1.0, Color(1.0, 0.55, 0.1))
	Sfx.stop(_hum, 0.4)
	_hum = Sfx.loop(&"robot", self)
	Sfx.play(&"robot_sad", global_position, -4.0)
	_ashamed = 14.0
	state = DRIVE
	go_home()


## It follows a point for a moment, quicker than it cleans: a red dot on the floor. Call it again and again.
func lure(at: Vector3) -> void:
	if state == DOCK: start(&"cat")
	if state in [STUCK, LEAVE]: return
	_dot = at
	_dot_left = 0.4


## What it wants to run over: whoever meows, or what moves.
func _find_prey() -> void:
	_hunt = randf_range(0.5, 1.1)
	_prey = Vector3.INF
	var c := World.cat as Cat
	var best := 0.0
	var list := []
	if c and not cat_on() and c.global_position.y < 0.5: list.append([c.global_position, 1.0 + c.velocity.length() * 1.5])
	if World.human: list.append([World.human.global_position, 1.3 + absf(float(World.human.get("speed"))) * 2.0])
	for t: Array in list:
		var to := (t[0] as Vector3) - global_position
		if to.length() > 4.5 or not World.ray(global_position + Vector3.UP * 0.06, (t[0] as Vector3) + Vector3.UP * 0.06, World.L_WORLD).is_empty(): continue
		var worth: float = t[1] / maxf(to.length(), 0.6)
		if worth > best:
			best = worth
			_prey = t[0]


func _rage(dt: float) -> void:
	raging -= dt
	_fear -= dt
	if _fear <= 0.0 and raging > 4.0: _frighten(2.5)
	var c := World.cat as Cat
	var on := cat_on()
	if raging <= 0.0:
		if on and c.mode == Cat.Mode.RIDE: Bus.trick.emit(&"robot", "Rage survived", 50, c.global_position)
		calm()
		return
	if on and c.mode != Cat.Mode.RIDE and (_rider or c.speed < 1.5) and raging < FURY_LONG - 0.15: c.ride(self, seat(c), &"loaf")
	elif not on and c: _catch(c)
	on = on and c.mode == Cat.Mode.RIDE
	if on:
		c.stunt.how = &"skid" if clock - bumped < 0.3 else &"loaf"
		var before := _held_on
		_held_on += dt
		if before < 8.0 and _held_on >= 8.0: Bus.trick.emit(&"robot", "Held on", 30, global_position)
	else: _held_on = 0.0
	_blink += dt
	_glow(0.4 + 0.6 * absf(sin(_blink * 14.0)), RED)
	var speed_now := FURY if not on or c.weight < 20.0 else 0.0          # forty kilograms are too much for any motor
	if _spit >= 0.0: _spit_out(dt)
	_hunt -= dt
	_call_left -= dt
	if absf(_swing) > 0.02:                       # after a bump
		var step := clampf(_swing, -9.0 * dt, 9.0 * dt)
		_yaw += step
		_swing -= step
		speed_now *= 0.35
	elif on: _yaw -= c.stick.x * 3.4 * dt + sin(clock * 5.0) * 0.6 * dt          # it leans, and that is all it can do
	else:
		if _hunt <= 0.0: _find_prey()
		var to: Vector3 = _call if _call_left > 0.0 else _prey
		if to != Vector3.INF:
			to -= global_position
			var off := wrapf(atan2(-to.x, -to.z) - _yaw, -PI, PI)
			if _call_left > 0.0:
				speed_now = CHARGE
				if Vector2(to.x, to.z).length() < 0.25: _call_left = 0.0           # past it, and on
			if absf(off) < 1.6 or _call_left > 0.0: _yaw += clampf(off, -6.5 * dt, 6.5 * dt)
			else: _yaw += signf(off) * 2.2 * dt
		else: _yaw += sin(clock * 1.7) * 1.4 * dt
	_roll(0.0, dt)                                # looks where it is going now
	var hit := _hits(1.0, speed_now * dt + 0.012, on)
	if hit.is_empty(): _roll(speed_now * dt, dt)
	else: _ram(hit, speed_now)
	if Engine.get_physics_frames() % 40 == 0: World.noise(global_position, 0.45, &"robot", self)
	Sfx.tune(_hum, 0.0, 0.94 + 0.1 * sin(clock * 3.1) + 0.1 * speed_now / FURY)


## The cat wants to get on: it has pressed the key while the robot came, or it comes down on it.
func _hops_on(c: Cat) -> bool:
	if c.mode == Cat.Mode.GROUND and c.acts.what is Ride or c.mode == Cat.Mode.GROUND and Input.is_action_pressed(&"use") and c.listening():
		c.acts.stop()
		return c.ride(self, seat(c), &"loaf")
	return false


func _catch(c: Cat) -> void:
	if c.mode != Cat.Mode.FALL and c.mode != Cat.Mode.LEAP or c.velocity.y > 0.5 or c.stunt.by == &"robot": return
	var d := c.global_position - global_position
	if Vector2(d.x, d.z).length() < 0.36 and d.y > HIGH - 0.06 and d.y < 0.34: c.ride(self, seat(c), &"loaf")


## It runs into something at full speed. Nothing small stops it, and what is big gets a dent.
func _ram(hit: Dictionary, v: float) -> void:
	var b := hit.body as Node3D
	var ahead := Vector3(-sin(_yaw), 0, -cos(_yaw))
	var nose := global_position + ahead * RADIUS + Vector3.UP * 0.05
	if float(_hits_at.get(b, -9.0)) > clock - 0.25 and b is RigidBody3D:
		_roll(v * 0.016, 0.016)                   # over it, or along with it
		return
	_hits_at[b] = clock
	if b is Cat and _hops_on(b as Cat): return
	if b is Cat:
		(b as Cat).launch(ahead * 2.6 + Vector3.UP * 3.4, &"robot", Vector2(-6.0, 0.0))
		Sfx.play(&"bonk", nose, -4.0, 1.2)
		return
	if b is Prop:
		var p := b as Prop
		p.touch(&"cat")
		p.linear_velocity = ahead * v * 1.5 + global_basis.x * randf_range(-0.8, 0.8) + Vector3.UP * randf_range(1.2, 2.4) * minf(1.0, 1.5 / p.mass)
		p.angular_velocity = Vector3(randf_range(-8, 8), randf_range(-8, 8), randf_range(-8, 8))
		Sfx.impact(&"plastic", p.surf, v, nose, 0.4)
		return
	bumped = clock
	_call_left = 0.0
	_wobble = 1.0
	_pupil_speed += Vector2(randf_range(-0.8, 0.8), 2.2)
	Sfx.play(&"robot_bump", nose, 7.0)
	Sfx.play(&"bonk", nose, -5.0, randf_range(0.8, 0.95))
	World.noise(nose, 0.6, &"robot", self)
	var c := World.cat as Cat
	if c and c.camera and c.global_position.distance_to(nose) < 2.5: c.camera.kick(0.14 if cat_on() else 0.05)
	if b.has_method(&"shove"): b.call(&"shove", nose, ahead * v * (4.0 if not b is Door else 9.0))
	if b is CollisionObject3D and (b as CollisionObject3D).collision_layer & World.L_HUMAN and World.human and World.human.has_method(&"slip"): World.human.call(&"slip", &"robot", ahead * v)
	_roll(-0.03, 0.016)
	# away from it like a ball on a table, but never quite as one thinks
	var h := World.ray(global_position + Vector3.UP * 0.06, global_position + Vector3.UP * 0.06 + ahead * 0.5, World.SOLID, [get_rid()])
	var side := signf(randf() - 0.5)
	if not h.is_empty(): side = signf(ahead.cross(h.normal).y + 0.0001)
	_swing = side * randf_range(1.0, 2.3)
	_hunt = minf(_hunt, 0.4)


## Seat of the rider, in the space of the robot. It looks ahead.
func seat(_cat: Cat = null) -> Transform3D: return Transform3D(Basis.IDENTITY, Vector3(0, HIGH, 0.02))


func ride_words() -> String: return "Jump, when it bumps" if state == RAGE else "Get off"


## The jump key while it rages, asked by CatStunt. In the moment of a bump the cat takes all of it along.
func get_off(cat: Cat) -> Vector3:
	var ahead := Vector3(-sin(_yaw), 0, -cos(_yaw))
	if state != RAGE or clock - bumped > RODEO and not _bumps_soon(): return ahead * (FURY if state == RAGE else 0.0) * 0.8
	var way := cat.wish.normalized() if cat.wish.length() > 0.3 else ahead
	Bus.trick.emit(&"robot", "Rodeo", 50, cat.global_position)
	Sfx.play(&"boing_soft", cat.global_position, 2.0, 1.2)
	bumped = -9.0
	_shoot.call_deferred(cat, way * 4.6 + Vector3.UP * 5.3)          # 7 m/s
	return Vector3.ZERO


## The hand is a little early: a wall is that near.
func _bumps_soon() -> bool:
	if absf(_swing) > 0.02: return false
	var hit := _hits(1.0, FURY * 0.28, true)
	if hit.is_empty() or hit.body is Prop: return false
	_ram(hit, FURY)
	return true


func _shoot(cat: Cat, v: Vector3) -> void: cat.launch(v, &"robot", Vector2.ZERO)


## A sock in its brushes: it chews on it, then the sock flies.
func _spit_out(dt: float) -> void:
	_spit -= dt
	if is_instance_valid(jam): jam.global_transform = Transform3D(Basis(Vector3.UP, _yaw + 0.5 + sin(clock * 40.0) * 0.3), global_transform * Vector3(0.03, 0.02, -RADIUS * 0.85))
	if _spit >= 0.0: return
	_let_out(9.0)


func _let_out(v := 0.0) -> void:
	_spit = -1.0
	if is_instance_valid(jam):
		var ahead := Vector3(-sin(_yaw), 0, -cos(_yaw))
		jam.global_position = global_position + ahead * (RADIUS + 0.12) + Vector3.UP * 0.10
		jam.visible = true
		jam.collision_layer = World.L_PROPS
		jam.carried = false
		jam.freeze = false
		jam.reset_physics_interpolation()
		jam.touch(&"cat")
		jam.linear_velocity = ahead * v + Vector3.UP * minf(v * 0.25, 2.2)
		_hits_at[jam] = clock + 1.0
		if v > 0.0: Sfx.play(&"plop", jam.global_position, 6.0, 0.8)
	jam = null


func _once(kind: StringName, points: int) -> void:
	if _said.has(kind): return
	_said[kind] = true
	Bus.mischief.emit(kind, self, points, global_position)


# =====================================================================  driving

func _physics_process(dt: float) -> void:
	var cat := World.cat as Cat
	clock += dt
	var on := cat_on()
	if on and not _was_on: _stepped_on()
	_was_on = on
	if strokes > 0 and state != RAGE: _warn(dt)
	if state == DOCK:
		if _pupil_speed.length() > 0.01 or _wobble > 0.0: _jiggle(dt, Vector2.ZERO)
		return
	if on: _ride(dt)
	else: ridden = maxf(ridden - dt, 0.0)
	_brush.rotate_y(-14.0 * dt if state != STUCK else 0.0)
	var before := global_position
	match state if not _waits() else -1:
		LEAVE:
			_back -= dt
			_roll(SPEED * 0.8 * dt, dt)
			if _back <= 0.0:
				state = DRIVE
				_next_room()
		DRIVE: _drive(dt, on)
		BACK:
			_back -= SPEED * 0.8 * dt
			if _hits(-1.0, 0.03, on).is_empty(): _roll(-SPEED * 0.8 * dt, dt)
			if _back <= 0.0: state = TURN
		TURN:
			var step := clampf(_turn, -SPIN * dt, SPIN * dt)
			_yaw += step
			_turn -= step
			if absf(_turn) < 0.002: state = DRIVE
			_roll(0.0, dt)
		STUCK: _complain(dt)
		RAGE: _rage(dt)
	if _ashamed > 0.0: _be_ashamed(dt)
	_jiggle(dt, Vector2((global_position - before).dot(global_basis.x), (global_position - before).dot(global_basis.z)) / dt)
	if state != STUCK:
		_slow += 1
		if _slow % 6 == 0: _eat()
		if _wet_left > 0.0: _draw_smear(dt)


## Struck once or twice it stands still, so that the third stroke finds it. With a cat on top it drives on.
func _waits() -> bool: return strokes > 0 and not _was_on and state in [DRIVE, TURN, BACK]


## Amber, and faster after the second stroke: everybody tries the third.
func _warn(dt: float) -> void:
	_blink += dt * (5.0 if strokes == 1 else 11.0)
	_glow(1.0 if fmod(_blink, 1.0) < 0.5 else 0.08, Color(1.0, 0.5, 0.05))
	if clock - _stroke_at < PATIENCE: return
	strokes = 0
	_glow(0.6 if state == DOCK else 1.0, Color(1.0, 0.18, 0.08) if state == STUCK else Color(0.25, 1.0, 0.45))


## It drives home and does not want to talk about it.
func _be_ashamed(dt: float) -> void:
	var before := _ashamed
	_ashamed -= dt
	if int(before / 2.7) != int(_ashamed / 2.7): Sfx.play(&"robot_beep", global_position, -11.0, randf_range(0.62, 0.72))
	_pupil_speed.y -= 6.0 * dt                      # it looks at the floor
	if _ashamed <= 0.0 or state == DOCK:
		_ashamed = 0.0
		_glow(1.0 if state != DOCK else 0.6, Color(0.25, 1.0, 0.45))


func _stepped_on() -> void:
	_wobble = 1.0
	Sfx.play(&"switch", global_position)
	if state == RAGE or _stroke(): return
	match state:
		DOCK: get_tree().create_timer(0.35).timeout.connect(func() -> void: if state == DOCK: start(&"cat"))
		STUCK: help()
	Bus.cat_did.emit(&"robot", self)


func _ride(dt: float) -> void:
	var was := ridden
	ridden += dt
	if was < 3.0 and ridden >= 3.0:
		Bus.cat_did.emit(&"ride", self)
		Bus.cute.emit(&"ride", global_position, 0.6)
	elif int(ridden / 10.0) != int(was / 10.0): Bus.cute.emit(&"ride", global_position, 0.3)


func _fresh_goal() -> void:
	_best = INF
	_since = 0.0
	_tries = 0


## The corners of a way over the free floor. Robin's map knows it.
func _way_to(to: Vector3, start := global_position) -> Array[Vector3]:
	var list: Array[Vector3] = []
	var map: HumanMap = World.human.get("map") if World.human else null
	if map == null:
		if _own_map == null: _own_map = HumanMap.new(World.stage, Vector3(0.6, 0, -1.7))
		map = _own_map
	var goal := map.near(to)
	if goal == Vector3.INF: goal = to
	var from := map.near(start)
	var route := map.way(from if from != Vector3.INF else start, goal)
	if route: list.assign(route.points)
	if list.is_empty(): list.append(goal)
	return list


func _next_room() -> void:
	if _leg >= ROUND.size():
		go_home()
		return
	_goals = _way_to(ROUND[_leg].to)
	_leg += 1
	_clean = stay
	_fresh_goal()


func _goal() -> Variant:
	return _goals[0] if not _goals.is_empty() else null


var _is_free := false


func _drive(dt: float, ridden_now: bool) -> void:
	var goal: Variant = _goal()
	_dot_left -= dt
	if _dot_left > 0.0:
		_follow_dot(dt, ridden_now)
		return
	if goal == null:
		if _going_home:
			_park(dt)
			return
		_clean -= dt
		if _clean <= 0.0:
			_next_room()
			return
		goal = _dirt()                             # it drives by chance, but dirt that is near draws it
	_free_way -= dt
	if goal != null and _free_way <= 0.0:
		var to := (goal as Vector3) - global_position
		to.y = 0.0
		var far := to.length()
		if far < 0.16 and not _goals.is_empty():
			_goals.pop_front()
			_lost = 0
			_fresh_goal()
			return
		var off := wrapf(atan2(-to.x, -to.z) - _yaw, -PI, PI)
		_yaw += clampf(off, -SPIN * dt, SPIN * dt)
		if absf(off) > 0.5:
			_roll(0.0, dt)
			return
		if not _goals.is_empty():
			if far < _best - 0.05:
				_best = far
				_since = 0.0
			_since += dt
			if _since > 9.0:                      # it does not get past: it looks for a way from here, and after some time it cleans where it is
				var last: Vector3 = _goals[-1]
				_lost += 1
				_fresh_goal()
				if _lost < 4 and _going_home: go_home()
				elif _lost < 3: _goals = _way_to(last)
				elif _going_home: _give_up()
				else:
					_goals.clear()
					_lost = 0
				return
	if _is_free:                               # the tick before has looked two steps ahead
		_is_free = false
		_roll(SPEED * dt, dt)
		return
	var hit := _hits(1.0, SPEED * dt * 2.0 + 0.006, ridden_now)
	if hit.is_empty():
		_is_free = true
		_roll(SPEED * dt, dt)
	else: _bump(hit)


func _follow_dot(dt: float, ridden_now: bool) -> void:
	var to := _dot - global_position
	to.y = 0.0
	var off := wrapf(atan2(-to.x, -to.z) - _yaw, -PI, PI)
	_yaw += clampf(off, -4.0 * dt, 4.0 * dt)
	var step := minf(0.75 * dt, to.length()) if absf(off) < 0.6 else 0.0
	_roll(0.0, dt)
	if step > 0.0 and _hits(1.0, step + 0.006, ridden_now).is_empty(): _roll(step, dt)
	_is_free = false


## What stands in the way: {} or {body, at}. Light things are pushed along, they are no reason to stop.
func _hits(way: float, far: float, ridden_now: bool) -> Dictionary:
	var ahead := -global_basis.z * way
	var tall := 0.34 if ridden_now else 0.045
	_shape.height = tall
	_q.collision_mask = World.SOLID | World.L_PROPS | World.L_HUMAN | (0 if ridden_now else World.L_CAT)
	_q.transform = Transform3D(Basis.IDENTITY, global_position + Vector3.UP * (0.038 + tall * 0.5) + ahead * far)
	for h: Dictionary in get_world_3d().direct_space_state.intersect_shape(_q, 6):
		var b := h.collider as Node3D
		if b is Prop and ((b as Prop).kind in JAMS or (b as Prop).kind in SNACKS): continue
		if state == RAGE and b is Prop: return {"body": b, "to": b.global_position - global_position}
		if b is Prop and (b as Prop).mass < 0.45:
			if ahead.dot((b as Prop).center() - global_position) > 0.0: _push(b as Prop, ahead)
			continue
		var to := b.global_position - global_position
		return {"body": b, "to": to}
	return {}


func _push(p: Prop, ahead: Vector3) -> void:
	if p.linear_velocity.dot(ahead) < SPEED * 0.9: p.shove(p.global_position, ahead * p.mass * 0.12, p.who if p.by_cat() else &"")


func _bump(hit: Dictionary) -> void:
	_tries += 1
	Sfx.play(&"robot_bump", global_position - global_basis.z * RADIUS)
	World.noise(global_position, 0.12, &"robot", self)
	var b: Node = hit.body
	if b.has_method(&"shove") and not b is Prop: b.call(&"shove", global_position - global_basis.z * RADIUS, -global_basis.z * 2.4)      # it opens doors with its nose
	_pupil_speed += Vector2(randf_range(-0.3, 0.3), 1.2)
	_wobble = maxf(_wobble, 0.4)
	state = BACK
	_back = randf_range(0.03, 0.08) + minf(_tries * 0.006, 0.12)
	var side := 1.0 if randf() < 0.5 else -1.0
	_turn = side * randf_range(0.5, 1.5) * (1.0 + minf(_tries * 0.06, 0.8))
	_free_way = randf_range(0.5, 1.4) + minf(_tries * 0.12, 1.6)


## Moves it and lets it follow the floor over rugs and sills.
func _roll(way: float, dt: float) -> void:
	var ahead := Vector3(-sin(_yaw), 0, -cos(_yaw))
	var p := global_position + ahead * way
	# one of three feelers in every tick: middle, front, back
	_feeler = (_feeler + 1) % 3
	var off: float = [0.0, 0.13, -0.13][_feeler]
	var q: Vector3 = p + ahead * off
	var h := World.ray(q + Vector3.UP * 0.036, q + Vector3.DOWN * 0.06, World.SOLID, [get_rid()])
	_floor[_feeler] = 0.0 if h.is_empty() else (h.position as Vector3).y
	_y = move_toward(_y, maxf(_floor[0], maxf(_floor[1], _floor[2])), dt * (0.09 if state != RAGE else 0.5))
	_wobble = maxf(_wobble - dt * 1.6, 0.0)
	global_transform = Transform3D(Basis(Vector3.UP, _yaw), Vector3(p.x, _y, p.z))
	_look.rotation = Vector3(sin(_wobble * 22.0) * _wobble * 0.05, 0, cos(_wobble * 19.0) * _wobble * 0.03)


func _jiggle(dt: float, v: Vector2) -> void:
	_pupil_speed += (-_pupil * 160.0 - _pupil_speed * 3.0 - v * 2.0 + Vector2(0, -0.0)) * dt
	_pupil = (_pupil + _pupil_speed * dt).limit_length(0.0085)
	for e in _eyes: e.position = Vector3(_pupil.x, -0.0055 + _pupil.y, 0).limit_length(0.0092)
	if state == DOCK:
		_wobble = maxf(_wobble - dt * 1.6, 0.0)
		_look.rotation = Vector3(sin(_wobble * 22.0) * _wobble * 0.05, 0, cos(_wobble * 19.0) * _wobble * 0.03)


func _park(dt: float) -> void:
	var to := _home.origin - global_position
	to.y = 0.0
	var turned := absf(wrapf(_home.basis.get_euler().y - _yaw, -PI, PI)) < 0.03
	if to.length() < 0.012 and turned or _since > 16.0:
		_yaw = _home.basis.get_euler().y
		_y = _home.origin.y
		global_transform = _home
		_close()
		return
	_since += dt
	# it drives up with its back to the dock, as it wants to leave again
	var off := wrapf((_home.basis.get_euler().y if to.length() < 0.10 else atan2(to.x, to.z)) - _yaw, -PI, PI)
	_yaw += clampf(off, -SPIN * dt, SPIN * dt)
	var p := global_position + to.normalized() * minf(SPEED * 0.5 * dt, to.length())
	if absf(off) < 0.3 or to.length() < 0.10:
		_y = move_toward(_y, _home.origin.y, dt * 0.09)
		global_transform = Transform3D(Basis(Vector3.UP, _yaw), Vector3(p.x, _y, p.z))
	else: _roll(0.0, dt)


## Nobody saw how it came home.
func _give_up() -> void:
	_goals = [_home.origin + Vector3(-0.42, 0, 0)]
	_fresh_goal()
	var eye := get_viewport().get_camera_3d()
	if eye and World.house and World.house.view and not World.house.view.seen.has(Plan.room_at(global_position)) and not World.house.view.seen.has(&"utility"):
		global_position = _home.origin + Vector3(-0.42, 0, 0)
		reset_physics_interpolation()


func _close() -> void:
	state = DOCK
	_going_home = false
	Sfx.stop(_hum, 0.6)
	_hum = -1
	Sfx.play(&"robot_chime", global_position)
	_glow(0.6, Color(0.25, 1.0, 0.45))
	Bus.event_ended.emit(&"robot")


# =====================================================================  eating

## The nearest heap or shard in this room, not too far away.
func _dirt() -> Variant:
	if _slow % 30 != 0 and _dirt_at != Vector3.INF: return _dirt_at
	_dirt_at = Vector3.INF
	var room := Plan.room_at(global_position)
	var least := 1.7
	for n: Node in get_tree().get_nodes_in_group(&"mess") + get_tree().get_nodes_in_group(&"shard"):
		if not n is Node3D or n is Smear or n is Puddle: continue
		var p := (n as Node3D).global_position
		var far := p.distance_to(global_position)
		if p.y < 0.06 and far < least and Plan.room_at(p) == room:
			least = far
			_dirt_at = p
	return _dirt_at if _dirt_at != Vector3.INF else null


func _eat() -> void:
	var mouth := global_position
	for n: Node in get_tree().get_nodes_in_group(&"mess"):
		if not n is Node3D: continue
		if n is Puddle:
			if (n as Puddle).covers(mouth): _get_wet(n as Puddle)
			continue
		if n is Smear: continue
		if (n as Node3D).global_position.distance_to(mouth) < 0.20:
			eaten += 0.12
			if randf() < 0.4: Sfx.play(&"kibble", mouth)
			n.call(&"clean", 0.12)
	for s in PropShards.near(mouth, RADIUS):
		if s.global_position.y > 0.08: continue
		eaten += 0.02
		Sfx.play(&"tick_plastic", mouth)
		s.queue_free()
	for p in Props.near(mouth, RADIUS + 0.09):
		var to := p.global_position - mouth
		if p.carried or p.global_position.y > 0.08 or to.length() > RADIUS and to.normalized().dot(-global_basis.z) < 0.5: continue
		if p.kind in SNACKS:
			Props.all.erase(p)
			p.queue_free()
			Sfx.play(&"coin", mouth)
		elif p.kind in JAMS and state == RAGE and _spit < 0.0 and float(_hits_at.get(p, -9.0)) < clock - 0.8:
			jam = p
			p.carried = true
			p.freeze = true
			p.collision_layer = 0
			_spit = 0.6
			Sfx.play(&"sweep", mouth, 4.0, 1.4)
			return
		elif p.kind in JAMS and state == DRIVE:
			_choke(p)
			return


func _choke(p: Prop) -> void:
	jam = p
	if p.by_cat() or Props.now() - p.who_time < 120.0 and p.who == &"cat": _once(&"robot_sock", 25)
	p.carried = true
	p.freeze = true
	p.collision_layer = 0
	p.global_transform = Transform3D(Basis(Vector3.UP, _yaw + 0.5), global_transform * Vector3(0.03, 0.004, -RADIUS * 0.85))      # half of it still looks out
	state = STUCK
	_sad = 1.2
	Sfx.stop(_hum, 0.5)
	Sfx.play(&"robot_bump", global_position)
	_glow(1.0, Color(1.0, 0.18, 0.08))
	_wobble = 1.0


func _complain(dt: float) -> void:
	_sad -= dt
	_wobble = maxf(_wobble - dt * 1.6, 0.0)
	_look.rotation = Vector3(sin(_wobble * 22.0) * _wobble * 0.05, 0, cos(_wobble * 19.0) * _wobble * 0.03)
	if _sad > 0.0: return
	_sad = randf_range(6.0, 9.0)
	_wobble = 0.5
	Sfx.play(&"robot_sad", global_position)
	World.noise(global_position, 0.35, &"robot_sad", self)


func _get_wet(p: Puddle) -> void:
	if _wet_left <= 0.0 or _wet != p.kind:
		_smear = Smear.new(p.kind)
		World.props.add_child(_smear)
		_once(&"robot_smear", 15)
		Sfx.play(&"drop", global_position)
	_wet = p.kind
	_wet_left = 2.4                                # metres that it draws the stuff along
	p.clean(0.004)


func _draw_smear(dt: float) -> void:
	if state == DRIVE or state == RAGE: _wet_left -= (SPEED if state == DRIVE else FURY) * dt
	if is_instance_valid(_smear): _smear.add(global_position + global_basis.z * 0.10, global_basis.x, _wet_left / 2.4)


## The key "use": the cat gets on, sits down and is driven through the house. That presses the button, too.
class Ride extends Interact:
	var robot: RobotVac

	func _init() -> void:
		super()
		verb = &"sit"
		prompt = "Ride it"
		rank = 1.4

	func can(cat: Cat) -> bool:
		_follow()
		var d := spot.origin - cat.global_position
		if absf(d.y) > 0.25: return false
		return cat.finder.on_top(cat.global_position, spot.origin, null, Vector3(d.x, 0, d.z).normalized(), true, true) != null

	func _follow() -> void:
		var x := robot.global_transform
		spot = Transform3D(Basis(Vector3.UP, robot._yaw), x.origin + x.basis.z * 0.02 + Vector3.UP * HIGH)

	func begin(cat: Cat) -> void:
		super(cat)
		robot._rider = true

	func tick(_cat: Cat, dt: float) -> bool:
		time += dt
		_follow()
		pose = &"loaf" if time >= 14.0 or robot.state == RobotVac.RAGE else &"sit"
		return true

	func end(_cat: Cat) -> void:
		robot._rider = false


## What a robot makes of a puddle: a long wet stripe. In the group "mess", clean(share) wipes it away.
class Smear extends MeshInstance3D:
	const WIDE := 0.115
	var kind: StringName
	var _v := PackedVector3Array()
	var _uv := PackedVector2Array()
	var _c := PackedColorArray()
	var _last := Vector3.INF
	var _way := 0.0
	var _mat := ShaderMaterial.new()
	var _left := 1.0

	func _init(of: StringName) -> void:
		kind = of
		name = "Smear"
		add_to_group(&"mess")
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		visibility_range_end = 11.0
		var k: Array = Spills.LIQUIDS[of]
		_mat.shader = load("res://shaders/props/set_smear.gdshader")
		_mat.set_shader_parameter("liquid", k[0])
		_mat.set_shader_parameter("murk", k[1])
		material_override = _mat
		mesh = ArrayMesh.new()

	func add(at: Vector3, across: Vector3, wet: float) -> void:
		if _last != Vector3.INF:
			var far := at.distance_to(_last)
			if far < 0.022: return
			_way += far
		_last = at
		for s: float in [-1.0, 1.0]:
			_v.append(at + across * s * WIDE + Vector3.UP * 0.0022)
			_uv.append(Vector2(s, _way))
			_c.append(Color(1, 1, 1, clampf(wet, 0.0, 1.0) * minf(_way * 12.0, 1.0)))
		if _v.size() < 4: return
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = _v
		a[Mesh.ARRAY_TEX_UV] = _uv
		a[Mesh.ARRAY_COLOR] = _c
		(mesh as ArrayMesh).clear_surfaces()
		(mesh as ArrayMesh).add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP, a)

	func clean(share := 0.34) -> bool:
		_left -= share
		_mat.set_shader_parameter("left", maxf(_left, 0.0))
		if _left <= 0.0: queue_free()
		return _left <= 0.0
