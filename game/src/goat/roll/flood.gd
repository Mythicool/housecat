class_name BathFlood
extends MeshInstance3D
## The bathroom swims. One sheet of clean water over the whole floor and a little way into the hall. It comes with the geyser, carries rings, wets who walks through it, is slippery, and runs off by itself, or at once when Robin has used the plunger.
##   BathFlood.now   pour(by_cat), drain(seconds), level (0 .. 1), is_wet(p), ring(p, strong)
## It costs nothing while the floor is dry: no picture, no tick.

const DEEP := 0.018              ## metres
const RUNS := 2.1                ## metres per second that it spreads
const STAYS := 45.0              ## seconds, then the drain has it
const SLICK := 0.55

static var now: BathFlood

var level := 0.0
var far := 0.0
var floods := 0                  ## for the tests
var slips := 0
var _goal := 0.0
var _pace := 1.0
var _left := 0.0
var _rings := PackedVector4Array()
var _next := 0
var _step := 0.0
var _drip := 0.0
var _cat_in := false
var _robin_in := false
var _mat := ShaderMaterial.new()


static func steps() -> Array:
	return [{"at": 729, "name": "Checking the drain", "run": func() -> void:
		if World.house == null or World.stage == null: return
		World.stage.add_child(BathFlood.new())}]


func _init() -> void:
	now = self
	name = "BathFlood"


func _exit_tree() -> void:
	if now == self: now = null


func _ready() -> void:
	var r: Rect2 = Plan.ROOMS[&"bath"]
	var o: Dictionary = Plan.OPENINGS[&"hall_bath"]
	var p := PlaneMesh.new()
	p.size = Vector2(r.size.x + 0.1, r.size.y + 0.6)
	p.subdivide_width = 40
	p.subdivide_depth = 50
	mesh = p
	_mat.shader = load("res://shaders/goat/flood.gdshader")
	_mat.set_shader_parameter("room", Vector4(r.position.x, r.position.y, r.end.x, r.end.y))
	_mat.set_shader_parameter("door", Vector2(o.from, o.to))
	_mat.set_shader_parameter("deep", DEEP)
	material_override = _mat
	visibility_range_end = 9.0                                              # and not attached to the room: that would show it dry
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	global_position = Vector3(r.get_center().x, 0.0, r.get_center().y + 0.25)
	_rings.resize(8)
	set_physics_process(false)
	visible = not World.is_booted                                            # drawn once behind the loading screen
	if not World.is_booted: World.booted.connect(func() -> void: visible = level > 0.0, CONNECT_ONE_SHOT)
	Bus.state_changed.connect(func(s: StringName) -> void: if s == &"title": dry())


## The water is everywhere. from: where it comes from.
func pour(from: Vector3, by_cat := false) -> void:
	if level <= 0.02:
		far = 0.2
		floods += 1
		if by_cat: Bus.mischief.emit(&"spilled", self, 12, from * Vector3(1, 0, 1))          # not Bus.spilled: Robin would come with a cloth, and this needs a plunger
	_mat.set_shader_parameter("from_at", Vector2(from.x, from.z))
	_goal = 1.0
	_pace = 0.7
	_left = STAYS
	_robin_in = false
	visible = true
	set_physics_process(true)


func drain(seconds := 4.0) -> void:
	if level <= 0.0: return
	_goal = 0.0
	_pace = 1.0 / maxf(seconds, 0.1)
	_left = 0.0


func dry() -> void:
	level = 0.0
	_goal = 0.0
	far = 0.0
	visible = false
	_cat_leaves()
	set_physics_process(false)


func is_wet(p: Vector3) -> bool:
	if level < 0.3 or p.y > 0.05: return false
	return (Plan.ROOMS[&"bath"] as Rect2).has_point(Vector2(p.x, p.z)) and Vector2(p.x, p.z).distance_to(_mat.get_shader_parameter("from_at")) < far


## A drop, a paw, a foot.
func ring(p: Vector3, strong := 1.0) -> void:
	_rings[_next] = Vector4(p.x, p.z, 0.0, strong)
	_next = (_next + 1) % 8


func _physics_process(dt: float) -> void:
	far = minf(far + RUNS * dt, 4.0)
	level = move_toward(level, _goal, _pace * dt)
	if _left > 0.0:
		_left -= dt
		if _left <= 0.0: drain(12.0)
	if level <= 0.0 and _goal <= 0.0:
		dry()
		return
	_drip -= dt
	if _drip <= 0.0:                                     # it still comes from the ceiling
		_drip = lerpf(1.4, 0.10, smoothstep(STAYS - 7.0, STAYS, _left))
		var r: Rect2 = Plan.ROOMS[&"bath"]
		var c: Vector2 = _mat.get_shader_parameter("from_at")
		var p := Vector3(clampf(c.x + randfn(0.0, 0.5), r.position.x + 0.1, r.end.x - 0.1), 0.02, clampf(c.y + randfn(0.0, 0.5), r.position.y + 0.1, r.end.y - 0.1))
		ring(p, randf_range(0.5, 1.0))
		Grains.burst(&"drops", p, 4, 0.7)
		if randf() < 0.6: Sfx.play(&"drop", p, -4.0)
	for i in 8:
		if _rings[i].w > 0.0:
			_rings[i].z += dt
			if _rings[i].z > 3.0: _rings[i].w = 0.0
	_mat.set_shader_parameter("ring", _rings)
	_mat.set_shader_parameter("level", level)
	_mat.set_shader_parameter("far", far)
	_mat.set_shader_parameter("rough", smoothstep(STAYS - 4.0, STAYS, _left))
	_feet(dt)


func _feet(dt: float) -> void:
	var cat := World.cat as Cat
	if cat:
		var wet := is_wet(cat.global_position) and cat.mode == Cat.Mode.GROUND
		if wet != _cat_in:
			if wet:
				_cat_in = true
				cat.slick = maxf(cat.slick, SLICK)
				Grains.burst(&"splash", cat.global_position + Vector3.UP * 0.03, 14, 1.0)
				ring(cat.global_position, 1.6)
			elif cat.mode == Cat.Mode.GROUND or level < 0.3: _cat_leaves()
		if wet and cat.speed > 0.25:
			_step -= dt * maxf(cat.speed, 0.6)
			if _step <= 0.0:
				_step = 0.16
				ring(cat.global_position - cat.ahead() * 0.05, clampf(cat.speed, 0.5, 1.6))
				Grains.burst(&"drops", cat.global_position + Vector3.UP * 0.02, 5, clampf(cat.speed * 0.5, 0.4, 1.3))
				Sfx.play(&"drop", cat.global_position, -5.0, randf_range(0.8, 1.3))
	var h := World.human as Human
	if h == null or not is_wet(h.global_position * Vector3(1, 0, 1)): return
	if h.speed > 0.2:
		_drip -= dt * 3.0
		if Engine.get_physics_frames() % 22 == 0:
			ring(h.global_position, 1.8)
			Sfx.play(&"drop", h.global_position, 0.0, 0.7)
	if not _robin_in:                                    # and a wet floor is a wet floor
		_robin_in = true
		if h.speed > 0.3 and h.motion.posture == &"stand" and h.slip(&"water"): slips += 1


func _cat_leaves() -> void:
	if not _cat_in: return
	_cat_in = false
	var cat := World.cat as Cat
	if cat and is_equal_approx(cat.slick, SLICK): cat.slick = 0.0
