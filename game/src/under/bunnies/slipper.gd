extends Node3D
## One slipper of somebody, eight times as big. It stands with its back open, and what is driven past it goes in.

const Giant := preload("res://src/under/giant.gd")
const TIMES := 8.0
const THRESHOLD := Vector3(25.67, 0.5, -6.62)
const BACK := 1.32
const SKIN := {"side": "left", "color": Color(0.36, 0.28, 0.30), "dust": 0.55, "worn": 0.7}
const SOLE := 0.160                              ## middle of the curved fleece

signal found_place(i: int, foot: Vector3, normal: Vector3)

var _body: StaticBody3D
var _places := {}


func build(under: Node3D) -> void:
	name = "Slipper"
	# Pivot the toe away from the north shoebox. Keep the shepherd's
	# target at the same point and turn all fourteen resting places with it.
	rotation.y = deg_to_rad(72.0)
	position = THRESHOLD - basis.z * BACK
	await Giant.prepare(under, &"slipper", TIMES, SKIN)
	_body = Giant.stand(self, &"slipper", TIMES, Transform3D.IDENTITY, SKIN)
	var look := _body.get_node(^"Looks") as MeshInstance3D
	look.mesh = _inside(look.mesh)


## The wool under the instep gets little light. Shade just the lining
## and footbed of this slipper, preserving the original shared mesh.
static func _inside(source: Mesh) -> ArrayMesh:
	var m := ArrayMesh.new()
	for i in source.get_surface_count():
		var arrays := source.surface_get_arrays(i)
		var mat := source.surface_get_material(i)
		if mat is ShaderMaterial and mat.get_shader_parameter("product") == 1:
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
			for j in vertices.size():
				var p := vertices[j]
				var opening := 0.035 + 1.2 * p.x * p.x
				var shade := 1.0 - smoothstep(-0.82, 0.19, p.z - opening)
				shade *= smoothstep(0.09, 0.145, p.y)
				colours[j] *= Color.WHITE.lerp(Color(0.39, 0.35, 0.34), shade)
			arrays[Mesh.ARRAY_COLOR] = colours
		m.add_surface_from_arrays(source.surface_get_primitive_type(i), arrays)
		m.surface_set_material(i, mat)
	return m


## The floor behind the heel.
func door() -> Vector3: return global_transform * Vector3(0.0, 0.02, BACK)


func out() -> Vector3: return global_basis.z


## Fourteen places on the plush, the first ones deep in the toe.
func place(i: int) -> Vector3:
	if _places.has(i): return _places[i]
	var row := i / 3
	var x := (i % 3 - 1) * 0.175 + (0.03 if row % 2 else -0.03)
	var p := global_transform * Vector3(x * (0.95 if row < 4 else 0.7), SOLE, -0.02 + row * 0.185)
	# A single probe on entry. The heel lip rises above the worn middle.
	var hit := World.ray(p + Vector3.UP * 0.065, p - Vector3.UP * 0.065, World.L_FURNITURE)
	if hit.get("collider") == _body:
		p.y = hit.position.y
		_places[i] = p
		found_place.emit(i, p, hit.normal)
	return p
