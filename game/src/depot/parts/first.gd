extends Node3D
## Once per life the first box gets a red stamp. Jumping out before pickup
## declines the ride. Later visits leave the choice entirely to the player.
const ORDER := 95
var _depot: Node3D
var _tube: Node
var _offer := false
var _wait := -1.0


func build(depot: Node3D) -> void:
	_depot = depot
	_tube = depot.part(&"tube")
	var scanner: Node = depot.part(&"scanner")
	if _tube and scanner: scanner.scanned.connect(_scanned)


func wake() -> void:
	_offer = not _depot.kept(&"first").get("offered", false)
	_wait = -1.0


func sleep() -> void:
	_offer = false
	_wait = -1.0


func _in_box() -> bool:
	var cat := World.cat as Cat
	return _depot.way_in._rolls and cat.mode == Cat.Mode.RIDE and cat.stunt.on == _depot.way_in.hall_box


func _scanned(what: StringName, _words: String) -> void:
	if not _offer or what == &"box" or not _in_box(): return
	_offer = false
	_depot.kept(&"first")["offered"] = true
	if _depot.tags.put(World.cat, &"express"):
		_depot.voice("One EXPRESS")
		_wait = 0.82


func _physics_process(dt: float) -> void:
	if _wait < 0.0 or _depot.pulse.is_stopped(): return
	if not _in_box() or not _depot.tags.has(World.cat, &"express"):
		_wait = -1.0
		return
	_wait -= dt
	if _wait > 0.0: return
	# Keep the offer while a real parcel is travelling. The tube knows
	# which of its loads can yield to an EXPRESS passenger.
	if _tube.swallow(World.cat):
		_wait = -1.0
		_depot.way_in.hall_box.let_go()
	else:
		_wait = 0.1
