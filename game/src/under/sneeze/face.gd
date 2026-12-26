extends Node
## What the tickle looks like. No bar says how full the nose is, the cat does: gray dust in the fur, whiskers that shiver, a nose that wrinkles, eyes half shut, a head that goes back, ah .. ah ..
## Written after the motion of the cat (-5) and before its body is drawn (0), so it only lays something on top.

const Lint := preload("res://src/under/sneeze/lint.gd")
const DUST := {"fur_color": Color(0.600, 0.560, 0.505), "fur_dark": Color(0.455, 0.420, 0.375), "fur_pale": Color(0.740, 0.700, 0.640), "fur_under": Color(0.640, 0.600, 0.545)}
const NOSE := Color(0.50, 0.46, 0.42)

var sneeze: Node3D               ## parts/sneeze.gd
var tickles := 0                 ## how often it nearly came, for the tests
var lint := Lint.new()
var _t := 0.0
var _ah := -1.0                  ## seconds in an "ah .. ah ..", -1 = none
var _next := 0.6
var _half := false               ## the second "ah" has sounded
var _polite := 9.0
var _shown := -1.0
var _head := 0.0                 ## radians that the head is laid back


func _init() -> void:
	name = "TickleFace"
	process_priority = -4


## A tiny one, with the mouth shut and the eyes closed.
func polite() -> void: _polite = 0.0


func stop() -> void:
	_ah = -1.0
	_polite = 9.0
	_head = 0.0
	var b := _body()
	if b == null: return
	b.nose.position = Vector3.ZERO
	lint.show(b, 0.0)


static func _body() -> CatBody:
	var cat := World.cat as Cat
	return cat.get_meta("body") as CatBody if cat and cat.has_meta("body") else null


## Gray dust in the coat of any cat. how: 0 its own colours .. 1 a ball of dust.
static func dye(b: CatBody, how: float) -> void:
	var own: Dictionary = CatBody.COATS[b.coat_name]
	var much := smoothstep(0.0, 0.8, how) * 0.92
	for m in b._mats:
		for k: String in DUST: m.set_shader_parameter(k, (own[k] as Color).lerp(DUST[k], much))
		m.set_shader_parameter("stripes", float(own.stripes) * (1.0 - much))
	b._give(b.nose, {"color": (own.nose as Color).lerp(NOSE, much * 0.8)})


func _process(dt: float) -> void:
	var cat := World.cat as Cat
	var b := _body()
	if b == null or not sneeze.is_physics_processing(): return
	_t += dt
	_polite += dt
	var coat: float = sneeze.coat
	if absf(coat - _shown) > 0.015:
		_shown = coat
		dye(b, coat)
	b.puff = maxf(b.puff, 0.46 * smoothstep(0.4, 1.0, coat))          # a ball with two eyes
	lint.show(b, coat)
	var full: float = sneeze.nose
	var tickle := smoothstep(0.20, 1.0, full)
	b.nose.position = Vector3(0.0, 0.0011, 0.0005) * tickle * maxf(sin(_t * 33.0) * sin(_t * 5.3), 0.0)
	b.whiskers = clampf(b.whiskers + tickle * 0.75 * sin(_t * 46.0) * smoothstep(0.1, 0.7, sin(_t * 4.1)), -1.0, 1.0)
	if _polite < 0.5:
		_small(b)
		return
	match int(sneeze.phase):
		1: _draw_breath(b, float(sneeze.since) / 0.25)
		2: _blast(b, sneeze.since, sneeze.power)
		_: _nearly(cat, b, dt, full)
	_lay_back(cat)


func _lay_back(cat: Cat) -> void:
	if absf(_head) < 0.004: return
	var m := cat.get_node_or_null(^"Motion") as CatMotion
	if m == null: return
	var s := m.rig.skel
	for part: Array in [["head", 0.62], ["neck1", 0.30], ["chest", 0.08]]:
		var i := s.find_bone(part[0])
		s.set_bone_pose_rotation(i, s.get_bone_pose_rotation(i) * Quaternion(Vector3.RIGHT, _head * float(part[1])))


## From 0.6 on: twice the breath is drawn, and then it goes away again. The fuller the nose, the sooner it comes back.
func _nearly(cat: Cat, b: CatBody, dt: float, full: float) -> void:
	_head = lerpf(_head, 0.0, 1.0 - exp(-9.0 * dt))
	if full < 0.6 or cat.mode == Cat.Mode.FLOP and cat.velocity.length() > 1.0:
		_ah = -1.0
		_next = 0.35
		return
	var near := smoothstep(0.6, 1.0, full)
	b.lids = maxf(b.lids, lerpf(0.22, 0.42, near))
	if _ah < 0.0:
		_next -= dt
		if _next > 0.0: return
		_ah = 0.0
		_half = false
		tickles += 1
		_next = lerpf(2.0, 0.35, near)
		_breath(cat, 0.86)
	_ah += dt
	if _ah > 0.42 and not _half:
		_half = true
		_breath(cat, 0.98)
	var up := 0.55 * smoothstep(0.0, 0.16, _ah) + 0.45 * smoothstep(0.42, 0.56, _ah)
	var let := smoothstep(0.86, 1.15, _ah)
	var how := up * (1.0 - let) * lerpf(0.7, 1.0, near)
	_head = maxf(_head, 0.54 * how)
	b.jaw = maxf(b.jaw, 0.34 * how)
	b.lids = maxf(b.lids, 0.78 * how)
	b.breath = maxf(b.breath * (1.0 - how), how)          # it stops where it is
	b.ear_l.y -= 0.5 * how
	b.ear_r.y -= 0.5 * how
	if _ah > 0.95 and _ah < 1.35: b.gaze.x = 0.16 * sin((_ah - 0.95) * 16.0)          # is it gone?
	if _ah > 1.25: _ah = -1.0


static func _breath(cat: Cat, pitch: float) -> void: Sfx.play(&"sniff", cat.global_position + Vector3.UP * 0.2, 9.0, pitch * 0.8)


func _draw_breath(b: CatBody, u: float) -> void:
	var how := smoothstep(0.0, 0.85, u)
	_head = maxf(_head, lerpf(0.20, 0.78, how))
	b.jaw = 0.62 * how
	b.lids = maxf(b.lids, how)
	b.breath = 1.0
	b.ear_l.y = lerpf(b.ear_l.y, -0.55, how)
	b.ear_r.y = lerpf(b.ear_r.y, -0.55, how)
	b.whiskers = lerpf(b.whiskers, -0.8, how)


func _blast(b: CatBody, t: float, power: float) -> void:
	var out := smoothstep(0.0, 0.05, t) * (1.0 - smoothstep(0.16, 0.45, t))
	_head = lerpf(0.78, 0.0, smoothstep(0.0, 0.05, t)) - 0.62 * out * lerpf(0.5, 1.0, power)
	b.jaw = maxf(0.5 * (1.0 - smoothstep(0.02, 0.14, t)), 0.16 * out)
	b.lids = maxf(b.lids, 1.0 - smoothstep(0.22, 0.45, t))
	b.whiskers = lerpf(b.whiskers, 1.0, out)
	b.ear_l = b.ear_l.lerp(Vector2(-0.6, -0.9), out)
	b.ear_r = b.ear_r.lerp(Vector2(-0.6, -0.9), out)
	b.breath = 0.0
	if t < 0.12: b.puff = maxf(b.puff, 0.85 * power)


func _small(b: CatBody) -> void:
	var out := smoothstep(0.0, 0.05, _polite) * (1.0 - smoothstep(0.10, 0.32, _polite))
	_head = -0.35 * out
	b.lids = maxf(b.lids, out)
	b.whiskers = lerpf(b.whiskers, 1.0, out)
	_lay_back(World.cat as Cat)
