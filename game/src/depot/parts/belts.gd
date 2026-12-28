extends Node3D
## The sorting line. One distance table drives the colliders, parcels, tread
## shader, tower slide and the delivery box that comes through the hatch.

const ORDER := 10
const Depot := preload("res://src/depot/depot.gd")
const Course := preload("res://src/depot/belts/course.gd")
const Freight := preload("res://src/depot/belts/freight.gd")
const Stop := preload("res://src/depot/belts/stop.gd")
const Slide := preload("res://src/depot/belts/slide.gd")
const Works := preload("res://src/depot/belts/works.gd")

signal passed(prop: Prop, where: StringName)

var course := Course.new()
var button: Stop
var freight: Freight
var slide: Slide
var surface: Array[StaticBody3D] = []
var depot: Node3D
var _works: Works
var _speed := INF


func near(p: Vector3) -> float: return course.near(p)
func point(s: float) -> Transform3D: return course.point(s)
func speed_at(s: float) -> float: return course.gear(course.on_line(s)) * depot.pulse.speed
func drop(size: StringName, s: float) -> void: freight.drop(size, s)


func build(of: Node3D) -> void:
	depot = of
	process_physics_priority = -8
	for line in course.lines:
		_surface(line.frame, line.end - line.from, line.gear)
	var steps := []
	for i in Course.SEGMENTS:
		var a := Course.curve(float(i) / Course.SEGMENTS)
		var b := Course.curve(float(i + 1) / Course.SEGMENTS)
		var at := Transform3D(Basis.looking_at(b - a), (a + b) * 0.5)
		steps.append([Vector3(1.01, 0.075, a.distance_to(b) * 1.26), at.translated_local(Vector3.DOWN * 0.0375)])
	var chute: StaticBody3D = depot.shell.solid(&"tower", steps, &"metal")
	chute.set_meta(&"tread", 0.0)
	slide = Slide.new()
	slide.name = "Chute"
	slide.course = course
	slide.pulse = depot.pulse
	add_child(slide)
	await depot.breath()
	button = Stop.new()
	button.name = "RedButton"
	button.position = Depot.at(0, 0, 5)
	button.depot = depot
	depot.zone(&"stage").add_child(button)
	button.build()
	await depot.breath()
	freight = Freight.new()
	freight.name = "Freight"
	freight.course = course
	freight.depot = depot
	depot.zone(&"infeed").add_child(freight)
	freight.passed.connect(passed.emit)
	await freight.build()
	_works = Works.new()
	await _works.build(depot, course)
	freight.shoved.connect(_works.shove)


func _surface(at: Transform3D, length: float, gear: float) -> void:
	var t := at.translated(Depot.MIDDLE).translated_local(Vector3.DOWN * 0.072)
	var body := Kit.solid(depot.zone(&"infeed"), Vector3(1.0, 0.144, length + 0.025), t, &"plastic")
	body.set_meta(&"tread", gear)
	body.physics_material_override = PhysicsMaterial.new()
	body.physics_material_override.friction = 1.0
	surface.append(body)


func wake() -> void:
	_speed = INF
	button.wake()
	freight.wake()


func _physics_process(dt: float) -> void:
	var v: float = depot.pulse.speed
	if v != _speed:
		_speed = v
		for body in surface:
			body.constant_linear_velocity = -body.global_basis.z * v * float(body.get_meta(&"tread"))
	_works.tick(v, dt)


func sleep() -> void:
	slide.reset()
	button.sleep()
	freight.sleep()
	for body in surface: body.constant_linear_velocity = Vector3.ZERO
