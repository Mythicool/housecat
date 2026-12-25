extends Bench
## --auto=t_fix02 --ui --mind --life=fix02. Only the test life is used.

func go() -> void:
	var ui := World.ui as Ui
	var sim := World.sim as Sim
	if not expect(ui != null and sim != null and World.arg("life") == "fix02" and Save.file == "user://life_test_fix02.json", "private test life and menu"): return
	var path := Save.file
	var missing := "user://missing_fix02_%d/life.json" % OS.get_process_id()
	Save.erase()
	expect(not get_tree().auto_accept_quit, "the window waits for the save decision")
	expect(sim.leave() and Save.read().is_empty(), "leaving before a life starts needs no write")
	sim.begin_life()
	sim.wake_up()
	sim.stats.points = 21
	expect(sim.keep() and int(Save.read().stats.points) == 21, "initial save")

	Save.file = missing
	sim.stats.points = 42
	sim._process(90.1)
	if not expect(sim.save_failed and ui._save_warning != null and ui._save_warning.visible, "autosave failure stays visible while playing"): return
	expect(World.state == &"playing" and not get_tree().paused, "the warning does not interrupt play")
	Save.file = path
	sim._process(3.0)
	expect(sim.save_failed and int(Save.read().stats.points) == 21, "a failed autosave is not retried every frame")
	sim._process(7.1)
	expect(not sim.save_failed and not ui._save_warning.visible and int(Save.read().stats.points) == 42, "retry writes the current life and clears the warning")

	Save.file = missing
	sim.stats.points = 84
	expect(not sim.leave(), "leave returns the failed write")
	ui.pause()
	var pause_page := ui.menu.page
	pause_page.choose(4)
	pause_page.press()
	if not expect(get_tree().paused and ui.menu.page != pause_page and ui.menu.page.chosen == 0, "failed menu exit stays paused on the safe choice"): return
	expect(ui.menu.page.rows[0].label.text == "Retry save and quit" and ui.menu.page.rows[2].label.text == "Quit without saving", "both choices are explicit")
	ui.menu.page.press()
	ui.notification(NOTIFICATION_WM_CLOSE_REQUEST)
	await wait(2)
	expect(get_tree().paused and ui.menu.page.has_meta(&"failed_exit"), "failed retry and repeated close cannot bypass the prompt")
	ui.menu.page.back.call()
	expect(ui.menu.page == pause_page, "one Back returns to the original menu")
	ui.go_on()
	ui.notification(NOTIFICATION_WM_CLOSE_REQUEST)
	await wait(2)
	if not expect(get_tree().paused and World.state == &"paused" and ui.menu.page.has_meta(&"failed_exit"), "window close during play also blocks on failure"): return
	if DisplayServer.get_name() != "headless":
		await secs(0.6)
		await snap("failed_exit")

	# SceneTree.quit takes effect at the end of the frame. Check both final actions synchronously.
	Save.file = path
	ui.menu.page.press()
	expect(not get_tree().paused and not sim.save_failed and int(Save.read().stats.points) == 84, "a successful retry saves before quitting")
	ui.go_on()
	sim.stats.points = 168
	Save.file = missing
	ui.notification(NOTIFICATION_WM_CLOSE_REQUEST)
	Save.file = path
	ui.menu.page.choose(2)
	ui.menu.page.press()
	expect(not get_tree().paused and int(Save.read().stats.points) == 84, "explicit unsaved exit never writes even after storage returns")
	Save.erase()
