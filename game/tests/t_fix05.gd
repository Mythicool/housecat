extends Bench
## Resume from the real title with --ui --mind --life=fix05. Only touches the test life.

var sim: Sim
var ui: Ui
var mornings := []
var midnights := []
var events := []
var pages := 0


func go() -> void:
	if not expect(World.is_test and Save.file == "user://life_test_fix05.json", "isolated resume test"): return
	sim = World.sim as Sim
	ui = World.ui as Ui
	Bus.morning.connect(func(day: int) -> void: mornings.append(day))
	Bus.day_started.connect(func(day: int) -> void: midnights.append(day))
	Bus.event_started.connect(func(id: StringName) -> void: events.append(id))
	sim.day_told.connect(func(_page: Dictionary) -> void: pages += 1)

	await _resume(2, 6.496, 1, 1)
	expect(World.clock.hour >= 6.5 and mornings == [2] and events.count(&"morning") == 1, "06:30 is announced once on both signals")
	if not expect(World.clock._woke == 2 and sim._awake_day == 2 and sim.wishes.today.size() == 5, "day two gets five wishes"): return
	var saved := Save.read()
	expect(int(saved.awake_day) == 2 and int(saved.more.clock.woke) == 2, "both day markers are saved together")

	sim.wishes.today[0].done = true
	var first: String = sim.wishes.today[0].id
	for hour: float in [6.501, 13.0]:
		await _resume(2, hour, 2, 1)
		expect(sim.wishes.today[0].id == first and sim.wishes.today[0].done, "resume keeps the completed wish at %s" % hour)
	expect(mornings == [2] and events.count(&"morning") == 1, "no repeated dawn later that day")

	await _resume(2, 23.99999, 2, 2)
	expect(World.clock.day == 3 and midnights == [3], "the first tick crosses midnight once")
	await _resume(3, 0.001, 2, 2)
	expect(midnights == [3] and mornings == [2] and sim._awake_day == 2, "after midnight the day changes but wishes wait")

	await _resume(3, 6.49999, 2, 2, true)
	expect(mornings == [2, 3] and events.count(&"morning") == 2 and sim._awake_day == 3, "a legacy life crosses dawn on the first tick")
	await _resume(3, 22.49999, 3, 2)
	expect(pages == 1 and sim._told_day == 3 and events.count(&"bedtime") == 1, "a first-tick bedtime writes the diary")
	if get_tree().paused: ui.go_on()
	await _resume(3, 22.501, 3, 3)
	expect(pages == 1 and events.count(&"bedtime") == 1, "after bedtime the diary stays closed")


func _resume(day: int, hour: float, awake: int, told: int, legacy := false) -> void:
	var life := sim._pack()
	life.day = day
	life.hour = hour
	life.awake_day = awake
	life.told_day = told
	life.more.clock = {} if legacy else {"woke": awake}
	life.special = "big_parcel"
	life.special_at = 14.0
	if not expect(Save.write(life), "saved day %d at %.5f" % [day, hour]): return
	sim.alive = false
	if not ui.title: ui.show_title()
	await ui.play()
	expect(World.state == &"playing" and World.clock.day == day and absf(World.clock.hour - hour) < 0.000001, "the title transition preserves the saved time")
	await wait(24)
