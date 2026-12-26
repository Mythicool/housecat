extends Node3D
## The hall of the Under: a hall as high as a church below the floor of the house, sixteen times too big. Everything here stands still and lies in few meshes.
##   shell_sky.gd       boards, beams, nails, cobwebs          shell_walls.gd   bricks, copper pipe, cable
##   shell_floor.gd     old planks below felted dust           overlook.gd      the sleeve, the velvet and the steps where the cat arrives
## The zones of the other builders stay empty: here are only the floor and the dust.

const Giant := preload("res://src/under/giant.gd")
const Boards := preload("res://src/under/shell_sky.gd")
const Walls := preload("res://src/under/shell_walls.gd")
const Ground := preload("res://src/under/shell_floor.gd")
const Overlook := preload("res://src/under/overlook.gd")


func build(under: Node3D) -> void:
	_bodies()
	await Ground.build(self, under)
	await Boards.build(self, under)
	await Walls.build(self, under)
	await Overlook.build(under.call(&"zone", &"overlook"), under)


## Floor, walls and sky are plain boxes. Nothing with a body reaches out of Under.BOX.
func _bodies() -> void:
	var floor_ := Giant.block(self, Vector3(40.0, 1.0, 58.0), Vector3(36.0, 0.0, 0.0), &"carpet")
	floor_.collision_layer = World.L_WORLD
	floor_.set_meta(&"dust", 0.5)
	for b: Array in [[Vector3(1.0, 25.0, 58.0), Vector3(17.4, 12.5, 0.0)], [Vector3(1.0, 25.0, 58.0), Vector3(54.6, 12.5, 0.0)], [Vector3(38.0, 25.0, 1.0), Vector3(36.0, 12.5, -28.6)], [Vector3(38.0, 25.0, 1.0), Vector3(36.0, 12.5, 28.6)]]:
		Giant.block(self, b[0], b[1], &"stone").collision_layer = World.L_WORLD
	Giant.block(self, Vector3(38.0, 1.0, 58.0), Vector3(36.0, 24.7, 0.0), &"wood").collision_layer = World.L_WORLD
	for x in Boards.BEAMS: Giant.block(self, Vector3(Boards.BEAM.x, Boards.BEAM.y, 56.0), Vector3(x, Boards.UNDER - Boards.BEAM.y * 0.5, 0.0), &"wood")
