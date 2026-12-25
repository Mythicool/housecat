class_name Photograph
extends Node
## One nice photograph. Once a day, in good light, Robin leans the telephone against something, runs round, squats beside the cat and smiles. Ten seconds. What happens in the tenth second is on the picture,
## whatever it is, also when Robin has run away meanwhile or the telephone has been knocked over. It hangs framed in the hall from then on: six places, the newest takes the place of the oldest.
##   Photograph.me.set_up(phone, eye)     the clock runs from now on      taken(what)   Bus-like signal: what is on it: say_fish bomb nobody floor      photos   [{day, what, jpg}] in the saved life

signal taken(what: StringName)

const SECONDS := 10.0
const SIZE := Vector2i(480, 360)
const MOST := 6
const HOURS := [9.5, 15.6]                       ## daylight in every room
const WALL := Transform3D(Basis(Vector3(0, 0, -1), Vector3.UP, Vector3(1, 0, 0)), Vector3(0.4, 1.28, 0.02))          ## the free wall between the hall and the arch to the living room. +z comes out of it
const FRAME := Vector2(0.285, 0.225)
const SIT: Array[StringName] = [&"sit", &"loaf", &"lie"]
const START := ["PHOTO! You and ME. SIT.", "ONE NICE PHOTO. Only ONE.", "SMILE. We both SMILE. TEN SECONDS."]
const POSE := ["And... CHEESE.", "Say FISH.", "SMILE. SMILE!"]
const LOOK := {
	&"say_fish": ["Oh. OH. That is... BEAUTIFUL.", "LOOK at us. We are BEAUTIFUL."],
	&"bomb": ["That is... THE BEST ONE WE HAVE.", "WHY. WHY are you like THIS.", "One NICE photo. ONE."],
	&"nobody": ["And where is the CAT?", "This is ME. ALONE. SMILING."],
	&"floor": ["That is the FLOOR.", "A NICE photo of... the FLOOR."],
}

static var me: Photograph

var photos: Array = []
var day := 0                     ## of the last photograph
var phone: Prop
var left := -1.0                 ## seconds until it clicks, -1 = it does not
var last: StringName = &""
var _beep := 0
var _next := 0.0
var _calm := 0.0
var _view: SubViewport
var _cam: Camera3D
var _light: OmniLight3D
var _frames: Array[Node3D] = []
var _to_hang := false
var _gone := 0.0
var _busy := false


static func steps() -> Array:
	return [
		{"at": 718, "name": "Charging the telephone", "run": func() -> void:
			if World.cat == null or World.props == null or Social.me == null: return
			HumanMind.add_scene(&"nice_photo", _scene)
			Social.me.add_child(Photograph.new())},
		{"at": 798, "name": "Trying the camera", "run": func() -> void: if me: await me.warm_up()}]


func _init() -> void:
	name = "Photograph"
	me = self


func _ready() -> void:
	Social.keep("photo", self)
	_view = SubViewport.new()
	_view.size = SIZE
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_view.positional_shadow_atlas_size = 2048
	_view.use_debanding = true
	add_child(_view)
	_cam = Camera3D.new()
	_cam.fov = 58.0
	_cam.near = 0.04
	_cam.far = 60.0
	_view.add_child(_cam)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.98, 0.94)
	_light.omni_range = 4.5
	_light.shadow_enabled = false
	_light.visible = false
	add_child(_light)


func _exit_tree() -> void:
	if me == self: me = null


## One picture behind the loading screen, or the first one of the game would be late.
func warm_up() -> void:
	if World.cam == null: return
	_view.msaa_3d = get_viewport().msaa_3d
	_cam.global_transform = World.cam.global_transform
	await _click(0.0)


# --- the saved life ---

func pack() -> Dictionary: return {"photos": photos, "day": day if left < 0.0 and not _busy else 0}          # saved while it counts: Robin tries it once more


func unpack(d: Dictionary) -> void:
	photos = d.get("photos", [])
	day = int(d.get("day", 0))
	left = -1.0
	_away()
	_hang()


# --- is this a good moment? ---

func _physics_process(dt: float) -> void:
	if left >= 0.0: _count(dt)
	elif phone: _tidy(dt)
	_next -= dt
	if _next > 0.0 or World.state != &"playing": return
	_next = 0.7
	if _to_hang and _wall_unseen(): _hang()
	if left < 0.0 and phone == null: _look_for_light(0.7)


func _today() -> int: return World.clock.day if World.clock else 1


func _look_for_light(dt: float) -> void:
	var r := World.human as Human
	var c := World.cat as Cat
	if r == null or r.mind == null or day == _today() or World.clock.hour < HOURS[0] or World.clock.hour > HOURS[1] or World.clock.speed > 2.5: return
	var m := r.mind
	var fits: bool = m.senses.seen and c.mode == Cat.Mode.GROUND and absf(c.speed) < 0.1 and c.pose != &"sleep" and r.motion.posture in [&"stand", &"sit"] and m.love > 0.4 and m.patience > 0.4 and (m.scene == null or m.scene.level == HumanMind.DAY) \
			and not (m.scene and m.scene.id in HumanMind.FIRM) and (m.row < 0 or m.free_for() > 0.3) and c.global_position.distance_to(r.global_position) < 4.0 and r.held("l") == null and r.held("r") == null
	_calm = _calm + dt if fits else 0.0
	if _calm < 2.0: return
	_calm = 0.0
	if find_stand(c).is_empty(): return
	m.want(&"nice_photo", HumanMind.SMALL, c, 3.0)


## Something that stands high enough, and a telephone can lean on it: [Prop, Transform3D of the telephone]. The one with the best view of the cat.
func find_stand(c: Cat) -> Array:
	var best := []
	var top := -INF
	var to := c.global_position + Vector3.UP * 0.18
	for p: Variant in Props.all:
		if not is_instance_valid(p) or not (p as Prop).rests() or p.look.box.size.y < 0.08 or p.is_toy or p.kind == &"phone": continue
		var b := p as Prop
		var y := b.global_position.y
		if y < 0.35 or y > 1.25 or b.global_basis.y.y < 0.95: continue
		var way := to - b.center()
		way.y = 0.0
		var far := way.length()
		if far < 1.2 or far > 3.0: continue
		way /= far
		var half := maxf(b.look.box.size.x, b.look.box.size.z) * 0.5
		var foot := b.global_position + way * (half + 0.035)
		var h := World.ray(foot + Vector3.UP * 0.10, foot + Vector3.DOWN * 0.05, World.L_WORLD | World.L_FURNITURE)
		if h.is_empty() or (h.normal as Vector3).y < 0.95: continue
		foot = h.position
		var free := true
		for o in Props.near(foot + Vector3.UP * 0.05, 0.075): if o != b: free = false
		if not free: continue
		var eye := foot + Vector3.UP * 0.12 + way * 0.03
		var hit := World.ray(eye, to, World.L_WORLD | World.L_FURNITURE | World.L_PROPS)
		if not hit.is_empty() and (hit.position as Vector3).distance_to(to) > 0.15: continue
		var score := (1.0 if b.kind == &"vase" else 0.0) - absf(far - 1.9) - b.global_position.distance_to((World.human as Human).global_position) * 0.15
		if score <= top: continue
		top = score
		# the glass looks back at Robin and the lens at the cat: +y of the telephone is its glass, -z its upper end. With +z up it stood on its head, mirrored, and every photo was one of the floor
		best = [b, Transform3D(Basis(way.cross(Vector3.UP).normalized(), -way, Vector3.DOWN).orthonormalized(), foot + Vector3.UP * 0.075)]
	return best


# --- ten seconds ---

## The telephone stands there. From now on nobody can stop it.
func set_up(at: Transform3D) -> void:
	_away()
	phone = Props.make(&"phone", at, {"title": "phone that takes a photo"})
	phone.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	phone.freeze = true
	left = SECONDS
	_beep = 0
	day = _today()
	Sfx.play(&"ui_tick", at.origin)


## Where the lens looks from. A telephone that lies on its back sees the ceiling, one on its glass the floor.
func eye() -> Transform3D:
	var up := -phone.global_basis.z
	var way := -phone.global_basis.y
	if absf(way.y) > 0.98: up = phone.global_basis.x
	return Transform3D(Basis.looking_at(way, up), phone.global_transform * Vector3(0, 0, -0.055) + way * 0.012)


func _count(dt: float) -> void:
	if not is_instance_valid(phone) or phone.is_queued_for_deletion():
		left = -1.0
		phone = null
		return
	if World.state != &"playing": return
	left -= dt
	var n := int(ceil(SECONDS - left)) if left > 3.0 else int(SECONDS - 3.0 + (3.0 - left) * 2.5)
	if n > _beep:
		_beep = n
		Sfx.play(&"dot_blip", phone.global_position, 2.0, 1.0 if left > 3.0 else 1.35)
		_light.global_position = eye().origin
		_light.light_energy = 0.25
		_light.visible = true
		get_tree().create_timer(0.07).timeout.connect(func() -> void: _light.visible = false)
	if left > 0.0: return
	left = -1.0
	_shoot()


func _shoot() -> void:
	var at := eye()
	_view.msaa_3d = get_viewport().msaa_3d
	_cam.global_transform = at
	last = judge(at)
	Sfx.play(&"camera", at.origin, 8.0)
	World.noise(at.origin, 0.15, &"camera", phone)
	var where := (World.cat as Cat).global_position
	match last:
		&"say_fish":
			Bus.trick.emit(&"photo", "Say fish", 30, where)
			Bus.cute.emit(&"photo", where, 0.5)
		&"bomb": Bus.trick.emit(&"photo", "Photobomb", 60, where)
		&"floor": Bus.trick.emit(&"photo", "Artistic angle", 60, at.origin)
		_: Bus.trick.emit(&"photo", "Portrait without cat", 25, at.origin)
	Bus.moment.emit(0.5, where)
	var picture := await _click(1.6)
	if me != self: return
	if picture:
		photos.append({"day": _today(), "what": String(last), "jpg": Marshalls.raw_to_base64(picture.save_jpg_to_buffer(0.86))})
		while photos.size() > MOST: photos.pop_front()
		_to_hang = true
	taken.emit(last)


## The flash, and the picture of this moment.
func _click(bright: float) -> Image:
	if _busy: return null
	_busy = true
	if World.cam and World.cam.attributes: _cam.attributes = World.cam.attributes
	_cam.reset_physics_interpolation()
	_cam.make_current()
	if bright > 0.0:
		_light.global_position = _cam.global_position
		_light.light_energy = bright
		_light.visible = true
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	await World.drawn()
	if not is_inside_tree(): return null
	await World.drawn()
	_light.visible = false
	_busy = false
	var i := _view.get_texture().get_image() if DisplayServer.get_name() != "headless" else null
	if i: i.convert(Image.FORMAT_RGB8)
	return i


## What is on it? say_fish: the cat sits and looks into the lens. bomb: the cat does anything else in it. nobody: no cat. floor: the telephone does not stand any more.
func judge(at: Transform3D) -> StringName:
	var c := World.cat as Cat
	if absf(at.basis.z.y) > 0.6 or at.basis.y.y < 0.6: return &"floor"
	var mid := c.global_position + Vector3.UP * 0.15
	var p := at.affine_inverse() * mid
	var wide := tan(deg_to_rad(58.0) * 0.5)
	if p.z > -0.05 or absf(p.y) > -p.z * wide * 1.1 or absf(p.x) > -p.z * wide * 1.43: return &"nobody"
	var seen := false
	for y: float in [0.10, 0.24]:
		if World.ray(at.origin, c.global_position + Vector3.UP * y, World.L_WORLD | World.L_FURNITURE, [phone.get_rid()] as Array[RID]).is_empty(): seen = true
	if not seen: return &"nobody"
	var to := at.origin - c.global_position
	to.y = 0.0
	var good: bool = c.mode == Cat.Mode.GROUND and c.pose in SIT and absf(c.speed) < 0.05 and (-c.global_basis.z).dot(to.normalized()) > 0.72 and at.origin.distance_to(mid) > 0.6
	return &"say_fish" if good else &"bomb"


func _talking() -> bool:
	var r := World.human as Human
	return r != null and r.mind != null and r.mind.scene != null and r.mind.scene.id == &"nice_photo"


## Nobody has come to fetch it: it goes when nobody looks.
func _tidy(dt: float) -> void:
	if not is_instance_valid(phone) or phone.is_queued_for_deletion():
		phone = null
		return
	if _busy or _talking(): return
	_gone += dt
	if _gone < 1.0: return
	_gone = 0.0
	var r := World.human as Human
	if phone.carried: phone = null               # somebody has it: from now on it is a telephone like any other
	elif r and r.mind and r.mind.unseen(phone.global_position): _away()


func _away() -> void:
	if is_instance_valid(phone): Secrets.away(phone)
	phone = null


# --- the wall in the hall ---

func _wall_unseen() -> bool:
	var r := World.human as Human
	return r == null or r.mind == null or r.mind.unseen(WALL.origin + WALL.basis.z * 0.1)


func _hang() -> void:
	_to_hang = false
	for f in _frames: if is_instance_valid(f): f.queue_free()
	_frames.clear()
	for i in photos.size():
		var img := Image.new()
		if img.load_jpg_from_buffer(Marshalls.base64_to_raw(str(photos[i].get("jpg", "")))) != OK: continue
		img.generate_mipmaps()
		var at := WALL * Kit.put(-0.36 + 0.36 * (i % 3), 0.15 - 0.30 * floorf(i / 3.0), 0.0, 0.0, 0.0, [0.0, -1.2, 0.8, 1.5, 0.0, -2.0][i % 6])
		_frames.append(_frame(img, at, i))


func _frame(img: Image, at: Transform3D, i: int) -> Node3D:
	var n := Node3D.new()
	n.name = "Photo%d" % i
	n.transform = at
	World.stage.add_child(n)
	var k := Kit.new()
	var wood := Mats.of(["walnut", "birch", "oak"][i % 3])
	var w := FRAME.x
	var h := FRAME.y
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.016, h, 0.020), Vector3(s * (w * 0.5 - 0.008), 0, 0.010), wood)
		k.box(Vector3(w - 0.032, 0.016, 0.020), Vector3(0, s * (h * 0.5 - 0.008), 0.010), wood)
	k.box(Vector3(w - 0.03, h - 0.03, 0.003), Vector3(0, 0, 0.004), Mats.of("paper", Color(0.95, 0.94, 0.90)), 0.0)
	k.build(n, "Frame")
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.roughness = 0.35
	m.metallic_specular = 0.4
	var q := QuadMesh.new()
	q.size = Vector2(w - 0.056, h - 0.056)
	q.material = m
	var p := MeshInstance3D.new()
	p.mesh = q
	p.position = Vector3(0, 0, 0.0065)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(p)
	return n


# --- Robin ---

static func _scene(s: MindScene) -> void: if me: await me._play(s)


func _play(s: MindScene) -> void:
	s.most = 55.0
	var r := s.human
	var c := World.cat as Cat
	var where := find_stand(c)
	if where.is_empty(): return
	var by := where[0] as Prop
	s.tell(&"photo")
	s.mood(&"happy")
	s.look(c)
	Social.tell(s, START[photos.size() % START.size()], &"happy", false)
	if not await s.near(by.global_position, 0.62) or s.over: return
	where = find_stand(c)                        # the cat has moved a little
	if where.is_empty(): return
	var at := where[1] as Transform3D
	s.mind.things.give(&"phone", 1)
	s.look(at.origin)
	r.reach("r", at.origin, &"side")
	await s.wait(0.95)
	if s.over: return
	s.mind.things.give(&"", 1)
	set_up(at)
	r.let_go("r")
	await s.wait(0.25)
	# round the table, beside the cat
	var place: Variant = beside(c, at.origin)
	if place != null: await s.go(place, &"chase")
	if s.over: return
	if phone: await s.face(phone.global_position)
	r.crouch(6.0, 0.86)
	if phone: s.look(phone)
	s.mood(&"happy")
	if left > 1.5: Social.tell(s, POSE.pick_random(), &"happy", false)
	await s.until(func() -> bool: return left < 0.0 and not _busy, SECONDS + 1.0)
	await s.wait(0.5)
	if s.over or not is_instance_valid(phone): return
	# and now let us see it
	await s.order(r.crouch.bind(0.0, 0.0), 2.0)
	if s.over or not is_instance_valid(phone): return
	if phone.freeze: phone.freeze = false
	if await s.order(r.pick_up.bind(phone, "r"), 16.0) and not s.over:
		r.hands.follow(1, r, Vector3(0.10, 1.28, -0.34), &"up", 0.5)
		s.look(phone)
		s.mood(&"rest")
		await s.wait(1.5)                        # nothing moves in Robin's face
		s.mood(&"happy" if last == &"say_fish" else &"oh")
		await Social.tell(s, (LOOK[last] as Array).pick_random(), &"baby_talk" if last == &"say_fish" else &"surprised")
		if last == &"say_fish": s.mind.gain(0.06)
		elif not s.over: await s.play(&"laugh", 1.6)
	var p := phone
	phone = null
	if is_instance_valid(p):                     # into the pocket
		if r.hands.side_of(p) >= 0:
			r.hands.take_up(1)
			await s.wait(0.5)
		Secrets.away(p)


## A place on the floor beside the cat, so that both are on the picture. Transform3D or null.
func beside(c: Cat, lens: Vector3) -> Variant:
	var r := World.human as Human
	var to := (lens - c.global_position) * Vector3(1, 0, 1)
	to = to.normalized()
	var best: Variant = null
	var top := -INF
	for ring: float in [0.48, 0.62, 0.78]:
		for k in 16:
			var way := to.rotated(Vector3.UP, TAU * k / 16.0)
			var q := Vector3(c.global_position.x, 0.0, c.global_position.z) + way * ring
			if r.map == null or not r.map.can_stand(q) or way.dot(to) > 0.45: continue
			if not World.ray(lens, q + Vector3.UP * 0.7, World.L_WORLD | World.L_FURNITURE, [phone.get_rid()] as Array[RID] if phone else [] as Array[RID]).is_empty(): continue
			var score := -absf(way.dot(to) + 0.15) - ring
			if score > top:
				top = score
				best = Transform3D(Basis.looking_at((lens - q) * Vector3(1, 0, 1)), q)
	return best
