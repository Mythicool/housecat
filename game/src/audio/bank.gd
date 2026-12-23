class_name Bank
extends RefCounted
## All finished sounds in memory. The first start works them out (recipes on all cores, samples on the graphics card), later starts read them from user://cache/sound.
## Runs in the thread of Sfx.

const CACHE := "user://cache/sound/"
const PIECES := 7                              ## how many parts are written at the same time
const LONG := ["hairball", "kettle", "coffee", "car", "church_bell", "flush", "printer", "snore", "wind_gust", "doorbell", "snow_slide"]        ## not loops, but long: they are worked out together with the loops

var takes := {}                                ## name -> Array of [AudioStreamWAV, loudness in dB]
var rows := SoundNames.all()                   ## name -> row of the table
var seconds := 0.0                             ## how long the last build took
var from_cache := false
var bytes := 0
var log_text := ""
var _unsaved := ""


## Fills the bank. tell(share) shows the progress. y must be open.
func fill(y: Synth, tell: Callable) -> void:
	var t0 := Time.get_ticks_usec()
	var file := CACHE + "bank_%s.bin" % _key()
	from_cache = _load(file)
	if not from_cache:
		_build(y, tell)
		if not y.failed: _unsaved = file
	seconds = (Time.get_ticks_usec() - t0) / 1e6
	tell.call(1.0)


func _build(y: Synth, tell: Callable) -> void:
	var parts: Array[Array] = []
	for i in PIECES + 1: parts.append([])
	var weight := PackedInt32Array()
	weight.resize(PIECES + 1)
	for n: StringName in rows:
		var row: Array = rows[n]
		var p := 0
		if not row[5].has("loop") and not String(n) in LONG:
			for i in range(1, PIECES + 1):
				if p == 0 or weight[i] < weight[p]: p = i
		weight[p] += row[3]
		parts[p].append(n)
	var scores: Array[Score] = []
	var jobs := PackedInt32Array()
	for p in parts:
		var s := Score.new()
		scores.append(s)
		jobs.append(WorkerThreadPool.add_task(_write.bind(s, p), true, "sounds"))
	y.warm()
	var running := -1
	for i in jobs.size() + 1:                  # while the card works on one part, the next one is made ready
		if i < jobs.size(): WorkerThreadPool.wait_for_task_completion(jobs[i])
		if running >= 0: _keep(parts[running], y.finish())
		running = i
		if i < jobs.size(): y.begin(scores[i])
		tell.call((i + 1.0) / (jobs.size() + 1.0))
	log_text = y.log_text


## Runs the recipes of some names. Every take has its own fixed chance, so a sound is the same on every computer.
func _write(s: Score, names: Array) -> void:
	for n: StringName in names: write_one(s, n)


func write_one(s: Score, n: StringName) -> void:
	var row: Array = rows[n]
	var maker: GDScript = load("res://src/audio/make_%s.gd" % row[0])
	for i: int in row[3]:
		s.turn = i
		s.rng.seed = hash(String(n)) + i * 7919
		maker.call(row[1], s, row[2])


func _keep(names: Array, made: Array[Dictionary]) -> void:
	var k := 0
	for n: StringName in names:
		var list := []
		for i: int in rows[n][3]:
			if k >= made.size(): break
			var one := made[k]
			list.append([wav(one.pcm, one.loop), one.average if one.loop else one.loud])
			bytes += one.pcm.size()
			k += 1
		takes[n] = list


static func wav(pcm: PackedByteArray, looped := false) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = 44100
	w.data = pcm
	if looped:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = pcm.size() / 2
	return w


# =====================================================================  on disk

## Everything that decides how a sound in the bank is: recipes, sound programs, and what packs and keeps them.
static func sources() -> PackedStringArray:
	var list := PackedStringArray()
	for d: String in ["res://src/audio", "res://shaders/audio"]:
		for f in DirAccess.get_files_at(d):
			if f.ends_with(".uid"): continue
			if d.ends_with("shaders/audio") or f.begins_with("make_") or f.get_basename() in ["score", "names", "synth", "bank"]: list.append(d.path_join(f))
	return list


## Changes whenever one of them changes.
func _key() -> String:
	var all := Engine.get_version_info().string as String
	for f in sources(): all += FileAccess.get_md5(f)
	return all.md5_text().left(12)


func _load(file: String) -> bool:
	if not FileAccess.file_exists(file): return false
	var f := FileAccess.open(file, FileAccess.READ)
	var list: Variant = f.get_var()
	if not list is Dictionary: return false
	var need := f.get_position()
	for n: StringName in rows:                 # nothing is taken from a file that is not whole
		if not list.has(n) or (list[n] as Array).size() != int(rows[n][3]): return false
		for one: Array in list[n]: need += one[0]
	if f.get_length() != need: return false
	for n: StringName in list:
		var out := []
		for one: Array in list[n]:
			out.append([wav(f.get_buffer(one[0]), one[1]), one[2]])
			bytes += one[0]
		takes[n] = out
	return true


## Keeps a new bank for the next start (80 MB, half a second). Sfx calls it when the game can already play.
func save() -> void:
	if _unsaved == "": return
	DirAccess.make_dir_recursive_absolute(CACHE)
	for old in DirAccess.get_files_at(CACHE):
		if old.begins_with("bank_"): DirAccess.remove_absolute(CACHE + old)
	var list := {}
	for n: StringName in takes: list[n] = takes[n].map(func(t: Array) -> Array: return [t[0].data.size(), t[0].loop_mode != AudioStreamWAV.LOOP_DISABLED, t[1]])
	var f := FileAccess.open(_unsaved + ".new", FileAccess.WRITE)
	if f == null: return
	f.store_var(list)
	for n: StringName in takes:
		for t: Array in takes[n]: f.store_buffer(t[0].data)
	var whole := f.get_error() == OK           # else the disk is full
	f.close()
	if whole: DirAccess.rename_absolute(_unsaved + ".new", _unsaved)
	else: DirAccess.remove_absolute(_unsaved + ".new")
	_unsaved = ""
