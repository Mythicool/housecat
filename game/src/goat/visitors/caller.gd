class_name Caller
extends Visitor
## Somebody who rang the bell, as a body: the bones, ways, hands and orders of Robin (Human), but the looks of CallerBody, a voice of his or her own, and moves of CallerMotion.
## Never World.human, no mind: what they do is decided by Visits and its two parts, Plumber and Guest.
##   var c := Caller.new()   c.who = &"alex"   (before it enters the tree)     c.whisper(..)   c.say(line, mood)

const VOICES := {
	&"pat": {"size": 0.86, "base": 98.0, "room": 0.10, "throat": {"vib": 0.0}},
	&"alex": {"size": 1.02, "base": 164.0, "room": 0.10, "throat": {"vib": 0.0}},
}

var who: StringName = &"pat"


func _ready() -> void:
	yaw = rotation.y
	yaw_goal = yaw
	var looks := CallerBody.new()
	looks.name = "Body"
	looks.who = who
	looks.coated = who == &"alex"
	body = looks
	add_child(body)
	var moves := CallerMotion.new()
	moves.name = "Motion"
	moves.human = self
	moves.body = body
	moves.slim = who == &"alex"
	motion = moves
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
	for_eye = Kit.solid(self, Vector3(0.40, 1.25, 0.36), Vector3(0.0, 1.05, 0.0), &"fabric", null, 0)
	(_legs.shape as CapsuleShape3D).radius = 0.15
	(_trunk.shape as CapsuleShape3D).radius = 0.21 if who == &"pat" else 0.17


## On a chair the upright shape of the legs would stand in the lap, and no cat fits between it and the belly. Only the shins are left then.
func seated(on: bool) -> void:
	var c := _legs.shape as CapsuleShape3D
	c.height = 0.46 if on else 0.95
	c.radius = 0.11 if on else 0.15
	_legs.position.y = c.height * 0.5


## Also right while the game is closing and nothing is in the tree any more.
func drop_now(i: int) -> void: if hands.is_inside_tree(): hands.let_fall(i)


func looks() -> CallerBody: return body as CallerBody
func moves() -> CallerMotion: return motion as CallerMotion


func say(line: String, how: StringName = &"calm") -> float:
	line = line.replace("SMOKEY", str(Cfg.v("game/cat_name")).to_upper()).replace("Smokey", str(Cfg.v("game/cat_name")))
	var long := Voice.say(line, how, mouth, 5.0, VOICES[who])
	talks = long + 0.3
	Bus.human_said.emit(line, how, mouth.global_position)
	return long


func whisper(line: String) -> float: return say(line, &"whisper")


## Boots or good shoes. Not socks.
func _step(i: int, at: Vector3, surf: StringName) -> void:
	var soft := surf == &"carpet" or surf == &"fabric"
	Sfx.play(&"foot_sock_carpet" if soft else &"foot_sock_tile" if surf in [&"tile", &"stone", &"ceramic"] else &"foot_sock_wood", at, (-1.0 if who == &"pat" else -4.0) - (0.0 if motion.feet.walks else 5.0), 0.80 if who == &"pat" else 1.18)
	stepped.emit(i, at)
