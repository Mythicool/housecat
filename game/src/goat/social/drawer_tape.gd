class_name DrawerTape
extends Node3D
## A child lock: strips of tape over the upper edge of a drawer or a door that the cat has opened yesterday. Teeth get it off. Child of the Leaf, the strips lie beside it so that they do not move with it.

const BITES := 3
const EACH := 0.55

var leaf: Leaf
var bites := 0
var _was_locked := false
var _strips: Array[MeshInstance3D] = []
var _bite: Untape


class Untape extends Interact:
	var tape: DrawerTape
	var _n := 0

	func _init(of: DrawerTape) -> void:
		super()
		tape = of
		verb = &"sniff"
		prompt = "Bite the tape"
		rank = 1.6

	func can(cat: Cat) -> bool:
		if tape.bites >= BITES: return false
		var s: Variant = Interact.around(cat, global_position)
		if s != null and absf((s as Transform3D).origin.y - cat.global_position.y) > 0.12: s = null
		if s == null:                            # it hangs above the floor: the cat stands before it
			var out := tape.out()
			var at := global_position + out * 0.24
			var h := cat.ray(Vector3(at.x, global_position.y + 0.02, at.z), Vector3(at.x, global_position.y - 0.40, at.z))
			if h.is_empty() or absf((h.position as Vector3).y - cat.global_position.y) > 0.12 or not cat.finder._room_at((h.position as Vector3) + Vector3.UP * 0.005): return false
			s = Transform3D(Basis(Vector3.UP, atan2(out.x, out.z)), h.position)
		spot = s
		mouth = global_position
		return true

	func begin(cat: Cat) -> void:
		super(cat)
		_n = 0

	func tick(_cat: Cat, dt: float) -> bool:
		time += dt
		pose = &"eat" if fmod(time, EACH) > 0.25 and position.y < 0.0 else &""
		if time > EACH * (_n + 1):
			_n += 1
			tape.bite()
		return tape.bites < BITES


func _init() -> void: name = "Tape"


## Out of the piece of furniture.
func out() -> Vector3: return ((leaf.get_parent() as Node3D).global_basis * _dir).normalized() if is_instance_valid(leaf) else Vector3.BACK


var _dir := Vector3.BACK

func _ready() -> void:
	leaf = get_parent() as Leaf
	_was_locked = leaf.locked
	leaf.locked = true
	var front := leaf._shapes[0] if not leaf._shapes.is_empty() else null
	var size := (front.shape as BoxShape3D).size if front and front.shape is BoxShape3D else Vector3(0.4, 0.15, 0.02)
	var mid := front.position if front else leaf.handle
	var side := signf(leaf.handle.z - mid.z) if absf(leaf.handle.z - mid.z) > 0.004 else 1.0
	_dir = Vector3(0, 0, side)
	var face := mid.z + side * (size.z * 0.5 + 0.0012)
	var top := mid.y + size.y * 0.5
	var m := Mats.of("paper", Color(0.93, 0.86, 0.62))
	for i in 3:
		var k := Kit.new()
		var x: float = mid.x + size.x * [-0.30, 0.04, 0.32][i]
		var turn := [0.12, -0.55, 0.40][i] as float
		k.box(Vector3(0.028, 0.125, 0.0008), Transform3D(Basis(Vector3.BACK, turn), Vector3(x, top - 0.047, face + side * 0.0006 * i)), m, 0.0)
		k.box(Vector3(0.026, 0.004, 0.0012), Transform3D(Basis(Vector3.BACK, turn), Vector3(x, top - 0.047, face) + Vector3(sin(turn) * 0.062, -cos(turn) * 0.062, side * 0.001)), m, 0.0)          # the torn end curls a little
		_strips.append(k.build(self, "Strip%d" % i))
	_bite = Untape.new(self)
	_bite.put_on(leaf, Vector3(mid.x, top - 0.05, face), 0.16)
	leaf.moved.connect(_on_moved)


func _on_moved(amount: float) -> void: if amount > 0.08: rip(false)          # a person has opened it


func bite() -> void:
	bites += 1
	var at := _bite.global_position
	Sfx.play(&"label_peel", at, 0.0, 1.0 + 0.1 * bites)
	World.noise(at, 0.12, &"tape", leaf)
	var s: MeshInstance3D = _strips.pop_back() if not _strips.is_empty() else null
	if s: _fly(s)
	if bites >= BITES:
		Bus.trick.emit(&"childproof", "Childproof, not catproof", 30, at)
		rip(true)


## A strip sails down.
func _fly(s: MeshInstance3D) -> void:
	s.reparent(World.stage)
	var from := s.global_transform
	var o := out()
	var y := from.origin.y + s.mesh.get_aabb().get_center().y
	var t := s.create_tween()
	t.tween_method(func(f: float) -> void:
		if not is_instance_valid(s): return
		var c := s.mesh.get_aabb().get_center()
		var b := from.basis * Basis(Vector3.RIGHT, f * 1.5) * Basis(Vector3.BACK, sin(f * 9.0) * 0.5)
		s.global_transform = Transform3D(b, from * c + o * (0.18 * f + 0.05 * sin(f * 8.0)) + Vector3.DOWN * maxf(y - 0.004, 0.0) * f * f - b * c), 0.0, 1.0, 0.9)
	t.tween_interval(20.0)
	t.tween_callback(s.queue_free)


func rip(by_cat: bool) -> void:
	if is_queued_for_deletion() or leaf == null: return
	leaf.locked = _was_locked
	if by_cat:
		while not _strips.is_empty(): _fly(_strips.pop_back())
		leaf.pry(0.5)
	if is_instance_valid(_bite): _bite.queue_free()
	name = "OldTape"
	queue_free()
