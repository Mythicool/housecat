extends Node3D
## The porcelain cliffs: a bookcase as high as a house, with everything on it that breaks, and the great brass scale at its foot.
## Others use it like this:   Under.now.part(&"cliffs").scale_   see src/under/cliffs/scale.gd: hit, seat, spot, threw.
## The part "sleeper" (T7) takes the south pan with scale_.seat(1, me), then the ball of wool is not there.

const ORDER := 30
const Scale := preload("res://src/under/cliffs/scale.gd")
const Case := preload("res://src/under/cliffs/case.gd")
const Pieces := preload("res://src/under/cliffs/pieces.gd")

var scale_: Scale
var pieces: Pieces
var _under: Node3D


func build(under: Node3D) -> void:
	_under = under
	var zone: Node3D = under.call(&"zone", &"cliffs")
	scale_ = Scale.new()
	zone.add_child(scale_)
	await scale_.build(under)
	await Case.build(zone, under)
	pieces = Pieces.new()
	zone.add_child(pieces)
	await pieces.build(under, scale_)


func wake() -> void:
	# the soft air of the place. away.gd gives the old value back when the cat goes home
	World.cat.light_bones = maxf(World.cat.light_bones, 0.35)
	scale_.calm()
	if _under.call(&"part", &"sleeper"): pieces.take_wool()
	else: pieces.lay_wool()


func sleep() -> void:
	scale_.let_go()
	pieces.tidy()
