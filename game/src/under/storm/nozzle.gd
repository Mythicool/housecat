extends Node3D
## The nozzle of the vacuum, as wide as a bus, on the boards of the sky. From below one sees it only through a crack: two rows of red bristles, a black slot, a lamp, and what has been caught in it since spring.
## Its origin is the middle of the slot, at the under side. The motor is heard from here.
##   howl(much, squeal)      0 .. 1 how fast the motor runs, squeal 0 .. 1 while something is stuck

const Way := preload("res://src/under/storm/way.gd")
const Work := preload("res://src/under/shell_work.gd")
const Giant := preload("res://src/under/giant.gd")
const HIGH := 24.36              ## just above the boards
const SIZE := Vector3(8.4, 1.35, 2.4)
const LAMP := 150.0
const COLD := Color(0.80, 0.90, 1.0)

var own_sound := true
var lamp_on := 0.0

var _air: Node
var _loops: Array[int] = []
var _bar: ShaderMaterial
var _pitch := 0.3


func build(under: Node3D) -> void:
	name = "Nozzle"
	visible = false
	position = Vector3(20.0, HIGH, -3.2)
	_air = under.get("air")
	var shell := Giant.old("gloss", Color(0.42, 0.045, 0.04), 1.0, {"dust": 0.25, "worn": 0.5, "grime": 0.6})
	var gray := Giant.old("plastic", Color(0.075, 0.075, 0.08), 1.0, {"dust": 0.3, "worn": 0.6, "grime": 0.4})
	await under.call(&"breath")
	var steel := Giant.old("chrome", Color.WHITE, 1.0, {"dust": 0.1, "worn": 0.9, "grime": 0.7})
	var hair := Giant.old("cotton", Color(0.30, 0.27, 0.24), 1.0, {"dust": 0.6, "worn": 0.0, "grime": 0.5})
	var red := Giant.old("rubber", Color(0.62, 0.07, 0.05), 1.0, {"dust": 0.3, "worn": 0.2, "grime": 0.4})
	var black := Mats.plain(Color(0.004, 0.004, 0.004), 1.0)
	_bar = ShaderMaterial.new()
	_bar.shader = load("res://shaders/under/storm_lamp.gdshader")
	await under.call(&"breath")
	Work.show(self, "Looks", await Work.mesh(under, func(k: Kit) -> void: _draw(k, shell, gray, steel, hair, red, black, _bar)))
	if _air:
		_air.call(&"spot", &"storm", Vector3(33.0, 25.6, -3.2), Vector3(33.0, 0.5, -3.2), COLD, 0.0, 30.0, 13.0, false)


static func _draw(k: Kit, shell: Material, gray: Material, steel: Material, hair: Material, red: Material, black: Material, bar: Material) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var h := SIZE * 0.5
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(SIZE.x, 0.20, 0.72), Vector3(0, 0.10, s * (h.z - 0.36)), gray, 0.05)
		k.box(Vector3(SIZE.x - 0.5, 0.05, 0.16), Vector3(0, -0.012, s * 0.60), steel, 0.015)          # the sole, worn bright
		k.box(Vector3(0.45, 0.20, 1.0), Vector3(s * (h.x - 0.225), 0.10, 0), gray, 0.05)
		# little wheels that have wound up hair for years
		k.cylinder(0.20, 0.13, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(s * 2.9 + 0.065, 0.06, 0.92)), gray, 0.02)
		k.lathe([[0.06, 0.0], [0.13, 0.02], [0.15, 0.06], [0.12, 0.11], [0.06, 0.12]], Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(s * 2.9 + 0.13, 0.06, 0.92)), hair, 0.01, 14)
	k.box(Vector3(SIZE.x - 0.7, 0.5, 1.0), Vector3(0, 0.62, 0), black, 0.0)          # the throat
	k.box(SIZE, Vector3(0, 0.20 + h.y, 0), shell, 0.16)
	# bristles: two rows, some bent, some lost
	for row: float in [-0.44, 0.44]:
		k.box(Vector3(SIZE.x - 0.9, 0.10, 0.10), Vector3(0, 0.03, row), red, 0.02)
		for i in 150:
			if rng.randf() < 0.08: continue
			var x := lerpf(-h.x + 0.5, h.x - 0.5, (i + rng.randf_range(-0.3, 0.3)) / 149.0)
			var long := rng.randf_range(0.26, 0.38)
			var bent := Vector3(rng.randf_range(-0.09, 0.09), 0.0, -signf(row) * rng.randf_range(0.02, 0.14))
			k.tint = Color.WHITE * rng.randf_range(0.6, 1.2)
			k.tube([Vector3(x, 0.02, row), Vector3(x, -long * 0.55, row) + bent * 0.35, Vector3(x, -long, row) + bent], [0.020, 0.018, 0.010], Kit.HERE, red, true, 1, 5)
	k.tint = Color.WHITE
	for i in 16:          # hair and threads across the slot
		var x := rng.randf_range(-3.4, 3.4)
		var p := []
		for j in 6: p.append(Vector3(x + rng.randf_range(-0.25, 0.25), 0.02 - 0.20 * sin(j * PI / 5.0) * rng.randf(), lerpf(-0.42, 0.42, j / 5.0)))
		k.tube(p, rng.randf_range(0.006, 0.014), Kit.HERE, hair, true, 1, 5)
	for i in 7: k.box(Vector3(0.24, 0.05, 0.10), Vector3(-1.2 + i * 0.4, 0.02, 0.76), bar, 0.02)          # the lamp that shows the dirt


# --- the motor ---

func start() -> void:
	visible = true
	if not own_sound or not _loops.is_empty(): return
	_pitch = 0.22
	_loops = [Sfx.loop(&"robot", self, -20.0, 0.25), Sfx.loop(&"robot", self, -30.0, 0.8), Sfx.loop(&"wind", self, -20.0, 1.0)]


func howl(much: float, squeal: float, dt: float) -> void:
	_pitch = lerpf(_pitch, lerpf(0.22, 0.50, much) + squeal * 0.30, 1.0 - exp(-(3.5 if squeal > 0.0 else 1.6) * dt))
	var loud := linear_to_db(clampf(much, 0.01, 1.0))
	if _loops.size() == 3:
		Sfx.tune(_loops[0], 27.0 + loud, _pitch)
		Sfx.tune(_loops[1], 15.0 + loud + 9.0 * squeal, _pitch * (3.4 + 0.9 * squeal))
		Sfx.tune(_loops[2], 34.0 + loud - 8.0 * squeal, 0.9 + 0.6 * much)
	if _air == null: return
	# through boards comes nearly nothing of its lamp
	lamp_on = lerpf(lamp_on, much, 1.0 - exp(-4.0 * dt))
	_bar.set_shader_parameter("bright", lamp_on)
	var p := global_position
	_air.call(&"spot", &"storm", p + Vector3(0, 0.6, 0), Vector3(p.x, 0.5, p.z + 0.4), COLD, LAMP * lamp_on, 30.0, 13.0, false).light_volumetric_fog_energy = 1.6


func stop(fade := 0.2) -> void:
	for l in _loops: Sfx.stop(l, fade)
	_loops.clear()
	visible = false
	lamp_on = 0.0
	if _air: _air.call(&"spot", &"storm", Vector3(33.0, 25.6, -3.2), Vector3(33.0, 0.5, -3.2), COLD, 0.0, 30.0, 13.0, false)


func go_to(t: float) -> void:
	var p := Way.at(t)
	global_position = Vector3(p.x, HIGH, p.z - 0.05)
