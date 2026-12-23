class_name CatStandin
extends Node3D
## A plain cat of capsules. It shows direction, pose and paws while the real body is missing, and with the argument --standin.
## It is also an example of how to read the state of Cat: every number that it uses comes from the public part.

## For every pose: height and place (z) of hips and chest, head above and in front of the chest, angle of the tail (degrees, 90 = up)
const POSES := {
	&"stand": [0.185, 0.115, 0.18, -0.105, 0.085, 0.10, 55.0], &"walk": [0.185, 0.115, 0.175, -0.105, 0.075, 0.11, 40.0],
	&"trot": [0.185, 0.12, 0.175, -0.11, 0.06, 0.12, 25.0], &"run": [0.175, 0.13, 0.165, -0.125, 0.035, 0.13, 8.0],
	&"sneak": [0.135, 0.12, 0.115, -0.115, 0.015, 0.13, -8.0], &"stalk": [0.125, 0.11, 0.078, -0.125, 0.012, 0.125, -14.0],
	&"skid": [0.095, 0.09, 0.15, -0.09, 0.085, 0.08, 30.0], &"land": [0.13, 0.115, 0.115, -0.115, 0.05, 0.11, 20.0],
	&"jump": [0.18, 0.15, 0.18, -0.15, 0.05, 0.12, -10.0], &"pounce": [0.17, 0.16, 0.19, -0.15, 0.03, 0.12, 0.0], &"fall": [0.17, 0.115, 0.165, -0.115, 0.03, 0.11, 75.0],
	&"climb": [0.085, 0.13, 0.085, -0.11, 0.04, 0.12, -20.0], &"carried": [0.13, 0.12, 0.16, -0.09, 0.06, 0.09, -60.0],
	&"sit": [0.065, 0.075, 0.165, -0.045, 0.10, 0.055, -4.0], &"loaf": [0.075, 0.085, 0.082, -0.065, 0.075, 0.065, -6.0],
	&"lie": [0.055, 0.12, 0.062, -0.075, 0.05, 0.09, -6.0], &"sleep": [0.05, 0.075, 0.05, -0.05, -0.005, 0.06, -6.0],
	&"groom": [0.065, 0.075, 0.155, -0.045, 0.03, 0.085, -4.0], &"eat": [0.18, 0.12, 0.12, -0.09, -0.055, 0.125, 5.0], &"drink": [0.17, 0.12, 0.11, -0.09, -0.05, 0.13, 0.0],
	&"scratch": [0.10, 0.10, 0.20, -0.08, 0.08, 0.06, 40.0], &"dig": [0.17, 0.12, 0.14, -0.10, -0.03, 0.12, 30.0],
	&"push": [0.17, 0.12, 0.165, -0.10, 0.06, 0.12, 20.0], &"swat": [0.15, 0.10, 0.18, -0.08, 0.08, 0.09, 30.0]}
const FLOOR_POSES: Array[StringName] = [&"loaf", &"lie", &"sleep"]
const LEG := 0.1                 ## length of the upper and the lower half of a leg

var cat: Cat
var _now: Array[float] = [0.185, 0.115, 0.18, -0.105, 0.085, 0.10, 55.0]
var _lean := 0.0
var _pitch := 0.0
var _look := Vector2.ZERO        ## yaw and pitch of the head
var _parts := {}
var _time := 0.0
var _fur := StandardMaterial3D.new()
var _pale := StandardMaterial3D.new()


func _init(of: Cat) -> void:
	name = "Standin"
	cat = of
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_fur.albedo_color = Color(0.42, 0.45, 0.50)
	_fur.roughness = 0.95
	_pale.albedo_color = Color(0.72, 0.74, 0.77)
	_pale.roughness = 0.95
	_ball("hips", 0.062, _fur)
	_ball("chest", 0.06, _fur)
	_rod("belly", 0.056, _fur)
	_rod("neck", 0.036, _fur)
	_ball("head", 0.047, _fur)
	_ball("muzzle", 0.024, _pale)
	for s: String in ["l", "r"]:
		var ear := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.002
		c.bottom_radius = 0.02
		c.height = 0.042
		ear.mesh = c
		ear.material_override = _fur
		_add("ear_" + s, ear)
		var eye := StandardMaterial3D.new()
		eye.albedo_color = Color(0.35, 0.62, 0.35)
		eye.emission_enabled = true
		eye.emission = Color(0.12, 0.2, 0.1)
		_ball("eye_" + s, 0.0095, eye)
	for i in 7: _rod("tail%d" % i, 0.014 - i * 0.0009, _fur)
	for l: String in ["hl", "fl", "hr", "fr"]:
		_rod(l + "_up", 0.022 if l[0] == "f" else 0.03, _fur)
		_rod(l + "_low", 0.0155, _fur)
		_ball(l + "_paw", 0.019, _pale)


func _add(n: String, m: MeshInstance3D) -> void:
	add_child(m)
	_parts[n] = m


func _ball(n: String, r: float, mat: Material) -> void:
	var m := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 20
	s.rings = 10
	m.mesh = s
	m.material_override = mat
	_add(n, m)


func _rod(n: String, r: float, mat: Material) -> void:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = 1.0
	c.radial_segments = 14
	c.rings = 0
	m.mesh = c
	m.material_override = mat
	_add(n, m)


func _between(n: String, a: Vector3, b: Vector3) -> void:
	var y := b - a
	var l := maxf(y.length(), 0.001)
	y /= l
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	(_parts[n] as Node3D).transform = Transform3D(Basis(x, y * l, x.cross(y)), (a + b) * 0.5)


func _process(dt: float) -> void:
	_time += dt
	var pose := cat.pose
	var goal: Array = POSES.get(pose, POSES[&"stand"])
	var quick := 1.0 - exp(-(22.0 if cat.mode != Cat.Mode.GROUND or pose == &"land" else 13.0) * dt)
	for i in 7: _now[i] = lerpf(_now[i], goal[i], quick)
	var ground := cat.mode == Cat.Mode.GROUND
	var flat := lerpf(1.0, 0.5, cat.draw_crouch) if pose != &"stalk" and pose != &"sneak" and ground else 1.0
	var gather := sin(clampf(float(cat.jump.ready), 0.0, 1.0) * PI * 0.5) if not cat.jump.is_empty() and float(cat.jump.t) <= 0.0 else 0.0
	var hips := Vector3(sin(_time * 19.0) * 0.022 * cat.wiggle, _now[0] * flat - 0.075 * gather, _now[1])
	var chest := Vector3(0.0, _now[2] * flat - 0.035 * gather, _now[3])
	if pose == &"run":                                  # the back bends and stretches in a gallop
		var g := sin(cat.draw_stride * TAU)
		hips.z -= 0.03 * g
		chest.z += 0.02 * g
	_turn_body(dt, pose)
	_part("hips", hips)
	_part("chest", chest)
	_between("belly", hips, chest)
	_head(chest, dt, pose)
	_tail(hips, dt)
	_legs(hips, chest, pose)


func _part(n: String, p: Vector3) -> void:
	(_parts[n] as Node3D).position = p


func _turn_body(dt: float, pose: StringName) -> void:
	var lean := clampf(-cat.turn * cat.speed * 0.022, -0.35, 0.35) if cat.mode == Cat.Mode.GROUND else 0.0
	_lean = lerpf(_lean, lean, 1.0 - exp(-10.0 * dt))
	var pitch := cat.draw_tilt if cat.mode == Cat.Mode.GROUND else 0.0
	if not cat.jump.is_empty() and cat.mode != Cat.Mode.GROUND:
		var v := cat.velocity
		if float(cat.jump.t) > 0.0: pitch = clampf(atan2(v.y, maxf(Vector2(v.x, v.z).length(), 0.8)), -0.8, 1.15) * (0.8 if v.y > 0.0 else 0.65)
		elif cat.jump.kind == &"down": pitch = -0.95 * float(cat.jump.ready)
		elif cat.jump.kind == &"up": pitch = 0.5 * float(cat.jump.ready)
	_pitch = lerpf(_pitch, pitch, 1.0 - exp(-(20.0 if pose == &"jump" else 12.0) * dt))
	var b := Basis.from_euler(Vector3(_pitch, 0.0, _lean))
	transform = Transform3D(b, Vector3(0.0, cat.draw_lift, 0.0))


func _head(chest: Vector3, dt: float, pose: StringName) -> void:
	var want := Vector2.ZERO
	if cat.look_target is Vector3:
		var d := (cat.global_transform.basis.inverse() * ((cat.look_target as Vector3) - cat.global_position)) - (chest + Vector3(0.0, _now[4], -_now[5]))
		want = Vector2(clampf(atan2(-d.x, -d.z), -1.2, 1.2), clampf(atan2(d.y, Vector2(d.x, d.z).length()), -0.7, 0.8))
	if pose == &"groom": want = Vector2(0.5 + 0.2 * sin(_time * 5.0), -0.9 + 0.25 * sin(_time * 9.0))
	_look = _look.lerp(want, 1.0 - exp(-9.0 * dt))
	var head := chest + Vector3(0.0, _now[4], -_now[5])
	if pose == &"sleep": head.x += 0.04
	_between("neck", chest, head)
	var b := Basis.from_euler(Vector3(_look.y - _pitch * 0.6, _look.x, 0.0))
	(_parts["head"] as Node3D).transform = Transform3D(b, head)
	(_parts["muzzle"] as Node3D).transform = Transform3D(b, head + b * Vector3(0.0, -0.012, -0.038))
	for s: int in [-1, 1]:
		var n := "l" if s < 0 else "r"
		(_parts["ear_" + n] as Node3D).transform = Transform3D(b * Basis(Vector3.BACK, -0.25 * s), head + b * Vector3(0.027 * s, 0.052, 0.004))
		(_parts["eye_" + n] as Node3D).position = head + b * Vector3(0.019 * s, 0.01, -0.04)


func _tail(hips: Vector3, dt: float) -> void:
	var a := hips + Vector3(0.0, 0.03, 0.045)
	var angle := deg_to_rad(_now[6]) * 0.5 * smoothstep(0.18, 0.5, cat.roof)
	var swing := 0.12 * sin(_time * 2.1) + 0.25 * cat.wiggle * sin(_time * 11.0) - clampf(cat.turn * 0.05, -0.3, 0.3)
	for i in 7:
		var side := swing * (i + 1) * 0.32
		var b := a + Vector3(sin(side) * cos(angle), sin(angle), cos(side) * cos(angle)) * 0.04
		b.y = maxf(b.y, 0.014) if cat.mode == Cat.Mode.GROUND else b.y
		_between("tail%d" % i, a, b)
		a = b
		angle += deg_to_rad(_now[6]) * 0.17 * smoothstep(0.18, 0.5, cat.roof)


func _legs(hips: Vector3, chest: Vector3, pose: StringName) -> void:
	var v := absf(cat.speed) + absf(cat.turn) * 0.045
	var order := [0.0, 0.25, 0.5, 0.75]                # walk: hind left, front left, hind right, front right
	var stays := 0.62
	if pose == &"trot":
		order = [0.0, 0.5, 0.5, 0.0]
		stays = 0.5
	elif pose == &"run":
		order = [0.0, 0.5, 0.12, 0.62]
		stays = 0.32
	var half := minf(CatGround.stride_length(v) * stays * 0.5, 0.15) * smoothstep(0.03, 0.2, v)
	var i := 0
	for l: String in ["hl", "fl", "hr", "fr"]:
		var front := l[0] == "f"
		var s := -1.0 if l[1] == "l" else 1.0
		var root := (chest if front else hips) + Vector3(0.045 * s, -0.01, 0.0)
		var foot := Vector3(0.042 * s, 0.012, root.z)
		if cat.mode == Cat.Mode.GROUND and not FLOOR_POSES.has(pose):
			var f := fposmod(cat.draw_stride + float(order[i]), 1.0)
			if f < stays: foot.z += lerpf(-half, half, f / stays) * signf(cat.speed + 0.001)
			else:
				var u := (f - stays) / (1.0 - stays)
				foot.z += lerpf(half, -half, smoothstep(0.0, 1.0, u)) * signf(cat.speed + 0.001)
				foot.y += sin(u * PI) * (0.02 + half * 0.35)
			if pose == &"skid": foot.z -= 0.09 if front else 0.06
			if (pose == &"sit" or pose == &"groom") and not front: foot.z -= 0.075
			if pose == &"swat" and l == "fr": foot = Vector3(0.05, 0.12, root.z - 0.17)
		elif cat.mode == Cat.Mode.GROUND: foot = Vector3(0.055 * s, 0.014, root.z - (0.09 if front else 0.05)) if pose == &"lie" else Vector3(0.03 * s, 0.012, root.z - 0.02)
		elif cat.mode == Cat.Mode.CLIMB or cat.mode == Cat.Mode.GLIDE:
			var pull := sin((float(cat.climbing.get("reach", 0.0)) + (0.5 if (l == "fl" or l == "hr") else 0.0)) * TAU)
			foot = Vector3(0.07 * s, 0.01, root.z - (0.07 if front else 0.0) - 0.045 * pull)
		elif pose == &"carried": foot = root + Vector3(0.0, -0.16, 0.03)
		else: foot = _air_foot(root, s, front, pose)
		_leg(l, root, foot, front)
		i += 1


## In the air: push off, tuck, reach for the landing.
func _air_foot(root: Vector3, s: float, front: bool, pose: StringName) -> Vector3:
	var t := float(cat.jump.t) if not cat.jump.is_empty() else 0.5
	if t <= 0.0:                                        # still in the crouch
		if not cat.jump.is_empty() and cat.jump.kind == &"down" and front: return root + Vector3(0.0, -0.17, -0.06 - 0.06 * float(cat.jump.ready))
		return Vector3(0.045 * s, 0.012, root.z)
	if pose == &"fall": t = clampf(1.0 - cat.air_left / 0.35, 0.3, 1.0)
	var go := root + (Vector3(0.0, -0.05, -0.20) if front else Vector3(0.0, -0.10, 0.19))
	var tuck := root + (Vector3(0.0, -0.10, -0.11) if front else Vector3(0.0, -0.12, 0.03))
	var reach := root + (Vector3(0.01 * s, -0.17, -0.12) if front else Vector3(0.01 * s, -0.16, -0.02))
	return go.lerp(tuck, smoothstep(0.1, 0.5, t)).lerp(reach, smoothstep(0.6, 1.0, t))


func _leg(l: String, root: Vector3, foot: Vector3, front: bool) -> void:
	var d := foot - root
	if d.length() > LEG * 1.98: d = d.normalized() * LEG * 1.98
	foot = root + d
	var half := d * 0.5
	var out := sqrt(maxf(LEG * LEG - half.length_squared(), 0.0))
	var bend := (Vector3.BACK if front else Vector3.FORWARD)
	bend = (bend - d.normalized() * bend.dot(d.normalized())).normalized()
	var knee := root + half + bend * out
	_between(l + "_up", root, knee)
	_between(l + "_low", knee, foot)
	_part(l + "_paw", foot + Vector3(0.0, 0.006, -0.008))
