class_name BlanketCat
extends Node3D
## The duvet on Robin's bed: the cat crawls in at the turned-back end and is a bump that walks about under the cloth. The key "use" or walking out at that end brings it out again.
## What lies on the duvet rolls off. When Robin comes to the bed, the cat leaves. The cloth is lifted in shaders/props/set_blanket.gdshader.
##   BlanketCat.now   is_under()   leave()      Bus.cat_did and Bus.cute: "blanket". Costs nothing while nobody is under it

enum {OUTSIDE, ENTER, UNDER, LEAVE}
const SHADER := preload("res://shaders/props/set_blanket.gdshader")
const TOP := 0.5835              ## of the solid part of the duvet, there the cat stands
const LOW := 0.075               ## so much lower it lies under the cloth
const DOOR := -0.40              ## z of the open end
const ROOM := Rect2(-0.60, -0.16, 1.20, 0.54)          ## where the middle of the cat can go. The folded wool blanket lies beyond it
const SPEED := 0.42

static var now: BlanketCat

var state := OUTSIDE
var at := Vector2.ZERO           ## middle of the cat, x and z in the space of the duvet
var yaw := 0.0                   ## 0 = nose to the open end, PI = to the foot of the bed
var time := 0.0                  ## seconds in this state
var _way := 0.0                  ## travelled, metres
var _go := 0.0
var _high := 0.0
var _heard := 0.0
var _slow := 0
var _still := 0.0
var _mats: Array[ShaderMaterial] = []
var _cat: Cat


static func place(duvet: Node3D) -> BlanketCat:
	var b := BlanketCat.new()
	b.name = "BlanketCat"
	duvet.add_child(b)
	var cloth := duvet.find_child("ThickFoldedCloth", true, false) as MeshInstance3D
	if cloth:
		for i in cloth.mesh.get_surface_count():
			var was := cloth.get_active_material(i) as ShaderMaterial
			if was == null: continue
			var m := was.duplicate() as ShaderMaterial          # the same cloth, only the shader can lift it
			m.shader = SHADER
			for u: Dictionary in was.shader.get_shader_uniform_list():
				var v: Variant = was.get_shader_parameter(u.name)
				if v != null: m.set_shader_parameter(u.name, v)
			cloth.set_surface_override_material(i, m)
			b._mats.append(m)
		cloth.custom_aabb = cloth.mesh.get_aabb().grow(0.22)
	var c := Crawl.new()
	c.of = b
	c.put_on(b, Vector3(0, TOP + 0.05, -0.30), 0.42)
	return b


func _ready() -> void:
	now = self
	process_physics_priority = 5                     # after the cat, which would look for a roof and find none
	set_physics_process(false)


func _exit_tree() -> void:
	if state != OUTSIDE: _out()
	if now == self: now = null


func is_under() -> bool:
	return state != OUTSIDE


## Robin lies in the bed or stands at it.
func is_taken() -> bool:
	var h := World.human as Node3D
	return is_instance_valid(h) and Vector2(h.global_position.x - global_position.x, h.global_position.z - global_position.z).length() < 1.35


func enter(cat: Cat) -> void:
	_cat = cat
	var p := to_local(cat.global_position)
	at = Vector2(p.x, p.z)
	yaw = PI
	_way = 0.0
	_still = 0.0
	cat.locked = true                              # the keys move the bump now, see _steer
	_next(ENTER)
	set_physics_process(true)
	Sfx.play(&"curtain", cat.global_position)


func leave() -> void:
	if state == UNDER or state == ENTER: _next(LEAVE)


func _next(to: int) -> void:
	state = to
	time = 0.0


func _physics_process(dt: float) -> void:
	if not is_instance_valid(_cat):
		_out()
		return
	if state != ENTER and _cat.global_position.distance_to(_place().origin) > 0.4:          # somebody has carried it off or put it elsewhere
		_out()
		return
	time += dt
	var was := at
	match state:
		ENTER:
			at.y = move_toward(at.y, ROOM.position.y + 0.04, dt * 0.62)
			at.x = clampf(at.x, ROOM.position.x, ROOM.end.x)
			_high = smoothstep(0.05, 0.50, time)
			if time > 0.42: _show_cat(false)
			if time > 0.75:
				_next(UNDER)
				Bus.cat_did.emit(&"blanket", self)
				Bus.cute.emit(&"blanket", global_position, 0.5)
		UNDER: _steer(dt)
		LEAVE:                                      # to the open end, quickly
			var to := Vector2(clampf(at.x, -0.50, 0.50), DOOR)
			yaw = lerp_angle(yaw, 0.0, 1.0 - exp(-9.0 * dt))
			at = at.move_toward(to, dt * 1.1)
			if at.distance_to(to) < 0.01 or time > 2.0:
				_out()
				return
	var step := at.distance_to(was)
	_way += step
	_go = lerpf(_go, clampf(step / dt / SPEED, 0.0, 1.5), 1.0 - exp(-10.0 * dt))
	_heard += step
	if _heard > 0.17:
		_heard = 0.0
		Sfx.play(&"curtain", _cat.global_position, -5.0, randf_range(0.8, 1.0))
	_cat.yaw = yaw
	_cat.global_transform = _place()
	_cat.roof = 0.40                                 # Cat.is_hidden(), but the camera may stay above
	_slow += 1
	if _slow % 8 == 0:
		_roll_off()
		if is_taken(): leave()
	if step > 0.0 or _go > 0.01 or _slow % 4 == 0 or state != UNDER: _send()


## The bump goes where the stick points, seen from the camera.
func _steer(dt: float) -> void:
	var s := Input.get_vector(&"left", &"right", &"forward", &"back") if World.state == &"playing" else Vector2.ZERO
	var v := Vector3(s.x, 0, s.y).rotated(Vector3.UP, _cat.camera.yaw if _cat.camera else 0.0)
	var way := Vector2(v.x, v.z)
	if way.length() < 0.15:
		_still += dt
		if _still > 2.0:
			Interact.give(&"comfort", dt * 0.05)
			Interact.give(&"warmth", dt * 0.05)
		return
	_still = 0.0
	yaw = rotate_toward(yaw, atan2(-way.x, -way.y), dt * 4.2)
	var ahead := Vector2(-sin(yaw), -cos(yaw))
	at += ahead * maxf(ahead.dot(way), 0.0) * SPEED * dt
	if at.y < ROOM.position.y - 0.02 and way.y < -0.2:
		leave()
		return
	at = at.clamp(ROOM.position - Vector2(0, 0.03), ROOM.end)


## Things on top lose their hold.
func _roll_off() -> void:
	var middle := to_global(Vector3(at.x, TOP + 0.13, at.y))
	for p in Props.near(middle, 0.24):
		if p.carried or p.freeze and not p.can_carry or p.global_position.y < middle.y - 0.16 or p.linear_velocity.length() > 0.5: continue
		var away := p.global_position - middle
		away.y = 0.0
		p.shove(p.global_position, (away.normalized() * 0.7 + Vector3.UP * 0.9) * p.mass, &"cat")


func _place() -> Transform3D:
	var deep := LOW * smoothstep(0.0, 0.45, time) if state == ENTER else LOW
	return Transform3D(Basis(Vector3.UP, yaw), to_global(Vector3(at.x, TOP - deep, at.y)))


func _show_cat(on: bool) -> void:
	var body: Variant = _cat.get_meta("body") if is_instance_valid(_cat) and _cat.has_meta("body") else null
	if is_instance_valid(body): (body as Node3D).visible = on


## Free again.
func _out() -> void:
	var was := state
	state = OUTSIDE
	set_physics_process(false)
	_high = 0.0
	_send()
	_show_cat(true)
	if not is_instance_valid(_cat): return
	_cat.locked = false
	if was == LEAVE:
		_cat.teleport(to_global(Vector3(at.x, TOP + 0.005, DOOR)), yaw)
		Sfx.play(&"curtain", _cat.global_position)
		Bus.cat_did.emit(&"blanket_out", self)
	if is_instance_valid(_cat.acts.what) and _cat.acts.what is Crawl: _cat.acts.stop()


func _send() -> void:
	var breath := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.0021)
	for m in _mats:
		m.set_shader_parameter(&"cat_under", Vector4(at.x, at.y, yaw, _high))
		m.set_shader_parameter(&"cat_moves", Vector4(fposmod(_way / 0.22, 1.0), clampf(_go, 0.0, 1.2), breath, 0.0))


## The key "use" at the open end of the duvet.
class Crawl extends Interact:
	var of: BlanketCat

	func _init() -> void:
		super()
		verb = &"crawl"
		pose = &"sneak"
		prompt = "Crawl under"
		rank = 1.3

	func can(cat: Cat) -> bool:
		var p := of.to_local(cat.global_position)
		if of.is_under() or absf(p.x) > 0.75 or p.z < -1.0 or p.z > 0.55 or p.y < TOP - 0.15 or p.y > TOP + 0.15 or of.is_taken(): return false
		spot = Transform3D(Basis(Vector3.UP, PI), of.to_global(Vector3(clampf(p.x, -0.5, 0.5), TOP, DOOR + 0.04)))
		return true

	func begin(cat: Cat) -> void:
		super(cat)
		of.enter(cat)

	func tick(_cat: Cat, _dt: float) -> bool:
		if of.state == ENTER or of.state == UNDER: spot = of._place()
		return of.state == ENTER or of.state == UNDER

	func end(_cat: Cat) -> void:
		of.leave()
