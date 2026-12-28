extends Node3D
## Parcel recognition by pose. The live x-ray follows the skeleton until it leaves the beam.
signal scanned(what: StringName, words: String)

const ORDER := 23
const Depot := preload("res://src/depot/depot.gd")
const Arch := preload("res://src/depot/labels/arch.gd")
const GUESSES := {
	&"bread": "BREAD, 4.2 KG", &"cushion": "CUSHION.\nBREATHES.", &"vase": "VASE, HAIRY",
	&"scarf": "SCARF, WARM", &"parcel": "PARCEL\nWITHOUT BOX",
	&"box": "BOX\nWITHOUT PARCEL", &"cat": "ITEM: CAT"
}
const LINKS := [
	"spine1","spine2","spine3","chest","neck1","neck2","head","jaw","ear_l","ear_r",
	"upperarm_l","forearm_l","hand_l","toes_l","upperarm_r","forearm_r","hand_r","toes_r",
	"shin_l","hock_l","foot_l","shin_r","hock_r","foot_r","tail1","tail2","tail3","tail4","tail5","tail6","tail7","tail8"
]
var _depot: Node3D
var _cat: Cat
var _body: CatBody
var _arch: Arch
var _item: StringName = &""
var _known := false
var _here := false
var _with := false
var _turn := 0.0
var _counter := 0.0
var _shown := -1
var _box := 0
var _refresh := 0.0
var _watch := 0.0
var _look: Variant
var _interval := 0.0
var _head := -1
var _spans: Array[Vector2i] = []
var _lines := PackedVector4Array()
var _pose := PackedVector2Array()


func build(depot: Node3D) -> void:
	_depot = depot
	_cat = World.cat
	_body = _cat.get_node_or_null(^"Body") as CatBody
	_arch = Arch.new()
	add_child(_arch)
	_arch.position = Depot.at(0,2,13)
	await _arch.build(depot)
	add_to_group(&"depot_look")
	if _body and _body.skel:
		var rig := _body.skel
		_head = rig.find_bone("head")
		_pose.resize(rig.get_bone_count())
		for bone: String in LINKS:
			var tip := rig.find_bone(bone)
			_spans.append(Vector2i(rig.get_bone_parent(tip),tip))
		_lines.resize(_spans.size())
	var sort: Node = depot.part(&"sort")
	if sort and sort.has_signal(&"built"): sort.connect(&"built",understood)
	var belts: Node = depot.part(&"belts")
	if belts and belts.has_signal(&"passed"): belts.connect(&"passed",_passed)
	depot.restored.connect(_read)
	_read()


func wake() -> void:
	_read()


func sleep() -> void:
	_here = false
	_item = &""
	_counter = 0.0
	_watch = 0.0
	_look = null
	_box = 0


func _read() -> void:
	_known = _depot.kept(&"scanner").get("known",false)
	_arch.days(days())
	_shown = days()
	var labels: Node = _depot.part(&"labels")
	if labels and labels.has_method(&"unlock"): labels.unlock(_known)
	_arch.screen.set_shader_parameter("item",0)
	_arch.text("ITEM NOT KNOWN" if not _known else "ITEM: CAT")


func days() -> int:
	var saved: Dictionary = _depot.kept(&"scanner")
	if not saved.has("scan_day"): return 2190
	return maxi(0,World.clock.day-int(saved.scan_day))


func guess() -> StringName: return _item


func say_on_screen(words: String) -> void:
	_arch.text(words)


func understood() -> void:
	if _known: return
	_known = true
	_depot.kept(&"scanner")["known"] = true
	var labels: Node = _depot.part(&"labels")
	if labels and labels.has_method(&"unlock"): labels.unlock()
	_record(&"cat",false)
	_depot.voice("Item CAT", &"offended")


func stare(at: Variant, seconds: float) -> void:
	_look = at
	_watch = seconds


func _scan_cat() -> StringName:
	if _known: return &"cat"
	match _cat.pose:
		&"loaf": return &"bread"
		&"sleep",&"lie",&"curl": return &"cushion"
		&"sit": return &"vase"
		&"flop",&"limp": return &"scarf"
	return &"parcel"


func _passed(thing: Variant, where: StringName) -> void:
	# A distant parcel on the belt is a MultiMesh instance with no body.
	if thing != null or where != &"scanner" or _here or not _depot.inside: return
	if not _depot.is_travelling and not _depot.pulse.is_stopped(): _record(&"box",false)


func _record(what: StringName, extra: bool) -> void:
	_item = what
	_with = extra
	var words: String = GUESSES[what]
	_arch.text(words,extra)
	_arch.screen.set_shader_parameter("item",2 if what == &"box" else 1)
	Sfx.play(&"depot_scan" if _depot.part(&"sound") else &"beep",_arch.global_position)
	if what != &"box":
		if _depot.disguise != &"box": _depot.disguise = what
		var saved: Dictionary = _depot.kept(&"scanner")
		if not saved.has("scan_day"):
			saved["scan_day"] = World.clock.day
			_counter = .95
			Sfx.play(&"depot_counter" if _depot.part(&"sound") else &"switch",_arch.global_position)
			Bus.trick.emit(&"depot_scan","Item not known",20,_cat.global_position)
		var seen: Array = saved.get("guesses",[])
		if not seen.has(String(what)):
			seen.append(String(what))
			saved["guesses"] = seen
			Bus.trick.emit(&"depot_guess",words.replace("\n"," "),30,_cat.global_position)
	scanned.emit(what,words.replace("\n"," ")+(" + 1" if extra else ""))


func _physics_process(dt: float) -> void:
	if _depot == null or not _depot.inside or _depot.is_travelling: return
	if _counter > 0.0:
		_counter = maxf(0.0,_counter-dt)
		var n := roundi(2190.0*pow(ceilf(16.0*_counter)/16.0,2.0))
		if n != _shown:
			_arch.days(n)
			_shown = n
	if _depot.pulse.is_stopped(): return
	var delta := _cat.global_position-_arch.global_position
	if absf(delta.z) < .59 and absf(delta.x) < .67 and delta.y > -.09 and delta.y < 1.04:
		var what := _scan_cat()
		if not _here or _item != what or _with != is_instance_valid(_cat.holding):
			_record(what,is_instance_valid(_cat.holding))
		_here = true
		_box = 0
		return
	_here = false
	# Near the player the belt parcels become ordinary loose bodies.
	_interval -= dt
	if _interval <= 0.0:
		_interval = .10
		var current := 0
		for p in Props.near(_arch.global_position + Vector3.UP*.24,.80):
			if p.is_broken or p.carried or not p.has_meta(&"depot"): continue
			if absf(p.global_position.z-13.0) > .5: continue
			current = p.get_instance_id()
			if _box != current: _record(&"box",false)
			break
		_box = current


func _process(dt: float) -> void:
	if _depot == null or not _depot.inside: return
	var stop: bool = _depot.pulse.is_stopped()
	if not stop: _turn += dt*5.4
	var sweep := .41*sin(_turn)
	var target := _arch.global_position + Vector3.BACK*sweep
	if _watch > 0.0:
		_watch -= dt
		if _look is Vector3: target = _look
		elif is_instance_valid(_look): target = _look.global_position + Vector3.UP*.14
	var dir := target - _arch.eye.global_position
	if dir.length_squared() > .001: _arch.eye.look_at(target,Vector3.RIGHT if absf(dir.normalized().x)<.98 else Vector3.UP)
	_arch.laser.set_shader_parameter("sweep",sweep)
	_refresh -= dt
	if _here and _refresh <= 0.0:
		_refresh = .05
		_xray()


func _project(p: Vector3) -> Vector2:
	# A little three-quarter perspective separates the left and right feet.
	return Vector2(-p.z+.079+.33*p.x,.205-p.y+.14*p.x)


func _xray() -> void:
	if _head < 0: return
	var rig := _body.skel
	for i in _pose.size():
		_pose[i] = _project(rig.get_bone_global_pose(i).origin)
	for i in _spans.size():
		var a := _pose[_spans[i].x]
		var b := _pose[_spans[i].y]
		_lines[i] = Vector4(a.x,a.y,b.x,b.y)
	var bell := Vector2(-4,-4)
	if _body.collar and _body.bell: bell = _project(rig.to_local(_body.bell.global_position))
	_arch.screen.set_shader_parameter("bones",_lines)
	_arch.screen.set_shader_parameter("skull",_pose[_head])
	_arch.screen.set_shader_parameter("bell",bell)
