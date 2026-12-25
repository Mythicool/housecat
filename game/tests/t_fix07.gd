extends Bench
## --auto=t_fix07 --mods=core,sim --life=fix07

class TestEye extends PetEye:
	# Substitute pixels only. Use the real cutter, JPEG encoder and deferred callback.
	var shade := 30

	func read(places: Array, path: String, done: Callable) -> bool:
		var size := Film.SIZE * Vector2i(COLS, RING / COLS)
		var pixels := PackedByteArray()
		pixels.resize(size.x * size.y * 4)
		shade += 5
		pixels.fill(shade)
		PetEye._cut(pixels, size, places, path, done)
		return true


var cams: PetCams


func _start() -> void:
	cams = PetCams.new()
	add_child(cams)
	cams.set_process(false)
	cams.eye.free()
	cams.eye = TestEye.new()
	cams.add_child(cams.eye)


func _capture(weight: float) -> Film:
	var f := Film.new()
	f.id = cams._next_id
	cams._next_id += 1
	f.born = Props.now()
	f.kind = &"run"
	f.weight = weight
	await cams._finish(f, [{"cam": PetCams.PetCam.new(), "place": 0, "spot": Vector2.ZERO}])
	return f  # The readback is complete but its deferred callback has not run yet.


func _files() -> int:
	return DirAccess.get_files_at(cams._dir).size()


func go() -> void:
	if not expect(World.is_test and World.arg("life") == "fix07", "isolated replay test profile"): return
	if World.cat == null:
		World.cat = Node3D.new()
		add_child(World.cat)
	_start()
	cams.unpack({})
	var candidate: Film
	for n in 12:
		candidate = await _capture(0.4)
		await wait(2)
		expect(cams._maybe == candidate and candidate.tex != null and _files() == 0, "provisional clip %d has a texture and no files" % candidate.id)
	candidate.born -= 26.0
	cams._on_run(300, ["Expired"], &"living")
	expect(cams.films.is_empty() and _files() == 0, "expired candidate cannot be promoted")
	candidate = await _capture(0.4)
	await wait(2)
	cams._on_run(300, ["Trick"], &"living")
	expect(cams.films == [candidate] and _files() == 1 and FileAccess.file_exists(cams.file_of(candidate)), "banked run saves the chosen clip once")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(cams.pack()))
	cams.free()
	_start()
	cams.unpack(saved)
	if not expect(cams.films.size() == 1 and cams.films[0].id == candidate.id and cams.films[0].tex != null and _files() == 1, "restart restores the single promoted JPEG"): return
	var original := FileAccess.get_file_as_bytes(cams.file_of(candidate))
	cams._next_id = candidate.id
	await _capture(0.9)
	cams.unpack(saved)
	await wait(2)
	expect(cams.films.size() == 1 and _files() == 1 and FileAccess.get_file_as_bytes(cams.file_of(candidate)) == original, "late result cannot replace a loaded film with the same ID")
	for n in 6:
		await _capture(0.8 + n * 0.02)
		await wait(2)
	await _capture(0.61)
	await wait(2)
	expect(cams.films.size() == PetCams.MOST and _files() == PetCams.MOST and not FileAccess.file_exists(cams.file_of(candidate)), "eviction and low-ranked rejection leave only six files")
	await _capture(0.4)
	await wait(2)
	await _capture(0.95)
	cams._film = Film.new()
	cams._on_morning(2)
	await wait(2)
	expect(cams._film == null and cams._maybe == null and cams.pack().films.is_empty() and _files() == 0, "morning clears active, provisional, kept and late films")
	await _capture(0.4)
	cams._on_morning(3)
	await wait(2)
	cams._on_run(400, ["Yesterday"], &"living")
	expect(cams._maybe == null and cams.films.is_empty() and _files() == 0, "a late provisional clip cannot enter the next day")
