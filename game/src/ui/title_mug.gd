extends Node3D
## Empty stoneware mug. Pivot at the centre of the foot, handle toward local -X.

const HEIGHT := 0.105
const RADIUS := 0.043


func _init() -> void:
	var glaze := ShaderMaterial.new()
	glaze.shader = preload("res://shaders/ui/title_mug.gdshader")
	var k := Kit.new()
	k.shift = false
	# Turn the recessed foot, straight wall, rolled lip and deep well in one piece.
	k.lathe([
		[0, 0.0016], [0.032, 0.0016], [0.034, 0], [0.038, 0],
		[0.040, 0.0006], [0.0415, 0.002], [0.0421, 0.004], [0.0424, 0.008],
		[0.0427, 0.048], [0.0426, 0.096], [RADIUS, 0.1028],
		[0.0428, 0.1038], [0.0421, 0.1047], [0.041, HEIGHT],
		[0.0399, 0.1047], [0.0392, 0.1038], [0.039, 0.1028],
		[0.0388, 0.017], [0.0383, 0.0135], [0.037, 0.011], [0.034, 0.009],
		[0.030, 0.0083], [0, 0.0083]
	], Kit.HERE, glaze, 0.0, 64)
	# The loop flares into the clay at both roots. Keep the ends inside the wall.
	k.tube([
		Vector3(-0.0405, 0.075, 0), Vector3(-0.046, 0.076, 0),
		Vector3(-0.056, 0.0755, 0), Vector3(-0.064, 0.070, 0),
		Vector3(-0.0675, 0.059, 0), Vector3(-0.065, 0.046, 0),
		Vector3(-0.057, 0.036, 0), Vector3(-0.046, 0.030, 0),
		Vector3(-0.0405, 0.029, 0)
	], [0.0085, 0.0065, 0.0059, 0.0057, 0.0057, 0.0056, 0.0055, 0.0059, 0.008], Kit.HERE, glaze, true, 0, 18)
	k.build(self, "Stoneware")
