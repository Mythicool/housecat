class_name PetCamShape
extends RefCounted
## The look of a pet camera: a white ball with a black face on a small foot, 9.6 cm high. It looks towards -z, and down by options.tilt degrees: they all stand high up.

const HEAD := Vector3(0.0, 0.064, 0.0)
const ROUND := 0.0315
const LENS := Vector3(0.0, 0.0, -0.0405)         ## from here the pictures are taken, seen from the middle of the head
const LAMP := Vector3(0.0125, 0.0125, -0.0340)


## The head turned down.
static func head(o: Dictionary) -> Transform3D: return Transform3D(Basis(Vector3.RIGHT, -deg_to_rad(float(o.get("tilt", 0.0)))), HEAD)


static func build(k: Kit, kind: StringName, o: Dictionary) -> bool:
	if kind != &"pet_cam": return false
	var white := Mats.plain(Color(0.86, 0.86, 0.84), 0.34)
	var black := Mats.plain(Color(0.012, 0.012, 0.014), 0.16)
	var gray := Mats.plain(Color(0.16, 0.16, 0.17), 0.45)
	k.lathe([Vector2(0.0, 0.0), Vector2(0.030, 0.0), Vector2(0.0315, 0.003), Vector2(0.029, 0.0075), Vector2(0.012, 0.0105), Vector2(0.0075, 0.017), Vector2(0.0075, 0.036), Vector2(0.0, 0.036)], Kit.HERE, white, 0.0012, 40)
	var h := head(o)
	k.sphere(ROUND, HEAD, white, 40)
	var front := func(z: float) -> Transform3D: return h * Kit.put(0, 0, z, 0, 90)
	k.cylinder(0.0225, 0.0125, front.call(-0.0335), black, 0.002)
	k.cylinder(0.0105, 0.003, front.call(-0.0350), gray, 0.001)
	k.sphere(Vector3(0.0082, 0.0082, 0.0042), h * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.0352)), black, 24)
	k.cylinder(0.0018, 0.0010, h * Kit.put(-0.0125, 0.0125, -0.0340, 0, 90), gray, 0.0003)          # the microphone
	k.tube([Vector3(0, 0.030, 0.012), Vector3(0, 0.024, 0.040), Vector3(0.006, 0.0035, 0.058), Vector3(0.012, 0.0028, 0.074)], 0.0017, Kit.HERE, white)       # a short piece of cable
	return true


## The red point on its face. bright: 0 dark .. 1 it records.
static func lamp(parent: Node3D, o: Dictionary) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.0019
	s.height = 0.0038
	s.radial_segments = 12
	s.rings = 6
	m.mesh = s
	m.position = head(o) * LAMP
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material_override = mat
	parent.add_child(m)
	light_up(m, 0.0)
	return m


static func light_up(m: MeshInstance3D, much: float) -> void:
	(m.material_override as StandardMaterial3D).albedo_color = Color(0.16, 0.008, 0.006).lerp(Color(3.0, 0.10, 0.05), much)
	m.scale = Vector3.ONE * lerpf(1.0, 1.35, much)
