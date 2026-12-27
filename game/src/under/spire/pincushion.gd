extends "res://src/under/spire/give.gd"
## The answer to the riddle of the crown: a tomato of red velvet that somebody's grandmother has stuffed with horsehair, on the last step, beside the candlestick. It is a trampoline like the bed of the house, only better:
## whoever keeps the jump key held goes a little higher each time, and at the fourth time it throws the cat past the cushion on the candlestick. Then a push of the stick is enough.
## In the air above it the bones are as light as on the way of the metronome, so there is time to steer. Without the stick the cat always comes down in its middle again.

const BONES := 0.60
const THROWS := 4                ## so many times in a row ..
const MORE := 2.9                ## .. until it gives so many metres per second on top of what a cushion of the house gives. That is 4 m: well above the crown, so nobody pushes the stick at a height that is only nearly enough
const NEAR := 2.6                ## metres beside it in which a flight still belongs to it

var _bones := -1.0               ## what was before, while they are light


func _ready() -> void:
	super()
	Bus.cat_launched.connect(_thrown)


## A cushion has thrown the cat. Was it this one?
func _thrown(by: StringName, v: Vector3) -> void:
	var cat := World.cat as Cat
	var off := cat.global_position - _rest.origin
	if by != &"cushion" or not _is_above(off): return
	if cat.stunt.row >= THROWS: cat.leap.push(Vector3.UP * MORE)
	if cat.wish.length() < 0.2: cat.leap.push(Vector3(-off.x - v.x * 0.5, 0.0, -off.z - v.z * 0.5))


func _is_above(off: Vector3) -> bool: return is_visible_in_tree() and off.y > 0.3 and Vector2(off.x, off.z).length() < NEAR


func _physics_process(dt: float) -> void:
	super(dt)
	var cat := World.cat as Cat
	var flies := cat.mode == Cat.Mode.FALL and cat.leap.kind == &"bounce" and _is_above(cat.global_position - _rest.origin)
	if flies == (_bones >= 0.0): return
	if flies:
		_bones = cat.light_bones
		cat.light_bones = maxf(_bones, BONES)
	else: _heavy(cat)


func _heavy(cat: Cat) -> void:
	if _bones >= 0.0 and is_equal_approx(cat.light_bones, BONES): cat.light_bones = _bones
	_bones = -1.0


func still() -> void:
	super()
	if World.cat: _heavy(World.cat as Cat)
