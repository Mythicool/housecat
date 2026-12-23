class_name PawPlaces
extends Node
## Places that notice every single paw: the keys of a piano, a keyboard, the button of a remote control.
##   PawPlaces.add(node, AABB(...), func(i: int, at: Vector3) -> void: ..., func(i: int) -> void: ...)      the box is in the space of the node. i: 0..3 which paw. The second one is called when the paw leaves.

static var _list: Array[Dictionary] = []

var cat: Cat
var _motion: CatMotion
var _on: Array = [null, null, null, null]
var _at: Array[Vector3] = [Vector3.INF, Vector3.INF, Vector3.INF, Vector3.INF]


static func add(node: Node3D, box: AABB, down: Callable, up := Callable()) -> void:
	_list.append({"node": node, "box": box, "down": down, "up": up})
	# a callback that is still in a static list when the engine closes crashes it, also in a game without a cat
	node.tree_exiting.connect(func() -> void: _list = _list.filter(func(l: Dictionary) -> bool: return l.node != node), CONNECT_ONE_SHOT)


func _init(of: Cat) -> void:
	cat = of
	name = "PawPlaces"


func _ready() -> void:
	_motion = cat.get_node_or_null("Motion") as CatMotion


func _exit_tree() -> void:
	_list.clear()


func _physics_process(_dt: float) -> void:
	if _motion == null or _motion.paws == null: return
	for i in 4:
		var down: bool = _motion.paws.state[i] == CatMotionPaws.DOWN and cat.is_on_floor()
		if down and _on[i] != null and _at[i].distance_squared_to(_motion.paws.at[i]) > 0.0009: down = false      # it slid or was carried off: that is a new step
		if down and _on[i] == null:
			_at[i] = _motion.paws.at[i]
			_on[i] = _find(i, _at[i])
		elif not down and _on[i] != null:
			if _on[i] is Dictionary and (_on[i].up as Callable).is_valid(): (_on[i].up as Callable).call(i)
			_on[i] = null


func _find(i: int, at: Vector3) -> Variant:
	for l in _list:
		if not is_instance_valid(l.node): continue
		var n := l.node as Node3D
		if n.global_position.distance_squared_to(at) > 1.5: continue
		if not (l.box as AABB).has_point(n.global_transform.affine_inverse() * at): continue
		(l.down as Callable).call(i, at)
		return l
	return false
