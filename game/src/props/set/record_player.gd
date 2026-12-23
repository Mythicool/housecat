class_name RecordPlayer
extends Node3D
## The record player. A paw on it lifts the arm onto the record, and a small slow tune plays. A paw on the turning record scratches: the disc jerks back, the needle jumps to another bar.
## After five scratches there is a groove across the record: the needle hangs in one bar, for ever, until somebody lifts it (stop) or the cat hits it once more.
##   RecordPlayer.now   play(by)   stop()   is_on   is_hanging()    Bus.mischief: record_on 4, scratch 8, record_hangs 25

const SPEED := 3.49              ## radians per second, 33 1/3 turns per minute
const BEAT := 0.62
## The tune: [vibes, piano chord, bass] for every beat, 0 = nothing. Eight bars of three.
const TUNE := [
	[76, [55, 59, 62], 43], [0, [], 0], [74, [59, 62], 0], [71, [57, 60, 64], 45], [0, [], 0], [72, [60, 64], 0], [74, [54, 57, 62], 38], [76, [], 0], [78, [57, 60], 0], [79, [55, 59, 62], 43], [0, [], 0], [0, [59, 62], 0],
	[76, [52, 55, 59], 40], [0, [], 0], [79, [55, 59], 0], [78, [54, 57, 60], 38], [0, [], 0], [74, [57, 60], 0], [71, [55, 59, 64], 36], [72, [], 0], [69, [57, 60], 0], [67, [55, 59, 62], 43], [0, [], 0], [0, [59, 62], 0],
]

static var now: RecordPlayer

var is_on := false
var scratches := 0
var _platter: Node3D
var _arm: Node3D
var _turn := 0.0                 ## radians per second now
var _jerk := 0.0
var _beat := 0
var _next := 0.0
var _bar := 0
var _hum := -1
var _lift := 0.0                 ## 0 the arm rests .. 1 it plays
var _arm_rest := Transform3D.IDENTITY
var _far := 0.0                  ## how far the needle has come


static func place(platter: Node3D, arm: Node3D) -> RecordPlayer:
	var r := RecordPlayer.new()
	r.name = "RecordPlayer"
	r._platter = platter
	r._arm = arm
	platter.get_parent().add_child(r)
	r.global_transform = Transform3D(platter.global_basis, platter.global_position)
	return r


func _ready() -> void:
	now = self
	_arm_rest = _arm.transform
	var d := Disc.new()
	d.player = self
	d.collision_layer = World.L_INTERACT
	d.collision_mask = 0
	d.set_meta("surf", &"plastic")
	var s := CylinderShape3D.new()
	s.radius = 0.16
	s.height = 0.40                                 # the paw strikes 15 cm above the board on which the cat stands
	var c := CollisionShape3D.new()
	c.shape = s
	c.position.y = 0.12
	d.add_child(c)
	add_child(d)
	PawUse.add(self, Vector3(0, 0.02, 0), 0.16, func() -> String: return "Play the record" if not is_on else "Scratch the record", paw).far = 0.55
	PawPlaces.add(self, AABB(Vector3(-0.14, 0.0, -0.14), Vector3(0.28, 0.05, 0.28)), func(_i: int, at: Vector3) -> void: paw(at))
	set_physics_process(false)


func _exit_tree() -> void:
	if now == self: now = null


func is_hanging() -> bool:
	return is_on and scratches >= 5


func play(by: StringName = &"cat") -> void:
	if is_on: return
	is_on = true
	scratches = 0
	_beat = -4
	_far = 0.0
	_next = 0.4
	set_physics_process(true)
	Sfx.play(&"switch", global_position)
	_hum = Sfx.loop(&"vinyl", self)
	if by == &"cat": Bus.mischief.emit(&"record_on", self, 4, global_position)


func stop() -> void:
	if not is_on: return
	is_on = false
	Sfx.stop(_hum, 0.3)
	_hum = -1
	Sfx.play(&"switch", global_position)


func paw(at: Vector3) -> void:
	if not is_on:
		play()
		return
	if is_hanging():                               # the best repair
		stop()
		return
	scratches += 1
	_jerk = -26.0
	Sfx.play(&"skid_tile", at, 2.0)
	Sfx.play(&"claw_wood", at)
	World.noise(at, 0.45, &"scratch", self)
	Bus.mischief.emit(&"scratch", self, 8, at)
	_beat = (randi() % 8) * 3
	_far = clampf(_far + randf_range(-0.2, 0.3), 0.0, 0.9)
	_next = 0.35
	if scratches >= 5:
		_bar = _beat
		Bus.mischief.emit(&"record_hangs", self, 25, at)


func _physics_process(dt: float) -> void:
	_turn = move_toward(_turn, SPEED if is_on else 0.0, dt * 2.2)
	_jerk = move_toward(_jerk, 0.0, dt * 90.0)
	_platter.rotate_object_local(Vector3.UP, -(_turn + _jerk) * dt)
	_lift = move_toward(_lift, 1.0 if is_on else 0.0, dt * 0.9)
	if is_on: _far = minf(_far + dt / 180.0, 1.0)
	var hop := sin(_lift * PI) * 0.05 + absf(_jerk) * 0.0008
	_arm.transform = _arm_rest * Transform3D(Basis(Vector3.UP, smoothstep(0.2, 0.8, _lift) * (0.36 + 0.26 * _far)) * Basis(Vector3.RIGHT, hop), Vector3.ZERO)
	if not is_on:
		if _turn <= 0.0 and _lift <= 0.0: set_physics_process(false)
		return
	_next -= dt
	if _next > 0.0 or _lift < 1.0: return
	_next += BEAT * (1.0 if not is_hanging() else 0.92)
	_beat += 1
	if is_hanging() and _beat >= _bar + 2:
		_beat = _bar
		Sfx.play(&"tick_plastic", global_position)
		_jerk = -3.0
	if _beat < 0: return
	var row: Array = TUNE[_beat % TUNE.size()]
	var at := global_position + Vector3.UP * 0.1
	if row[0] > 0: Sfx.note(&"vibes", row[0], at, -7.0)
	for n: int in row[1]: Sfx.note(&"piano", n, at, -15.0)
	if row[2] > 0: Sfx.note(&"bass", row[2], at, -9.0)


class Disc extends StaticBody3D:
	var player: RecordPlayer

	func shove(at: Vector3, _impulse: Vector3) -> void:
		player.paw(at)
