extends Bench
## Run with --life=fix01 in a private test profile. No installed life is touched.


class Keeper extends RefCounted:
	var calls := 0
	var wrote := false

	func pack() -> Dictionary: return {}

	func unpack(_data: Dictionary) -> void:
		calls += 1
		wrote = (World.sim as Sim).keep()


func _put(path: String, data: Dictionary) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	expect(f != null and f.store_string(JSON.stringify(data)), "fixture written to " + path)
	if f: f.close()


func go() -> void:
	if not expect(World.is_test and World.arg("life", "") == "fix01" and Save.file == "user://life_test_fix01.json", "private save slot"): return
	var sim := World.sim as Sim
	var stem := Save.file.trim_suffix(".json")
	var before := stem + "_before.json"
	var fresh := stem + "_new.json"
	Save.erase()
	World.clock.running = false
	sim.alive = false
	var data := sim._pack().duplicate(true)
	data.day = 9
	data.hour = 13.0
	data.awake_day = 9
	data.today = 1234
	data.stats.points = 4321
	if not expect(Save.write(data) and Save.write(data), "two complete day-nine saves"): return
	var backup := FileAccess.get_file_as_string(before)
	var bad := Save.read()
	bad.stats = null
	bad.name = "Damaged"
	bad.day = 3
	_put(Save.file, bad)
	expect(sim.life().get("day") == 9, "title skips well-formed JSON with null stats")
	var previous_name: String = Cfg.v("game/cat_name")
	var previous_day: int = World.clock.day
	expect(not sim._unpack(bad) and Cfg.v("game/cat_name") == previous_name and World.clock.day == previous_day, "a rejected candidate changes nothing")
	expect(sim.wake_up() and sim.alive and World.clock.day == 9 and sim.mischief.today == 1234 and sim.stats.points == 4321, "wake-up restores the day and both scores")
	expect(FileAccess.get_file_as_string(before) == backup and Save._read(Save.file).get("today") == 1234, "repaired primary and untouched good backup")
	var guard := Keeper.new()
	sim.keepers["guard"] = guard
	expect(sim._unpack(Save.read()) and guard.calls == 1 and not guard.wrote, "a keeper cannot write while restoring an active life")
	sim.keepers.erase("guard")
	var repaired := FileAccess.get_file_as_string(Save.file)
	expect(not Save.write(bad) and FileAccess.get_file_as_string(Save.file) == repaired and FileAccess.get_file_as_string(before) == backup, "invalid replacement cannot rotate either copy")
	for key: String in ["version", "name", "day", "hour", "needs", "stats", "today", "unlocked", "words", "feelings", "wishes", "wear", "more"]:
		var broken := Save.read()
		broken[key] = null
		expect(not Save.valid(broken), "reject null " + key)
	for change: Dictionary in [{"stats": {"points": []}}, {"needs": {"play": false}}, {"wishes": {"plans": [{}]}}, {"wear": {"coat": 3}}, {"feelings": [1, null]}, {"words": [2]}, {"unlocked": [{}]}, {"more": {"clock": {"woke": []}}}]:
		var broken := Save.read()
		broken.merge(change, true)
		expect(not Save.valid(broken), "reject malformed nested field " + str(change.keys()))
	# Even a second interrupted save must not truncate the sole remaining good copy.
	var legacy := {"version": 1, "name": "Kit", "day": 6, "today": 120, "hints": {"walk": 1}}
	Save.erase()
	_put(fresh, legacy)
	_put(Save.file, bad)
	expect(Save.read().get("day") == 6 and not Save.write(bad) and Save._read(fresh).get("day") == 6, "legacy _new survives a failed write")
	sim.alive = false
	expect(sim.wake_up() and World.clock.day == 6 and sim.mischief.today == 120, "legacy life with missing optional sections loads")
	expect(Save._read(before).get("day") == 6 and Save._read(Save.file).get("day") == 6, "interrupted save becomes the backup")
	Save.erase()
	_put(Save.file, bad)
	var corrupt := FileAccess.get_file_as_string(Save.file)
	sim.alive = false
	expect(not sim.wake_up() and not sim.alive and not sim.keep(), "no usable save fails closed")
	expect(FileAccess.get_file_as_string(Save.file) == corrupt and not FileAccess.file_exists(before), "no automatic replacement with day one")
	Save.erase()
	# One part of the house packs nonsense: it is left out, the life goes on.
	var odd := data.duplicate(true)
	odd.more = {"hours": {"known": {"shelf": "often"}}, "visits": {"visits": {"plumber": 2}, "last": {}, "hairs": 7}}
	expect(not Save.valid(odd) and Save.fault(odd.more.hours, Save.MORE.hours).begins_with(".known.shelf"), "the place is named: " + Save.fault(odd.more.hours, Save.MORE.hours))
	expect(Save.write(odd) and Save.read().day == 9 and not Save.read().more.has("hours") and int(Save.read().more.visits.hairs) == 7, "a broken part is not written, the rest is")
	Save.erase()
	odd.version = 1
	_put(Save.file, odd)
	expect(Save.read().get("day") == 9 and not Save.read().more.has("hours") and int(Save.read().today) == 1234, "a file with one broken part and no whole copy still opens")
	Save.erase()
	_put(Save.file, odd)
	_put(before, data.merged({"version": 1, "day": 8}, true))
	expect(Save.read().get("day") == 8, "but a whole copy comes first")
	Save.erase()
	# A directory in the backup slot forces the intermediate rename to fail.
	expect(Save.write(legacy), "wrote legacy save")
	var dir := DirAccess.open("user://")
	if expect(dir.make_dir(before) == OK, "blocked backup path"):
		expect(not Save.write(data) and Save._read(Save.file).get("day") == 6, "rotation failure leaves primary usable")
		expect(dir.remove(before) == OK, "removed test directory")
	Save.erase()
