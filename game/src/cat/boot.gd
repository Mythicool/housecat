extends RefCounted
## Makes the cat, its body and the camera. The real body and its motion are used when both files exist, else (or with --standin) a plain cat of capsules.

const BODY := "res://src/cat/cat_body.gd"
const MOTION := "res://src/cat/cat_motion.gd"


static func steps() -> Array:
	return [{"at": 500, "name": "A cat wakes up", "run": make}]


static func make() -> void:
	var cat := Cat.new()
	cat.position = _start()
	World.stage.add_child(cat)
	World.cat = cat
	if World.arg("standin") == "" and ResourceLoader.exists(BODY) and ResourceLoader.exists(MOTION): await _real_body(cat)
	else: _standin(cat)
	var cam := CatCamera.new(cat)
	cat.camera = cam
	World.stage.add_child(cam)
	World.cam = cam
	cam.make_current()
	World.stage.add_child(PawMark.new(cat))
	World.booted.connect(func() -> void:
		if World.ui == null: World.set_state(&"playing"), CONNECT_ONE_SHOT)      # no title screen yet: play at once


static func _standin(cat: Cat) -> void:
	var body := CatStandin.new(cat)
	cat.add_child(body)
	cat.set_meta("body", body)


## The body only has looks. The motion gets both and moves the bones.
static func _real_body(cat: Cat) -> void:
	var body: Node3D = load(BODY).new()
	body.name = "Body"
	cat.add_child(body)
	cat.set_meta("body", body)
	if not body.is_node_ready(): await body.ready
	var motion: Node = load(MOTION).new()
	motion.name = "Motion"
	motion.set("cat", cat)
	motion.set("body", body)
	MoverLamps.add(body, World.SEE_CAT, 0.15)
	cat.add_child(motion)


## In the middle of the living room, or where --at=x,y,z says.
static func _start() -> Vector3:
	var at := World.arg("at").split_floats(",")
	return Vector3(at[0], at[1], at[2]) if at.size() == 3 else Vector3(-2.2, 0.05, 1.6)
