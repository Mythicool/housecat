class_name CatCamera
extends Camera3D
## The eye of the player: low and close behind the cat, so the house looks huge. The key "view" switches to the eyes of the cat.
##
## It moves in _process and follows the smooth place of the cat between two physics ticks. So nothing trembles at 60, 120 or 144 pictures per second.
## A ball is moved from the cat to the eye. Walls and furniture stop the ball, so the eye never ends up inside of them.
## Three things help the picture to show what is funny, and none of them works against a hand on the mouse (package H2, measured by tests/t_frame.gd):
##   _find_a_view: something hides the cat, or there is no room behind it: the eye goes round to the side from where the cat is seen best.
##   _taste: some states look better from farther away or from above (limp, on the chair, at the toaster).
##   look_also(who): the joke happens to somebody else, so the eye goes back and up a little until both are in the picture from head to feet. Off when "camera shake" is 0.

const NEAR := 0.03
const BALL := 0.06               ## free space around the eye. The corners of the near plane are 0.047 away
const FAR_BACK := 1.1            ## metres behind the cat
const MOUSE := 0.0024            ## radians per pixel
const STICK := 2.9               ## radians per second
const HIGHEST := -0.9            ## looks up at the ceiling
const LOWEST := 1.15             ## looks down on the back of the cat
const RESTING := 0.2             ## usual pitch
const OVER := -0.13              ## the middle of the picture is this much above the cat, so you see where you go
const MONSTERA := Vector3(-2.92, 0.0, 4.66)      ## the big plant of the living room. Leaves stop no ball and no ray, but they hide a cat
const CRAMPED := 0.45            ## metres, with less room the eye looks for another place
const PATIENCE := 0.4            ## seconds that a thin thing (a table leg) may stand in front of the cat
const SOON := 0.22               ## seconds that the eye looks ahead for walls
const EYE := Vector3(0.0, 0.245, -0.19)      ## the eyes of the standing cat
const VIEWS := 12                ## sides that are tried in a search, each from three heights
const HEIGHTS := [0.10, 0.42, 0.9]
const FASTEST := 3.2             ## radians per second when the eye goes round by itself
const AT_MOST := 0.21            ## 12 degrees: so far the view turns for somebody else
const REACTIONS := [&"scold", &"laugh", &"chase", &"shoo", &"lights_out", &"scold_robot", &"too_heavy"]
const BACK := 0.75               ## and so many metres it goes back

var cat: Cat
var yaw := 0.0
var pitch := RESTING             ## positive = looks down
var eyes := false                ## through the eyes of the cat
var cost_usec := 0
var _mouse := Vector2.ZERO
var _trouble := 0.0              ## seconds that something hides the cat or that the eye has no room
var _search := -1                ## the next view that is tried, -1 = nothing is searched
var _found := [0.0, 0.0, 0.0]    ## the best so far: how good, yaw, pitch
var _to_yaw := INF               ## the eye is on its way to this side
var _to_pitch := 0.0
var _to_time := 0.0
var _swing := 0.0                ## radians per second
var _peek := 0.0                 ## 1 = it looks in from outside: under a bed, into a cupboard
var _lies := 0.0                 ## seconds that the cat sits or lies there
var _stuck := 0.0                ## seconds on the way to a side without seeing the cat
var _borrowed := false           ## the height of the view was changed for a better look, and goes back when the cat walks on
var _hold := 0.0                 ## seconds that a found side stays without a new search
var _spots: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]      ## head, back and hips, where they really are
var _bones: Array[int] = []
var _coats: Array[ShaderMaterial] = []
var _taste_far := 0.0            ## metres farther away, and steeper, see _taste
var _taste_steep := 0.0
var _taste_yaw := INF
var _star: Node3D                ## who the joke happens to
var _star_time := 0.0
var _star_last := -99.0
var _star_much := 0.0
var _star_turn := 0.0            ## the turn that is added for it, never more than AT_MOST
var _star_lift := 0.0
var _down := 0.0                 ## where the view points without that help
var _quiet := 9.0                ## seconds since the player moved the view
var _steady := 0.0               ## seconds since the last sharp turn of the cat
var _soft := Vector3.ZERO        ## the place of the cat, followed softly
var _last := Vector3.ZERO
var _high := 0.21                ## of the pivot above the paws
var _boom := FAR_BACK
var _climb := RESTING            ## how steep the line from the cat to the eye is now
var _other := 0.0                ## a steeper or flatter line that is free, when the wanted one is not
var _other_time := 0.0
var _hard := FAR_BACK            ## free way from the cat to the eye
var _hidden := 0.0
var _tilt := 0.0
var _yaw_was := 0.0
var _turning := 0.0              ## radians per second of the view, smooth
var _shake := 0.0
var _told := Vector3.INF         ## where the shaders think the cat is
var _wide := 0.0
var _up := Vector3.UP            ## where the back of the cat points, only on a wall. It never rolls with the cat
var _wild := 0.0
var _inside := false
var _tumbled := 0.0
var _seen := true
var _shadow_only := false
var _grip: MouseGrip
var guide := Callable()          ## func(dt) -> bool: asked in every picture when the eye has its place. Somebody else may put it elsewhere (DoorView)
static var above := Callable()   ## func(place) -> height: the eye never goes lower than this. For what looks solid and is not: deep snow (Porch)
var _space: PhysicsDirectSpaceState3D
var _ball := PhysicsShapeQueryParameters3D.new()
var _line := PhysicsRayQueryParameters3D.new()


func _init(of: Cat) -> void:
	name = "CatCamera"
	cat = of
	near = NEAR
	far = 300.0
	process_priority = 10        # after the cat and its body
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var s := SphereShape3D.new()
	s.radius = BALL
	_ball.shape = s
	_ball.collision_mask = World.SOLID | World.L_CAMERA
	_line.collision_mask = World.SOLID | World.L_CAMERA


func _ready() -> void:
	_space = get_world_3d().direct_space_state
	_grip = MouseGrip.new()
	add_child(_grip)
	_grip.moved.connect(func(by: Vector2) -> void: _mouse += by)
	Bus.state_changed.connect(_on_state)
	fov = Cfg.v("video/fov")
	Bus.human_slipped.connect(func(_c: StringName, _d: Array, _p: Vector3) -> void: look_also(World.human, 2.2))
	Bus.charm_changed.connect(func(id: StringName, on: bool) -> void: if id == (&"thunder" if on else &"static"): look_also(World.human, 1.8))          # the meow, or the ZAP that ends the static fur
	Bus.human_reacted.connect(func(kind: StringName, _about: Node) -> void:
		if not kind in REACTIONS or World._time - _star_last < 12.0: return          # now and then, or the picture breathes all day
		look_also(World.human, 1.6))
	snap()


func _on_state(s: StringName) -> void:
	if s == &"playing" and not World.is_test: _grip.take()
	else: _grip.let_go()


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed(&"view") and cat.listening(): look_through(not eyes)


# --- for other modules ---

## A short shake, for example after a hard landing. strength 0..1
func kick(strength: float) -> void:
	_shake = minf(_shake + strength * float(Cfg.v("video/shake")), 1.0)
	if not Cfg.v("control/vibration"): return
	for pad in Input.get_connected_joypads(): Input.start_joy_vibration(pad, strength * 0.4, strength * 0.7, 0.13)


## The eye jumps to its place behind the cat, without a swing.
func snap() -> void:
	yaw = cat.yaw
	pitch = RESTING
	_soft = cat.global_position
	_last = _soft
	_climb = RESTING
	_other = 0.0
	_boom = FAR_BACK
	_tilt = 0.0
	_to_yaw = INF
	_search = -1
	_trouble = 0.0
	_swing = 0.0
	_peek = 0.0
	_star_much = 0.0


## The joke happens to somebody else: the eye goes back and up a little, so that they and the cat are in the picture. Call it again and again as long as it lasts.
func look_also(who: Node3D, seconds := 1.5) -> void:
	if who == null or float(Cfg.v("video/shake")) <= 0.0: return
	if who != _star: _star_time = 0.0
	_star = who
	_star_time = maxf(_star_time, seconds)
	_star_last = World._time


## The view comes round to this side by itself, but never against a hand on the mouse.
func come_round(to: float, dt: float) -> void:
	if _quiet < 0.6: return
	var much := smoothstep(0.6, 1.4, _quiet)
	yaw = wrapf(yaw + clampf(angle_difference(yaw, to) * 2.4, -1.9, 1.9) * much * dt, -PI, PI)
	pitch = lerpf(pitch, RESTING, 1.0 - exp(-1.6 * much * dt))


## Head, back and hips of the cat in the world, where they really are.
func places() -> Array[Vector3]: return _spots


func look_through(on: bool) -> void:
	eyes = on
	if on: yaw = cat.yaw


## Limp or upside down, and a moment longer, so that the view does not jump to and fro.
func _tumbles(dt: float) -> bool:
	var now := cat.mode == Cat.Mode.FLOP or cat.stunt.spin.on or cat.stunt.spin.off() > 0.25
	_tumbled = 0.35 if now else maxf(_tumbled - dt, 0.0)
	return _tumbled > 0.0


## 1 while the cat is limp, thrown, turning over or riding: then the eye stays a little farther away and calmer.
func _is_wild() -> bool:
	var s := cat.stunt
	return cat.mode == Cat.Mode.FLOP or cat.mode == Cat.Mode.RIDE or cat.mode == Cat.Mode.FLOAT or s.by != &"" or s.kicks > 0 or s.row > 0 or s.spin.on


## Where the player looks: the middle of the picture, without the help that the camera adds by itself.
func aim_dir() -> Vector3:
	return _dir(yaw, pitch if _inside else pitch + OVER)


func aim_from() -> Vector3:
	return global_position


# --- every picture ---

func _process(dt: float) -> void:
	var t0 := Time.get_ticks_usec()
	dt = clampf(dt, 0.0005, 0.1)
	var x := cat.get_global_transform_interpolated()
	if cat.mode == Cat.Mode.RIDE and is_instance_valid(cat.stunt.on) and cat.stunt.on.has_method(&"look_here"): x.origin = cat.stunt.on.call(&"look_here")          # on a lamp the eye stays calm
	_turn_view(dt)
	_where_is_it(x)
	_follow(x, dt)
	var inside := eyes and not _tumbles(dt)
	if inside != _inside:                        # nobody wants to look out of a cat that turns over
		_inside = inside
		near = 0.01 if inside else NEAR
		if not inside: _boom = 0.35
	if inside: _from_the_eyes(x, dt)
	else: _from_behind(x, dt)
	if guide.is_valid(): guide.call(dt)
	cost_usec = Time.get_ticks_usec() - t0


static func _dir(y: float, p: float) -> Vector3:
	return Vector3(-sin(y) * cos(p), -sin(p), -cos(y) * cos(p))


func _turn_view(dt: float) -> void:
	var by := _mouse * MOUSE * float(Cfg.v("control/mouse"))
	_mouse = Vector2.ZERO
	var s := Vector2.ZERO
	if cat.listening(): s = Input.get_vector(&"look_left", &"look_right", &"look_up", &"look_down")
	else: by = Vector2.ZERO
	by += s * s.length() * STICK * float(Cfg.v("control/stick")) * dt
	if Cfg.v("control/invert_y"): by.y = -by.y
	yaw = wrapf(yaw - by.x, -PI, PI)
	pitch = clampf(pitch + by.y, HIGHEST, LOWEST)
	_quiet = _quiet + dt if by.length() < 0.0004 else 0.0
	if _quiet == 0.0: cat.acts.stir()
	if not eyes: _swing_behind(dt)


## Without a hand on the mouse the eye swings gently behind the running cat.
func _swing_behind(dt: float) -> void:
	var want := yaw
	var most := 0.0
	if cat.mode == Cat.Mode.CLIMB:
		want = atan2(cat.global_basis.y.x, cat.global_basis.y.z)
		most = 1.6 * smoothstep(0.4, 1.0, _quiet)
	elif cat.mode == Cat.Mode.GROUND and not cat.stalking:
		var v := cat.ground_move.vel
		var fast := v.length()
		if fast < 0.6: return
		want = atan2(-v.x, -v.z)
		_steady = 0.0 if absf(cat.turn) > 1.2 else _steady + dt     # first the turn, then the swing. Else a run to the side becomes a spiral
		most = 1.25 * smoothstep(0.8, 2.0, _quiet) * smoothstep(0.25, 1.2, _steady) * smoothstep(0.4, 3.0, fast)
		if absf(wrapf(want - yaw, -PI, PI)) > 2.3: return          # the cat runs towards the eye, and the player wants to see that
		pitch = lerpf(pitch, RESTING, (1.0 - exp(-0.5 * dt)) * most)
	if most <= 0.0: return
	var off := wrapf(want - yaw, -PI, PI)
	yaw = wrapf(yaw + clampf(off * 1.2, -1.0, 1.0) * most * dt, -PI, PI)


## Follows a moving point with a small delay that does not depend on the length of a picture (the exact solution for even motion).
static func _ease(now: float, from: float, to: float, k: float, dt: float) -> float:
	var v := (to - from) / dt
	return to - v / k + (now - from + v / k) * exp(-k * dt)


func _follow(x: Transform3D, dt: float) -> void:
	var p := x.origin
	_wild = move_toward(_wild, 1.0 if _is_wild() else 0.0, dt * (3.5 if _is_wild() else 1.4))
	var on_wall := cat.mode == Cat.Mode.CLIMB or cat.mode == Cat.Mode.GLIDE
	_up = _up.lerp(x.basis.y if on_wall else Vector3.UP, 1.0 - exp(-14.0 * dt)).normalized()
	if on_wall: p += _up * 0.12
	p.y += cat.draw_lift
	if p.distance_to(_last) > 1.5:                                # it was put somewhere else
		_soft += p - _last
		_trouble = 0.0
		_lies = 0.0
		_to_yaw = INF
		_search = -1
	_soft.x = _ease(_soft.x, _last.x, p.x, 22.0, dt)
	_soft.z = _ease(_soft.z, _last.z, p.z, 22.0, dt)
	# calm on small steps, close behind in a fall
	var calm := 7.0 if cat.mode == Cat.Mode.GROUND else lerpf(9.0, 6.0, _wild)
	_soft.y = clampf(_ease(_soft.y, _last.y, p.y, maxf(calm, absf(p.y - _soft.y) * lerpf(40.0, 22.0, _wild)), dt), p.y - 0.4, p.y + 0.4)
	_last = p


func _reach(from: Vector3, way: Vector3) -> float:
	_ball.transform.origin = from
	_ball.motion = way
	return _space.cast_motion(_ball)[0]


## How far the eye can go from here. Below a shelf or between two legs the ball is stuck at once. Then a place farther out counts too, when the eye stands free there and sees the cat through the gap.
func _room_for(pivot: Vector3, way: Vector3, want: float) -> float:
	var free := _reach(pivot, way * want) * want
	if free > CRAMPED: return free
	for share: float in [1.0, 0.8, 0.62, 0.46]:
		var eye := pivot + way * want * share
		if want * share > free + 0.1 and _is_free(eye) and _sees(pivot, eye): return want * share
	return free


func _is_free(p: Vector3) -> bool:
	_ball.transform.origin = p
	_ball.motion = Vector3.ZERO
	return _space.intersect_shape(_ball, 1).is_empty()


func _sees(a: Vector3, b: Vector3) -> bool:
	_line.from = a
	_line.to = b
	return _space.intersect_ray(_line).is_empty()


func _from_behind(x: Transform3D, dt: float) -> void:
	var fast := Vector2(cat.speed, cat.side).length()
	var under := maxf(smoothstep(0.36, 0.2, cat.roof), _roof_over_eye()) if cat.mode == Cat.Mode.GROUND else 0.0
	_wide = lerpf(_wide, smoothstep(2.8, 6.5, fast), 1.0 - exp(-2.5 * dt))
	fov = float(Cfg.v("video/fov")) + 8.0 * _wide
	# the point that the eye turns around
	var tall := lerpf(0.21, 0.095, under)
	if cat.mode == Cat.Mode.CLIMB: tall = 0.05
	var tight := smoothstep(0.6, 0.2, _boom) * (1.0 - under)      # a wall right behind the cat: look over its head from above
	_high = lerpf(_high, tall + 0.27 * tight, 1.0 - exp(-8.0 * dt))
	var base := x.origin + _up * 0.08
	var way := Vector3(_soft.x, _soft.y + _high, _soft.z) - base
	var pivot := base + way * _reach(base, way)
	# how far and how steep
	var want := FAR_BACK - 0.04 * _wide - 0.35 * smoothstep(0.1, -0.7, pitch)       # the delay in _follow already adds distance in a run
	if cat.acts.is_still(): want -= 0.16
	want += 0.42 * smoothstep(0.0, 1.0, _wild)
	_taste(dt)
	want += _taste_far
	want = lerpf(want, 0.62, under)
	want = lerpf(want, maxf(want, 1.05), _peek)
	want += BACK * _star_much
	var steep := steep_of(pitch)
	steep = lerpf(steep, 0.02, under * (1.0 - _peek))
	steep = lerpf(steep, maxf(steep, _taste_steep), smoothstep(0.3, 1.0, _quiet) * (1.0 - under)) + 0.10 * _star_much
	steep = _other_way(pivot, steep, want, dt)
	_climb = lerpf(_climb, steep, 1.0 - exp(-7.0 * dt))
	_look_at_the_star(dt)
	var back := -_dir(yaw + _star_turn, _climb)
	var free := _boom_length(pivot, back, want, dt)
	# in at once, out slowly. And a look into the next moment, so that the eye is already on its way in when a wall comes
	var turning := clampf(wrapf(yaw - _yaw_was, -PI, PI) / dt, -4.0, 4.0)
	_yaw_was = yaw
	_turning = lerpf(_turning, turning, 1.0 - exp(-10.0 * dt))
	var soon := pivot + cat.velocity.limit_length(3.5) * SOON
	if cat.mode == Cat.Mode.GROUND and (fast > 0.4 or absf(_turning) > 0.3) and _sees(pivot, soon):
		var then := _reach(soon, -_dir(yaw + _turning * SOON, _climb) * want) * want
		if then < _boom: _boom = lerpf(_boom, maxf(then, 0.3), 1.0 - exp(-7.0 * dt))
	var out := lerpf(_boom, want, 1.0 - exp(-(2.6 + 2.0 * _wild) * dt))
	if out <= free: _boom = out
	else:                                                     # in, but not in one jump, as long as the eye itself stands in free air
		_boom = lerpf(minf(_boom, out), free, 1.0 - exp(-16.0 * dt))
		if _boom < free + 0.02: _boom = free
	if absf(_boom - _hard) > 0.001 and (_boom > _hard or _hard > CRAMPED) and not _is_free(pivot + back * _boom): _boom = _hard          # never inside of a thing, on the way out neither
	_find_a_view(pivot, want, dt)
	# the camera helps to see a high place that the cat looks at
	var help := 0.0
	var s := cat.finder.spot
	if s and s.rise > 0.5 and fast < 0.5:
		var up := s.at - (pivot + back * _boom)
		help = clampf(asin(clampf(up.normalized().y, -1.0, 1.0)) + pitch + OVER - deg_to_rad(fov) * 0.36, 0.0, 0.26)
	_tilt = lerpf(_tilt, help, 1.0 - exp(-3.0 * dt))
	var down := pitch + OVER * smoothstep(0.15, 0.7, _boom) + (_climb - steep_of(pitch)) * 0.8 - _tilt + 0.42 * tight * smoothstep(0.7, 0.0, pitch)
	var eye := pivot + back * _boom
	# whatever happens, the cat stays in the picture
	var to_cat := x.origin + _up * 0.14 - eye
	var low := -atan2(to_cat.y, maxf(Vector2(to_cat.x, to_cat.z).length(), 0.05))
	var half := deg_to_rad(fov) * 0.5
	if _boom > 0.3: down = clampf(down, low - half * lerpf(0.86, 0.5, _wild), low + half * lerpf(0.8, 0.5, _wild))
	_down = down
	down = maxf(down + _star_lift, minf(down, low - half * 0.86))
	_put(eye, yaw + _star_turn, down, dt)
	_fade_cat()


## Head, back and hips: from the bones, because a limp or a rolled up cat is not where its middle is.
func _where_is_it(x: Transform3D) -> void:
	var body: Node3D = cat.get_meta(&"body") if cat.has_meta(&"body") else null
	var skel := body.get(&"skel") as Skeleton3D if body else null
	if skel == null:
		_spots.assign([x * Vector3(0, 0.24, -0.18), x * Vector3(0, 0.18, 0.0), x * Vector3(0, 0.17, 0.14)])
		return
	if _bones.is_empty(): for b: String in ["head", "spine3", "hips"]: _bones.append(skel.find_bone(b))
	for i in 3: _spots[i] = skel.global_transform * skel.get_bone_global_pose(_bones[i]).origin


## Do twigs of the fir tree or leaves of the big plant hang between these two places?
func _through_leaves(a: Vector3, b: Vector3) -> bool:
	for plant in 2:
		var foot := MONSTERA
		if plant == 0:
			if not is_instance_valid(FirTree.now) or FirTree.now.is_down(): continue
			foot = FirTree.now.global_position
		if a.distance_squared_to(foot) > 16.0 and b.distance_squared_to(foot) > 16.0: continue
		for i in 9:
			var p := a.lerp(b, i / 9.0) - foot
			var wide := lerpf(0.56, 0.05, clampf((p.y - 0.3) / 1.6, 0.0, 1.0)) if plant == 0 else 0.85
			if p.y > 0.3 and p.y < 1.9 and p.x * p.x + p.z * p.z < wide * wide: return true
	return false


## How much of the cat is seen from here, 0..1. What the cat holds or sits on does not count.
func _shows(from: Vector3) -> float:
	var n := 0
	for p in _spots:
		_line.from = from
		_line.to = p + (from - p).limit_length(0.05)
		_line.collision_mask = World.SOLID | World.L_CAMERA | World.L_PROPS | World.L_HUMAN
		var h := _space.intersect_ray(_line)
		if (h.is_empty() or h.collider == cat.holding) and not _through_leaves(from, p): n += 1
	_line.collision_mask = World.SOLID | World.L_CAMERA
	return n / 3.0


## What is seen badly from right behind: a limp cat among table legs, a chair with a back that turns, a toaster in the corner.
func _taste(dt: float) -> void:
	var far_ := 0.0
	var steep := 0.0
	_taste_yaw = INF
	if cat.mode == Cat.Mode.FLOP:
		steep = 0.46
		if cat.bite.on: far_ = -0.25                          # towed: near enough to see the teeth
	elif cat.mode == Cat.Mode.RIDE and is_instance_valid(cat.stunt.on):
		if cat.stunt.on is SwivelChair:
			steep = 0.72
			far_ = 0.1
		elif cat.stunt.on is Sled: steep = 0.52                 # over the wall of the box
	var t := Toaster.now
	if is_instance_valid(t) and t.left > 0.0 and cat.global_position.distance_to(t.global_position) < 0.6:          # it will fly up: from the side of the room, so that there is something to see
		var out := t.global_basis.z * -1.0
		_taste_yaw = atan2(out.x, out.z) + 0.6 * signf(angle_difference(atan2(out.x, out.z), yaw) + 0.001)
		steep = 0.16
		far_ = 0.35
	if cat.has_meta(&"taste"):                   # somebody else asks for a view (the video call): metres farther away, and how steep
		far_ += (cat.get_meta(&"taste") as Vector2).x
		steep = maxf(steep, (cat.get_meta(&"taste") as Vector2).y)
	var k := 1.0 - exp(-3.5 * dt)
	_taste_far = lerpf(_taste_far, far_, k)
	_taste_steep = lerpf(_taste_steep, steep, 1.0 - exp(-(7.0 if steep > _taste_steep else 3.5) * dt))
	if _taste_yaw != INF and _quiet > 0.5 and _to_yaw == INF: _go_to(_taste_yaw, 0.12, 0.9)


func _go_to(y: float, p: float, seconds: float) -> void:
	if absf(angle_difference(yaw, y)) < 0.05 and absf(p - pitch) < 0.08: return
	_to_yaw = y
	_to_pitch = p
	_to_time = seconds


## Something stands before the cat, or it sits under a bed, in a cupboard, behind a table leg: the eye goes round to the side from where it is seen best.
## The search takes four pictures, the way there less than a second. While the cat walks only the height may change: the keys follow the view, and a cat that runs straight on has to run straight on.
func _find_a_view(pivot: Vector3, want: float, dt: float) -> void:
	_hold -= dt
	_lies = _lies + dt if cat.acts.is_still() else 0.0
	var walks := cat.wish.length() > 0.1 and cat.mode == Cat.Mode.GROUND
	var free_hands := _quiet > 0.45 and cat.mode != Cat.Mode.CLIMB
	if not free_hands or walks: _peek = move_toward(_peek, 0.0, dt * 3.0)
	if walks and _borrowed and _to_yaw == INF and _quiet > 0.45:
		pitch = lerpf(pitch, RESTING, 1.0 - exp(-1.3 * dt))
		_borrowed = pitch > RESTING + 0.05
	if not free_hands:
		_borrowed = _borrowed and _quiet > 0.0
		_to_yaw = INF
		_search = -1
		_trouble = 0.0
		_swing = 0.0
		return
	if _to_yaw != INF and _boom < 0.2 and cat.mode == Cat.Mode.FLOP:          # on the way it got stuck below a shelf: the rest of the way at once, or another side
		if _room_for(pivot, -_dir(_to_yaw, _to_pitch), want) > CRAMPED:
			_cut_to(_to_yaw, _to_pitch, pivot, want)
		else:
			_hold = 0.0
			_trouble = 1.0
		_to_yaw = INF
	if walks and _to_yaw != INF and absf(angle_difference(yaw, _to_yaw)) > 0.02: _to_yaw = INF
	if _to_yaw != INF and _to_time < 1.0 and not walks:              # the cat was dragged on, and the side that was good is none any more
		_stuck = _stuck + dt if _boom < 0.3 or _shows(global_position) < 0.4 else 0.0
		if _stuck > 0.2:
			_to_yaw = INF
			_hold = 0.0
			_trouble = 1.0
	if _to_yaw != INF:                                        # on the way: like a spring that does not swing over
		var off := angle_difference(yaw, _to_yaw)
		_swing = clampf(_swing + (off * 49.0 - _swing * 14.0) * dt, -FASTEST, FASTEST)
		yaw = wrapf(yaw + _swing * dt, -PI, PI)
		pitch = lerpf(pitch, _to_pitch, 1.0 - exp(-7.0 * dt))
		_borrowed = _borrowed or _to_pitch > RESTING + 0.1
		_to_time -= dt
		if _to_time <= 0.0 or absf(off) < 0.03 and absf(pitch - _to_pitch) < 0.05: _to_yaw = INF
		return
	_stuck = 0.0
	_swing = 0.0
	var good := _shows(pivot - _dir(yaw, _climb) * _boom)
	var bad := good < 0.5 or _boom < CRAMPED - 0.03
	_trouble = _trouble + dt if bad else maxf(_trouble - dt * 2.0, 0.0)
	if _search < 0:
		if _hold > 0.0 or _trouble < _patience(walks, good): return
		_search = 0
		_found = [_worth(pivot, yaw, pitch, _boom, good) + 0.22, INF, 0.0]
	if cat.mode == Cat.Mode.FLOP:                             # it slides on while the eye is on its way
		var next := pivot + cat.velocity.limit_length(2.0) * 0.2
		if _sees(pivot, next): pivot = next
	for i in 18 if _boom < 0.3 else 9:                        # with nothing in the picture it has to be quick
		if _search >= VIEWS * 3: break
		var side := (_search / 3 + 1) / 2 * (1 if (_search / 3) % 2 else -1)          # 0 +1 -1 +2 -2 ..
		if not (walks and side != 0):
			var y := yaw + side * TAU / VIEWS
			var p: float = HEIGHTS[_search % 3]
			var way := -_dir(y, p)
			var free := _room_for(pivot, way, want)
			if free > 0.25:
				var w := _worth(pivot, y, p, free, _shows(pivot + way * free))
				if w > _found[0]: _found = [w, y, p]
		_search += 1
	if _search < VIEWS * 3: return
	_search = -1
	_hold = 0.4 if cat.mode == Cat.Mode.FLOP or walks else 1.6                 # who sits there does not want a view that wanders to and fro
	if _found[1] == INF: return
	_trouble = 0.0
	if _boom < 0.2 and (cat.mode == Cat.Mode.FLOP or _lies > 0.6 or _boom < 0.1 and cat.roof < 0.6):                             # there is nothing in the picture but boards: no way round, straight there
		_cut_to(_found[1], _found[2], pivot, want)
	else: _go_to(wrapf(_found[1], -PI, PI), _found[2], 1.3)
	if not walks and cat.roof < 0.6 and cat.mode != Cat.Mode.LEAP: _peek = 1.0


## Straight to a view, only when there is nothing in the picture now.
func _cut_to(y: float, p: float, pivot: Vector3, want: float) -> void:
	yaw = wrapf(y, -PI, PI)
	pitch = p
	_climb = p
	_borrowed = true
	_boom = _room_for(pivot, -_dir(yaw, p), want)
	_hard = _boom


## Seconds before the eye helps itself. Who stands on their paws is about to run, and "forward" must not become the wall behind them.
func _patience(walks: bool, good: float) -> float:
	if walks: return 0.13
	if cat.mode in [Cat.Mode.FLOP, Cat.Mode.RIDE, Cat.Mode.FLOAT]: return 0.07
	if cat.mode != Cat.Mode.GROUND: return 0.3 if _is_wild() else 0.8          # a hop ends on the paws, and then somebody presses "forward"
	if good > 0.5 and _boom > 0.1: return 0.6 if _lies > 0.6 else 0.8          # near, but it is seen
	return 0.25 if _lies > 0.6 or _boom < 0.1 and cat.roof < 0.6 else 0.8          # below a chair the eye sits in the fur and sees nothing at all. Only a wall behind the cat is no reason


## How good a view is: the cat is seen, there is room, and it is not far from the view that the player has now.
func _worth(_pivot: Vector3, y: float, p: float, free: float, seen: float) -> float:
	return seen * 1.4 + smoothstep(0.2, 0.95, free) - 0.35 * absf(angle_difference(yaw, y)) / PI - 0.12 * absf(p - pitch)


## Both are in the picture: the star of the joke from head to feet, and the cat.
func _look_at_the_star(dt: float) -> void:
	var h := World.human as Human
	if h and h.rodeo.on: look_also(h, 0.2)
	elif h and Charms.me and Charms.me.all.has(&"dot") and Charms.me.all[&"dot"].on: look_also(h, 0.2)
	_star_time -= dt
	var on := _star_time > 0.0 and _quiet > 0.4 and is_instance_valid(_star)
	var turn := 0.0
	var lift := 0.0
	if on:
		var foot := _star.global_position
		var off := angle_difference(yaw, atan2(global_position.x - foot.x, global_position.z - foot.z))
		var far_ := Vector2(foot.x - global_position.x, foot.z - global_position.z).length()
		if absf(off) > 1.0 or far_ > 5.5 or far_ < 0.5: on = false
		else:
			var wide := atan(tan(deg_to_rad(fov) * 0.5) * 1.6)               # half of the picture from left to right
			turn = clampf(signf(off) * maxf(absf(off) - wide * 0.62, 0.0), -AT_MOST, AT_MOST)
			var head := foot + Vector3.UP * 1.72
			if _star is Human:
				var s := (_star as Human).body.skel
				head = s.global_transform * s.get_bone_global_pose(s.find_bone("head")).origin + Vector3.UP * 0.2
			var up := atan2(head.y - global_position.y, far_)
			lift = clampf(deg_to_rad(fov) * 0.5 - _down - up - 0.03, -AT_MOST, 0.0)
	_star_much = move_toward(_star_much, 1.0 if on else 0.0, dt * (2.6 if on else 1.3))
	var k := 1.0 - exp(-4.0 * dt)
	_star_turn = lerpf(_star_turn, turn if on else 0.0, k)
	_star_lift = lerpf(_star_lift, lift if on else 0.0, k)


static func steep_of(p: float) -> float:
	return p if p > 0.03 else maxf(0.03 + (p - 0.03) * 0.3, -0.12)


## The eye stays low until it has come out from under the furniture too.
func _roof_over_eye() -> float:
	_line.from = global_position
	_line.to = global_position + Vector3.UP * 0.4
	var h := _space.intersect_ray(_line)
	return 0.0 if h.is_empty() else smoothstep(0.36, 0.16, global_position.distance_to(h.position))


## When the wanted line is blocked, a steeper or a flatter one may show the cat from far enough.
func _other_way(pivot: Vector3, steep: float, want: float, dt: float) -> float:
	var free := _reach(pivot, -_dir(yaw, steep) * want) * want
	if free > want * 0.75:
		_other_time -= dt
		if _other_time <= 0.0: _other = 0.0
		return steep + _other
	if _other != 0.0 and _reach(pivot, -_dir(yaw, steep + _other) * want) * want > free + 0.12:
		_other_time = 0.35
		return steep + _other
	var best := free + 0.2
	_other = 0.0
	for a: float in [0.4, 0.8, 0.02 - steep]:
		if steep + a > 1.35: continue
		var l := _reach(pivot, -_dir(yaw, steep + a) * want) * want
		if l < best + 0.05: continue
		best = l
		_other = a
	_other_time = 0.35
	return steep + _other


func _boom_length(pivot: Vector3, back: Vector3, want: float, dt: float) -> float:
	var free := _room_for(pivot, back, want)
	_hard = free
	if free > want - 0.01:
		_hidden = maxf(_hidden - dt * 2.0, 0.0)
		return want
	# a thin thing such as a table leg may pass between the eye and the cat, as long as the eye itself is free
	var long := minf(want, _boom + 0.02)
	var eye := pivot + back * long
	if long > free and _hidden < PATIENCE and _is_free(eye):
		var side := Vector3(back.z, 0.0, -back.x).normalized() * 0.13
		var one := _sees(pivot + side, eye + side)
		var two := _sees(pivot - side, eye - side)
		if one or two:
			_hidden += dt
			_go_round(1.0 if one and (not two or _is_left(pivot + back * (free + 0.02), side)) else -1.0, dt)
			return long
	return free


## Drifts a little to the free side of the thing that hides the cat, when no hand is on the mouse.
func _go_round(way: float, dt: float) -> void:
	if _quiet > 0.3: yaw = wrapf(yaw + way * 0.9 * dt, -PI, PI)


## Is the thing at this place on the other side of the line, so that this side is the shorter way round?
func _is_left(p: Vector3, side: Vector3) -> bool:
	_ball.transform.origin = p
	_ball.motion = Vector3.ZERO
	var r := _space.get_rest_info(_ball)
	return r.is_empty() or (r.normal as Vector3).dot(side) >= 0.0


func _put(p: Vector3, y: float, down: float, dt: float) -> void:
	var b := Basis.from_euler(Vector3(-down, y, 0.0))
	if _shake > 0.001:
		var t := Time.get_ticks_msec() * 0.001
		var a := _shake * _shake * 0.035
		b = b * Basis.from_euler(Vector3(sin(t * 47.0), sin(t * 39.0 + 1.0) * 0.6, sin(t * 53.0 + 2.0)) * a)
		_shake = maxf(_shake - dt * 2.4, 0.0)
	if above.is_valid(): p.y = maxf(p.y, above.call(p))
	global_transform = Transform3D(b, p)


# --- through the eyes of the cat ---

func _from_the_eyes(x: Transform3D, dt: float) -> void:
	_show_cat(true, true)
	fov = lerpf(fov, 74.0, 1.0 - exp(-10.0 * dt))
	var low := lerpf(EYE.y, 0.1, cat.draw_crouch)
	if cat.acts.pose() == &"sleep" or cat.acts.pose() == &"lie": low = 0.09
	elif cat.acts.pose() == &"loaf": low = 0.17
	_high = lerpf(_high, low, 1.0 - exp(-12.0 * dt))
	var base := x.origin + x.basis.y * 0.08
	var head := x.origin + x.basis.y * (_high + cat.draw_lift) - x.basis.z * -EYE.z
	var f := _reach(base, head - base)
	_put(base + (head - base) * f, yaw, pitch, dt)


## Close to the lens the fur dissolves (shaders/house/near_lens.gdshaderinc, every view for itself), and inside of the cat it is hidden.
func _fade_cat() -> void:
	var a := _spots[2]
	var b := _spots[0]
	var off := Geometry3D.get_closest_point_to_segment(global_position, a, b).distance_to(global_position)
	_show_cat(off > 0.13)
	# The shaders dissolve the fur near the place that they were told last. It has to be told anew as soon as the cat walks on: with few pictures a second the eye stood where the cat had been, and the whole cat was gone.
	var near_ := off < 0.7 or a.distance_squared_to(_told) > 0.0016 or not Engine.get_process_frames() % 16          # other views may be near when this one is not
	if not near_: return
	_told = a
	var body: Node3D = cat.get_meta(&"body") if cat.has_meta(&"body") else null
	if body == null or not is_instance_valid(body.get(&"coat")): return
	if not _coats.has(body.coat.material_override):             # the first time, or the body was built again
		_coats.clear()
		for g: GeometryInstance3D in body.find_children("*", "GeometryInstance3D", true, false):
			var m := g.material_override as ShaderMaterial
			if m and m.shader and m.shader.resource_path.begins_with("res://shaders/cat/") and not _coats.has(m): _coats.append(m)
	for m in _coats:
		m.set_shader_parameter(&"lens_a", a)
		m.set_shader_parameter(&"lens_b", b)


## Hides the cat when the eye is almost inside of it. In the view through its eyes the shadow stays.
func _show_cat(on: bool, only_shadow := false) -> void:
	if on == _seen and only_shadow == _shadow_only: return
	_seen = on
	_shadow_only = only_shadow
	var body: Node3D = cat.get_meta("body") if cat.has_meta("body") else null
	if body == null: return
	body.visible = on
	for g: GeometryInstance3D in body.find_children("*", "GeometryInstance3D", true, false):
		if only_shadow:
			if not g.has_meta("cast"): g.set_meta("cast", g.cast_shadow)
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		elif g.has_meta("cast"): g.cast_shadow = g.get_meta("cast")
