class_name ClockFace
extends Node3D
## The face of a loose alarm clock, over the printed one: its hands show the same hour as the clock on the wall (LivingClock.shown).

var prop: Prop
var _hour: Node3D
var _minute: Node3D


static func on(p: Prop) -> ClockFace:
	var f := ClockFace.new()
	f.prop = p
	f.scale = p.look.fit
	p.add_child(f)
	return f


func _init() -> void: name = "Face"


func _ready() -> void:
	var flat := Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0.062, -0.0274))
	var ink := Mats.plain(Color(0.05, 0.05, 0.05))
	var k := Kit.new()
	k.cylinder(0.0368, 0.0005, flat, Mats.of("paper", Color(0.96, 0.94, 0.86)), 0.0)
	for i in 12:
		var a := TAU * i / 12.0
		k.box(Vector3(0.0022 if i % 3 == 0 else 0.0012, 0.0055, 0.0004), Transform3D(Basis(Vector3.BACK, a), Vector3(-sin(a) * 0.0315, 0.062 + cos(a) * 0.0315, -0.0282)), ink, 0.0)
	k.build(self, "Dial", Kit.HERE, false)
	_hour = _hand(0.018, 0.0034, -0.0285)
	_minute = _hand(0.028, 0.0022, -0.0290)
	for g: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false): g.visibility_range_end = 7.0


func _hand(long: float, wide: float, z: float) -> Node3D:
	var k := Kit.new()
	k.box(Vector3(wide, long, 0.0005), Vector3(0, long * 0.42, 0), Mats.plain(Color(0.05, 0.05, 0.05)), 0.0)
	var n := k.build(self, "Hand", Kit.HERE, false)
	n.position = Vector3(0, 0.062, z)
	return n


func _process(_dt: float) -> void:
	if not prop.is_visible_in_tree(): return
	var h := LivingClock.shown()
	_hour.rotation.z = TAU * fmod(h, 12.0) / 12.0
	_minute.rotation.z = TAU * fmod(h, 1.0)
