class_name LivingClock
extends Node3D
## A round wall clock that shows the time of World.clock. The origin is the middle of its back on the wall, it looks towards -z.

const R := 0.155
var _hour: Node3D
var _minute: Node3D


static func make(root: Node3D, at: Transform3D) -> LivingClock:
	var c := LivingClock.new()
	c.name = "WallClock"
	c.transform = at
	root.add_child(c)
	c._build()
	return c


func _build() -> void:
	var k := Kit.new()
	var flat := Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO)          # what lies on the floor hangs on the wall now, its upper side looks towards -z
	k.frame = flat
	var black := Mats.of("black_metal")
	k.lathe([[0.0, 0.0], [R - 0.006, 0.0], [R, 0.006], [R, 0.028], [R - 0.004, 0.034], [R - 0.012, 0.032], [R - 0.015, 0.016], [0.0, 0.016]], Kit.HERE, black, 0.002, 64)
	k.lathe([[R - 0.014, 0.0166], [0.0, 0.0166]], Kit.HERE, Mats.of("paper", Color(0.97, 0.94, 0.87)), 0.0, 64)
	var ink := Mats.plain(Color(0.07, 0.065, 0.06), 0.6)
	for i in 60:
		var big := i % 5 == 0
		var a := TAU * i / 60.0
		var long := 0.022 if big else 0.007
		k.box(Vector3(0.0048 if big else 0.0014, 0.0006, long), Transform3D(Basis(Vector3.UP, -a), Vector3(sin(a), 0, -cos(a)) * (R - 0.022 - long * 0.5) + Vector3(0, 0.0170, 0)), ink, 0.0)
	k.build(self, "Face")
	k = Kit.new()
	k.lathe([[R - 0.013, 0.0290], [0.0, 0.0305]], flat, "glass", 0.0, 48)
	k.build(self, "Glass", Kit.HERE, false)
	_hour = _hand(0.070, 0.0085, 0.0195, ink)
	_minute = _hand(0.112, 0.0060, 0.0225, ink)


func _hand(long: float, wide: float, z: float, mat: Material) -> Node3D:
	var k := Kit.new()
	k.extrude([[-wide * 0.5, -0.020], [wide * 0.5, -0.020], [wide * 0.42, long * 0.86], [0.0, long], [-wide * 0.42, long * 0.86]], 0.0016, Vector3(0, 0, -z), mat, 0.0004)
	k.cylinder(0.0075 if wide > 0.007 else 0.0060, 0.0022, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0, -z + 0.001)), mat, 0.0005)
	return k.build(self, "Hand", Kit.HERE, false)


func _ready() -> void:
	Sfx.loop(&"clock_tick", self, -14.0)


func _process(_dt: float) -> void:
	if World.clock == null: return
	var h := World.clock.hour
	# seen from the front (from -z) the clock turns to the right, which is a positive turn around +z
	_hour.rotation.z = TAU * fmod(h, 12.0) / 12.0
	_minute.rotation.z = TAU * fmod(h, 1.0)
