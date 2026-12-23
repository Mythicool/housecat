class_name PawUse
extends Interact
## One stroke of the paw with the key "use", for things that are fixed: the glass of the television, a record. The cat turns to the thing where it stands.

var act: Callable                ## called with the place in the world when the paw hits
var ask := Callable()            ## func() -> String: the words for the screen, empty = not now
var far := 0.42
var low := -0.10                 ## height of the thing above the floor of the cat, from .. to
var high := 0.45
var _done := false


static func add(node: Node3D, at: Vector3, radius: float, words: Callable, what: Callable) -> PawUse:
	var u := PawUse.new()
	u.verb = &"swat"
	u.rank = 1.3
	u.ask = words
	u.act = what
	u.put_on(node, at, radius)
	return u


func can(cat: Cat) -> bool:
	prompt = ask.call()
	if prompt == "" or cat.mode != Cat.Mode.GROUND: return false
	var to := global_position - cat.global_position
	if to.y < low or to.y > high or Vector2(to.x, to.z).length() > far: return false
	spot = Transform3D(Basis(Vector3.UP, atan2(-to.x, -to.z)), cat.global_position)
	return true


func begin(cat: Cat) -> void:
	super(cat)
	_done = false


func tick(_cat: Cat, dt: float) -> bool:
	time += dt
	if time > 0.28 and not _done:
		_done = true
		act.call(global_position)
	return time < 0.55
