extends Node3D
## What one sees of the wind: a column of dust from the floor to the nozzle, that leans, turns and is lit by whatever crack it crosses. Air in the fog of the hall, and two thousand specks.
##   show_at(now, rise)      rise: seconds that the wind has blown upwards. thick: how much of it there is, it comes and goes softly by itself

const Way := preload("res://src/under/storm/way.gd")
const Under := preload("res://src/under/under.gd")
const SPECKS := 2600

var thick := 0.0
var shine := 0.0

var _dust: ShaderMaterial
var _air: ShaderMaterial
var _fog: FogVolume


func build(under: Node3D) -> void:
	name = "Column"
	visible = false
	_dust = ShaderMaterial.new()
	_dust.shader = load("res://shaders/under/storm_dust.gdshader")
	Way.tell(_dust)
	await under.call(&"breath")
	var made: Array[Resource] = []
	await under.call(&"aside", func() -> void:
		made.append(_specks())
		made.append(_noise()))
	var m := MeshInstance3D.new()
	m.name = "Specks"
	m.mesh = made[0]
	m.material_override = _dust
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	m.custom_aabb = Under.LAND
	add_child(m)
	_air = ShaderMaterial.new()
	_air.shader = load("res://shaders/under/storm_air.gdshader")
	Way.tell(_air)
	_air.set_shader_parameter("rough", made[1])
	_fog = FogVolume.new()
	_fog.name = "Air"
	_fog.shape = RenderingServer.FOG_VOLUME_SHAPE_BOX
	_fog.size = Vector3(17.0, 24.0, 17.0)
	_fog.material = _air
	add_child(_fog)


static func _specks() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 25
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var c := PackedColorArray()
	var id := PackedInt32Array()
	for i in SPECKS:
		var p := Vector3(rng.randf() * TAU, sqrt(rng.randf_range(0.03, 1.0)), rng.randf())
		var some := Color(rng.randf(), rng.randf(), rng.randf(), rng.randf())
		var n := v.size()
		for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			v.append(p)
			uv.append(q)
			c.append(some)
		id.append_array([n, n + 1, n + 2, n, n + 2, n + 3])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_INDEX] = id
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


## Clouds that repeat, 32 points wide.
static func _noise() -> ImageTexture3D:
	const N := 32
	var f := FastNoiseLite.new()
	f.seed = 11
	f.frequency = 1.0
	f.noise_type = FastNoiseLite.TYPE_SIMPLEX
	f.fractal_octaves = 1
	var list: Array[Image] = []
	for z in N:
		var im := Image.create(N, N, false, Image.FORMAT_L8)
		for y in N:
			for x in N:
				var s := 0.0
				for o: int in [3, 6]:          # on three circles, so that the ends meet
					var a := Vector3(x, y, z) * TAU / N
					var r := o / TAU
					s += (f.get_noise_3d(cos(a.x) * r + 7.0 * o, sin(a.x) * r + cos(a.y) * r, sin(a.y) * r + cos(a.z) * r * 1.3) + f.get_noise_3d(sin(a.z) * r, cos(a.y) * r - 3.0, cos(a.x) * r + 5.0)) * (0.5 if o == 3 else 0.3)
				im.set_pixel(x, y, Color.WHITE * clampf(0.5 + 0.62 * s, 0.0, 1.0))
		list.append(im)
	var t := ImageTexture3D.new()
	t.create(Image.FORMAT_L8, N, N, N, false, list)
	return t


func show_at(now: float, rise: float) -> void:
	visible = thick > 0.004 or shine > 0.004
	if not visible: return
	_dust.set_shader_parameter("now", now)
	_dust.set_shader_parameter("rise", rise)
	_air.set_shader_parameter("rise", rise)
	_dust.set_shader_parameter("thick", maxf(thick, shine * 0.7))
	_dust.set_shader_parameter("shine", shine)
	_air.set_shader_parameter("now", now)
	_air.set_shader_parameter("thick", thick)
	_fog.global_position = Way.lean(now, 12.0)
	_fog.visible = thick > 0.004
