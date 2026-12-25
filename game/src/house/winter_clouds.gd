class_name WinterClouds
extends RefCounted
## One sky for the visible clouds and the light that reaches the house. The whole house
## fits under one patch. Keep a filtered copy of the noise on the CPU so following a
## light through the sky never requires a GPU readback.

const SIZE := 256
const FILTERED := SIZE / 4
const SCALE := Vector2(0.115, 0.165)
const SHEAR := 2.35
const DETAIL := 0.24
const HORIZON := 0.16
const GEOMETRY := Vector4(SCALE.x, SCALE.y, HORIZON, SHEAR)

var texture: ImageTexture
var parameters := PackedFloat32Array()       ## four vec4s shared with the probe and room picture shaders
var _field: PackedByteArray
var _sky: ShaderMaterial


func _init(sky: ShaderMaterial) -> void:
	_sky = sky
	var noise := FastNoiseLite.new()
	noise.seed = 1712
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.020
	noise.fractal_octaves = 5
	noise.fractal_gain = 0.48
	var image := noise.get_seamless_image(SIZE, SIZE, false, false, 0.25)
	image.convert(Image.FORMAT_R8)
	image.generate_mipmaps()
	_field = image.get_data().slice(image.get_mipmap_offset(2), image.get_mipmap_offset(3))
	texture = ImageTexture.create_from_image(image)
	sky.set_shader_parameter(&"cloud_map", texture)
	sky.set_shader_parameter(&"cloud_geometry", GEOMETRY)


## Two layers move with the falling snow, the higher one a little across the wind.
## A saved hour gets the same sky, even across midnight and after a nap.
static func drift(day: int, hour: float) -> Vector4:
	var t := ((day - 1) * 24.0 + hour) * 60.0
	return Vector4(fposmod(-0.0027 * t, 1.0), fposmod(-0.00075 * t, 1.0),
		fposmod(-0.0048 * t + 0.37, 1.0), fposmod(-0.0026 * t + 0.71, 1.0))


## Repeat and bilinear filtering about texel centres, as in sky.gdshader.
func _sample(uv: Vector2) -> float:
	var p := uv * FILTERED - Vector2(0.5, 0.5)
	var base := p.floor()
	var f := p - base
	var x := posmod(int(base.x), FILTERED)
	var y := posmod(int(base.y), FILTERED)
	var x1 := (x + 1) % FILTERED
	var y1 := (y + 1) % FILTERED
	return lerpf(lerpf(_field[y * FILTERED + x], _field[y * FILTERED + x1], f.x),
		lerpf(_field[y1 * FILTERED + x], _field[y1 * FILTERED + x1], f.x), f.y) / 255.0


## Coverage along one light ray. Snow closes the gaps between passing clouds.
## At the horizon the two layers merge in haze.
func cover(direction: Vector3, phase: Vector4, overcast: float) -> float:
	var band := _thresholds(overcast)
	var p := Vector2(direction.x, direction.z) * SCALE / (maxf(direction.y, 0.0) + HORIZON)
	var a := _sample(p + Vector2(phase.x, phase.y))
	var b := _sample(p * SHEAR + Vector2(phase.z, phase.w))
	var bank := smoothstep(band.x, band.y, lerpf(a, b, DETAIL))
	return lerpf(bank, 1.0, overcast) * smoothstep(0.01, 0.16, direction.y)


static func _thresholds(overcast: float) -> Vector2:
	return Vector2(0.49, 0.72) - Vector2(0.20, 0.12) * overcast


func follow(direction: Vector3, phase: Vector4, overcast: float, above: Vector3, night: float) -> float:
	var band := _thresholds(overcast)
	_sky.set_shader_parameter(&"drift", phase)
	_sky.set_shader_parameter(&"cloud_band", Vector4(band.x, band.y, DETAIL, overcast))
	_sky.set_shader_parameter(&"sun_light", above)
	_sky.set_shader_parameter(&"dark", night)
	parameters = PackedFloat32Array([GEOMETRY.x, GEOMETRY.y, GEOMETRY.z, GEOMETRY.w, phase.x, phase.y, phase.z, phase.w,
		band.x, band.y, DETAIL, overcast, above.x, above.y, above.z, night])
	return cover(direction, phase, overcast)
