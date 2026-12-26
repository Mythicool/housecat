extends Node3D
## The porcelain cliffs: a bookcase as high as a house, with everything on it that breaks, and the great brass scale at its foot.
## Others use it like this:   Under.now.part(&"cliffs").scale_   see src/under/cliffs/scale.gd: hit, seat, spot, threw.

const ORDER := 30
const Scale := preload("res://src/under/cliffs/scale.gd")

var scale_: Scale


func build(under: Node3D) -> void:
	var zone: Node3D = under.call(&"zone", &"cliffs")
	scale_ = Scale.new()
	zone.add_child(scale_)
	await scale_.build(under)


func wake() -> void:
	# the soft air of the place. away.gd gives the old value back when the cat goes home
	World.cat.light_bones = maxf(World.cat.light_bones, 0.35)
	scale_.calm()


func sleep() -> void:
	scale_.let_go()
