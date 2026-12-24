class_name Putty
extends Node3D
## A blob of blue putty that holds a mug on the table. A paw makes it stretch and wobble, and the third swat (or a long push) tears it off. Child of the Prop.

const BLUE := Color(0.56, 0.76, 0.92)
const HOLDS := 3

var left := HOLDS
var prop: Prop
var _home := Transform3D.IDENTITY
var _axis := Vector3.RIGHT
var _swing := 0.0                ## radians
var _t := 9.0
var _long := 0.0                 ## seconds of slow pushing since the last give


func _init() -> void: name = "Putty"


func _ready() -> void:
	prop = get_parent() as Prop
	_home = prop.global_transform
	prop.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	prop.freeze = true
	var r := maxf(minf(prop.look.box.size.x, prop.look.box.size.z), 0.05) * 0.5
	var k := Kit.new()
	var m := Mats.of("rubber", BLUE)
	k.lathe([[0.0, 0.0], [r * 1.16, 0.0], [r * 1.24, 0.004], [r * 1.16, 0.010], [r * 0.98, 0.013], [0.0, 0.013]], Kit.HERE, m)
	for i in 13:                                 # pressed on with thumbs, more in some places than in others
		var a := i * 0.483 + 0.16 * sin(i * 7.0)
		var fat := 0.013 + 0.006 * sin(i * 2.3)
		k.sphere(Vector3(fat, 0.0065 + 0.003 * sin(i * 5.0), fat * 0.9), Vector3(cos(a) * r * 1.08, 0.005, sin(a) * r * 1.08), m)
	k.build(self, "Looks")
	var paw := World.cat.get_node_or_null(^"Paw") as CatPaw
	if paw:
		paw.swatted.connect(_on_swat)
		paw.pushing.connect(_on_push)


func _on_swat(what: Node, _at: Vector3) -> void: if what == prop: _give()


func _on_push(what: Node, _seconds: float) -> void:
	if what != prop: return
	_long += get_physics_process_delta_time()
	if _long > 0.9: _give()


func _give() -> void:
	_long = 0.0
	left -= 1
	if left <= 0:
		free_it(true)
		return
	var way := prop.global_position - World.cat.global_position
	way.y = 0.0
	_axis = Vector3.UP.cross(way.normalized()) if way.length() > 0.01 else Vector3.RIGHT
	_t = 0.0
	Sfx.play(&"label_peel", prop.global_position, -4.0, 0.7)
	World.noise(prop.global_position, 0.12, &"putty", prop)


func _physics_process(dt: float) -> void:
	if prop.carried or prop.is_broken:           # teeth, static, a hand
		free_it(prop.who == &"cat" and not prop.is_broken)
		return
	if not prop.freeze:                          # everybody who touches it wakes it
		prop.linear_velocity = Vector3.ZERO
		prop.angular_velocity = Vector3.ZERO
		prop.freeze = true
	if _t > 1.3: return
	_t += dt
	_swing = (0.34 if left == 1 else 0.24) * sin(_t * 21.0) * exp(-_t * 4.2) if _t < 1.3 else 0.0
	prop.global_transform = _home * Transform3D(Basis(_home.basis.inverse() * _axis, _swing), Vector3.UP * absf(_swing) * 0.03)
	position = Vector3.ZERO


## It comes off, and the putty stays on the table.
func free_it(by_cat: bool) -> void:
	set_physics_process(false)
	if prop == null or is_queued_for_deletion(): return
	if by_cat:
		var stays := get_node(^"Looks") as Node3D
		stays.reparent(World.stage)
		stays.global_transform = _home
		get_tree().create_timer(240.0).timeout.connect(stays.queue_free)
		Sfx.play(&"cork_plop", _home.origin, -2.0, 0.8)
		Bus.trick.emit(&"putty", "Unstuck", 25, _home.origin)
		if not prop.carried and not prop.is_broken:
			var way := (_home.origin - World.cat.global_position) * Vector3(1, 0, 1)
			prop.freeze = false
			prop.touch(&"cat")
			prop.apply_impulse((way.normalized() * 0.9 + Vector3.UP * 1.1) * prop.mass)
	elif not prop.is_broken and not prop.carried: prop.freeze = false
	name = "OldPutty"
	queue_free()
