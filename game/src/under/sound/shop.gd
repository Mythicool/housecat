extends RefCounted
## The workshop: all sounds of list.gd, worked out once by the graphics card in the sound thread of the game (Sfx.work), kept in user://cache/under, read from there at every later start.
##   await shop.build(under)          returns when everything is handed over. The sounds come in a few seconds later, until then a name is silent
##   shop.pick(&"tick")               [stream, its own loudness in dB], another take than the last time, or [] when there is none
## Without a window or without the part "audio" there is no sound thread: then it stays empty, and nobody has to ask why.

const List := preload("res://src/under/sound/list.gd")
const Trio := preload("res://src/under/sound/trio.gd")
const MAKERS := {"hall": preload("res://src/under/sound/make_hall.gd"), "above": preload("res://src/under/sound/make_above.gd"), "machines": preload("res://src/under/sound/make_machines.gd"), "things": preload("res://src/under/sound/make_things.gd")}
const OWN := "res://src/under/sound"
const HOME := "user://cache/under/"
const TALL: Array[StringName] = [&"pan", &"fall_wood", &"fall_metal", &"fall_china", &"fall_soft"]          ## the near walls lift the peaks of these to the edge
const EDGE := 0.88                       ## of full scale
const AT_ONCE := 22.0                    ## seconds of sound in one job. The trio of the house needs the same thread every quarter of a second

var takes := {}                          ## name -> [[stream, loudness], ...]
var is_full := false
var from_cache := false
var bytes := 0
var card_ms := 0.0                       ## time in the sound thread, for the tests
var _last := {}
var _left := 0                           ## jobs that are not back yet
var _file := ""
var _saver: Thread
var _closed := false


func build(under: Node3D) -> void:
	if Sfx.bank == null: return
	var found := []
	await under.call(&"aside", func() -> void:
		_file = HOME + "sound_%s.bin" % _key()
		found.append(_read(_carried(_file))))
	if not (found[0] as Dictionary).is_empty():
		from_cache = true
		_come_in(found[0], 0.0)
		is_full = true
		return
	var names: Array[StringName] = []
	for n: StringName in List.ROWS: if List.ROWS[n][0] != "press": names.append(n)
	_left = 1
	while not names.is_empty():
		var s := Score.new()
		var now: Array[StringName] = []
		await under.call(&"aside", func() -> void:
			while not names.is_empty() and s.out * 2.0 / Score.SR < AT_ONCE:
				now.append(names.pop_front())
				_write(s, now.back()))
		_left += 1
		Sfx.work(_render.bind(s, now, _back))
	if Sfx.bank: Sfx.work(Trio.press.bind(Trio.Press.new(Sfx.bank), _pressed))


## A finished program can bring its sounds along. Only a newer house knows where they lie, so it is asked by name: with an older one everything comes from the cache, as always.
static func _carried(file: String) -> String:
	var keep: GDScript = load("res://src/gen/keep.gd")
	return keep.call(&"source", file) if keep.has_method(&"source") else file


## Every take has its own fixed chance, so a sound is the same on every computer.
static func _write(s: Score, n: StringName) -> void:
	var row: Array = List.ROWS[n]
	for i: int in row[3]:
		s.turn = i
		s.rng.seed = hash(String(n)) + i * 7919
		(MAKERS[row[0]] as GDScript).call(row[1], s, row[2])
	s.close()


## In the sound thread. It knows nothing of this object: the game can end while the job waits.
static func _render(y: Synth, s: Score, names: Array[StringName], done: Callable) -> void:
	var t0 := Time.get_ticks_usec()
	var made := y.render(s)
	var list := {}
	var k := 0
	for n in names:
		var one := []
		for i: int in List.ROWS[n][3]:
			if k >= made.size(): return
			var down := _lower(made[k].pcm) if n in TALL else 0.0
			one.append([Bank.wav(made[k].pcm, made[k].loop), (made[k].average if made[k].loop else made[k].loud) + down])
			k += 1
		list[n] = one
	if done.is_valid(): done.call_deferred(list, (Time.get_ticks_usec() - t0) / 1000.0)


## Takes the peak down to EDGE. Returns by how many dB, so that it is played as loud as before.
static func _lower(pcm: PackedByteArray) -> float:
	var top := 0
	for i in range(0, pcm.size() - 1, 2): top = maxi(top, absi(pcm.decode_s16(i)))
	var much := EDGE * 32767.0 / maxi(top, 1)
	if much >= 1.0: return 0.0
	for i in range(0, pcm.size() - 1, 2): pcm.encode_s16(i, int(pcm.decode_s16(i) * much))
	return linear_to_db(much)


func _back(list: Dictionary, ms: float) -> void:
	if _closed: return
	_come_in(list, ms)
	_left -= 1
	if _left == 0: _keep()


## The song for the records. Its last touch is arithmetic and gets a thread of its own, and so does the writing.
func _pressed(raw: PackedVector2Array, ms: float) -> void:
	card_ms += ms
	if _closed or raw.is_empty(): return
	_saver = Thread.new()
	_saver.start(_master.bind(raw, _back))


static func _master(raw: PackedVector2Array, done: Callable) -> void:
	var list := Trio.master(raw)
	if done.is_valid(): done.call_deferred(list, 0.0)


func _come_in(list: Dictionary, ms: float) -> void:
	card_ms += ms
	for n: StringName in list:
		takes[n] = list[n]
		for t: Array in list[n]: bytes += (t[0] as AudioStreamWAV).data.size()


func _keep() -> void:
	is_full = true
	_join()
	var list := takes.duplicate()
	var file := _file
	_saver = Thread.new()
	_saver.start(func() -> void:
		if _save(file, list): Keep.only(file, "sound_"))


## Before the game ends.
func close() -> void:
	_closed = true
	_join()


func _join() -> void:
	if _saver and _saver.is_started(): _saver.wait_to_finish()
	_saver = null


func pick(n: StringName) -> Array:
	if not takes.has(n): return []
	var list: Array = takes[n]
	var i := randi() % list.size()
	if list.size() > 1 and i == int(_last.get(n, -1)): i = (i + 1) % list.size()
	_last[n] = i
	return list[i]


# --- on disk ---

## Changes with every recipe here, and with whatever the game changes in its synthesizer.
static func _key() -> String:
	var all := str(Engine.get_version_info().string)
	for f in DirAccess.get_files_at(OWN): if not f.ends_with(".uid"): all += FileAccess.get_md5(OWN.path_join(f))
	for f in Bank.sources(): all += FileAccess.get_md5(f)
	for f in DirAccess.get_files_at("res://src/audio"):
		if f.begins_with("band.gd") and not f.ends_with(".uid"): all += FileAccess.get_md5("res://src/audio/" + f)
	return all.md5_text().left(12)


static func _save(file: String, list: Dictionary) -> bool:
	var head := {}
	for n: StringName in list: head[n] = list[n].map(func(t: Array) -> Array: return [t[0].data.size(), t[0].loop_mode != AudioStreamWAV.LOOP_DISABLED, t[1], t[0].mix_rate])
	return Keep.write(file, func(f: FileAccess) -> void:
		f.store_var(head)
		for n: StringName in list: for t: Array in list[n]: f.store_buffer(t[0].data))


## {} when the file is not there or not whole.
static func _read(file: String) -> Dictionary:
	var f := FileAccess.open(file, FileAccess.READ) if FileAccess.file_exists(file) else null
	if f == null or f.get_length() < 4 or f.get_length() > 40 * 1024 * 1024: return {}
	var head: Variant = f.get_var()
	if not head is Dictionary or head.size() != List.ROWS.size(): return {}
	var need := f.get_position()
	for n: StringName in List.ROWS:
		if not head.has(n) or not head[n] is Array or head[n].size() != int(List.ROWS[n][3]): return {}
		for one: Variant in head[n]:
			if not one is Array or one.size() != 4: return {}
			if not one[0] is int or one[0] <= 0 or one[0] % 2 != 0 or one[0] > f.get_length(): return {}
			if not one[1] is bool or not one[2] is float or not is_finite(one[2]): return {}
			if one[3] not in [44100, Trio.RATE]: return {}
			need += int(one[0])
	if f.get_length() != need: return {}
	var out := {}
	for n: StringName in head:
		var list := []
		for one: Array in head[n]:
			var w := Bank.wav(f.get_buffer(one[0]), one[1])
			w.mix_rate = one[3]
			list.append([w, one[2]])
		out[n] = list
	return out
