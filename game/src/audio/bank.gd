class_name Bank
extends RefCounted
## All finished sounds in memory. The first start works them out (recipes on all cores, samples on the graphics card), later starts read them from user://cache/sound.
## Runs in the thread of Sfx.

const CACHE := "user://cache/sound/"
const BANK_FILE := r"\Abank_[0-9a-f]{12}\.bin\z"
const PIECES := 7                              ## how many parts are written at the same time
const LONG := ["hairball", "kettle", "coffee", "car", "church_bell", "flush", "printer", "snore", "wind_gust", "doorbell", "snow_slide", "gong", "sonic_meow", "bell_found"]        ## not loops, but long: they are worked out together with the loops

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
	_unsaved = ""
	var file := CACHE + "bank_%s.bin" % _key()
	from_cache = _load(Keep.source(file))
	if from_cache:
		if Keep._can_make(): _trim(file)
	else:
		_build(y, tell)
		if not y.failed: _unsaved = file
	seconds = (Time.get_ticks_usec() - t0) / 1e6
	tell.call(1.0)


func _build(y: Synth, tell: Callable) -> void:
	var parts: Array[Array] = []
	# Resolve each recipe once on the sound thread. The score writers share only the finished scripts.
	var makers := {}
	for i in PIECES + 1: parts.append([])
	var weight := PackedInt32Array()
	weight.resize(PIECES + 1)
	for n: StringName in rows:
		var row: Array = rows[n]
		if not makers.has(row[0]): makers[row[0]] = load("res://src/audio/make_%s.gd" % row[0])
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
		jobs.append(WorkerThreadPool.add_task(_write.bind(s, p, makers), true, "sounds"))
	y.warm()
	var running := -1
	for i in jobs.size() + 1:                  # while the card works on one part, the next one is made ready
		if i < jobs.size(): WorkerThreadPool.wait_for_task_completion(jobs[i])
		if running >= 0:
			var made := y.finish()
			if not y.failed and not _keep(parts[running], made): y.failed = true
		running = i
		if not y.failed and i < jobs.size(): y.begin(scores[i])
		tell.call((i + 1.0) / (jobs.size() + 1.0))
	if y.failed:
		takes.clear()
		bytes = 0
	log_text = y.log_text


## Runs the recipes of some names. Every take has its own fixed chance, so a sound is the same on every computer.
func _write(s: Score, names: Array, makers: Dictionary) -> void:
	for n: StringName in names: write_one(s, n, makers[rows[n][0]])


func write_one(s: Score, n: StringName, maker: GDScript = null) -> void:
	var row: Array = rows[n]
	if maker == null: maker = load("res://src/audio/make_%s.gd" % row[0])
	for i: int in row[3]:
		s.turn = i
		s.rng.seed = hash(String(n)) + i * 7919
		maker.call(row[1], s, row[2])


func _keep(names: Array, made: Array[Dictionary]) -> bool:
	var k := 0
	for n: StringName in names:
		var list := []
		for i: int in rows[n][3]:
			if k >= made.size(): return false
			var one := made[k]
			list.append([wav(one.pcm, one.loop), one.average if one.loop else one.loud])
			bytes += one.pcm.size()
			k += 1
		takes[n] = list
	return k == made.size()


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
	if f == null: return false                 # another version can retire this bank between the two calls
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


## Only after a successful read or atomic write. Leave other sounds and every writer's .new file alone.
static func _trim(file: String, home := "user://") -> void:
	if file.get_base_dir() != home.path_join("cache/sound"): return
	var root := DirAccess.open(home)
	if root == null or root.is_link("cache") or root.is_link("cache/sound"): return
	Keep.prune(file, "bank_", 1, RegEx.create_from_string(BANK_FILE))


## Keeps a new bank for the next start (80 MB, half a second). Sfx calls it when the game can already play.
func save() -> void:
	if _unsaved == "": return
	var list := {}
	for n: StringName in takes: list[n] = takes[n].map(func(t: Array) -> Array: return [t[0].data.size(), t[0].loop_mode != AudioStreamWAV.LOOP_DISABLED, t[1]])
	var saved := Keep.write(_unsaved, func(f: FileAccess) -> void:
		f.store_var(list)
		for n: StringName in takes:
			for t: Array in takes[n]: f.store_buffer(t[0].data))
	if saved: _trim(_unsaved)
	_unsaved = ""
