class_name Save
extends RefCounted
## The life of the cat in one file, user://life.json. It is written under another name first and then renamed, and the version before stays as life_before.json. So there is always one whole file.

const FILE := "user://life.json"
const VERSION := 1

static var file := FILE          ## tests use their own, --life=name too


static func _paths() -> Array[String]:
	var stem := file.trim_suffix(".json")
	return [file, stem + "_new.json", stem + "_before.json"]


static func exists() -> bool:
	for path in _paths():
		if FileAccess.file_exists(path): return true
	return false


static func write(life: Dictionary) -> bool:
	if not valid(life): life = mend(life)
	if life.is_empty(): return false
	var paths := _paths()
	var fresh := paths[1]
	var before := paths[2]
	# After an interrupted rename the newest good life may be in _new.
	# Never open the only good copy for writing, even for a moment.
	var old := ""
	if not _read(file).is_empty(): old = file
	elif not _read(fresh).is_empty():
		old = fresh
		fresh = file.trim_suffix(".json") + "_writing.json"
	var data := life.duplicate()
	data["version"] = VERSION
	var f := FileAccess.open(fresh, FileAccess.WRITE)
	if f == null: return false
	var stored := f.store_string(JSON.stringify(data, "\t"))
	f.flush()
	var ok := f.get_error() == OK
	f.close()
	if not stored or not ok or _read(fresh).is_empty(): return false
	var dir := DirAccess.open("user://")
	if dir == null: return false
	if dir.dir_exists(file) or (old != "" and dir.dir_exists(before)): return false
	if old != file and FileAccess.file_exists(file) and dir.remove(file) != OK: return false
	if old != "":
		if FileAccess.file_exists(before) and dir.remove(before) != OK: return false
		if dir.rename(old, before) != OK: return false
	return dir.rename(fresh, file) == OK


## {} when there is no life yet.
static func read() -> Dictionary:
	for f in _paths():
		var d := _read(f)
		if not d.is_empty(): return d
	for f in _paths():                               # no copy is whole: better a life without one of its parts than none
		var d := mend(_raw(f))
		if not d.is_empty(): return d
	return {}


static func _raw(path: String) -> Dictionary:
	if not FileAccess.file_exists(path): return {}
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_string(path)) != OK or not j.data is Dictionary: return {}
	return j.data if j.data.has("version") else {}


static func _read(path: String) -> Dictionary:
	var d := _raw(path)
	return d if not d.is_empty() and valid(d) else {}


## A part of the house (a keeper of Sim) that packs nonsense must not cost the player the whole life. It is left out, the rest stays. {} when the life itself is broken.
static func mend(life: Dictionary) -> Dictionary:
	if life.is_empty() or not life.get("more") is Dictionary: return {}
	var d := life.duplicate()
	d["more"] = {}
	if not valid(d): return {}
	for part: Variant in life.more:
		if valid({"day": 1, "more": {part: life.more[part]}}): d.more[part] = life.more[part]
		else: push_warning("Save: \"%s\" is left out, it does not fit at %s" % [part, fault(life.more[part], MORE.get(part, MORE["*"]))])
	return d


## Where a value does not fit its sample, as a path, or "". For the one who has to repair it.
static func fault(value: Variant, sample: Variant) -> String:
	if _matches(value, sample): return ""
	if value is Dictionary and sample is Dictionary:
		for key: Variant in value:
			var s: Variant = sample.get(key, sample.get("*"))
			if s != null and not _matches(value[key], s): return ".%s%s" % [key, fault(value[key], s)]
	elif value is Array and sample is Array and not sample.is_empty() and (sample.size() == 1 or sample.size() == value.size()):
		for i in value.size():
			var s: Variant = sample[0 if sample.size() == 1 else i]
			if not _matches(value[i], s): return "[%d]%s" % [i, fault(value[i], s)]
	return " (%s)" % str(value).left(40)


# A sample gives the type of each optional field. A one-item array describes
# a list, longer arrays describe fixed rows, and "*" covers dynamic keys.
# Keep this independent of live nodes: the title and backup rotation need
# the very same checks as Sim._unpack, before any signals can fire.
const WISH := {"id": "", "have": 0, "done": false, "seen": [""]}
const RECORD := {"points": 0, "day": 0, "room": "", "words": [""]}
const MEMORY := {"*": {"at": [0.0, 0.0, 0.0], "color": "", "title": "", "name": "", "yaw": 0.0, "level": 0}}
const FILM := {
	"id": 0, "weight": 0.0, "kind": "", "words": "", "day": 0, "hour": 0.0, "nr": 0, "best": 0,
	"spots": [[0.0, 0.0]], "crimes": [{"words": "", "points": 0, "seen": false}], "seen": false,
}
const MORE := {
	"*": {"at": [0.0]}, "sleds": {"*": {"at": [0.0]}}, "clock": {"woke": 0},
	"charms": {"bells": [""], "worn": [""]}, "hours": {"known": {"*": 0}},
	"tricks": {
		"records": {"rooms": {"*": RECORD}, "best": RECORD}, "dares": {"open": [""], "done": {"*": 0}},
		"found": {"*": ""}, "today": {"best": 0, "words": [""], "room": "", "runs": 0, "slips": 0,
			"thrown": 0, "innocent": 0, "broken": [""], "dares": [""], "found": [""]},
	},
	"album": {"shots": [{"file": "", "words": "", "day": 0, "diary": false}], "next": 0},
	"replay": {"films": [FILM], "next": 0, "shown": 0, "cams": [[0.0]]},
	"visits": {"visits": {"*": 0}, "last": {"*": 0}, "hairs": 0},
	"ghosts": {"best": 0, "lives": 0, "mirror": false, "known": {"*": 0}},
	"rival": {"day": 0, "won": false, "wins": 0, "losses": 0, "truces": 0, "sung": 0},
	"visitor": {"night": 0, "date": "", "visits": 0, "due": false, "prints": [[0.0]], "presents": [[0.0]],
		"gift": {"gift": ["", 0.0, 0.0, 0.0], "cap": [0.0]}},
	"gadgets": {
		"bag": {"brought": 0, "stage": "", "at": [0.0]}, "baguette": {"at": [0.0]},
		"bubbles": {"day": 0, "bits": 0, "done": false, "at": [0.0]},
		"labels": {"list": [{"kind": "", "host": "", "side": 0, "at": [0.0]}]},
	},
	"social": {
		"memory": {"today": MEMORY, "stands": MEMORY, "level": 0, "pushed": false, "told": {"*": false}},
		"photo": {"day": 0, "photos": [{"day": 0, "what": "", "jpg": ""}]}, "blame": {"talks": 0},
	},
	"office": {
		"copier": {"made": 0, "poses": [""]}, "copies": {"found": 0},
		"call": {"present": 0}, "boss": {"boss": false},
	},
	"secrets": {
		"found": [""], "catnip": {"bag": 0, "tin": 0}, "chicken": {"eaten": 0, "bones_day": 0, "bones": [0.0]},
		"council": {"night": 0, "crowned": false, "held": 0}, "mum": {"day": 0, "talks": 0},
		"goods": {"trampolines": [[0.0, 0.0]]},
		"order": {"visits": 0, "today": 0, "used": [""], "coming": [["", 0.0]], "here": [["", 0.0, 0.0]]},
	},
}
const LIFE := {
	"version": 0, "name": "", "day": 0, "hour": 0.0, "needs": {"*": 0.0}, "seconds": 0.0,
	"wishes": {"today": [WISH], "plans": [WISH], "done": {"*": 0}}, "unlocked": [""],
	"wear": {"coat": "", "collar": "", "head": ""}, "stats": {"*": 0},
	"today": 0, "best": {"words": "", "points": 0, "kind": "", "what": ""}, "count": 0,
	"longest": 0, "ever": {"*": 0}, "hints": {"*": 0}, "awake_day": 0, "told_day": 0,
	"special": "", "special_at": 0.0, "words": [""], "feelings": [0.0], "more": MORE,
}


static func _matches(value: Variant, sample: Variant) -> bool:
	match typeof(sample):
		TYPE_DICTIONARY:
			if not value is Dictionary: return false
			for key: Variant in value:
				if sample.has(key):
					if not _matches(value[key], sample[key]): return false
				elif sample.has("*") and not _matches(value[key], sample["*"]): return false
			return true
		TYPE_ARRAY:
			if not value is Array: return false
			if sample.size() > 1 and value.size() != sample.size(): return false
			for i in value.size():
				if not _matches(value[i], sample[0 if sample.size() == 1 else i]): return false
			return true
		TYPE_INT:
			# JSON decodes whole numbers as floats too.
			return value is int or (value is float and is_finite(value) and value == int(value))
		TYPE_FLOAT: return value is int or (value is float and is_finite(value))
		TYPE_STRING: return value is String or value is StringName
		_: return typeof(value) == typeof(sample)


static func valid(d: Dictionary) -> bool:
	if not _matches(d, LIFE) or d.get("version", VERSION) != VERSION: return false
	if d.get("day", 0) < 1 or d.get("hour", 0.0) < 0.0 or d.get("hour", 0.0) >= 24.0: return false
	if d.get("feelings", []).size() not in [0, 2]: return false
	var best: Dictionary = d.get("best", {})
	if not best.is_empty() and not best.has_all(["words", "points"]): return false
	var wishes: Dictionary = d.get("wishes", {})
	for group: String in ["today", "plans"]:
		for w: Dictionary in wishes.get(group, []):
			if not w.has_all(["id", "have", "done", "seen"]): return false
	var more: Dictionary = d.get("more", {})
	var records: Dictionary = more.get("tricks", {}).get("records", {})
	for room: Dictionary in records.get("rooms", {}).values():
		if not room.has("points"): return false
	var run: Dictionary = records.get("best", {})
	if not run.is_empty() and not run.has("points"): return false
	var memory: Dictionary = more.get("social", {}).get("memory", {})
	for group: String in ["today", "stands"]:
		var items: Dictionary = memory.get(group, {})
		if items.has("mug") and not items.mug.has_all(["title", "color"]): return false
		if items.has("vase") and not items.vase.has("title"): return false
		if items.has("drawer") and not items.drawer.has_all(["name", "at"]): return false
		if items.has("counter") and not items.counter.has("at"): return false
		if group == "stands" and items.has("counter") and not items.counter.has("level"): return false
	var boot: Variant = more.get("visitor", {}).get("boot")
	var duck: Variant = more.get("secrets", {}).get("goods", {}).get("duck")
	if boot != null and not _matches(boot, [0.0, 0.0, 0.0, 0.0]): return false
	if duck != null and not _matches(duck, [0.0, 0.0, 0.0]): return false
	var gallery: Variant = more.get("office", {}).get("copies", {}).get("gallery", [])
	if not gallery is Array: return false
	for copy: Variant in gallery:
		if not copy is Array: return false
		for row: Variant in copy:
			if not row is Array: return false
			if row.size() == 1 and row[0] is String: continue
			if row.size() != 10 or not _matches(row, [0.0]): return false
	return true


## In-memory snapshots can omit broken media entries. Disk candidates always
## go through valid() intact so a damaged file cannot displace a good backup.
static func clean_snapshot(d: Dictionary) -> Dictionary:
	if d.has("version") or not d.get("more") is Dictionary: return d
	var copy := d.duplicate(true)
	for part: String in ["album", "replay"]:
		var key := "shots" if part == "album" else "films"
		var section: Variant = copy.more.get(part)
		if not section is Dictionary or not section.get(key) is Array: continue
		section[key] = section[key].filter(func(row: Variant) -> bool: return _matches(row, MORE[part][key][0]))
	return copy


static func erase() -> void:
	var dir := DirAccess.open("user://")
	var paths := _paths()
	paths.append(file.trim_suffix(".json") + "_writing.json")
	for f in paths:
		if FileAccess.file_exists(f): dir.remove(f)
