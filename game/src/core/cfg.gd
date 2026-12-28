extends Node
## Autoload "Cfg". Settings of the player, kept in user://settings.cfg. Read with Cfg.v("audio/master"), listen to Cfg.changed.

signal changed(key: String)

const FILE := "user://settings.cfg"
const DEFAULTS := {
	"video/fullscreen": true, "video/vsync": true, "video/quality": 2,     # quality: 0 low, 1 medium, 2 high, 3 ultra
	"video/render_scale": 0.0,                                             # 0 = choose from the quality
	"video/fov": 62.0, "video/motion_blur": true, "video/film_grain": true, "video/shake": 1.0,
	"audio/master": 0.9, "audio/effects": 1.0, "audio/voice": 1.0, "audio/music": 0.7, "audio/ambience": 0.9,
	"control/mouse": 1.0, "control/invert_y": false, "control/stick": 1.0, "control/vibration": true,
	"game/cat_name": "Smokey", "game/subtitles": true, "game/hints": true, "game/christmas": true, "game/slow_motion": true,
}
var _v := {}
var _next_start := {}            ## saved choices that must not affect live readers such as MoverLamps


func _ready() -> void:
	_v = DEFAULTS.duplicate()
	var f := ConfigFile.new()
	if OS.get_cmdline_user_args().has("--fresh") or f.load(FILE) != OK: return
	for k: String in DEFAULTS:
		var p := k.split("/")
		_v[k] = f.get_value(p[0], p[1], DEFAULTS[k])


func v(key: String) -> Variant:
	return _v.get(key, DEFAULTS.get(key))


func put(key: String, value: Variant) -> void:
	if _v.get(key) == value: return
	_v[key] = value
	changed.emit(key)
	if not World.is_test: save()


func selected(key: String) -> Variant:
	return _next_start.get(key, v(key))


## Keep the running value and its listeners untouched. Later saves must include the choice too.
func put_on_restart(key: String, value: Variant) -> bool:
	var previous: Variant = selected(key)
	if value == previous: return true
	_next_start[key] = value
	var ok := World.is_test or save() == OK
	if not ok: _next_start[key] = previous
	if _next_start[key] == v(key): _next_start.erase(key)
	return ok


func save(path := FILE) -> Error:
	var f := ConfigFile.new()
	for k: String in _v:
		var p := k.split("/")
		f.set_value(p[0], p[1], selected(k))
	return f.save(path)
