class_name Toys
extends RefCounted
## Small things that all toys need.


## Plays a new sound, or an old one as long as nobody has made the new one.
static func sound(name: StringName, old: StringName, at: Vector3, db := 0.0, pitch := 1.0) -> void:
	var n := name if Sfx.find(name) != &"" else old
	if n != &"": Sfx.play(n, at, db, pitch)


## The same for a sound that goes on. on: the node it hangs on. Returns the handle for Sfx.tune and Sfx.stop, -1 = nothing.
static func hum(name: StringName, old: StringName, on: Node3D, db := 0.0, pitch := 1.0) -> int:
	var n := name if Sfx.find(name) != &"" else old
	return Sfx.loop(n, on, db, pitch) if n != &"" else -1


static func trick(id: StringName, words: String, points: int, at: Vector3) -> void:
	Bus.trick.emit(id, words, points, at)


## Can the player see this place now? Things are put back only when nobody looks.
static func is_seen(p: Vector3, wide := 0.4) -> bool:
	var cam := World.cam
	if cam == null: return false
	for off: Vector3 in [Vector3.ZERO, Vector3.UP * wide, cam.global_basis.x * wide, -cam.global_basis.x * wide]:
		if cam.is_position_in_frustum(p + off) and World.ray(cam.global_position, p + off, World.L_WORLD).is_empty(): return true
	return false


## Calls back with (body, speed over the floor) when the paws come down, before the cat has taken its first step on it.
static func on_landing(what: Callable) -> void:
	Bus.cat_did.connect(func(verb: StringName, on: Node) -> void:
		if verb != &"land" or on == null: return
		var l := (World.cat as Cat).leap
		var v := l.arc.velocity(l.arc.time) if l.spot and l.arc else l._v
		what.call(on, Vector3(v.x, 0.0, v.z)))


static func motion() -> CatMotion:
	return World.cat.get_node_or_null("Motion") as CatMotion if World.cat else null
