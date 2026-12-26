class_name ClockFace
extends Node3D
## The face of a loose alarm clock, over the printed one: its hands show the same hour as the clock on the wall (LivingClock.shown).

var prop: Prop
var _hour: Node3D
var _minute: Node3D
var _second: Node3D
var _shown := -1.0


static func on(p: Prop) -> ClockFace:
	var f := ClockFace.new()
	f.prop = p
	f.scale = p.look.fit
	p.add_child(f)
	return f


func _init() -> void: name = "Face"


func _ready() -> void:
	# The bedside case is shallower. Compensate on the mount so the
	# dial and the hands remain round throughout each revolution.
	var mount := Node3D.new()
	mount.name = "Movement"
	mount.transform = PropShapesLiving.clock_frame(prop.look.fit.y < 0.95, true)
	add_child(mount)
	for i in 4:
		var k := Kit.new()
		PropShapesLiving.clock_part(k, i)
		var piece := k.build(mount, ["Dial", "Hour", "Minute", "Second"][i], Kit.HERE, false)
		match i:
			1: _hour = piece
			2: _minute = piece
			3: _second = piece
	for g: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false): g.visibility_range_end = 7.0


func _process(_dt: float) -> void:
	# A time jump can happen while the room is hidden. Keep the hands
	# ready for the first frame back, even during a paused inspection.
	var h := LivingClock.shown()
	if h == _shown: return
	_shown = h
	_hour.rotation.z = TAU * fmod(h, 12.0) / 12.0
	_minute.rotation.z = TAU * fmod(h, 1.0)
	_second.rotation.z = TAU * fmod(h * 60.0, 1.0)
