extends RefCounted
## The chargers are across the hall. Toss a folded sheet, never stretch
## the two steel links to reach the far side of the den.
const TOSS := 0.47
const LAND := 1.85
const SMALL := Vector3(0.42, 0.07, 0.72)
var sheet: MeshInstance3D
var _start := Vector3.ZERO
var _age := 0.0
var _pose: StringName = &""


func build(parent: Node3D) -> void:
	var paper := Kit.new()
	paper.sheet(30, 16, _fold, Kit.HERE, Mats.plain(Color("d2ad75")), Vector2(0.54, 0.30), 0.0012)
	sheet = paper.build(parent, "PackingPaper")
	sheet.visible = false


func _fold(u: float, v: float) -> Vector3:
	var x := u * 2.0 - 1.0
	var hem := smoothstep(0.6, 1.0, absf(x))
	var arch := 0.187 * (1.0 - pow(absf(x), 2.8))
	var crease := 0.006 * absf(sin(u * 29.0 + v * 3.0)) + 0.004 * sin(31.0 * v + u)
	return Vector3(x * 0.144, 0.008 + arch + crease + 0.004 * hem, -0.087 + v * 0.291 + 0.009 * sin(19.0 * u))


func begin(hand: Node3D) -> void:
	sheet.visible = true
	sheet.scale = SMALL
	sheet.global_position = hand.global_position - Vector3.UP * 0.021
	sheet.reset_physics_interpolation()
	_age = 0.0
	_pose = &""
	Sfx.play(&"crinkle_paper", hand.global_position, -4.0)


func tick(dt: float, cat: Cat, hand: Node3D) -> void:
	if not sheet.visible: return
	if cat.mode != Cat.Mode.GROUND or not is_instance_valid(cat.floor_body) or not cat.floor_body.has_meta(&"warm") or cat.pose not in [&"loaf", &"curl", &"sleep", &"side"]:
		sheet.visible = false
		Sfx.play(&"crinkle_paper", cat.global_position, -3.0, 1.2)
		return
	var before := _age
	_age += dt
	if before < TOSS: _start = hand.global_position - Vector3.UP * 0.021
	var u := clampf((_age - TOSS) / (LAND - TOSS), 0.0, 1.0)
	var arch := sin(u * PI)
	sheet.global_position = _start.lerp(cat.global_position, u) + Vector3.UP * (1.36 * arch)
	sheet.rotation = Vector3(0.32 * arch * sin(18.0 * u), cat.yaw, 0.42 * arch * cos(15.0 * u))
	var height := 1.0 if cat.pose == &"loaf" else 0.82
	var open := SMALL.lerp(Vector3(1.0, height, 1.0), smoothstep(0.63, 0.97, u))
	sheet.scale = open if u < 1.0 else sheet.scale.lerp(open, 1.0 - exp(-dt * 5.0))
	if u == 1.0:
		sheet.scale.y *= 1.0 + 0.0018 * sin(_age * PI * 0.5)
		if _pose != cat.pose:
			_pose = cat.pose
			Sfx.play(&"crinkle_paper", sheet.global_position, -5.0, 0.82)
