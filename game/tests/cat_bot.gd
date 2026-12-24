class_name CatBot
extends RefCounted
## Plays the cat like a person: only with key and mouse events of the Bench. It reads the cat and the camera to decide what to press.

var t: Bench
var cat: Cat
var cam: CatCamera
var _nudged := -1


func _init(bench: Bench) -> void:
	t = bench
	cat = World.cat
	cam = World.cam


func ticks(n := 1) -> void:
	for i in n: await t.get_tree().physics_frame


## Waits until the test is true. False when the time is over (seconds of the game).
func until(test: Callable, seconds := 2.0) -> bool:
	for i in int(seconds * 60.0):
		if test.call(): return true
		await ticks()
	return test.call()


## Waits until a pressed or released stick has reached the cat. Keys arrive once per picture, and pictures can be slow on this PC. Returns the ticks.
func arrived(pressed: bool) -> int:
	for i in 40:
		if (cat.wish.length() > 0.05) == pressed: return i
		await ticks()
	return 40


static func yaw_to(from: Vector3, to: Vector3) -> float:
	return atan2(from.x - to.x, from.z - to.z)


## One movement of the hand towards a view. share: how much of the way in this moment.
## Only once per picture, like a person who sees the result first. Else the view swings to and fro when pictures come slowly.
func nudge_view(yaw: float, pitch: float, share := 0.25) -> void:
	var now := Engine.get_process_frames()
	if now == _nudged: return
	_nudged = now
	var by := Vector2(-wrapf(yaw - cam.yaw, -PI, PI), pitch - cam.pitch) * share / CatCamera.MOUSE
	if by.length() > 0.3: t.mouse(by.limit_length(220.0))


func look(yaw: float, pitch := CatCamera.RESTING) -> void:
	for i in 300:                                              # long enough for slow pictures
		if absf(wrapf(yaw - cam.yaw, -PI, PI)) < 0.01 and absf(pitch - cam.pitch) < 0.01: return
		nudge_view(yaw, pitch, 0.35)
		await ticks()


## Looks at a point: the middle of the picture (where the player aims) lies on it.
func look_at(p: Vector3) -> void:
	var steady := 0
	for i in 300:
		var d := p - cam.global_position
		var pitch := -atan2(d.y, Vector2(d.x, d.z).length()) - CatCamera.OVER
		nudge_view(yaw_to(cam.global_position, p), clampf(pitch, CatCamera.HIGHEST, CatCamera.LOWEST), 0.3)
		await ticks()
		steady = steady + 1 if absf(wrapf(yaw_to(cam.global_position, p) - cam.yaw, -PI, PI)) < 0.02 else 0
		if steady > 12: break


## Walks or runs to a place in a straight line. True when it came there.
func go(to: Vector3, near := 0.06, run := false, seconds := 9.0) -> bool:
	var left := int(seconds * 60.0)
	var held := 0.0
	if run: t.hold("run")
	while left > 0:
		left -= 1
		var d := to - cat.global_position
		d.y = 0.0
		var far := d.length()
		if far < near and cat.mode == Cat.Mode.GROUND: break
		nudge_view(yaw_to(cat.global_position, to), CatCamera.RESTING, 0.3)
		var off := absf(wrapf(yaw_to(cat.global_position, to) - cam.yaw, -PI, PI))
		var want := 1.0 if far > 0.5 else clampf(0.42 + far * 0.9, 0.42, 0.9)
		if off > 0.5: want = 0.0
		if cat.ground_move.blocked > 0.6 and left % 40 == 0: t.press("jump", 0.05)      # something stands in the way: up and over it
		if run and far < 1.6:
			t.release("run")
			run = false
		if absf(want - held) > 0.04:
			held = want
			if want > 0.0: t.hold("forward", want)
			else: t.release("forward")
		await ticks()
	var why := "yaw of the view %.2f, wanted %.2f, held %.2f, stick %s, wish %s, pose %s, mode %d, blocked %.1f, wall %s, still %s, frames per second %d" % [cam.yaw, yaw_to(cat.global_position, to), held, cat.stick, cat.wish, cat.pose, cat.mode, cat.ground_move.blocked, cat.ground_move.wall, cat.acts.is_still(), Engine.get_frames_per_second()]
	t.release("forward")
	t.release("run")
	await ticks(8)
	var e := to - cat.global_position
	if Vector2(e.x, e.z).length() < near + 0.12: return true
	print("        the bot did not get from %s to %s: %s" % [CatWatch.v(cat.global_position), CatWatch.v(to), why])
	return false


## Through the free strip in the middle of the gym, then to the place.
func visit(to: Vector3, near := 0.06, run := true) -> bool:
	var p := cat.global_position
	if absf(p.z) > 0.5 and absf(p.x - to.x) > 0.6 or p.y > 0.05: await go(Vector3(p.x, 0, 0), 0.25, false, 8.0)
	if absf(cat.global_position.x - to.x) > 0.5: await go(Vector3(to.x, 0, 0), 0.2, run and absf(p.x - to.x) > 2.0, 9.0)
	return await go(to, near, false, 9.0)


## Presses jump and waits until the cat stands again. Returns the place that the mark showed, or null.
func jump(seconds := 2.5) -> CatFinder.Spot:
	var s := cat.finder.spot
	var was := cat.mode
	t.hold("jump")
	for i in 30:                                                # after a slow picture the key arrives late. What counts is the mark that was there when the jump began
		if cat.mode != was: break
		if cat.finder.spot: s = cat.finder.spot
		await ticks()
	await ticks(4)
	t.release("jump")
	await until(func() -> bool: return is_calm(), seconds)
	return s


func is_calm() -> bool:
	return cat.mode == Cat.Mode.GROUND and cat.recover < 0.05 and absf(cat.speed) < 0.1


func let_go_all() -> void:
	for a: String in ["forward", "back", "left", "right", "run", "sneak", "jump", "stalk", "flop", "paw", "rest", "use", "mouth", "charm", "look_left", "look_right"]: t.release(a)
