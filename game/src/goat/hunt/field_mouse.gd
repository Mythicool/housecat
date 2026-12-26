extends Node3D
## Local origin between the feet. The body pitches about the haunches when the mouse listens.
## The paws travel in pairs, tucked under the belly between bounds.

var _back: MeshInstance3D
var _head: MeshInstance3D
var _tail: MeshInstance3D
var _ears: Array[MeshInstance3D] = []
var _feet: Array[MeshInstance3D] = []
var _age := 0.0
var _stride := 0.0
var _lift := 0.0
var _run := 0.0
var _coat := Garden.mat(&"", Color.WHITE, 0.0)

const FUR := Color("805136")
const MILK := Color("e6c9a4")
const PINK := Color("c98479")


func _ready() -> void:
	name = "FieldMouse"
	var k := Kit.new()
	k.tint = FUR
	k.sphere(Vector3(0.044, 0.044, 0.068), Vector3(0, 0.019, -0.023), _coat, 24)
	k.tint = MILK
	k.sphere(Vector3(0.040, 0.027, 0.061), Vector3(0, 0.004, -0.029), _coat, 20)
	_back = k.build(self, "Back", Kit.put(0, 0.025, 0.041))
	_face()
	k = Kit.new()
	k.tint = Color("ad7564")
	k.tube([Vector3.ZERO, Vector3(0.008, -0.016, 0.046), Vector3(0.035, -0.018, 0.098),
			Vector3(0.029, -0.013, 0.137), Vector3(0.013, -0.007, 0.16)],
			[0.005, 0.004, 0.003, 0.002, 0.001], Kit.HERE, _coat, true, 2, 8)
	_tail = k.build(self, "Tail", Kit.put(0, 0.026, 0.071))
	for pair in 2:
		k = Kit.new()
		for s: float in [-1.0, 1.0]:
			var x := s * (0.018 if pair == 0 else 0.026)
			k.tint = MILK if pair == 0 else Color("ac7950")
			k.sphere(Vector3(0.010, 0.017, 0.011), Kit.put(x, 0.018, 0, 0, -17), _coat, 10)
			k.tint = PINK
			k.sphere(Vector3(0.009, 0.0055, 0.017), Vector3(x, 0.006, -0.008), _coat, 10)
		_feet.append(k.build(self, "Paws"))
	animate(0.0, 0.0, false)
	MoverLamps.add(self, World.SEE_CAT, 0.045)


func _face() -> void:
	var k := Kit.new()
	k.tint = Color("925f3d")
	k.sphere(Vector3(0.035, 0.033, 0.040), Vector3(0, 0, -0.013), _coat, 24)
	k.tint = Color("b78355")
	k.tube([Vector3(0, 0, -0.023), Vector3(0, -0.005, -0.042), Vector3(0, -0.012, -0.061)],
			[0.029, 0.021, 0.006], Kit.HERE, _coat, true, 1, 16)
	for s: float in [-1.0, 1.0]:
		k.tint = MILK
		k.sphere(Vector3(0.014, 0.012, 0.021), Kit.put(0.009*s, -0.015, -0.037, 12*s), _coat, 16)
		k.tint = Color("211714")
		k.sphere(0.009, Vector3(0.026*s, 0.006, -0.035), _coat, 16)
		k.tint = Color("fff9ed")
		k.sphere(0.002, Vector3(0.031*s, 0.010, -0.041), _coat, 8)
		k.tint = Color("e2c19e")
		for j in 3:
			k.tube([Vector3(0.012*s, -0.012, -0.052), Vector3(0.035*s, -0.016 + j*0.004, -0.057 + j*0.008),
					Vector3((0.060 + j*0.005)*s, -0.022 + j*0.012, -0.052 + j*0.016)], [0.0006, 0.0004, 0.0001], Kit.HERE, _coat, true, 0, 4)
	k.tint = Color("b86662")
	k.sphere(Vector3(0.006, 0.005, 0.004), Vector3(0, -0.011, -0.061), _coat, 12)
	_head = k.build(_back, "Whiskers", Kit.put(0, 0.021, -0.078))
	for s: float in [-1.0, 1.0]:
		k = Kit.new()
		k.tint = Color("69432e")
		k.sphere(Vector3(0.018, 0.022, 0.006), Vector3(0, 0.014, 0), _coat, 20)
		k.tint = PINK
		k.sphere(Vector3(0.015, 0.018, 0.004), Vector3(0, 0.014, -0.0035), _coat, 20)
		_ears.append(k.build(_head, "Ear", Kit.put(0.024*s, 0.017, 0.001, -37*s, 0, -22*s)))


func animate(dt: float, speed: float, alert: bool) -> void:
	_age += dt
	_stride += TAU * (4.0 + 2.1 * speed) * dt
	_run = move_toward(_run, minf(1.0, speed * 1.7), dt * 10.0)
	_lift = move_toward(_lift, 1.0 if alert else 0.0, dt * 5.0)
	var sniff := sin(_age * 19.0) * sin(_age * 3.2)
	var bound := maxf(0.0, sin(_stride)) * _run
	_back.position.y = 0.025 + 0.0015 * sin(_age * 7.0) + 0.012 * bound
	_back.rotation.x = 0.39 * _lift + 0.11 * cos(_stride) * _run
	_head.rotation.x = -0.22 + 0.13 * sniff + 0.13 * _run
	_head.rotation.y = 0.28 * sin(_age * 3.8) * (1.0 - _run)
	_tail.rotation.y = 0.18 * sin(_age * 4.0) + 0.23 * _run * sin(_stride * 0.5)
	_tail.rotation.x = -0.09 * bound
	for j in 2:
		var twitch := maxf(0.0, sin(_age * 4.1 + j * 1.2) - 0.90)
		_ears[j].rotation.x = 0.16 + 0.7 * _run - 0.25 * _lift + twitch * 4.0
		var phase := _stride + j * PI
		var up := 0.026 * _lift if j == 0 else 0.0
		_feet[j].position = Vector3(0, up + 0.016 * _run * maxf(0.0, cos(phase)), -0.026 + j * 0.069 - 0.023 * _run * sin(phase))
