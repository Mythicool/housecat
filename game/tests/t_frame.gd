extends "res://tests/t_toys2.gd"
## Does the picture show the joke? Plays the acts with the real keys and looks ten times a second through the camera of the game (package H2).
##   TAG=h2 LINES_MAX=300 bash tools/gd.sh 300 --audio-driver Dummy --fixed-fps 60 --resolution 960x540 -- --auto=t_frame --ui --mind --acts=cloth,towed
## --fixed-fps 60 is needed: the measuring takes time, and with it the game does not notice. --all: a sheet of each act as well (frame_<act>.jpg). Else only the worst moment (frame_worst.jpg).
## How it measures: three small extra views from the place of the camera: everything, everything without the cat (Robin), the cat alone. Where the first two differ, the cat is really seen, with all
## fading, hair and things in front of it. A ray would know nothing of that.
## seen: at least 5 of 12 points of the cat are in the picture, and at least 30 of 100 of its pixels are not covered. fur, robin: share of the picture that they fill.
## Goal: seen 97 (in a short act two pictures may miss, that is 0.2 s), never lost longer than 0.5 s, fur over 30 percent never longer than 0.2 s, no paper on the cat or on a face.

const SMALL := Vector2i(256, 144)
const STEP := 6                  ## pictures between two looks
const BONES := ["head", "jaw", "neck1", "chest", "spine2", "hips", "hand_l", "hand_r", "foot_l", "foot_r", "tail3", "tail7"]
const ACTS := "cloth,soap,toaster,robot,towed,lamp,carpet,chair,box,line,thunder,static,toast,dot,slip,bed,cupboard"

var views: Array[SubViewport] = []
var cams: Array[Camera3D] = []
var rows: Array[Dictionary] = []
var _rest := 0.0                 ## seconds that are not judged, after the test has put the cat somewhere
var _jump_was := Vector3.INF
var _joke: Callable              ## func() -> Node3D: what the joke of this act is about, or null
var _us := 0                   ## microseconds that the script of the camera took, all together
var _us_n := 1


func go() -> void:
	cat = World.cat as Cat
	bot = CatBot.new(self)
	World.set_state(&"playing")
	Bus.trick.connect(func(id: StringName, w: String, _p: int, _at: Vector3) -> void:
		tricks.append(id)
		words_.append(w))
	Bus.cat_launched.connect(func(by: StringName, _v: Vector3) -> void: thrown.append(by))
	World.clock.set_time(float(World.arg("hour", "11.5")))
	_make_views()
	await secs(0.6)
	var worst: Array[Image] = []
	var good := 0
	var list := World.arg("acts", ACTS).split(",")
	for act: String in list:
		tricks.clear()
		words_.clear()
		thrown.clear()
		if cat.mode != Cat.Mode.GROUND:                        # it may still ride what the act before was about
			await press("jump")
			await until(func() -> bool: return cat.mode == Cat.Mode.GROUND, 3.0)
			if RobotVac.now: RobotVac.now.calm()
		_joke = _joke_of(act)
		var going := [true]
		var log_ := {"act": act, "n": 0, "seen": 0, "lost": 0.0, "lost_now": 0.0, "fur": 0.0, "fur_over": 0.0, "fur_now": 0.0, "robin": 0.0, "joke": 0, "joke_n": 0, "whole": 0, "whole_n": 0, "on_cat": 0, "on_face": 0,
			"turn": 0.0, "hop": 0.0, "bad": -1.0, "image": null, "film": [], "where": ""}
		_rest = 0.3
		_watch(going, log_)
		var r: String = await call(StringName("_act_" + act))
		bot.let_go_all()
		await secs(0.5)
		going[0] = false
		await wait(3)
		if Charms.me:
			Charms.me.end_all(&"test")
			Charms.me.unpack({})
		var mouth := cat.get_node_or_null("Mouth") as CatMouth
		if mouth and cat.holding: mouth.drop()
		if log_.image: worst.append(log_.image)
		if World.args.has("all") and not log_.film.is_empty(): paste("frame_" + act, (log_.film as Array[Image]).slice(0, 48), 8)
		if _judge(log_, r): good += 1
	if not worst.is_empty(): paste(World.arg("name", "frame_worst"), worst, 4)
	print("  the camera takes %.2f ms in a picture, the papers %.2f ms" % [_us / 1000.0 / _us_n, (World.ui as Ui).hud.cost_usec / 1000.0 if World.ui else 0.0])
	expect(good >= ceili(list.size() * 0.9), "%d of %d acts are seen" % [good, list.size()])


func _judge(l: Dictionary, r: String) -> bool:
	var n := maxf(l.n, 1.0)
	var ok: bool = r == "" and l.n - l.seen <= maxf(2.0, 0.03 * l.n) and l.lost <= 0.5 and l.fur_over <= 0.2 and l.on_cat <= 1 and l.on_face <= 1
	print("  %s %-9s seen %3d%%  lost %.1f s  fur %2d%% (over %.1f s)  Robin fills %2d%%  joke %s  whole Robin %s  paper: cat %d, face %d  view %3.0f deg/s, hop %.2f m  worst %s  of %d%s" % ["ok  " if ok else "BAD ", l.act, roundi(100 * l.seen / n), l.lost, roundi(100 * l.fur), l.fur_over,
		roundi(100 * l.robin), "-" if l.joke_n == 0 else "%d%%" % roundi(100.0 * l.joke / l.joke_n), "-" if l.whole_n == 0 else "%d%%" % roundi(100.0 * l.whole / l.whole_n), l.on_cat, l.on_face, l.turn, l.hop, l.where, l.n, "" if r == "" else "   (the act: %s)" % r])
	return ok


# =====================================================================  measuring

func _make_views() -> void:
	var plain := Environment.new()
	plain.background_mode = Environment.BG_COLOR
	plain.background_color = Color(1, 0, 1)
	for mask: int in [0xFFFFF, 0xFFFFF & ~World.SEE_CAT, World.SEE_CAT, 0xFFFFF & ~World.SEE_HUMAN]:
		var v := SubViewport.new()
		v.size = SMALL
		v.render_target_update_mode = SubViewport.UPDATE_DISABLED
		v.debug_draw = Viewport.DEBUG_DRAW_UNSHADED
		v.positional_shadow_atlas_size = 0
		add_child(v)
		var c := Camera3D.new()
		c.cull_mask = mask
		c.environment = plain
		c.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		v.add_child(c)
		views.append(v)
		cams.append(c)


## Where two pictures differ: 1 byte for each pixel.
static func _differ(a: Image, b: Image) -> PackedByteArray:
	var x := a.get_data()
	var y := b.get_data()
	var out := PackedByteArray()
	out.resize(SMALL.x * SMALL.y)
	for i in out.size():
		if absi(x[i * 3] - y[i * 3]) + absi(x[i * 3 + 1] - y[i * 3 + 1]) + absi(x[i * 3 + 2] - y[i * 3 + 2]) > 9: out[i] = 1
	return out


func _watch(going: Array, l: Dictionary) -> void:
	var cam := World.cam as CatCamera
	var frame := 0
	var way := cam.global_basis
	var at := cam.global_position
	_jump_was = cat.global_position
	while going[0]:
		await get_tree().process_frame
		await RenderingServer.frame_pre_draw
		var dt := get_process_delta_time()
		if cat.global_position.distance_to(_jump_was) > 0.7: _rest = maxf(_rest, 0.35)             # the test has put it there
		_jump_was = cat.global_position
		_rest -= dt
		_us += cam.cost_usec
		_us_n += 1
		var angle := rad_to_deg(way.get_rotation_quaternion().angle_to(cam.global_basis.get_rotation_quaternion()))
		if _rest <= 0.0:
			if cam._quiet > 0.1: l.turn = maxf(l.turn, angle / dt)
			l.hop = maxf(l.hop, (cam.global_position - at).length())
		way = cam.global_basis
		at = cam.global_position
		frame += 1
		if frame % STEP: continue
		for i in 4:
			cams[i].global_transform = cam.global_transform
			cams[i].fov = cam.fov
			cams[i].near = cam.near
			cams[i].far = 60.0
			views[i].render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		if _rest > 0.0: continue
		_look_at_it(l, STEP * dt)


func _look_at_it(l: Dictionary, dt: float) -> void:
	var cam := World.cam as CatCamera
	var im: Array[Image] = []
	for v in views:
		var i := v.get_texture().get_image()
		i.convert(Image.FORMAT_RGB8)
		im.append(i)
	var mine := _differ(im[0], im[1])
	var hers := _differ(im[0], im[3])
	var alone := 0
	var whole := im[2].get_data()
	for i in SMALL.x * SMALL.y: if whole[i * 3] < 250 or whole[i * 3 + 1] > 6 or whole[i * 3 + 2] < 250: alone += 1
	var free := mine.count(1)
	var big := SMALL.x * SMALL.y
	var body: Node3D = cat.get_meta("body")
	var inside := 0
	for b: String in BONES: if _in(cam, body.skel.global_transform * body.skel.get_bone_global_pose(body.skel.find_bone(b)).origin): inside += 1
	var seen := inside >= 5 and free > 24 and free > alone * 0.3
	l.n += 1
	if seen: l.seen += 1
	l.lost_now = 0.0 if seen else l.lost_now + dt
	l.lost = maxf(l.lost, l.lost_now)
	var fur := float(free) / big
	l.fur = maxf(l.fur, fur)
	l.fur_now = l.fur_now + dt if fur > 0.3 else 0.0
	l.fur_over = maxf(l.fur_over, l.fur_now)
	l.robin = maxf(l.robin, float(hers.count(1)) / big)
	# papers
	var rects := papers()
	var hidden := 0
	for y in SMALL.y: for x in SMALL.x:
		if mine[y * SMALL.x + x] and _under(rects, Vector2(x, y)): hidden += 1
	var on_cat := free > 24 and hidden > free * 0.12
	if on_cat: l.on_cat += 1
	var h := World.human as Human
	var on_face := false
	var all := false
	if h:
		var s: Skeleton3D = h.body.skel
		var face := s.global_transform * s.get_bone_global_pose(s.find_bone("head")).origin + Vector3.UP * 0.05
		if _in(cam, face) and cam.global_position.distance_to(face) < 6.0:
			var p := cam.unproject_position(face) / Vector2(get_viewport().get_visible_rect().size) * Vector2(SMALL)
			var i := clampi(int(p.y), 0, SMALL.y - 1) * SMALL.x + clampi(int(p.x), 0, SMALL.x - 1)
			on_face = hers[i] == 1 and _under(rects, p)
		if on_face: l.on_face += 1
		all = _in(cam, face + Vector3.UP * 0.1) and _in(cam, h.global_position)
	if _joke.is_valid():
		var j: Variant = _joke.call()
		if j == h and h != null:
			l.whole_n += 1
			if all: l.whole += 1
		if j is Node3D:
			l.joke_n += 1
			var to: Vector3 = (j as Node3D).global_position + Vector3.UP * (0.9 if j == h else 0.08)
			if j == h:
				if hers.count(1) > big * 0.004: l.joke += 1
			elif _in(cam, to) and _clear(cam.global_position, to, j): l.joke += 1
	var pic := get_viewport().get_texture().get_image()
	pic.convert(Image.FORMAT_RGB8)
	pic.resize(480, 270, Image.INTERPOLATE_BILINEAR)
	var bad := (0.0 if seen else 1.0) + maxf(fur - 0.3, 0.0) + (0.6 if on_cat else 0.0) + (0.6 if on_face else 0.0) + (1.0 - float(free) / maxf(alone, 1.0)) * 0.1
	if bad > l.bad:
		l.bad = bad
		l.image = pic
		l.where = "%s mode %d points %d free %d/%d%s%s" % [cat.global_position.snappedf(0.1), cat.mode, inside, free, alone, " PAPER ON CAT" if on_cat else "", " PAPER ON FACE" if on_face else ""]
	if not seen and World.args.has("why"):
		var hits := []
		for p in cam.places():
			var h2 := cat.ray(cam.global_position, p, World.SOLID | World.L_CAMERA | World.L_PROPS | World.L_HUMAN)
			hits.append("-" if h2.is_empty() else "%s/%s at %s" % [(h2.collider as Node).get_parent().name, (h2.collider as Node).name, (h2.position as Vector3).snappedf(0.01)])
		print("      lost: picture %d eye %s cat %s boom %.2f hard %.2f climb %.2f trouble %.2f search %d hold %.2f to %.2f quiet %.1f roof %.2f points %d free %d/%d  %s" % [l.n, cam.global_position.snappedf(0.01), cam.places(), cam._boom, cam._hard, cam._climb, cam._trouble, cam._search, cam._hold, cam._to_yaw, cam._quiet, cat.roof, inside, free, alone, hits])
	if World.args.has("all"):
		var small := pic.duplicate() as Image
		small.resize(240, 135, Image.INTERPOLATE_BILINEAR)
		if not seen: small.fill_rect(Rect2i(0, 0, 240, 4), Color.RED)
		if on_cat or on_face: small.fill_rect(Rect2i(0, 4, 240, 4), Color.YELLOW)
		if (l.film as Array).is_empty(): l.film = [] as Array[Image]
		if int(l.n) % int(World.arg("every", "2")) == 0: l.film.append(small)


func _in(cam: Camera3D, p: Vector3) -> bool:
	if cam.is_position_behind(p): return false
	var s := get_viewport().get_visible_rect()
	return s.grow(-s.size.y * 0.01).has_point(cam.unproject_position(p))


func _clear(a: Vector3, b: Vector3, what: Node3D) -> bool:
	var h := cat.ray(a, b, World.SOLID | World.L_PROPS)
	return h.is_empty() or h.collider == what or what.is_ancestor_of(h.collider) or (h.position as Vector3).distance_to(b) < 0.25


## All papers that lie on the screen now, as places in the small picture. Bare words count too, but not over the cat: they have no ground.
func papers() -> Array:
	var out := []
	var ui := World.ui as Ui
	if ui == null: return out
	for p: Paper in ui.root.find_children("*", "Control", true, false).filter(func(c: Node) -> bool: return c is Paper):
		if p.kind == Paper.RING or p.kind == Paper.KEY or p.get_parent() is Paper or not p.is_visible_in_tree(): continue
		var a := 1.0
		var n: Node = p
		while n is Control:
			a *= (n as Control).modulate.a
			n = n.get_parent()
		if a < 0.3: continue
		out.append([p.get_global_transform().affine_inverse(), p.size])
	return out


func _under(rects: Array, small: Vector2) -> bool:
	var p := (small + Vector2(0.5, 0.5)) / Vector2(SMALL) * get_viewport().get_visible_rect().size
	for r: Array in rects: if Rect2(Vector2.ZERO, r[1]).has_point((r[0] as Transform2D) * p): return true
	return false


# =====================================================================  the other acts

func _joke_of(act: String) -> Callable:
	match act:
		"robot", "towed": return func() -> Node3D: return RobotVac.now
		"toaster": return func() -> Node3D: return Toaster.now if thrown.is_empty() else null
		"chair": return func() -> Node3D: return SwivelChair.now if thrown.is_empty() else null
		"box": return func() -> Node3D: return Sled.all.filter(func(q: Sled) -> bool: return q.title == "moving box")[0]
		"thunder", "slip", "dot": return func() -> Node3D: return World.human
	return Callable()


## The cat paddles in the box into Robin's heels, from close by and from far away: a word, then a fall. Not in the list, --acts=heels.
func _act_heels() -> String:
	var b: Sled = Sled.all.filter(func(q: Sled) -> bool: return q.title == "moving box")[0]
	var said := []
	Bus.human_said.connect(func(w: String, _m: StringName, _p: Vector3) -> void: said.append(w))
	var slips := []
	Bus.human_slipped.connect(func(c: StringName, _d: Array, _p: Vector3) -> void: slips.append(c))
	var words := 0
	for far_: float in [0.62, 0.63]:                    # the first time only one short stroke
		_rest = 99.0
		b._throw_off()
		var h := await _calm_robin(Vector3(-3.4, 0.0, 0.2 - far_), 0.0)
		b._put(Transform3D(Basis.IDENTITY, Vector3(-3.4, 0.0, 0.2)))
		await stand(Vector3(-3.4, 0.02, 0.2), 0.0, 0.2)
		b.mount(cat)
		_rest = 0.0
		said.clear()
		h.mind.set_physics_process(true)
		b.wake()
		if far_ < 0.625: b.linear_velocity = Vector3(0, 0, -0.95)
		else: hold("forward")
		var fast := [0.0]
		await until(func() -> bool:
			fast[0] = maxf(fast[0], b.linear_velocity.length())
			return not said.is_empty() or not slips.is_empty(), 2.5)
		release("forward")
		await secs(1.6)
		print("    from %.1f m, at most %.1f m/s: said %s, slips %s" % [far_, fast[0], said, slips])
		if not said.is_empty(): words += 1
	b._throw_off()
	return "" if words > 0 and slips.has(&"sled") else "no word or no fall"


## In the box from close by, then paddle until it bumps into Robin.
func _act_box() -> String:
	var b: Sled = Sled.all.filter(func(q: Sled) -> bool: return q.title == "moving box")[0]
	b._throw_off()
	_rest = 99.0
	await _calm_robin(Vector3(-3.4, 0.0, -1.9), 0.0)
	b._put(Transform3D(Basis.IDENTITY, Vector3(-3.4, 0, 0.2)))
	await stand(Vector3(-3.4, 0.02, 0.86), 0.0)
	_rest = 0.0
	await press("use")
	if not await until(func() -> bool: return b.rider == cat, 2.0): return "not in it"
	(World.human as Human).mind.set_physics_process(true)
	hold("forward")
	await secs(3.4)
	release("forward")
	await secs(1.6)
	return "" if tricks.has(&"sled") else "no ride"


func _wear(id: String) -> void:
	Charms.me.unpack({"bells": LostBells.LIST.map(func(b: Array) -> String: return b[0]), "worn": [id]})
	Charms.me.all[StringName(id)].rest = 0.0


## Robin stands there and looks at the cat, the cat stands before them.
func _with_robin(far := 1.7) -> Human:
	_rest = 99.0                                 # Robin may still sit on the floor from the act before, that is no picture
	var h := await _calm_robin(Vector3(-2.2, 0.0, 1.0 - far), PI)
	await stand(Vector3(-2.2, 0.02, 1.0), 0.0)
	_rest = 0.0
	return h


func _act_thunder() -> String:
	await _with_robin()
	_wear("thunder")
	await secs(0.3)
	await press("charm")
	await secs(1.8)
	return ""


func _act_static() -> String:
	await _with_robin()
	_wear("static")
	for i in 7: Props.make([&"sock", &"paper", &"mug", &"ball", &"letter", &"feather", &"toy_mouse"][i], Transform3D(Basis.IDENTITY, Vector3(-3.0 + 0.22 * i, 0.03, 0.25 - 0.2 * (i % 2))), {}, true)
	await secs(0.2)
	await press("charm")
	await secs(0.5)
	hold("forward")
	await secs(1.0)
	release("forward")
	await press("charm")
	await secs(1.0)
	return ""


func _act_toast() -> String:
	await _with_robin(2.6)
	_wear("toast")
	await press("charm")
	await secs(0.8)
	hold("forward")
	await secs(1.2)
	release("forward")
	await press("flop")
	await secs(1.0)
	await press("jump")
	return ""


func _act_dot() -> String:
	var h := await _with_robin()
	h.mind.set_physics_process(true)
	_wear("dot")
	await press("charm")
	for p: Vector3 in [Vector3(-2.6, 0.0, 0.3), Vector3(-3.4, 0.0, 0.6), Vector3(-3.0, 0.0, -0.3), Vector3(-2.0, 0.0, -0.6)]:
		await bot.look_at(p)
		await secs(1.1)
	return ""


func _act_slip() -> String:
	var h := await _with_robin(1.3)
	h.fall._last_at = -1000.0
	if not h.slip(&"sled", Vector3(0, 0, -1.4)): return "Robin does not slip"
	await secs(2.4)
	return ""


## Lies down below something and stays there. What the player does then: nothing.
func _hide(at: Vector3) -> String:
	if at == Vector3.INF: return "no place found"
	await stand(at, 0.0)
	_rest = 1.3                                  # a second of patience for somebody who stands on their paws
	await secs(3.6)
	return ""


func _act_bed() -> String: return await _hide(_hole(Plan.ROOMS[&"bedroom"], 0.0, 0.02, 0.17, 0.30, 0))
func _act_cupboard() -> String: return await _hide(_hole(Plan.ROOMS[&"kitchen"], 0.05, 1.6, 0.25, 0.7, 5))


## A place in this room with a floor between low and high, a roof so high above it, and so many walls round it (of 8).
func _hole(room: Rect2, low: float, high: float, roof: float, most: float, walls: int) -> Vector3:
	var best := Vector3.INF
	var much := -1
	for iy in 12:
		var from := lerpf(low, high, iy / 11.0) + 0.12
		var x := room.position.x + 0.2
		while x < room.end.x:
			var z := room.position.y + 0.2
			while z < room.end.y:
				var down := cat.ray(Vector3(x, from, z), Vector3(x, from - 0.14, z), World.SOLID)
				var up := cat.ray(Vector3(x, from, z), Vector3(x, from + most, z), World.SOLID)
				if not down.is_empty() and not up.is_empty() and up.position.y - down.position.y > roof and (down.normal as Vector3).y > 0.9:
					var n := 0
					var close := false
					for i in 8:
						var h := cat.ray(down.position + Vector3.UP * 0.1, down.position + Vector3.UP * 0.1 + Vector3.FORWARD.rotated(Vector3.UP, i * PI / 4.0) * 0.6, World.SOLID)
						if h.is_empty(): continue
						n += 1
						if (h.position as Vector3).distance_to(down.position + Vector3.UP * 0.1) < 0.13: close = true
					if not close and n >= walls and n < 8 and n > much:
						much = n
						best = down.position + Vector3.UP * 0.01
				z += 0.15
			x += 0.15
	print("    place %s with %d walls" % [best, much])
	return best
