class_name FoodCan
extends Node3D
## The lid and the inside of a can of tuna. The can itself is a Prop (tin_can), this hangs on it. FoodCan.of(prop).open(0 .. 1)

const SIZE := Vector3(0.088, 0.044, 0.088)
const SPOT := Vector3(-3.66, 0.0, -4.40)      ## on the kitchen counter between the sink and the place where Robin chops

static var all: Array[FoodCan] = []

var prop: Prop
var how_open := 0.0
var _hinge := Node3D.new()
var _fish: Node3D


## The one can that always stands in the kitchen. Boot step.
static func put_out() -> void:
	all.clear()
	if World.props == null or World.house == null or not Plan.stations.has(&"counter"): return
	make(top_at(SPOT))


static func top_at(p: Vector3) -> Vector3:
	var h := World.ray(Vector3(p.x, 1.4, p.z), Vector3(p.x, 0.0, p.z), World.SOLID)
	return h.position if not h.is_empty() else Vector3(p.x, 0.9, p.z)


static func make(at: Vector3) -> FoodCan:
	var p := Props.make(&"tin_can", Transform3D(Basis(Vector3.UP, 0.4), at), {"size": SIZE, "title": "can of tuna", "color": Color(0.16, 0.36, 0.55)})
	var f := FoodCan.new()
	f.prop = p
	p.add_child(f)
	all.append(f)
	return f


static func of(p: Node) -> FoodCan:
	for f in all: if is_instance_valid(f) and f.prop == p: return f
	return null


## The can on the counter in front of Robin, or null.
static func on_counter() -> FoodCan:
	for f in all:
		if not is_instance_valid(f) or f.prop.is_broken or f.prop.carried: continue
		var p := f.prop.global_position
		if p.y > 0.7 and p.y < 1.1 and Vector2(p.x - SPOT.x, p.z - SPOT.z).length() < 0.30 and f.prop.global_basis.y.y > 0.9: return f
	return null


func _init() -> void: name = "Lid"


func _exit_tree() -> void: all.erase(self)


func _ready() -> void:
	var k := Kit.new()
	k.lathe([[0.0, 0.0], [0.0385, 0.0]], Kit.HERE, Mats.of("gloss", Color(0.62, 0.40, 0.31)), 0.0, 24)
	for i in 9:                                  # flakes of fish in their oil
		var a := i * 2.4
		k.sphere(Vector3(0.011, 0.0022, 0.0065), Transform3D(Basis(Vector3.UP, a * 1.7), Vector3(cos(a), 0, sin(a)) * (0.007 + 0.0029 * i)), Mats.of("gloss", Color(0.78, 0.57, 0.45) if i % 2 else Color(0.70, 0.48, 0.37)), 8)
	_fish = k.build(self, "Fish", Kit.HERE, false)
	_fish.position.y = SIZE.y + 0.0004
	_hinge.position = Vector3(0, SIZE.y + 0.0012, 0.040)
	add_child(_hinge)
	k = Kit.new()
	k.lathe([[0.0, 0.0], [0.040, 0.0], [0.041, 0.0008], [0.040, 0.0016], [0.034, 0.0010], [0.0, 0.0010]], Vector3(0, 0, -0.040), Mats.of("brushed_metal"), 0.0, 32)
	k.box(Vector3(0.012, 0.0014, 0.020), Vector3(0, 0.0022, -0.064), Mats.of("brushed_metal"), 0.0005)          # the ring to pull at
	k.build(_hinge, "Cover", Kit.HERE, false)
	open(0.0)


func open(how: float) -> void:
	how_open = how
	_hinge.rotation.x = deg_to_rad(118.0) * how
	_fish.visible = how > 0.01


## Slowly, from Robin's hand. The tween belongs to the can, so a scene that ends in the middle still ends with a lid.
func swing(to: float, seconds: float) -> void:
	var t := create_tween()
	t.tween_method(open, how_open, to, seconds).set_trans(Tween.TRANS_SINE)
