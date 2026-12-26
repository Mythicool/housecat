extends RefCounted
## What one hears of the house above: a voice as deep as a cellar, and noises that come through a floor.
##   Loud.say(marker, "Hm. NOTHING.", &"calm")        words in capitals are clear, all others are "blah". Smokey is the name of the cat. Returns the seconds
##   Loud.dull(&"heavy_step", at, 8.0, 0.6, 500.0)    a sound of the house without its highs. The last number: Hz

const GIANT := {"size": 0.80, "base": 104.0, "room": 0.22}
const LOUDER := -1.5              ## dB, and as much more as the way to the ears takes away


static func say(from: Node3D, line: String, mood: StringName, through := false) -> float:
	var called := str(Cfg.v("game/cat_name")).to_upper()
	var words := line.replace("SMOKEY", called if called != "" else "SMOKEY")
	var how := GIANT.duplicate()
	if through: how["dull"] = 1.0
	var long := Voice.say(words, mood, from, LOUDER + _way(from.global_position) - (5.0 if through else 0.0), how)
	Bus.human_said.emit(MindWords.heard(words), mood, from.global_position)
	return long


static func dull(sound: StringName, at: Vector3, db: float, pitch := 1.0, bright := 700.0) -> void:
	if not Sfx.ready_: return
	var n: StringName = Sfx.find(sound)
	if n != &"": Sfx._start(n, at, db, pitch, bright)


## What is lost on the way from there to the cat, see Space.FALL.
static func _way(at: Vector3) -> float:
	var far := at.distance_to((World.cat as Node3D).global_position) if World.cat else 20.0
	return Space.FALL * log(maxf(far, 3.0)) / 2.302585
