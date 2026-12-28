class_name CatMotionPoses
extends RefCounted
## A pose is a list of SIZE vectors. This file names them, holds the still poses, and lets one pose become the next without a jump.
##
## Places are metres in the space of the cat (x right, y up, -z ahead), turns are radians (x nose end up, y to the left, z lean to the left).
## All turns count from the space of the cat, not from the bone before, so a level head stays level whatever the back does.

enum {
	HIPS,            ## place of the hips
	TURN,            ## turn of the hips
	LOW, HIGH,       ## how much the rear and the front half of the back bend, seen from behind to ahead (x < 0 for both = arched like an angry cat)
	NECK,            ## x, y: how far the two pieces of the neck are lifted from the rest pose, z: extra bend to the left
	HEAD,            ## turn of the head
	PAW,             ## 4 places of the soles: hind left, front left, hind right, front right
	LAY = 10,        ## 4 times: x lay (the piece above the toes, + = heel or wrist go down), y paw turned to the left. z hind: 1 = lay counts from the sole, 0 = the leg folds
	                 ## by itself. z front: 1 = the sole is level, 0 = the paw turns with the body (when it lies on its side)
	BEND = 14,       ## x knees out, y elbows out, z 1 = the hind paws turn with the body
	TAIL_UP,         ## height angle of the tail at its root, middle and tip. 0 = straight back
	TAIL_SIDE,       ## the same to the left
	EARS,            ## x ahead (+) or back, y up or flat (-), z whiskers ahead
	FACE,            ## x lids (1 = shut), y jaw, z tongue
	LOOK,            ## how much the head follows what the cat looks at: x to the sides, y up and down. z: 1 = paws are not on the floor
	SIZE }

static var _made := {}
static var _other := {}          ## the same for the other side, made when they are needed


## One of the still poses. Do not change it, make a copy (duplicate) first. flip: for the other side.
static func still(title: StringName, flip := false) -> PackedVector3Array:
	if _made.is_empty(): _make()
	if not flip: return _made[title]
	if not _other.has(title): _other[title] = mirrored(_made[title])
	return _other[title]


static func has(title: StringName) -> bool:
	if _made.is_empty(): _make()
	return _made.has(title)


## Reads the numbers again after a change in the live bench.
static func again() -> void:
	_made.clear()
	_other.clear()


## The same pose for the other side.
static func mirrored(p: PackedVector3Array) -> PackedVector3Array:
	var m := p.duplicate()
	for i in [HIPS, PAW, PAW + 1, PAW + 2, PAW + 3]: m[i].x = -m[i].x
	for i in [TURN, LOW, HIGH, HEAD]: m[i] = Vector3(m[i].x, -m[i].y, -m[i].z)
	for i in 4: m[LAY + i].y = -m[LAY + i].y
	m[NECK].z = -m[NECK].z
	m[TAIL_SIDE] = -m[TAIL_SIDE]
	for i in 2:
		for c in [PAW, LAY]:
			var a := m[c + i]
			m[c + i] = m[c + i + 2]
			m[c + i + 2] = a
	return m


## words: hips (mm), turn low high neck head (degrees), hind front (mm: outwards, up, z), hl fl hr fr (one paw), lay_hind lay_front lay_hl .. (degrees, degrees outwards, 0..1),
## bend, tail_up tail_side (degrees), ears face look.
static func _pose(title: StringName, from: StringName, words: Dictionary) -> void:
	var p: PackedVector3Array
	if from == &"": p.resize(SIZE)
	else: p = (_made[from] as PackedVector3Array).duplicate()
	const TURNS := {"turn": TURN, "low": LOW, "high": HIGH, "neck": NECK, "head": HEAD, "tail_up": TAIL_UP, "tail_side": TAIL_SIDE}
	const PLAIN := {"bend": BEND, "ears": EARS, "face": FACE, "look": LOOK}
	const LEGS := {"hind": [0, 2], "front": [1, 3], "hl": [0], "fl": [1], "hr": [2], "fr": [3]}
	for k: String in words:
		var a: Array = words[k]
		var v := Vector3(a[0], a[1], a[2])
		if k == "hips": p[HIPS] = v * 0.001
		elif TURNS.has(k): p[TURNS[k]] = v * (PI / 180.0)
		elif PLAIN.has(k): p[PLAIN[k]] = v
		elif k.begins_with("lay_"):
			for i: int in LEGS[k.trim_prefix("lay_")]: p[LAY + i] = Vector3(deg_to_rad(v.x), deg_to_rad(v.y) * (1.0 if i < 2 else -1.0), v.z)
		else:
			for i: int in LEGS[k]: p[PAW + i] = Vector3(v.x * (-1.0 if i < 2 else 1.0), v.y, v.z) * 0.001
	_made[title] = p


static func _make() -> void:
	_pose(&"stand", &"", {"hips": [0, 202, 128], "turn": [0, 0, 0], "low": [1, 0, 0], "high": [1, 0, 0], "neck": [13, 17, 0], "head": [-3, 0, 0],
		"hind": [34, 0, 128], "front": [32, 0, -95], "lay_hind": [0, 4, 0], "lay_front": [0, 3, 1], "bend": [0.1, 0.04, 0],
		"tail_up": [-46, -40, 8], "tail_side": [0, 4, 8], "ears": [0.1, 0.0, 0.0], "face": [0, 0, 0], "look": [1, 1, 0]})
	_pose(&"walk", &"stand", {"hips": [0, 199, 128], "turn": [-1.5, 0, 0], "low": [0, 0, 0], "high": [0, 0, 0], "neck": [2, 5, 0], "head": [-4, 0, 0], "hind": [24, 0, 126], "front": [22, 0, -112],
		"tail_up": [-24, -16, 16], "tail_side": [0, 0, 0]})
	_pose(&"trot", &"walk", {"hips": [0, 196, 126], "neck": [6, 8, 0], "hind": [20, 0, 124], "front": [18, 0, -114], "tail_up": [-4, 4, 12]})
	_pose(&"run", &"walk", {"hips": [0, 198, 120], "turn": [0, 0, 0], "neck": [-14, -10, 0], "head": [-2, 0, 0], "hind": [22, 0, 106], "front": [18, 0, -112],
		"tail_up": [2, 0, 6], "ears": [-0.15, -0.05, 0.1]})
	_pose(&"sneak", &"walk", {"hips": [0, 156, 126], "turn": [-3, 0, 0], "low": [-1, 0, 0], "high": [1, 0, 0], "neck": [-26, -18, 0], "head": [0, 0, 0],
		"hind": [30, 0, 112], "front": [26, 0, -160], "tail_up": [-26, -20, 4], "ears": [0.5, 0.1, 0.5], "bend": [0.25, 0.10, 0]})
	_pose(&"crawl", &"sneak", {"hips": [0, 104, 126], "turn": [-3, 0, 0], "neck": [-32, -26, 0], "head": [2, 0, 0], "hind": [44, 0, 104], "front": [36, 0, -162],
		"tail_up": [-20, -10, 0], "ears": [0.2, -0.45, 0.4], "bend": [0.5, 0.25, 0]})
	_pose(&"stalk", &"sneak", {"hips": [0, 126, 122], "turn": [-8, 0, 0], "low": [1, 0, 0], "high": [4, 0, 0], "neck": [-27, -16, 0], "head": [1, 0, 0],
		"hind": [40, 0, 106], "front": [30, 0, -152], "tail_up": [-24, -14, -2], "ears": [1, 0.3, 1], "bend": [0.4, 0.12, 0]})
	_pose(&"skid", &"stand", {"hips": [0, 146, 114], "turn": [10, 0, 0], "low": [-5, 0, 0], "high": [-3, 0, 0], "neck": [28, 30, 0], "head": [3, 0, 0],
		"hind": [44, 0, 66], "front": [40, 0, -168], "lay_hind": [18, 8, 0.35], "lay_front": [16, 6, 1], "bend": [0.45, 0.10, 0], "tail_up": [12, 30, 30], "ears": [-0.3, -0.15, 0.2]})
	_pose(&"land", &"stand", {"hips": [0, 192, 118], "turn": [-6, 0, 0], "neck": [12, 14, 0], "hind": [38, 0, 100], "front": [34, 0, -128], "tail_up": [18, 26, 10], "bend": [0.25, 0.10, 0]})

	_pose(&"slide", &"crawl", {"hips": [0, 62, 128], "turn": [1, 0, 0], "low": [-1, 0, 0], "high": [5, 0, 0], "neck": [-14, -16, 0], "head": [6, 0, 0],
		"hind": [128, 6, 214], "front": [132, 6, -178], "lay_hind": [60, -50, 0.6], "lay_front": [60, -48, 1], "bend": [1.0, 0.9, 0],
		"tail_up": [14, 22, 26], "ears": [-0.7, -0.45, 0.6], "face": [0.06, 0.05, 0.25], "look": [0.4, 0.2, 1]})
	# under a door (CatSqueeze): as long as it can be. The rest is done by the shaders
	_pose(&"flow", &"slide", {"hips": [0, 64, 128], "turn": [0, 0, 0], "low": [-1, 0, 0], "high": [2, 0, 0], "neck": [-22, -18, 0], "head": [2, 0, 0],
		"hind": [58, 6, 232], "front": [44, 8, -268], "lay_hind": [70, 14, 0.7], "lay_front": [40, 4, 1], "bend": [0.8, 0.5, 0],
		"tail_up": [-6, 0, 2], "ears": [-0.8, -0.7, -0.8], "face": [0.5, 0, 0], "look": [0.0, 0.0, 1]})

	# --- at rest ---
	# In a loaf the forearms carry weight on the folded wrists, with the toes tucked up.
	# On one side the paw pads face sideways. Leave room for the width of the paw under the ankle.
	_pose(&"sit", &"stand", {"hips": [0, 68, 72], "turn": [63, 0, 0], "low": [-13, 0, 0], "high": [-7, 0, 0], "neck": [36, 25, 0], "head": [-3, 0, 0],
		"hind": [47, 2, -18], "front": [25, 0, -92], "lay_hind": [59, 14, 1], "lay_front": [0, 6, 1], "bend": [0.55, 0.05, 0],
		"tail_up": [-31, -2, 0], "tail_side": [34, 105, 172], "ears": [0.15, 0.05, 0.0]})
	_pose(&"loaf", &"stand", {"hips": [0, 84, 84], "turn": [34, 0, 0], "low": [-34, 0, 0], "high": [-28, 0, 0], "neck": [50, 2, 0], "head": [-5, 0, 0],
		"hind": [45, 0, 34], "fl": [16, 19, -110], "fr": [16, 17, -104], "lay_hind": [69, 6, 1], "lay_front": [165, -50, 1], "bend": [0.35, 0.025, 0],
		"tail_up": [-40, -14, -8], "tail_side": [58, 128, 178], "face": [0.22, 0, 0], "look": [0.9, 0.8, 1]})
	# the hips lie on the right side, the chest is upright, the front legs lie ahead like those of a sphinx
	_pose(&"lie", &"stand", {"hips": [16, 62, 100], "turn": [13, -16, -62], "low": [-3, 9, 26], "high": [-10, 9, 30], "neck": [40, 20, 0], "head": [-4, 0, 0],
		"hl": [128, 30, 74], "hr": [-104, 8, 34], "fl": [35, 0, -194], "fr": [32, 0, -184], "lay_hind": [8, 0, 0], "lay_front": [54, 2, 1], "bend": [0, 0.07, 1],
		"tail_up": [-30, -13, -8], "tail_side": [-6, 48, 104], "face": [0.18, 0, 0], "look": [0.9, 0.8, 1]})
	# on its right side, the belly to the left
	_pose(&"side", &"stand", {"hips": [48, 60, 108], "turn": [0, -15, -84], "low": [0, 13, -1], "high": [-2.5, 16, 3], "neck": [-11, -16, 0], "head": [-8, 30, -68],
		"hl": [138, 15, 116], "hr": [-126, 14, 56], "fl": [122, 14, -128], "fr": [-124, 14, -172], "lay_hind": [6, 0, 0], "lay_front": [-34, 0, 0], "bend": [0, 0, 1],
		"tail_up": [-24, -12, -8], "tail_side": [26, 78, 128], "face": [0.8, 0, 0], "ears": [-0.1, -0.1, -0.1], "look": [0.15, 0.1, 1]})
	# curled up on its right side: the back is a circle, the nose lies on the hind paws, the tail closes the ring
	_pose(&"curl", &"side", {"hips": [-40, 63, 84], "turn": [0, -92, -84], "low": [0, 52, 4], "high": [-5, 54, 0], "neck": [-21, -32, 0], "head": [-10, 128, -36],
		"hl": [93, 50, -4], "hr": [-78, 13, 16], "fl": [60, 55, -58], "fr": [-51, 15, -49], "lay_hind": [10, 0, 0], "lay_front": [60, 2, 0], "bend": [0.15, 0.05, 1],
		"tail_up": [-26, -12, -8], "tail_side": [101, 177, 222], "face": [1, 0, 0], "ears": [-0.1, -0.15, -0.2], "look": [0, 0, 1]})
	_pose(&"stretch", &"stand", {"hips": [0, 207, 112], "turn": [-35, 0, 0], "low": [-10, 0, 0], "high": [13, 0, 0], "neck": [30, 40, 0], "head": [8, 0, 0],
		"hind": [36, 0, 126], "front": [40, 0, -272], "lay_front": [52, 4, 1], "bend": [0.1, 0.25, 0], "tail_up": [52, 78, 116], "ears": [-0.4, -0.1, 0.0], "face": [0.5, 0, 0], "look": [0, 0, 0]})
	_pose(&"lunge", &"stand", {"hips": [0, 188, 92], "turn": [10, 0, 0], "low": [4, 0, 0], "high": [4, 0, 0], "neck": [32, 34, 0], "head": [12, 0, 0],
		"hl": [36, 0, 236], "hr": [36, 0, 128], "front": [32, 0, -128], "tail_up": [30, 40, 30], "ears": [-0.3, -0.1, 0.0], "face": [0.4, 0, 0], "look": [0.2, 0.2, 0]})

	# --- things to do ---
	_pose(&"groom", &"sit", {"hips": [0, 58, 78], "turn": [56, 0, 0], "low": [-20, 0, 0], "high": [-14, 0, 0], "neck": [4, -26, 0], "head": [-46, 0, 0],
		"look": [0, 0, 0], "face": [0.45, 0, 0], "ears": [-0.1, -0.1, 0.0]})
	_pose(&"eat", &"stand", {"hips": [0, 134, 104], "turn": [6, 0, 0], "low": [-14, 0, 0], "high": [-8, 0, 0], "neck": [-40, -60, 0], "head": [-44, 0, 0],
		"hind": [42, 0, 62], "front": [38, 0, -166], "lay_hind": [56, 9, 1], "bend": [0.35, 0.22, 0], "tail_up": [-46, -16, -8], "tail_side": [16, 62, 118], "ears": [-0.25, -0.1, -0.5], "face": [0.3, 0, 0], "look": [0, 0, 0]})
	_pose(&"drink", &"eat", {"hips": [0, 130, 104], "neck": [-38, -56, 0], "head": [-34, 0, 0], "ears": [0.0, 0.0, -0.3], "face": [0.35, 0, 0]})
	_pose(&"scratch", &"stand", {"hips": [0, 158, 92], "turn": [58, 0, 0], "low": [8, 0, 0], "high": [6, 0, 0], "neck": [46, 34, 0], "head": [10, 0, 0],
		"hind": [44, 0, 92], "fl": [38, 390, -210], "fr": [38, 330, -205], "lay_front": [10, 0, 1], "bend": [0.3, 0.15, 0], "tail_up": [18, 44, 52], "ears": [-0.35, -0.1, 0.1], "look": [0.1, 0.1, 0]})
	_pose(&"dig", &"stand", {"hips": [0, 198, 122], "turn": [-11, 0, 0], "low": [-2, 0, 0], "high": [2, 0, 0], "neck": [-44, -40, 0], "head": [-30, 0, 0],
		"hind": [44, 0, 110], "front": [30, 0, -120], "bend": [0.3, 0.15, 0], "tail_up": [10, 30, 20], "ears": [0.4, 0.1, 0.3], "look": [0, 0, 0]})
	_pose(&"knead", &"stand", {"hips": [0, 150, 112], "turn": [4, 0, 0], "low": [-6, 0, 0], "high": [-2, 0, 0], "neck": [4, 0, 0], "head": [-14, 0, 0],
		"hind": [42, 0, 92], "front": [34, 0, -122], "bend": [0.4, 0.25, 0], "tail_up": [-30, -10, 10], "tail_side": [10, 40, 70], "face": [0.6, 0, 0], "ears": [-0.1, 0, 0], "look": [0.2, 0.2, 0]})
	_pose(&"rub", &"stand", {"hips": [0, 203, 128], "neck": [16, 14, 0], "head": [2, 0, 0], "tail_up": [74, 88, 60], "face": [0.55, 0, 0], "ears": [0.2, 0.1, 0.2], "look": [0, 0, 0]})
	_pose(&"push", &"stand", {"hips": [0, 194, 132], "turn": [2, 0, 0], "neck": [0, 2, 0], "head": [-14, 0, 0], "tail_up": [-30, -14, 26], "ears": [0.9, 0.2, 0.8], "look": [0.8, 0.62, 0]})
	_pose(&"swat", &"push", {"hips": [0, 190, 136], "turn": [5, 0, 0], "neck": [8, 8, 0], "ears": [0.7, 0.2, 1.0], "tail_up": [-16, 6, 34]})
	_pose(&"carried", &"stand", {"hips": [0, 96, 78], "turn": [58, 0, 0], "low": [2, 0, 0], "high": [2, 0, 0], "neck": [38, 24, 0], "head": [-4, 0, 0],
		"hind": [40, -96, 62], "front": [44, 96, -152], "lay_hind": [-10, 6, 0.6], "lay_front": [-30, 0, 0.7], "bend": [0.2, 0.25, 0.4], "tail_up": [-74, -84, -40], "ears": [-0.4, -0.15, 0.0], "look": [0.8, 0.8, 1]})

	# --- without a floor ---
	_pose(&"air", &"stand", {"hips": [0, 200, 128], "bend": [0.15, 0.10, 0.6], "lay_front": [0, 0, 1], "tail_up": [6, 10, 10], "ears": [0.2, 0.05, 0.3], "look": [1, 1, 1]})
	_pose(&"climb", &"stand", {"hips": [0, 88, 118], "turn": [-1, 0, 0], "low": [2, 0, 0], "high": [2, 0, 0], "neck": [-32, -28, 0], "head": [-24, 0, 0],
		"hind": [62, 0, 96], "front": [56, 0, -168], "lay_hind": [8, 24, 0.4], "lay_front": [30, 8, 1], "bend": [0.8, 0.55, 0], "tail_up": [-12, -4, 6], "ears": [0.2, -0.1, 0.4], "look": [0.4, 0.10, 0]})


# --- from one pose to the next ---

## What is drawn is the wish plus a rest of the old pose that fades away. So a new pose starts to act in the same moment, and nothing jumps.
var now := PackedVector3Array()
var _rest := PackedVector3Array()
var _fade := PackedVector3Array()
var _was := PackedVector3Array()
var _wish := PackedVector3Array()        ## the goal of the picture before
var _rate := 14.0
var _left := 0.0
var _dt := 0.0167


func _init() -> void:
	now = still(&"stand").duplicate()
	_was = now.duplicate()
	_rest.resize(SIZE)
	_fade.resize(SIZE)


## time: seconds until almost nothing of the old pose is left.
func change(goal: PackedVector3Array, time: float) -> void:
	_rate = 4.74 / maxf(time, 0.02)
	_left = time * 2.0
	_wish = goal.duplicate()
	for i in SIZE:
		_rest[i] = now[i] - goal[i]
		var v := (now[i] - _was[i]) / _dt
		_fade[i] = v.limit_length(1.2) if i < TURN or i >= PAW and i < LAY else v.limit_length(6.0)


## One vector alone starts again from what is shown. For a paw that leaves the floor without a change of the pose.
func change_one(i: int, goal: Vector3) -> void:
	_rest[i] = now[i] - goal
	_fade[i] = Vector3.ZERO
	if _left < 0.25:
		_rate = 19.0
		_left = 0.5


func tick(goal: PackedVector3Array, dt: float) -> void:
	_dt = maxf(dt, 0.001)
	_was = now.duplicate()
	_soften(goal)
	if _left <= 0.0:
		for i in SIZE: now[i] = goal[i]
		return
	_left -= dt
	var e := exp(-_rate * dt)
	for i in SIZE:
		var j := _fade[i] + _rest[i] * _rate
		_rest[i] = (_rest[i] + j * dt) * e
		_fade[i] = (_fade[i] - j * _rate * dt) * e
		now[i] = goal[i] + _rest[i]
	if _left <= 0.0:
		_rest.fill(Vector3.ZERO)
		_fade.fill(Vector3.ZERO)


## A wish that jumps within the same pose (a paw is taken off, a cat turns around in the air) becomes a blend too.
func _soften(goal: PackedVector3Array) -> void:
	if _wish.size() == SIZE:
		for i in SIZE:
			var leap := goal[i] - _wish[i]
			var most := (7.0 if i < TURN or i >= PAW and i < LAY else 26.0) * _dt       # metres or radians in one picture
			if leap.length_squared() < most * most or i >= FACE: continue
			change_one(i, goal[i])
	_wish = goal.duplicate()
