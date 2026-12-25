class_name MouseGrip
extends Node
## Holds the mouse pointer while you play and tells how far the mouse moved.
##
## A mouse on this PC sends distances, and Godot's captured mode reads those best. A remote-control program (RustDesk, Mouse Without Borders)
## sends places on the screen instead, and Godot 4.7 throws them away in captured mode: you could walk but never turn.
## So the game asks. It puts the hidden pointer somewhere else and watches the next movement: a mouse on this PC goes on from there, a remote one jumps back to its own place.

signal moved(by: Vector2)

enum { FREE, SETTLE, PLACES, REAL }

const EDGE := 0.05               ## this part of the screen at each side keeps turning, because a remote pointer cannot go further
const EDGE_SPEED := 620.0        ## pixels per second at the very edge
const QUIET := 5.0               ## after so many seconds without movement in captured mode the game asks again

var state := FREE
var _last := Vector2.ZERO
var _put := Vector2.ZERO
var _asked := false
var _votes := 0
var _frames := 0
var _quiet := 0.0
var _at_edge := false
var _blind := false              ## the last place is not known, because the pointer was captured


func _init() -> void:
	name = "MouseGrip"
	process_mode = Node.PROCESS_MODE_ALWAYS


func take() -> void:
	if state == FREE: _ask_soon()


func let_go() -> void:
	if state == FREE: return
	state = FREE
	_asked = false
	_blind = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _where() -> Vector2:
	return Vector2(DisplayServer.mouse_get_position() - get_window().position)


## Hides the pointer and waits a moment, so that old movements are gone before the question.
func _ask_soon() -> void:
	if WebPage.here:             # a browser only knows distances, and only after a click (web/page.js)
		state = REAL
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	state = SETTLE
	_frames = 4
	_votes = 0
	_at_edge = false
	Input.mouse_mode = Input.MOUSE_MODE_CONFINED_HIDDEN


func _ask() -> void:
	var s := Vector2(get_window().size)
	_last = _where().clamp(Vector2.ZERO, s - Vector2.ONE)
	_put = s * 0.5
	if _last.distance_to(_put) < s.y * 0.3: _put = s * Vector2(0.22 if _last.x > s.x * 0.5 else 0.78, 0.5)
	_asked = true
	state = PLACES
	get_window().warp_mouse(_put)


func _input(e: InputEvent) -> void:
	if not e is InputEventMouseMotion: return
	var m := e as InputEventMouseMotion
	if state == FREE:
		# Tests must not hold the pointer of the person at the desk, and that person must not turn the view of a test: only movements without a place count, a real mouse always has one
		if World.is_test and m.global_position == Vector2.ZERO: moved.emit(m.relative)
		return
	if state == SETTLE: return
	if state == REAL:
		if m.relative.length() > 2.0: _quiet = 0.0      # a mouse that only trembles on the desk does not count
		moved.emit(m.relative)
		return
	var p := m.position
	if _asked:
		if p.distance_to(_put) < 1.5: return            # only the echo of the game's own move
		_asked = false
		if p.distance_to(_put) < p.distance_to(_last):
			moved.emit(p - _put)
			_last = p
			_blind = false
			_votes += 1
			if _votes < 2: _ask()                       # ask twice, because a quick remote movement can end there by chance
			else:
				state = REAL
				_quiet = 0.0
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			return
		_votes = 0
	if _blind:                                          # without a known last place this would be a jump
		_blind = false
		_last = p
		return
	moved.emit(p - _last)
	_last = p


func _process(dt: float) -> void:
	match state:
		SETTLE:
			_frames -= 1
			if _frames <= 0: _ask()
		REAL:
			_quiet += dt
			if _quiet > QUIET:
				_quiet = 0.0
				_blind = true
				_ask_soon()
		PLACES: _turn_at_edge(dt)


func _turn_at_edge(dt: float) -> void:
	var u := _last / Vector2(get_window().size)
	var push := Vector2(_push(u.x), _push(u.y))
	if push != Vector2.ZERO: moved.emit(push * EDGE_SPEED * minf(dt, 0.05))
	var now := push != Vector2.ZERO
	if now and not _at_edge and not _asked:             # at the edge the game asks once more, in case the mouse has changed
		var keep := _last
		_ask()
		_last = keep
	_at_edge = now


static func _push(u: float) -> float:
	return -clampf(1.0 - u / EDGE, 0.0, 1.0) if u < 0.5 else clampf(1.0 - (1.0 - u) / EDGE, 0.0, 1.0)
