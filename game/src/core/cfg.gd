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


func save() -> void:
	var f := ConfigFile.new()
	for k: String in _v:
		var p := k.split("/")
		f.set_value(p[0], p[1], _v[k])
	f.save(FILE)
