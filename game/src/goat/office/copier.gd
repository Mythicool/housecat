class_name Copier
extends Node3D
## The printer copies the cat. Whoever is on the glass and presses "use" (or hits the green buttons with a paw, or falls limp on the glass) sees a bar of light go by below the belly, and a sheet comes out:
## the cat from below, pressed flat, in the pose that it has (CatCopy). Three presses in a row, and it does not stop any more: MANY sheets fly through the room.
## They are things of the kind paper, light for static fur and thunder, and Robin slips on them (meta "slips", asked by HumanFall.on_foot).
##   Copier.now.press()    made, storm (sheets that are still to come), sheets, last (CatCopy)    signals copied(copy), stormed

signal copied(copy: CatCopy)
signal stormed

const TIME := 0.80               ## seconds for the light to go by
const OUT := 0.45                ## seconds from the light to the sheet
const MANY := 20
const EACH := 0.14               ## seconds between two sheets that fly
const AGAIN := 6.5               ## three presses within so many seconds
const GLOW := 1.2                ## light on the belly, for the eye
const MOST := 26                 ## sheets in the house
const GLASS := Vector3(0.0, 0.2155, -0.010)      ## from the printer
const WORDS := {&"sit": "Photocopy, seated", &"stand": "Photocopy, four paws", &"loaf": "Photocopy, one loaf", &"lie": "Photocopy, full length", &"sleep": "Photocopy, asleep", &"limp": "Photocopy, limp",
	&"paw": "Photocopy of one paw", &"half": "Half a photocopy"}
const NOTHING := "Photocopy of nothing"

static var now: Copier

var made := 0
var storm := 0
var last: CatCopy
var sheets: Array[Prop] = []
var poses := {}                  ## what was copied in this life
var angry := false               ## somebody has hit it in the middle of a storm, now it is really fast
var _queue := 0
var _t := -1.0                   ## of the light, -1 = it rests
var _was := 0.0
var _copy: CatCopy
var _pose: StringName = &""
var _presses: Array[float] = []
var _clock := 0.0
var _coming: Array = []          ## [seconds, CatCopy]
var _next := 0.0
var _limp := 0.0
var _by_key := -9.0              ## when the key "use" was the button
var _use: CopyUse
var _by := false                 ## the picture was taken without a cat on the glass
var _bar := MeshInstance3D.new()
var _glow := StandardMaterial3D.new()
var _light := OmniLight3D.new()
var _box: Node3D                 ## the printer itself, it shakes
var _home := Vector3.ZERO
var _hum := 0


static func steps() -> Array:
	return [{"at": 744, "name": "Cleaning the glass of the copier", "run": func() -> void:
		var box := World.house.find_child("Printer", true, false) as Node3D
		if box == null or World.props == null or Office.me == null: return
		var c := Copier.new()
		c._box = box
		Office.me.add_child(c)}]


func _init() -> void:
	name = "Copier"
	now = self


func _ready() -> void:
	global_transform = Kit.put(OfficeParts.CABINET.x, 0, OfficeParts.CABINET.z, 90) * Kit.put(0.015, OfficeParts.CAB_TOP, 0)
	_home = _box.position
	var m := BoxMesh.new()
	m.size = Vector3(0.013, 0.0012, 0.272)
	_bar.mesh = m
	_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glow.albedo_color = Color(2.6, 5.2, 5.6)
	_bar.material_override = _glow
	_bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bar.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(_bar)
	_light.light_color = Color(0.72, 0.97, 1.0)
	_light.omni_range = 0.42
	_light.omni_attenuation = 1.9
	_light.shadow_enabled = false
	add_child(_light)
	_dark()
	var u := CopyUse.new()
	u.verb = &"copy"
	u.rank = 1.5
	u.put_on(self, Vector3(0, 0.26, 0.0), 0.24)
	_use = u
	PawPlaces.add(self, AABB(Vector3(0.120, 0.205, 0.128), Vector3(0.075, 0.05, 0.05)), func(_i: int, _at: Vector3) -> void: if _t < 0.0: press())
	var paw := World.cat.get_node_or_null(^"Paw") as CatPaw
	if paw: paw.swatted.connect(func(_what: Node, at: Vector3) -> void:
		var q := to_local(at)
		if absf(q.x) < 0.25 and q.y > 0.10 and q.y < 0.30 and q.z > 0.06 and q.z < 0.26: press())
	Bus.morning.connect(func(_d: int) -> void: tidy())
	Bus.state_changed.connect(func(s: StringName) -> void: if s == &"title": stop())
	Office.keep("copier", self)
	set_physics_process(true)


func _exit_tree() -> void:
	if now == self: now = null


## The one who sits on it presses with whatever is there. The pose stays as it is.
class CopyUse extends Interact:
	var _rest: StringName = &""

	func can(cat: Cat) -> bool:
		var c := Copier.now
		if c == null or c.storm > 0 or not c.has_cat(): return false
		prompt = "Copy yourself" if c.made == 0 else "Copy"
		spot = cat.global_transform.orthonormalized()
		_rest = cat.acts.rest
		pose = _rest
		return true

	func begin(cat: Cat) -> void:
		super(cat)
		if Copier.now and Copier.now._clock - Copier.now._by_key > 0.8: Copier.now.press()          # the key has already pressed it

	func tick(_cat: Cat, dt: float) -> bool:
		time += dt
		return time < 0.05

	func end(cat: Cat) -> void: if cat.mode == Cat.Mode.GROUND and cat.wish.length() < 0.3: cat.acts.rest = _rest


## Is the cat on the glass?
func has_cat() -> bool:
	var cat := World.cat as Cat
	if cat == null or cat.mode == Cat.Mode.CARRIED: return false
	var q := to_local(cat.global_position)
	return absf(q.x) < 0.26 and absf(q.z) < 0.22 and q.y > 0.12 and q.y < 0.42


func press() -> void:
	if storm > 0 or World.state != &"playing": return
	Sfx.play(&"mouse_click", to_global(Vector3(0.16, 0.22, 0.15)), 6.0)
	_presses = _presses.filter(func(t: float) -> bool: return _clock - t < AGAIN)
	_presses.append(_clock)
	if _queue < 3: _queue += 1


## Every press counts and counts at once, also three in half a second. (The cat takes a moment to begin with something, and a second press would end it.)
func _key() -> void:
	var cat := World.cat as Cat
	if storm > 0 or cat.mode != Cat.Mode.GROUND or cat.locked or cat.holding or not has_cat(): return
	var other: Variant = (cat.get_node(^"Use") as CatUse).best
	if _clock - _by_key > 1.5 and is_instance_valid(other) and not is_same(other, _use): return
	_by_key = _clock
	press()


## It gives up: what was to come does not come.
func stop() -> void:
	storm = 0
	angry = false
	_queue = 0
	_t = -1.0
	_coming.clear()
	_presses.clear()
	_dark()
	Sfx.stop(_hum, 0.15)
	_hum = 0
	if is_instance_valid(_box): _box.position = _home


func _dark() -> void:
	_bar.visible = false
	_light.visible = false


func _physics_process(dt: float) -> void:
	if World.state != &"playing": return
	_clock += dt
	if Input.is_action_just_pressed(&"use"): _key()
	if _t >= 0.0: _scan(dt)
	elif _queue > 0 and storm == 0:
		_queue -= 1
		_begin()
	elif storm == 0: _watch_limp(dt)
	for c: Array in _coming: c[0] -= dt
	while not _coming.is_empty() and _coming[0][0] <= 0.0: _out(_coming.pop_front()[1])
	if storm > 0: _storm(dt)


## A cat without bones that lies on the glass has pressed the button with something.
func _watch_limp(dt: float) -> void:
	var cat := World.cat as Cat
	if cat.mode != Cat.Mode.FLOP: _limp = 0.0
	elif _limp >= 0.0 and has_cat():
		_limp += dt
		if _limp > 0.35:
			_limp = -1.0
			press()


func _begin() -> void:
	_t = 0.0
	_was = -1.0
	_copy = CatCopy.new()
	var cat := World.cat as Cat
	_pose = &"limp" if cat.mode == Cat.Mode.FLOP else cat.pose if cat.pose in [&"sit", &"loaf", &"lie", &"sleep"] else &"stand"
	_by = not has_cat()
	_shine()
	Sfx.play(&"copy_scan", global_position + Vector3.UP * 0.15)
	World.noise(global_position, 0.12, &"printer", self)


## The eye has got used to the room: what is a bright light by day would be a searchlight at night.
func _shine() -> void:
	var e := clampf((World.light as HouseLight).exposure if World.light else 1.0, 0.2, 60.0)
	_light.light_energy = GLOW / e
	_glow.albedo_color = Color(2.6, 5.2, 5.6) / e
	_bar.visible = true
	_light.visible = true


func _scan(dt: float) -> void:
	_t += dt
	var u := clampf(_t / TIME, 0.0, 1.0)
	_copy.see(global_transform * Transform3D(Basis.IDENTITY, GLASS), _was, u if u < 1.0 else 2.0)
	_was = u
	var x := (0.5 - u) * 0.36                    # the picture is seen from below, so it goes from right to left
	_bar.position = Vector3(x, GLASS.y - 0.0010, GLASS.z)
	_light.position = Vector3(x, GLASS.y + 0.030, GLASS.z)
	if u < 1.0: return
	_t = -1.0
	_dark()
	var full := _copy.full()
	last = _copy
	last.pose = &"nothing" if full < 0.04 else &"paw" if _by else &"half" if full < 0.42 and _pose in [&"stand", &"sit", &"limp"] else _pose
	last.develop(self)
	_coming.append([OUT, last])
	if _presses.size() >= 3 and _presses.all(func(t: float) -> bool: return _clock - t < AGAIN + 2.0): _start_storm()


func _start_storm() -> void:
	storm = MANY
	angry = false
	_queue = 0
	_presses.clear()
	_next = OUT + 0.35
	_hum = Sfx.loop_at(&"copy_jam", global_position + Vector3.UP * 0.15)
	stormed.emit()


func _storm(dt: float) -> void:
	_box.position = _home + Vector3(randf_range(-1, 1), randf_range(0, 0.8), randf_range(-1, 1)) * 0.0028
	_shine()
	_bar.visible = randf() < 0.6                 # the light has lost its way
	_light.visible = _bar.visible
	_bar.position.x = 0.17 * sin(_clock * 9.0)
	_light.position.x = _bar.position.x
	_next -= dt
	if _next > 0.0: return
	_next = EACH * randf_range(0.7, 1.3) * (0.5 if angry else 1.0)
	storm -= 1
	_out(last, 1.0)
	if storm > 0: return
	_box.position = _home
	_dark()
	World.noise(global_position, 0.35, &"printer", self)
	Toys.trick(&"queue", "Paper jam", 60, global_position + Vector3.UP * 0.3)
	Bus.mischief.emit(&"copies", self, 12, global_position)


## One sheet leaves the slot. wild: 0 it slides out, 1 it flies.
func _out(copy: CatCopy, wild := 0.0) -> void:
	sheets = sheets.filter(func(p: Variant) -> bool: return is_instance_valid(p) and not p.is_queued_for_deletion())
	if sheets.size() >= MOST:
		for p in sheets:
			if p.carried: continue
			sheets.erase(p)
			p.queue_free()
			break
	var turn := randf_range(-0.9, 0.9) * wild
	var x := global_transform * Transform3D(Basis(Vector3.RIGHT, -0.10 - 0.5 * wild * randf()), Vector3(0, 0.100, 0.290))
	var p := copy.sheet(x)
	sheets.append(p)
	made += 1
	var way := global_basis * (Basis(Vector3.UP, turn) * Vector3(0, randf_range(1.6, 3.4) * wild + 0.35, lerpf(0.95, randf_range(2.2, 4.4), wild)))
	p.shove(p.global_position, way * p.mass)
	p.angular_velocity = Vector3(randf_range(-4, 4), randf_range(-5, 5), randf_range(-4, 4)) * wild
	Sfx.play(&"copy_sheet", x.origin, 0.0, randf_range(0.94, 1.1))
	if wild > 0.0: return
	Bus.mischief.emit(&"copy", self, 2, global_position)
	copied.emit(copy)
	if copy.pose == &"nothing": return
	poses[String(copy.pose)] = true
	Toys.trick(&"copy", WORDS.get(copy.pose, "Photocopy"), 25, global_position + Vector3.UP * 0.3)


## Robin has thrown them away.
func tidy() -> void:
	for p: Variant in sheets: Secrets.away(p)
	sheets.clear()


func pack() -> Dictionary: return {"made": made, "poses": poses.keys()}


func unpack(d: Dictionary) -> void:
	stop()
	tidy()
	last = null
	made = int(d.get("made", 0))
	poses = {}
	for k: Variant in d.get("poses", []): poses[str(k)] = true
