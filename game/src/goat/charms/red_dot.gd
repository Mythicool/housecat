extends Charm
## The red dot. It lies where the player looks, on floors, walls, tables and vases, and now it is the people who cannot help it: Robin has to catch it, with both hands, whatever stands there.
## The robot follows it as well. Afterwards Robin does not want to talk about it. The scene of Robin: CharmScenes.dot
## use(o): seconds, ride (Callable(dt) -> Vector3 or null: who moves the dot instead of the eye)

const LONG := 15.0
const PAUSE := 7.0
const FAR := 9.0
const EARS := 0.21               ## metres from the middle of the cat to the tips of its ears, and a little more

var spot := Vector3.ZERO         ## where it is
var normal := Vector3.UP
var body_there: Node3D           ## what it lies on
var left := 0.0
var still := 0.0                 ## seconds that it has not moved much
var caught := 0                  ## how often Robin had both hands on it
var _mark := Vector3.ZERO
var _o := {}
var _dot := MeshInstance3D.new()
var _turn := 0
var _seen := false
var _told := false              ## that it needs somebody. Once in a game is enough


func setup(of: Cat) -> void:
	super(of)
	title = "The red dot"
	words = "It belongs to the cat now. Let the human have a go."
	note = [&"dot_blip", 1.0, 4.0]
	var q := QuadMesh.new()
	q.size = Vector2(0.20, 0.20)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/goat/dot.gdshader")
	_dot.mesh = q
	_dot.material_override = m
	_dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dot.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_dot.visible = false
	_dot.name = "RedDot"
	World.stage.add_child(_dot)


func use(o := {}) -> bool:
	if on:
		_out()
		return true
	if rest > 0.0: return false
	_o = o
	left = o.get("seconds", LONG)
	still = 0.0
	caught = 0
	_seen = false
	var h := _aim()
	spot = h.position if not h.is_empty() else cat.global_position + cat.ahead() * 0.8
	_mark = spot
	now_on(true)
	cat.look(&"dot", {"pupil": 0.9})
	_dot.visible = true
	_show()
	Toys.sound(&"dot_blip", &"tick", spot, 2.0)
	return true


## The battery. It glows once, and that was it.
func tired() -> void:
	if _dot.visible: return
	var h := _aim()
	if h.is_empty(): return
	spot = h.position
	normal = h.normal
	_show()
	_dot.visible = true
	Toys.sound(&"dot_blip", &"tick", spot, -4.0, 0.45)
	get_tree().create_timer(0.09).timeout.connect(func() -> void: if not on: _dot.visible = false)


## The middle of the picture lies behind the head of the cat, and there nobody would see the dot. So it glides along over the ears.
func _aim() -> Dictionary:
	var from := cat.view_from()
	var way := cat.view_dir()
	var ears := middle() + Vector3.UP * EARS - from
	var far := Vector2(ears.x, ears.z).length()
	if far > 0.3 and far < 4.0 and absf(angle_difference(atan2(way.x, way.z), atan2(ears.x, ears.z))) * far < 0.17:
		var over := atan2(ears.y, far) + 0.085
		if asin(clampf(way.y, -1.0, 1.0)) < over:
			var flat := Vector3(way.x, 0.0, way.z).normalized()
			way = flat * cos(over) + Vector3.UP * sin(over)
	return cat.ray(from, from + way * FAR, World.SOLID | World.L_PROPS)


func tick(dt: float) -> void:
	if not on: return
	left -= dt
	_turn += 1
	var h := {}
	if _o.has("ride"):
		var to: Variant = (_o.ride as Callable).call(dt)
		if to != null: h = {"position": to, "normal": Vector3.UP, "collider": null}
	else: h = _aim()
	if not h.is_empty():
		var before := spot
		spot = spot.lerp(h.position, 1.0 - exp(-24.0 * dt))
		var n: Vector3 = h.normal
		normal = normal.lerp(n, 1.0 - exp(-20.0 * dt)).normalized() if normal.dot(n) > -0.9 else n
		body_there = h.collider as Node3D
		if spot.distance_to(before) > 0.0005 or _turn % 10 == 0: _show()
	if spot.distance_to(_mark) > 0.11:
		_mark = spot
		still = 0.0
	else: still += dt
	if _turn % 15 == 0:
		_call_robin()
		_call_robot()
		if not _seen and not _told and LONG - left > 4.0:          # a dot in an empty room is not funny. Say what is missing
			_told = true
			Bus.thought.emit("It needs somebody who sees it.", 3.5)
	if left <= 0.0: _out()


## A little off the surface, or it flickers in it. A beam that comes in flat makes a long spot, and to the eye behind it that is round again.
func _show() -> void:
	var n := normal if normal.length_squared() > 0.5 else Vector3.UP
	var ray := spot - (World.cam.global_position if World.cam else middle())
	var far := ray.length()                                 # far away it is a little larger, or nobody finds it
	ray = ray.normalized()
	var along := ray - n * ray.dot(n)
	along = along.normalized() if along.length() > 0.05 else n.cross(Vector3.RIGHT if absf(n.x) < 0.9 else Vector3.UP).normalized()
	var s := clampf(0.85 + far * 0.32, 1.0, 3.0)
	_dot.global_transform = Transform3D(Basis(along.cross(n) * s, along * s * clampf(1.0 / maxf(absf(ray.dot(n)), 0.01), 1.0, 3.2), n * s), spot + n * 0.006)


func _call_robin() -> void:
	var r := World.human as Human
	if r == null or r.mind == null or r.motion.face.asleep or cat.mode == Cat.Mode.CARRIED: return
	if r.mind.scene and r.mind.scene.id == &"red_dot": return
	var far := r.global_position.distance_to(spot)          # near by they feel it, however they stand
	if far > 7.0 or not (r.sees_point(spot + normal * 0.05, 7.0) or far < 4.5 and cat.ray(r.motion.head_at(), spot + normal * 0.06, World.L_WORLD).is_empty()): return
	_seen = true
	call_robin(&"red_dot", self, 1.0)


func _call_robot() -> void:
	var v := RobotVac.now
	if v == null or v.global_position.distance_to(spot) > 4.0 or spot.y > 0.3: return
	if v.has_method(&"lure"): v.call(&"lure", spot)
	elif v.state in [RobotVac.DRIVE]:
		_told = true
		v._goals.clear()
		v._goals.append(Vector3(spot.x, 0.0, spot.z))
		v._clean = 4.0
		v._fresh_goal()


## Robin has both hands on it. What stands there goes, and it was the cat.
func slapped(hands: Vector3) -> void:
	caught += 1
	Sfx.impact(&"skin", World.surface(body_there if is_instance_valid(body_there) else null), 2.4, hands, 0.5)
	World.noise(hands, 0.3, &"slap", World.human)
	for p in Props.near(hands, 0.24):
		if p.carried or p.is_broken: continue
		var d := p.center() - hands
		d.y = 0.0
		var away := (d.normalized() if d.length() > 0.02 else Vector3.RIGHT) + (-World.human.global_basis.z) * 0.9
		p.shove(p.center() + Vector3.UP * p.look.box.size.y * 0.25, (away.normalized() * 2.1 + Vector3.UP * 0.5) * p.mass)
	trick("Robin fetches", 40)


func _out() -> void:
	var seen := _seen
	_off()
	rest = float(_o.get("pause", PAUSE))
	Toys.sound(&"dot_blip", &"tick", spot, 0.0, 0.6)
	var r := World.human as Human
	if seen and r and r.mind and not r.motion.face.asleep: r.mind.want(&"dot_over", HumanMind.STERN, {"caught": caught}, 6.0)


func _off() -> void:
	_dot.visible = false
	body_there = null
	cat.look(&"dot", {})
	_o = {} if not _o.has("pause") else {"pause": _o.pause}
	now_on(false)


func end(_why: StringName) -> void:
	if on: _off()
