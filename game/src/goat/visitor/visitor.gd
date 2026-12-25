class_name Visitor
extends Human
## The man in the chimney as a body: the same bones, ways, hands and orders as Robin (Human), but other looks (VisitorBody), a voice of his own, and moves that only he has (VisitorMotion).
## He has no mind and is never World.human. What he does is decided by VisitorNight.
##   put_in_chimney(fire)   he hangs in it, only the boots look out.   motion.kick(), jerk()        shoot_out(at)   sits before it, the cap over his eyes
##   whisper("Ho. No. Shh.")   fright()   he pulls his head in and looks to the bedroom              hush_sign()    finger to the lips
## He never slips, nobody climbs on his shoulders, and he stands in nobody's way: walls off (ghost) when Robin comes near.

const VOICE := {"size": 0.80, "base": 84.0, "room": 0.10, "throat": {"vib": 0.0}}

var lips: Node3D                 ## where the finger goes
var for_eye: StaticBody3D        ## only the camera bumps into it
var talks := 0.0                 ## seconds that he still speaks


class NoFall extends HumanFall:
	func _on_spill(_kind: StringName, _pos: Vector3, _liters: float, _by_cat: bool) -> void: pass
	func _on_hit(_b: Node) -> void: pass
	func slip(_cause: StringName, _push := Vector3.ZERO) -> bool: return false
	func tick(_dt: float) -> void: pass
	func watch() -> void: pass
	func on_foot(_at: Vector3) -> void: pass
	func can() -> bool: return false


class NoRodeo extends HumanRodeo:
	func tick(_dt: float) -> void: pass


func _init() -> void:
	super()
	name = "Visitor"


func _ready() -> void:
	yaw = rotation.y
	yaw_goal = yaw
	body = VisitorBody.new()
	body.name = "Body"
	add_child(body)
	motion = VisitorMotion.new()
	motion.name = "Motion"
	motion.human = self
	motion.body = body
	add_child(motion)
	motion.feet.landed.connect(_step)
	hands = HumanHands.new(self)
	fall = NoFall.new(self)
	rodeo = NoRodeo.new(self)
	add_child(hands)
	lips = Node3D.new()
	lips.name = "Lips"
	add_child(lips)
	shuts_doors = false
	clumsy = 0.0
	for_eye = Kit.solid(self, Vector3(0.46, 1.25, 0.42), Vector3(0.0, 1.05, 0.0), &"fabric", null, 0)
	(_legs.shape as CapsuleShape3D).radius = 0.16
	(_trunk.shape as CapsuleShape3D).radius = 0.25


func my() -> VisitorMotion: return motion as VisitorMotion
func look_of() -> VisitorBody: return body as VisitorBody


func say(line: String, how: StringName = &"whisper") -> float:
	line = line.replace("SMOKEY", str(Cfg.v("game/cat_name")).to_upper())
	var long := Voice.say(line, how, mouth, 5.0, VOICE)
	talks = long + 0.3
	Bus.human_said.emit(line, how, mouth.global_position)
	return long


func hush_up() -> void:
	talks = 0.0
	Voice.hush(mouth)


func _process(dt: float) -> void:
	var head := motion._x * Transform3D(Basis(motion.rig.head), motion.rig.head_at)
	var cat := World.cat as Cat
	if cat and Engine.get_process_frames() % 6 == 0:          # the eye of the player stays out of his coat, but never closes around a cat that is close to him
		for_eye.collision_layer = World.L_CAMERA if motion.posture == &"stand" and my().stunt != &"crawl" and cat.mode != Cat.Mode.RIDE and Vector2(cat.global_position.x - global_position.x, cat.global_position.z - global_position.z).length() > 0.48 else 0
	mouth.global_position = head * Vector3(0.0, -0.030, -0.12)
	lips.global_position = head * Vector3(0.004, -0.030, -0.135)
	if talks > 0.0:
		talks -= dt
		motion.face.talk = Voice.mouth(mouth) if talks > 0.0 else 0.0


## Heavy boots on tiptoe: leather creaks, and every fourth step a board does it too.
func _step(i: int, at: Vector3, surf: StringName) -> void:
	var soft: bool = style == &"tiptoe" or not motion.feet.walks
	Sfx.play(&"foot_sock_carpet" if surf in [&"carpet", &"fabric"] else &"foot_sock_wood", at, -5.0 if soft else 2.0, 0.72)
	if randf() < 0.30: Sfx.play(&"leather_creak", at, -12.0 if soft else -7.0, randf_range(0.9, 1.1))
	stepped.emit(i, at)


signal stepped(foot: int, at: Vector3)


## Nobody runs into him while he hides or crawls through bricks.
func solid_on(on: bool) -> void:
	_quiet = 0
	_shapes(on)


func finger_to_lips(on: bool, side := "r") -> void:
	if on: reach(side, lips, &"side", true)
	else: let_go(side)


func put_in_chimney(at: Transform3D) -> void:
	teleport(at.origin, _yaw_of(at))
	_quiet = 9000000                             # his solid shape stays off in there
	my().hang()


func climb_out(at: Vector3, to_yaw: float) -> void:
	yaw = to_yaw
	yaw_goal = to_yaw
	global_transform = Transform3D(Basis(Vector3.UP, to_yaw), at)
	reset_physics_interpolation()
