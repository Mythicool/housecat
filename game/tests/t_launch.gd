extends Bench
## In a new, isolated Windows profile use --auto=t_launch --ui --title --mind --sound --fps=0.
## A parent stopwatch includes OS startup. Each marker follows a completed draw.

var _last := 0
var _gaps: Array[float] = []


func _stamp(label: String) -> void:
	print("LAUNCH %s %.6f" % [label, Time.get_ticks_usec() / 1e6])


func _frame() -> void:
	var now := Time.get_ticks_usec()
	if _last: _gaps.append((now - _last) / 1e3)
	_last = now


func _report(label: String) -> void:
	if _gaps.is_empty(): return
	_gaps.sort()
	print("FRAMES %s count %d p50 %.2f p95 %.2f max %.2f ms over100 %d" % [
		label, _gaps.size(), _gaps[_gaps.size()/2], _gaps[int(_gaps.size()*0.95)],
		_gaps.back(), _gaps.size() - _gaps.bsearch(100.0)])
	_gaps.clear()


func _key(action: String) -> void:
	hold(action)
	await World.drawn()
	release(action)
	await World.drawn()


func go() -> void:
	var ui := World.ui as Ui
	var cat := World.cat as Cat
	if not expect(World.state == &"title" and ui and ui.title and ui.title.current, "live title camera"): return
	var page := ui.menu.page
	if not expect(page != null and page.rows.size() == 4 and page.chosen == 0, "new profile menu"): return
	print("ENGINE %.3f main %.3f scripts %.3f steps %d" % [World.main.boot_seconds,
		World.main.engine_seconds, World.main.scripts_seconds, World.main.timings.size()])
	var times: Dictionary = World.main.timings
	for step: String in times:
		var frame: float = World.main.frames[step]
		if times[step] + frame > 0.5: print("STEP %.3f + %.3f %s" % [times[step], frame, step])
	expect(Sfx.ready_ and Sfx.bank and Sfx.bank.takes.size() == Sfx.bank.rows.size(), "complete sound bank")
	print("SOUND cached ", Sfx.bank.from_cache, " bytes ", Sfx.bank.bytes, " rows ", Sfx.bank.rows.size())
	expect(World.human and World.human.mind and World.main.has_node("Tricks"), "Robin and tricks")
	if OS.has_feature("housecat_baked"):
		for hall in [^"Under", ^"Depot"]:
			expect(World.stage.get_node(hall).get("is_built") == true, str(hall) + " built before title")
	print("VIDEO ", get_viewport().get_visible_rect().size, " MSAA ", get_viewport().msaa_3d,
		" scale ", get_viewport().scaling_3d_scale, " quality ", Cfg.v("video/quality"))
	# Model the focused game's title limit even though test windows never take focus.
	ui._update_drawing(true, false)
	await World.drawn()
	_stamp("first_draw")
	var logo := page.sheet.get_child(0) as Ink
	if not expect(logo != null, "handwritten logo exists"): return
	while logo.drawn < 1.0 or page.modulate.a < 1.0 or page.rows[0].line.drawn < 1.0:
		await World.drawn()
	await World.drawn()
	_stamp("lettering_complete")
	RenderingServer.frame_post_draw.connect(_frame)
	_frame()
	await _key("ui_down")
	if not expect(page.chosen == 1, "selection changed through input"): return
	_stamp("interactive_title")
	await _key("ui_up")
	if not expect(page.chosen == 0, "back to A new life"): return
	await _key("ui_accept")
	if not expect(ui.menu.page != page and ui.menu.page.chosen == 3, "Wake up selected"): return
	await secs(0.30)
	await World.drawn()
	_stamp("wake_pressed")
	await _key("ui_accept")
	var deadline := Time.get_ticks_msec() + 30000
	while not cat.listening() and Time.get_ticks_msec() < deadline: await World.drawn()
	if not expect(cat.listening() and World.cam.current and not get_tree().paused, "play camera and input enabled"): return
	ui._update_drawing(true, false)
	var origin := cat.global_position
	hold("forward")
	while cat.stick.y < 0.5 and Time.get_ticks_msec() < deadline: await World.drawn()
	if not expect(cat.stick.y > 0.5, "physics read forward"): return
	_stamp("forward_read")
	while Vector2(cat.position.x-origin.x, cat.position.z-origin.z).length() < 0.02 and Time.get_ticks_msec() < deadline:
		await World.drawn()
	release("forward")
	if not expect(Time.get_ticks_msec() < deadline, "walked at least 2 cm"): return
	_stamp("cat_moved")
	while ui.eyes.visible and Time.get_ticks_msec() < deadline: await World.drawn()
	await World.drawn()
	expect(not ui.eyes.visible, "eyes fully open")
	_stamp("visible_play")
	_report("menu_to_play")
	var start := Time.get_ticks_msec()
	hold("forward")
	while Time.get_ticks_msec() - start < 8000:
		await World.drawn()
		if Time.get_ticks_msec() - start > 1500 and Input.is_action_pressed("forward"): release("forward")
	RenderingServer.frame_post_draw.disconnect(_frame)
	_report("first_8s")
	await snap("play", 0)
