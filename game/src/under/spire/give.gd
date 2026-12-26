extends AnimatableBody3D
## A thing that gives way under the paws and swings back: it sinks, and it tips to the side where the cat stands. Made for few of them, asleep it costs one comparison.
## at rest it stands where it was put. hinge: the point, in its own space, around which it tips.

var hinge := Vector3.ZERO
var soft := 0.03                 ## metres that a sitting cat presses it down
var tips := 5.0                  ## degrees that it tips when the cat stands one metre beside the hinge
var most := 9.0                  ## degrees, never more
var stiff := 11.0                ## swings: radians in a second
var damp := 2.2
var voice: StringName = &"lamp_creak"
var pitch := 1.0

var _rest := Transform3D.IDENTITY
var _low := 0.0
var _low_v := 0.0
var _lean := Vector2.ZERO
var _lean_v := Vector2.ZERO
var _awake := false
var _had_cat := false
var _hush := 0.0


func _init() -> void:
	sync_to_physics = false
	collision_layer = World.L_FURNITURE
	collision_mask = 0


func _ready() -> void:
	_rest = transform
	(World.cat as Cat).landed.connect(_landed)


func _landed(speed: float, _height: float) -> void:
	if (World.cat as Cat).floor_body != self or not is_visible_in_tree(): return
	push((World.cat as Cat).global_position, Vector3.DOWN * speed * 0.25)
	if speed > 2.0: _speak(clampf(speed * 2.0 - 12.0, -10.0, 2.0))


## Somebody hits it, blows at it or lands on it. v: metres per second.
func push(at: Vector3, v: Vector3) -> void:
	var p := _rest.affine_inverse() * at - hinge
	var w := _rest.basis.inverse() * v
	_low_v += w.y * 0.35
	_lean_v += Vector2(p.x, p.z).limit_length(2.0) * w.y * -0.55 + Vector2(w.x, w.z) * 0.35
	_awake = true


func shove(at: Vector3, impulse: Vector3) -> void: push(at, impulse * 0.6)


func still() -> void:
	_low = 0.0
	_low_v = 0.0
	_lean = Vector2.ZERO
	_lean_v = Vector2.ZERO
	_awake = false
	transform = _rest


func _physics_process(dt: float) -> void:
	var cat := World.cat as Cat
	var has_cat := cat.floor_body == self and cat.is_on_floor()
	if not has_cat and not _awake: return
	_awake = true
	_hush -= dt
	if has_cat != _had_cat and has_cat: _speak(-8.0)
	_had_cat = has_cat
	var want := Vector2.ZERO
	var deep := 0.0
	if has_cat:
		var p := _rest.affine_inverse() * cat.global_position - hinge
		deep = -soft * cat.heaviness()
		want = (Vector2(p.x, p.z) * deg_to_rad(tips) * cat.heaviness()).limit_length(deg_to_rad(most))
	_low_v += ((deep - _low) * stiff * stiff - _low_v * damp * 2.0) * dt
	_low += _low_v * dt
	_lean_v += ((want - _lean) * stiff * stiff - _lean_v * damp * 2.0) * dt
	_lean = (_lean + _lean_v * dt).limit_length(deg_to_rad(most) * 1.6)
	if not has_cat and _lean_v.length() + _lean.length() + absf(_low_v) + absf(_low) * 10.0 < 0.004:
		still()
		return
	# what is at +x goes down when it leans to +x
	var turn := Basis(Vector3.BACK, -_lean.x) * Basis(Vector3.RIGHT, _lean.y)
	transform = _rest * Transform3D(turn, hinge - turn * hinge + Vector3(0, _low, 0))


func _speak(db: float) -> void:
	if _hush > 0.0: return
	_hush = 0.5
	Sfx.play(voice, global_position, db, pitch * randf_range(0.94, 1.06))
