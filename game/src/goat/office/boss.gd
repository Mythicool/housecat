class_name CatBoss
extends Node
## Three calls with a cat in the picture, and the six people have made up their minds: the cat is the head of the department. A small tie, and a mug with BOSS on it that Robin does not touch.
##   CatBoss.is_boss()     CatBoss.after(present) from the call     CatBoss.me.mug, tie

const CALLS := 3
const PLACE := Vector3(5.63, 0.760, -4.60)       ## of the mug, beside the lamp
const TIE := Color(0.72, 0.07, 0.10)
const LINES := [[0, "WHO is for the CAT?"], [0, "SMOKEY is the new BOSS."]]
const DOTS := {"B": "111101000111110100011000111110", "O": "011101000110001100011000101110", "S": "011111000001110000011000101110"}

static var me: CatBoss

var boss := false
var tie: BoneAttachment3D
var mug: Prop
var _want_mug := false
var _look := 0.0


static func steps() -> Array:
	return [{"at": 747, "name": "Counting the votes", "run": func() -> void:
		if VideoCall.now: Office.me.add_child(CatBoss.new())}]


func _init() -> void:
	name = "CatBoss"
	me = self


func _ready() -> void:
	Office.keep("boss", self)
	set_physics_process(false)


func _exit_tree() -> void:
	if me == self: me = null


static func is_boss() -> bool: return me != null and me.boss


static func after(present: int) -> void:
	if me and not me.boss and present >= CALLS: me._vote()


func _vote() -> void:
	var c := VideoCall.now
	boss = true                                  # whatever happens now, they have decided
	c._lines.clear()
	c._pause = 0.0
	c.all(VideoCall.WAITS, 3.2)
	c._say(0.4, LINES[0][0], LINES[0][1], &"calm")
	c._after(2.6, func() -> void:
		Sfx.play(&"call_fanfare", c.heads[0].global_position)
		c.clap(4.5)
		_dress()
		c._names()
		c._say(1.6, LINES[1][0], LINES[1][1], &"happy")
		c.for_robin.append(&"promoted")
		Toys.trick(&"promoted", "Promotion", 120, World.cat.global_position + Vector3.UP * 0.3))
	if not c.ended.is_connected(_later): c.ended.connect(_later)


## The call may have ended between the question and the answer.
func _later(_why: StringName) -> void:
	if not boss: return
	_dress()
	VideoCall.now._names()
	_want_mug = true
	set_physics_process(true)


func _physics_process(dt: float) -> void:
	_look -= dt
	if _look > 0.0: return
	_look = 0.7
	if not _want_mug or is_instance_valid(mug) and not mug.is_broken:
		_want_mug = false
		set_physics_process(false)
	elif World.state != &"playing" or not Toys.is_seen(PLACE, 0.1): _put_mug()


# =====================================================================  what a boss has

func _dress() -> void:
	if is_instance_valid(tie) or not boss: return
	var skel := Office.skel()
	if skel == null: return
	tie = BoneAttachment3D.new()
	skel.add_child(tie)
	tie.bone_name = "neck1"
	var k := Kit.new()
	var red := KitchenParts.m(k, &"cotton", TIE)
	k.extrude([Vector2(-0.0055, 0.006), Vector2(0.0055, 0.006), Vector2(0.0040, -0.006), Vector2(-0.0040, -0.006)], 0.006, Transform3D.IDENTITY, red, 0.001)
	k.extrude([Vector2(-0.0036, -0.006), Vector2(0.0036, -0.006), Vector2(0.0105, -0.050), Vector2(0.0, -0.062), Vector2(-0.0105, -0.050)], 0.0024, Transform3D.IDENTITY, red, 0.0006)
	var gold := KitchenParts.m(k, &"cotton", Color(0.93, 0.76, 0.30))          # the colour is kept in k until the next one
	for i in 3: k.box(Vector3(0.0095 + i * 0.0030, 0.0028, 0.0030), Kit.put(0, -0.018 - i * 0.012, 0.0002, 0, 0, 24), gold, 0.0004)
	k.build(tie, "Tie", HANGS)
const HANGS := Transform3D(Basis(Vector3(1.35, 0, 0), Vector3(0, 1.35, 0), Vector3(0, 0, 1.35)), Vector3(0, -0.030, -0.078))


func _undress() -> void:
	if is_instance_valid(tie): tie.queue_free()
	tie = null


func _put_mug() -> void:
	if not boss or is_instance_valid(mug) and not mug.is_queued_for_deletion(): return
	mug = Props.make(&"mug", Transform3D(Basis(Vector3.UP, -0.35), PLACE), {"color": Color(0.95, 0.94, 0.90), "title": "BOSS", "worth": 5})
	mug.is_toy = true                            # Robin leaves it where the boss has left it
	mug.set_meta("boss", true)
	var k := Kit.new()
	var ink := KitchenParts.m(k, &"plastic", Color(0.10, 0.10, 0.12))
	for side in 2:                               # to be read from both sides
		for l in 4:
			var bits: String = DOTS["BOSS"[l]]
			for i in bits.length():
				if bits[i] == "0": continue
				var a := side * PI + (l - 1.5) * 0.44 + (i % 5 - 2) * 0.072
				k.box(Vector3(0.0031, 0.0056, 0.0008), Transform3D(Basis(Vector3.UP, a), Vector3(sin(a) * 0.0414, 0.062 - (i / 5) * 0.0055, cos(a) * 0.0414)), ink, 0.0)
	k.build(mug, "Letters")


func pack() -> Dictionary: return {"boss": boss}


func unpack(d: Dictionary) -> void:
	boss = bool(d.get("boss", false))
	_undress()
	if is_instance_valid(mug): mug.queue_free()
	mug = null
	_want_mug = boss
	if boss:
		_dress()
		_put_mug.call_deferred()
	if VideoCall.now: VideoCall.now._names()
