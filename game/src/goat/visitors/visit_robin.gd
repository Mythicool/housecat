class_name VisitRobin
extends RefCounted
## Robin while somebody is there: opens the door, says goodbye, brings the tea. And manners: before a guest one does not shout at a cat. One smiles, and whispers through the teeth.
## The scenes are played by HumanMind (add_scene in Visits.steps). before_guest() stands between Robin's words and Robin's mouth (HumanMind.company).

const ASIDE := Vector3(2.03, 0.0, 3.62)
const DOOR_AT := Vector3(1.40, 1.35, 4.90)

## On the screen only the words in capitals can be read, the rest is "blah".
const BELL := {
	&"plumber": [["surprised", "The BELL! The PLUMBER!"], ["calm", "FINALLY. The PLUMBER."], ["happy", "The PLUMBER! And ON TIME! Is it CHRISTMAS?"]],
	&"guest": [["surprised", "ALEX is HERE! Is there HAIR on me? There is HAIR on me."], ["worried", "Be GOOD, SMOKEY. PLEASE be GOOD."], ["happy", "COMING, ALEX!"]],
}
const HELLO := {
	&"plumber": [["happy", "HELLO! The SINK. It DRIPS. And it HUMS."], ["happy", "COME IN! The SINK AGAIN. I KNOW."], ["calm", "COME IN. The CAT HELPS. SORRY."]],
	&"guest": [["happy", "ALEX! COME IN! The CAT? SHY. VERY SHY."], ["happy", "COME IN! The CAT is ASLEEP. I THINK."], ["happy", "ALEX! It NEVER jumps on PEOPLE."]],
}
const BYE := {
	&"plumber": [["happy", "THANK YOU! And SORRY about... EVERYTHING."], ["happy", "BYE! What do I OWE you? ONLY that?"]],
	&"guest": [["happy", "COME AGAIN! It NEVER does that. NEVER."], ["worried", "BYE, ALEX! I PAY for the TROUSERS!"]],
}
const TEA := [["surprised", "It chose YOU?"], ["whisper", "DON'T MOVE. It NEVER sits on ME like that."], ["happy", "OH! STAY like that. Your TEA."]]
const TOO_LATE := [["sigh", "And there it GOES. Your TEA, ALEX."], ["laugh", "It HEARD the CUP. It ALWAYS hears the CUP."]]

## Through the teeth.
const HISS: Array[String] = ["SMOKEY. We have a GUEST.", "We TALKED about this, SMOKEY.", "NOT. NOW. SMOKEY.", "In FRONT of PEOPLE, SMOKEY.", "LATER, SMOKEY. We talk LATER.", "I am SMILING, SMOKEY. I am NOT SMILING.",
	"That was the GOOD one. FINE. It is FINE.", "SLOWLY, SMOKEY. We have COMPANY.", "SMOKEY. I BEG you.", "ONE HOUR, SMOKEY. I asked for ONE HOUR."]
## And then aloud, for the guest.
const LOUD: Array[String] = ["HA HA HA! It DOES that!", "HA HA! So LIVELY today!", "HA HA HA! That was OLD anyway!", "HA HA! That is a GAME we PLAY!", "HA HA HA! NEVER happened BEFORE!"]
const CRIME: Array[StringName] = [&"no", &"off", &"shoo", &"broke", &"spilled", &"fell", &"found", &"guilty", &"tree_down", &"tree_shake", &"flood", &"tap", &"tv", &"record", &"piano", &"typing", &"scratch", &"curtain", &"paper", &"opened", &"drank", &"robot", &"claws"]


static func _line(s: MindScene, list: Array) -> float:
	var l: Array = list[randi() % list.size()]
	return s.human.say(_named(str(l[1])), StringName(l[0]))


static func _named(line: String) -> String: return line.replace("SMOKEY", str(Cfg.v("game/cat_name")).to_upper())


# =====================================================================  the door

## The bell. Robin goes, opens, steps aside and is happy, more than usual.
static func let_in(s: MindScene) -> void:
	var v := Visits.now
	if v == null or v.stage != &"bell": return
	s.most = 60.0
	s.look(DOOR_AT)
	_line(s, BELL[v.kind])
	await s.empty_hands()
	if s.over or not await s.use(&"front_door", &"hurry") or s.over or v.stage != &"bell": return
	s.human.reach("r", Vector3(1.78, 1.0, 4.88), &"ahead")
	await s.wait(0.45)
	if s.over or v.stage != &"bell": return
	v.open_door()
	s.mood(&"happy")
	await s.wait(0.25)
	if s.over: return
	s.human.let_go("r")
	await s.go(Transform3D(Basis(Vector3.UP, deg_to_rad(205.0)), ASIDE))
	if s.over or not is_instance_valid(v.he): return
	s.look(v.he.lips)
	s.mood(&"happy")
	await s.wait(_line(s, HELLO[v.kind]) + 0.4)
	if s.over or not v.is_on(): return
	await s.wait(1.2)


static func bye(s: MindScene) -> void:
	var v := Visits.now
	if v == null or v.stage != &"leave" or not is_instance_valid(v.he): return
	s.most = 22.0
	if s.human.global_position.distance_to(Visits.TO_GO) > 5.5:          # from the other room
		s.look(DOOR_AT)
		await s.wait(_line(s, BYE[v.kind]) + 0.2)
		return
	await s.go(Transform3D(Basis(Vector3.UP, deg_to_rad(205.0)), Vector3(2.05, 0.0, 3.05)))
	if s.over or not is_instance_valid(v.he): return
	s.look(v.he.lips)
	s.mood(&"happy")
	await s.wait(_line(s, BYE[v.kind]) + 1.0)


# =====================================================================  the tea

## "Could you bring me my tea? I can't move." Robin comes, takes the mug from the small table and gives it.
static func tea(s: MindScene) -> void:
	var v := Visits.now
	var g := v.job as Guest if v and v.is_on() else null
	if g == null or not is_instance_valid(v.he): return
	s.most = 40.0
	s.look(v.he.lips)
	var side := g.serve_place()
	if not await s.go(side) and s.human.global_position.distance_to(side.origin) > 1.3: return
	if s.over or not is_instance_valid(v.he): return
	s.look(World.cat)
	s.mood(&"oh" if g.on_lap else &"rest")
	await s.wait(_line(s, TEA if g.on_lap else TOO_LATE) * 0.6)
	if s.over or not is_instance_valid(v.he): return
	if is_instance_valid(g.mug) and not g.mug.is_broken and not g.mug.carried:
		await s.order(s.human.pick_up.bind(g.mug, "r"), 9.0)
		if s.over or not is_instance_valid(v.he): return
		if s.human.held("r") == g.mug:
			s.human.reach("r", g.tea_at(), &"side")
			await s.wait(0.9)
			if s.over or not is_instance_valid(v.he): return
	await s.wait(g.served() + 0.2)


# =====================================================================  manners

static var _loud_next := 0

## Between the words and the mouth: [how, line] of Robin becomes what one says when somebody listens.
static func before_guest(situation: StringName, l: Array) -> Array:
	var v := Visits.now
	var h := World.human as Human
	if v == null or h == null or not is_instance_valid(v.he) or not situation in CRIME: return l
	if v.he.global_position.distance_to(h.global_position) > 7.5: return l
	v._smiles += 1
	_smile.call_deferred(h)
	_loud_next += 1
	if _loud_next % 3 == 0: return [&"laugh", LOUD.pick_random()]
	return [&"whisper", _named(HISS.pick_random())]


## The mouth smiles. The eyes do not.
static func _smile(h: Human) -> void:
	if not is_instance_valid(h): return
	h.mood(&"happy")
	h.get_tree().create_timer(0.7, false).timeout.connect(func() -> void: if is_instance_valid(h): h.mood(&"happy"))
