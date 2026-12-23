class_name Interact
extends Area3D
## Something that the cat can use with the key "use": a bowl, a post, a nest, a cupboard. CatUse finds the best one in reach. CatActs walks the cat to `spot`,
## then calls begin(cat), tick(cat, dt) until it returns false, and end(cat). A push on the stick ends it. Ready ones are in uses.gd. A new one:
##   class Bell extends Interact:
##       func tick(cat: Cat, dt: float) -> bool: ...
##   var b := Bell.new()
##   b.verb = &"push"          # pose and sound follow from it, see CatActs.POSES. `pose` overrules it
##   b.prompt = "Ring"
##   b.spot = Kit.put(...)     # in the world, or let can() work it out
##   b.put_on(node, Vector3(0, 0.3, 0))

var verb: StringName = &"sit"
var prompt := ""                 ## one to four words for the screen
var rank := 1.0
var pose: StringName = &""       ## empty = it follows from the verb
var spot := Transform3D.IDENTITY ## where the cat stands, -Z is its nose. can() may choose a new one
var mouth: Variant = null        ## Vector3: where the nose goes when it eats or drinks. null = the middle of the area
var time := 0.0                  ## seconds since begin


func _init() -> void:
	collision_layer = World.L_INTERACT
	collision_mask = 0
	monitoring = false
	input_ray_pickable = false


## Hangs it on a node. radius: how big the place is that the cat finds.
func put_on(parent: Node3D, at := Vector3.ZERO, radius := 0.10) -> Interact:
	var c := CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = radius
	c.shape = s
	add_child(c)
	parent.add_child(self)
	position = at
	return self


## Is it of use now, for a cat at this place? Called ten times a second when the cat is near.
func can(_cat: Cat) -> bool:
	return true


func begin(_cat: Cat) -> void:
	time = 0.0


func tick(_cat: Cat, dt: float) -> bool:
	time += dt
	return time < 4.0


func end(_cat: Cat) -> void:
	pass


## Tells the needs of the cat (sim module) what it got: food, water, claws, litter, comfort. amount 1 = all that it wants.
static func give(need: StringName, amount: float) -> void:
	if World.sim and World.sim.has_method(&"take"): World.sim.call(&"take", need, amount)


## The nearest free place on the floor from which the nose reaches a point. null when there is none.
static func around(cat: Cat, p: Vector3, far := 0.225) -> Variant:
	var to := p - cat.global_position
	var ahead := atan2(-to.x, -to.z) if Vector2(to.x, to.z).length() > 0.03 else cat.yaw
	for turn: float in [0.0, 0.4, -0.4, 0.8, -0.8, 1.3, -1.3, 1.9, -1.9, 2.5, -2.5, PI]:
		var yaw := ahead + turn
		var way := Vector3(-sin(yaw), 0.0, -cos(yaw))
		var at := p - way * far
		var h := cat.ray(Vector3(at.x, p.y + 0.12, at.z), Vector3(at.x, p.y - 0.18, at.z))
		if h.is_empty() or (h.normal as Vector3).y < 0.85: continue
		at.y = (h.position as Vector3).y
		if cat.finder._room_at(at + Vector3.UP * 0.005) and cat.finder._room_at(at - way * 0.10 + Vector3.UP * 0.02): return Transform3D(Basis(Vector3.UP, yaw), at)
	return null


## The node itself or one of its parents that carries this mark. Furniture marks sometimes a body and sometimes the whole piece.
static func marked(n: Node, mark: StringName) -> Node:
	for i in 4:
		if n == null or n == World.stage: return null
		if n.has_meta(mark): return n
		n = n.get_parent()
	return null
