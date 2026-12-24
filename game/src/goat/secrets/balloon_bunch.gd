class_name BalloonBunch
extends Node3D
## Seven balloons on one string with a clip that keeps the end within reach of a cat. Bite the string (key "use"), and up it goes, to the ceiling. The stick drifts, every press of jump, paw or flop bursts one
## balloon, and the cat comes down a step. Whoever lets go with balloons left can bite the string again.

const MANY := 7
const TOP := 1.62                ## height of the cat with all of them
const COLORS: Array[Color] = [Color(0.90, 0.14, 0.16), Color(0.98, 0.74, 0.10), Color(0.16, 0.50, 0.88), Color(0.22, 0.68, 0.32), Color(0.94, 0.42, 0.66), Color(0.96, 0.50, 0.12), Color(0.54, 0.30, 0.78)]
const LONG := 0.62               ## of the string

var left := MANY
var cat: Cat                     ## who hangs on it
var knot := Vector3.ZERO         ## the end of the string
var _balls: Array[Node3D] = []
var _at: Array[Vector3] = []
var _v: Array[Vector3] = []
var _string: MeshInstance3D
var _use: PawUse
var _wait := 0.0
var _time := 0.0


func begin(at: Vector3) -> void:
	name = "Balloons"
	knot = at
	global_position = Vector3.ZERO
	for i in MANY:
		var k := Kit.new()
		var skin := Mats.of("gloss", COLORS[i])
		k.lathe([[0.0, -0.150], [0.010, -0.152], [0.005, -0.138], [0.030, -0.115], [0.072, -0.060], [0.098, 0.0], [0.102, 0.036], [0.092, 0.078], [0.066, 0.112], [0.030, 0.130], [0.0, 0.134]], Kit.HERE, skin, 0.02, 26)
		var n := Node3D.new()
		add_child(n)
		k.build(n, "Balloon")
		_balls.append(n)
		_at.append(at + Vector3(randf_range(-0.1, 0.1), 0.3 + i * 0.03, randf_range(-0.1, 0.1)))
		_v.append(Vector3.ZERO)
	var k := Kit.new()
	k.tube([Vector3.ZERO, Vector3.UP], 0.0014, Kit.HERE, Mats.of("cotton", Color(0.95, 0.94, 0.90)), false, 0, 5)
	_string = k.build(self, "String", Kit.HERE, false)
	_use = PawUse.add(self, at, 0.16, func() -> String: return "Bite the string" if cat == null and left > 0 else "", func(_p: Vector3) -> void: hang(World.cat))
	_use.far = 0.55
	_use.high = 0.6
	reset_physics_interpolation()


func is_held() -> bool: return cat != null


func hang(who: Cat) -> void:
	if cat or left <= 0 or who == null: return
	if not who.float_on({"who": &"balloons", "kind": &"hang", "height": TOP * left / MANY, "rise": 0.85, "speed": 1.5, "on_key": func(_key: StringName) -> bool: return burst(), "on_end": _let_go}): return
	cat = who
	_wait = 0.25
	Toys.trick(&"balloons", "Up, up and away", 45, who.global_position)
	Sfx.play(&"meow_question", who.global_position)


func _let_go() -> void: cat = null


## One less. True, so that the key does nothing else.
func burst() -> bool:
	if _wait > 0.0: return true
	_wait = 0.22
	if left <= 0: return false
	left -= 1
	var n: Node3D = _balls.pop_back()
	_at.pop_back()
	_v.pop_back()
	var at := n.global_position
	n.queue_free()
	Sfx.play(&"balloon_pop" if Sfx.find(&"balloon_pop") != &"" else &"break_ball", at, 8.0, 0.55)
	Sfx.play(&"clap", at, 6.0, 1.4)
	World.noise(at, 0.7, &"bang", self)
	Grains.toss(&"confetti", at, Vector3.ZERO, 7, 1.6, COLORS[left])
	if cat == null: return true
	if left > 0: cat.floating.how.height = TOP * left / MANY
	else:
		cat.float_off()
		end()
	return true


func end() -> void:
	if cat: cat.float_off()
	cat = null
	queue_free()


func _physics_process(dt: float) -> void:
	_wait -= dt
	_time += dt
	if cat and (cat.mode != Cat.Mode.FLOAT or not cat.floating.how.has("who") or cat.floating.how.who != &"balloons"): cat = null
	if cat:
		knot = cat.global_transform * Vector3(0, 0.26, -0.20)
		if Input.is_action_just_pressed(&"paw") and cat.listening(): burst()
	else:                                            # the clip hangs a little above the ground
		var h := World.ray(knot + Vector3.UP * 0.05, knot + Vector3.DOWN * 3.0)
		var low: float = (h.position as Vector3).y + 0.17 if not h.is_empty() else 0.17
		knot.y = move_toward(knot.y, low + 0.02 * sin(_time * 1.3), dt * 0.5)
	_use.global_position = knot
	for i in _balls.size():
		var a := i * 2.4
		var r := 0.0 if i == 0 else 0.13 + 0.035 * i
		var goal := knot + Vector3(cos(a) * r, LONG + (0.12 if i == 0 else 0.0) - r * 0.25, sin(a) * r)
		_v[i] += (goal - _at[i]) * 26.0 * dt
		_v[i] *= exp(-dt * 3.2)
		_at[i] += _v[i] * dt
		_at[i].y = minf(_at[i].y, Plan.CEIL - 0.137)
		for j in i:                                  # they push each other
			var d := _at[i] - _at[j]
			var far := d.length()
			if far < 0.19 and far > 0.001:
				_at[i] += d / far * (0.19 - far) * 0.5
				_at[j] -= d / far * (0.19 - far) * 0.5


func _process(_dt: float) -> void:
	if _balls.is_empty(): return
	var end_ := cat.global_transform * Vector3(0, 0.26, -0.20) if cat else knot
	if cat and World.cat.get_node_or_null(^"Motion"): end_ = (Toys.motion().mouth() as Transform3D).origin
	var middle := Vector3.ZERO
	for p in _at: middle += p / _at.size()
	var tie := middle + Vector3.DOWN * 0.24
	for i in _balls.size():
		var way := (_at[i] - tie).normalized()
		var side := way.cross(Vector3(0.3, 0, 1)).normalized()
		_balls[i].global_transform = Transform3D(Basis(side, way, side.cross(way)).orthonormalized(), _at[i])
	var up := tie - end_
	if up.length() < 0.01: return
	var y := up.normalized()
	var x := y.cross(Vector3(0.2, 0, 1)).normalized()
	_string.global_transform = Transform3D(Basis(x, up, x.cross(y)), end_)
