class_name Controls
extends RefCounted
## Builds the input map in code. Use these action names everywhere, never raw keys. Controls.label("jump") gives the word for the screen.

## action: [keys and mouse buttons], [gamepad buttons], [gamepad axis, direction]
static var MAP := {
	"forward": [["W", "Up"], [], [JOY_AXIS_LEFT_Y, -1.0]], "back": [["S", "Down"], [], [JOY_AXIS_LEFT_Y, 1.0]],
	"left": [["A", "Left"], [], [JOY_AXIS_LEFT_X, -1.0]], "right": [["D", "Right"], [], [JOY_AXIS_LEFT_X, 1.0]],
	"look_left": [[], [], [JOY_AXIS_RIGHT_X, -1.0]], "look_right": [[], [], [JOY_AXIS_RIGHT_X, 1.0]],
	"look_up": [[], [], [JOY_AXIS_RIGHT_Y, -1.0]], "look_down": [[], [], [JOY_AXIS_RIGHT_Y, 1.0]],
	"run": [["Shift"], [JOY_BUTTON_LEFT_STICK], []],
	"sneak": [["Ctrl"], [JOY_BUTTON_LEFT_SHOULDER], []],
	"jump": [["Space"], [JOY_BUTTON_A], []],
	"paw": [["mouse1"], [], [JOY_AXIS_TRIGGER_RIGHT, 1.0]],          # tap: swat. hold: push slowly
	"stalk": [["mouse2"], [], [JOY_AXIS_TRIGGER_LEFT, 1.0]],         # hold: stalk and wiggle, let go or tap paw: pounce
	"use": [["E"], [JOY_BUTTON_Y], []],                             # eat, drink, scratch, climb in, open ...
	"mouth": [["F"], [JOY_BUTTON_B], []],                           # pick up or drop with the mouth
	"meow": [["Q"], [JOY_BUTTON_DPAD_UP], []],
	"rest": [["C"], [JOY_BUTTON_DPAD_DOWN], []],                    # tap: sit, loaf, lie. hold: sleep
	"groom": [["R"], [JOY_BUTTON_DPAD_LEFT], []],
	"zoomies": [["Z"], [JOY_BUTTON_RIGHT_STICK], []],
	"flop": [["X"], [JOY_BUTTON_DPAD_RIGHT], []],                   # lets go of all bones, and takes them back. In the air "stalk" with the stick turns the cat over
	"charm": [["G"], [JOY_BUTTON_RIGHT_SHOULDER], []],              # what the charm on the collar can do
	"sense": [["V", "mouse3"], [JOY_BUTTON_X], []],                 # hold: cat senses
	"view": [["T"], [JOY_BUTTON_MISC1, JOY_BUTTON_TOUCHPAD], []],   # nobody needs it, so it lies on the button that some pads do not have. through the cat's eyes
	"notes": [["Tab"], [JOY_BUTTON_BACK], []],
	"pause": [["Escape"], [JOY_BUTTON_START], []],
}


static func build() -> void:
	if WebPage.here:                                                  # Ctrl+W closes the page of a browser, and nobody can forbid that
		MAP.sneak[0] = ["C"]
		MAP.rest[0] = ["B"]
	for a: String in MAP:
		if InputMap.has_action(a): InputMap.erase_action(a)
		InputMap.add_action(a, 0.25)
		var m: Array = MAP[a]
		for k: String in m[0]:
			if k.begins_with("mouse"):
				var b := InputEventMouseButton.new()
				b.button_index = int(k.right(1)) as MouseButton
				InputMap.action_add_event(a, b)
			else:
				var e := InputEventKey.new()
				e.physical_keycode = OS.find_keycode_from_string(k)
				InputMap.action_add_event(a, e)
		for j: int in m[1]:
			var g := InputEventJoypadButton.new()
			g.button_index = j as JoyButton
			InputMap.action_add_event(a, g)
		if not m[2].is_empty():
			var x := InputEventJoypadMotion.new()
			x.axis = m[2][0]
			x.axis_value = m[2][1]
			InputMap.action_add_event(a, x)


static func label(action: String) -> String:
	var k: Array = MAP[action][0]
	if k.is_empty(): return action
	match k[0]:
		"mouse1": return "Left mouse"
		"mouse2": return "Right mouse"
		"mouse3": return "Middle mouse"
	return k[0]
