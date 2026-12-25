extends RefCounted
## Looks of the loose things of the porch: the nose and the head of the snowman. Called by PropLooks.

const HEAD := 0.135              ## radius


static func build(k: Kit, kind: StringName, _o: Dictionary) -> bool:
	match kind:
		&"carrot": carrot(k)
		&"snow_head": head(k)
		_: return false
	return true


## It lies along x, the tip to the left. Somebody has cut the green off with a kitchen knife.
static func carrot(k: Kit) -> void:
	var skin := Mats.plain(Color(0.83, 0.27, 0.035), 0.52)
	var row := [[0.0, 0.0]]
	for i in 15:
		var u := (i + 1) / 15.0
		var r := 0.0165 * pow(u, 0.62) * (1.0 + 0.05 * sin(i * 2.7) + (0.05 if i % 3 == 0 else -0.02))
		row.append([r, 0.122 * u])
	row.append([0.0125, 0.1255])
	row.append([0.0, 0.1235])
	k.lathe(row, Transform3D(Basis(Vector3(0, 0, 1), -PI * 0.5), Vector3(-0.063, 0.0165, 0.0)), skin, 0.0006, 18)
	var green := Mats.plain(Color(0.30, 0.36, 0.09), 0.7)
	for i in 5: k.rod(Vector3(0.060, 0.0165 + 0.005 * sin(i * 1.3), 0.005 * cos(i * 1.3)), Vector3(0.066 + 0.002 * (i % 3), 0.0165 + 0.008 * sin(i * 1.3), 0.008 * cos(i * 1.3)), 0.0017, green)


## A ball that was patted by two mittens. The face is a part of its own (Snowman), because it changes.
static func head(k: Kit) -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/goat/snow_ball.gdshader")
	m.set_shader_parameter("fine", 1.0)
	k.sheet(44, 26, func(u: float, v: float) -> Vector3:
		var d := Vector3(sin(PI * v) * cos(TAU * u), cos(PI * v), -sin(PI * v) * sin(TAU * u))
		return d * HEAD * (1.0 + 0.045 * PorchMake.bumps(d * 1.7) + 0.030 * PorchMake.bumps(d * 5.0 + Vector3(3, 1, 0))) * Vector3(1.02, 0.95, 1.0) + Vector3.UP * HEAD, Kit.HERE, m, Vector2(0.8, 0.4))
