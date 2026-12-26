extends Node3D
## The quiet end of the hall: hills of giant wool, seven copper pipes, warm air that carries, and a place in the sun.
## Others use it like this:   var d := Under.now.part(&"dunes")
##   d.is_loafing()      the cat has rested on the cushion in the sun for more than 3.5 s (T7: come and sit down)
##   d.sun_place()       the middle of that cushion, world
##   d.land.at(x, z)     the height of the wool

const ORDER := 40
const Giant := preload("res://src/under/giant.gd")
const Work := preload("res://src/under/shell_work.gd")
const Wool := preload("res://src/under/dunes/wool.gd")
const Land := preload("res://src/under/dunes/land.gd")
const Wear := preload("res://src/under/dunes/wear.gd")
const Organ := preload("res://src/under/dunes/organ.gd")
const Rest := preload("res://src/under/dunes/rest.gd")

var wool := Wool.new()
var land := Land.new()
var wear: Wear
var organ: Organ
var rest: Rest
var cost_usec := 0
var _last_y := 0.0
var _before := 0.0
var _falls := 0.0                             ## metres per second, downwards


func build(under: Node3D) -> void:
	set_physics_process(false)
	var zone: Node3D = under.call(&"zone", &"dunes")
	await wool.prepare(self, under)
	await _hills(zone, under)
	await _toys(zone, under)
	organ = Organ.new()
	zone.add_child(organ)
	await organ.build(under, land)
	rest = Rest.new()
	zone.add_child(rest)
	await rest.build(under, land, wool.mat)
	Bus.cat_meowed.connect(func(kind: StringName, at: Vector3) -> void: if is_visible_in_tree(): organ.heard(kind, at))
	set_physics_process(true)


## Hills and clothes are drawn on another core: two meshes and the bobble, all with the same material.
func _hills(zone: Node3D, under: Node3D) -> void:
	wear = Wear.new(land)
	var made: Array[ArrayMesh] = []
	await under.call(&"aside", func() -> void:
		land.work()
		made.append(land.buf.mesh(wool.mat)))
	await under.call(&"aside", func() -> void:
		wear.work()
		made.append(wear.buf.mesh(wool.mat))
		made.append(wear.bobble.mesh(wool.mat)))
	for i in 3:
		Work.show(zone, ["Hills", "Clothes", "Bobble"][i], made[i])
		await under.call(&"breath")
	Wool.body(zone, "HillsBody", land.shape, 0.60)
	await under.call(&"breath")
	Wool.body(zone, "ClothesBody", wear.shape, 0.60)
	await under.call(&"breath")
	Wool.body(zone, "HatBody", wear.hat, 0.85)
	var b := StaticBody3D.new()
	b.name = "BobbleBody"
	b.collision_layer = World.L_FURNITURE
	b.collision_mask = 0
	var c := CollisionShape3D.new()
	c.shape = SphereShape3D.new()
	(c.shape as SphereShape3D).radius = Wear.BOBBLE * 0.96
	b.add_child(c)
	b.position = wear.top
	Kit.mark(b, &"fabric")
	b.set_meta(&"bounce", 1.0)
	b.add_to_group(&"climbable")
	zone.add_child(b)
	land.buf = null
	wear.buf = null
	wear.bobble = null


## The cushion in the sun, a corduroy pillow as the step to it, and somebody's knitting.
func _toys(zone: Node3D, under: Node3D) -> void:
	var cord := Giant.old("corduroy", Color(0.62, 0.42, 0.16), 5.0, {"dust": 0.35, "worn": 0.5, "grime": 0.5})
	await under.call(&"breath")
	var edge := Giant.old("corduroy", Color(0.40, 0.25, 0.10), 5.0, {"dust": 0.35, "worn": 0.5, "grime": 0.5})
	await under.call(&"breath")
	var wood := Giant.old("birch", Color(0.95, 0.80, 0.58), 2.0, {"dust": 0.3, "worn": 0.8, "grime": 0.6})
	await under.call(&"breath")
	var pillow := Transform3D(Basis(Vector3.UP, 0.35) * Basis(Vector3.RIGHT, 0.16), Vector3(32.9, land.at(32.9, -9.8) + 0.26, -9.8))
	Work.show(zone, "Pillow", await Work.mesh(under, func(k: Kit) -> void:
		k.pillow(Vector3(2.3, 0.85, 1.7), pillow, cord, 0.045, 0.0, 1.0, edge)
		for n: Array in Wear.NEEDLES:
			var a := _needle(n)
			k.tube([a[0], a[0].lerp(a[1], 0.94), a[1]], [0.055, 0.055, 0.012], Kit.HERE, wood, false, 2, 16)
			k.sphere(0.12, a[0], edge, 20)))
	Giant.block(zone, Vector3(2.0, 0.62, 1.4), pillow, &"fabric").set_meta(&"bounce", 0.9)
	for row: Array in [[Vector2(27.6, -9.6), 15.0, Color(0.55, 0.16, 0.10)], [Vector2(31.6, -8.3), 11.0, Color(0.72, 0.60, 0.34)]]:
		var o := {"color": row[2], "dust": 0.4}
		await Giant.prepare(under, &"yarn_ball", row[1], o)
		var p: Vector2 = row[0]
		Giant.stand(zone, &"yarn_ball", row[1], Kit.put(p.x, land.at(p.x, p.y) - 0.06, p.y, 40), o)
		await under.call(&"breath")


func _needle(n: Array) -> Array[Vector3]:
	var a: Vector2 = n[0]
	var b: Vector2 = n[1]
	return [Vector3(a.x, 2.55, a.y), Vector3(b.x, land.at(b.x, b.y) - 0.02, b.y)]


func wake() -> void:
	wool.smooth()
	organ.wake()
	var paw := World.cat.get_node_or_null(^"Paw")
	if paw and not paw.is_connected(&"swatted", _swatted): paw.connect(&"swatted", _swatted)


func sleep() -> void:
	wool.smooth()
	organ.sleep(World.cat)
	rest.sleep(World.cat)


func _swatted(_what: Variant, _at: Vector3) -> void:
	if is_visible_in_tree(): organ.swatted(World.cat)


# --- what others ask ---

func is_loafing() -> bool: return rest != null and rest.is_loafing()


func sun_place() -> Vector3: return rest.place if rest else Land.SUN


## A fall that ends on the wool, with the paws, without bones or with a bounce: only the way of the cat tells all three.
func _feel_fall(p: Vector3, dt: float) -> void:
	var v := (_last_y - p.y) / dt
	_last_y = p.y
	if absf(v) > 30.0: v = 0.0          # it was put somewhere else
	var hard := maxf(_falls, _before)          # the last tick of a fall is only half a way
	if hard > 1.5 and v < 0.3 and (absf(p.y - land.at(p.x, p.z)) < 0.7 or p.distance_to(wear.top) < Wear.BOBBLE + 0.4):
		wool.fell(p, hard)
		_falls = 0.0
	_before = _falls
	_falls = v


func _physics_process(dt: float) -> void:
	var t0 := Time.get_ticks_usec()
	var cat := World.cat as Cat
	var on: Node = cat.floor_body if is_instance_valid(cat.floor_body) else null
	var on_wool := cat.mode == Cat.Mode.GROUND and on != null and on.has_meta(&"bounce") and get_parent().is_ancestor_of(on)
	_feel_fall(cat.global_position, dt)
	wool.tick(cat, on_wool, dt)
	rest.tick(cat, dt)
	organ.tick(cat, rest.calm, dt)
	cost_usec = Time.get_ticks_usec() - t0
