class_name VaseScarf
extends Node3D
## A vase that wears a scarf: it falls softly once. Then the scarf is off and lies beside it. Child of the Prop.

const RED := Color(0.66, 0.20, 0.18)
const CREAM := Color(0.88, 0.82, 0.70)

var prop: Prop
var _breaks := 0.0
var _surf: StringName


func _init() -> void: name = "Scarf"


func _ready() -> void:
	prop = get_parent() as Prop
	_breaks = prop.breaks_at
	_surf = prop.surf
	prop.breaks_at = 0.0
	prop.surf = &"fabric"
	var b := prop.look.box
	var r := minf(b.size.x, b.size.z) * 0.5
	var c := b.get_center()
	var k := Kit.new()
	var red := Mats.of("knit", RED)
	var cream := Mats.of("knit", CREAM)
	for i in 4:                                  # round and round, a little crooked
		var y := b.position.y + b.size.y * (0.20 + 0.17 * i)
		var pts := []
		for a in 17: pts.append(Vector3(c.x + cos(a * TAU / 16.0) * (r + 0.004), y + 0.006 * sin(a * TAU / 16.0 + i * 1.7), c.z + sin(a * TAU / 16.0) * (r + 0.004)))
		k.tube(pts, b.size.y * 0.095, Kit.HERE, cream if i % 2 else red)
	var top := b.position.y + b.size.y * 0.62
	for s: float in [-1.0, 1.0]:                 # the two ends hang down, with fringes
		k.slab(Vector3(0.038, b.size.y * 0.44, 0.009), 0.004, Transform3D(Basis(Vector3.BACK, s * 0.22), Vector3(c.x + s * 0.024, top - b.size.y * 0.22, c.z - r - 0.020)), red if s < 0.0 else cream)
		for f in 5: k.rod(Vector3(c.x + s * 0.034 + (f - 2) * 0.007, top - b.size.y * 0.42, c.z - r - 0.020), Vector3(c.x + s * 0.036 + (f - 2) * 0.008, top - b.size.y * 0.42 - 0.020, c.z - r - 0.022), 0.0016, cream)
	k.sphere(Vector3(0.022, 0.016, 0.014), Vector3(c.x, top, c.z - r - 0.018), red)
	k.build(self, "Looks")
	Bus.prop_fell.connect(_on_fell)


func _on_fell(what: Node, _speed: float, by_cat: bool) -> void:
	if what != prop: return
	if by_cat: Bus.trick.emit(&"scarf", "Dressed for it", 25, prop.global_position)
	Sfx.play(&"flop", prop.global_position, -2.0)
	get_tree().create_timer(0.5).timeout.connect(func() -> void: if is_instance_valid(self): take_off(true))


func take_off(falls: bool) -> void:
	if prop == null or is_queued_for_deletion(): return
	if is_instance_valid(prop):
		prop.breaks_at = _breaks
		prop.surf = _surf
		if falls:
			var s := Props.make(&"scarf", Transform3D(Basis(Vector3.UP, 0.8), prop.global_position + Vector3(0.10, 0.06, 0.05)), {"color": RED}, false)
			s.touch(&"cat")
	name = "OldScarf"
	queue_free()
