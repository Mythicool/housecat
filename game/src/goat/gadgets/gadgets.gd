class_name Gadgets
extends Node
## Holds the small things that make big trouble (keeper "gadgets" of the saved life), and what all of them need.
##   Gadgets.keep("bag", node)        it has something to remember: pack() -> Dictionary, unpack(Dictionary), {} = a new life
##   Gadgets.bone("chest")            where a bone of the cat is drawn now, in the world

static var me: Gadgets

var _parts := {}


static func steps() -> Array:
	return [{"at": 705, "name": "Hiding the scissors", "run": func() -> void:
		if World.cat: World.stage.add_child(Gadgets.new())}]


func _init() -> void:
	name = "Gadgets"
	me = self


func _ready() -> void:
	if World.sim: (World.sim as Sim).keepers["gadgets"] = self


func _exit_tree() -> void:
	if me == self: me = null


static func keep(named: String, what: Object) -> void:
	if me: me._parts[named] = what


static func skel() -> Skeleton3D:
	var b: Variant = World.cat.get_meta("body") if World.cat and World.cat.has_meta("body") else null
	return (b as CatBody).skel if b is CatBody else null


static func bone(called: String) -> Transform3D:
	var s := skel()
	if s == null: return World.cat.global_transform.translated_local(Vector3(0, 0.2, 0))
	return (s.global_transform * s.get_bone_global_pose(s.find_bone(called))).orthonormalized()


## Is this a time in which a cat can get into trouble? Not in an arm, not asleep, not in a menu.
static func plays() -> bool: return World.state == &"playing" and World.cat != null and not (World.cat as Cat).locked and (World.cat as Cat).mode != Cat.Mode.CARRIED


static func place(p: Variant) -> Array:
	if not is_instance_valid(p) or (p as Prop).is_broken: return []
	var x := (p as Prop).global_transform
	var q := x.basis.get_rotation_quaternion()
	return [x.origin.x, x.origin.y, x.origin.z, q.x, q.y, q.z, q.w]


static func to_place(a: Array) -> Transform3D:
	if a.size() != 7: return Transform3D.IDENTITY
	return Transform3D(Basis(Quaternion(a[3], a[4], a[5], a[6]).normalized()), Vector3(a[0], a[1], a[2]))


func pack() -> Dictionary:
	var d := {}
	for n: String in _parts: if is_instance_valid(_parts[n]): d[n] = _parts[n].pack()
	return d


func unpack(d: Dictionary) -> void:
	for n: String in _parts: if is_instance_valid(_parts[n]): _parts[n].unpack(d.get(n, {}))
