class_name StandIn
extends Cat
## What CatMotion asks when the cat on the stage is not the cat of the player: a Cat without keys, without physics and without a voice. SecondCat moves it and writes its values.
## It lives in the space of a cat of normal size: a cat that is 1.1 times as big takes steps 1.1 times as long, and still no paw slides. So all places in here are those of the house divided by size.

var size := 1.0
var floor_of := Callable()       ## func(x, z) -> float: the floor of the house there. Empty: rays find the real floor
var _down := PhysicsRayQueryParameters3D.new()


func _init() -> void:
	super()
	name = "StandIn"
	collision_layer = 0
	collision_mask = 0
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	top_level = true
	for n: Node in [bite, squeeze, stunt.limp]: n.process_mode = Node.PROCESS_MODE_DISABLED
	for n in get_children(): if n is CollisionShape3D: (n as CollisionShape3D).disabled = true


# None of what the cat of the player does by itself
func _ready() -> void:
	set_physics_process(false)
	set_process_unhandled_input(false)
	set_process(false)

func _process(_dt: float) -> void: pass
func _physics_process(_dt: float) -> void: pass
func _unhandled_input(_e: InputEvent) -> void: pass
func meow(_kind: StringName = &"ask") -> void: pass
func is_warm() -> bool: return false
func listening() -> bool: return false


## The paws, the tail and the eyes ask where the floor is and what stands in the light.
func ray(from: Vector3, to: Vector3, mask := World.SOLID) -> Dictionary:
	var a := from * size
	var b := to * size
	if floor_of.is_valid() and absf(b.y - a.y) > 0.8 * a.distance_to(b):
		var lo := minf(a.y, b.y)
		var at := a.lerp(b, 0.5)
		var y := float(floor_of.call(at.x, at.z))
		if y < lo or y > maxf(a.y, b.y): return {}
		var e := 0.05
		var n := Vector3(float(floor_of.call(at.x - e, at.z)) - float(floor_of.call(at.x + e, at.z)), 2.0 * e, float(floor_of.call(at.x, at.z - e)) - float(floor_of.call(at.x, at.z + e))).normalized()
		return {"position": Vector3(at.x, y, at.z) / size, "normal": n, "collider": null}
	_down.from = a
	_down.to = b
	_down.collision_mask = mask
	if not is_instance_valid(World.stage) or not World.stage.is_inside_tree(): return {}
	var h := World.stage.get_world_3d().direct_space_state.intersect_ray(_down)
	if not h.is_empty(): h.position = (h.position as Vector3) / size
	return h
