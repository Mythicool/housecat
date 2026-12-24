class_name CatCamera
extends Camera3D
## The eye of the player: low and close behind the cat, so the house looks huge. The key "view" switches to the eyes of the cat.
##
## It moves in _process and follows the smooth place of the cat between two physics ticks. So nothing trembles at 60, 120 or 144 pictures per second.
## A ball is moved from the cat to the eye. Walls and furniture stop the ball, so the eye never ends up inside of them.

const NEAR := 0.03
const BALL := 0.06               ## free space around the eye. The corners of the near plane are 0.047 away
const FAR_BACK := 1.1            ## metres behind the cat
const MOUSE := 0.0024            ## radians per pixel
const STICK := 2.9               ## radians per second
const HIGHEST := -0.9            ## looks up at the ceiling
const LOWEST := 1.15             ## looks down on the back of the cat
const RESTING := 0.2             ## usual pitch
const OVER := -0.13              ## the middle of the picture is this much above the cat, so you see where you go
const PATIENCE := 0.4            ## seconds that a thin thing (a table leg) may stand in front of the cat
const SOON := 0.22               ## seconds that the eye looks ahead for walls
const EYE := Vector3(0.0, 0.245, -0.19)      ## the eyes of the standing cat

var cat: Cat
var yaw := 0.0
var pitch := RESTING             ## positive = looks down
var eyes := false                ## through the eyes of the cat
var cost_usec := 0
var _mouse := Vector2.ZERO
var _cramped := 0.0              ## seconds without room for the eye, and the side with more of it
var _room_yaw := INF
var _room_pitch := 0.0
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
var _wide := 0.0
var _up := Vector3.UP            ## where the back of the cat points, only on a wall. It never rolls with the cat
var _wild := 0.0
var _inside := false
var _tumbled := 0.0
var _seen := true
var _shadow_only := false
var _grip: MouseGrip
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


## The view comes round to this side by itself, but never against a hand on the mouse.
func come_round(to: float, dt: float) -> void:
	if _quiet < 0.6: return
	var much := smoothstep(0.6, 1.4, _quiet)
	yaw = wrapf(yaw + clampf(angle_difference(yaw, to) * 2.4, -1.9, 1.9) * much * dt, -PI, PI)
	pitch = lerpf(pitch, RESTING, 1.0 - exp(-1.6 * much * dt))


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
	_follow(x, dt)
	var inside := eyes and not _tumbles(dt)
	if inside != _inside:                        # nobody wants to look out of a cat that turns over
		_inside = inside
		near = 0.01 if inside else NEAR
		if not inside: _boom = 0.35
	if inside: _from_the_eyes(x, dt)
	else: _from_behind(x, dt)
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
	if p.distance_to(_last) > 1.5: _soft += p - _last             # it was put somewhere else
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
	want = lerpf(want, 0.62, under)
	var steep := pitch if pitch > 0.03 else maxf(0.03 + (pitch - 0.03) * 0.3, -0.12)
	steep = lerpf(steep, 0.02, under)
	steep = _other_way(pivot, steep, want, dt)
	_climb = lerpf(_climb, steep, 1.0 - exp(-7.0 * dt))
	var back := -_dir(yaw, _climb)
	var free := _boom_length(pivot, back, want, dt)
	# in at once, out slowly. And a look into the next moment, so that the eye is already on its way in when a wall comes
	var turning := clampf(wrapf(yaw - _yaw_was, -PI, PI) / dt, -4.0, 4.0)
	_yaw_was = yaw
	_turning = lerpf(_turning, turning, 1.0 - exp(-10.0 * dt))
	var soon := pivot + cat.velocity.limit_length(3.5) * SOON
	if cat.mode == Cat.Mode.GROUND and (fast > 0.4 or absf(_turning) > 0.3) and _sees(pivot, soon):
		var then := _reach(soon, -_dir(yaw + _turning * SOON, _climb) * want) * want
		if then < _boom: _boom = lerpf(_boom, maxf(then, 0.3), 1.0 - exp(-7.0 * dt))
	_boom = minf(free, lerpf(_boom, want, 1.0 - exp(-(2.6 + 2.0 * _wild) * dt)))
	if _boom > _hard + 0.001 and not _is_free(pivot + back * _boom): _boom = _hard
	_out_of_the_corner(pivot, want, dt)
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
	_put(eye, yaw, down, dt)
	var here := x.affine_inverse() * global_position          # the nearest place of the trunk or the head: inside of the fur one sees nothing but fur
	_show_cat(here.distance_to(Vector3(0.0, 0.15 if cat.mode != Cat.Mode.FLOP else 0.06, clampf(here.z, -0.27, 0.20))) > 0.15 and global_position.distance_to(x.origin + _up * 0.2) > 0.19)


## In a cupboard or under a bed the eye has no room behind the cat, sees nothing but boards, and the player nothing of themselves. When the cat stands or lies there and nobody moves the view, the eye goes round to the side with the most room.
func _out_of_the_corner(pivot: Vector3, want: float, dt: float) -> void:
	var calm := _quiet > 0.5 and cat.wish.length() < 0.1 and (cat.mode == Cat.Mode.GROUND or cat.mode == Cat.Mode.RIDE)
	if not calm:
		_cramped = 0.0
		_room_yaw = INF
		return
	if _room_yaw == INF:
		_cramped = _cramped + dt if _boom < 0.46 else maxf(_cramped - dt, 0.0)
		if _cramped < 0.4: return
		_cramped = -1.0                               # not again at once when there is no better side
		var best := _boom + 0.12
		for i in 16:
			var y := yaw + i * TAU / 16.0
			for steep: float in [0.08, 0.35, 0.8]:
				var free := _reach(pivot, -_dir(y, steep) * want) * want
				var l := free - 0.03 * absf(angle_difference(yaw, y))
				if l > best and not cat.ray(pivot - _dir(y, steep) * free, cat.global_position + Vector3.UP * 0.07, World.L_PROPS).is_empty(): l *= 0.6          # a pot in front of it
				if l > best:
					best = l
					_room_yaw = y
					_room_pitch = steep
		return
	var off := angle_difference(yaw, _room_yaw)
	yaw = wrapf(yaw + off * (1.0 - exp(-4.0 * dt)), -PI, PI)
	pitch = lerpf(pitch, _room_pitch, 1.0 - exp(-4.0 * dt))
	if absf(off) < 0.03:
		_room_yaw = INF
		_cramped = 0.0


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
	var free := _reach(pivot, back * want) * want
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
