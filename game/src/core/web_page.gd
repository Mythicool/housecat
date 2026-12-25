class_name WebPage
extends Node
## The browser around the game (web/page.js): progress of the start, pause and saving when the page is hidden, the mouse, full screen. Only there: OS.has_feature("web").

const EVERY := 45.0              ## seconds between two saves while somebody plays, a page can be closed at any moment

static var here := OS.has_feature("web")
var _calls: Array[JavaScriptObject] = []          ## have to be kept, or the page calls nobody
var _left := EVERY


static func run(js: String) -> void:
	if here: JavaScriptBridge.eval(js, true)


## The bar of the page. left: seconds, or -1 when nobody knows.
static func tell(share: float, words: String, left := -1.0) -> void: run("housecat.tell(%f,%s,%f)" % [share, JSON.stringify(words), left])


func _ready() -> void:
	name = "WebPage"
	process_mode = Node.PROCESS_MODE_ALWAYS
	for f: Callable in [_escape, _hide]: _calls.append(JavaScriptBridge.create_callback(f))
	JavaScriptBridge.get_interface("housecat").listen(_calls[0], _calls[1])
	Bus.state_changed.connect(func(s: StringName) -> void: run("housecat.state('%s')" % s))
	run("housecat.state('%s')" % World.state)


## Esc has given the mouse back, and the browser keeps that key for itself.
func _escape(_a: Array) -> void: _rest()


## Another tab, or the page goes away. Nothing runs from here on until it is seen again.
func _hide(_a: Array) -> void:
	_rest()
	_save()


func _rest() -> void:
	if World.is_booted and World.state == &"playing" and not World.is_test and World.ui: World.ui.call(&"pause")


func _save() -> void:
	_left = EVERY
	if World.is_booted and World.state != &"title" and not World.is_test and World.sim and World.sim.has_method(&"keep"): World.sim.call(&"keep")
	JavaScriptBridge.force_fs_sync()


func _process(dt: float) -> void:
	if World.state != &"playing": return
	_left -= dt
	if _left < 0.0: _save()
