extends Node3D
## One slipper of somebody, eight times as big. It stands with its back open, and what is driven past it goes in.

const Giant := preload("res://src/under/giant.gd")
const TIMES := 8.0
const AT := Vector3(24.35, 0.5, -6.62)
const SKIN := {"side": "left", "color": Color(0.36, 0.28, 0.30), "dust": 0.55, "worn": 0.7}
const SOLE := 0.150                              ## the plush, above the floor


func build(under: Node3D) -> void:
	name = "Slipper"
	position = AT
	rotation.y = PI * 0.5                        # the toe points west, the open back east, to where they live
	await Giant.prepare(under, &"slipper", TIMES, SKIN)
	Giant.stand(self, &"slipper", TIMES, Transform3D.IDENTITY, SKIN)


## The floor behind the heel.
func door() -> Vector3: return global_transform * Vector3(0.0, 0.02, 1.32)


func out() -> Vector3: return global_basis.z


## Fourteen places on the plush, the first ones deep in the toe.
func place(i: int) -> Vector3:
	var row := i / 3
	var x := (i % 3 - 1) * 0.175 + (0.03 if row % 2 else -0.03)
	return global_transform * Vector3(x * (0.95 if row < 4 else 0.7), SOLE + 0.01, -0.02 + row * 0.185)
