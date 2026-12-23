class_name GymRoom
extends Node3D
## A room with simple boxes in the true sizes of furniture, to test how the cat moves. Floor lines every 10 cm (thin) and 50 cm (strong).
## The strip around z = 0 is free, so a cat can always walk along it and turn into each station.

const GRID := "shader_type spatial;
uniform vec3 tint : source_color = vec3(0.6);
uniform float rough = 0.7;
varying vec3 w;
varying vec3 n;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
float line(vec2 p, float every, float wide) {
	vec2 g = abs(fract(p / every - 0.5) - 0.5) * every;
	vec2 f = fwidth(p);
	vec2 l = smoothstep(vec2(wide) + f, vec2(wide), g);
	return max(l.x, l.y) * clamp(1.0 - max(f.x, f.y) * 6.0 / every, 0.0, 1.0);
}
void fragment() {
	vec3 a = abs(n);
	vec2 p = a.y > 0.6 ? w.xz : (a.x > 0.6 ? w.zy : w.xy);
	float l = max(line(p, 0.1, 0.0006) * 0.16, line(p, 0.5, 0.0016) * 0.4);
	ALBEDO = tint * (1.0 - l);
	ROUGHNESS = rough;
}"

## name -> {stand: where the cat stands before the jump, top: height, at: the middle of the top}
var stations := {}
var door: RigidBody3D
var robot: AnimatableBody3D      ## a flat round thing that drives in a circle
var leg: AnimatableBody3D        ## the leg of a person who walks to and fro
var moving := false
var low_table := Vector3(-0.3, 0.0, 2.5)
var closed := Vector3(-0.4, 0.0, 4.2)      ## the middle of a closed cupboard with thin walls and a floor inside, like a refrigerator
var _time := 0.0
var toys: Array[RigidBody3D] = []
var _shader := Shader.new()


func _ready() -> void:
	name = "Gym"
	_shader.code = GRID
	_light()
	var oak := Color(0.62, 0.45, 0.28)
	var wall := Color(0.80, 0.78, 0.74)
	box(Vector3(20, 0.2, 13), Vector3(0, -0.1, 0), oak, &"wood", World.L_WORLD)
	box(Vector3(20, 0.2, 13), Vector3(0, 2.7, 0), wall, &"stone", World.L_WORLD).visible = false
	box(Vector3(20, 2.6, 0.3), Vector3(0, 1.3, -6.15), wall, &"stone", World.L_WORLD)
	box(Vector3(20, 2.6, 0.3), Vector3(0, 1.3, 6.15), wall, &"stone", World.L_WORLD)
	box(Vector3(0.3, 2.6, 13), Vector3(-10.15, 1.3, 0), wall, &"stone", World.L_WORLD)
	box(Vector3(0.3, 2.6, 13), Vector3(8.15, 1.3, 0), wall, &"stone", World.L_WORLD)
	# a wall with an open doorway and a door that stands ajar
	box(Vector3(0.12, 2.6, 5.55), Vector3(-7.5, 1.3, -3.2), wall, &"stone", World.L_WORLD)
	box(Vector3(0.12, 2.6, 2.55), Vector3(-7.5, 1.3, 1.7), wall, &"stone", World.L_WORLD)
	box(Vector3(0.12, 2.6, 2.2), Vector3(-7.5, 1.3, 4.9), wall, &"stone", World.L_WORLD)
	box(Vector3(0.12, 0.55, 0.83), Vector3(-7.5, 2.325, 3.39), wall, &"stone", World.L_WORLD)
	_door(Vector3(-7.5, 0.0, 2.99))
	_furniture(oak)
	_closed_cupboard()
	_soft_things()
	_strange_things()


func box(size: Vector3, at: Vector3, color: Color, surf := &"wood", layer := World.L_FURNITURE, rough := 0.7) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = layer
	b.collision_mask = 0
	b.set_meta("surf", surf)
	b.set_meta("gi", color)
	_fill(b, size, color, rough)
	b.position = at
	add_child(b)
	return b


func _fill(b: Node3D, size: Vector3, color: Color, rough: float, at := Vector3.ZERO) -> void:
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	c.shape = s
	c.position = at
	b.add_child(c)
	var m := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	m.mesh = mesh
	m.material_override = _paint(color, rough)
	m.position = at
	b.add_child(m)


func _paint(color: Color, rough := 0.7) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = _shader
	mat.set_shader_parameter(&"tint", color)
	mat.set_shader_parameter(&"rough", rough)
	return mat


func _physics_process(dt: float) -> void:
	if not moving: return
	_time += dt
	var a := _time * 0.45
	robot.global_transform = Transform3D(Basis(Vector3.UP, -a), Vector3(-1.0 + cos(a) * 0.6, 0.005, -2.4 + sin(a) * 0.6))
	leg.position.x = 5.4 + sin(_time * 1.1) * 0.6


## Things that move, and climbable things of every kind.
func _strange_things() -> void:
	robot = AnimatableBody3D.new()
	robot.collision_layer = World.L_FURNITURE
	robot.collision_mask = 0
	robot.set_meta("surf", &"plastic")
	_round(robot, 0.17, 0.17, 0.085, Color(0.2, 0.2, 0.22), Vector3(0, 0.0425, 0))
	robot.position = Vector3(-0.4, 0.005, -2.4)
	add_child(robot)
	leg = AnimatableBody3D.new()
	leg.collision_layer = World.L_HUMAN
	leg.collision_mask = 0
	leg.set_meta("surf", &"fabric")
	_round(leg, 0.075, 0.06, 0.9, Color(0.35, 0.36, 0.5), Vector3(0, 0.45, 0))
	leg.position = Vector3(5.4, 0, 0.9)
	leg.add_to_group(&"climbable")
	add_child(leg)
	# a curtain that can be walked through: an area
	var c := Area3D.new()
	c.collision_layer = World.L_INTERACT
	c.collision_mask = 0
	c.set_meta("surf", &"fabric")
	_fill(c, Vector3(1.0, 2.0, 0.05), Color(0.65, 0.45, 0.4), 0.9)
	c.position = Vector3(-9.0, 1.05, -5.6)
	c.add_to_group(&"climbable")
	add_child(c)
	station(&"area", Vector3(-9.0, 0, -4.9), Vector3(-9.0, 0.7, -5.57))
	# a square post without a top, and a fir tree: a trunk inside of a cone
	var p := box(Vector3(0.09, 1.7, 0.09), Vector3(-9.0, 0.85, 0.9), Color(0.6, 0.5, 0.35))
	p.add_to_group(&"climbable")
	station(&"square", Vector3(-9.0, 0, 0.1), Vector3(-9.0, 0.6, 0.86))
	# a curtain with a thin board 20 cm in front of it, like the back of a sofa
	var tight := box(Vector3(0.7, 2.0, 0.03), Vector3(-9.0, 1.02, -2.0), Color(0.7, 0.6, 0.6), &"fabric")
	tight.add_to_group(&"climbable")
	box(Vector3(0.9, 0.6, 0.03), Vector3(-9.0, 0.3, -1.77), Color(0.5, 0.45, 0.4))
	var tree := StaticBody3D.new()
	tree.collision_layer = World.L_FURNITURE
	tree.collision_mask = 0
	tree.set_meta("surf", &"plant")
	_round(tree, 0.55, 0.05, 1.7, Color(0.12, 0.25, 0.14), Vector3(0, 1.1, 0))
	tree.position = Vector3(-9.0, 0, 5.0)
	tree.add_to_group(&"climbable")
	add_child(tree)
	station(&"tree", Vector3(-9.0, 0, 3.8), Vector3(-9.0, 0.5, 4.5))


## A round thing with a wide foot and a narrow top.
func _round(b: Node3D, foot: float, top: float, h: float, color: Color, at: Vector3) -> void:
	var c := CollisionShape3D.new()
	var s := ConvexPolygonShape3D.new()
	var points := PackedVector3Array()
	for i in 20:
		var a := TAU * i / 20.0
		points.append(Vector3(cos(a) * foot, -h * 0.5, sin(a) * foot))
		points.append(Vector3(cos(a) * top, h * 0.5, sin(a) * top))
	s.points = points
	c.shape = s
	c.position = at
	b.add_child(c)
	var m := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = foot
	mesh.top_radius = top
	mesh.height = h
	m.mesh = mesh
	m.material_override = _paint(color)
	m.position = at
	b.add_child(m)


func station(key: StringName, stand: Vector3, at: Vector3) -> void:
	stations[key] = {"stand": stand, "at": at, "top": at.y}


func _furniture(oak: Color) -> void:
	var white := Color(0.86, 0.85, 0.82)
	var dark := Color(0.32, 0.30, 0.30)
	# chair, back to the north
	box(Vector3(0.42, 0.04, 0.42), Vector3(-6.4, 0.43, -3.4), oak * 1.15)
	for x: float in [-6.58, -6.22]:
		for z: float in [-3.58, -3.22]: box(Vector3(0.04, 0.41, 0.04), Vector3(x, 0.205, z), oak)
	box(Vector3(0.42, 0.45, 0.03), Vector3(-6.4, 0.675, -3.6), oak)
	station(&"chair", Vector3(-6.4, 0, -2.55), Vector3(-6.4, 0.45, -3.4))
	# table
	box(Vector3(1.4, 0.04, 0.8), Vector3(-4.2, 0.73, -3.6), oak * 1.1)
	for x: float in [-4.84, -3.56]:
		for z: float in [-3.94, -3.26]: box(Vector3(0.06, 0.71, 0.06), Vector3(x, 0.355, z), oak)
	station(&"table", Vector3(-4.2, 0, -2.6), Vector3(-4.2, 0.75, -3.6))
	# counter, wall cupboard and refrigerator
	box(Vector3(2.5, 0.88, 0.6), Vector3(-0.25, 0.44, -5.7), white)
	box(Vector3(2.5, 0.04, 0.63), Vector3(-0.25, 0.90, -5.685), dark, &"stone", World.L_FURNITURE, 0.25)
	box(Vector3(1.2, 0.7, 0.35), Vector3(-0.9, 1.80, -5.825), white)
	box(Vector3(0.7, 1.8, 0.68), Vector3(1.36, 0.9, -5.66), white * 0.95, &"metal", World.L_FURNITURE, 0.35)
	station(&"counter", Vector3(0.45, 0, -4.7), Vector3(0.45, 0.92, -5.65))
	station(&"fridge", Vector3(0.45, 0.92, -5.62), Vector3(1.36, 1.8, -5.66))
	# a shelf on the wall, a window sill, and a block that is too high
	box(Vector3(0.9, 0.03, 0.26), Vector3(3.2, 1.385, -5.87), oak * 1.1)
	station(&"shelf", Vector3(3.2, 0, -5.1), Vector3(3.2, 1.4, -5.86))
	box(Vector3(1.3, 0.45, 0.26), Vector3(5.3, 0.225, -5.87), white)
	station(&"sill", Vector3(5.3, 0, -5.1), Vector3(5.3, 0.45, -5.86))
	box(Vector3(0.9, 1.9, 0.9), Vector3(7.5, 0.95, -5.5), Color(0.55, 0.42, 0.42))
	station(&"too_high", Vector3(7.4, 0, -4.4), Vector3(7.4, 1.9, -5.4))
	# stairs of boxes and a landing
	for i in 8: box(Vector3(0.8, 0.065 * (i + 1), 0.24), Vector3(-2.6, 0.0325 * (i + 1), 2.1 + 0.24 * i), white * (0.80 + 0.03 * (i % 2)))
	box(Vector3(0.8, 0.52, 0.8), Vector3(-2.6, 0.26, 4.42), white * 0.8)       # after a gap of 12 cm
	box(Vector3(0.8, 0.52, 0.6), Vector3(-2.6, 0.26, 5.32), white * 0.76)      # after a gap of 20 cm
	station(&"stairs", Vector3(-2.6, 0, 1.5), Vector3(-2.6, 0.52, 4.42))
	# a narrow gap between two cupboards, and a bench to duck under
	box(Vector3(0.6, 1.1, 1.4), Vector3(1.9, 0.55, 4.6), white * 0.9)
	box(Vector3(0.6, 1.1, 1.4), Vector3(2.8, 0.55, 4.6), white * 0.9)
	box(Vector3(1.2, 0.06, 0.4), Vector3(6.6, 0.27, 2.0), oak)
	for x: float in [6.05, 7.15]: box(Vector3(0.06, 0.24, 0.4), Vector3(x, 0.12, 2.0), oak)
	# two blocks with 1.1 m between them
	for x: float in [2.0, 3.5]: box(Vector3(0.4, 0.5, 0.4), Vector3(x, 0.25, -2.3), Color(0.45, 0.5, 0.42))
	station(&"block", Vector3(2.0, 0, -1.5), Vector3(2.0, 0.5, -2.3))
	# low boxes to step and hop onto
	box(Vector3(0.5, 0.06, 0.5), Vector3(4.6, 0.03, -2.2), Color(0.5, 0.55, 0.6))
	box(Vector3(0.36, 0.095, 0.36), Vector3(5.8, 0.0475, -2.2), Color(0.35, 0.36, 0.38), &"plastic")
	box(Vector3(0.5, 0.18, 0.5), Vector3(7.0, 0.09, -2.2), Color(0.6, 0.5, 0.35), &"paper")


## Thin walls all around and a floor 10 cm up. The cat must never get in.
func _closed_cupboard() -> void:
	var paint := Color(0.70, 0.74, 0.76)
	box(Vector3(0.6, 0.08, 0.6), closed + Vector3(0, 0.06, 0), paint)
	for s: float in [-0.28, 0.28]:
		box(Vector3(0.04, 2.3, 0.6), closed + Vector3(s, 1.15, 0), paint)
		box(Vector3(0.6, 2.3, 0.04), closed + Vector3(0, 1.15, s), paint)
	box(Vector3(0.6, 0.04, 0.6), closed + Vector3(0, 2.32, 0), paint)
	# a low table with a board 13 cm above the floor: too low for a cat to go under, too high to step on
	box(Vector3(0.96, 0.014, 0.55), low_table + Vector3(0, 0.141, 0), paint * 0.9)
	box(Vector3(1.1, 0.03, 0.6), low_table + Vector3(0, 0.415, 0), paint * 0.9)
	for x: float in [-0.5, 0.5]:
		for z: float in [-0.25, 0.25]: box(Vector3(0.04, 0.4, 0.04), low_table + Vector3(x, 0.2, z), paint * 0.8)
	# open shelves with thin boards
	for i in 5: box(Vector3(0.9, 0.018, 0.3), closed + Vector3(-1.0, 0.09 + 0.4 * i, 0.9), paint * 0.9)
	for s: float in [-0.459, 0.459]: box(Vector3(0.018, 1.8, 0.3), closed + Vector3(-1.0 + s, 0.9, 0.9), paint * 0.9)


func _soft_things() -> void:
	var moss := Color(0.30, 0.36, 0.20)
	# sofa with a gap of 17 cm
	box(Vector3(2.0, 0.26, 0.92), Vector3(-5.4, 0.30, 5.4), moss, &"fabric")
	box(Vector3(2.0, 0.42, 0.24), Vector3(-5.4, 0.64, 5.74), moss * 0.9, &"fabric")
	for s: float in [-1.0, 1.0]:
		box(Vector3(0.22, 0.45, 0.92), Vector3(-5.4 + 1.11 * s, 0.395, 5.4), moss * 0.95, &"fabric")
		for z: float in [5.0, 5.8]: box(Vector3(0.05, 0.17, 0.05), Vector3(-5.4 + 1.15 * s, 0.085, z), Color(0.2, 0.13, 0.08))
	station(&"sofa", Vector3(-5.4, 0, 4.0), Vector3(-5.4, 0.43, 5.25))
	# rug
	box(Vector3(3.4, 0.012, 2.0), Vector3(3.0, 0.006, 2.4), Color(0.86, 0.80, 0.70), &"carpet")
	# cat tree: a post with a platform that sticks out, and a curtain
	var post := StaticBody3D.new()
	post.collision_layer = World.L_FURNITURE
	post.collision_mask = 0
	post.set_meta("surf", &"fabric")
	var c := CollisionShape3D.new()
	var s := CylinderShape3D.new()
	s.radius = 0.055
	s.height = 1.5
	c.shape = s
	post.add_child(c)
	var m := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.055
	mesh.bottom_radius = 0.055
	mesh.height = 1.5
	m.mesh = mesh
	m.material_override = _paint(Color(0.72, 0.62, 0.45))
	post.add_child(m)
	post.position = Vector3(4.9, 0.75, 4.6)
	post.add_to_group(&"climbable")
	add_child(post)
	box(Vector3(0.42, 0.04, 0.42), Vector3(4.9, 1.52, 4.6), Color(0.72, 0.68, 0.62), &"carpet")
	station(&"post", Vector3(4.9, 0, 3.75), Vector3(4.9, 1.54, 4.6))
	var curtain := box(Vector3(1.2, 2.2, 0.04), Vector3(7.2, 1.15, 5.9), Color(0.75, 0.72, 0.66), &"fabric")
	curtain.add_to_group(&"climbable")
	station(&"curtain", Vector3(7.2, 0, 5.0), Vector3(7.2, 1.0, 5.88))
	for i in 5: _toy(Vector3(-0.6 + 0.35 * i, 0.05, 0.9), [0.03, 0.045][i % 2], [0.03, 0.35][i % 2])


func _toy(at: Vector3, r: float, mass: float) -> void:
	var b := RigidBody3D.new()
	b.mass = mass
	b.collision_layer = World.L_PROPS
	b.collision_mask = World.SOLID | World.L_PROPS | World.L_CAT
	b.set_meta("surf", &"plastic")
	var c := CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = r
	c.shape = s
	b.add_child(c)
	var m := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = r
	mesh.height = r * 2.0
	m.mesh = mesh
	m.material_override = _paint(Color(0.75, 0.25, 0.2))
	b.add_child(m)
	b.position = at
	add_child(b)
	toys.append(b)


## A door leaf of 14 kg on a hinge, a little open.
func _door(hinge: Vector3) -> void:
	door = RigidBody3D.new()
	door.mass = 14.0
	door.collision_layer = World.L_WORLD
	door.collision_mask = World.L_CAT
	door.angular_damp = 1.6
	door.gravity_scale = 0.0
	door.set_meta("surf", &"wood")
	_fill(door, Vector3(0.04, 2.0, 0.79), Color(0.9, 0.9, 0.88), 0.6, Vector3(0.0, 1.01, 0.4))
	door.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	door.center_of_mass = Vector3(0.0, 1.0, 0.4)
	door.position = hinge
	door.rotation.y = -0.35
	add_child(door)
	var j := HingeJoint3D.new()
	j.position = hinge
	j.rotation.x = PI * 0.5
	add_child(j)
	j.node_a = j.get_path_to(door)


func _light() -> void:
	if World.light: return
	var e := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.62, 0.70, 0.80)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.80, 0.84, 0.92)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.ssao_enabled = true
	env.ssao_radius = 0.25
	e.environment = env
	add_child(e)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.95, 0.55, 0.0)
	sun.light_energy = 1.5
	sun.light_color = Color(1.0, 0.94, 0.85)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 14.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	add_child(sun)
