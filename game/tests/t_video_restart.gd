extends Bench
## BLIND=1 TAG=video_restart bash tools/gd.sh 60 -- --auto=t_video_restart --mods=core,ui --fresh
## No 3D scene or timing run. Omit BLIND for a picture of the settings page.

const COST := preload("res://tests/t_cost.gd")
const STUTTER := preload("res://tests/t_stutter.gd")


func go() -> void:
	var ui := World.ui as Ui
	if not expect(ui != null and World.light == null and World.args.has("fresh"), "use --mods=core,ui --fresh"): return
	var vp := get_viewport()
	var msaa := vp.msaa_3d
	var scale := vp.scaling_3d_scale
	var changes := []
	Cfg.changed.connect(func(key: String) -> void: changes.append(key))
	ui.pages.settings()
	var rows := ui.menu.page.rows
	var initial := _note(ui.menu.page)
	expect(initial.contains("restart"), "the page explains when both choices apply")
	rows[0].turn(1)
	expect(_note(ui.menu.page) == "Restart Housecat to apply Quality.", "quality alone needs a restart")
	rows[1].turn(1)
	expect(_note(ui.menu.page) == "Restart Housecat to apply Quality and Sharpness.", "both changes are pending")
	expect(changes.is_empty() and Cfg.v("video/quality") == 2 and Cfg.v("video/render_scale") == 0.0, "live readers and listeners still see the boot settings")
	rows[2].turn(1)
	expect(changes == ["video/fov"] and Cfg.v("video/fov") == 63.0, "wide view still changes immediately")
	_check_save(3, 0.5)
	ui.menu.close()
	ui.pages.settings()
	rows = ui.menu.page.rows
	expect(rows[0].read.call() == 3 and rows[1].read.call() == 0.5, "reopening the page shows the saved choices")
	if DisplayServer.get_name() != "headless":
		await secs(0.6)
		await snap("video_restart", 1280)
	rows[0].turn(-1)
	expect(_note(ui.menu.page) == "Restart Housecat to apply Sharpness.", "undoing quality leaves sharpness pending")
	rows[1].turn(-1)
	expect(_note(ui.menu.page) == initial, "undoing both clears the restart reminder")
	_check_save(2, 0.0)
	expect(vp.msaa_3d == msaa and vp.scaling_3d_scale == scale, "the viewport stayed unchanged")
	ui.menu.close()
	_cases()


func _note(page: Page) -> String:
	for child in page.sheet.get_children():
		if child is Ink and child.text.to_lower().contains("restart"): return child.text
	return ""


func _check_save(quality: int, scale: float) -> void:
	var path := dir.path_join("video_restart_%d.cfg" % OS.get_process_id())
	var f := ConfigFile.new()
	if not expect(Cfg.save(path) == OK and f.load(path) == OK, "round trip through a private test file"): return
	DirAccess.remove_absolute(path)
	expect(f.get_value("video", "quality") == quality and f.get_value("video", "render_scale") == scale and f.get_value("video", "fov") == 63.0, "saved graphics choices survive an unrelated save")


## Exercise the built-in cases on detached nodes. No test viewport is needed or passed.
func _cases() -> void:
	var house := House.new()
	house.garden = Garden.new()
	house.add_child(house.garden)
	var l := HouseLight.new()
	l.env = Environment.new()
	l.env.glow_enabled = true
	l.sun = DirectionalLight3D.new()
	l.sun.shadow_enabled = true
	l.moon = DirectionalLight3D.new()
	l.add_child(l.sun)
	l.add_child(l.moon)
	var dust := Node3D.new()
	dust.name = "Dust"
	l.add_child(dust)
	World.house = house
	World.light = l
	var names := []
	for part: Array in COST.parts(null):
		names.append(part[0])
		part[1].call()
		part[2].call()
	expect(names.has("without glow") and not names.has("without smooth edges"), "cost cases still isolate effects without switching MSAA")
	expect(l.env.glow_enabled and not l.env.ssr_enabled and l.sun.shadow_enabled and not l.moon.shadow_enabled, "comparison restores the original feature states")
	World.light = null
	World.house = null
	l.free()
	house.free()

	# Simulate a reported change without touching a real viewport.
	var stutter := STUTTER.new()
	stutter.doing = "a simulated regression"
	stutter._msaa = Viewport.MSAA_2X
	stutter._observe_msaa(Viewport.MSAA_2X)
	expect(not stutter._msaa_changed, "stutter accepts matching frame samples")
	stutter._observe_msaa(Viewport.MSAA_DISABLED)
	stutter._observe_msaa(Viewport.MSAA_2X)
	expect(stutter._msaa_changed, "stutter flags even a temporary change")
	stutter.free()
